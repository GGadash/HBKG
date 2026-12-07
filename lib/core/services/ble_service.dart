import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// Bluetooth Low Energy (BLE) service for discovering HBK 2255 / B&K 2245
/// instruments, managing wireless connection, and transmitting Assisted-GPS (A-GPS).
class BleService extends ChangeNotifier {
  static final BleService instance = BleService._internal();
  BleService._internal() {
    _init();
  }

  bool _isSupported = false;
  bool _isScanning = false;
  BluetoothAdapterState _adapterState = BluetoothAdapterState.unknown;
  BluetoothDevice? _connectedDevice;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  List<ScanResult> _scanResults = [];
  String? _statusMessage;
  bool _isTransmittingAgps = false;

  bool get isSupported => _isSupported;
  bool get isScanning => _isScanning;
  BluetoothAdapterState get adapterState => _adapterState;
  bool get isBluetoothOn => _adapterState == BluetoothAdapterState.on;
  BluetoothDevice? get connectedDevice => _connectedDevice;
  bool get isConnected => _connectedDevice != null;
  List<ScanResult> get scanResults => List.unmodifiable(_scanResults);
  String? get statusMessage => _statusMessage;
  bool get isTransmittingAgps => _isTransmittingAgps;

  void _init() {
    try {
      FlutterBluePlus.isSupported.then((supported) {
        _isSupported = supported;
        notifyListeners();
      }).catchError((e) {
        _isSupported = false;
      });
    } catch (_) {
      _isSupported = false;
    }

    try {
      _adapterSub = FlutterBluePlus.adapterState.listen(
        (state) {
          _adapterState = state;
          notifyListeners();
        },
        onError: (_) {},
      );
    } catch (_) {}

    try {
      FlutterBluePlus.isScanning.listen(
        (scanning) {
          _isScanning = scanning;
          notifyListeners();
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  /// Request operating system to turn on Bluetooth radio
  Future<bool> turnOnBluetooth() async {
    try {
      if (Platform.isAndroid) {
        await FlutterBluePlus.turnOn();
        return true;
      }
      return false;
    } catch (e) {
      _statusMessage = 'Could not enable Bluetooth: $e';
      notifyListeners();
      return false;
    }
  }

  /// Scan for nearby Bluetooth Low Energy devices, prioritizing HBK 2255 & B&K 2245
  Future<void> startScan({Duration timeout = const Duration(seconds: 12)}) async {
    if (_isScanning) return;
    _scanResults = [];
    _statusMessage = 'Scanning for HBK 2255 & B&K 2245 instruments...';
    notifyListeners();

    try {
      _scanSub?.cancel();
      _scanSub = FlutterBluePlus.scanResults.listen((results) {
        // Sort: HBK / BK instruments first, then by signal strength (RSSI)
        final sorted = List<ScanResult>.from(results);
        sorted.sort((a, b) {
          final isHbkA = _isHbkDevice(a.device.platformName) ? 1 : 0;
          final isHbkB = _isHbkDevice(b.device.platformName) ? 1 : 0;
          if (isHbkA != isHbkB) {
            return isHbkB.compareTo(isHbkA);
          }
          return b.rssi.compareTo(a.rssi);
        });
        _scanResults = sorted;
        notifyListeners();
      });

      await FlutterBluePlus.startScan(timeout: timeout);
      _statusMessage = 'Scan completed. Found ${_scanResults.length} devices.';
    } catch (e) {
      _statusMessage = 'Scan error: $e';
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  /// Stop current active scan
  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
      _scanSub?.cancel();
      _isScanning = false;
      _statusMessage = 'Scan stopped.';
      notifyListeners();
    } catch (e) {
      debugPrint('Stop scan error: $e');
    }
  }

  /// Connect to physical SLM device over Bluetooth LE
  Future<bool> connectToDevice(BluetoothDevice device) async {
    try {
      _statusMessage = 'Connecting to ${device.platformName}...';
      notifyListeners();

      await stopScan();
      await device.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 10),
        autoConnect: false,
      );
      _connectedDevice = device;
      _statusMessage = 'Connected to ${device.platformName} via BLE';
      notifyListeners();

      // Monitor connection state
      device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _connectedDevice = null;
          _isTransmittingAgps = false;
          _statusMessage = 'Disconnected from BLE device';
          notifyListeners();
        }
      });

      return true;
    } catch (e) {
      _statusMessage = 'Failed to connect via BLE: $e';
      _connectedDevice = null;
      notifyListeners();
      return false;
    }
  }

  /// Disconnect from current BLE device
  Future<void> disconnectDevice() async {
    if (_connectedDevice == null) return;
    try {
      await _connectedDevice!.disconnect();
      _connectedDevice = null;
      _isTransmittingAgps = false;
      _statusMessage = 'Disconnected';
      notifyListeners();
    } catch (e) {
      debugPrint('Disconnect error: $e');
    }
  }

  /// Broadcast phone/host GPS fix to SLM over BLE GATT characteristics
  Future<bool> transmitAgps({
    required double latitude,
    required double longitude,
    double altitude = 0.0,
    double accuracy = 5.0,
  }) async {
    if (_connectedDevice == null) return false;
    try {
      _isTransmittingAgps = true;
      notifyListeners();

      final services = await _connectedDevice!.discoverServices();
      for (final service in services) {
        for (final char in service.characteristics) {
          if (char.properties.write || char.properties.writeWithoutResponse) {
            // Encode binary GPS fix payload: Little-endian float64 Lat, Lon, Alt
            final byteData = ByteData(24);
            byteData.setFloat64(0, latitude, Endian.little);
            byteData.setFloat64(8, longitude, Endian.little);
            byteData.setFloat64(16, altitude, Endian.little);

            await char.write(byteData.buffer.asUint8List(), withoutResponse: char.properties.writeWithoutResponse);
            _statusMessage = 'A-GPS fix transmitted to SLM (${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)})';
            notifyListeners();
            return true;
          }
        }
      }
      return false;
    } catch (e) {
      debugPrint('A-GPS BLE transmit error: $e');
      return false;
    } finally {
      _isTransmittingAgps = false;
      notifyListeners();
    }
  }

  bool _isHbkDevice(String name) {
    final lower = name.toLowerCase();
    return lower.contains('2255') ||
        lower.contains('2245') ||
        lower.contains('hbk') ||
        lower.contains('b&k') ||
        lower.contains('slm');
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    _adapterSub?.cancel();
    super.dispose();
  }
}
