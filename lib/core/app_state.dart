import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'constants/app_constants.dart';
import 'models/acoustic_data.dart';
import 'models/app_metadata.dart';
import 'models/marker_model.dart';
import 'models/saved_octave_measurement.dart';
import 'models/slm_file_item.dart';
import 'models/slm_state.dart';
import 'network/webxi_client.dart';
import 'session/session_manager.dart';
import 'simulation/demo_engine.dart';
import 'utils/storage_service.dart';
import '../theme/hbkg_style.dart';



class AppState extends ChangeNotifier {
  final SessionManager sessionManager;
  final DemoEngine demoEngine = DemoEngine();
  final WebXiClient webXiClient = WebXiClient();
  final MarkerEngine markerEngine = MarkerEngine();

  // Keypad Safety Interlock: Disarmed by default upon connection
  bool _isKeypadArmed = false;

  // Clean offline state by default (no assumed connection, no fake serials)
  ConnectionStatus _connectionStatus = ConnectionStatus.disconnected;
  SlmMeasurementState _slmState = SlmMeasurementState.idle;
  SlmDeviceInfo _deviceInfo = SlmDeviceInfo.empty;

  FrequencyMode _frequencyMode = FrequencyMode.extended; // Default: Extended (6.3 Hz to 20 kHz)

  AcousticData? _liveData;
  late AcousticData _demoData;
  Uint8List? _latestDisplayFrame;

  List<String> _recentIps = [];

  // Default SLM Screen Settings (configured in Settings tab)
  double _defaultScreenZoom = 2.0; // Default 200%
  String _defaultResampleMethod = 'auto'; // Default Smart Auto

  // Default MP4 / Video Recording Settings (configured in Settings tab)
  String _defaultVideoContainer = 'MP4'; // MP4 / MKV / MOV
  String _defaultVideoPreset = 'Slow'; // Very Fast, Fast, Medium, Slow (Default), Very Slow
  String _defaultVideoProfile = 'Still Image (Optimized)'; // Still Image default
  String _defaultVideoRateControl = 'CRF'; // CRF / CQ
  double _defaultCrfQuality = 18.0; // 14 to 30, default 18
  double _defaultCqQuality = 16.0;  // 10 to 40, default 16
  String _defaultVideoFps = '4 FPS (1x Native Default)'; // 4 Hz SLM display refresh default

  // Default Audio Recording Settings (configured in Settings tab)
  bool _defaultEnableAudio = false; // Default: No Audio / Mute (disabled)
  String _defaultAudioCodec = 'AAC'; // AAC / Opus / FLAC
  String _defaultAudioQualityLevel = 'High Quality (Hi-Res)';
  double _defaultAudioCompressionEffort = 5.0; // 0 to 8 (Default: 5.0 middle compression effort)
  String _defaultAudioSampleRate = '48 kHz'; // Input, 96, 48, 44.1, 24, 16 kHz
  String _defaultAudioBitDepth = '24-bit'; // Input, 32-bit float, 24-bit, 16-bit
  double _defaultFlacCompression = 5.0; // 0 to 8 (Default: 5.0 middle compression)
  String _defaultFlacBitDepth = '24-bit';
  String _defaultFlacSampleRate = '48 kHz';

  String _defaultAacProfile = 'AAC-LC (Standard)';
  double _defaultAacBitrate = 192.0; // 64 to 320 kbps (Default: 192 kbps high quality)
  String _defaultAacMode = 'CBR (Constant)'; // CBR, VBR, ABR

  String _defaultOpusApplication = 'Audio / Music (Full Band)';
  double _defaultOpusBitrate = 128.0; // 32 to 256 kbps (Default: 128 kbps transparent stereo)
  String _defaultOpusFrameSize = '20 ms';
  String _defaultOpusRateControl = 'VBR (Variable)'; // VBR, Constrained VBR, CBR
  double _defaultOpusComplexity = 10.0; // 0 to 10 (Default: 10 max quality)

  // SLM Display Sleep & Power State Tracking
  bool _isScreenSleeping = false;
  SlmScreenDiagnosticResult? _lastScreenDiagnostic;
  bool _autoWakeOnScreenshot = true;
  bool _keepAwakeDuringRecording = true;
  Timer? _keepAwakeTimer;

  // Project Metadata & GPS State
  AppMetadata _metadata = const AppMetadata();
  String _fileNamePrefix = 'HBKG';

  // Default Working Folder & File Saving Policy
  String _defaultWorkingFolder = '';
  bool _confirmPathWhenSaving = false;

  // Real SLM Hardware Files Catalog
  List<SlmFileItem> _slmFiles = [];
  bool _isLoadingSlmFiles = false;
  String? _slmFilesError;

  // Real-Time Clock & Synchronization State
  bool _autoTimeSync = false;
  DateTime? _lastTimeSync;
  String? _timeSyncStatus;

  // GPS & Geotag Push State (Main Station GPS vs Annotation Geotag GPS)
  bool _autoPushGps = false;
  String? _lastMainGpsPushStatus;
  DateTime? _lastMainGpsPushTime;
  String? _lastAnnotationGpsPushStatus;
  DateTime? _lastAnnotationGpsPushTime;
  double _annotationGpsUncertainty = 5.0;
  String _annotationGpsNote = '';
  double? _annotationLat;
  double? _annotationLon;
  double? _annotationAlt;

  // Measurement Start Tracking (for relative acoustic marker time offsets)
  DateTime? _measurementStartAppTime;
  DateTime? _measurementStartSlmTime;

  // Active loaded measurement for Frequency Analysis (3/4 parameter saved mode)
  SavedOctaveMeasurement? _activeSavedMeasurement;

  // Customizable Dashboard Acoustic Parameters
  static const List<String> defaultDashboardParameters = [
    'LAeq',
    'LAF10',
    'LAF50',
    'LAF90',
    'LAIeq - LAFeq',
    'LCFeq - LAFeq',
    'LAF',
    'LAS',
    'LAI',
    'LCF',
    'LZF',
    'LAeq,t',
    'LCeq',
    'LZeq',
    'LCpeak,1s',
    'LCpeak',
    'LZpeak',
    'LAFmax',
    'LAFmin',
  ];

  List<String> _dashboardParameterOrder = List.of(defaultDashboardParameters);
  Set<String> _dashboardEnabledParameters = Set.of(defaultDashboardParameters);
  String _mobileParameterArrangement = 'auto'; // 'auto', '2x2', '3x3'

  List<String> get dashboardParameterOrder => List.unmodifiable(_dashboardParameterOrder);
  Set<String> get dashboardEnabledParameters => Set.unmodifiable(_dashboardEnabledParameters);
  String get mobileParameterArrangement => _mobileParameterArrangement;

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

  AppMetadata get metadata => _metadata;
  String get fileNamePrefix => _fileNamePrefix;

  String get defaultWorkingFolder => _defaultWorkingFolder;
  bool get confirmPathWhenSaving => _confirmPathWhenSaving;
  List<SlmFileItem> get slmFiles => List.unmodifiable(_slmFiles);
  bool get isLoadingSlmFiles => _isLoadingSlmFiles;
  String? get slmFilesError => _slmFilesError;
  SavedOctaveMeasurement? get activeSavedMeasurement => _activeSavedMeasurement;

  // Real-Time Clock & Synchronization getters
  bool get autoTimeSync => _autoTimeSync;
  DateTime? get lastTimeSync => _lastTimeSync;
  String? get timeSyncStatus => _timeSyncStatus;

  // GPS & Geotag Push getters
  bool get autoPushGps => _autoPushGps;
  String? get lastMainGpsPushStatus => _lastMainGpsPushStatus;
  DateTime? get lastMainGpsPushTime => _lastMainGpsPushTime;
  String? get lastAnnotationGpsPushStatus => _lastAnnotationGpsPushStatus;
  DateTime? get lastAnnotationGpsPushTime => _lastAnnotationGpsPushTime;
  double get annotationGpsUncertainty => _annotationGpsUncertainty;
  String get annotationGpsNote => _annotationGpsNote;
  double? get annotationLat => _annotationLat ?? _metadata.latitude;
  double? get annotationLon => _annotationLon ?? _metadata.longitude;
  double? get annotationAlt => _annotationAlt ?? _metadata.altitude;

  // Measurement Start Tracking getters
  DateTime? get measurementStartAppTime => _measurementStartAppTime;
  DateTime? get measurementStartSlmTime => _measurementStartSlmTime;

  // Keypad Safety Interlock getters & actions
  bool get isKeypadArmed => _isKeypadArmed;
  void armKeypad() {
    _isKeypadArmed = true;
    notifyListeners();
  }
  void disarmKeypad() {
    _isKeypadArmed = false;
    notifyListeners();
  }

  double get defaultScreenZoom => _defaultScreenZoom;
  String get defaultResampleMethod => _defaultResampleMethod;
  String get defaultVideoContainer => _defaultVideoContainer;
  String get defaultVideoPreset => _defaultVideoPreset;
  String get defaultVideoProfile => _defaultVideoProfile;
  String get defaultVideoRateControl => _defaultVideoRateControl;
  double get defaultCrfQuality => _defaultCrfQuality;
  double get defaultCqQuality => _defaultCqQuality;
  String get defaultVideoFps => _defaultVideoFps;
  bool get defaultEnableAudio => _defaultEnableAudio;
  String get defaultAudioCodec => _defaultAudioCodec;
  String get defaultAudioQualityLevel => _defaultAudioQualityLevel;
  double get defaultAudioCompressionEffort => _defaultAudioCompressionEffort;
  String get defaultAudioSampleRate => _defaultAudioSampleRate;
  String get defaultAudioBitDepth => _defaultAudioBitDepth;
  double get defaultFlacCompression => _defaultFlacCompression;
  String get defaultFlacBitDepth => _defaultFlacBitDepth;
  String get defaultFlacSampleRate => _defaultFlacSampleRate;
  String get defaultAacProfile => _defaultAacProfile;
  double get defaultAacBitrate => _defaultAacBitrate;
  String get defaultAacMode => _defaultAacMode;
  String get defaultOpusApplication => _defaultOpusApplication;
  double get defaultOpusBitrate => _defaultOpusBitrate;
  String get defaultOpusFrameSize => _defaultOpusFrameSize;
  String get defaultOpusRateControl => _defaultOpusRateControl;
  double get defaultOpusComplexity => _defaultOpusComplexity;

  bool get isScreenSleeping => _isScreenSleeping;
  SlmScreenDiagnosticResult? get lastScreenDiagnostic => _lastScreenDiagnostic;
  bool get autoWakeOnScreenshot => _autoWakeOnScreenshot;
  bool get keepAwakeDuringRecording => _keepAwakeDuringRecording;

  bool get isConnected => _connectionStatus == ConnectionStatus.connected;
  bool get isDemo => _connectionStatus == ConnectionStatus.demo;
  bool get isOffline => _connectionStatus == ConnectionStatus.disconnected;

  /// Round-trip ping latency to instrument (or realistic simulated latency in demo mode)
  int? get pingMs {
    if (isConnected) return webXiClient.lastPingMs;
    if (isDemo) return 18;
    return null;
  }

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
    if (_recentIps.isEmpty || _recentIps.first != AppConstants.defaultHintIp) {
      _recentIps.remove(AppConstants.defaultHintIp);
      _recentIps.insert(0, AppConstants.defaultHintIp);
    }

    // Load persisted screen & media settings
    _defaultScreenZoom = prefs.getDouble('default_screen_zoom') ?? 2.0;
    _defaultResampleMethod = prefs.getString('default_resample_method') ?? 'auto';
    _defaultVideoContainer = prefs.getString('default_video_container') ?? 'MP4';
    _defaultVideoPreset = prefs.getString('default_video_preset') ?? 'Slow';
    _defaultVideoProfile = prefs.getString('default_video_profile') ?? 'Still Image (Optimized)';
    _defaultVideoRateControl = prefs.getString('default_video_rate_control') ?? 'CRF';
    _defaultCrfQuality = prefs.getDouble('default_crf_quality') ?? 18.0;
    _defaultCqQuality = prefs.getDouble('default_cq_quality') ?? 16.0;
    _defaultVideoFps = prefs.getString('default_video_fps') ?? '4 FPS (1x Native Default)';
    _defaultEnableAudio = prefs.getBool('default_enable_audio') ?? false;
    _defaultAudioCodec = prefs.getString('default_audio_codec') ?? 'AAC';
    _defaultAudioQualityLevel = prefs.getString('default_audio_quality_level') ?? 'High Quality (Hi-Res)';
    _defaultAudioCompressionEffort = prefs.getDouble('default_audio_compression_effort') ?? 5.0;
    _defaultAudioSampleRate = prefs.getString('default_audio_sample_rate') ?? '48 kHz';
    _defaultAudioBitDepth = prefs.getString('default_audio_bit_depth') ?? '24-bit';
    _defaultFlacCompression = prefs.getDouble('default_flac_compression') ?? 5.0;
    _defaultFlacBitDepth = prefs.getString('default_flac_bit_depth') ?? '24-bit';
    _defaultFlacSampleRate = prefs.getString('default_flac_sample_rate') ?? '48 kHz';
    _defaultAacProfile = prefs.getString('default_aac_profile') ?? 'AAC-LC (Standard)';
    _defaultAacBitrate = prefs.getDouble('default_aac_bitrate') ?? 192.0;
    _defaultAacMode = prefs.getString('default_aac_mode') ?? 'CBR (Constant)';
    _defaultOpusApplication = prefs.getString('default_opus_application') ?? 'Audio / Music (Full Band)';
    _defaultOpusBitrate = prefs.getDouble('default_opus_bitrate') ?? 128.0;
    _defaultOpusFrameSize = prefs.getString('default_opus_frame_size') ?? '20 ms';
    _defaultOpusRateControl = prefs.getString('default_opus_rate_control') ?? 'VBR (Variable)';
    _defaultOpusComplexity = prefs.getDouble('default_opus_complexity') ?? 10.0;
    _autoWakeOnScreenshot = prefs.getBool('auto_wake_screenshot') ?? true;
    _keepAwakeDuringRecording = prefs.getBool('keep_awake_recording') ?? true;

    // Load Project Metadata & File Naming Settings
    final metaStr = prefs.getString('app_metadata');
    if (metaStr != null) {
      _metadata = AppMetadata.fromJsonString(metaStr);
    }
    _fileNamePrefix = prefs.getString('file_name_prefix') ?? 'HBKG';

    // Load Default Working Folder & File Saving Policy
    _defaultWorkingFolder = prefs.getString('default_working_folder') ?? '';
    if (_defaultWorkingFolder.isEmpty) {
      _defaultWorkingFolder = await StorageService.getInitialDefaultFolder();
    }
    _confirmPathWhenSaving = prefs.getBool('confirm_path_when_saving') ?? false;
    _autoTimeSync = prefs.getBool('auto_time_sync') ?? false;
    _autoPushGps = prefs.getBool('auto_push_gps') ?? false;
    _annotationGpsUncertainty = prefs.getDouble('annotation_gps_uncertainty') ?? 5.0;
    _annotationGpsNote = prefs.getString('annotation_gps_note') ?? '';

    // Load Dashboard Parameter Customization
    final savedOrder = prefs.getStringList('dashboard_param_order');
    if (savedOrder != null && savedOrder.isNotEmpty) {
      _dashboardParameterOrder = List.of(savedOrder);
    }
    final savedEnabled = prefs.getStringList('dashboard_enabled_params');
    if (savedEnabled != null && savedEnabled.isNotEmpty) {
      _dashboardEnabledParameters = savedEnabled.toSet();
    }
    _mobileParameterArrangement = prefs.getString('mobile_param_arrangement') ?? 'auto';

    await markerEngine.loadCustomLabels();

    // Wire marker engine context provider for relative measurement offsets and SLM hardware timestamps
    markerEngine.contextProvider = () {
      final isSlmMeasuring = isConnected && _slmState == SlmMeasurementState.running;
      final isDemoMeasuring = isDemo && _slmState == SlmMeasurementState.running;
      final isSessionLogging = sessionManager.loggingState == LoggingState.logging;

      if (isSlmMeasuring) {
        return MarkerMeasurementContext(
          isMeasurementActive: true,
          measurementStartTime: _measurementStartAppTime,
          currentSlmTime: webXiClient.estimatedSlmTime?.toLocal(),
          isSlmSource: true,
        );
      } else if (isDemoMeasuring) {
        return MarkerMeasurementContext(
          isMeasurementActive: true,
          measurementStartTime: _measurementStartAppTime,
          currentSlmTime: null,
          isSlmSource: false,
        );
      } else if (isSessionLogging) {
        return MarkerMeasurementContext(
          isMeasurementActive: true,
          measurementStartTime: sessionManager.sessionStartTime,
          currentSlmTime: null,
          isSlmSource: false,
        );
      }
      return const MarkerMeasurementContext(
        isMeasurementActive: false,
        measurementStartTime: null,
        currentSlmTime: null,
        isSlmSource: false,
      );
    };

    // Helper to evaluate marker auto-flagging on incoming telemetry frame
    void evaluateMarkerTelemetry(AcousticData data) {
      if (!markerEngine.autoFlaggingEnabled) return;
      double level;
      switch (markerEngine.autoMetric) {
        case 'LCmax':
        case 'LCF':
          level = data.lcf;
          break;
        case 'LZmax':
        case 'LZF':
          level = data.lzf;
          break;
        case 'LCpeak':
          level = data.lcpeak;
          break;
        case 'LAmax':
        case 'LAF':
        default:
          level = data.laf;
          break;
      }
      markerEngine.evaluateAutoFlagging(level);
    }

    // Wire WebXi client callbacks
    webXiClient.onDataReceived = (data) {
      _liveData = data;
      evaluateMarkerTelemetry(data);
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
      final oldState = _slmState;
      _slmState = state;
      if (state == SlmMeasurementState.running && oldState != SlmMeasurementState.running && oldState != SlmMeasurementState.paused) {
        _measurementStartAppTime = DateTime.now();
        _measurementStartSlmTime = webXiClient.estimatedSlmTime ?? DateTime.now();
      } else if (state == SlmMeasurementState.resultMeasured || state == SlmMeasurementState.activated) {
        markerEngine.stopAllMarkers();
        _measurementStartAppTime = null;
        _measurementStartSlmTime = null;
      }
      notifyListeners();
    };

    webXiClient.onConnectionStatusChanged = (status) {
      if (status == ConnectionStatus.disconnected && _connectionStatus == ConnectionStatus.connected) {
        _connectionStatus = ConnectionStatus.disconnected;
        _deviceInfo = SlmDeviceInfo.empty;
        _latestDisplayFrame = null;
        _isKeypadArmed = false;
        notifyListeners();
      }
    };

    // Wire Demo Engine callback (runs when Demo Studio is active)
    demoEngine.onData = (data) {
      _demoData = data;
      if (isDemo) {
        evaluateMarkerTelemetry(data);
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

  Future<bool> sendSlmKey(String key) async {
    if (isConnected) {
      final res = await webXiClient.sendKey(key);
      if (_isScreenSleeping) {
        _isScreenSleeping = false;
      }
      final clean = key.toLowerCase();
      // Center menu auto-locks remote keypad arrow keys to prevent accidental physical menu modifications
      if (clean.contains('menu')) {
        _isKeypadArmed = false;
      }
      notifyListeners();
      return res;
    }
    return false;
  }

  /// Sends Identify command to physical SLM (triggers front LED flashing and wake)
  Future<bool> identifyDevice() async {
    if (isConnected) {
      return await webXiClient.identifyDevice();
    }
    return true;
  }

  /// Sends a direct ping probe to physical SLM or returns simulated latency
  Future<int?> pingSlm() async {
    if (isConnected) {
      final ms = await webXiClient.ping();
      notifyListeners();
      return ms;
    }
    if (isDemo) {
      return 18;
    }
    return null;
  }

  /// Configures physical SLM hardware back-erase buffer duration (1s to 10s)
  Future<bool> setBackEraseTime(int seconds) async {
    if (isConnected) {
      return await webXiClient.setBackEraseTime(seconds);
    }
    return true;
  }

  /// Pauses measurement while applying configured hardware back-erase duration
  Future<bool> pauseWithBackErase(int seconds) async {
    if (isConnected) {
      return await webXiClient.pauseWithBackErase(seconds);
    } else {
      setSlmMeasurementState(SlmMeasurementState.paused);
      return true;
    }
  }

  /// Controls master MetadataAll setting on physical SLM
  Future<bool> setMetadataAll(bool enabled) async {
    await updateMetadata(_metadata.copyWith(metadataAll: enabled));
    if (isConnected) {
      return await webXiClient.setMetadataAll(enabled);
    }
    return true;
  }

  /// Wakes physical SLM display and resumes frame buffer streaming
  Future<bool> wakeSlmScreen() async {
    if (isConnected) {
      final res = await webXiClient.wakeScreen();
      _isScreenSleeping = false;
      notifyListeners();
      return res;
    }
    return false;
  }

  /// Performs diagnostic check to detect if screen is awake, asleep, or streaming disabled
  Future<SlmScreenDiagnosticResult> checkSlmScreenStatus() async {
    final diag = await webXiClient.checkScreenStatus();
    _lastScreenDiagnostic = diag;
    _isScreenSleeping = diag.isSleeping;
    notifyListeners();
    return diag;
  }

  /// Quick reconnect to last remembered instrument IP
  Future<bool> reconnectToLastSlm() async {
    if (_recentIps.isNotEmpty) {
      return connectToSlm(_recentIps.first);
    }
    return false;
  }

  /// Starts keep-awake heartbeat during video recording
  void startRecordingKeepAwake() {
    _keepAwakeTimer?.cancel();
    if (!_keepAwakeDuringRecording || !isConnected) return;
    _keepAwakeTimer = Timer.periodic(const Duration(seconds: 35), (_) async {
      if (isConnected) {
        await webXiClient.wakeScreen();
      }
    });
  }

  /// Stops keep-awake heartbeat when video recording finishes
  void stopRecordingKeepAwake() {
    _keepAwakeTimer?.cancel();
    _keepAwakeTimer = null;
  }

  Future<void> startPauseMeasurement() async {
    if (isConnected) {
      if (_autoPushGps && _slmState != SlmMeasurementState.running && _slmState != SlmMeasurementState.measuring) {
        pushMainGpsToSlm();
        pushAnnotationGpsToSlm();
      }
      await webXiClient.startPause();
    } else {
      final next = _slmState == SlmMeasurementState.measuring
          ? SlmMeasurementState.paused
          : SlmMeasurementState.measuring;
      if (next == SlmMeasurementState.measuring && _slmState != SlmMeasurementState.paused) {
        _measurementStartAppTime = DateTime.now();
      }
      setSlmMeasurementState(next);
    }
  }

  /// Toggles measurement running / paused state
  Future<void> toggleSlmMeasurement() => startPauseMeasurement();

  Future<void> stopMeasurement() async {
    markerEngine.stopAllMarkers();
    _measurementStartAppTime = null;
    _measurementStartSlmTime = null;
    if (isConnected) {
      await webXiClient.stop();
    } else {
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
      _isKeypadArmed = false;
      await addRecentIp(ip);
      if (_autoTimeSync) {
        await syncTimeWithSlm(isAuto: true);
      }
      if (_autoPushGps) {
        await pushMainGpsToSlm();
        await pushAnnotationGpsToSlm();
      }
      notifyListeners();
      refreshSlmFiles();
      return true;
    } else {
      _connectionStatus = ConnectionStatus.disconnected;
      _deviceInfo = SlmDeviceInfo.empty;
      _latestDisplayFrame = null;
      _isKeypadArmed = false;
      _slmFiles = [];
      _slmFilesError = null;
      notifyListeners();
      return false;
    }
  }

  void disconnectFromSlm() {
    webXiClient.disconnect();
    _connectionStatus = ConnectionStatus.disconnected;
    _deviceInfo = SlmDeviceInfo.empty;
    _latestDisplayFrame = null;
    _isKeypadArmed = false;
    _slmFiles = [];
    _slmFilesError = null;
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
    refreshSlmFiles();
    notifyListeners();
  }

  void deactivateDemoMode() {
    _connectionStatus = ConnectionStatus.disconnected;
    _deviceInfo = SlmDeviceInfo.empty;
    _slmFiles = [];
    _slmFilesError = null;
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
    if (state == SlmMeasurementState.resultMeasured || state == SlmMeasurementState.activated || state == SlmMeasurementState.stopped) {
      markerEngine.stopAllMarkers();
      _measurementStartAppTime = null;
      _measurementStartSlmTime = null;
    }
    if (isConnected) {
      if (state == SlmMeasurementState.stopped || state == SlmMeasurementState.resultMeasured) {
        webXiClient.stop();
      } else {
        webXiClient.startPause();
      }
    }
    notifyListeners();
  }

  /// Sets auto time sync setting and persists to preferences
  Future<void> setAutoTimeSync(bool enabled) async {
    _autoTimeSync = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_time_sync', enabled);
  }

  /// Synchronizes physical SLM real-time clock to host PC time
  Future<bool> syncTimeWithSlm({bool isAuto = false}) async {
    if (!isConnected) {
      _timeSyncStatus = 'Cannot sync: SLM not connected';
      notifyListeners();
      return false;
    }
    final now = DateTime.now();
    final ok = await webXiClient.setDateTime(now);
    if (ok) {
      _lastTimeSync = now;
      _timeSyncStatus = isAuto
          ? 'Auto-synchronized SLM clock on connection'
          : 'SLM clock synchronized to host PC at ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
      await webXiClient.fetchDeviceTime();
    } else {
      _timeSyncStatus = 'Failed to synchronize SLM clock';
    }
    notifyListeners();
    return ok;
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

  Future<void> setDefaultScreenZoom(double zoom) async {
    _defaultScreenZoom = zoom;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('default_screen_zoom', zoom);
  }

  Future<void> setDefaultResampleMethod(String method) async {
    _defaultResampleMethod = method;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('default_resample_method', method);
  }

  Future<void> setDefaultVideoSettings({
    String? container,
    String? preset,
    String? profile,
    String? rateControl,
    double? crf,
    double? cq,
    String? fps,
  }) async {
    if (container != null) _defaultVideoContainer = container;
    if (preset != null) _defaultVideoPreset = preset;
    if (profile != null) _defaultVideoProfile = profile;
    if (rateControl != null) _defaultVideoRateControl = rateControl;
    if (crf != null) _defaultCrfQuality = crf;
    if (cq != null) _defaultCqQuality = cq;
    if (fps != null) _defaultVideoFps = fps;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    if (container != null) await prefs.setString('default_video_container', container);
    if (preset != null) await prefs.setString('default_video_preset', preset);
    if (profile != null) await prefs.setString('default_video_profile', profile);
    if (rateControl != null) await prefs.setString('default_video_rate_control', rateControl);
    if (crf != null) await prefs.setDouble('default_crf_quality', crf);
    if (cq != null) await prefs.setDouble('default_cq_quality', cq);
    if (fps != null) await prefs.setString('default_video_fps', fps);
  }

  Future<void> setDefaultAudioSettings({
    bool? enableAudio,
    String? codec,
    double? flacCompression,
    String? flacBitDepth,
    String? flacSampleRate,
    String? aacProfile,
    double? aacBitrate,
    String? aacMode,
    String? opusApplication,
    double? opusBitrate,
    String? opusFrameSize,
    String? opusRateControl,
    double? opusComplexity,
    String? qualityLevel,
    double? compressionEffort,
    String? sampleRate,
    String? bitDepth,
  }) async {
    if (enableAudio != null) _defaultEnableAudio = enableAudio;
    if (codec != null) _defaultAudioCodec = codec;
    if (flacCompression != null) {
      _defaultFlacCompression = flacCompression;
      _defaultAudioCompressionEffort = flacCompression;
    }
    if (compressionEffort != null) {
      _defaultAudioCompressionEffort = compressionEffort;
      _defaultFlacCompression = compressionEffort;
    }
    if (flacBitDepth != null) {
      _defaultFlacBitDepth = flacBitDepth;
      _defaultAudioBitDepth = flacBitDepth;
    }
    if (bitDepth != null) {
      _defaultAudioBitDepth = bitDepth;
      _defaultFlacBitDepth = bitDepth;
    }
    if (flacSampleRate != null) {
      _defaultFlacSampleRate = flacSampleRate;
      _defaultAudioSampleRate = flacSampleRate;
    }
    if (sampleRate != null) {
      _defaultAudioSampleRate = sampleRate;
      _defaultFlacSampleRate = sampleRate;
    }
    if (qualityLevel != null) _defaultAudioQualityLevel = qualityLevel;
    if (aacProfile != null) _defaultAacProfile = aacProfile;
    if (aacBitrate != null) _defaultAacBitrate = aacBitrate;
    if (aacMode != null) _defaultAacMode = aacMode;
    if (opusApplication != null) _defaultOpusApplication = opusApplication;
    if (opusBitrate != null) _defaultOpusBitrate = opusBitrate;
    if (opusFrameSize != null) _defaultOpusFrameSize = opusFrameSize;
    if (opusRateControl != null) _defaultOpusRateControl = opusRateControl;
    if (opusComplexity != null) _defaultOpusComplexity = opusComplexity;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    if (enableAudio != null) await prefs.setBool('default_enable_audio', enableAudio);
    if (codec != null) await prefs.setString('default_audio_codec', codec);
    if (flacCompression != null || compressionEffort != null) {
      final effort = compressionEffort ?? flacCompression!;
      await prefs.setDouble('default_flac_compression', effort);
      await prefs.setDouble('default_audio_compression_effort', effort);
    }
    if (flacBitDepth != null || bitDepth != null) {
      final depth = bitDepth ?? flacBitDepth!;
      await prefs.setString('default_flac_bit_depth', depth);
      await prefs.setString('default_audio_bit_depth', depth);
    }
    if (flacSampleRate != null || sampleRate != null) {
      final rate = sampleRate ?? flacSampleRate!;
      await prefs.setString('default_flac_sample_rate', rate);
      await prefs.setString('default_audio_sample_rate', rate);
    }
    if (qualityLevel != null) await prefs.setString('default_audio_quality_level', qualityLevel);
    if (aacProfile != null) await prefs.setString('default_aac_profile', aacProfile);
    if (aacBitrate != null) await prefs.setDouble('default_aac_bitrate', aacBitrate);
    if (aacMode != null) await prefs.setString('default_aac_mode', aacMode);
    if (opusApplication != null) await prefs.setString('default_opus_application', opusApplication);
    if (opusBitrate != null) await prefs.setDouble('default_opus_bitrate', opusBitrate);
    if (opusFrameSize != null) await prefs.setString('default_opus_frame_size', opusFrameSize);
    if (opusRateControl != null) await prefs.setString('default_opus_rate_control', opusRateControl);
    if (opusComplexity != null) await prefs.setDouble('default_opus_complexity', opusComplexity);
  }

  Future<void> setAutoWakeOnScreenshot(bool val) async {
    _autoWakeOnScreenshot = val;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_wake_screenshot', val);
  }

  Future<void> setKeepAwakeDuringRecording(bool val) async {
    _keepAwakeDuringRecording = val;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('keep_awake_recording', val);
  }

  // ==========================================
  // METADATA, GPS & FILE NAMING ACTIONS
  // ==========================================

  /// Updates project metadata and persists to storage
  Future<void> updateMetadata(AppMetadata newMetadata) async {
    _metadata = newMetadata;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_metadata', newMetadata.toJsonString());
  }

  /// Toggles selection of a metadata field for display across Dashboard, Table, and Exports
  Future<void> toggleMetadataField(MetadataField field) async {
    final current = Set<MetadataField>.from(_metadata.selectedFields);
    if (current.contains(field)) {
      current.remove(field);
    } else {
      current.add(field);
    }
    await updateMetadata(_metadata.copyWith(selectedFields: current));
  }

  /// Sets or updates manual GPS coordinates
  Future<void> setGpsCoordinates({
    required double latitude,
    required double longitude,
    double? altitude,
    double? accuracy,
  }) async {
    await updateMetadata(_metadata.copyWith(
      latitude: latitude,
      longitude: longitude,
      altitude: altitude,
      accuracy: accuracy,
    ));
  }

  /// Clears stored GPS coordinates
  Future<void> clearGpsCoordinates() async {
    await updateMetadata(_metadata.copyWith(clearGps: true));
  }

  /// Attempts to acquire location from network IP geolocation
  Future<bool> acquireGpsLocation() async {
    try {
      final uri = Uri.parse('http://ip-api.com/json/');
      final response = await http.get(uri).timeout(const Duration(milliseconds: 3500));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          final lat = (data['lat'] as num).toDouble();
          final lon = (data['lon'] as num).toDouble();
          await setGpsCoordinates(latitude: lat, longitude: lon);
          return true;
        }
      }
    } catch (e) {
      debugPrint('acquireGpsLocation error: $e');
    }
    return false;
  }

  /// Pushes current metadata configuration to the physical SLM via Web-XI
  Future<bool> pushMetadataToSlm() async {
    if (!isConnected) return false;
    return await webXiClient.pushMetadataSetup(_metadata.toWebXiPayload());
  }

  /// Fetches hardware metadata configuration from the physical SLM via Web-XI
  Future<bool> fetchMetadataFromSlm() async {
    if (!isConnected) return false;
    final remote = await webXiClient.fetchMetadataSetup();
    if (remote != null && remote.isNotEmpty) {
      final merged = AppMetadata.fromWebXiSetup(remote, existing: _metadata);
      await updateMetadata(merged);
      return true;
    }
    return false;
  }

  /// Sets Auto-Push GPS toggle and persists setting
  Future<void> setAutoPushGps(bool enabled) async {
    _autoPushGps = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_push_gps', enabled);
    if (enabled && isConnected) {
      await pushMainGpsToSlm();
      await pushAnnotationGpsToSlm();
    }
  }

  /// Sets dedicated Annotation GPS coordinates & metadata
  void setAnnotationGpsCoordinates({
    double? lat,
    double? lon,
    double? alt,
    double? uncertainty,
    String? note,
  }) {
    if (lat != null) _annotationLat = lat;
    if (lon != null) _annotationLon = lon;
    if (alt != null) _annotationAlt = alt;
    if (uncertainty != null) _annotationGpsUncertainty = uncertainty;
    if (note != null) _annotationGpsNote = note;
    notifyListeners();
  }

  /// Pushes Main GPS (Station / Microphone Position) to physical SLM Slot 1 (GPS Location)
  Future<bool> pushMainGpsToSlm({double? lat, double? lon, double? alt}) async {
    final targetLat = lat ?? _metadata.latitude;
    final targetLon = lon ?? _metadata.longitude;
    final targetAlt = alt ?? _metadata.altitude;

    if (!isConnected || targetLat == null || targetLon == null) {
      _lastMainGpsPushStatus = isConnected ? 'No valid coordinates' : 'SLM Offline';
      notifyListeners();
      return false;
    }

    final ok = await webXiClient.pushGpsToSlm(targetLat, targetLon, alt: targetAlt);
    _lastMainGpsPushTime = DateTime.now();
    _lastMainGpsPushStatus = ok
        ? 'Pushed to Slot 1 (${targetLat.toStringAsFixed(4)}°, ${targetLon.toStringAsFixed(4)}°)'
        : 'Push failed';
    notifyListeners();
    return ok;
  }

  /// Pushes Annotation GPS (Smart Device / Operator Location) to physical SLM AppData
  Future<bool> pushAnnotationGpsToSlm({
    double? lat,
    double? lon,
    double? alt,
    double? uncertainty,
    String? note,
  }) async {
    final targetLat = lat ?? annotationLat;
    final targetLon = lon ?? annotationLon;
    final targetAlt = alt ?? annotationAlt;
    final targetUncertainty = uncertainty ?? _annotationGpsUncertainty;
    final targetNote = note ?? (_annotationGpsNote.isNotEmpty ? _annotationGpsNote : null);

    if (!isConnected || targetLat == null || targetLon == null) {
      _lastAnnotationGpsPushStatus = isConnected ? 'No valid coordinates' : 'SLM Offline';
      notifyListeners();
      return false;
    }

    final ok = await webXiClient.pushAnnotationGpsToSlm(
      lat: targetLat,
      lon: targetLon,
      alt: targetAlt,
      uncertainty: targetUncertainty,
      note: targetNote,
    );
    _lastAnnotationGpsPushTime = DateTime.now();
    _lastAnnotationGpsPushStatus = ok
        ? 'Pushed to AppData (${targetLat.toStringAsFixed(4)}°, ${targetLon.toStringAsFixed(4)}°)'
        : 'Push failed';
    notifyListeners();
    return ok;
  }

  /// Backward compatible alias for pushMainGpsToSlm
  Future<bool> pushGpsToSlm() => pushMainGpsToSlm();

  /// Sets default file naming prefix
  Future<void> setFileNamePrefix(String prefix) async {
    _fileNamePrefix = prefix.trim().isEmpty ? 'HBKG' : prefix.trim();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('file_name_prefix', _fileNamePrefix);
  }

  // ==========================================
  // WORKING FOLDER & STORAGE SETTINGS
  // ==========================================

  Future<void> setDefaultWorkingFolder(String path) async {
    _defaultWorkingFolder = path.trim();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('default_working_folder', _defaultWorkingFolder);
  }

  Future<void> setConfirmPathWhenSaving(bool val) async {
    _confirmPathWhenSaving = val;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('confirm_path_when_saving', val);
  }

  // ==========================================
  // PHYSICAL SLM FILE EXPLORER ACTIONS
  // ==========================================

  Future<void> refreshSlmFiles() async {
    if (!isConnected) {
      if (isDemo) {
        _isLoadingSlmFiles = false;
        _slmFilesError = null;
        _slmFiles = [
          SlmFileItem.fromMeasurement(
            dateStr: '2026_10_18',
            measurementDir: r'2026_10_18_10_15_00$00_05_00$01$0',
            fileName: 'LOG_0001_TrafficStudy.total.bkc',
            sizeBytes: 1024 * 512,
          ),
          SlmFileItem.fromMeasurement(
            dateStr: '2026_10_18',
            measurementDir: r'2026_10_18_10_15_00$00_05_00$01$0',
            fileName: 'LOG_0001_TrafficStudy.bkc',
            sizeBytes: 1024 * 1024 * 2,
          ),
          SlmFileItem.fromMeasurement(
            dateStr: '2026_10_18',
            measurementDir: r'2026_10_18_10_15_00$00_05_00$01$0',
            fileName: 'AUDIO_0001_TrafficStudy.wav',
            sizeBytes: 1024 * 1024 * 8,
          ),
          SlmFileItem.fromMeasurement(
            dateStr: '2026_10_17',
            measurementDir: r'2026_10_17_14_30_22$00_15_00$02$0',
            fileName: 'LOG_0003_MachineVibration.bkc',
            sizeBytes: 1024 * 1024 * 3,
          ),
          SlmFileItem.fromMeasurement(
            dateStr: '2026_10_17',
            measurementDir: r'2026_10_17_14_30_22$00_15_00$02$0',
            fileName: 'LOG_0003_MachineVibration.total.bkc',
            sizeBytes: 1024 * 650,
          ),
        ];
        notifyListeners();
        return;
      }
      _slmFiles = [];
      _slmFilesError = 'Instrument is offline. Connect to an SLM via Web-XI to view device memory.';
      notifyListeners();
      return;
    }

    _isLoadingSlmFiles = true;
    _slmFilesError = null;
    notifyListeners();

    try {
      final items = await webXiClient.getFiles();
      _slmFiles = items;
      _isLoadingSlmFiles = false;
      notifyListeners();
    } catch (e) {
      _isLoadingSlmFiles = false;
      _slmFilesError = 'Failed to load SLM files: $e';
      notifyListeners();
    }
  }

  /// Downloads an SLM file and saves it using StorageService
  Future<bool> downloadSlmFile(BuildContext context, SlmFileItem item) async {
    if (!isConnected && !isDemo) return false;
    final bytes = isConnected
        ? await webXiClient.downloadFile(item.path)
        : Uint8List.fromList('SIMULATED DEMO BKC DATA'.codeUnits);

    if (bytes == null) {
      if (context.mounted) {
        StorageService.showNotification(
          context,
          'Failed to download ${item.name} from SLM',
          isError: true,
          color: HbkgColors.redOverload,
        );
      }
      return false;
    }

    if (context.mounted) {
      final saved = await StorageService.saveFile(
        context: context,
        appState: this,
        fileName: item.name,
        bytes: bytes,
        subFolder: 'SLM_Downloads',
      );
      return saved != null;
    }
    return false;
  }

  /// Deletes a file on the physical SLM (or removes from simulated list in Demo mode)
  Future<bool> deleteSlmFile(SlmFileItem item) async {
    if (isConnected) {
      final ok = await webXiClient.deleteFile(item.path);
      if (ok) {
        await refreshSlmFiles();
      }
      return ok;
    } else if (isDemo) {
      _slmFiles.removeWhere((f) => f.path == item.path);
      notifyListeners();
      return true;
    }
    return false;
  }

  // ==========================================
  // FREQUENCY ANALYSIS DATA MANAGEMENT
  // ==========================================

  void setActiveSavedMeasurement(SavedOctaveMeasurement? measurement) {
    _activeSavedMeasurement = measurement;
    notifyListeners();
  }

  void clearActiveSavedMeasurement() {
    _activeSavedMeasurement = null;
    notifyListeners();
  }

  /// Takes current acoustic snapshot when in resultMeasured state and loads it as active measurement
  void loadCurrentSlmResult() {
    final data = (isConnected ? _liveData : (isDemo ? _demoData : AcousticData.empty)) ?? AcousticData.empty;
    final measurement = SavedOctaveMeasurement.fromAcousticData(
      data: data,
      projectName: metadata.project,
      instrumentModel: deviceInfo.model,
    );
    setActiveSavedMeasurement(measurement);
  }

  /// Loads an SLM file directly into Frequency Analysis
  Future<bool> loadSlmFileIntoFrequencyAnalysis(BuildContext context, SlmFileItem item) async {
    if (!isConnected && !isDemo) return false;

    if (isDemo) {
      final measurement = SavedOctaveMeasurement.fromAcousticData(
        data: demoData,
        fileName: item.name,
        projectName: 'Demo Measurement (${item.name})',
        instrumentModel: 'HBK 2255 (Simulated)',
        timestamp: item.modifiedDate,
      );
      setActiveSavedMeasurement(measurement);
      if (context.mounted) {
        StorageService.showNotification(
          context,
          'Loaded ${item.name} into Frequency Analysis',
          icon: Icons.check_circle_outline,
          color: HbkgColors.greenDark,
        );
      }
      return true;
    }

    final bytes = await webXiClient.downloadFile(item.path);
    if (bytes == null) {
      if (context.mounted) {
        StorageService.showNotification(
          context,
          'Failed to read ${item.name} from SLM memory',
          isError: true,
          color: HbkgColors.redOverload,
        );
      }
      return false;
    }

    try {
      final measurement = SavedOctaveMeasurement.fromBytes(bytes, fileName: item.name);
      setActiveSavedMeasurement(measurement);

      if (context.mounted) {
        StorageService.showNotification(
          context,
          'Loaded ${item.name} into Frequency Analysis',
          icon: Icons.check_circle_outline,
          color: HbkgColors.greenDark,
        );
      }
      return true;
    } catch (e) {
      debugPrint('Error parsing SLM file: $e');
      if (context.mounted) {
        StorageService.showNotification(
          context,
          'Could not parse ${item.name}: $e',
          isError: true,
          color: HbkgColors.redOverload,
        );
      }
      return false;
    }
  }

  // ==========================================
  // DASHBOARD PARAMETER ORDER & VISIBILITY
  // ==========================================

  Future<void> setDashboardParameterOrder(List<String> newOrder) async {
    _dashboardParameterOrder = List.of(newOrder);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('dashboard_param_order', _dashboardParameterOrder);
  }

  Future<void> toggleDashboardParameter(String param, bool enabled) async {
    if (enabled) {
      _dashboardEnabledParameters.add(param);
      if (!_dashboardParameterOrder.contains(param)) {
        _dashboardParameterOrder.add(param);
      }
    } else {
      _dashboardEnabledParameters.remove(param);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('dashboard_enabled_params', _dashboardEnabledParameters.toList());
    await prefs.setStringList('dashboard_param_order', _dashboardParameterOrder);
  }

  Future<void> addDashboardParameter(String param) async {
    if (!_dashboardParameterOrder.contains(param)) {
      _dashboardParameterOrder.add(param);
    }
    _dashboardEnabledParameters.add(param);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('dashboard_param_order', _dashboardParameterOrder);
    await prefs.setStringList('dashboard_enabled_params', _dashboardEnabledParameters.toList());
  }

  Future<void> resetDashboardParametersToDefault() async {
    _dashboardParameterOrder = List.of(defaultDashboardParameters);
    _dashboardEnabledParameters = Set.of(defaultDashboardParameters);
    _mobileParameterArrangement = 'auto';
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('dashboard_param_order');
    await prefs.remove('dashboard_enabled_params');
    await prefs.remove('mobile_param_arrangement');
  }

  Future<void> setMobileParameterArrangement(String mode) async {
    _mobileParameterArrangement = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mobile_param_arrangement', mode);
  }

  @override

  void dispose() {
    demoEngine.stop();
    webXiClient.disconnect();
    super.dispose();
  }
}
