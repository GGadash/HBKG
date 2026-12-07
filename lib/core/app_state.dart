import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'constants/app_constants.dart';
import 'models/acoustic_annotation.dart';
import 'models/acoustic_data.dart';
import 'models/app_metadata.dart';
import 'models/marker_model.dart';
import 'models/saved_octave_measurement.dart';
import 'models/slm_file_item.dart';
import 'models/slm_state.dart';
import 'models/slm_gps_status.dart';
import 'models/slm_about_data.dart';
import 'models/slm_gps_integration_state.dart';
import 'models/time_history_models.dart';
import 'services/demo_audio_service.dart';
import 'services/gps_geotag_service.dart';
import 'services/marker_bkc_service.dart';
import 'services/slm_display_control_service.dart';
import 'services/tonal_detection_engine.dart';
import 'models/tonal_detection_models.dart';
import 'network/webxi_client.dart';
import 'session/session_manager.dart';
import 'simulation/demo_engine.dart';
import 'utils/storage_service.dart';
import '../theme/hbkg_style.dart';

enum FrequencyBandSelectionMode {
  toneDetection,
  dominant,
  manual;

  // Backward compatibility alias for 'auto'
  static FrequencyBandSelectionMode get auto => dominant;
}

enum FrequencyTonalCardLayout {
  twoColumn,
  twoRow,
}

class AppState extends ChangeNotifier {
  final SessionManager sessionManager;
  final DemoEngine demoEngine = DemoEngine();
  final DemoAudioService demoAudioService = DemoAudioService();
  final WebXiClient webXiClient = WebXiClient();
  final MarkerEngine markerEngine = MarkerEngine();
  late final SlmDisplayControlService displayControlService = SlmDisplayControlService(webXiClient: webXiClient);

  // Time History dual-logging engine state
  final TimeHistoryRingBuffer timeHistoryBuffer = TimeHistoryRingBuffer();
  bool _isSlmLoggingEnabled = true;
  DateTime? _timeHistorySessionStart;

  // Time History transport session state (idle/stopped by default)
  bool _isTimeHistoryLoggingActive = false;
  bool get isTimeHistoryLoggingActive => _isTimeHistoryLoggingActive;

  bool _isTimeHistoryLoggingPaused = false;
  bool get isTimeHistoryLoggingPaused => _isTimeHistoryLoggingPaused;

  DateTime? get timeHistorySessionStart => _timeHistorySessionStart;
  DateTime? _timeHistoryLastPauseTimestamp;
  double _timeHistoryAccumulatedPauseSeconds = 0.0;
  double get timeHistoryAccumulatedPauseSeconds => _timeHistoryAccumulatedPauseSeconds;
  bool _timeHistoryPendingResumeMarker = false;

  HistoryPauseMode _timeHistoryPauseMode = HistoryPauseMode.showGap;
  HistoryPauseMode get timeHistoryPauseMode => _timeHistoryPauseMode;

  bool _timeHistoryShowPauseBreakLine = true;
  bool get timeHistoryShowPauseBreakLine => _timeHistoryShowPauseBreakLine;

  bool _timeHistoryAutoSave = true;
  bool get timeHistoryAutoSave => _timeHistoryAutoSave;

  // Pause Gap Waveform Bridging (default false: keep blank / disconnected)
  bool _timeHistoryConnectPauseGap = false;
  bool get timeHistoryConnectPauseGap => _timeHistoryConnectPauseGap;

  // Missing Data / Telemetry Dropout Mode (default keepEmpty: break line, avoid diving to 0 dB)
  HistoryMissingDataMode _timeHistoryMissingDataMode = HistoryMissingDataMode.keepEmpty;
  HistoryMissingDataMode get timeHistoryMissingDataMode => _timeHistoryMissingDataMode;

  final Map<String, TraceStyleConfig> _traceStyles = {};

  bool get isSlmLoggingEnabled => isConnected ? _isSlmLoggingEnabled : true;

  Future<void> refreshSlmLoggingStatus() async {
    if (!isConnected) return;
    final mode = await webXiClient.fetchControlLoggingMode();
    if (mode != null) {
      _isSlmLoggingEnabled = (mode != 0);
      notifyListeners();
    }
  }

  Future<bool> setSlmLoggingEnabled(bool enabled) async {
    if (!isConnected) {
      _isSlmLoggingEnabled = enabled;
      notifyListeners();
      return true;
    }
    final ok = await webXiClient.setControlLoggingMode(enabled ? 1 : 0);
    if (ok) {
      _isSlmLoggingEnabled = enabled;
      notifyListeners();
    }
    return ok;
  }

  void startTimeHistoryLogging() {
    _isTimeHistoryLoggingActive = true;
    _isTimeHistoryLoggingPaused = false;
    _timeHistorySessionStart ??= DateTime.now();
    _timeHistoryAccumulatedPauseSeconds = 0.0;
    _timeHistoryLastPauseTimestamp = null;
    _timeHistoryPendingResumeMarker = false;
    notifyListeners();
  }

  void pauseTimeHistoryLogging() {
    final bool isHardwareSession = (isMeasuring || isPaused);
    if ((!_isTimeHistoryLoggingActive && !isHardwareSession) || _isTimeHistoryLoggingPaused) return;
    _isTimeHistoryLoggingPaused = true;
    _timeHistoryLastPauseTimestamp = DateTime.now();
    notifyListeners();
  }

  void resumeTimeHistoryLogging() {
    final bool isHardwareSession = (isMeasuring || isPaused);
    if ((!_isTimeHistoryLoggingActive && !isHardwareSession) || !_isTimeHistoryLoggingPaused) return;
    if (_timeHistoryLastPauseTimestamp != null) {
      final pauseDur = DateTime.now().difference(_timeHistoryLastPauseTimestamp!).inMilliseconds / 1000.0;
      _timeHistoryAccumulatedPauseSeconds += pauseDur;
      _timeHistoryLastPauseTimestamp = null;
    }
    _timeHistoryPendingResumeMarker = true;
    _isTimeHistoryLoggingPaused = false;
    _isTimeHistoryLoggingActive = true;
    notifyListeners();
  }

  /// Real-time elapsed seconds of active time history session (handles Continuous vs Show Gap pause modes)
  double get currentSessionElapsedSeconds {
    if (_timeHistorySessionStart == null) return 0.0;
    final now = DateTime.now();
    if (_timeHistoryPauseMode == HistoryPauseMode.continuous) {
      if (_isTimeHistoryLoggingPaused && _timeHistoryLastPauseTimestamp != null) {
        final rawElapsed = _timeHistoryLastPauseTimestamp!.difference(_timeHistorySessionStart!).inMilliseconds / 1000.0;
        return max(0.0, rawElapsed - _timeHistoryAccumulatedPauseSeconds);
      }
      final rawElapsed = now.difference(_timeHistorySessionStart!).inMilliseconds / 1000.0;
      return max(0.0, rawElapsed - _timeHistoryAccumulatedPauseSeconds);
    } else {
      return max(0.0, now.difference(_timeHistorySessionStart!).inMilliseconds / 1000.0);
    }
  }

  void stopTimeHistoryLogging() {
    markerEngine.stopAllMarkers();
    _isTimeHistoryLoggingActive = false;
    _isTimeHistoryLoggingPaused = false;
    _timeHistoryLastPauseTimestamp = null;
    notifyListeners();
  }

  void clearTimeHistorySession() {
    timeHistoryBuffer.clear();
    _timeHistorySessionStart = null;
    _timeHistoryAccumulatedPauseSeconds = 0.0;
    _timeHistoryLastPauseTimestamp = null;
    _timeHistoryPendingResumeMarker = false;
    _isTimeHistoryLoggingActive = false;
    _isTimeHistoryLoggingPaused = false;
    notifyListeners();
  }

  Future<void> setTimeHistoryPauseMode(HistoryPauseMode mode) async {
    _timeHistoryPauseMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('time_history_pause_mode', mode.name);
  }

  Future<void> setTimeHistoryShowPauseBreakLine(bool val) async {
    _timeHistoryShowPauseBreakLine = val;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('time_history_show_pause_break_line', val);
  }

  Future<void> setTimeHistoryAutoSave(bool val) async {
    _timeHistoryAutoSave = val;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('time_history_auto_save', val);
  }

  Future<void> setTimeHistoryConnectPauseGap(bool val) async {
    _timeHistoryConnectPauseGap = val;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('time_history_connect_pause_gap', val);
  }

  Future<void> setTimeHistoryMissingDataMode(HistoryMissingDataMode mode) async {
    _timeHistoryMissingDataMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('time_history_missing_data_mode', mode.name);
  }

  TraceStyleConfig getTraceStyle(String channelId) {
    if (_traceStyles.containsKey(channelId)) {
      return _traceStyles[channelId]!;
    }
    switch (channelId.toLowerCase()) {
      // Total (SLM Hardware) Cumulative Reference Lines (Dashed Thin)
      case 'total_slm_laeq':
      case 'total_laeq':
      case 'cumulative_laeq':
        return const TraceStyleConfig(
          color: Color(0xFFDC2626),
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dashed,
        );
      case 'total_slm_lceq':
      case 'total_lceq':
        return const TraceStyleConfig(
          color: Color(0xFF16A34A),
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dashed,
        );
      case 'total_slm_lzeq':
      case 'total_lzeq':
        return const TraceStyleConfig(
          color: Color(0xFF2563EB),
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dashed,
        );
      case 'total_slm_lafmax':
      case 'total_lafmax':
        return const TraceStyleConfig(
          color: Color(0xFFFB7185),
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dashed,
        );
      case 'total_slm_lcfmax':
      case 'total_lcfmax':
        return const TraceStyleConfig(
          color: Color(0xFFA3E635),
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dashed,
        );
      case 'total_slm_lzfmax':
      case 'total_lzfmax':
        return const TraceStyleConfig(
          color: Color(0xFF38BDF8),
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dashed,
        );
      case 'total_slm_lcpeak':
      case 'total_lcpeak':
        return const TraceStyleConfig(
          color: HbkgColors.amberWarning,
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dotted,
        );

      // Total (Calc Internal Integration) Reference Lines (Dotted Thin, Distinct Palette)
      case 'total_calc_laeq':
        return const TraceStyleConfig(
          color: Color(0xFFEC4899), // Vivid Fuchsia-Pink
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dotted,
        );
      case 'total_calc_lceq':
        return const TraceStyleConfig(
          color: Color(0xFF14B8A6), // Teal
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dotted,
        );
      case 'total_calc_lzeq':
        return const TraceStyleConfig(
          color: Color(0xFF06B6D4), // Cyan
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dotted,
        );
      case 'total_calc_lafmax':
        return const TraceStyleConfig(
          color: Color(0xFFE879F9), // Fuchsia
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dotted,
        );
      case 'total_calc_lcfmax':
        return const TraceStyleConfig(
          color: Color(0xFF84CC16), // Lime
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dotted,
        );
      case 'total_calc_lzfmax':
        return const TraceStyleConfig(
          color: Color(0xFF818CF8), // Indigo
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dotted,
        );
      case 'total_calc_lcpeak':
        return const TraceStyleConfig(
          color: Color(0xFFFB923C), // Orange
          thickness: TraceThickness.thin,
          style: TraceLineStyle.dotted,
        );

      // Live Short-Term 1s Leq (Solid Thick)
      case 'live_laeq_1s':
      case 'laeq_t':
      case 'laeq':
        return const TraceStyleConfig(
          color: Color(0xFFDC2626),
          thickness: TraceThickness.thick,
          style: TraceLineStyle.solid,
        );
      case 'live_lceq_1s':
      case 'lceq_t':
      case 'lceq':
        return const TraceStyleConfig(
          color: Color(0xFF10B981),
          thickness: TraceThickness.thick,
          style: TraceLineStyle.solid,
        );
      case 'live_lzeq_1s':
      case 'lzeq_t':
      case 'lzeq':
        return const TraceStyleConfig(
          color: Color(0xFF3B82F6),
          thickness: TraceThickness.thick,
          style: TraceLineStyle.solid,
        );

      // Live Peak & Differentials
      case 'live_lcpeak_1s':
      case 'lcpeak':
        return const TraceStyleConfig(
          color: HbkgColors.amberWarning,
          thickness: TraceThickness.medium,
          style: TraceLineStyle.dotted,
        );
      case 'live_c_minus_a':
        return const TraceStyleConfig(
          color: Color(0xFFEAB308),
          thickness: TraceThickness.medium,
          style: TraceLineStyle.dashed,
        );

      // Live Instantaneous Fast (Solid Medium)
      case 'live_laf':
      case 'laf':
        return const TraceStyleConfig(
          color: Color(0xFFF87171),
          thickness: TraceThickness.medium,
          style: TraceLineStyle.solid,
        );
      case 'live_lcf':
      case 'lcf':
        return const TraceStyleConfig(
          color: Color(0xFF4ADE80),
          thickness: TraceThickness.medium,
          style: TraceLineStyle.solid,
        );
      case 'live_lzf':
      case 'lzf':
        return const TraceStyleConfig(
          color: Color(0xFF60A5FA),
          thickness: TraceThickness.medium,
          style: TraceLineStyle.solid,
        );

      // Live Instantaneous Slow (Solid Medium)
      case 'live_las':
      case 'las':
        return const TraceStyleConfig(
          color: Color(0xFFE11D48), // Rose Red
          thickness: TraceThickness.medium,
          style: TraceLineStyle.solid,
        );
      case 'live_lcs':
      case 'lcs':
        return const TraceStyleConfig(
          color: Color(0xFF14B8A6),
          thickness: TraceThickness.medium,
          style: TraceLineStyle.solid,
        );
      case 'live_lzs':
      case 'lzs':
        return const TraceStyleConfig(
          color: Color(0xFF6366F1),
          thickness: TraceThickness.medium,
          style: TraceLineStyle.solid,
        );

      // Live Instantaneous Impulse (Solid Medium)
      case 'live_lai':
      case 'lai':
        return const TraceStyleConfig(
          color: Color(0xFFDB2777), // Magenta Rose
          thickness: TraceThickness.medium,
          style: TraceLineStyle.solid,
        );
      case 'live_lci':
      case 'lci':
        return const TraceStyleConfig(
          color: Color(0xFF34D399),
          thickness: TraceThickness.medium,
          style: TraceLineStyle.solid,
        );
      case 'live_lzi':
      case 'lzi':
        return const TraceStyleConfig(
          color: Color(0xFF22D3EE),
          thickness: TraceThickness.medium,
          style: TraceLineStyle.solid,
        );

      default:
        return const TraceStyleConfig(
          color: Colors.cyanAccent,
          thickness: TraceThickness.medium,
          style: TraceLineStyle.solid,
        );
    }
  }

  Future<void> setTraceStyle(String channelId, TraceStyleConfig config) async {
    _traceStyles[channelId] = config;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final map = <String, dynamic>{};
    for (final entry in _traceStyles.entries) {
      map[entry.key] = entry.value.toJson();
    }
    await prefs.setString('time_history_trace_styles', jsonEncode(map));
  }

  Future<void> resetTraceStylesToDefault() async {
    _traceStyles.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('time_history_trace_styles');
  }

  void _recordTimeHistoryPoint(AcousticData data) {
    final bool isHardwareSession = (isMeasuring || isPaused);
    final bool shouldRecord = _isTimeHistoryLoggingActive || isHardwareSession;
    if (!shouldRecord || _isTimeHistoryLoggingPaused || isPaused) {
      return;
    }

    _timeHistorySessionStart ??= DateTime.now();
    if (!_isTimeHistoryLoggingActive && isHardwareSession) {
      _isTimeHistoryLoggingActive = true;
    }

    final now = DateTime.now();
    double elapsed;
    if (_timeHistoryPauseMode == HistoryPauseMode.continuous) {
      final rawElapsed = now.difference(_timeHistorySessionStart!).inMilliseconds / 1000.0;
      elapsed = max(0.0, rawElapsed - _timeHistoryAccumulatedPauseSeconds);
    } else {
      elapsed = now.difference(_timeHistorySessionStart!).inMilliseconds / 1000.0;
    }

    final isBreak = _timeHistoryPendingResumeMarker;
    if (_timeHistoryPendingResumeMarker) {
      _timeHistoryPendingResumeMarker = false;
    }

    final point = TimeHistoryPoint.fromAcousticData(
      data,
      elapsed,
      deviceTime: now,
      isPauseBreak: isBreak,
    );
    timeHistoryBuffer.add(point);
  }

  // Keypad Safety Interlock: Disarmed by default upon connection
  bool _isKeypadArmed = false;

  // Preview Mode: active when user declines safety & legal agreement on first launch
  bool _isPreviewOnly = false;
  bool get isPreviewOnly => _isPreviewOnly;
  void setPreviewOnly(bool val) {
    _isPreviewOnly = val;
    if (val) {
      _isKeypadArmed = false;
    }
    notifyListeners();
  }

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
  double _defaultCrfQuality = 16.0; // 8 to 30, default 16
  double _defaultCqQuality = 14.0;  // 4 to 40, default 14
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

  // Physical SLM Display State & Control (Completely independent of Find/Locate SLM)
  DisplayPhysicalState _physicalDisplayState = DisplayPhysicalState.awake;
  DisplayPhysicalState get physicalDisplayState => _physicalDisplayState;
  bool get isPhysicalDisplayAsleep => _physicalDisplayState == DisplayPhysicalState.asleep;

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
  bool _autoPushGps = true;
  bool _autoGeotagDownloadedBkc = true;
  bool _autoSyncMarkersToSlm = true;
  MarkerClearingWorkflow _markerClearingWorkflow = MarkerClearingWorkflow.promptAfterExport;
  DateTime? _lastStopTapTime;
  SlmGpsStatus? _slmGpsStatus;
  SlmAboutData? _slmAboutData;
  Timer? _slmGpsTimer;
  SlmGpsIntegrationState _gpsIntegrationState = SlmGpsIntegrationState.initial();
  Timer? _gpsRetryTimer;
  String? _lastMainGpsPushStatus;
  DateTime? _lastMainGpsPushTime;
  String? _lastAnnotationGpsPushStatus;
  DateTime? _lastAnnotationGpsPushTime;
  double _annotationGpsUncertainty = 5.0;
  String _annotationGpsNote = '';
  double? _annotationLat;
  double? _annotationLon;
  double? _annotationAlt;

  // Field Annotations (Text Notes, Voice, Photos, Videos conforming to ENP / Web-XI OpenAPI)
  int _annotationCounter = 0;
  final List<AcousticAnnotation> _annotations = [];
  List<AcousticAnnotation> get annotations => List.unmodifiable(_annotations);
  final List<AcousticAnnotation> _archivedAnnotations = [];
  List<AcousticAnnotation> get archivedAnnotations => List.unmodifiable(_archivedAnnotations);
  int get archivedAnnotationsCount => _archivedAnnotations.length;
  bool _autoPushAnnotations = false;
  bool get autoPushAnnotations => _autoPushAnnotations;
  String _annotationCameraResolution = '720p (1280x720)';
  String get annotationCameraResolution => _annotationCameraResolution;
  int _annotationImageQuality = 80;
  int get annotationImageQuality => _annotationImageQuality;
  int _annotationCameraVideoCrf = 25;
  int get annotationCameraVideoCrf => _annotationCameraVideoCrf;
  int _annotationScreenVideoCrf = 18;
  int get annotationScreenVideoCrf => _annotationScreenVideoCrf;
  bool _exportMediaWithHtmlReport = true;
  bool get exportMediaWithHtmlReport => _exportMediaWithHtmlReport;

  /// Returns all annotations relevant for the current session/plot view
  /// (combines active notes + notes pushed/archived during the current measurement session).
  List<AcousticAnnotation> get allSessionAnnotations {
    final Map<String, AcousticAnnotation> map = {};
    for (final a in _annotations) {
      map[a.id] = a;
    }
    final activeStart = measurementStartTime ?? _timeHistorySessionStart;
    if (activeStart != null) {
      final windowStart = activeStart.subtract(const Duration(seconds: 15));
      for (final a in _archivedAnnotations) {
        if (!map.containsKey(a.id) && a.deviceTimestamp.isAfter(windowStart)) {
          map[a.id] = a;
        }
      }
    }
    final list = map.values.toList();
    list.sort((a, b) => (a.elapsedSeconds ?? 0).compareTo(b.elapsedSeconds ?? 0));
    return list;
  }

  // Measurement Start Tracking (for relative acoustic marker time offsets)
  DateTime? _measurementStartAppTime;
  DateTime? _measurementStartSlmTime;

  // Archived Marker Sessions (scoped per measurement run to prevent cross-run pollution)
  final List<ArchivedMarkerSession> _archivedMarkerSessions = [];
  List<ArchivedMarkerSession> get archivedMarkerSessions => List.unmodifiable(_archivedMarkerSessions);
  int _markerSessionCounter = 0;

  // Active loaded measurement for Frequency Analysis (3/4 parameter saved mode)
  SavedOctaveMeasurement? _activeSavedMeasurement;

  // Customizable Dashboard Acoustic Parameters (Desktop default)
  static const List<String> defaultDashboardParameters = [
    'LAeq (Total)',
    'LAF10',
    'LAF50',
    'LAF90',
    'LCeq (Total)',
    'LAFmax (Meas)',
    'LAIeq - LAFeq',
    'LCFmax (Meas)',
    'LCFeq - LAFeq',
    'LCpeak (Meas)',
    'LZeq (Total)',
    'LZpeak (Meas)',
    'LAFmin (Meas)',
    'LCpeak (1s)',
    'LZpeak (1s)',
    'LAF (250ms)',
    'LCF (250ms)',
    'LZF (250ms)',
    'LAS',
    'LAI',
    'LAeq (1s)',
    'LCeq (1s)',
    'LZeq (1s)',
  ];

  static const List<String> defaultEnabledDashboardParameters = [
    'LAeq (Total)',
    'LAF10',
    'LAF50',
    'LAF90',
    'LCeq (Total)',
    'LAFmax (Meas)',
    'LAIeq - LAFeq',
    'LCFmax (Meas)',
    'LCFeq - LAFeq',
    'LCpeak (Meas)',
    'LZeq (Total)',
    'LZpeak (Meas)',
  ];

  // Mobile Dashboard Acoustic Parameters (10 parameters in PPTX-matched order)
  static const List<String> defaultMobileDashboardParameters = [
    'LAeq (Total)',
    'LAF10',
    'LAF50',
    'LAF90',
    'LCeq (Total)',
    'LAFmax (Meas)',
    'LAIeq - LAFeq',
    'LCFmax (Meas)',
    'LCFeq - LAFeq',
    'LCpeak (Meas)',
  ];

  // Peak octave band highlight colors (2.0px border)
  static const Color peakBorderDark = Color(0xFFFDF2F8); // Pure white with subtle hint of pink (Fuchsia-50)
  static const Color peakBorderLight = Color(0xFF3B0728); // Deep near-black with dark pink/purple undertone

  List<String> _dashboardParameterOrder = List.of(defaultDashboardParameters);
  List<String> _mobileDashboardParameterOrder = List.of(defaultMobileDashboardParameters);
  Set<String> _dashboardEnabledParameters = Set.of(defaultEnabledDashboardParameters);
  String _mobileParameterArrangement = 'auto'; // 'auto', '2x2', '3x3'
  String _androidNavBarMode = 'auto'; // 'auto', 'hide', 'show'
  FrequencyBandSelectionMode _bandSelectionMode = FrequencyBandSelectionMode.toneDetection;
  FrequencyBandSelectionMode _defaultBandSelectionMode = FrequencyBandSelectionMode.toneDetection;
  TonalMethodConfig _tonalConfig = TonalMethodConfig.createDefault();
  TonalAnalysisResult? _currentTonalResult;
  double? _pinnedTonalBandHz;

  TonalMethodConfig get tonalConfig => _tonalConfig;
  TonalAnalysisResult? get currentTonalResult => _currentTonalResult;
  double? get pinnedTonalBandHz => _pinnedTonalBandHz;
  double _dashboardScale = 1.0; // 0.75 to 2.0 with 0.25 steps
  int _slmDisplayScheme = 1; // 0 = Light, 1 = Dark (HBK 2255 Setup/DisplayScheme)

  // Frequency weighting defaults and inversion border
  bool _showInversionBorder = true;
  bool _defaultWeightZ = true;
  bool _defaultWeightC = true;
  bool _defaultWeightA = true;
  FrequencyTonalCardLayout _frequencyTonalCardLayout = FrequencyTonalCardLayout.twoColumn;

  bool get showInversionBorder => _showInversionBorder;
  bool get defaultWeightZ => _defaultWeightZ;
  bool get defaultWeightC => _defaultWeightC;
  bool get defaultWeightA => _defaultWeightA;
  FrequencyTonalCardLayout get frequencyTonalCardLayout => _frequencyTonalCardLayout;

  List<String> get dashboardParameterOrder => List.unmodifiable(_dashboardParameterOrder);
  List<String> get mobileDashboardParameterOrder => List.unmodifiable(_mobileDashboardParameterOrder);
  Set<String> get dashboardEnabledParameters => Set.unmodifiable(_dashboardEnabledParameters);
  String get mobileParameterArrangement => _mobileParameterArrangement;
  String get androidNavBarMode => _androidNavBarMode;
  FrequencyBandSelectionMode get bandSelectionMode => _bandSelectionMode;
  FrequencyBandSelectionMode get defaultBandSelectionMode => _defaultBandSelectionMode;
  double get dashboardScale => _dashboardScale;
  int get slmDisplayScheme => _slmDisplayScheme;

  AppState({required this.sessionManager}) {
    markerEngine.addListener(notifyListeners);
    _demoData = demoEngine.generateSample();
    _setupMarkerEngineContextProvider();
    _init();
  }

  ConnectionStatus get connectionStatus => _connectionStatus;
  SlmMeasurementState get slmState => _slmState;
  bool get isMeasuring => _slmState == SlmMeasurementState.running;
  bool get isPaused => _slmState == SlmMeasurementState.paused;
  bool get isResultMeasured => _slmState == SlmMeasurementState.resultMeasured;
  bool get hasActiveOrLoadedMeasurement =>
      _slmState == SlmMeasurementState.running ||
      _slmState == SlmMeasurementState.paused ||
      _slmState == SlmMeasurementState.resultMeasured ||
      _activeSavedMeasurement != null;
  bool get isMeasuringOrLoaded =>
      _slmState == SlmMeasurementState.running ||
      _slmState == SlmMeasurementState.paused ||
      _slmState == SlmMeasurementState.resultMeasured ||
      _activeSavedMeasurement != null ||
      isDemo;
  SlmDeviceInfo get deviceInfo => _deviceInfo;
  FrequencyMode get frequencyMode => _frequencyMode;
  AcousticData? get liveData => _liveData;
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
  bool get autoGeotagDownloadedBkc => _autoGeotagDownloadedBkc;
  SlmGpsStatus? get slmGpsStatus => _slmGpsStatus;
  SlmAboutData? get slmAboutData => _slmAboutData;
  SlmGpsIntegrationState get gpsIntegrationState => _gpsIntegrationState;
  bool get isSlmGpsLocked => _slmGpsStatus?.isLocked ?? (_slmAboutData?.hasValidGps ?? false);
  bool get hasHostGps => (_metadata.latitude != null && _metadata.longitude != null) || (_annotationLat != null && _annotationLon != null);
  double? get effectiveGpsLatitude => _metadata.latitude ?? _annotationLat ?? _slmGpsStatus?.latitude;
  double? get effectiveGpsLongitude => _metadata.longitude ?? _annotationLon ?? _slmGpsStatus?.longitude;
  double? get effectiveGpsAltitude => _metadata.altitude ?? _annotationAlt ?? _slmGpsStatus?.altitude;
  String? get lastMainGpsPushStatus => _lastMainGpsPushStatus;
  DateTime? get lastMainGpsPushTime => _lastMainGpsPushTime;
  String? get lastAnnotationGpsPushStatus => _lastAnnotationGpsPushStatus;
  DateTime? get lastAnnotationGpsPushTime => _lastAnnotationGpsPushTime;
  double get annotationGpsUncertainty => _annotationGpsUncertainty;
  String get annotationGpsNote => _annotationGpsNote;
  double? get annotationLat => _annotationLat ?? _metadata.latitude;
  double? get annotationLon => _annotationLon ?? _metadata.longitude;
  double? get annotationAlt => _annotationAlt ?? _metadata.altitude;

  // Marker Auto Push State & Actions
  bool get autoSyncMarkersToSlm => _autoSyncMarkersToSlm;
  Future<void> setAutoSyncMarkersToSlm(bool val) async {
    _autoSyncMarkersToSlm = val;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_sync_markers_to_slm', val);
    notifyListeners();
  }

  MarkerClearingWorkflow get markerClearingWorkflow => _markerClearingWorkflow;
  Future<void> setMarkerClearingWorkflow(MarkerClearingWorkflow val) async {
    _markerClearingWorkflow = val;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('marker_clearing_workflow', val.name);
    notifyListeners();
  }

  /// Returns human-readable active measurement name (e.g. "2255-100868 01 (2026-11-12)")
  String get activeMeasurementDisplayName {
    String baseName = '';
    DateTime? dt;

    if (_activeSavedMeasurement != null) {
      baseName = _activeSavedMeasurement!.projectName.isNotEmpty
          ? _activeSavedMeasurement!.projectName
          : _activeSavedMeasurement!.fileName;
      dt = _activeSavedMeasurement!.timestamp;
    } else if (isConnected) {
      if (_liveData?.activeMeasurementName != null && _liveData!.activeMeasurementName.isNotEmpty) {
        baseName = _liveData!.activeMeasurementName;
      } else {
        final serial = _deviceInfo.serialNumber.isNotEmpty ? _deviceInfo.serialNumber : '2255-100868';
        if (_slmState.isMeasuring || _slmState.isPaused || isResultMeasured) {
          baseName = '$serial Active';
        } else {
          baseName = '$serial (Live)';
        }
      }
      dt = _liveData?.measurementStartTime ?? _measurementStartAppTime ?? _measurementStartSlmTime ?? DateTime.now();
    } else if (isDemo) {
      if (_slmState.isMeasuring || _slmState.isPaused || isResultMeasured) {
        baseName = '2255-100868 #01 (Demo)';
      } else {
        baseName = 'HBK 2255 Simulated (Demo)';
      }
      dt = _measurementStartAppTime ?? DateTime.now();
    }

    if (baseName.isEmpty) return '';

    // Append date in parentheses if available and not already formatted into the label
    if (dt != null) {
      final y = dt.year.toString().padLeft(4, '0');
      final m = dt.month.toString().padLeft(2, '0');
      final d = dt.day.toString().padLeft(2, '0');
      final dateStr = '$y-$m-$d';
      if (!baseName.contains(dateStr)) {
        if (baseName.contains('(Demo)')) {
          final cleanBase = baseName.replaceAll('(Demo)', '').trim();
          return '$cleanBase ($dateStr) (Demo)';
        }
        return '$baseName ($dateStr)';
      }
    }

    return baseName;
  }

  /// Returns the corresponding active file name (e.g. "2026_11_02_14_30_25.total.bkc")
  String get activeMeasurementFileName {
    if (_activeSavedMeasurement != null) {
      return _activeSavedMeasurement!.fileName;
    }
    if (isConnected) {
      if (_liveData?.activeFileName != null && _liveData!.activeFileName.isNotEmpty) {
        return _liveData!.activeFileName;
      }
      final start = _liveData?.measurementStartTime ?? _measurementStartAppTime ?? _measurementStartSlmTime;
      if (start != null) {
        final y = start.year.toString().padLeft(4, '0');
        final m = start.month.toString().padLeft(2, '0');
        final d = start.day.toString().padLeft(2, '0');
        final h = start.hour.toString().padLeft(2, '0');
        final min = start.minute.toString().padLeft(2, '0');
        final s = start.second.toString().padLeft(2, '0');
        return '${y}_${m}_${d}_${h}_${min}_$s.total.bkc';
      }
      return '--- (Not Saved)';
    }
    if (isDemo) {
      final start = _demoData.measurementStartTime ?? DateTime.now();
      final y = start.year.toString().padLeft(4, '0');
      final m = start.month.toString().padLeft(2, '0');
      final d = start.day.toString().padLeft(2, '0');
      final h = start.hour.toString().padLeft(2, '0');
      final min = start.minute.toString().padLeft(2, '0');
      final s = start.second.toString().padLeft(2, '0');
      return '${y}_${m}_${d}_${h}_${min}_$s.total.bkc';
    }
    return '';
  }

  // Measurement Start Tracking getters
  DateTime? get measurementStartAppTime => _measurementStartAppTime;
  DateTime? get measurementStartSlmTime => _measurementStartSlmTime != null ? (_measurementStartSlmTime!.isUtc ? _measurementStartSlmTime!.toLocal() : _measurementStartSlmTime) : null;
  DateTime? get measurementStartTime {
    final raw = _liveData?.measurementStartTime ?? _measurementStartAppTime ?? _measurementStartSlmTime;
    return raw != null ? (raw.isUtc ? raw.toLocal() : raw) : null;
  }

  // Keypad Safety Interlock getters & actions
  bool get isKeypadArmed => _isKeypadArmed;
  void armKeypad() {
    if (_isPreviewOnly) return;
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
  DemoProfile get demoProfile => demoEngine.profile;

  /// Round-trip ping latency to instrument (or realistic simulated latency in demo mode)
  int? get pingMs {
    if (isConnected) return webXiClient.lastPingMs;
    if (isDemo) return 18;
    return null;
  }

  /// Provenance of the active data stream
  String get dataProvenance {
    if (isConnected) return '[SLM Live]';
    if (isDemo) return '[DEMO SIMULATION — NOT REAL SLM DATA]';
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
    _defaultCrfQuality = prefs.getDouble('default_crf_quality') ?? 16.0;
    _defaultCqQuality = prefs.getDouble('default_cq_quality') ?? 14.0;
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
    if (_defaultWorkingFolder.isEmpty) {
      final savedFolder = prefs.getString('default_working_folder') ?? '';
      if (savedFolder.isNotEmpty) {
        _defaultWorkingFolder = savedFolder;
      } else {
        _defaultWorkingFolder = await StorageService.getInitialDefaultFolder();
      }
    }
    _confirmPathWhenSaving = prefs.getBool('confirm_path_when_saving') ?? false;
    _autoTimeSync = prefs.getBool('auto_time_sync') ?? false;
    _autoPushGps = prefs.getBool('auto_push_gps') ?? true;
    _autoGeotagDownloadedBkc = prefs.getBool('auto_geotag_downloaded_bkc') ?? true;
    _autoSyncMarkersToSlm = prefs.getBool('auto_sync_markers_to_slm') ?? true;
    _autoPushAnnotations = prefs.getBool('auto_push_annotations') ?? false;
    _annotationCameraResolution = prefs.getString('annotation_camera_resolution') ?? '720p (1280x720)';
    _annotationImageQuality = prefs.getInt('annotation_image_quality') ?? 80;
    _annotationCameraVideoCrf = prefs.getInt('annotation_camera_video_crf') ?? 25;
    _annotationScreenVideoCrf = prefs.getInt('annotation_screen_video_crf') ?? 18;
    _exportMediaWithHtmlReport = prefs.getBool('export_media_with_html_report') ?? true;
    await _loadAnnotationsFromPrefs(prefs);
    final savedMarkerWorkflow = prefs.getString('marker_clearing_workflow');
    if (savedMarkerWorkflow != null) {
      _markerClearingWorkflow = MarkerClearingWorkflow.values.firstWhere(
        (e) => e.name == savedMarkerWorkflow,
        orElse: () => MarkerClearingWorkflow.promptAfterExport,
      );
    }
    _annotationGpsUncertainty = prefs.getDouble('annotation_gps_uncertainty') ?? 5.0;
    _annotationGpsNote = prefs.getString('annotation_gps_note') ?? '';

    // Load saved GPS coordinates if available
    final savedLat = prefs.getDouble('saved_gps_latitude');
    final savedLon = prefs.getDouble('saved_gps_longitude');
    final savedAlt = prefs.getDouble('saved_gps_altitude');
    if (savedLat != null && savedLon != null) {
      _annotationLat = savedLat;
      _annotationLon = savedLon;
      if (savedAlt != null) _annotationAlt = savedAlt;
    }

    // Load Dashboard Parameter Customization
    final savedOrder = prefs.getStringList('dashboard_param_order');
    if (savedOrder != null && savedOrder.isNotEmpty) {
      _dashboardParameterOrder = List.of(savedOrder);
    }
    final savedMobileOrder = prefs.getStringList('mobile_dashboard_param_order');
    if (savedMobileOrder != null && savedMobileOrder.isNotEmpty) {
      _mobileDashboardParameterOrder = List.of(savedMobileOrder);
    }
    final savedEnabled = prefs.getStringList('dashboard_enabled_params');
    if (savedEnabled != null && savedEnabled.isNotEmpty) {
      _dashboardEnabledParameters = savedEnabled.toSet();
    }

    // Schema v5 Migration: Ensure LCFmax (Meas), LZpeak (Meas), and standard names are present
    final int schemaVersion = prefs.getInt('dashboard_param_schema_v5') ?? 0;
    if (schemaVersion < 5) {
      String migrateName(String name) {
        switch (name) {
          case 'LAFmax':
            return 'LAFmax (Meas)';
          case 'LCFmax':
            return 'LCFmax (Meas)';
          case 'LAFmin':
            return 'LAFmin (Meas)';
          case 'LCpeak':
            return 'LCpeak (Meas)';
          case 'LZpeak':
            return 'LZpeak (Meas)';
          case 'LCpeak,1s':
            return 'LCpeak,1s (Curr)';
          case 'LZpeak,1s':
            return 'LZpeak,1s (Curr)';
          case 'LAeq (Current)':
            return 'LAeq (Curr)';
          case 'LCeq (Current)':
            return 'LCeq (Curr)';
          case 'LZeq (Current)':
            return 'LZeq (Curr)';
          default:
            return name;
        }
      }

      _dashboardParameterOrder = _dashboardParameterOrder.map(migrateName).toList();
      _mobileDashboardParameterOrder = _mobileDashboardParameterOrder.map(migrateName).toList();
      _dashboardEnabledParameters = _dashboardEnabledParameters.map(migrateName).toSet();

      if (!_dashboardParameterOrder.contains('LCFmax (Meas)')) {
        final idx = _dashboardParameterOrder.indexOf('LAIeq - LAFeq');
        if (idx != -1) {
          _dashboardParameterOrder.insert(idx + 1, 'LCFmax (Meas)');
        } else {
          _dashboardParameterOrder.add('LCFmax (Meas)');
        }
      }
      _dashboardEnabledParameters.add('LCFmax (Meas)');

      if (!_dashboardParameterOrder.contains('LZpeak (Meas)')) {
        _dashboardParameterOrder.add('LZpeak (Meas)');
      }
      _dashboardEnabledParameters.add('LZpeak (Meas)');
      if (!_dashboardParameterOrder.contains('LZeq (Total)')) {
        _dashboardParameterOrder.add('LZeq (Total)');
      }
      _dashboardEnabledParameters.add('LZeq (Total)');

      if (!_mobileDashboardParameterOrder.contains('LCFmax (Meas)')) {
        _mobileDashboardParameterOrder = List.of(defaultMobileDashboardParameters);
      }

      await prefs.setStringList('dashboard_param_order', _dashboardParameterOrder);
      await prefs.setStringList('mobile_dashboard_param_order', _mobileDashboardParameterOrder);
      await prefs.setStringList('dashboard_enabled_params', _dashboardEnabledParameters.toList());
      await prefs.setInt('dashboard_param_schema_v5', 5);
    }

    // Schema v6 Migration: Eliminate duplicates (LAeq/LCeq/LZeq Curr vs LAF/LCF/LZF) and standardize names
    final int schemaVersion6 = prefs.getInt('dashboard_param_schema_v6') ?? 0;
    if (schemaVersion6 < 6) {
      String migrateNameV6(String name) {
        switch (name) {
          case 'LAeq (Curr)':
          case 'LAeq (Current)':
          case 'LAF':
            return 'LAF (250ms)';
          case 'LCeq (Curr)':
          case 'LCeq (Current)':
          case 'LCF':
            return 'LCF (250ms)';
          case 'LZeq (Curr)':
          case 'LZeq (Current)':
          case 'LZF':
            return 'LZF (250ms)';
          case 'LCpeak,1s':
          case 'LCpeak,1s (Curr)':
            return 'LCpeak (1s)';
          case 'LZpeak,1s':
          case 'LZpeak,1s (Curr)':
            return 'LZpeak (1s)';
          default:
            return name;
        }
      }

      final migratedDesktop = <String>[];
      for (final p in _dashboardParameterOrder.map(migrateNameV6)) {
        if (!migratedDesktop.contains(p)) migratedDesktop.add(p);
      }
      _dashboardParameterOrder = migratedDesktop;

      final migratedMobile = <String>[];
      for (final p in _mobileDashboardParameterOrder.map(migrateNameV6)) {
        if (!migratedMobile.contains(p)) migratedMobile.add(p);
      }
      _mobileDashboardParameterOrder = migratedMobile;

      _dashboardEnabledParameters = _dashboardEnabledParameters.map(migrateNameV6).toSet();

      await prefs.setStringList('dashboard_param_order', _dashboardParameterOrder);
      await prefs.setStringList('mobile_dashboard_param_order', _mobileDashboardParameterOrder);
      await prefs.setStringList('dashboard_enabled_params', _dashboardEnabledParameters.toList());
      await prefs.setInt('dashboard_param_schema_v6', 6);
    }

    _mobileParameterArrangement = prefs.getString('mobile_param_arrangement') ?? 'auto';
    _androidNavBarMode = prefs.getString('hbkg_android_nav_bar_mode') ?? 'auto';
    applyAndroidNavBarMode(_androidNavBarMode);

    final savedDefaultBandMode = prefs.getString('default_frequency_band_selection_mode');
    if (savedDefaultBandMode != null) {
      if (savedDefaultBandMode == 'tone' || savedDefaultBandMode == 'toneDetection') {
        _defaultBandSelectionMode = FrequencyBandSelectionMode.toneDetection;
      } else if (savedDefaultBandMode == 'auto' || savedDefaultBandMode == 'dominant') {
        _defaultBandSelectionMode = FrequencyBandSelectionMode.dominant;
      } else {
        _defaultBandSelectionMode = FrequencyBandSelectionMode.values.firstWhere(
          (e) => e.name == savedDefaultBandMode,
          orElse: () => FrequencyBandSelectionMode.toneDetection,
        );
      }
    } else {
      _defaultBandSelectionMode = FrequencyBandSelectionMode.toneDetection;
    }

    final savedBandMode = prefs.getString('frequency_band_selection_mode') ?? savedDefaultBandMode;
    if (savedBandMode != null) {
      if (savedBandMode == 'tone' || savedBandMode == 'toneDetection') {
        _bandSelectionMode = FrequencyBandSelectionMode.toneDetection;
      } else if (savedBandMode == 'auto' || savedBandMode == 'dominant') {
        _bandSelectionMode = FrequencyBandSelectionMode.dominant;
      } else {
        _bandSelectionMode = FrequencyBandSelectionMode.values.firstWhere(
          (e) => e.name == savedBandMode,
          orElse: () => _defaultBandSelectionMode,
        );
      }
    } else {
      _bandSelectionMode = _defaultBandSelectionMode;
    }

    final savedTonalConfigJson = prefs.getString('tonal_custom_config_json');
    if (savedTonalConfigJson != null) {
      try {
        final decoded = jsonDecode(savedTonalConfigJson) as Map<String, dynamic>;
        _tonalConfig = TonalMethodConfig.fromJson(decoded);
      } catch (_) {}
    } else {
      final savedTonalMethod = prefs.getString('tonal_method_id');
      final savedTonalProfile = prefs.getString('tonal_profile_id');
      if (savedTonalMethod != null) {
        final method = TonalMethodId.values.firstWhere(
          (m) => m.name == savedTonalMethod,
          orElse: () => TonalMethodId.ceaExtendedIso,
        );
        final profile = savedTonalProfile != null
            ? TonalProfileId.values.firstWhere(
                (p) => p.name == savedTonalProfile,
                orElse: () => (method == TonalMethodId.ceaExtendedIso
                    ? TonalProfileId.ceaBalancedLf
                    : TonalProfileId.referencePreset),
              )
            : null;
        _tonalConfig = TonalMethodConfig.createForMethod(method, profile);
      }
    }
    recomputeTonalDetection();

    _dashboardScale = prefs.getDouble('dashboard_row_scale') ?? 1.0;

    _showInversionBorder = prefs.getBool('show_inversion_border') ?? true;
    _defaultWeightZ = prefs.getBool('default_weight_z') ?? true;
    _defaultWeightC = prefs.getBool('default_weight_c') ?? true;
    _defaultWeightA = prefs.getBool('default_weight_a') ?? true;
    if (!_defaultWeightZ && !_defaultWeightC && !_defaultWeightA) {
      _defaultWeightZ = true;
      _defaultWeightC = true;
      _defaultWeightA = true;
    }

    final savedCardLayout = prefs.getString('frequency_tonal_card_layout');
    if (savedCardLayout != null) {
      _frequencyTonalCardLayout = FrequencyTonalCardLayout.values.firstWhere(
        (e) => e.name == savedCardLayout,
        orElse: () => FrequencyTonalCardLayout.twoColumn,
      );
    }

    // Load Time History Settings
    final savedPauseMode = prefs.getString('time_history_pause_mode');
    if (savedPauseMode != null) {
      _timeHistoryPauseMode = HistoryPauseMode.values.firstWhere(
        (e) => e.name == savedPauseMode,
        orElse: () => HistoryPauseMode.showGap,
      );
    }
    _timeHistoryShowPauseBreakLine = prefs.getBool('time_history_show_pause_break_line') ?? true;
    _timeHistoryAutoSave = prefs.getBool('time_history_auto_save') ?? true;
    _timeHistoryConnectPauseGap = prefs.getBool('time_history_connect_pause_gap') ?? false;

    final savedMissingMode = prefs.getString('time_history_missing_data_mode');
    if (savedMissingMode != null) {
      _timeHistoryMissingDataMode = HistoryMissingDataMode.values.firstWhere(
        (e) => e.name == savedMissingMode,
        orElse: () => HistoryMissingDataMode.keepEmpty,
      );
    }

    final savedStylesJson = prefs.getString('time_history_trace_styles');
    if (savedStylesJson != null) {
      try {
        final decoded = jsonDecode(savedStylesJson) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          if (entry.value is Map<String, dynamic>) {
            var config = TraceStyleConfig.fromJson(
              entry.value as Map<String, dynamic>,
              Colors.cyanAccent,
            );
            // Migrate legacy purple colors to the user-requested palette
            if (entry.key == 'total_calc_laeq') {
              final val = config.color.toARGB32();
              if (val == 0xFFA855F7 || val == 0xFF9333EA || val == 0xFF7C3AED || val == 0xFF8B5CF6) {
                config = config.copyWith(color: const Color(0xFFEC4899));
              }
            } else if (entry.key == 'live_las') {
              final val = config.color.toARGB32();
              if (val == 0xFFA855F7 || val == 0xFF9333EA || val == 0xFF7C3AED) {
                config = config.copyWith(color: const Color(0xFFE11D48));
              }
            } else if (entry.key == 'live_lai') {
              final val = config.color.toARGB32();
              if (val == 0xFFA855F7 || val == 0xFF9333EA || val == 0xFF7C3AED) {
                config = config.copyWith(color: const Color(0xFFDB2777));
              }
            }
            _traceStyles[entry.key] = config;
          }
        }
      } catch (_) {}
    }

    await markerEngine.loadCustomLabels();
    await loadArchivedMarkerSessions();

    _setupMarkerEngineContextProvider();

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
      _recordTimeHistoryPoint(data);
      evaluateMarkerTelemetry(data);
      if (_bandSelectionMode == FrequencyBandSelectionMode.toneDetection) {
        recomputeTonalDetection();
      }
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
      if (oldState == state) {
        // State has not changed; ignore periodic poll echoes
        return;
      }
      _slmState = state;
      if (state == SlmMeasurementState.running && oldState != SlmMeasurementState.running && oldState != SlmMeasurementState.paused) {
        // Scoped measurement lifecycle: save previous session markers & annotations if any existed and not logging app history
        if (!_isTimeHistoryLoggingActive && markerEngine.markers.isNotEmpty) {
          archiveAndClearCurrentMarkers(reason: 'new_measurement', silent: true);
        }
        archiveAndClearActiveAnnotations(silent: true);
        _measurementStartAppTime = DateTime.now();
        _measurementStartSlmTime = (webXiClient.estimatedSlmTime?.toLocal()) ?? DateTime.now();
        _activeSavedMeasurement = null;
        timeHistoryBuffer.clear();
        _timeHistorySessionStart = DateTime.now();
        _isTimeHistoryLoggingActive = true;
        _isTimeHistoryLoggingPaused = false;
        _timeHistoryAccumulatedPauseSeconds = 0.0;
        _timeHistoryLastPauseTimestamp = null;
        _timeHistoryPendingResumeMarker = false;
        if (_autoPushGps && !isSlmGpsLocked) {
          pushHostGpsToSlm();
        }
      } else if (state == SlmMeasurementState.paused && oldState == SlmMeasurementState.running) {
        if (!_isTimeHistoryLoggingPaused) {
          _isTimeHistoryLoggingPaused = true;
          _timeHistoryLastPauseTimestamp = DateTime.now();
        }
      } else if (oldState == SlmMeasurementState.paused && state == SlmMeasurementState.running) {
        if (_isTimeHistoryLoggingPaused) {
          resumeTimeHistoryLogging();
        }
      } else if (oldState == SlmMeasurementState.resultMeasured && state == SlmMeasurementState.activated) {
        // Hardware meter buffer reset (Stop button pressed a second time on meter)
        archiveAndClearActiveAnnotations(silent: true);
        if (!_isTimeHistoryLoggingActive) {
          if (markerEngine.markers.isNotEmpty) {
            archiveAndClearCurrentMarkers(reason: 'measurement_reset', silent: true);
          }
          markerEngine.stopAllMarkers();
          _measurementStartAppTime = null;
          _measurementStartSlmTime = null;
        }
      } else if ((oldState == SlmMeasurementState.running || oldState == SlmMeasurementState.paused) &&
                 (state == SlmMeasurementState.resultMeasured || state == SlmMeasurementState.activated || state == SlmMeasurementState.stopped)) {
        if (oldState == SlmMeasurementState.running && _autoPushGps && !isSlmGpsLocked) {
          pushHostGpsToSlm();
        }
        if (!_isTimeHistoryLoggingActive) {
          markerEngine.stopAllMarkers();
          _measurementStartAppTime = null;
          _measurementStartSlmTime = null;
        }
      }
      notifyListeners();
    };

    webXiClient.onDeviceInfoUpdated = (info) {
      _deviceInfo = info;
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
        _recordTimeHistoryPoint(data);
        evaluateMarkerTelemetry(data);
        if (_bandSelectionMode == FrequencyBandSelectionMode.toneDetection) {
          recomputeTonalDetection();
        }
        if (sessionManager.loggingState == LoggingState.logging) {
          sessionManager.recordData(data);
        }
        notifyListeners();
      }
    };

    // Wire Demo Audio Service to Demo Engine for synchronized acoustic playback
    demoEngine.audioService = demoAudioService;
    demoAudioService.addListener(notifyListeners);
    _loadDemoAudioSettings();

    // Start demo generator for Demo Studio preview (Event-based default per user spec)
    demoEngine.setProfile(DemoProfile.eventBased);
    demoEngine.start();

    // Auto-connect probe to physically attached SLM (e.g. 192.168.137.178)
    if (_recentIps.isNotEmpty) {
      connectToSlm(_recentIps.first);
    }
  }

  void _setupMarkerEngineContextProvider() {
    // Wire marker engine context provider for relative measurement offsets and SLM hardware timestamps
    markerEngine.contextProvider = () {
      final isSlmMeasuring = isConnected && _slmState == SlmMeasurementState.running;
      final isDemoMeasuring = isDemo && _slmState == SlmMeasurementState.running;
      final isTimeHistoryLogging = _isTimeHistoryLoggingActive && _timeHistorySessionStart != null;
      final isSessionLogging = sessionManager.loggingState == LoggingState.logging;

      if (isSlmMeasuring) {
        return MarkerMeasurementContext(
          isMeasurementActive: true,
          measurementStartTime: _measurementStartAppTime ?? _timeHistorySessionStart,
          currentSlmTime: webXiClient.estimatedSlmTime?.toLocal(),
          isSlmSource: true,
          currentElapsedSeconds: currentSessionElapsedSeconds,
        );
      } else if (isDemoMeasuring) {
        return MarkerMeasurementContext(
          isMeasurementActive: true,
          measurementStartTime: _measurementStartAppTime ?? _timeHistorySessionStart,
          currentSlmTime: null,
          isSlmSource: false,
          currentElapsedSeconds: currentSessionElapsedSeconds,
        );
      } else if (isTimeHistoryLogging) {
        return MarkerMeasurementContext(
          isMeasurementActive: true,
          measurementStartTime: _timeHistorySessionStart,
          currentSlmTime: null,
          isSlmSource: false,
          currentElapsedSeconds: currentSessionElapsedSeconds,
        );
      } else if (isSessionLogging) {
        return MarkerMeasurementContext(
          isMeasurementActive: true,
          measurementStartTime: sessionManager.sessionStartTime,
          currentSlmTime: null,
          isSlmSource: false,
          currentElapsedSeconds: sessionManager.sessionStartTime != null
              ? DateTime.now().difference(sessionManager.sessionStartTime!).inMilliseconds / 1000.0
              : null,
        );
      }
      return const MarkerMeasurementContext(
        isMeasurementActive: false,
        measurementStartTime: null,
        currentSlmTime: null,
        isSlmSource: false,
      );
    };
  }

  Future<bool> sendSlmKey(String key) async {
    if (_isPreviewOnly) return false;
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

  /// Requests turning ON the physical SLM display without changing brightness,
  /// colour scheme, measurement state, or invoking the Find/Locate LED ring.
  Future<DisplayActionResult> requestPhysicalScreenOn() async {
    final res = await displayControlService.requestScreenOn(
      isConnected: isConnected,
      isDemo: isDemo,
      firmwareVersion: _deviceInfo.firmwareVersion,
    );
    if (res.status == DisplayActionStatus.confirmed) {
      _physicalDisplayState = DisplayPhysicalState.awake;
      _isScreenSleeping = false;
      notifyListeners();
    }
    return res;
  }

  /// Requests turning OFF the physical SLM display immediately without interrupting
  /// measurements, recording, connectivity, or remote operations.
  Future<DisplayActionResult> requestPhysicalScreenOff() async {
    final res = await displayControlService.requestScreenOff(
      isConnected: isConnected,
      isDemo: isDemo,
      firmwareVersion: _deviceInfo.firmwareVersion,
    );
    if (res.status == DisplayActionStatus.confirmed) {
      _physicalDisplayState = DisplayPhysicalState.asleep;
      _isScreenSleeping = true;
      notifyListeners();
    }
    return res;
  }

  /// Sets native auto screen-off timeout via Web-XI
  /// [minutes]: 0 = Never, 2 = 2 min, 5 = 5 min, 10 = 10 min
  Future<bool> setNativePowerDisplayOffTimeout(int minutes) async {
    return await displayControlService.setNativePowerDisplayOffTimeout(minutes);
  }

  /// Attempts an experimental remote hardware wake pulse using a safe remote keyUp signal.
  Future<bool> attemptExperimentalKeyWake() async {
    if (isConnected) {
      final ok = await displayControlService.attemptExperimentalKeyWake();
      if (ok) {
        _isScreenSleeping = false;
        notifyListeners();
      }
      return ok;
    }
    return false;
  }

  /// Inspects physical display control capabilities
  Future<SlmDisplayCapability> inspectDisplayCapabilities() async {
    return await displayControlService.inspectCapabilities(
      isConnected: isConnected,
      isDemo: isDemo,
      firmwareVersion: _deviceInfo.firmwareVersion,
      firmwareVariant: _slmAboutData?.hardwareVersion,
    );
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
    if (_isPreviewOnly) return;
    // Clear any loaded saved measurement when starting an active measurement
    if (_slmState != SlmMeasurementState.running && _slmState != SlmMeasurementState.measuring) {
      _activeSavedMeasurement = null;
      archiveAndClearActiveAnnotations(silent: true);
      final measId = 'Meas_${DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first}';
      _gpsIntegrationState = _gpsIntegrationState.copyWith(measurementId: measId);
      if (isConnected) {
        refreshSlmGpsStatus().then((_) {
          if (!_gpsIntegrationState.hasValidCoordinates) {
            startGpsRetrySequence(maxAttempts: 6, intervalSeconds: 5);
          }
        });
      }
    }
    if (isConnected) {
      if (_autoPushGps && _slmState != SlmMeasurementState.running && _slmState != SlmMeasurementState.measuring) {
        if (!isSlmGpsLocked) {
          pushHostGpsToSlm();
        }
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

  Future<void> stopMeasurement({BuildContext? context}) async {
    if (_isPreviewOnly) return;

    final bool isAlreadyStopped = !isMeasuring && !isPaused;
    final now = DateTime.now();

    // Check double-tap Stop clearing workflow if measurement is already stopped
    if (isAlreadyStopped && _markerClearingWorkflow == MarkerClearingWorkflow.doubleTapStop) {
      if (_lastStopTapTime != null && now.difference(_lastStopTapTime!).inMilliseconds < 1500) {
        if (markerEngine.markers.isNotEmpty) {
          await archiveAndClearCurrentMarkers(reason: 'double_tap_stop', silent: false, context: context);
          _lastStopTapTime = null;
          return;
        }
      }
      _lastStopTapTime = now;
      if (context != null && context.mounted && markerEngine.markers.isNotEmpty) {
        StorageService.showNotification(
          context,
          'Tap Stop again to clear previous session markers',
          icon: Icons.cleaning_services_outlined,
          color: HbkgColors.amberWarning,
        );
      }
    } else {
      _lastStopTapTime = now;
    }

    markerEngine.stopAllMarkers();
    _measurementStartAppTime = null;
    _measurementStartSlmTime = null;
    if (isConnected) {
      if (_autoPushGps && !isSlmGpsLocked) {
        pushHostGpsToSlm();
      }
      await webXiClient.stop();
      await refreshSlmGpsStatus();
      if (_gpsIntegrationState.hasValidCoordinates) {
        await saveGpsNowToCurrentMeasurement();
      }
      if (_autoSyncMarkersToSlm && markerEngine.markers.isNotEmpty) {
        await syncMarkersToSlm(silent: true);
      }
      await refreshSlmFiles();
    } else {
      setSlmMeasurementState(SlmMeasurementState.stopped);
    }
  }

  /// Pushes active markers marked by HBKG into physical SLM internal storage
  /// conforming to official B&K schema (`/WebXi/Applications/SLM/AppData/Attached/<Date>/<Timestamp>/<GUID>.bkc`)
  Future<bool> syncMarkersToSlm({BuildContext? context, bool silent = false}) async {
    if (!isConnected) {
      if (!silent && context != null && context.mounted) {
        StorageService.showNotification(
          context,
          'SLM offline. Connect to physical instrument to push markers.',
          icon: Icons.cloud_off,
          color: HbkgColors.amberWarning,
        );
      }
      return false;
    }

    if (markerEngine.markers.isEmpty) {
      if (!silent && context != null && context.mounted) {
        StorageService.showNotification(
          context,
          'No markers recorded in active session to push.',
          icon: Icons.info_outline,
          color: HbkgColors.blueSecondary,
        );
      }
      return false;
    }

    final startTime = _liveData?.measurementStartTime ??
        _measurementStartAppTime ??
        _measurementStartSlmTime ??
        DateTime.now();

    final dateStr = '${startTime.year}_${startTime.month.toString().padLeft(2, '0')}_${startTime.day.toString().padLeft(2, '0')}';
    final timestampStr = '${startTime.year}_${startTime.month.toString().padLeft(2, '0')}_${startTime.day.toString().padLeft(2, '0')}_${startTime.hour.toString().padLeft(2, '0')}_${startTime.minute.toString().padLeft(2, '0')}_${startTime.second.toString().padLeft(2, '0')}';

    final markerBkcBytes = MarkerBkcService.generateMarkersBkc(
      markers: markerEngine.markers,
      measurementStartTime: startTime,
    );

    final success = await webXiClient.pushMarkersToSlm(
      dateStr: dateStr,
      timestampStr: timestampStr,
      markerBkcBytes: markerBkcBytes,
      latitude: effectiveGpsLatitude ?? 6.9003,
      longitude: effectiveGpsLongitude ?? 79.9265,
    );

    if (success) {
      if (!silent && context != null && context.mounted) {
        StorageService.showNotification(
          context,
          'Successfully pushed ${markerEngine.markers.length} markers to SLM ($dateStr/$timestampStr)',
          icon: Icons.cloud_done,
          color: HbkgColors.greenLive,
        );
      }
      // Refresh files on instrument so attachment appears
      refreshSlmFiles();
      return true;
    } else {
      if (!silent && context != null && context.mounted) {
        StorageService.showNotification(
          context,
          'Failed to push markers to SLM. Check instrument connection.',
          icon: Icons.error_outline,
          color: HbkgColors.redOverload,
          isError: true,
        );
      }
      return false;
    }
  }

  Future<void> setAutoPushAnnotations(bool val) async {
    _autoPushAnnotations = val;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_push_annotations', val);
    notifyListeners();
  }

  Future<void> setAnnotationSettings({
    String? cameraResolution,
    int? imageQuality,
    int? cameraVideoCrf,
    int? screenVideoCrf,
    bool? exportMediaWithHtmlReport,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (cameraResolution != null) {
      _annotationCameraResolution = cameraResolution;
      await prefs.setString('annotation_camera_resolution', cameraResolution);
    }
    if (imageQuality != null) {
      _annotationImageQuality = imageQuality;
      await prefs.setInt('annotation_image_quality', imageQuality);
    }
    if (cameraVideoCrf != null) {
      _annotationCameraVideoCrf = cameraVideoCrf;
      await prefs.setInt('annotation_camera_video_crf', cameraVideoCrf);
    }
    if (screenVideoCrf != null) {
      _annotationScreenVideoCrf = screenVideoCrf;
      await prefs.setInt('annotation_screen_video_crf', screenVideoCrf);
    }
    if (exportMediaWithHtmlReport != null) {
      _exportMediaWithHtmlReport = exportMediaWithHtmlReport;
      await prefs.setBool('export_media_with_html_report', exportMediaWithHtmlReport);
    }
    notifyListeners();
  }

  Future<void> setExportMediaWithHtmlReport(bool val) async {
    _exportMediaWithHtmlReport = val;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('export_media_with_html_report', val);
    notifyListeners();
  }

  /// Returns authoritative timestamp for current acoustic data:
  /// Uses estimated SLM hardware clock if measuring/connected to physical instrument,
  /// otherwise uses host application/PC local clock.
  DateTime get authoritativeCurrentTime {
    if (isConnected && webXiClient.estimatedSlmTime != null) {
      return webXiClient.estimatedSlmTime!.toLocal();
    }
    return DateTime.now();
  }

  /// Whether authoritative clock source is currently the physical SLM
  bool get isUsingSlmClock => isConnected && webXiClient.estimatedSlmTime != null;

  /// Adds a new field annotation, auto-tags current measurement timeline and GPS,
  /// saves to preferences, and pushes to SLM if auto-push is enabled.
  Future<AcousticAnnotation> addAnnotation({
    required String text,
    AnnotationType type = AnnotationType.text,
    double? elapsedSeconds,
    double? customElapsedSeconds,
    DateTime? customTimestamp,
    double? lat,
    double? lon,
    double? alt,
    String? mediaFilePath,
    String? mediaThumbnailPath,
    AnnotationMediaSource? mediaSource,
    String? mediaMimeType,
    int? mediaFileSizeBytes,
    double? mediaDurationSeconds,
    int? imageWidth,
    int? imageHeight,
    BuildContext? context,
    bool silent = false,
  }) async {
    final now = customTimestamp ?? authoritativeCurrentTime;
    final utc = now.toUtc();
    // Generate official 36-char GUID compliant with B&K ENP schema (so ENP Guid.TryParse succeeds)
    _annotationCounter++;
    final counterHex = (_annotationCounter & 0xFFF).toRadixString(16).padLeft(3, '0');
    final randHex = (now.microsecondsSinceEpoch & 0xFFFFFFFFF).toRadixString(16).padLeft(9, '0');
    final id = 'b806e80e-1111-4000-8000-$counterHex$randHex';
    final idx = _annotations.length + 1;

    // Use active session elapsed seconds if measuring or logging
    final activeStart = measurementStartTime ?? _timeHistorySessionStart;
    final double? elapsed = elapsedSeconds ?? customElapsedSeconds ??
        (_isTimeHistoryLoggingActive
            ? currentSessionElapsedSeconds
            : ((isMeasuring || isPaused || isResultMeasured) && activeStart != null
                ? max(0.0, now.difference(activeStart).inMilliseconds / 1000.0)
                : null));

    final annotation = AcousticAnnotation(
      id: id,
      index: idx,
      type: type,
      text: text.trim(),
      elapsedSeconds: elapsed,
      deviceTimestamp: now,
      utcTimestamp: utc,
      latitude: lat ?? effectiveGpsLatitude,
      longitude: lon ?? effectiveGpsLongitude,
      altitude: alt ?? effectiveGpsAltitude,
      uncertainty: _annotationGpsUncertainty,
      measurementDisplayName: activeMeasurementDisplayName,
      mediaFilePath: mediaFilePath,
      mediaThumbnailPath: mediaThumbnailPath,
      mediaSource: mediaSource,
      mediaMimeType: mediaMimeType,
      mediaFileSizeBytes: mediaFileSizeBytes,
      mediaDurationSeconds: mediaDurationSeconds,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
    );

    _annotations.add(annotation);
    await _saveAnnotationsToPrefs();
    notifyListeners();

    if (_autoPushAnnotations && isConnected) {
      await pushAnnotationToSlm(annotation, context: context, silent: silent);
    }

    return annotation;
  }

  /// Pushes an individual annotation to physical SLM AppData
  Future<bool> pushAnnotationToSlm(
    AcousticAnnotation annotation, {
    BuildContext? context,
    bool silent = false,
  }) async {
    if (!isConnected) {
      if (!silent && context != null && context.mounted) {
        StorageService.showNotification(
          context,
          'SLM offline. Connect to physical instrument to push annotations.',
          icon: Icons.cloud_off,
          color: HbkgColors.amberWarning,
        );
      }
      return false;
    }

    // Determine target measurement directory if active
    String? measurementId;
    final rawStart = _liveData?.measurementStartTime ??
        _measurementStartAppTime ??
        _measurementStartSlmTime;
    final startTime = rawStart != null
        ? (rawStart.isUtc ? rawStart.toLocal() : rawStart)
        : null;

    if (startTime != null && (isMeasuring || isPaused || isResultMeasured)) {
      final dateStr = '${startTime.year}_${startTime.month.toString().padLeft(2, '0')}_${startTime.day.toString().padLeft(2, '0')}';
      final timestampStr = '${startTime.year}_${startTime.month.toString().padLeft(2, '0')}_${startTime.day.toString().padLeft(2, '0')}_${startTime.hour.toString().padLeft(2, '0')}_${startTime.minute.toString().padLeft(2, '0')}_${startTime.second.toString().padLeft(2, '0')}';
      measurementId = '$dateStr/$timestampStr';
    }

    final success = await webXiClient.pushAcousticAnnotation(
      annotation: annotation,
      measurementId: measurementId,
      measurementStartTime: startTime,
    );

    if (success) {
      final idx = _annotations.indexWhere((a) => a.id == annotation.id);
      final synced = annotation.copyWith(
        isSyncedToSlm: true,
        slmDestination: measurementId != null ? 'Attached/$measurementId' : 'UnAttached/${annotation.id}',
      );

      // Once pushed successfully to SLM save file, delete it from the active list
      if (idx != -1) {
        _annotations.removeAt(idx);
        for (int i = 0; i < _annotations.length; i++) {
          _annotations[i] = _annotations[i].copyWith(index: i + 1);
        }
      }

      // Move it to historical archive and auto-prune items older than 90 days (3 months)
      _archivedAnnotations.removeWhere((a) => a.id == annotation.id);
      _archivedAnnotations.insert(0, synced);
      await pruneOldArchivedAnnotations();

      await _saveAnnotationsToPrefs();
      await _saveArchivedAnnotationsToPrefs();
      notifyListeners();

      if (!silent && context != null && context.mounted) {
        StorageService.showNotification(
          context,
          'Annotation #${annotation.index} pushed to SLM (${measurementId ?? "UnAttached"}) and moved to archive.',
          icon: Icons.cloud_done,
          color: HbkgColors.greenLive,
        );
      }
      return true;
    } else {
      if (!silent && context != null && context.mounted) {
        StorageService.showNotification(
          context,
          'Failed to push annotation #${annotation.index} to SLM.',
          icon: Icons.error_outline,
          isError: true,
        );
      }
      return false;
    }
  }

  /// Pushes all unsynced annotations to SLM
  Future<int> pushAllUnsyncedAnnotations({BuildContext? context, bool silent = false}) async {
    if (!isConnected) {
      if (!silent && context != null && context.mounted) {
        StorageService.showNotification(
          context,
          'SLM offline. Connect to physical instrument to push annotations.',
          icon: Icons.cloud_off,
          color: HbkgColors.amberWarning,
        );
      }
      return 0;
    }

    final unsynced = _annotations.where((a) => !a.isSyncedToSlm).toList();
    if (unsynced.isEmpty) {
      if (!silent && context != null && context.mounted) {
        StorageService.showNotification(
          context,
          'All annotations are already synced with the SLM.',
          icon: Icons.check_circle_outline,
          color: HbkgColors.greenLive,
        );
      }
      return 0;
    }

    int successCount = 0;
    for (final a in unsynced) {
      final ok = await pushAnnotationToSlm(a, silent: true);
      if (ok) successCount++;
    }

    if (!silent && context != null && context.mounted) {
      StorageService.showNotification(
        context,
        'Synced and archived $successCount of ${unsynced.length} annotations to SLM.',
        icon: Icons.cloud_done,
        color: successCount > 0 ? HbkgColors.greenLive : HbkgColors.amberWarning,
      );
    }

    return successCount;
  }

  Future<void> updateAnnotation({
    required String id,
    String? text,
    double? elapsedSeconds,
    DateTime? deviceTimestamp,
  }) async {
    final idx = _annotations.indexWhere((a) => a.id == id);
    if (idx != -1) {
      _annotations[idx] = _annotations[idx].copyWith(
        text: text?.trim(),
        elapsedSeconds: elapsedSeconds,
        deviceTimestamp: deviceTimestamp,
        utcTimestamp: deviceTimestamp?.toUtc(),
      );
      await _saveAnnotationsToPrefs();
      notifyListeners();
      return;
    }
    final archIdx = _archivedAnnotations.indexWhere((a) => a.id == id);
    if (archIdx != -1) {
      _archivedAnnotations[archIdx] = _archivedAnnotations[archIdx].copyWith(
        text: text?.trim(),
        elapsedSeconds: elapsedSeconds,
        deviceTimestamp: deviceTimestamp,
        utcTimestamp: deviceTimestamp?.toUtc(),
      );
      await _saveArchivedAnnotationsToPrefs();
      notifyListeners();
    }
  }

  Future<void> updateAnnotationText(String id, String newText) async {
    await updateAnnotation(id: id, text: newText);
  }

  Future<void> deleteAnnotation(String id) async {
    _annotations.removeWhere((a) => a.id == id);
    for (int i = 0; i < _annotations.length; i++) {
      _annotations[i] = _annotations[i].copyWith(index: i + 1);
    }
    await _saveAnnotationsToPrefs();
    notifyListeners();
  }

  /// Deletes a specific archived annotation from the historical archive
  Future<void> deleteArchivedAnnotation(String id) async {
    _archivedAnnotations.removeWhere((a) => a.id == id);
    await _saveArchivedAnnotationsToPrefs();
    notifyListeners();
  }

  /// Archives all currently active annotations to the historical archive and clears active list.
  Future<void> archiveAndClearActiveAnnotations({BuildContext? context, bool silent = false}) async {
    final count = _annotations.length;
    if (count == 0) return;
    for (final a in _annotations) {
      _archivedAnnotations.removeWhere((item) => item.id == a.id);
      _archivedAnnotations.insert(0, a);
    }
    _annotations.clear();
    await pruneOldArchivedAnnotations();
    await _saveAnnotationsToPrefs();
    await _saveArchivedAnnotationsToPrefs();
    notifyListeners();
    if (!silent && context != null && context.mounted) {
      StorageService.showNotification(
        context,
        'Saved $count active annotation(s) to archive and cleared active list.',
        icon: Icons.archive_outlined,
        color: HbkgColors.greenLive,
      );
    }
  }

  Future<void> clearAllAnnotations({BuildContext? context, bool silent = false}) async {
    _annotations.clear();
    await _saveAnnotationsToPrefs();
    notifyListeners();
    if (!silent && context != null && context.mounted) {
      StorageService.showNotification(
        context,
        'Active field annotations cleared without saving.',
        icon: Icons.delete_outline,
        color: HbkgColors.amberWarning,
      );
    }
  }

  /// Clears historical archive of annotations
  Future<void> clearArchivedAnnotations({BuildContext? context, bool silent = false}) async {
    _archivedAnnotations.clear();
    await _saveArchivedAnnotationsToPrefs();
    notifyListeners();
    if (!silent && context != null && context.mounted) {
      StorageService.showNotification(
        context,
        'Historical annotation archive cleared.',
        icon: Icons.cleaning_services_outlined,
      );
    }
  }

  /// Auto-prunes archived annotations older than 90 days (3 months retention)
  Future<void> pruneOldArchivedAnnotations() async {
    final cutoff = DateTime.now().subtract(const Duration(days: 90));
    final before = _archivedAnnotations.length;
    _archivedAnnotations.removeWhere((a) => a.deviceTimestamp.isBefore(cutoff));
    if (_archivedAnnotations.length != before) {
      await _saveArchivedAnnotationsToPrefs();
    }
  }

  Future<void> _saveAnnotationsToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _annotations.map((a) => jsonEncode(a.toJson())).toList();
      await prefs.setStringList('hbkg_saved_annotations', jsonList);
    } catch (e) {
      debugPrint('[AppState] Error saving annotations: $e');
    }
  }

  Future<void> _saveArchivedAnnotationsToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _archivedAnnotations.map((a) => jsonEncode(a.toJson())).toList();
      await prefs.setStringList('hbkg_archived_annotations', jsonList);
    } catch (e) {
      debugPrint('[AppState] Error saving archived annotations: $e');
    }
  }

  bool _hasLoadedAnnotations = false;

  Future<void> _loadAnnotationsFromPrefs(SharedPreferences prefs) async {
    if (_hasLoadedAnnotations) return;
    _hasLoadedAnnotations = true;
    try {
      await _loadArchivedAnnotationsFromPrefs(prefs);
      final jsonList = prefs.getStringList('hbkg_saved_annotations');
      if (jsonList != null && jsonList.isNotEmpty) {
        // Automatically archive leftover annotations from previous sessions
        // so that new sessions start completely clean with no stale notes.
        for (final raw in jsonList) {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          final a = AcousticAnnotation.fromJson(map);
          _archivedAnnotations.removeWhere((item) => item.id == a.id);
          _archivedAnnotations.insert(0, a);
        }
        await prefs.remove('hbkg_saved_annotations');
        await _saveArchivedAnnotationsToPrefs();
      }
    } catch (e) {
      debugPrint('[AppState] Error loading annotations: $e');
    }
  }

  Future<void> _loadArchivedAnnotationsFromPrefs(SharedPreferences prefs) async {
    try {
      final jsonList = prefs.getStringList('hbkg_archived_annotations');
      if (jsonList != null) {
        _archivedAnnotations.clear();
        for (final raw in jsonList) {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          _archivedAnnotations.add(AcousticAnnotation.fromJson(map));
        }
        await pruneOldArchivedAnnotations();
      }
    } catch (e) {
      debugPrint('[AppState] Error loading archived annotations: $e');
    }
  }

  static const String markersSavedSubFolder = 'markers-saved';

  /// Resolves the absolute Directory for `<defaultWorkingFolder>/markers-saved/`
  Future<Directory> getMarkersSavedDirectory() async {
    String basePath = _defaultWorkingFolder;
    if (basePath.isEmpty) {
      basePath = await StorageService.getInitialDefaultFolder();
    }
    final dir = Directory('$basePath${Platform.pathSeparator}$markersSavedSubFolder');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Archives current in-memory acoustic markers to disk (`markers-saved/<timestamp>_markers_<index>.json`
  /// and companion `.csv`), scopes them to the current measurement session, and clears them from memory.
  Future<ArchivedMarkerSession?> archiveAndClearCurrentMarkers({
    required String reason,
    BuildContext? context,
    bool silent = false,
  }) async {
    if (markerEngine.markers.isEmpty) return null;

    // 1. Seal any active markers so durations are finalized
    markerEngine.stopAllMarkers();

    // 2. Increment session index
    _markerSessionCounter++;

    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final h = now.hour.toString().padLeft(2, '0');
    final min = now.minute.toString().padLeft(2, '0');
    final s = now.second.toString().padLeft(2, '0');
    final timestampPrefix = '$y$m${d}_$h$min$s';

    final slmMeasurement = activeMeasurementDisplayName.isNotEmpty
        ? activeMeasurementDisplayName
        : (activeMeasurementFileName.isNotEmpty ? activeMeasurementFileName : 'Measurement #$_markerSessionCounter');

    final markersSnapshot = List<AcousticMarker>.from(markerEngine.markers);

    // 3. Clear active session markers immediately from memory so state transitions are synchronous
    markerEngine.clear();

    final session = ArchivedMarkerSession(
      sessionId: 'session_${now.millisecondsSinceEpoch}_$_markerSessionCounter',
      localTimestamp: now,
      sessionIndex: _markerSessionCounter,
      slmMeasurementNumber: slmMeasurement,
      markers: markersSnapshot,
    );
    _archivedMarkerSessions.insert(0, session);

    final dir = await getMarkersSavedDirectory();
    final jsonFileName = '${timestampPrefix}_markers_$_markerSessionCounter.json';
    final csvFileName = '${timestampPrefix}_markers_$_markerSessionCounter.csv';
    final jsonFile = File('${dir.path}${Platform.pathSeparator}$jsonFileName');
    final csvFile = File('${dir.path}${Platform.pathSeparator}$csvFileName');

    try {
      await jsonFile.writeAsString(const JsonEncoder.withIndent('  ').convert(session.toJson()));
      final csvLines = [AcousticMarker.csvHeader(), ...markersSnapshot.map((mk) => mk.toCsvRow())];
      await csvFile.writeAsString(csvLines.join('\n'));
    } catch (e) {
      debugPrint('[AppState] Failed writing archived marker session: $e');
    }

    if (!silent && context != null && context.mounted) {
      StorageService.showNotification(
        context,
        'Archived ${session.totalMarkers} markers (#${session.sessionIndex}) to markers-saved/',
        icon: Icons.archive_outlined,
        color: HbkgColors.greenLive,
      );
    }

    notifyListeners();
    return session;
  }

  /// Loads all archived marker session JSON files from `<defaultWorkingFolder>/markers-saved/`
  Future<List<ArchivedMarkerSession>> loadArchivedMarkerSessions() async {
    try {
      final dir = await getMarkersSavedDirectory();
      if (!await dir.exists()) return [];

      final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList();
      final List<ArchivedMarkerSession> list = [];
      int maxIndex = 0;

      for (final file in files) {
        try {
          final content = await file.readAsString();
          final data = jsonDecode(content) as Map<String, dynamic>;
          final session = ArchivedMarkerSession.fromJson(data, filePath: file.path);
          list.add(session);
          if (session.sessionIndex > maxIndex) {
            maxIndex = session.sessionIndex;
          }
        } catch (e) {
          debugPrint('[AppState] Error reading archived marker file ${file.path}: $e');
        }
      }

      list.sort((a, b) => b.localTimestamp.compareTo(a.localTimestamp));
      _archivedMarkerSessions.clear();
      _archivedMarkerSessions.addAll(list);
      if (maxIndex > _markerSessionCounter) {
        _markerSessionCounter = maxIndex;
      }
      notifyListeners();
      return list;
    } catch (e) {
      debugPrint('[AppState] Error loading archived marker sessions: $e');
      return [];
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
      await refreshSlmGpsStatus();
      await refreshSlmLoggingStatus();
      _startSlmGpsPolling();
      if (_autoPushGps && !isSlmGpsLocked) {
        await pushHostGpsToSlm();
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
    _stopSlmGpsPolling();
    _slmGpsStatus = null;
    _slmAboutData = null;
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
    demoEngine.stop();
    _connectionStatus = ConnectionStatus.disconnected;
    _deviceInfo = SlmDeviceInfo.empty;
    _slmFiles = [];
    _slmFilesError = null;
    notifyListeners();
  }

  void setDemoProfile(DemoProfile profile) {
    demoEngine.setProfile(profile);
    if (profile == DemoProfile.audioPlayback) {
      if (demoAudioService.isStopped && demoAudioService.playlist.isNotEmpty) {
        demoAudioService.play();
      }
    }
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
    final oldState = _slmState;
    if (oldState == state) {
      return; // No state change
    }
    _slmState = state;
    if ((state == SlmMeasurementState.running || state == SlmMeasurementState.measuring) &&
        oldState != SlmMeasurementState.running &&
        oldState != SlmMeasurementState.measuring &&
        oldState != SlmMeasurementState.paused) {
      if (!_isTimeHistoryLoggingActive && markerEngine.markers.isNotEmpty) {
        archiveAndClearCurrentMarkers(reason: 'new_measurement', silent: true);
      }
      archiveAndClearActiveAnnotations(silent: true);
      _activeSavedMeasurement = null;
      timeHistoryBuffer.clear();
      _timeHistorySessionStart = DateTime.now();
      _isTimeHistoryLoggingActive = true;
      _isTimeHistoryLoggingPaused = false;
      _timeHistoryAccumulatedPauseSeconds = 0.0;
      _timeHistoryLastPauseTimestamp = null;
      _timeHistoryPendingResumeMarker = false;
    } else if (state == SlmMeasurementState.paused &&
        (oldState == SlmMeasurementState.running || oldState == SlmMeasurementState.measuring)) {
      if (!_isTimeHistoryLoggingPaused) {
        _isTimeHistoryLoggingPaused = true;
        _timeHistoryLastPauseTimestamp = DateTime.now();
      }
    } else if (oldState == SlmMeasurementState.paused &&
        (state == SlmMeasurementState.running || state == SlmMeasurementState.measuring)) {
      if (_isTimeHistoryLoggingPaused) {
        resumeTimeHistoryLogging();
      }
    } else if (oldState == SlmMeasurementState.resultMeasured && state == SlmMeasurementState.activated) {
      _isTimeHistoryLoggingActive = false;
      if (markerEngine.markers.isNotEmpty) {
        archiveAndClearCurrentMarkers(reason: 'measurement_reset', silent: true);
      }
    }
    if ((oldState == SlmMeasurementState.running || oldState == SlmMeasurementState.measuring || oldState == SlmMeasurementState.paused) &&
        (state == SlmMeasurementState.resultMeasured || state == SlmMeasurementState.activated || state == SlmMeasurementState.stopped)) {
      if (!_isTimeHistoryLoggingActive) {
        markerEngine.stopAllMarkers();
        _measurementStartAppTime = null;
        _measurementStartSlmTime = null;
      }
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
      final loc = await GpsGeotagService.acquireNetworkLocation();
      if (loc != null) {
        final lat = loc['latitude'] as double;
        final lon = loc['longitude'] as double;
        final alt = (loc['altitude'] as num?)?.toDouble();
        final acc = (loc['accuracy'] as num?)?.toDouble() ?? 5.0;
        await setGpsCoordinates(latitude: lat, longitude: lon, altitude: alt, accuracy: acc);
        setAnnotationGpsCoordinates(lat: lat, lon: lon, alt: alt, uncertainty: acc);
        return true;
      }
      final uri = Uri.parse('http://ip-api.com/json/');
      final response = await http.get(uri).timeout(const Duration(milliseconds: 3500));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          final lat = (data['lat'] as num).toDouble();
          final lon = (data['lon'] as num).toDouble();
          await setGpsCoordinates(latitude: lat, longitude: lon);
          setAnnotationGpsCoordinates(lat: lat, lon: lon);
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

  /// Refreshes the SLM hardware GNSS status from instrument Web-XI API
  Future<void> refreshSlmGpsStatus() async {
    if (!isConnected) {
      if (_slmGpsStatus != null || _slmAboutData != null || _gpsIntegrationState.enabledStatus != GpsEnabledStatus.off) {
        _slmGpsStatus = null;
        _slmAboutData = null;
        _gpsIntegrationState = _gpsIntegrationState.copyWith(
          enabledStatus: GpsEnabledStatus.off,
        );
        notifyListeners();
      }
      return;
    }
    final status = await webXiClient.fetchSlmGpsStatus();
    if (status != null) {
      _slmGpsStatus = status;
    }
    final about = await webXiClient.fetchAboutData();
    if (about != null) {
      _slmAboutData = about;
    }

    if (about != null && about.hasValidGps) {
      final isFixLocked = (status?.clockSource == 4 || status?.clockSource == 5);
      _gpsIntegrationState = _gpsIntegrationState.copyWith(
        latitude: about.latitude,
        longitude: about.longitude,
        altitude: about.altitude,
        accuracyM: about.latitudePrecision ?? about.longitudePrecision ?? 5.0,
        source: GpsLocationSource.slmInternal,
        positionTime: about.slmTime,
        appCaptureTime: DateTime.now(),
        fixVerified: isFixLocked,
        enabledStatus: GpsEnabledStatus.on,
        savedStatus: isMeasuring || _slmState == SlmMeasurementState.resultMeasured
            ? GpsSavedStatus.savedInSlm
            : (_gpsIntegrationState.savedStatus == GpsSavedStatus.savedInApp
                ? GpsSavedStatus.savedInApp
                : GpsSavedStatus.notSaved),
      );
      if (_gpsIntegrationState.isRetrying) {
        cancelGpsRetrySequence();
      }
    } else {
      _gpsIntegrationState = _gpsIntegrationState.copyWith(
        enabledStatus: GpsEnabledStatus.on,
      );
    }
    notifyListeners();
  }

  /// Automatically retries reading SLM GPS every [intervalSeconds] until
  /// a fresh fix is obtained or [maxAttempts] is reached.
  Future<void> startGpsRetrySequence({int maxAttempts = 6, int intervalSeconds = 5}) async {
    if (!isConnected) return;
    _gpsRetryTimer?.cancel();
    int remaining = maxAttempts * intervalSeconds;
    _gpsIntegrationState = _gpsIntegrationState.copyWith(
      isRetrying: true,
      retryCountdownSeconds: remaining,
    );
    notifyListeners();

    _gpsRetryTimer = Timer.periodic(Duration(seconds: intervalSeconds), (timer) async {
      remaining -= intervalSeconds;
      await refreshSlmGpsStatus();
      if (_gpsIntegrationState.hasValidCoordinates || remaining <= 0 || !isConnected) {
        timer.cancel();
        _gpsRetryTimer = null;
        _gpsIntegrationState = _gpsIntegrationState.copyWith(
          isRetrying: false,
          retryCountdownSeconds: 0,
        );
        notifyListeners();
      } else {
        _gpsIntegrationState = _gpsIntegrationState.copyWith(
          retryCountdownSeconds: remaining,
        );
        notifyListeners();
      }
    });
  }

  /// Cancels any active GPS retry sequence
  void cancelGpsRetrySequence() {
    _gpsRetryTimer?.cancel();
    _gpsRetryTimer = null;
    _gpsIntegrationState = _gpsIntegrationState.copyWith(
      isRetrying: false,
      retryCountdownSeconds: 0,
    );
    notifyListeners();
  }

  /// Immediately attaches the current verified GPS position to the active measurement
  /// metadata in the app database and marks saved status as Saved in App.
  Future<bool> saveGpsNowToCurrentMeasurement() async {
    final lat = _gpsIntegrationState.latitude ?? effectiveGpsLatitude;
    final lon = _gpsIntegrationState.longitude ?? effectiveGpsLongitude;
    final alt = _gpsIntegrationState.altitude ?? effectiveGpsAltitude;

    if (lat == null || lon == null) return false;

    updateMetadata(_metadata.copyWith(
      latitude: lat,
      longitude: lon,
      altitude: alt,
    ));

    _gpsIntegrationState = _gpsIntegrationState.copyWith(
      latitude: lat,
      longitude: lon,
      altitude: alt,
      appCaptureTime: DateTime.now(),
      savedStatus: GpsSavedStatus.savedInApp,
    );
    notifyListeners();

    if (isConnected) {
      await pushHostGpsToSlm();
    }
    return true;
  }

  /// Sets fallback coordinates from Phone / Host device with explicit label
  void setPhoneGpsFallback({required double lat, required double lon, double? alt, double accuracy = 5.0}) {
    _gpsIntegrationState = _gpsIntegrationState.copyWith(
      latitude: lat,
      longitude: lon,
      altitude: alt,
      accuracyM: accuracy,
      source: GpsLocationSource.phoneHostFallback,
      appCaptureTime: DateTime.now(),
      fixVerified: true,
      savedStatus: GpsSavedStatus.savedInApp,
    );
    updateMetadata(_metadata.copyWith(latitude: lat, longitude: lon, altitude: alt));
    notifyListeners();
  }

  /// Sets manual coordinates with explicit label
  void setManualGpsCoordinates({required double lat, required double lon, double? alt}) {
    _gpsIntegrationState = _gpsIntegrationState.copyWith(
      latitude: lat,
      longitude: lon,
      altitude: alt,
      accuracyM: 0.0,
      source: GpsLocationSource.manualInput,
      appCaptureTime: DateTime.now(),
      fixVerified: true,
      savedStatus: GpsSavedStatus.savedInApp,
    );
    updateMetadata(_metadata.copyWith(latitude: lat, longitude: lon, altitude: alt));
    notifyListeners();
  }

  /// Explicitly refreshes the SLM About Data dictionary from instrument Web-XI API
  Future<SlmAboutData?> refreshSlmAboutData() async {
    if (!isConnected) return null;
    final about = await webXiClient.fetchAboutData();
    if (about != null) {
      _slmAboutData = about;
      notifyListeners();
    }
    return about;
  }

  /// Triggers active GPS acquisition on the physical SLM and refreshes data
  Future<bool> triggerSlmGpsAcquisition() async {
    if (!isConnected) return false;
    final success = await webXiClient.triggerGpsAcquisition();
    await refreshSlmGpsStatus();
    return success;
  }

  void _startSlmGpsPolling() {
    _slmGpsTimer?.cancel();
    _slmGpsTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      if (isConnected) {
        await refreshSlmGpsStatus();
      }
    });
  }

  void _stopSlmGpsPolling() {
    _slmGpsTimer?.cancel();
    _slmGpsTimer = null;
  }

  /// Sets Auto-Push GPS toggle and persists setting
  Future<void> setAutoPushGps(bool enabled) async {
    _autoPushGps = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_push_gps', enabled);
    if (enabled && isConnected && !isSlmGpsLocked) {
      await pushHostGpsToSlm();
    }
  }

  /// Sets Auto-Geotag Downloaded BKC Files toggle and persists setting
  Future<void> setAutoGeotagDownloadedBkc(bool enabled) async {
    _autoGeotagDownloadedBkc = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_geotag_downloaded_bkc', enabled);
  }

  /// Single unified master action to push Host GPS to the physical SLM:
  /// 1. Pushes companion annotation XML & note to AppData (/WebXi/Applications/SLM/AppData/UnAttached)
  ///    (for ENP desktop map pushpin & mobile Noise Partner parity).
  /// 2. Pushes coordinates to Slot 1 (GPS Location) in instrument metadata.
  Future<bool> pushHostGpsToSlm({
    double? lat,
    double? lon,
    double? alt,
    double? uncertainty,
    String? note,
  }) async {
    final targetLat = lat ?? effectiveGpsLatitude;
    final targetLon = lon ?? effectiveGpsLongitude;
    final targetAlt = alt ?? effectiveGpsAltitude;

    if (!isConnected || targetLat == null || targetLon == null) {
      _lastMainGpsPushStatus = isConnected ? 'No valid host GPS' : 'SLM Offline';
      _lastAnnotationGpsPushStatus = isConnected ? 'No valid host GPS' : 'SLM Offline';
      notifyListeners();
      return false;
    }

    _annotationLat = targetLat;
    _annotationLon = targetLon;
    if (targetAlt != null) _annotationAlt = targetAlt;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('saved_gps_latitude', targetLat);
    await prefs.setDouble('saved_gps_longitude', targetLon);
    if (targetAlt != null) await prefs.setDouble('saved_gps_altitude', targetAlt);

    final annotOk = await pushAnnotationGpsToSlm(
      lat: targetLat,
      lon: targetLon,
      alt: targetAlt,
      uncertainty: uncertainty,
      note: note,
    );
    final mainOk = await pushMainGpsToSlm(
      lat: targetLat,
      lon: targetLon,
      alt: targetAlt,
    );
    return annotOk || mainOk;
  }

  /// Sets dedicated Annotation GPS coordinates & metadata
  void setAnnotationGpsCoordinates({
    double? lat,
    double? lon,
    double? alt,
    double? uncertainty,
    String? note,
  }) async {
    if (lat != null) _annotationLat = lat;
    if (lon != null) _annotationLon = lon;
    if (alt != null) _annotationAlt = alt;
    if (uncertainty != null) _annotationGpsUncertainty = uncertainty;
    if (note != null) _annotationGpsNote = note;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (lat != null) await prefs.setDouble('saved_gps_latitude', lat);
    if (lon != null) await prefs.setDouble('saved_gps_longitude', lon);
    if (alt != null) await prefs.setDouble('saved_gps_altitude', alt);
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

    Uint8List finalBytes = bytes;
    if (_autoGeotagDownloadedBkc &&
        item.name.toLowerCase().endsWith('.total.bkc') &&
        effectiveGpsLatitude != null &&
        effectiveGpsLongitude != null) {
      if (!GpsGeotagService.hasValidGps(finalBytes)) {
        finalBytes = GpsGeotagService.patchBkcGps(
          finalBytes,
          latitude: effectiveGpsLatitude!,
          longitude: effectiveGpsLongitude!,
          altitude: effectiveGpsAltitude ?? 0.0,
        );
      }
    }

    if (context.mounted) {
      final saved = await StorageService.saveFile(
        context: context,
        appState: this,
        fileName: item.name,
        bytes: finalBytes,
        subFolder: 'SLM_Downloads',
      );

      // Harvest attached annotations (.jpg, .MOV, .aac, .bkc markers, .txt) if available on SLM
      if (isConnected && item.name.toLowerCase().endsWith('.total.bkc')) {
        try {
          final dateStr = item.dateGroup?.replaceAll('_', '-') ??
              (item.path.contains('/Data/') ? item.path.split('/Data/')[1].split('/')[0] : '');
          final parts = item.path.split('/');
          final measFolder = parts.length > 5 ? parts[5] : '';
          final timestampStr = measFolder.contains(r'$') ? measFolder.split(r'$')[0] : item.name.split('.').first;

          if (dateStr.isNotEmpty && timestampStr.isNotEmpty) {
            final attachedFiles = await webXiClient.fetchAttachedAnnotations(
              dateStr: dateStr,
              timestampStr: timestampStr,
            );
            if (attachedFiles.isNotEmpty) {
              int attachedCount = 0;
              for (final attName in attachedFiles) {
                final attBytes = await webXiClient.downloadAttachedFile(
                  dateStr: dateStr,
                  timestampStr: timestampStr,
                  fileName: attName,
                );
                if (attBytes != null && context.mounted) {
                  await StorageService.saveFile(
                    context: context,
                    appState: this,
                    fileName: attName,
                    bytes: attBytes,
                    subFolder: 'SLM_Downloads/Attached_$timestampStr',
                  );
                  attachedCount++;
                }
              }
              if (attachedCount > 0 && context.mounted) {
                StorageService.showNotification(
                  context,
                  'Downloaded $attachedCount attached annotation(s) for ${item.name}',
                  icon: Icons.attachment,
                  color: HbkgColors.greenLive,
                );
              }
            }
          }
        } catch (e) {
          debugPrint('Annotation harvesting notice: $e');
        }
      }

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
    recomputeTonalDetection();
    notifyListeners();
  }

  void clearActiveSavedMeasurement() {
    _activeSavedMeasurement = null;
    recomputeTonalDetection();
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
    if (!_mobileDashboardParameterOrder.contains(param)) {
      _mobileDashboardParameterOrder.add(param);
    }
    _dashboardEnabledParameters.add(param);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('dashboard_param_order', _dashboardParameterOrder);
    await prefs.setStringList('mobile_dashboard_param_order', _mobileDashboardParameterOrder);
    await prefs.setStringList('dashboard_enabled_params', _dashboardEnabledParameters.toList());
  }

  Future<void> setMobileDashboardParameterOrder(List<String> newOrder) async {
    _mobileDashboardParameterOrder = List.of(newOrder);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('mobile_dashboard_param_order', _mobileDashboardParameterOrder);
  }

  Future<void> resetMobileDashboardParametersToDefault() async {
    _mobileDashboardParameterOrder = List.of(defaultMobileDashboardParameters);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('mobile_dashboard_param_order');
  }

  void setBandSelectionMode(FrequencyBandSelectionMode mode) async {
    if (_bandSelectionMode != mode) {
      _bandSelectionMode = mode;
      if (mode == FrequencyBandSelectionMode.toneDetection) {
        recomputeTonalDetection();
      }
      notifyListeners();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('frequency_band_selection_mode', mode.name);
    }
  }

  void setDefaultBandSelectionMode(FrequencyBandSelectionMode mode) async {
    _defaultBandSelectionMode = mode;
    _bandSelectionMode = mode;
    if (mode == FrequencyBandSelectionMode.toneDetection) {
      recomputeTonalDetection();
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('default_frequency_band_selection_mode', mode.name);
    await prefs.setString('frequency_band_selection_mode', mode.name);
  }

  String _tonalSpectrumSource = 'LZeq (1s)';
  String get tonalSpectrumSource => _tonalSpectrumSource;

  void setTonalSpectrumSource(String source) {
    if (_tonalSpectrumSource != source) {
      _tonalSpectrumSource = source;
      recomputeTonalDetection();
      notifyListeners();
    }
  }

  void recomputeTonalDetection({List<String>? frequencies, List<double>? levels}) {
    if (_activeSavedMeasurement != null && levels == null) {
      final saved = _activeSavedMeasurement!;
      final freqs = frequencies ?? saved.frequencies;
      List<double> selectedLevels;
      switch (_tonalSpectrumSource) {
        case 'LCeq (Total)':
        case 'LCeq (Meas)':
        case 'LCeq':
          selectedLevels = saved.spectrumLceq ?? const [];
          break;
        case 'LAeq (Total)':
        case 'LAeq (Meas)':
        case 'LAeq':
          selectedLevels = saved.spectrumLaeq ?? const [];
          break;
        case 'LZeq (Total)':
        case 'LZeq (Meas)':
        case 'LZeq':
        default:
          selectedLevels = saved.spectrumLzeq ?? saved.spectrumEq;
          break;
      }
      _currentTonalResult = TonalDetectionEngine.analyze(
        frequencyLabels: freqs,
        levels: selectedLevels.isNotEmpty ? selectedLevels : saved.spectrumEq,
        config: _tonalConfig,
        isStale: false,
        userPinnedHz: _pinnedTonalBandHz,
      );
      return;
    }

    final activeData = isConnected ? (_liveData ?? AcousticData.empty) : (isDemo ? _demoData : AcousticData.empty);
    final freqs = frequencies ??
        (_frequencyMode == FrequencyMode.infraSound
            ? AcousticData.infraSoundFrequencies
            : (_frequencyMode == FrequencyMode.normal
                ? AcousticData.normalFrequencies
                : AcousticData.extendedFrequencies));

    List<double> selectedLevels;
    if (levels != null) {
      selectedLevels = levels;
    } else {
      switch (_tonalSpectrumSource) {
        case 'LZF (250ms)':
        case 'LZF':
          selectedLevels = activeData.spectrum13OctaveLzf;
          break;
        case 'LZeq (Total)':
        case 'LZeq (Meas)':
        case 'LZeq':
          selectedLevels = activeData.spectrum13OctaveLzeqCumulative.isNotEmpty
              ? activeData.spectrum13OctaveLzeqCumulative
              : activeData.spectrum13OctaveLzf;
          break;
        case 'LCeq (1s)':
          selectedLevels = activeData.spectrum13OctaveLceqShort.isNotEmpty
              ? activeData.spectrum13OctaveLceqShort
              : activeData.spectrum13OctaveLcf;
          break;
        case 'LCF (250ms)':
        case 'LCF':
          selectedLevels = activeData.spectrum13OctaveLcf;
          break;
        case 'LCeq (Total)':
        case 'LCeq (Meas)':
        case 'LCeq':
          selectedLevels = activeData.spectrum13OctaveLceqCumulative.isNotEmpty
              ? activeData.spectrum13OctaveLceqCumulative
              : activeData.spectrum13OctaveLcf;
          break;
        case 'LAeq (1s)':
          selectedLevels = activeData.spectrum13OctaveLaeqShort.isNotEmpty
              ? activeData.spectrum13OctaveLaeqShort
              : activeData.spectrum13OctaveLaf;
          break;
        case 'LAF (250ms)':
        case 'LAF':
          selectedLevels = activeData.spectrum13OctaveLaf;
          break;
        case 'LAeq (Total)':
        case 'LAeq (Meas)':
        case 'LAeq':
          selectedLevels = activeData.spectrum13OctaveLaeqCumulative.isNotEmpty
              ? activeData.spectrum13OctaveLaeqCumulative
              : activeData.spectrum13OctaveLaf;
          break;
        case 'LZeq (1s)':
        default:
          selectedLevels = activeData.spectrum13OctaveLzeqShort.isNotEmpty
              ? activeData.spectrum13OctaveLzeqShort
              : activeData.spectrum13OctaveLzf;
          break;
      }
    }

    final lvls = selectedLevels.isNotEmpty ? selectedLevels : const <double>[];

    _currentTonalResult = TonalDetectionEngine.analyze(
      frequencyLabels: freqs,
      levels: lvls,
      config: _tonalConfig,
      isStale: isConnected && (_connectionStatus != ConnectionStatus.connected),
      userPinnedHz: _pinnedTonalBandHz,
    );
  }

  void setTonalMethod(TonalMethodId method, [TonalProfileId? profile]) async {
    _tonalConfig = TonalMethodConfig.createForMethod(method, profile);
    recomputeTonalDetection();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tonal_method_id', method.name);
    await prefs.setString('tonal_profile_id', _tonalConfig.profileId.name);
    await prefs.remove('tonal_custom_config_json');
  }

  void setTonalProfile(TonalProfileId profile) async {
    _tonalConfig = TonalMethodConfig.createForMethod(_tonalConfig.methodId, profile);
    recomputeTonalDetection();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tonal_profile_id', profile.name);
    await prefs.remove('tonal_custom_config_json');
  }

  void updateTonalConfig(TonalMethodConfig config) async {
    _tonalConfig = config;
    recomputeTonalDetection();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tonal_method_id', config.methodId.name);
    await prefs.setString('tonal_profile_id', config.profileId.name);
    await prefs.setString('tonal_custom_config_json', jsonEncode(config.toJson()));
  }

  void setPinnedTonalBandHz(double? hz) {
    if (_pinnedTonalBandHz != hz) {
      _pinnedTonalBandHz = hz;
      recomputeTonalDetection();
      notifyListeners();
    }
  }

  Future<void> setDashboardScale(double scale) async {
    final clamped = scale.clamp(0.75, 2.0);
    if (_dashboardScale != clamped) {
      _dashboardScale = clamped;
      notifyListeners();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('dashboard_row_scale', _dashboardScale);
    }
  }

  void increaseDashboardScale() {
    setDashboardScale((_dashboardScale + 0.25).clamp(0.75, 2.0));
  }

  void decreaseDashboardScale() {
    setDashboardScale((_dashboardScale - 0.25).clamp(0.75, 2.0));
  }

  Future<int> fetchSlmDisplayScheme() async {
    if (isConnected) {
      final scheme = await webXiClient.fetchDisplayScheme();
      if (scheme != null) {
        _slmDisplayScheme = scheme;
        notifyListeners();
        return scheme;
      }
    }
    return _slmDisplayScheme;
  }

  Future<bool> setSlmDisplayScheme(int scheme) async {
    _slmDisplayScheme = scheme;
    notifyListeners();
    if (isConnected) {
      final ok = await webXiClient.setDisplayScheme(scheme);
      return ok;
    }
    return true;
  }

  Future<void> setShowInversionBorder(bool val) async {
    _showInversionBorder = val;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_inversion_border', val);
  }

  Future<void> setFrequencyTonalCardLayout(FrequencyTonalCardLayout layout) async {
    if (_frequencyTonalCardLayout != layout) {
      _frequencyTonalCardLayout = layout;
      notifyListeners();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('frequency_tonal_card_layout', layout.name);
    }
  }

  Future<void> setDefaultFrequencyWeightings({bool? z, bool? c, bool? a}) async {
    final nextZ = z ?? _defaultWeightZ;
    final nextC = c ?? _defaultWeightC;
    final nextA = a ?? _defaultWeightA;
    // Guarantee at least one weighting remains selected
    if (!nextZ && !nextC && !nextA) return;

    _defaultWeightZ = nextZ;
    _defaultWeightC = nextC;
    _defaultWeightA = nextA;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('default_weight_z', _defaultWeightZ);
    await prefs.setBool('default_weight_c', _defaultWeightC);
    await prefs.setBool('default_weight_a', _defaultWeightA);
  }

  Future<void> resetDashboardParametersToDefault() async {
    _dashboardParameterOrder = List.of(defaultDashboardParameters);
    _mobileDashboardParameterOrder = List.of(defaultMobileDashboardParameters);
    _dashboardEnabledParameters = Set.of(defaultEnabledDashboardParameters);
    _mobileParameterArrangement = 'auto';
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('dashboard_param_order');
    await prefs.remove('mobile_dashboard_param_order');
    await prefs.remove('dashboard_enabled_params');
    await prefs.remove('mobile_param_arrangement');
  }

  Future<void> setMobileParameterArrangement(String mode) async {
    _mobileParameterArrangement = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mobile_param_arrangement', mode);
  }

  Future<void> setAndroidNavBarMode(String mode) async {
    _androidNavBarMode = mode;
    applyAndroidNavBarMode(mode);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hbkg_android_nav_bar_mode', mode);
  }

  void applyAndroidNavBarMode(String mode) {
    if (kIsWeb) return;
    try {
      if (Platform.isAndroid) {
        if (mode == 'hide') {
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        } else if (mode == 'show') {
          SystemChrome.setEnabledSystemUIMode(
            SystemUiMode.manual,
            overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
          );
        } else {
          // 'auto' / system default
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        }
      }
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Demo Audio Playback & Device Speaker Output Settings
  // ---------------------------------------------------------------------------
  bool get demoAudioSpeakerOutputEnabled => demoAudioService.speakerOutputEnabled;

  Future<void> setDemoAudioSpeakerOutput(bool enabled) async {
    demoAudioService.setSpeakerOutputEnabled(enabled);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('demo_audio_speaker_playback', enabled);
  }

  String get demoPlaylistDirectory =>
      demoAudioService.currentFolderPath ?? DemoAudioService.resolveDefaultAudioDirectory();

  Future<void> setDemoPlaylistDirectory(String path) async {
    await demoAudioService.scanFolder(path);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('demo_playlist_directory', path);
  }

  DemoLoopMode get demoAudioLoopMode => demoAudioService.loopMode;

  Future<void> setDemoAudioLoopMode(DemoLoopMode mode) async {
    demoAudioService.setLoopMode(mode);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('demo_audio_loop_mode', mode.name);
  }

  Future<void> _loadDemoAudioSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final speakerEnabled = prefs.getBool('demo_audio_speaker_playback') ?? true;
      final loopModeStr = prefs.getString('demo_audio_loop_mode');
      final customDir = prefs.getString('demo_playlist_directory');

      demoAudioService.setSpeakerOutputEnabled(speakerEnabled);
      if (loopModeStr != null) {
        final mode = DemoLoopMode.values.firstWhere(
          (m) => m.name == loopModeStr,
          orElse: () => DemoLoopMode.playlist,
        );
        demoAudioService.setLoopMode(mode);
      }
      await demoAudioService.scanFolder(customDir);
    } catch (e) {
      debugPrint('[AppState] Error loading demo audio settings: $e');
    }
  }

  @override
  void dispose() {
    demoEngine.stop();
    demoAudioService.dispose();
    webXiClient.disconnect();
    super.dispose();
  }
}
