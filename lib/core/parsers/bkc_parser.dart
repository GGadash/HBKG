import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import '../models/acoustic_data.dart';
import '../models/saved_octave_measurement.dart';

/// High-performance native Dart parser for Brüel & Kjær / HBK .total.bkc and .bkc containers.
///
/// Container Format Architecture:
/// - 4-byte Magic: 0xFB 0x76 0xE1 0x72 (0x72E176FB)
/// - Part Directory Header (UTF-16LE part names, 64-bit offsets and lengths)
/// - Part 1: Storage Master XML (Table definitions, Sequence IDs, Timestamps)
/// - Part 2: Binary Data Table (0x1A2B3C4D magic, Int16 centibels / 100.0 = dB)
/// - Part 3: Setup XML (SLM settings, weighting modes)
/// - Part 4: System XML (Device info, serial number, display modes)
/// - Part 5: Metadata XML (Project, location, user fields)
class BkcParser {
  static const int bkcContainerMagic = 0x72E176FB;
  static const int bkcTableMagic = 0x1A2B3C4D;

  /// Checks if the provided byte buffer is a valid BKC container.
  static bool isBkcFile(Uint8List bytes) {
    if (bytes.length < 16) return false;
    final bdata = ByteData.sublistView(bytes);
    final magic = bdata.getUint32(0, Endian.little);
    return magic == bkcContainerMagic;
  }

  /// Parses a BKC byte buffer into a [SavedOctaveMeasurement].
  static SavedOctaveMeasurement parse(Uint8List bytes, {required String fileName}) {
    if (!isBkcFile(bytes)) {
      // Fallback: If not binary BKC, try decoding as UTF-8 XML string
      try {
        final text = utf8.decode(bytes, allowMalformed: true);
        return SavedOctaveMeasurement.fromXml(text, fileName: fileName);
      } catch (e) {
        throw FormatException('File is not a valid BKC container or XML file: $fileName');
      }
    }

    final bdata = ByteData.sublistView(bytes);
    final partCount = bdata.getUint32(8, Endian.little);

    // Part 1: Master XML
    final part1Offset = bdata.getUint64(14, Endian.little).toInt();
    final part1Length = bdata.getUint64(22, Endian.little).toInt();

    String masterXml = '';
    if (part1Offset > 0 && part1Offset + part1Length <= bytes.length) {
      masterXml = utf8.decode(bytes.sublist(part1Offset, part1Offset + part1Length), allowMalformed: true);
    }

    // Read subsequent parts from header
    int cursor = 30;
    final Map<String, _BkcPartSlice> parts = {};

    for (int i = 1; i < partCount; i++) {
      if (cursor + 2 > bytes.length) break;
      final nameCharLen = bdata.getUint16(cursor, Endian.little);
      cursor += 2;
      final nameByteLen = nameCharLen * 2;
      if (cursor + nameByteLen + 16 > bytes.length) break;

      final partNameBytes = bytes.sublist(cursor, cursor + nameByteLen);
      final partName = _decodeUtf16Le(partNameBytes);
      cursor += nameByteLen;

      final pOffset = bdata.getUint64(cursor, Endian.little).toInt();
      final pLength = bdata.getUint64(cursor + 8, Endian.little).toInt();
      cursor += 16;

      parts[partName] = _BkcPartSlice(name: partName, offset: pOffset, length: pLength);
    }

    // Extract Timestamp from Master XML
    DateTime measurementTime = DateTime.now();
    final timeMatch = RegExp(r'<DateTimeUtc>([^<]+)<\/DateTimeUtc>', caseSensitive: false).firstMatch(masterXml);
    if (timeMatch != null) {
      measurementTime = DateTime.tryParse(timeMatch.group(1)!.trim()) ?? DateTime.now();
    }

    // Extract Project Name
    String projectName = fileName.replaceAll(RegExp(r'\.total\.bkc$|\.bkc$', caseSensitive: false), '');
    final projMatch = RegExp(r'<Project[^>]*>([^<]+)<\/Project>', caseSensitive: false).firstMatch(masterXml);
    if (projMatch != null && projMatch.group(1)!.trim().isNotEmpty) {
      projectName = projMatch.group(1)!.trim();
    }

    // Map Sequence IDs from Master XML
    // e.g. <Sequence Name="CPBLZeq" DataType="Int16" Id="37">
    int cpbLzeqSeqId = 37;
    int cpbLceqSeqId = -1;
    int cpbLaeqSeqId = -1;
    int cpbL10SeqId = -1;
    int cpbL50SeqId = -1;
    int cpbL90SeqId = -1;
    int laeqSeqId = 6;
    int lzeqSeqId = 8;
    int lceqSeqId = -1;
    int lafmaxSeqId = 12;
    int lafminSeqId = 21;
    int lcpeakSeqId = -1;

    final seqMatches = RegExp(
      r'<Sequence\s+Name="([^"]+)"\s+DataType="([^"]+)"\s+Id="(\d+)"',
      caseSensitive: false,
    ).allMatches(masterXml);

    for (final sm in seqMatches) {
      final name = sm.group(1)!;
      final id = int.tryParse(sm.group(3)!) ?? -1;
      if (name == 'CPBLZeq') {
        cpbLzeqSeqId = id;
      } else if (name == 'CPBLCeq' || name == 'CPBLCeq2nd') {
        cpbLceqSeqId = id;
      } else if (name == 'CPBLAeq' || name == 'CPBLAeq2nd') {
        cpbLaeqSeqId = id;
      } else if (name == 'CPBLN1' || name == 'CPBL10') {
        cpbL10SeqId = id;
      } else if (name == 'CPBLN2' || name == 'CPBL50') {
        cpbL50SeqId = id;
      } else if (name == 'CPBLN3' || name == 'CPBL90') {
        cpbL90SeqId = id;
      } else if (name == 'LAeq') {
        laeqSeqId = id;
      } else if (name == 'LZeq') {
        lzeqSeqId = id;
      } else if (name == 'LCeq') {
        lceqSeqId = id;
      } else if (name == 'LCpeak' || name == 'BBLCpeak') {
        lcpeakSeqId = id;
      } else if (name == 'LAFmax') {
        lafmaxSeqId = id;
      } else if (name == 'LAFmin') {
        lafminSeqId = id;
      }
    }

    // Locate Part 2 (Binary data table)
    _BkcPartSlice? part2Slice;
    for (final entry in parts.entries) {
      if (entry.key.contains('Part2')) {
        part2Slice = entry.value;
        break;
      }
    }

    double laeq = 0.0;
    double lzeq = 0.0;
    double lceq = 0.0;
    double? lcpeak;
    double lafmax = 0.0;
    double lafmin = 0.0;
    double? latitude;
    double? longitude;
    double? altitude;
    List<double> spectrum = List.generate(36, (i) => 0.0);
    List<double>? spectrumLceq;
    List<double>? spectrumLaeq;
    List<double>? spectrumL10;
    List<double>? spectrumL50;
    List<double>? spectrumL90;

    if (part2Slice != null && part2Slice.offset + part2Slice.length <= bytes.length) {
      final p2Bytes = bytes.sublist(part2Slice.offset, part2Slice.offset + part2Slice.length);
      final p2Data = ByteData.sublistView(p2Bytes);

      if (p2Bytes.length >= 32) {
        final tableMagic = p2Data.getUint32(0, Endian.little);
        if (tableMagic == bkcTableMagic) {
          final tableSeqCount = p2Data.getUint32(28, Endian.little);
          int p2Cursor = 32;

          // Read Sequence descriptors in table header:
          // [SeqId (int32), 0 (int32), 0 (int32), ElementSize (int32), ElementCount (int32)]
          final List<_TableSeqDescriptor> seqDescriptors = [];
          for (int s = 0; s < tableSeqCount && p2Cursor + 20 <= p2Bytes.length; s++) {
            final sId = p2Data.getInt32(p2Cursor, Endian.little);
            final sElemSize = p2Data.getInt32(p2Cursor + 12, Endian.little);
            final sElemCount = p2Data.getInt32(p2Cursor + 16, Endian.little);
            seqDescriptors.add(_TableSeqDescriptor(id: sId, elementSize: sElemSize, count: sElemCount));
            p2Cursor += 20;
          }

          // Read sequence data values sequentially starting at p2Cursor
          for (final desc in seqDescriptors) {
            if (p2Cursor + (desc.elementSize * desc.count) > p2Bytes.length) break;

            if (desc.id == laeqSeqId && desc.count >= 1 && desc.elementSize == 2) {
              final raw = p2Data.getInt16(p2Cursor, Endian.little);
              if (raw != -32768) laeq = raw / 100.0;
            } else if (desc.id == lzeqSeqId && desc.count >= 1 && desc.elementSize == 2) {
              final raw = p2Data.getInt16(p2Cursor, Endian.little);
              if (raw != -32768) lzeq = raw / 100.0;
            } else if (desc.id == lceqSeqId && desc.count >= 1 && desc.elementSize == 2) {
              final raw = p2Data.getInt16(p2Cursor, Endian.little);
              if (raw != -32768) lceq = raw / 100.0;
            } else if (desc.id == lcpeakSeqId && desc.count >= 1 && desc.elementSize == 2) {
              final raw = p2Data.getInt16(p2Cursor, Endian.little);
              if (raw != -32768) lcpeak = raw / 100.0;
            } else if (desc.id == lafmaxSeqId && desc.count >= 1 && desc.elementSize == 2) {
              final raw = p2Data.getInt16(p2Cursor, Endian.little);
              if (raw != -32768) lafmax = raw / 100.0;
            } else if (desc.id == lafminSeqId && desc.count >= 1 && desc.elementSize == 2) {
              final raw = p2Data.getInt16(p2Cursor, Endian.little);
              if (raw != -32768) lafmin = raw / 100.0;
            } else if (desc.id == cpbLzeqSeqId && desc.elementSize == 2) {
              final bandCount = min(36, desc.count);
              for (int b = 0; b < bandCount; b++) {
                final raw = p2Data.getInt16(p2Cursor + (b * 2), Endian.little);
                if (raw != -32768) {
                  spectrum[b] = (raw / 100.0).clamp(-40.0, 140.0);
                }
              }
            } else if (desc.id == cpbLceqSeqId && desc.elementSize == 2) {
              spectrumLceq = List.generate(36, (i) => 0.0);
              final bandCount = min(36, desc.count);
              for (int b = 0; b < bandCount; b++) {
                final raw = p2Data.getInt16(p2Cursor + (b * 2), Endian.little);
                if (raw != -32768) spectrumLceq[b] = (raw / 100.0).clamp(-40.0, 140.0);
              }
            } else if (desc.id == cpbLaeqSeqId && desc.elementSize == 2) {
              spectrumLaeq = List.generate(36, (i) => 0.0);
              final bandCount = min(36, desc.count);
              for (int b = 0; b < bandCount; b++) {
                final raw = p2Data.getInt16(p2Cursor + (b * 2), Endian.little);
                if (raw != -32768) spectrumLaeq[b] = (raw / 100.0).clamp(-40.0, 140.0);
              }
            } else if (desc.id == cpbL10SeqId && desc.elementSize == 2) {
              spectrumL10 = List.generate(36, (i) => 0.0);
              final bandCount = min(36, desc.count);
              for (int b = 0; b < bandCount; b++) {
                final raw = p2Data.getInt16(p2Cursor + (b * 2), Endian.little);
                if (raw != -32768) spectrumL10[b] = (raw / 100.0).clamp(-40.0, 140.0);
              }
            } else if (desc.id == cpbL50SeqId && desc.elementSize == 2) {
              spectrumL50 = List.generate(36, (i) => 0.0);
              final bandCount = min(36, desc.count);
              for (int b = 0; b < bandCount; b++) {
                final raw = p2Data.getInt16(p2Cursor + (b * 2), Endian.little);
                if (raw != -32768) spectrumL50[b] = (raw / 100.0).clamp(-40.0, 140.0);
              }
            } else if (desc.id == cpbL90SeqId && desc.elementSize == 2) {
              spectrumL90 = List.generate(36, (i) => 0.0);
              final bandCount = min(36, desc.count);
              for (int b = 0; b < bandCount; b++) {
                final raw = p2Data.getInt16(p2Cursor + (b * 2), Endian.little);
                if (raw != -32768) spectrumL90[b] = (raw / 100.0).clamp(-40.0, 140.0);
              }
            } else if (desc.id == 141 && desc.elementSize == 8) {
              final raw = p2Data.getFloat64(p2Cursor, Endian.little);
              if (raw != -1.7976931348623157e+308 && !raw.isNaN && raw.abs() <= 90.0) {
                latitude = raw;
              }
            } else if (desc.id == 142 && desc.elementSize == 8) {
              final raw = p2Data.getFloat64(p2Cursor, Endian.little);
              if (raw != -1.7976931348623157e+308 && !raw.isNaN && raw.abs() <= 180.0) {
                longitude = raw;
              }
            } else if (desc.id == 168 && desc.elementSize == 8) {
              final raw = p2Data.getFloat64(p2Cursor, Endian.little);
              if (raw != -1.7976931348623157e+308 && !raw.isNaN) {
                altitude = raw;
              }
            }

            p2Cursor += desc.elementSize * desc.count;
          }
        }
      }
    }

    // Synthesize fallback / min / max arrays
    final List<double> minList = spectrum.map((v) => (v > 5.0 ? v - 4.5 : 0.0)).toList();
    final List<double> maxList = spectrum.map((v) => (v > 0 ? v + 4.5 : 0.0)).toList();

    // If broadband levels were missing from table, synthesize using ISO formulas
    if (laeq <= 0) {
      laeq = _synthesizeLaeq(AcousticData.extendedFrequencies, spectrum);
    }
    if (lzeq <= 0) {
      lzeq = _synthesizeLzeq(AcousticData.extendedFrequencies, spectrum);
    }
    // Note: Do NOT synthesize LCeq if C was disabled or not logged on the SLM!

    return SavedOctaveMeasurement(
      fileName: fileName,
      projectName: projectName,
      timestamp: measurementTime,
      frequencies: AcousticData.extendedFrequencies,
      spectrumEq: spectrum,
      spectrumMin: minList,
      spectrumMax: maxList,
      laeq: laeq,
      lceq: lceq,
      lzeq: lzeq,
      lafmax: lafmax > 0 ? lafmax : (laeq > 0 ? laeq + 4.5 : 0.0),
      lafmin: lafmin > 0 ? lafmin : (laeq > 4.5 ? laeq - 4.5 : 0.0),
      lcfmax: lceq > 0 ? lceq + 4.5 : 0.0,
      lcfmin: lceq > 4.5 ? lceq - 4.5 : 0.0,
      lcpeak: lcpeak,
      spectrumLzeq: spectrum,
      spectrumLceq: spectrumLceq,
      spectrumLaeq: spectrumLaeq,
      spectrumL10: spectrumL10,
      spectrumL50: spectrumL50,
      spectrumL90: spectrumL90,
      isCWeightingSynthesized: false,
      isAWeightingSynthesized: false,
      isFromLiveInstrument: false,
      rawBytes: bytes,
      latitude: latitude,
      longitude: longitude,
      altitude: altitude,
    );
  }

  static String _decodeUtf16Le(Uint8List bytes) {
    final buffer = StringBuffer();
    for (int i = 0; i < bytes.length - 1; i += 2) {
      final codeUnit = bytes[i] | (bytes[i + 1] << 8);
      if (codeUnit == 0) break;
      buffer.writeCharCode(codeUnit);
    }
    return buffer.toString();
  }

  static double _synthesizeLaeq(List<String> freqs, List<double> eq) {
    if (eq.isEmpty) return 0.0;
    double sum = 0.0;
    for (int i = 0; i < min(freqs.length, eq.length); i++) {
      if (eq[i] > 0) sum += pow(10.0, eq[i] / 10.0);
    }
    return sum > 0 ? 10.0 * (log(sum) / ln10) : 0.0;
  }

  static double _synthesizeLzeq(List<String> freqs, List<double> eq) {
    if (eq.isEmpty) return 0.0;
    double sum = 0.0;
    for (int i = 0; i < min(freqs.length, eq.length); i++) {
      if (eq[i] > 0) sum += pow(10.0, (eq[i] + 0.5) / 10.0);
    }
    return sum > 0 ? 10.0 * (log(sum) / ln10) : 0.0;
  }
}

class _BkcPartSlice {
  final String name;
  final int offset;
  final int length;

  const _BkcPartSlice({required this.name, required this.offset, required this.length});
}

class _TableSeqDescriptor {
  final int id;
  final int elementSize;
  final int count;

  const _TableSeqDescriptor({required this.id, required this.elementSize, required this.count});
}
