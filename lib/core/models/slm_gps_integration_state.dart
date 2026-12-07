/// Status enumerations defined according to the HBK 2255 Web-XI GPS Integration Guide.

/// 1. GPS Enabled: GPS setting state on the physical instrument.
enum GpsEnabledStatus {
  on,
  off,
  unknown,
}

/// 2. GPS Fix Acquired: State of acquired satellite fix in application.
enum GpsFixStatus {
  current,
  waiting,
  stale,
  unknown,
  unverified,
}

/// 3. GPS Coordinates Saved: Persistence state of coordinates relative to measurement.
enum GpsSavedStatus {
  savedInApp,
  savedInSlm,
  notSaved,
  unknown,
}

/// Source of the location fix.
enum GpsLocationSource {
  slmInternal,
  phoneBleAgps,
  phoneHostFallback,
  manualInput,
  none,
}

/// Immutable model representing the real-time state of the GPS integration
/// according to the HBK 2255 Web-XI Open Interface Specification.
class SlmGpsIntegrationState {
  static const double dblMaxConstant = -1.7976931348623157e+308;
  static const int staleAgeThresholdSeconds = 60; // 60s configurable app rule

  final double? latitude;
  final double? longitude;
  final double? altitude;
  final double? accuracyM;

  final String? measurementId;
  final GpsLocationSource source;
  final DateTime? positionTime;
  final DateTime? appCaptureTime;
  final bool fixVerified;

  final GpsEnabledStatus enabledStatus;
  final GpsSavedStatus savedStatus;

  final bool isRetrying;
  final int retryCountdownSeconds;

  const SlmGpsIntegrationState({
    this.latitude,
    this.longitude,
    this.altitude,
    this.accuracyM,
    this.measurementId,
    this.source = GpsLocationSource.none,
    this.positionTime,
    this.appCaptureTime,
    this.fixVerified = false,
    this.enabledStatus = GpsEnabledStatus.unknown,
    this.savedStatus = GpsSavedStatus.unknown,
    this.isRetrying = false,
    this.retryCountdownSeconds = 0,
  });

  /// Factory creating initial disconnected or empty state
  factory SlmGpsIntegrationState.initial() {
    return const SlmGpsIntegrationState(
      enabledStatus: GpsEnabledStatus.unknown,
      savedStatus: GpsSavedStatus.unknown,
    );
  }

  /// Whether coordinates are geographically valid
  bool get hasValidCoordinates {
    if (latitude == null || longitude == null) return false;
    if ((latitude! - dblMaxConstant).abs() < 1e+300) return false;
    if ((longitude! - dblMaxConstant).abs() < 1e+300) return false;
    if (latitude == 0.0 && longitude == 0.0) return false;
    return latitude!.abs() <= 90.0 && longitude!.abs() <= 180.0;
  }

  /// Elapsed age in seconds since the position was captured by the app
  int? get ageSeconds {
    if (appCaptureTime == null) return null;
    return DateTime.now().difference(appCaptureTime!).inSeconds;
  }

  /// True if fix was captured more than 60 seconds ago
  bool get isStale {
    final age = ageSeconds;
    if (age == null) return false;
    return age > staleAgeThresholdSeconds;
  }

  /// Evaluated Fix status based on connectivity, coordinates, and age
  GpsFixStatus get fixStatus {
    if (!hasValidCoordinates) {
      if (enabledStatus == GpsEnabledStatus.on) {
        return GpsFixStatus.waiting;
      }
      return GpsFixStatus.unknown;
    }
    if (isStale) {
      return GpsFixStatus.stale;
    }
    if (!fixVerified && source == GpsLocationSource.slmInternal) {
      return GpsFixStatus.unverified;
    }
    return GpsFixStatus.current;
  }

  /// Human-readable label for GPS Enabled status
  String get enabledStatusText {
    switch (enabledStatus) {
      case GpsEnabledStatus.on:
        return 'On';
      case GpsEnabledStatus.off:
        return 'Off';
      case GpsEnabledStatus.unknown:
        return 'Unknown';
    }
  }

  /// Human-readable label for GPS Fix status
  String get fixStatusText {
    switch (fixStatus) {
      case GpsFixStatus.current:
        return 'Current';
      case GpsFixStatus.waiting:
        return 'Waiting';
      case GpsFixStatus.stale:
        final age = ageSeconds;
        return age != null ? 'Stale (${age}s)' : 'Stale (>60s)';
      case GpsFixStatus.unverified:
        return 'Unverified';
      case GpsFixStatus.unknown:
        return 'Unknown';
    }
  }

  /// Human-readable label for Persistence status
  String get savedStatusText {
    switch (savedStatus) {
      case GpsSavedStatus.savedInApp:
        return 'Saved in App';
      case GpsSavedStatus.savedInSlm:
        return 'Saved in SLM';
      case GpsSavedStatus.notSaved:
        return 'Not Saved';
      case GpsSavedStatus.unknown:
        return 'Unknown';
    }
  }

  /// Human-readable label for Location Source
  String get sourceLabel {
    switch (source) {
      case GpsLocationSource.slmInternal:
        return 'SLM Internal GPS (Primary)';
      case GpsLocationSource.phoneBleAgps:
        return 'Phone A-GPS (BLE Stream)';
      case GpsLocationSource.phoneHostFallback:
        return 'Phone / Host GPS (Fallback)';
      case GpsLocationSource.manualInput:
        return 'Manual Coordinates';
      case GpsLocationSource.none:
        return 'None / Not Initialized';
    }
  }

  /// Formatted coordinates text
  String get formattedCoordinates {
    if (!hasValidCoordinates) return '--- (No Satellite Lock)';
    final lat = latitude!;
    final lon = longitude!;
    final latDir = lat >= 0 ? 'N' : 'S';
    final lonDir = lon >= 0 ? 'E' : 'W';
    return '${lat.abs().toStringAsFixed(6)}° $latDir, ${lon.abs().toStringAsFixed(6)}° $lonDir';
  }

  /// Formatted age string
  String get formattedAge {
    final age = ageSeconds;
    if (age == null) return '---';
    if (age < 5) return 'Just now';
    if (age < 60) return '${age}s ago';
    final mins = age ~/ 60;
    return '${mins}m ${age % 60}s ago';
  }

  /// CopyWith method for state updates
  SlmGpsIntegrationState copyWith({
    double? latitude,
    double? longitude,
    double? altitude,
    double? accuracyM,
    String? measurementId,
    GpsLocationSource? source,
    DateTime? positionTime,
    DateTime? appCaptureTime,
    bool? fixVerified,
    GpsEnabledStatus? enabledStatus,
    GpsSavedStatus? savedStatus,
    bool? isRetrying,
    int? retryCountdownSeconds,
  }) {
    return SlmGpsIntegrationState(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      altitude: altitude ?? this.altitude,
      accuracyM: accuracyM ?? this.accuracyM,
      measurementId: measurementId ?? this.measurementId,
      source: source ?? this.source,
      positionTime: positionTime ?? this.positionTime,
      appCaptureTime: appCaptureTime ?? this.appCaptureTime,
      fixVerified: fixVerified ?? this.fixVerified,
      enabledStatus: enabledStatus ?? this.enabledStatus,
      savedStatus: savedStatus ?? this.savedStatus,
      isRetrying: isRetrying ?? this.isRetrying,
      retryCountdownSeconds: retryCountdownSeconds ?? this.retryCountdownSeconds,
    );
  }
}
