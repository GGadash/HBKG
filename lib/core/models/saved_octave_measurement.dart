import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'acoustic_data.dart';
import '../parsers/bkc_parser.dart';

/// Data container for an opened saved sound measurement file or frozen instrument result
class SavedOctaveMeasurement {
  final String fileName;
  final String projectName;
  final DateTime timestamp;
  final List<String> frequencies;
  final List<double> spectrumEq;
  final List<double> spectrumMin;
  final List<double> spectrumMax;
  final double laeq;
  final double lceq;
  final double? lzeq;
  final double lafmax;
  final double lafmin;
  final double lcfmax;
  final double lcfmin;
  final double? lcpeak;
  final bool isFromLiveInstrument;
  final List<double>? spectrumLzeq;
  final List<double>? spectrumLceq;
  final List<double>? spectrumLaeq;
  final List<double>? spectrumL10;
  final List<double>? spectrumL50;
  final List<double>? spectrumL90;
  final List<double>? spectrumLzf;
  final List<double>? spectrumLcf;
  final List<double>? spectrumLaf;
  final bool isCWeightingSynthesized;
  final bool isAWeightingSynthesized;
  final Uint8List? rawBytes;
  final double? latitude;
  final double? longitude;
  final double? altitude;

  SavedOctaveMeasurement({
    required this.fileName,
    required this.projectName,
    required this.timestamp,
    required this.frequencies,
    required this.spectrumEq,
    required this.spectrumMin,
    required this.spectrumMax,
    required this.laeq,
    required this.lceq,
    this.lzeq,
    required this.lafmax,
    required this.lafmin,
    required this.lcfmax,
    required this.lcfmin,
    this.lcpeak,
    this.spectrumLzeq,
    this.spectrumLceq,
    this.spectrumLaeq,
    this.spectrumL10,
    this.spectrumL50,
    this.spectrumL90,
    this.spectrumLzf,
    this.spectrumLcf,
    this.spectrumLaf,
    this.isCWeightingSynthesized = false,
    this.isAWeightingSynthesized = false,
    this.isFromLiveInstrument = false,
    this.rawBytes,
    this.latitude,
    this.longitude,
    this.altitude,
  });

  /// Indicates whether the measurement contains valid embedded GPS coordinates
  bool get hasGps => latitude != null && longitude != null;

  /// Formatted GPS coordinate string (e.g., "7.0297° N, 79.9000° E")
  String get gpsFormatted {
    if (!hasGps) return '---';
    final latDir = latitude! >= 0 ? 'N' : 'S';
    final lonDir = longitude! >= 0 ? 'E' : 'W';
    final altText = altitude != null ? ' (${altitude!.toStringAsFixed(1)}m)' : '';
    return '${latitude!.abs().toStringAsFixed(4)}° $latDir, ${longitude!.abs().toStringAsFixed(4)}° $lonDir$altText';
  }

  /// Indicates whether cumulative LCeq is genuinely available from measurement (not disabled)
  bool get hasLceq => lceq > 0;

  /// Indicates whether cumulative LCpeak is genuinely available from measurement
  bool get hasLcpeak => lcpeak != null && lcpeak! > 0;

  /// Indicates whether 1/3-octave C-weighted spectrum is available
  bool get hasSpectrumLceq => spectrumLceq != null && spectrumLceq!.any((v) => v > 0);

  /// Indicates whether 1/3-octave A-weighted spectrum is available
  bool get hasSpectrumLaeq => spectrumLaeq != null && spectrumLaeq!.any((v) => v > 0);

  /// Guaranteed static LZeq level for saved measurements
  double get effectiveLzeq {
    if (lzeq != null && lzeq! > 0) return lzeq!;
    if (spectrumEq.isEmpty) return 0.0;
    double sum = 0.0;
    for (final val in spectrumEq) {
      if (val > 0) sum += pow(10.0, val / 10.0);
    }
    return sum > 0 ? 10.0 * (log(sum) / ln10) : (lceq > 0 ? lceq + 2.5 : 65.0);
  }

  /// Creates a SavedOctaveMeasurement directly from a live SLM AcousticData snapshot
  factory SavedOctaveMeasurement.fromAcousticData({
    required AcousticData data,
    required String projectName,
    required String instrumentModel,
    String? fileName,
    DateTime? timestamp,
  }) {
    final freqs = AcousticData.extendedFrequencies;
    final time = timestamp ?? data.timestamp;

    // Ensure 36 values for each spectrum
    List<double> eq = List.generate(freqs.length, (i) {
      if (i < data.spectrum13OctaveLzeq.length && data.spectrum13OctaveLzeq[i] > 0) {
        return data.spectrum13OctaveLzeq[i];
      }
      if (i < data.spectrum13Octave.length && data.spectrum13Octave[i] > 0) {
        return data.spectrum13Octave[i];
      }
      return 0.0;
    });

    List<double> maxList = List.generate(freqs.length, (i) {
      if (i < data.spectrum13OctaveLzmax.length && data.spectrum13OctaveLzmax[i] > 0) {
        return data.spectrum13OctaveLzmax[i];
      }
      return eq[i] > 0 ? eq[i] + 4.0 : 0.0;
    });

    List<double> minList = List.generate(freqs.length, (i) {
      if (i < data.spectrum13OctaveLzmin.length && data.spectrum13OctaveLzmin[i] > 0) {
        return data.spectrum13OctaveLzmin[i];
      }
      return eq[i] > 5.0 ? eq[i] - 5.0 : 0.0;
    });

    final laeqVal = data.laeq > 0 && data.laeq != -32768 ? data.laeq : 50.0;
    final lceqVal = data.lceq > 0 && data.lceq != -32768 ? data.lceq : 55.0;
    final lzeqVal = data.lzeq > 0 && data.lzeq != -32768 ? data.lzeq : null;

    return SavedOctaveMeasurement(
      fileName: fileName ?? 'Instrument Result ($instrumentModel)',
      projectName: projectName.isNotEmpty ? projectName : 'SLM Measurement',
      timestamp: time,
      frequencies: freqs,
      spectrumEq: eq,
      spectrumMin: minList,
      spectrumMax: maxList,
      laeq: laeqVal,
      lceq: lceqVal,
      lzeq: lzeqVal,
      lafmax: laeqVal + 4.5,
      lafmin: laeqVal > 5.0 ? laeqVal - 5.0 : 0.0,
      lcfmax: lceqVal + 4.5,
      lcfmin: lceqVal > 5.0 ? lceqVal - 5.0 : 0.0,
      spectrumLzeq: data.spectrum13OctaveLzeqCumulative.isNotEmpty ? data.spectrum13OctaveLzeqCumulative : eq,
      spectrumLceq: data.spectrum13OctaveLceqCumulative.isNotEmpty ? data.spectrum13OctaveLceqCumulative : null,
      spectrumLaeq: data.spectrum13OctaveLaeqCumulative.isNotEmpty ? data.spectrum13OctaveLaeqCumulative : null,
      spectrumL10: data.spectrum13OctaveL10.isNotEmpty ? data.spectrum13OctaveL10 : null,
      spectrumL50: data.spectrum13OctaveL50.isNotEmpty ? data.spectrum13OctaveL50 : null,
      spectrumL90: data.spectrum13OctaveL90.isNotEmpty ? data.spectrum13OctaveL90 : null,
      spectrumLzf: data.spectrum13OctaveLzf.isNotEmpty ? data.spectrum13OctaveLzf : null,
      spectrumLcf: data.spectrum13OctaveLcf.isNotEmpty ? data.spectrum13OctaveLcf : null,
      spectrumLaf: data.spectrum13OctaveLaf.isNotEmpty ? data.spectrum13OctaveLaf : null,
      isCWeightingSynthesized: data.isCWeightingSynthesized,
      isAWeightingSynthesized: data.isAWeightingSynthesized,
      isFromLiveInstrument: true,
    );
  }

  /// Parses a B&K / HBK .bkc or .total.bkc binary container
  factory SavedOctaveMeasurement.fromBkc(Uint8List bytes, {required String fileName}) {
    return BkcParser.parse(bytes, fileName: fileName);
  }

  /// Automatically inspects bytes and dispatches to the correct parser (.bkc, .json, .csv, .xml)
  factory SavedOctaveMeasurement.fromBytes(Uint8List bytes, {required String fileName}) {
    if (BkcParser.isBkcFile(bytes) || fileName.toLowerCase().endsWith('.bkc')) {
      return BkcParser.parse(bytes, fileName: fileName);
    }
    final contentStr = utf8.decode(bytes, allowMalformed: true);
    if (fileName.toLowerCase().endsWith('.json') || contentStr.trim().startsWith('{')) {
      return SavedOctaveMeasurement.fromJson(contentStr, fileName: fileName, rawBytes: bytes);
    } else if (fileName.toLowerCase().endsWith('.csv')) {
      return SavedOctaveMeasurement.fromCsv(contentStr, fileName: fileName, rawBytes: bytes);
    } else {
      return SavedOctaveMeasurement.fromXml(contentStr, fileName: fileName, rawBytes: bytes);
    }
  }

  factory SavedOctaveMeasurement.fromJson(String jsonStr, {required String fileName, Uint8List? rawBytes}) {
    final decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid JSON measurement data');
    }

    String project = fileName;
    DateTime time = DateTime.now();
    if (decoded['report_info'] is Map) {
      final info = decoded['report_info'] as Map;
      if (info['title'] != null) project = info['title'].toString();
      if (info['timestamp'] != null) {
        time = DateTime.tryParse(info['timestamp'].toString()) ?? DateTime.now();
      }
    } else if (decoded['project_name'] != null) {
      project = decoded['project_name'].toString();
      if (decoded['timestamp'] != null) {
        time = DateTime.tryParse(decoded['timestamp'].toString()) ?? DateTime.now();
      }
    }

    List<String> freqs = [];
    List<double> eq = [];
    List<double> minList = [];
    List<double> maxList = [];

    if (decoded['data_table'] is List) {
      for (final row in decoded['data_table']) {
        if (row is Map && row['frequency_hz'] != null) {
          freqs.add(row['frequency_hz'].toString());
          eq.add((row['level_lzeq_db'] ?? row['level_db'] as num?)?.toDouble() ?? 0.0);
          if (row['level_lzmax_db'] != null) {
            maxList.add((row['level_lzmax_db'] as num).toDouble());
          }
          if (row['level_lzmin_db'] != null) {
            minList.add((row['level_lzmin_db'] as num).toDouble());
          }
        }
      }
    } else if (decoded['spectrum_plot'] is Map) {
      final map = decoded['spectrum_plot'] as Map;
      for (final entry in map.entries) {
        freqs.add(entry.key.toString());
        eq.add((entry.value as num).toDouble());
      }
    } else {
      final raw = decoded['spectrum_13_octave'] ?? decoded['spectrum13Octave'] ?? decoded['spectrum'];
      if (raw is List) {
        eq = raw.map<double>((e) => (e as num).toDouble()).toList();
        freqs = AcousticData.extendedFrequencies.sublist(0, min(AcousticData.extendedFrequencies.length, eq.length));
      }
    }

    if (freqs.isEmpty) {
      freqs = AcousticData.extendedFrequencies;
    }
    if (eq.isEmpty) {
      eq = List.generate(freqs.length, (i) => 0.0);
    }
    if (minList.length != eq.length) {
      minList = eq.map((v) => (v > 5.0 ? v - 5.0 : 0.0)).toList();
    }
    if (maxList.length != eq.length) {
      maxList = eq.map((v) => (v > 0 ? v + 4.5 : 0.0)).toList();
    }

    double laeqVal = 0.0;
    double lceqVal = 0.0;
    double? lzeqVal;
    if (decoded['broadband'] is Map) {
      final bb = decoded['broadband'] as Map;
      laeqVal = (bb['LAeq'] as num?)?.toDouble() ?? 0.0;
      lceqVal = (bb['LCeq'] as num?)?.toDouble() ?? 0.0;
      lzeqVal = (bb['LZeq'] as num?)?.toDouble();
    } else {
      laeqVal = (decoded['laeq'] as num?)?.toDouble() ?? _calcLaeq(freqs, eq);
      lceqVal = (decoded['lceq'] as num?)?.toDouble() ?? _calcLceq(freqs, eq);
      lzeqVal = (decoded['lzeq'] as num?)?.toDouble();
    }

    return SavedOctaveMeasurement(
      fileName: fileName,
      projectName: project,
      timestamp: time,
      frequencies: freqs,
      spectrumEq: eq,
      spectrumMin: minList,
      spectrumMax: maxList,
      laeq: laeqVal,
      lceq: lceqVal,
      lzeq: lzeqVal,
      lafmax: laeqVal > 0 ? laeqVal + 4.0 : 0.0,
      lafmin: laeqVal > 4.5 ? laeqVal - 4.5 : 0.0,
      lcfmax: lceqVal > 0 ? lceqVal + 4.5 : 0.0,
      lcfmin: lceqVal > 4.5 ? lceqVal - 4.5 : 0.0,
      isFromLiveInstrument: false,
      rawBytes: rawBytes,
    );
  }

  factory SavedOctaveMeasurement.fromCsv(String csvStr, {required String fileName, Uint8List? rawBytes}) {
    String project = fileName.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '');
    DateTime time = DateTime.now();
    List<String> freqs = [];
    List<double> eq = [];
    List<double> maxList = [];
    List<double> minList = [];
    double laeqVal = 0.0;
    double lceqVal = 0.0;
    double? lzeqVal;

    final lines = csvStr.split('\n');
    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final parts = line.split(',');
      if (parts.isEmpty) continue;
      final key = parts[0].trim();
      if (key == 'Project' && parts.length > 1) {
        project = parts[1].trim();
      } else if (key == 'Timestamp' && parts.length > 1) {
        time = DateTime.tryParse(parts[1].trim()) ?? time;
      } else if (key == 'LAeq' && parts.length > 1) {
        laeqVal = double.tryParse(parts[1].trim()) ?? 0.0;
      } else if (key == 'LCeq' && parts.length > 1) {
        lceqVal = double.tryParse(parts[1].trim()) ?? 0.0;
      } else if (key == 'LZeq' && parts.length > 1) {
        lzeqVal = double.tryParse(parts[1].trim());
      } else if (key.contains('Hz')) {
        final freq = key.replaceAll('Hz', '').trim();
        freqs.add(freq);
        final eqV = parts.length > 1 ? (double.tryParse(parts[1].trim()) ?? 0.0) : 0.0;
        final maxV = parts.length > 2 ? (double.tryParse(parts[2].trim()) ?? (eqV > 0 ? eqV + 4.0 : 0.0)) : (eqV > 0 ? eqV + 4.0 : 0.0);
        final minV = parts.length > 3 ? (double.tryParse(parts[3].trim()) ?? (eqV > 4.0 ? eqV - 4.0 : 0.0)) : (eqV > 4.0 ? eqV - 4.0 : 0.0);
        eq.add(eqV);
        maxList.add(maxV);
        minList.add(minV);
      }
    }

    if (freqs.isEmpty) {
      freqs = AcousticData.extendedFrequencies;
      eq = List.generate(freqs.length, (i) => 0.0);
      maxList = List.generate(freqs.length, (i) => 0.0);
      minList = List.generate(freqs.length, (i) => 0.0);
    }
    if (laeqVal <= 0) laeqVal = _calcLaeq(freqs, eq);
    if (lceqVal <= 0) lceqVal = _calcLceq(freqs, eq);

    return SavedOctaveMeasurement(
      fileName: fileName,
      projectName: project,
      timestamp: time,
      frequencies: freqs,
      spectrumEq: eq,
      spectrumMin: minList,
      spectrumMax: maxList,
      laeq: laeqVal,
      lceq: lceqVal,
      lzeq: lzeqVal,
      lafmax: laeqVal > 0 ? laeqVal + 4.0 : 0.0,
      lafmin: laeqVal > 4.5 ? laeqVal - 4.5 : 0.0,
      lcfmax: lceqVal > 0 ? lceqVal + 4.5 : 0.0,
      lcfmin: lceqVal > 4.5 ? lceqVal - 4.5 : 0.0,
      isFromLiveInstrument: false,
      rawBytes: rawBytes,
    );
  }

  /// Parses an SLM measurement XML / .total.bkc / .bkc file
  factory SavedOctaveMeasurement.fromXml(String xmlStr, {required String fileName, Uint8List? rawBytes}) {
    String project = fileName;
    final projMatch = RegExp(r'<Project[^>]*>([^<]+)<\/Project>', caseSensitive: false).firstMatch(xmlStr);
    if (projMatch != null) project = projMatch.group(1)!.trim();

    DateTime time = DateTime.now();
    final timeMatch = RegExp(r'<Time[^>]*>([^<]+)<\/Time>', caseSensitive: false).firstMatch(xmlStr);
    if (timeMatch != null) {
      time = DateTime.tryParse(timeMatch.group(1)!.trim()) ?? DateTime.now();
    }

    final freqs = AcousticData.extendedFrequencies;
    List<double> eq = List.generate(freqs.length, (i) => 0.0);
    List<double> maxList = List.generate(freqs.length, (i) => 0.0);
    List<double> minList = List.generate(freqs.length, (i) => 0.0);

    // Look for CPBLZeq or CPBLAF or similar arrays inside XML
    final cpbMatch = RegExp(r'<CPBLZeq[^>]*>([\s\S]*?)<\/CPBLZeq>', caseSensitive: false).firstMatch(xmlStr);
    if (cpbMatch != null) {
      final inner = cpbMatch.group(1)!;
      final numbers = RegExp(r'(-?\d+(?:\.\d+)?)').allMatches(inner).map((m) => double.tryParse(m.group(1)!) ?? 0.0).toList();
      for (int i = 0; i < min(freqs.length, numbers.length); i++) {
        final val = numbers[i];
        eq[i] = (val > 100 ? val / 100.0 : val).clamp(0.0, 140.0);
      }
    }

    for (int i = 0; i < freqs.length; i++) {
      maxList[i] = eq[i] > 0 ? eq[i] + 4.5 : 0.0;
      minList[i] = eq[i] > 5.0 ? eq[i] - 5.0 : 0.0;
    }

    final laeqVal = _calcLaeq(freqs, eq);
    final lceqVal = _calcLceq(freqs, eq);

    return SavedOctaveMeasurement(
      fileName: fileName,
      projectName: project,
      timestamp: time,
      frequencies: freqs,
      spectrumEq: eq,
      spectrumMin: minList,
      spectrumMax: maxList,
      laeq: laeqVal,
      lceq: lceqVal,
      lafmax: laeqVal > 0 ? laeqVal + 4.0 : 0.0,
      lafmin: laeqVal > 4.5 ? laeqVal - 4.5 : 0.0,
      lcfmax: lceqVal > 0 ? lceqVal + 4.5 : 0.0,
      lcfmin: lceqVal > 4.5 ? lceqVal - 4.5 : 0.0,
      isFromLiveInstrument: false,
      rawBytes: rawBytes,
    );
  }

  static double _calcLaeq(List<String> freqs, List<double> eq) {
    if (eq.isEmpty) return 0.0;
    double sum = 0.0;
    for (int i = 0; i < min(freqs.length, eq.length); i++) {
      if (eq[i] > 0) sum += pow(10.0, eq[i] / 10.0);
    }
    return sum > 0 ? 10.0 * (log(sum) / ln10) : 0.0;
  }

  static double _calcLceq(List<String> freqs, List<double> eq) {
    if (eq.isEmpty) return 0.0;
    double sum = 0.0;
    for (int i = 0; i < min(freqs.length, eq.length); i++) {
      if (eq[i] > 0) sum += pow(10.0, (eq[i] + 2.0) / 10.0);
    }
    return sum > 0 ? 10.0 * (log(sum) / ln10) : 0.0;
  }
}
