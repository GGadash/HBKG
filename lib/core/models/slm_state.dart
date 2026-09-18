enum SlmMeasurementState {
  idle,
  measuring,
  paused,
  stopped,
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
    this.model = 'HBK 2255',
    this.serialNumber = '2255-001928',
    this.firmwareVersion = 'v2.4.1',
    this.ipAddress = '192.168.137.178',
    this.batteryPercent = 92,
    this.isExternalPower = true,
    this.storagePercent = 74,
    this.activeProfile = 'SLM Basic',
  });

  static const SlmDeviceInfo demo = SlmDeviceInfo(
    model: 'HBK 2255 (Simulated)',
    serialNumber: 'SIM-2255-DEMO',
    firmwareVersion: 'v2.4.1-demo',
    ipAddress: '127.0.0.1',
    batteryPercent: 100,
    isExternalPower: true,
    storagePercent: 88,
    activeProfile: 'Standard Broadband',
  );
}
