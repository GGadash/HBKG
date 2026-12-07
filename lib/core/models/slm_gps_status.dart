/// Status representation of the physical Sound Level Meter's internal
/// GNSS/GPS hardware receiver and synchronization state.
class SlmGpsStatus {
  /// The clock source currently in use by the meter.
  /// 0: Unknown, 1: Init, 2: Step, 3: Local, 4: GPS, 5: GPS_PPS, 6: Internet NTP server
  final int clockSource;

  /// Hardware Latitude recorded by the meter's internal GNSS chip (null if no fix).
  final double? latitude;

  /// Hardware Longitude recorded by the meter's internal GNSS chip (null if no fix).
  final double? longitude;

  /// Hardware Altitude in meters (null if no fix).
  final double? altitude;

  /// Estimated horizontal/vertical precision in meters (null if no fix).
  final double? precision;

  /// True if the physical meter has active satellite lock (ClockSource 4 or 5 and valid coordinates).
  final bool isLocked;

  const SlmGpsStatus({
    required this.clockSource,
    this.latitude,
    this.longitude,
    this.altitude,
    this.precision,
    required this.isLocked,
  });

  /// Name of the clock source.
  String get clockSourceName {
    switch (clockSource) {
      case 4:
        return 'GPS Satellite';
      case 5:
        return 'GPS PPS Locked';
      case 6:
        return 'Internet NTP Server';
      case 3:
        return 'Local Oscillator';
      case 2:
        return 'Step Synchronized';
      case 1:
        return 'Initializing';
      default:
        return 'Unknown / Free Running';
    }
  }

  /// Formatted coordinates string.
  String get coordinatesFormatted {
    if (latitude == null || longitude == null) return 'No Satellite Fix (Indoors)';
    final latDir = latitude! >= 0 ? 'N' : 'S';
    final lonDir = longitude! >= 0 ? 'E' : 'W';
    final altText = altitude != null ? ' (${altitude!.toStringAsFixed(1)}m)' : '';
    final precText = precision != null ? ' ±${precision!.toStringAsFixed(1)}m' : '';
    return '${latitude!.abs().toStringAsFixed(5)}° $latDir, ${longitude!.abs().toStringAsFixed(5)}° $lonDir$altText$precText';
  }
}
