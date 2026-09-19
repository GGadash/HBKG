import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants/app_constants.dart';
import 'models/acoustic_data.dart';
import 'models/slm_state.dart';
import 'network/webxi_client.dart';
import 'session/session_manager.dart';
import 'simulation/demo_engine.dart';

class AppState extends ChangeNotifier {
  final SessionManager sessionManager;
  final DemoEngine demoEngine = DemoEngine();
  final WebXiClient webXiClient = WebXiClient();

  // Clean offline state by default (no assumed connection, no fake serials)
  ConnectionStatus _connectionStatus = ConnectionStatus.disconnected;
  SlmMeasurementState _slmState = SlmMeasurementState.idle;
  SlmDeviceInfo _deviceInfo = SlmDeviceInfo.empty;

  FrequencyMode _frequencyMode = FrequencyMode.extended; // Default: Extended (6.3 Hz to 20 kHz)

  AcousticData? _liveData;
  late AcousticData _demoData;
  Uint8List? _latestDisplayFrame;

  List<String> _recentIps = [];

  AppState({required this.sessionManager}) {
    _demoData = demoEngine.generateSample();
    _init();
  }

  ConnectionStatus get connectionStatus => _connectionStatus;
  SlmMeasurementState get slmState => _slmState;
  SlmDeviceInfo get deviceInfo => _deviceInfo;
  FrequencyMode get frequencyMode => _frequencyMode;
  List<String> get recentIps => List.unmodifiable(_recentIps);
  Uint8List? get latestDisplayFrame => _latestDisplayFrame;

  bool get isConnected => _connectionStatus == ConnectionStatus.connected;
  bool get isDemo => _connectionStatus == ConnectionStatus.demo;
  bool get isOffline => _connectionStatus == ConnectionStatus.disconnected;

  /// Provenance of the active data stream
  String get dataProvenance {
    if (isConnected) return '[SLM Live]';
    if (isDemo) return '[Demo Sim]';
    return '[Offline]';
  }

  /// Data exposed to the main dashboard/views.
  /// If disconnected, returns zeros/empty AcousticData (no fake data in main views).
  /// If connected, returns real SLM telemetry.
  /// If in demo mode, returns demo telemetry.
  AcousticData get latestData {
    if (isConnected) {
      return _liveData ?? AcousticData.empty;
    }
    if (isDemo) {
      return _demoData;
    }
    return AcousticData.empty;
  }

  /// Dedicated telemetry feed strictly for Demo Studio
  AcousticData get demoData => _demoData;

  void _init() async {
    final prefs = await SharedPreferences.getInstance();
    _recentIps = prefs.getStringList('recent_ips') ?? [AppConstants.defaultHintIp];

    // Wire WebXi client callbacks
    webXiClient.onDataReceived = (data) {
      _liveData = data;
      if (sessionManager.loggingState == LoggingState.logging) {
        sessionManager.recordData(data);
      }
      notifyListeners();
    };

    webXiClient.onDisplayFrameReceived = (bytes) {
      _latestDisplayFrame = bytes;
      notifyListeners();
    };

    webXiClient.onStateChanged = (state) {
      _slmState = state;
      notifyListeners();
    };

    webXiClient.onConnectionStatusChanged = (status) {
      if (status == ConnectionStatus.disconnected && _connectionStatus == ConnectionStatus.connected) {
        _connectionStatus = ConnectionStatus.disconnected;
        _deviceInfo = SlmDeviceInfo.empty;
        _latestDisplayFrame = null;
        notifyListeners();
      }
    };

    // Wire Demo Engine callback (runs when Demo Studio is active)
    demoEngine.onData = (data) {
      _demoData = data;
      if (isDemo) {
        if (sessionManager.loggingState == LoggingState.logging) {
          sessionManager.recordData(data);
        }
        notifyListeners();
      }
    };

    // Start demo generator for Demo Studio preview
    demoEngine.setProfile(DemoProfile.realistic);
    demoEngine.start();

    // Auto-connect probe to physically attached SLM (e.g. 192.168.137.178)
    if (_recentIps.isNotEmpty) {
      connectToSlm(_recentIps.first);
    }
  }

  void sendSlmKey(String key) {
    if (isConnected) {
      webXiClient.sendKey(key);
    }
  }

  Future<void> startPauseMeasurement() async {
    if (isConnected) {
      await webXiClient.startPause();
    } else if (isDemo) {
      final next = _slmState == SlmMeasurementState.measuring
          ? SlmMeasurementState.paused
          : SlmMeasurementState.measuring;
      setSlmMeasurementState(next);
    }
  }

  Future<void> stopMeasurement() async {
    if (isConnected) {
      await webXiClient.stop();
    } else if (isDemo) {
      setSlmMeasurementState(SlmMeasurementState.stopped);
    }
  }

  /// Real connection to physical instrument via Web-XI HTTP API
  Future<bool> connectToSlm(String ip, {int port = 80}) async {
    _connectionStatus = ConnectionStatus.connecting;
    notifyListeners();

    final info = await webXiClient.connect(host: ip, port: port);
    if (info != null) {
      _connectionStatus = ConnectionStatus.connected;
      _deviceInfo = info;
      await addRecentIp(ip);
      notifyListeners();
      return true;
    } else {
      _connectionStatus = ConnectionStatus.disconnected;
      _deviceInfo = SlmDeviceInfo.empty;
      _latestDisplayFrame = null;
      notifyListeners();
      return false;
    }
  }

  void disconnectFromSlm() {
    webXiClient.disconnect();
    _connectionStatus = ConnectionStatus.disconnected;
    _deviceInfo = SlmDeviceInfo.empty;
    _latestDisplayFrame = null;
    notifyListeners();
  }

  /// Explicitly enter or exit Demo mode
  void activateDemoMode() {
    if (isConnected) {
      webXiClient.disconnect();
    }
    _connectionStatus = ConnectionStatus.demo;
    _deviceInfo = SlmDeviceInfo.demo;
    demoEngine.start();
    notifyListeners();
  }

  void deactivateDemoMode() {
    _connectionStatus = ConnectionStatus.disconnected;
    _deviceInfo = SlmDeviceInfo.empty;
    notifyListeners();
  }

  void setDemoProfile(DemoProfile profile) {
    demoEngine.setProfile(profile);
    notifyListeners();
  }

  void setFrequencyMode(FrequencyMode mode) {
    _frequencyMode = mode;
    demoEngine.setFrequencyMode(mode);
    notifyListeners();
  }

  void setConnectionStatus(ConnectionStatus status, {SlmDeviceInfo? info}) {
    if (sessionManager.loggingState == LoggingState.logging) {
      sessionManager.pauseLogging();
    }

    _connectionStatus = status;
    if (info != null) {
      _deviceInfo = info;
    } else if (status == ConnectionStatus.disconnected) {
      _deviceInfo = SlmDeviceInfo.empty;
    } else if (status == ConnectionStatus.demo) {
      _deviceInfo = SlmDeviceInfo.demo;
    }
    notifyListeners();
  }

  void setSlmMeasurementState(SlmMeasurementState state) {
    _slmState = state;
    if (isConnected) {
      // Trigger WebXi action
      final action = state == SlmMeasurementState.measuring
          ? 'Start'
          : (state == SlmMeasurementState.paused ? 'Pause' : 'Stop');
      webXiClient.sendAction(action);
    }
    notifyListeners();
  }

  Future<void> addRecentIp(String ip) async {
    final cleanIp = ip.trim();
    if (cleanIp.isEmpty) return;
    _recentIps.remove(cleanIp);
    _recentIps.insert(0, cleanIp);
    if (_recentIps.length > 5) _recentIps.removeLast();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recent_ips', _recentIps);
    notifyListeners();
  }

  @override
  void dispose() {
    demoEngine.stop();
    webXiClient.disconnect();
    super.dispose();
  }
}
