import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants/app_constants.dart';
import 'models/acoustic_data.dart';
import 'models/slm_state.dart';
import 'session/session_manager.dart';
import 'simulation/demo_engine.dart';

class AppState extends ChangeNotifier {
  final SessionManager sessionManager;
  final DemoEngine demoEngine = DemoEngine();

  // SLM mode is default per user direction
  ConnectionStatus _connectionStatus = ConnectionStatus.connected;
  SlmMeasurementState _slmState = SlmMeasurementState.idle;
  SlmDeviceInfo _deviceInfo = const SlmDeviceInfo(
    model: AppConstants.defaultInstrumentLabel,
    serialNumber: 'HBK-2255-001928',
    firmwareVersion: 'v2.4.1',
    ipAddress: AppConstants.defaultHintIp,
  );

  FrequencyMode _frequencyMode = FrequencyMode.extended; // Default: Extended (6.3 Hz to 20 kHz)

  AcousticData _latestData = AcousticData(
    timestamp: DateTime.now(),
    elapsedSeconds: 0,
    laf: 62.4,
    las: 62.0,
    lai: 63.8,
    lcpeak: 71.8,
    lzpeak: 74.2,
    laeq: 63.1,
    lafeq: 63.1,
    laieq: 65.2,
    lceq: 68.5,
    lzeq: 70.9,
    spectrum13Octave: List.generate(36, (i) => 58.0 - (i * 0.9)),
    isSimulated: true,
  );

  List<String> _recentIps = [];

  AppState({required this.sessionManager}) {
    _init();
  }

  ConnectionStatus get connectionStatus => _connectionStatus;
  SlmMeasurementState get slmState => _slmState;
  SlmDeviceInfo get deviceInfo => _deviceInfo;
  AcousticData get latestData => _latestData;
  FrequencyMode get frequencyMode => _frequencyMode;
  List<String> get recentIps => List.unmodifiable(_recentIps);
  bool get isDemo => _connectionStatus == ConnectionStatus.demo;

  void _init() async {
    final prefs = await SharedPreferences.getInstance();
    _recentIps = prefs.getStringList('recent_ips') ?? [AppConstants.defaultHintIp];

    demoEngine.onData = (data) {
      _latestData = data;
      sessionManager.recordData(data);
      notifyListeners();
    };

    // Realistic demo generator runs background data feed
    demoEngine.start();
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
    }
    notifyListeners();
  }

  void setSlmMeasurementState(SlmMeasurementState state) {
    _slmState = state;
    notifyListeners();
  }

  Future<void> addRecentIp(String ip) async {
    if (!_recentIps.contains(ip)) {
      _recentIps.insert(0, ip);
      if (_recentIps.length > 5) _recentIps.removeLast();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('recent_ips', _recentIps);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    demoEngine.stop();
    super.dispose();
  }
}
