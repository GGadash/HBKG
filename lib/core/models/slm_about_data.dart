import 'dart:math';

/// Representation of the hardware configuration, transducer status, and
/// internal GPS position returned by the physical SLM's "About Data" screen
/// (/WebXi/Applications/SLM/Outputs).
class SlmAboutData {
  static const double dblMaxConstant = -1.7976931348623157e+308;

  final String serialNumber;
  final String hardwareVersion;
  final String softwareVersion;
  final String timeZone;
  final DateTime? slmTime;
  final String transducer;
  final double sensitivity;
  final String calibratedDate;

  final double? latitude;
  final double? longitude;
  final double? altitude;
  final double? latitudePrecision;
  final double? longitudePrecision;
  final double? altitudePrecision;

  const SlmAboutData({
    required this.serialNumber,
    required this.hardwareVersion,
    required this.softwareVersion,
    required this.timeZone,
    this.slmTime,
    required this.transducer,
    required this.sensitivity,
    required this.calibratedDate,
    this.latitude,
    this.longitude,
    this.altitude,
    this.latitudePrecision,
    this.longitudePrecision,
    this.altitudePrecision,
  });

  /// Factory from Web-XI Outputs JSON: `/WebXi/Applications/SLM/Outputs`
  factory SlmAboutData.fromJson(Map<String, dynamic> json) {
    DateTime? parsedSlmTime;
    final slmTimeVal = json['SLMTime'];
    if (slmTimeVal is num && slmTimeVal > 0) {
      // Unix timestamp in seconds
      parsedSlmTime = DateTime.fromMillisecondsSinceEpoch(slmTimeVal.toInt() * 1000);
    } else if (slmTimeVal is String) {
      parsedSlmTime = DateTime.tryParse(slmTimeVal);
    }

    double? parseDbl(dynamic val) {
      if (val is num) return val.toDouble();
      if (val is String) return double.tryParse(val);
      return null;
    }

    return SlmAboutData(
      serialNumber: json['SerialNumber']?.toString() ?? '---',
      hardwareVersion: json['HWVersion']?.toString() ?? '---',
      softwareVersion: json['SWVersion']?.toString() ?? '---',
      timeZone: json['TimeZone']?.toString() ?? '---',
      slmTime: parsedSlmTime,
      transducer: json['Transducer']?.toString() ?? '---',
      sensitivity: parseDbl(json['Sensitivity']) ?? 0.0,
      calibratedDate: json['Calibrated']?.toString() ?? '---',
      latitude: parseDbl(json['Latitude']),
      longitude: parseDbl(json['Longitude']),
      altitude: parseDbl(json['Altitude']),
      latitudePrecision: parseDbl(json['LatitudePrecision']),
      longitudePrecision: parseDbl(json['LongitudePrecision']),
      altitudePrecision: parseDbl(json['AltitudePrecision']),
    );
  }

  /// True if coordinates are valid, initialized, and within standard geographic ranges
  bool get hasValidGps {
    if (latitude == null || longitude == null) return false;
    if ((latitude! - dblMaxConstant).abs() < 1e+300) return false;
    if ((longitude! - dblMaxConstant).abs() < 1e+300) return false;
    return latitude!.abs() <= 90.0 && longitude!.abs() <= 180.0 && (latitude != 0.0 || longitude != 0.0);
  }

  /// Formatted Latitude (e.g. 6.927079° N or ---)
  String get formattedLatitude {
    if (!hasValidGps) return '---';
    final lat = latitude!;
    final dir = lat >= 0 ? 'N' : 'S';
    return '${lat.abs().toStringAsFixed(6)}° $dir';
  }

  /// Formatted Longitude (e.g. 79.861244° E or ---)
  String get formattedLongitude {
    if (!hasValidGps) return '---';
    final lon = longitude!;
    final dir = lon >= 0 ? 'E' : 'W';
    return '${lon.abs().toStringAsFixed(6)}° $dir';
  }

  /// Formatted Altitude (e.g. 15.0 m or ---)
  String get formattedAltitude {
    if (!hasValidGps || altitude == null) return '---';
    if ((altitude! - dblMaxConstant).abs() < 1e+300) return '---';
    return '${altitude!.toStringAsFixed(1)} m';
  }

  /// Formatted Precision (e.g. ± 5.0 m or ---)
  String get formattedPrecision {
    if (!hasValidGps || latitudePrecision == null) return '---';
    if ((latitudePrecision! - dblMaxConstant).abs() < 1e+300) return '---';
    return '± ${latitudePrecision!.toStringAsFixed(1)} m';
  }

  /// Formatted Sensitivity in mV/Pa and dB re 1 V/Pa
  String get formattedSensitivity {
    if (sensitivity <= 0) return '---';
    final mvPerPa = sensitivity * 1000.0;
    final dbRe1V = 20.0 * (log(sensitivity) / ln10);
    return '${mvPerPa.toStringAsFixed(2)} mV/Pa (${dbRe1V.toStringAsFixed(1)} dB re 1 V/Pa)';
  }

  /// Empty fallback instance
  static const SlmAboutData empty = SlmAboutData(
    serialNumber: '---',
    hardwareVersion: '---',
    softwareVersion: '---',
    timeZone: '---',
    transducer: '---',
    sensitivity: 0.0,
    calibratedDate: '---',
  );
}
