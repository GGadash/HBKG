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

  // Default SLM Screen Settings (configured in Settings tab)
  double _defaultScreenZoom = 2.0; // Default 200%
  String _defaultResampleMethod = 'nearestNeighbor'; // Default Nearest Neighbor (Crisp LCD)

  // Default MP4 / Video Recording Settings (configured in Settings tab)
  String _defaultVideoContainer = 'MP4'; // MP4 / MKV / MOV
  String _defaultVideoProfile = 'Still Image (Optimized)'; // Still Image default
  String _defaultVideoRateControl = 'CRF'; // CRF / CQ
  double _defaultCrfQuality = 18.0; // 14 to 30, default 18
  double _defaultCqQuality = 16.0;  // 10 to 40, default 16
  String _defaultVideoFps = '4 FPS (1x Native Default)'; // 4 Hz SLM display refresh default

  // Default Audio Recording Settings (configured in Settings tab)
  String _defaultAudioCodec = 'FLAC'; // FLAC / AAC / Opus / None
  String _defaultAudioQualityLevel = 'High Quality (Hi-Res)';
  double _defaultAudioCompressionEffort = 5.0; // 0 (Fast / Low CPU) to 8 (Max Compression Efficiency)
  String _defaultAudioSampleRate = '48 kHz'; // Input, 96, 48, 44.1, 24, 16 kHz
  String _defaultAudioBitDepth = '24-bit'; // Input, 32-bit float, 24-bit, 16-bit
  double _defaultFlacCompression = 5.0; // 0 to 8
  String _defaultFlacBitDepth = '24-bit';
  String _defaultFlacSampleRate = '48 kHz';

  String _defaultAacProfile = 'AAC-LC (Standard)';
  double _defaultAacBitrate = 192.0; // 64 to 320 kbps
  String _defaultAacMode = 'CBR (Constant)';

  String _defaultOpusApplication = 'Audio / Music (Full Band)';
  double _defaultOpusBitrate = 128.0; // 32 to 256 kbps
  String _defaultOpusFrameSize = '20 ms';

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

  double get defaultScreenZoom => _defaultScreenZoom;
  String get defaultResampleMethod => _defaultResampleMethod;
  String get defaultVideoContainer => _defaultVideoContainer;
  String get defaultVideoProfile => _defaultVideoProfile;
  String get defaultVideoRateControl => _defaultVideoRateControl;
  double get defaultCrfQuality => _defaultCrfQuality;
  double get defaultCqQuality => _defaultCqQuality;
  String get defaultVideoFps => _defaultVideoFps;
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

    // Load persisted screen & media settings
    _defaultScreenZoom = prefs.getDouble('default_screen_zoom') ?? 2.0;
    _defaultResampleMethod = prefs.getString('default_resample_method') ?? 'nearestNeighbor';
    _defaultVideoContainer = prefs.getString('default_video_container') ?? 'MP4';
    _defaultVideoProfile = prefs.getString('default_video_profile') ?? 'Still Image (Optimized)';
    _defaultVideoRateControl = prefs.getString('default_video_rate_control') ?? 'CRF';
    _defaultCrfQuality = prefs.getDouble('default_crf_quality') ?? 18.0;
    _defaultCqQuality = prefs.getDouble('default_cq_quality') ?? 16.0;
    _defaultVideoFps = prefs.getString('default_video_fps') ?? '4 FPS (1x Native Default)';
    _defaultAudioCodec = prefs.getString('default_audio_codec') ?? 'FLAC';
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
    String? profile,
    String? rateControl,
    double? crf,
    double? cq,
    String? fps,
  }) async {
    if (container != null) _defaultVideoContainer = container;
    if (profile != null) _defaultVideoProfile = profile;
    if (rateControl != null) _defaultVideoRateControl = rateControl;
    if (crf != null) _defaultCrfQuality = crf;
    if (cq != null) _defaultCqQuality = cq;
    if (fps != null) _defaultVideoFps = fps;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    if (container != null) await prefs.setString('default_video_container', container);
    if (profile != null) await prefs.setString('default_video_profile', profile);
    if (rateControl != null) await prefs.setString('default_video_rate_control', rateControl);
    if (crf != null) await prefs.setDouble('default_crf_quality', crf);
    if (cq != null) await prefs.setDouble('default_cq_quality', cq);
    if (fps != null) await prefs.setString('default_video_fps', fps);
  }

  Future<void> setDefaultAudioSettings({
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
    String? qualityLevel,
    double? compressionEffort,
    String? sampleRate,
    String? bitDepth,
  }) async {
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
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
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
  }

  @override
  void dispose() {
    demoEngine.stop();
    webXiClient.disconnect();
    super.dispose();
  }
}
