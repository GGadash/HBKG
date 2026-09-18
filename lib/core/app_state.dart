import 'dart:async';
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

  ConnectionStatus _connectionStatus = ConnectionStatus.demo;
  SlmMeasurementState _slmState = SlmMeasurementState.idle;
  SlmDeviceInfo _deviceInfo = SlmDeviceInfo.demo;

  AcousticData _latestData = AcousticData(
    timestamp: DateTime.now(),
    elapsedSeconds: 0,
    laf: 62.4,
    las: 62.0,
    lcpeak: 71.8,
    lzpeak: 74.2,
    laeq: 63.1,
    lceq: 68.5,
    lzeq: 70.9,
    spectrum13Octave: List.generate(31, (i) => 55.0 - (i * 0.8)),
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

    // Start Demo mode by default (without automatically logging)
    if (_connectionStatus == ConnectionStatus.demo) {
      demoEngine.start();
    }
  }

  void setDemoProfile(DemoProfile profile) {
    demoEngine.setProfile(profile);
    notifyListeners();
  }

  void setConnectionStatus(ConnectionStatus status, {SlmDeviceInfo? info}) {
    // If currently logging, auto-pause on source change per Section 66 Q2
    if (sessionManager.loggingState == LoggingState.logging) {
      sessionManager.pauseLogging();
    }

    _connectionStatus = status;
    if (status == ConnectionStatus.demo) {
      _deviceInfo = SlmDeviceInfo.demo;
      demoEngine.start();
    } else {
      demoEngine.stop();
      if (info != null) {
        _deviceInfo = info;
      }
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
