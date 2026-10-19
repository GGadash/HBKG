enum SlmMeasurementState {
  /// Standby, empty measurement buffer, ready for new measurement ("Activated")
  activated,

  /// Actively measuring, accumulating integrated LZeq/LAeq ("Running")
  running,

  /// Measurement paused, can be resumed, static cumulative metrics ("Paused")
  paused,

  /// Measurement stopped, completed measurement results loaded and visible on screen ("ResultMeasured")
  resultMeasured;

  // Backward-compatible aliases:
  static const SlmMeasurementState idle = SlmMeasurementState.activated;
  static const SlmMeasurementState measuring = SlmMeasurementState.running;
  static const SlmMeasurementState stopped = SlmMeasurementState.resultMeasured;

  bool get isMeasuring => this == SlmMeasurementState.running;
  bool get isPaused => this == SlmMeasurementState.paused;
  bool get isResultMeasured => this == SlmMeasurementState.resultMeasured;
  bool get isActivated => this == SlmMeasurementState.activated;
  bool get hasLoadedResults =>
      this == SlmMeasurementState.resultMeasured ||
      this == SlmMeasurementState.paused ||
      this == SlmMeasurementState.running;
}

enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
  demo,
}

class SlmDeviceInfo {
  final String model;
  final String serialNumber;
  final String firmwareVersion;
  final String ipAddress;
  final int batteryPercent;
  final bool isExternalPower;
  final int storagePercent;
  final String activeProfile;

  const SlmDeviceInfo({
    required this.model,
    required this.serialNumber,
    required this.firmwareVersion,
    required this.ipAddress,
    this.batteryPercent = 100,
    this.isExternalPower = true,
    this.storagePercent = 100,
    this.activeProfile = 'Default',
  });

  static const SlmDeviceInfo empty = SlmDeviceInfo(
    model: 'No Instrument Connected',
    serialNumber: 'None',
    firmwareVersion: 'N/A',
    ipAddress: '0.0.0.0',
    batteryPercent: 0,
    isExternalPower: false,
    storagePercent: 0,
    activeProfile: 'None',
  );

  static const SlmDeviceInfo demo = SlmDeviceInfo(
    model: 'HBK 2255 (Simulated)',
    serialNumber: 'SIM-2255-DEMO',
    firmwareVersion: 'v2.4.1-demo',
    ipAddress: '127.0.0.1',
    batteryPercent: 100,
    isExternalPower: true,
    storagePercent: 88,
    activeProfile: 'Realistic Demo',
  );
}
