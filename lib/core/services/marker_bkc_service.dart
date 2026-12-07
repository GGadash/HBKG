import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import '../models/marker_model.dart';
import 'gps_geotag_service.dart';

/// Helper model for a single 100-byte binary marker event transition
class _MarkerEventRecord {
  final int timestampMs;
  final int channelId;
  final int state; // 1 = Active/ON, 0 = Inactive/OFF

  const _MarkerEventRecord({
    required this.timestampMs,
    required this.channelId,
    required this.state,
  });
}

/// Service responsible for generating and parsing Brüel & Kjær
/// compliant `markers.bkc` containers matching official Enviro Noise Partner
/// Schema Version 2 specifications.
class MarkerBkcService {
  /// Stream magic header (0x1A2B3C5E -> bytes: [0x5E, 0x3C, 0x2B, 0x1A])
  static const int streamMagic = 0x1A2B3C5E;

  /// Builds a complete B&K compliant `markers.bkc` byte buffer from a list of
  /// [AcousticMarker] events, measurement start time, total measurement duration, and optional project clock.
  static Uint8List generateMarkersBkc({
    required List<AcousticMarker> markers,
    DateTime? measurementStartTime,
    Duration? measurementDuration,
    String? clockGuid,
  }) {
    final effectiveClockId = clockGuid ?? _generateGuid();
    final startTime = measurementStartTime ?? (markers.isNotEmpty ? markers.first.startTimestamp : DateTime.now());
    final startIso = '${startTime.toIso8601String().split('.').first}.0000000+05:30';

    // Calculate total measurement duration in milliseconds
    int durationMs = 0;
    if (measurementDuration != null) {
      durationMs = measurementDuration.inMilliseconds;
    } else if (markers.isNotEmpty) {
      for (final m in markers) {
        final durMs = max(100, m.duration.inMilliseconds).toInt();
        final endMs = m.startTimestamp.difference(startTime).inMilliseconds + durMs;
        if (endMs > durationMs) durationMs = endMs;
      }
    }
    // Ensure at least 1 second duration
    durationMs = max(1000, durationMs);

    // 1. Generate XML Metadata Document (Part 2)
    final xml = _buildMarkerXml(
      markers: markers,
      startTimeIso: startIso,
      clockId: effectiveClockId,
    );
    final xmlBytes = utf8.encode(xml);

    // 2. Generate Binary Stream Part0 (.Part0: StreamedTime / BKTimeSpan)
    final part0Bytes = _buildPart0Stream();

    // 3. Generate Binary Stream Part1 (.Part1: MarkerValueRecordBoolean 100-byte transitions)
    final part1Bytes = _buildPart1Stream(
      markers: markers,
      startTime: startTime,
      durationMs: durationMs,
    );

    // 4. Assemble standard 3-Part BKC Structured Storage Container
    return _packBkcContainer(
      xmlBytes: xmlBytes,
      part0Bytes: part0Bytes,
      part1Bytes: part1Bytes,
    );
  }

  /// Builds the official XML metadata matching Enviro Noise Partner FileVersion 2
  static String _buildMarkerXml({
    required List<AcousticMarker> markers,
    required String startTimeIso,
    required String clockId,
  }) {
    return '''<?xml version="1.0" encoding="utf-8"?>
<Storage Version="1">
  <ApplicationName>EnviroNoisePartner</ApplicationName>
  <Domaindata>
    <Name>FileVersion</Name>
    <Type>Int32</Type>
    <Value>2</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupName0</Name>
    <Value>Marker 1</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupType0</Name>
    <Value>None</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupColor0</Name>
    <Value>218, 165, 32, 255</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupPreTrigger0</Name>
    <Value>0</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupName1</Name>
    <Value>Marker 2</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupType1</Name>
    <Value>None</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupColor1</Name>
    <Value>35, 155, 219, 255</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupPreTrigger1</Name>
    <Value>0</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupName2</Name>
    <Value>Marker 3</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupType2</Name>
    <Value>None</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupColor2</Name>
    <Value>146, 185, 56, 255</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupPreTrigger2</Name>
    <Value>0</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupName3</Name>
    <Value>Exclude</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupType3</Name>
    <Value>Exclude</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupColor3</Name>
    <Value>196, 45, 31, 255</Value>
  </Domaindata>
  <Domaindata>
    <Name>MarkerSetupPreTrigger3</Name>
    <Value>0</Value>
  </Domaindata>
  <ClockSource ClockId="$clockId">
    <Table>
      <StartTime>
        <DateTimeUtc>$startTimeIso</DateTimeUtc>
      </StartTime>
      <PrimarySequenceId>0</PrimarySequenceId>
      <Sequence Name="MarkerTime" DataType="BKTimeSpan" Id="0">
        <File>.Part0</File>
        <General>
          <FunctionType>StreamedTime</FunctionType>
          <Description></Description>
          <CanBeTag>False</CanBeTag>
          <IsPrimaryData>False</IsPrimaryData>
        </General>
        <Interpretation>
          <Scale>1</Scale>
          <Offset>0</Offset>
          <Unit>
            <Part>
              <Text>s</Text>
              <PhysicalQuantity>Time</PhysicalQuantity>
            </Part>
          </Unit>
          <IsPower>False</IsPower>
        </Interpretation>
        <IndexMapping>
          <LinearDelta>231211008</LinearDelta>
          <Type>Linear</Type>
        </IndexMapping>
      </Sequence>
      <Sequence Name="BKMarkerType.TotalMinusExclude" DataType="MarkerValueRecordBoolean" Id="1">
        <File>.Part1</File>
        <Domaindata>
          <Name>MarkerType</Name>
          <Type>Int16</Type>
          <Value>4</Value>
        </Domaindata>
        <Domaindata>
          <Name>ColorRGB</Name>
          <Value>0, 0, 0, 0</Value>
        </Domaindata>
        <General>
          <FunctionType>MarkerTime</FunctionType>
          <Description></Description>
          <CanBeTag>False</CanBeTag>
          <IsPrimaryData>True</IsPrimaryData>
        </General>
        <Interpretation>
          <Scale>1</Scale>
          <Offset>0</Offset>
          <IsPower>False</IsPower>
        </Interpretation>
        <IndexMapping>
          <Type>Constant</Type>
        </IndexMapping>
      </Sequence>
      <Sequence Name="BKMarkerType.Total" DataType="MarkerValueRecordBoolean" Id="2">
        <File>.Part1</File>
        <Domaindata>
          <Name>MarkerType</Name>
          <Type>Int16</Type>
          <Value>5</Value>
        </Domaindata>
        <Domaindata>
          <Name>ColorRGB</Name>
          <Value>0, 0, 0, 0</Value>
        </Domaindata>
        <General>
          <FunctionType>MarkerTime</FunctionType>
          <Description></Description>
          <CanBeTag>False</CanBeTag>
          <IsPrimaryData>True</IsPrimaryData>
        </General>
        <Interpretation>
          <Scale>1</Scale>
          <Offset>0</Offset>
          <IsPower>False</IsPower>
        </Interpretation>
        <IndexMapping>
          <Type>Constant</Type>
        </IndexMapping>
      </Sequence>
      <Sequence Name="Marker 1" DataType="MarkerValueRecordBoolean" Id="3">
        <File>.Part1</File>
        <Domaindata>
          <Name>MarkerType</Name>
          <Type>Int16</Type>
          <Value>6</Value>
        </Domaindata>
        <Domaindata>
          <Name>ColorRGB</Name>
          <Value>218, 165, 32, 255</Value>
        </Domaindata>
        <General>
          <FunctionType>MarkerTime</FunctionType>
          <Description></Description>
          <CanBeTag>False</CanBeTag>
          <IsPrimaryData>True</IsPrimaryData>
        </General>
        <Interpretation>
          <Scale>1</Scale>
          <Offset>0</Offset>
          <IsPower>False</IsPower>
        </Interpretation>
        <IndexMapping>
          <Type>Constant</Type>
        </IndexMapping>
      </Sequence>
      <Sequence Name="Marker 2" DataType="MarkerValueRecordBoolean" Id="4">
        <File>.Part1</File>
        <Domaindata>
          <Name>MarkerType</Name>
          <Type>Int16</Type>
          <Value>6</Value>
        </Domaindata>
        <Domaindata>
          <Name>ColorRGB</Name>
          <Value>35, 155, 219, 255</Value>
        </Domaindata>
        <General>
          <FunctionType>MarkerTime</FunctionType>
          <Description></Description>
          <CanBeTag>False</CanBeTag>
          <IsPrimaryData>True</IsPrimaryData>
        </General>
        <Interpretation>
          <Scale>1</Scale>
          <Offset>0</Offset>
          <IsPower>False</IsPower>
        </Interpretation>
        <IndexMapping>
          <Type>Constant</Type>
        </IndexMapping>
      </Sequence>
      <Sequence Name="Marker 3" DataType="MarkerValueRecordBoolean" Id="5">
        <File>.Part1</File>
        <Domaindata>
          <Name>MarkerType</Name>
          <Type>Int16</Type>
          <Value>6</Value>
        </Domaindata>
        <Domaindata>
          <Name>ColorRGB</Name>
          <Value>146, 185, 56, 255</Value>
        </Domaindata>
        <General>
          <FunctionType>MarkerTime</FunctionType>
          <Description></Description>
          <CanBeTag>False</CanBeTag>
          <IsPrimaryData>True</IsPrimaryData>
        </General>
        <Interpretation>
          <Scale>1</Scale>
          <Offset>0</Offset>
          <IsPower>False</IsPower>
        </Interpretation>
        <IndexMapping>
          <Type>Constant</Type>
        </IndexMapping>
      </Sequence>
      <Sequence Name="Exclude" DataType="MarkerValueRecordBoolean" Id="6">
        <File>.Part1</File>
        <Domaindata>
          <Name>MarkerType</Name>
          <Type>Int16</Type>
          <Value>3</Value>
        </Domaindata>
        <Domaindata>
          <Name>ColorRGB</Name>
          <Value>196, 45, 31, 255</Value>
        </Domaindata>
        <General>
          <FunctionType>MarkerTime</FunctionType>
          <Description></Description>
          <CanBeTag>False</CanBeTag>
          <IsPrimaryData>True</IsPrimaryData>
        </General>
        <Interpretation>
          <Scale>1</Scale>
          <Offset>0</Offset>
          <IsPower>False</IsPower>
        </Interpretation>
        <IndexMapping>
          <Type>Constant</Type>
        </IndexMapping>
      </Sequence>
    </Table>
  </ClockSource>
</Storage>''';
  }

  /// Encodes Stream Part 0 (BKTimeSpan linear clock descriptor: 64 bytes constant)
  static Uint8List _buildPart0Stream() {
    final bytes = Uint8List(64);
    final bdata = ByteData.sublistView(bytes);
    bdata.setUint32(0, streamMagic, Endian.little);
    bdata.setUint32(4, 0, Endian.little);
    bdata.setUint32(8, 8, Endian.little); // Descriptor size
    bdata.setUint32(12, 1, Endian.little); // Single stream segment
    bdata.setUint32(32, 1, Endian.little);
    bdata.setUint32(44, 1, Endian.little);
    return bytes;
  }

  /// Encodes Stream Part 1 (MarkerValueRecordBoolean stream: 90-byte header + 100-byte records)
  static Uint8List _buildPart1Stream({
    required List<AcousticMarker> markers,
    required DateTime startTime,
    required int durationMs,
  }) {
    // 1. Build chronological record transitions
    final List<_MarkerEventRecord> records = [];

    // Baseline Channel 1 & 2 at t=0: both Active (1)
    records.add(const _MarkerEventRecord(timestampMs: 0, channelId: 1, state: 1)); // TotalMinusExclude
    records.add(const _MarkerEventRecord(timestampMs: 0, channelId: 2, state: 1)); // Total

    // Baseline Channels 3..6 at t=0: all Inactive (0)
    for (int ch = 3; ch <= 6; ch++) {
      records.add(_MarkerEventRecord(timestampMs: 0, channelId: ch, state: 0));
    }

    // Add user marker transitions
    for (final m in markers) {
      final startOffsetMs = max(0, m.startTimestamp.difference(startTime).inMilliseconds);
      final durMs = max(100, m.duration.inMilliseconds).toInt(); // Clamp minimum 100ms
      final endOffsetMs = startOffsetMs + durMs;
      final ch = _markerCategoryToChannelId(m.category);

      // Marker category ON / OFF
      records.add(_MarkerEventRecord(timestampMs: startOffsetMs, channelId: ch, state: 1));
      records.add(_MarkerEventRecord(timestampMs: endOffsetMs, channelId: ch, state: 0));

      // If Exclude marker (Channel 6), mask Channel 1 (TotalMinusExclude)
      if (ch == 6) {
        records.add(_MarkerEventRecord(timestampMs: startOffsetMs, channelId: 1, state: 0));
        records.add(_MarkerEventRecord(timestampMs: endOffsetMs, channelId: 1, state: 1));
      }
    }

    // End of measurement: Total & TotalMinusExclude turn Inactive (0) at durationMs
    records.add(_MarkerEventRecord(timestampMs: durationMs, channelId: 1, state: 0));
    records.add(_MarkerEventRecord(timestampMs: durationMs, channelId: 2, state: 0));

    // Sort all records strictly chronologically by timestamp ascending
    records.sort((a, b) {
      final cmp = a.timestampMs.compareTo(b.timestampMs);
      if (cmp != 0) return cmp;
      return a.channelId.compareTo(b.channelId);
    });

    // 2. Allocate Part 1 buffer: 90 bytes header + 100 bytes per record
    final totalSize = 90 + records.length * 100;
    final bytes = Uint8List(totalSize);
    final bdata = ByteData.sublistView(bytes);

    // 90-byte stream header
    bdata.setUint32(0, streamMagic, Endian.little);
    bdata.setUint32(4, 0, Endian.little); // version 0
    bdata.setUint32(8, 90, Endian.little); // header length = 90
    bdata.setUint32(12, 1, Endian.little); // 1 segment
    bdata.setUint64(16, 0, Endian.little);
    bdata.setUint64(24, durationMs + 1, Endian.little); // durationMs + 1
    bdata.setUint64(32, 6, Endian.little); // channel count = 6
    for (int ch = 1; ch <= 6; ch++) {
      bdata.setUint64(40 + (ch - 1) * 8, ch, Endian.little);
    }
    bdata.setUint16(88, 0, Endian.little); // 2-byte zero padding to align to 90 bytes

    // 3. Write 100-byte records
    int cursor = 90;
    for (final rec in records) {
      bdata.setInt64(cursor, rec.timestampMs, Endian.little);
      bdata.setInt16(cursor + 8, rec.channelId, Endian.little);
      bdata.setInt16(cursor + 10, rec.state, Endian.little);
      bdata.setInt16(cursor + 12, 0, Endian.little);

      if (rec.state == 1) {
        // Active / ON official B&K transition bytes
        // 14..19: FF FF FF FF FF FF
        bytes[cursor + 14] = 0xFF;
        bytes[cursor + 15] = 0xFF;
        bytes[cursor + 16] = 0xFF;
        bytes[cursor + 17] = 0xFF;
        bytes[cursor + 18] = 0xFF;
        bytes[cursor + 19] = 0xFF;
        // 20..25: 00 00 00 00 00 00
        // 26..29: FF FF FF FF
        bytes[cursor + 26] = 0xFF;
        bytes[cursor + 27] = 0xFF;
        bytes[cursor + 28] = 0xFF;
        bytes[cursor + 29] = 0xFF;
      } else {
        // Inactive / OFF official B&K transition bytes
        // 14..17: FF FF FF FF
        bytes[cursor + 14] = 0xFF;
        bytes[cursor + 15] = 0xFF;
        bytes[cursor + 16] = 0xFF;
        bytes[cursor + 17] = 0xFF;
        // 18..19: 00 00
        // 20..25: 3B 30 01 00 00 00 (B&K constant end sequence 0x0001303B)
        bytes[cursor + 20] = 0x3B;
        bytes[cursor + 21] = 0x30;
        bytes[cursor + 22] = 0x01;
        bytes[cursor + 23] = 0x00;
        bytes[cursor + 24] = 0x00;
        bytes[cursor + 25] = 0x00;
        // 26..29: FF FF FF FF
        bytes[cursor + 26] = 0xFF;
        bytes[cursor + 27] = 0xFF;
        bytes[cursor + 28] = 0xFF;
        bytes[cursor + 29] = 0xFF;
      }
      // 30..99: 70 trailing zeros (already 0 in newly allocated Uint8List)
      cursor += 100;
    }

    return bytes;
  }

  static int _markerCategoryToChannelId(dynamic category) {
    final catName = category is MarkerCategory ? category.name : category.toString();
    switch (catName.toLowerCase()) {
      case 'm1':
        return 3;
      case 'm2':
        return 4;
      case 'm3':
        return 5;
      case 'exclude':
      case 'm4':
        return 6;
      default:
        return 3;
    }
  }

  /// Packs XML and binary streams into standard 3-Part BKC container
  static Uint8List _packBkcContainer({
    required List<int> xmlBytes,
    required Uint8List part0Bytes,
    required Uint8List part1Bytes,
  }) {
    const p0Name = '.Part0';
    const p1Name = '.Part1';
    final p0NameBytes = _encodeUtf16Le(p0Name);
    final p1NameBytes = _encodeUtf16Le(p1Name);

    // Directory header:
    // 0..3: magic (0x72E176FB)
    // 4..7: version (0)
    // 8..11: part count (3)
    // Part 0 descriptor: lenChars(2) + name(12) + offset(8) + length(8) = 30 bytes
    // Part 1 descriptor: lenChars(2) + name(12) + offset(8) + length(8) = 30 bytes
    // Part 2 descriptor: lenChars(2) + name(0) + offset(8) + length(8) = 18 bytes
    // Total directory table = 12 + 30 + 30 + 18 = 90 bytes
    const dirSize = 90;

    final p2Offset = dirSize;
    final p2Length = xmlBytes.length;

    final p0Offset = p2Offset + p2Length;
    final p0Length = part0Bytes.length;

    final p1Offset = p0Offset + p0Length;
    final p1Length = part1Bytes.length;

    final totalSize = p1Offset + p1Length;
    final result = Uint8List(totalSize);
    final bdata = ByteData.sublistView(result);

    // Header (12 bytes)
    bdata.setUint32(0, GpsGeotagService.bkcContainerMagic, Endian.little);
    bdata.setUint32(4, 0, Endian.little); // Version 0
    bdata.setUint32(8, 3, Endian.little); // 3 parts

    int cursor = 12;

    // Part 0 Entry (.Part0)
    bdata.setUint16(cursor, p0Name.length, Endian.little);
    cursor += 2;
    result.setRange(cursor, cursor + p0NameBytes.length, p0NameBytes);
    cursor += p0NameBytes.length;
    bdata.setUint64(cursor, p0Offset, Endian.little);
    bdata.setUint64(cursor + 8, p0Length, Endian.little);
    cursor += 16;

    // Part 1 Entry (.Part1)
    bdata.setUint16(cursor, p1Name.length, Endian.little);
    cursor += 2;
    result.setRange(cursor, cursor + p1NameBytes.length, p1NameBytes);
    cursor += p1NameBytes.length;
    bdata.setUint64(cursor, p1Offset, Endian.little);
    bdata.setUint64(cursor + 8, p1Length, Endian.little);
    cursor += 16;

    // Part 2 Entry (XML Document, empty name "")
    bdata.setUint16(cursor, 0, Endian.little);
    cursor += 2;
    bdata.setUint64(cursor, p2Offset, Endian.little);
    bdata.setUint64(cursor + 8, p2Length, Endian.little);
    cursor += 16;

    assert(cursor == dirSize, 'Directory table size mismatch');

    // Payload: Part 2 (XML Master)
    result.setRange(p2Offset, p2Offset + p2Length, xmlBytes);

    // Payload: Part 0 (BKTimeSpan)
    result.setRange(p0Offset, p0Offset + p0Length, part0Bytes);

    // Payload: Part 1 (Boolean Records)
    result.setRange(p1Offset, p1Offset + p1Length, part1Bytes);

    return result;
  }

  static Uint8List _encodeUtf16Le(String str) {
    final bytes = Uint8List(str.length * 2);
    for (int i = 0; i < str.length; i++) {
      final code = str.codeUnitAt(i);
      bytes[i * 2] = code & 0xFF;
      bytes[i * 2 + 1] = (code >> 8) & 0xFF;
    }
    return bytes;
  }

  static String _generateGuid() {
    final rand = DateTime.now().microsecondsSinceEpoch;
    final hex = rand.toRadixString(16).padLeft(12, '0');
    final last12 = hex.length > 12 ? hex.substring(hex.length - 12) : hex;
    return '00000000-0000-4000-8000-$last12';
  }
}
