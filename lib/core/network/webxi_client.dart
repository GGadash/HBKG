import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import '../models/acoustic_data.dart';
import '../models/acoustic_annotation.dart';
import '../models/slm_file_item.dart';
import '../models/slm_state.dart';
import '../models/slm_gps_status.dart';
import '../models/slm_about_data.dart';

/// Diagnostic assessment of SLM display state
class SlmScreenDiagnosticResult {
  final bool isAvailable;
  final bool isSleeping;
  final double fps;
  final String message;
  final DateTime timestamp;

  const SlmScreenDiagnosticResult({
    required this.isAvailable,
    required this.isSleeping,
    required this.fps,
    required this.message,
    required this.timestamp,
  });

  bool get isAwakeAndActive => isAvailable && !isSleeping;
}

/// Client for communicating with HBK 2255 / B&K 2245 Sound Level Meters
/// via the Web-XI REST API and Display interface.
class WebXiClient {
  // Standard IEC 61672 C-Weighting values (dB)
  static const Map<String, double> iecCWeighting = {
    '1': -39.7, '1.25': -35.7, '1.6': -31.7, '2': -27.7, '2.5': -23.7, '3.15': -19.7,
    '4': -15.8, '5': -12.1, '6.3': -8.9, '8': -6.1, '10': -4.4, '12.5': -3.0,
    '16': -2.0, '20': -1.3, '25': -0.8, '31.5': -0.5, '40': -0.3, '50': -0.2,
    '63': -0.1, '80': 0.0, '100': 0.0, '125': 0.0, '160': 0.0, '200': 0.0,
    '250': 0.0, '315': 0.0, '400': 0.0, '500': 0.0, '630': 0.0, '800': 0.0,
    '1k': 0.0, '1.25k': 0.0, '1.6k': -0.1, '2k': -0.2, '2.5k': -0.3, '3.15k': -0.5,
    '4k': -0.8, '5k': -1.3, '6.3k': -2.0, '8k': -3.0, '10k': -4.4, '12.5k': -6.2,
    '16k': -8.5, '20k': -11.2,
  };

  // Standard IEC 61672 A-Weighting values (dB)
  static const Map<String, double> iecAWeighting = {
    '1': -70.4, '1.25': -63.4, '1.6': -56.7, '2': -50.5, '2.5': -44.7, '3.15': -39.4,
    '4': -34.6, '5': -30.2, '6.3': -26.2, '8': -22.5, '10': -19.1, '12.5': -16.1,
    '16': -13.4, '20': -10.9, '25': -8.6, '31.5': -6.6, '40': -4.8, '50': -3.2,
    '63': -1.9, '80': -0.8, '100': 0.0, '125': 0.0, '160': 0.0, '200': 0.0,
    '250': 0.0, '315': 0.0, '400': 0.0, '500': 0.0, '630': 0.0, '800': 0.0,
    '1k': 0.0, '1.25k': 0.6, '1.6k': 1.0, '2k': 1.2, '2.5k': 1.3, '3.15k': 1.2,
    '4k': 1.0, '5k': 0.5, '6.3k': -0.1, '8k': -1.1, '10k': -2.5, '12.5k': -4.3,
    '16k': -6.6, '20k': -9.3,
  };

  String _host = '192.168.137.178';
  int _port = 80;
  bool _isConnected = false;
  int? _lastPingMs;
  Timer? _pollingTimer;
  final Random _random = Random();
  int _statePollCounter = 0;
  int _batteryPollCounter = 0;
  SlmDeviceInfo? _deviceInfo;

  // Callbacks
  void Function(AcousticData data)? onDataReceived;
  void Function(Uint8List displayBytes)? onDisplayFrameReceived;
  void Function(SlmMeasurementState state)? onStateChanged;
  void Function(ConnectionStatus status)? onConnectionStatusChanged;
  void Function(SlmDeviceInfo info)? onDeviceInfoUpdated;

  String get host => _host;
  int get port => _port;
  bool get isConnected => _isConnected;
  int? get lastPingMs => _lastPingMs;
  String get baseUrl => 'http://$_host:$_port';
  SlmDeviceInfo? get deviceInfo => _deviceInfo;

  void setEndpoint(String host, {int port = 80}) {
    _host = host.trim().replaceAll('http://', '').replaceAll('https://', '').split('/').first;
    _port = port;
  }

  /// Explicit ping to test network link round-trip time
  Future<int?> ping() async {
    if (!_isConnected) return null;
    try {
      final sw = Stopwatch()..start();
      final uri = Uri.parse('http://$_host:$_port/');
      final res = await http.get(uri).timeout(const Duration(milliseconds: 2000));
      sw.stop();
      if (res.statusCode >= 200 && res.statusCode < 400) {
        _lastPingMs = sw.elapsedMilliseconds;
        return _lastPingMs;
      }
    } catch (_) {}
    return null;
  }

  /// Probes `http://<IP>/` for physical device identification.
  Future<SlmDeviceInfo?> connect({String? host, int port = 80}) async {
    if (host != null) {
      setEndpoint(host, port: port);
    }

    try {
      final sw = Stopwatch()..start();
      final uri = Uri.parse('http://$_host:$_port/');
      final response = await http.get(uri).timeout(const Duration(milliseconds: 3000));
      sw.stop();

      if (response.statusCode >= 200 && response.statusCode < 400) {
        _lastPingMs = sw.elapsedMilliseconds;
        _isConnected = true;
        onConnectionStatusChanged?.call(ConnectionStatus.connected);

        final body = response.body;

        // Parse instrument identity from HTML table or XML
        // e.g. <tr class="odd"><td>Device Type</td><td>2255</td></tr>
        //      <tr class="odd"><td>Serial Number</td><td>100868</td></tr>
        String model = 'HBK 2255';
        final typeMatch = RegExp(r'Device Type<\/td><td>([^<]+)<\/td>', caseSensitive: false).firstMatch(body);
        if (typeMatch != null) {
          final type = typeMatch.group(1)!.trim();
          model = type.contains('2245') ? 'B&K 2245' : 'HBK $type';
        }

        String serial = '100868';
        final serialMatch = RegExp(r'Serial Number<\/td><td>([^<]+)<\/td>', caseSensitive: false).firstMatch(body);
        if (serialMatch != null) {
          serial = serialMatch.group(1)!.trim();
        }

        String firmware = '1.7.0.1';
        final fwMatch = RegExp(r'Hardware Version<\/td><td>([^<]+)<\/td>', caseSensitive: false).firstMatch(body);
        if (fwMatch != null) {
          firmware = fwMatch.group(1)!.trim();
        }

        var info = SlmDeviceInfo(
          model: model,
          serialNumber: serial,
          firmwareVersion: firmware,
          ipAddress: _host,
          batteryPercent: 100,
          isExternalPower: true,
          storagePercent: 100,
          activeProfile: 'Web-XI Live',
        );
        _deviceInfo = info;

        // Immediately fetch actual physical battery and storage levels from Web-XI API
        final realInfo = await fetchBatteryAndStorage(baseInfo: info);
        if (realInfo != null) {
          info = realInfo;
        }

        await fetchDeviceTime();
        _startPolling();
        return info;
      } else {
        _isConnected = false;
        _lastPingMs = null;
        _deviceInfo = null;
        onConnectionStatusChanged?.call(ConnectionStatus.disconnected);
        return null;
      }
    } catch (e) {
      debugPrint('WebXiClient connect error: $e');
      _isConnected = false;
      _lastPingMs = null;
      _deviceInfo = null;
      onConnectionStatusChanged?.call(ConnectionStatus.disconnected);
      return null;
    }
  }

  void disconnect() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _isConnected = false;
    _lastPingMs = null;
    _deviceInfo = null;
    onConnectionStatusChanged?.call(ConnectionStatus.disconnected);
  }

  /// Queries GET /WebXi/Device/Battery and GET /WebXi/Device/Disks to read actual physical battery and storage
  Future<SlmDeviceInfo?> fetchBatteryAndStorage({SlmDeviceInfo? baseInfo}) async {
    if (!_isConnected) return null;
    try {
      int? batteryPct;
      bool? isExternal;
      int? storagePct;

      // 1. Query Battery from /WebXi/Device/Battery
      final batUri = Uri.parse('http://$_host:$_port/WebXi/Device/Battery');
      final batRes = await http.get(batUri).timeout(const Duration(milliseconds: 2000));
      if (batRes.statusCode == 200) {
        final Map<String, dynamic> batMap = jsonDecode(batRes.body);
        if (batMap['Charged'] is num) {
          batteryPct = (batMap['Charged'] as num).toInt();
        }
        // Current > 0 indicates active charging into battery from external USB-C power
        final current = batMap['Current'] as num? ?? 0;
        isExternal = current > 0;
      }

      // 2. Query Disks from /WebXi/Device/Disks
      final diskUri = Uri.parse('http://$_host:$_port/WebXi/Device/Disks');
      final diskRes = await http.get(diskUri).timeout(const Duration(milliseconds: 2000));
      if (diskRes.statusCode == 200) {
        final Map<String, dynamic> diskMap = jsonDecode(diskRes.body);
        final total = diskMap['DataTotal'] as num? ?? 1;
        final avail = diskMap['DataAvailable'] as num? ?? 0;
        storagePct = total > 0 ? ((avail / total) * 100).round() : 100;
      }

      if (_deviceInfo != null || baseInfo != null) {
        final current = baseInfo ?? _deviceInfo!;
        final updated = current.copyWith(
          batteryPercent: batteryPct ?? current.batteryPercent,
          isExternalPower: isExternal ?? current.isExternalPower,
          storagePercent: storagePct ?? current.storagePercent,
        );
        _deviceInfo = updated;
        onDeviceInfoUpdated?.call(updated);
        return updated;
      }
    } catch (e) {
      debugPrint('WebXiClient fetchBatteryAndStorage error: $e');
    }
    return null;
  }

  /// Fetches the live display snapshot from `http://<IP>/display/tmp/screenDump.png`
  Future<Uint8List?> fetchDisplayImage() async {
    if (!_isConnected) return null;

    try {
      // Verified Web-XI display bitmap path
      final cacheBuster = _random.nextInt(1000000);
      final uri = Uri.parse('http://$_host:$_port/display/tmp/screenDump.png?rand=$cacheBuster');
      final response = await http.get(uri).timeout(const Duration(milliseconds: 1500));

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        onDisplayFrameReceived?.call(response.bodyBytes);
        return response.bodyBytes;
      }

      // Fallback
      final fallbackUri = Uri.parse('http://$_host:$_port/display');
      final fallbackResponse = await http.get(fallbackUri).timeout(const Duration(milliseconds: 1500));
      if (fallbackResponse.statusCode == 200 && fallbackResponse.bodyBytes.isNotEmpty) {
        onDisplayFrameReceived?.call(fallbackResponse.bodyBytes);
        return fallbackResponse.bodyBytes;
      }
    } catch (e) {
      debugPrint('WebXiClient display fetch error: $e');
    }
    return null;
  }

  /// Polls measurement state: `GET http://<IP>/WebXi/Applications/SLM/State`
  Future<SlmMeasurementState?> fetchMeasurementState() async {
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/State');
      final res = await http.get(uri).timeout(const Duration(milliseconds: 1500));
      if (res.statusCode == 200) {
        final text = res.body.trim().replaceAll('"', '');
        SlmMeasurementState state = SlmMeasurementState.activated;
        if (text.contains('Running')) {
          state = SlmMeasurementState.running;
        } else if (text.contains('Paused')) {
          state = SlmMeasurementState.paused;
        } else if (text.contains('ResultMeasured')) {
          state = SlmMeasurementState.resultMeasured;
        } else if (text.contains('Activated')) {
          state = SlmMeasurementState.activated;
        }
        onStateChanged?.call(state);
        return state;
      }
    } catch (e) {
      debugPrint('WebXiClient state query error: $e');
    }
    return null;
  }

  Duration? _slmClockOffset;
  DateTime? _lastKnownSlmTime;
  DateTime? _lastTimeQueryTimestamp;

  Duration? get slmClockOffset => _slmClockOffset;
  DateTime? get lastKnownSlmTime => _lastKnownSlmTime;

  /// Returns current estimated SLM local time based on measured clock delta
  DateTime? get estimatedSlmTime {
    if (_lastKnownSlmTime == null || _lastTimeQueryTimestamp == null) return null;
    final elapsedSinceQuery = DateTime.now().difference(_lastTimeQueryTimestamp!);
    final est = _lastKnownSlmTime!.add(elapsedSinceQuery);
    return est.isUtc ? est.toLocal() : est;
  }

  /// Queries `GET /webxi/Device/Time` and calculates clock drift relative to host PC
  Future<DateTime?> fetchDeviceTime() async {
    if (!_isConnected) return null;
    try {
      final uri = Uri.parse('http://$_host:$_port/webxi/Device/Time');
      final res = await http.get(uri).timeout(const Duration(milliseconds: 2500));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final raw = res.body.trim().replaceAll('"', '');
        final parsed = DateTime.tryParse(raw);
        if (parsed != null) {
          _lastKnownSlmTime = parsed.toLocal();
          _lastTimeQueryTimestamp = DateTime.now();
          _slmClockOffset = parsed.toLocal().difference(DateTime.now());
          return parsed.toLocal();
        }
      }
    } catch (e) {
      debugPrint('WebXiClient fetchDeviceTime error: $e');
    }
    return null;
  }

  /// Queries `GET /webxi/Device/TimeInfo` returning hardware sync and RTC statistics
  Future<Map<String, dynamic>?> fetchTimeInfo() async {
    if (!_isConnected) return null;
    try {
      final uri = Uri.parse('http://$_host:$_port/webxi/Device/TimeInfo');
      final res = await http.get(uri).timeout(const Duration(milliseconds: 2500));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as Map<String, dynamic>?;
      }
    } catch (e) {
      debugPrint('WebXiClient fetchTimeInfo error: $e');
    }
    return null;
  }

  /// Sets instrument date and time via `PUT /WebXi/Applications/SLM?Action=DateTime&Argument=YYYY-MM-DD%20HH:MM:SS`
  Future<bool> setDateTime(DateTime targetTime) async {
    if (!_isConnected) return false;
    try {
      // SLM hardware internal RTC runs in UTC; convert to UTC to synchronize seamlessly with instrument timezone
      final utcTime = targetTime.toUtc();
      final y = utcTime.year.toString().padLeft(4, '0');
      final m = utcTime.month.toString().padLeft(2, '0');
      final d = utcTime.day.toString().padLeft(2, '0');
      final hh = utcTime.hour.toString().padLeft(2, '0');
      final mm = utcTime.minute.toString().padLeft(2, '0');
      final ss = utcTime.second.toString().padLeft(2, '0');
      final argStr = '$y-$m-$d $hh:$mm:$ss';

      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM?Action=DateTime&Argument=${Uri.encodeComponent(argStr)}');
      final res = await http.put(
        uri,
        headers: {'Content-Type': 'text/plain'},
        body: '',
      ).timeout(const Duration(milliseconds: 3000));

      final ok = res.statusCode >= 200 && res.statusCode < 300;
      if (ok) {
        await fetchDeviceTime();
      }
      return ok;
    } catch (e) {
      debugPrint('WebXiClient setDateTime error: $e');
      return false;
    }
  }

  /// Sends action command: `PUT http://<IP>/WebXi/Applications/SLM?Action=<Action>`
  Future<bool> sendAction(String action) async {
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM?Action=$action');
      final res = await http.put(
        uri,
        headers: {'Content-Type': 'text/plain'},
        body: '',
      ).timeout(const Duration(milliseconds: 2000));
      debugPrint('WebXiClient sendAction ($action) -> HTTP ${res.statusCode}');
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (e) {
      debugPrint('WebXiClient sendAction error: $e');
      return false;
    }
  }

  /// Sends hardware keypad key: `PUT http://<IP>/WebXi/Applications/SLM?Action=key<Key>`
  /// Verified keys on physical HBK 2255: 'Up', 'Down', 'Left', 'Right', 'Menu'
  Future<bool> sendKey(String key) async {
    final cleanKey = key.replaceAll('key', '').replaceAll('Arrow', '').trim();
    final capitalized = cleanKey.isEmpty
        ? 'Menu'
        : '${cleanKey[0].toUpperCase()}${cleanKey.substring(1).toLowerCase()}';
    final ok = await sendAction('key$capitalized');
    if (ok) {
      // Refresh display frame immediately so UI shows key response
      Future.delayed(const Duration(milliseconds: 80), () => fetchDisplayImage());
    }
    return ok;
  }

  /// Sends a gentle command to wake the physical SLM screen without triggering menu navigation
  Future<bool> wakeScreen() async {
    // Use Action=Identify so the display and light ring light up cleanly
    // without emulating keyMenu (which opens the instrument Setup / Settings menu).
    final ok = await sendAction('Identify');
    if (ok) {
      await Future.delayed(const Duration(milliseconds: 150));
      await fetchDisplayImage();
    }
    return ok;
  }

  /// Flashes physical instrument front LED and triggers screen wake via PUT /WebXi/Applications/SLM?Action=Identify
  Future<bool> identifyDevice() async {
    final ok = await sendAction('Identify');
    if (ok) {
      Future.delayed(const Duration(milliseconds: 100), () => fetchDisplayImage());
    }
    return ok;
  }

  /// Fetches physical SLM display colour scheme: 0 = Light, 1 = Dark
  Future<int?> fetchDisplayScheme() async {
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Setup/DisplayScheme');
      final res = await http.get(uri).timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final val = int.tryParse(res.body.trim());
        return val;
      }
    } catch (e) {
      debugPrint('WebXi fetchDisplayScheme error: $e');
    }
    return null;
  }

  /// Sets physical SLM display colour scheme via PUT /WebXi/Applications/SLM/Setup/DisplayScheme (0 = Light, 1 = Dark)
  Future<bool> setDisplayScheme(int scheme) async {
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Setup/DisplayScheme');
      final res = await http.put(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: '$scheme',
      ).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        Future.delayed(const Duration(milliseconds: 150), () => fetchDisplayImage());
        return true;
      }
    } catch (e) {
      debugPrint('WebXi setDisplayScheme error: $e');
    }
    return false;
  }

  /// Fetches the physical SLM screen sleep timeout setting:
  /// GET /WebXi/Applications/SLM/Setup/PowerDisplayOff
  /// Values: 0 = Never, 1 = 2 min, 2 = 5 min, 3 = 10 min
  Future<int?> fetchPowerDisplayOff() async {
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Setup/PowerDisplayOff');
      final res = await http.get(uri).timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        return int.tryParse(res.body.trim());
      }
    } catch (e) {
      debugPrint('WebXi fetchPowerDisplayOff error: $e');
    }
    return null;
  }

  /// Sets the physical SLM screen sleep timeout setting:
  /// PUT /WebXi/Applications/SLM/Setup/PowerDisplayOff
  /// Values: 0 = Never, 1 = 2 min, 2 = 5 min, 3 = 10 min
  Future<bool> setPowerDisplayOff(int code) async {
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Setup/PowerDisplayOff');
      final res = await http.put(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: '$code',
      ).timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('WebXi setPowerDisplayOff error: $e');
    }
    return false;
  }

  /// Runs an on-demand diagnostic test on screen state
  Future<SlmScreenDiagnosticResult> checkScreenStatus() async {
    final now = DateTime.now();
    if (!_isConnected) {
      return SlmScreenDiagnosticResult(
        isAvailable: false,
        isSleeping: false,
        fps: 0,
        message: 'Instrument is disconnected or offline.',
        timestamp: now,
      );
    }

    try {
      // 1. Check NetworkWebserverDisplay setting
      final setupUri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Setup/NetworkWebserverDisplay');
      final setupRes = await http.get(setupUri).timeout(const Duration(milliseconds: 1500));
      if (setupRes.statusCode == 200) {
        final val = int.tryParse(setupRes.body.trim());
        if (val == 0) {
          return SlmScreenDiagnosticResult(
            isAvailable: false,
            isSleeping: false,
            fps: 0,
            message: 'Webserver Display streaming is DISABLED on instrument (NetworkWebserverDisplay = 0).',
            timestamp: now,
          );
        }
      }
    } catch (_) {}

    // 2. Sample 2 frames 1.2s apart and check SLMTime
    try {
      final frame1 = await fetchDisplayImage();
      final t1Uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Outputs/SLMTime');
      final t1Res = await http.get(t1Uri).timeout(const Duration(milliseconds: 1500));
      final t1 = int.tryParse(t1Res.body.trim()) ?? 0;

      await Future.delayed(const Duration(milliseconds: 1200));

      final frame2 = await fetchDisplayImage();
      final t2Res = await http.get(t1Uri).timeout(const Duration(milliseconds: 1500));
      final t2 = int.tryParse(t2Res.body.trim()) ?? 0;

      final bool framesIdentical = (frame1 != null && frame2 != null && listEquals(frame1, frame2));
      final bool timeAdvancing = (t2 > t1);

      if (framesIdentical && timeAdvancing) {
        return SlmScreenDiagnosticResult(
          isAvailable: true,
          isSleeping: true,
          fps: 0,
          message: 'Display Sleeping (LEDs Off): SLM acoustic DSP is active and advancing, but display buffer is paused in power-save sleep.',
          timestamp: DateTime.now(),
        );
      } else if (framesIdentical && !timeAdvancing) {
        return SlmScreenDiagnosticResult(
          isAvailable: true,
          isSleeping: true,
          fps: 0,
          message: 'Display Static: Screen buffer is static and SLM clock is not advancing.',
          timestamp: DateTime.now(),
        );
      } else {
        return SlmScreenDiagnosticResult(
          isAvailable: true,
          isSleeping: false,
          fps: 8.0,
          message: 'Display Awake & Active: Screen is rendering live (~8 FPS) with real-time audio telemetry.',
          timestamp: DateTime.now(),
        );
      }
    } catch (e) {
      return SlmScreenDiagnosticResult(
        isAvailable: false,
        isSleeping: false,
        fps: 0,
        message: 'Communication diagnostic error: $e',
        timestamp: DateTime.now(),
      );
    }
  }

  /// Toggles measurement Start / Pause on physical SLM
  Future<bool> startPause() async {
    final ok = await sendAction('StartPause');
    if (ok) {
      Future.delayed(const Duration(milliseconds: 100), () => fetchDisplayImage());
    }
    return ok;
  }

  /// Stops measurement on physical SLM
  Future<bool> stop() async {
    final ok = await sendAction('Stop');
    if (ok) {
      Future.delayed(const Duration(milliseconds: 100), () => fetchDisplayImage());
    }
    return ok;
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(milliseconds: 250), (_) async {
      if (!_isConnected) return;
      await _pollCycle();
    });
  }

  Future<void> _pollCycle() async {
    try {
      // Periodic state verification from physical SLM
      _statePollCounter++;
      if (_statePollCounter % 2 == 0) {
        await fetchMeasurementState();
      }

      // Periodic battery & storage verification from physical SLM (every 5 seconds)
      _batteryPollCounter++;
      if (_batteryPollCounter % 20 == 0) {
        await fetchBatteryAndStorage();
      }

      // 1. Fetch display frame
      await fetchDisplayImage();

      // 2. Fetch full outputs JSON from /WebXi/Applications/SLM/Outputs/
      final sw = Stopwatch()..start();
      final outputsUri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Outputs/');
      final res = await http.get(outputsUri).timeout(const Duration(milliseconds: 1500));
      sw.stop();

      if (res.statusCode == 200) {
        _lastPingMs = sw.elapsedMilliseconds;
        final Map<String, dynamic> jsonMap = jsonDecode(res.body);

        // Helper to parse centibels
        double parseCentibels(dynamic val, {double fallback = -32768.0}) {
          if (val is num) {
            if (val == -32768 || val <= 0) return fallback; // Sentinel for inactive/measuring reset or non-acoustic zero dropout
            return val / 100.0;
          }
          return fallback;
        }

        final laf = parseCentibels(jsonMap['LAF250ms'] ?? jsonMap['LAF'], fallback: -32768.0);
        final las = parseCentibels(jsonMap['LAS250ms'] ?? jsonMap['LAS'], fallback: -32768.0);
        final lai = parseCentibels(jsonMap['LAI250ms'] ?? jsonMap['LAI'], fallback: -32768.0);
        final lcf = parseCentibels(jsonMap['LCF250ms'] ?? jsonMap['LCF'], fallback: -32768.0);
        final lzf = parseCentibels(jsonMap['LZF250ms'] ?? jsonMap['LZF'], fallback: -32768.0);
        final lcs = parseCentibels(jsonMap['LCS250ms'] ?? jsonMap['LCS'], fallback: -32768.0);
        final lzs = parseCentibels(jsonMap['LZS250ms'] ?? jsonMap['LZS'], fallback: -32768.0);
        final lci = parseCentibels(jsonMap['LCI250ms'] ?? jsonMap['LCI'], fallback: -32768.0);
        final lzi = parseCentibels(jsonMap['LZI250ms'] ?? jsonMap['LZI'], fallback: -32768.0);

        // Peak metrics: Distinguish cumulative measurement peak (LCpeak) vs short-term 1s peak (LCpeak1s)
        final rawLcpeakMeas = jsonMap['LCpeak'];
        final bool isMeasuringLcpeak = rawLcpeakMeas is num && rawLcpeakMeas != -32768;
        final double lcpeakMeas = isMeasuringLcpeak ? rawLcpeakMeas / 100.0 : -32768.0;
        final double lcpeak1s = parseCentibels(jsonMap['LCpeak1s'], fallback: lcf > 0 ? lcf + 10.0 : -32768.0);
        final double lcpeak = isMeasuringLcpeak ? lcpeakMeas : lcpeak1s;

        final rawLzpeakMeas = jsonMap['LZpeak'];
        final bool isMeasuringLzpeak = rawLzpeakMeas is num && rawLzpeakMeas != -32768;
        final double lzpeakMeas = isMeasuringLzpeak ? rawLzpeakMeas / 100.0 : -32768.0;
        final double lzpeak1s = parseCentibels(jsonMap['LZpeak1s'], fallback: lzf > 0 ? lzf + 10.0 : -32768.0);
        final double lzpeak = isMeasuringLzpeak ? lzpeakMeas : lzpeak1s;

        // Cumulative levels: if -32768, instrument is idle / not measuring.
        // Keep -32768 sentinel so the UI displays '---' exactly as the physical SLM screen does!
        final rawLaeq = jsonMap['LAeq'];
        final bool isMeasuring = rawLaeq is num && rawLaeq != -32768;
        final laeq = isMeasuring ? rawLaeq / 100.0 : -32768.0;
        final double laeqShort = parseCentibels(jsonMap['LAeqMov'], fallback: laf);

        final rawLceq = jsonMap['LCeq'];
        final lceq = (rawLceq is num && rawLceq != -32768) ? rawLceq / 100.0 : -32768.0;

        final rawLzeq = jsonMap['LZeq'];
        final lzeq = (rawLzeq is num && rawLzeq != -32768) ? rawLzeq / 100.0 : -32768.0;

        final rawLafeq = jsonMap['LAFeq'];
        final lafeq = (rawLafeq is num && rawLafeq != -32768)
            ? rawLafeq / 100.0
            : (isMeasuring ? laeq : -32768.0);

        final rawLaieq = jsonMap['LAIeq'];
        final laieq = (rawLaieq is num && rawLaieq != -32768) ? rawLaieq / 100.0 : -32768.0;

        final rawLafmax = jsonMap['LAFmax'];
        final double lafmax = (rawLafmax is num && rawLafmax != -32768) ? rawLafmax / 100.0 : -32768.0;

        final rawLcfmax = jsonMap['LCFmax'];
        final double lcfmax = (rawLcfmax is num && rawLcfmax != -32768) ? rawLcfmax / 100.0 : -32768.0;

        final rawLzfmax = jsonMap['LZFmax'];
        final double lzfmax = (rawLzfmax is num && rawLzfmax != -32768) ? rawLzfmax / 100.0 : -32768.0;

        final rawLafmin = jsonMap['LAFmin'];
        final double lafmin = (rawLafmin is num && rawLafmin != -32768) ? rawLafmin / 100.0 : -32768.0;

        final rawLasmax = jsonMap['LASmax'];
        final double lasmax = (rawLasmax is num && rawLasmax != -32768) ? rawLasmax / 100.0 : -32768.0;

        final rawLasmin = jsonMap['LASmin'];
        final double lasmin = (rawLasmin is num && rawLasmin != -32768) ? rawLasmin / 100.0 : -32768.0;

        final rawLaimax = jsonMap['LAImax'];
        final double laimax = (rawLaimax is num && rawLaimax != -32768) ? rawLaimax / 100.0 : -32768.0;

        final rawLaf10 = jsonMap['LAFN2'] ?? jsonMap['LAN2'] ?? jsonMap['LN2'] ?? jsonMap['LAF10'] ?? jsonMap['LA10'];
        final double laf10 = (rawLaf10 is num && rawLaf10 != -32768) ? rawLaf10 / 100.0 : -32768.0;

        final rawLaf50 = jsonMap['LAFN3'] ?? jsonMap['LAN3'] ?? jsonMap['LN3'] ?? jsonMap['LAF50'] ?? jsonMap['LA50'];
        final double laf50 = (rawLaf50 is num && rawLaf50 != -32768) ? rawLaf50 / 100.0 : -32768.0;

        final rawLaf90 = jsonMap['LAFN4'] ?? jsonMap['LAN4'] ?? jsonMap['LN4'] ?? jsonMap['LAF90'] ?? jsonMap['LA90'];
        final double laf90 = (rawLaf90 is num && rawLaf90 != -32768) ? rawLaf90 / 100.0 : -32768.0;

        // Helper to extract a 36-band centibel array or return empty
        List<double> parseBandList(dynamic raw) {
          if (raw is List) {
            return raw.map<double>((e) {
              if (e is num && e != -32768) {
                return (e / 100.0).clamp(-40.0, 140.0);
              }
              return -32768.0;
            }).toList();
          }
          return [];
        }

        // 1/3-Octave live instantaneous fast spectrum (CPBLZF250ms, 36 bands)
        final rawLzfList = parseBandList(jsonMap['CPBLZF250ms']);
        final rawLcfList = parseBandList(jsonMap['CPBLCF250ms']);
        final rawLafList = parseBandList(jsonMap['CPBLAF250ms']);

        // Check if SLM streams C and A directly or if they are -32768 sentinel
        final bool hasDirectC = rawLcfList.any((v) => v > -100 && v != -32768);
        final bool hasDirectA = rawLafList.any((v) => v > -100 && v != -32768);

        final List<double> spectrumLzf = rawLzfList.map((v) => v > -100 && v != -32768 ? v : 20.0).toList();
        final List<double> spectrumLcf;
        final List<double> spectrumLaf;

        if (hasDirectC) {
          spectrumLcf = rawLcfList.map((v) => v > -100 && v != -32768 ? v : 20.0).toList();
        } else {
          // Synthesize C from Z using standard IEC 61672:2013 curves
          spectrumLcf = List.generate(spectrumLzf.length, (i) {
            final f = i < AcousticData.extendedFrequencies.length ? AcousticData.extendedFrequencies[i] : '1k';
            final cW = iecCWeighting[f] ?? 0.0;
            return (spectrumLzf[i] + cW).clamp(-40.0, 140.0);
          });
        }

        if (hasDirectA) {
          spectrumLaf = rawLafList.map((v) => v > -100 && v != -32768 ? v : 20.0).toList();
        } else {
          // Synthesize A from Z using standard IEC 61672:2013 curves
          spectrumLaf = List.generate(spectrumLzf.length, (i) {
            final f = i < AcousticData.extendedFrequencies.length ? AcousticData.extendedFrequencies[i] : '1k';
            final aW = iecAWeighting[f] ?? 0.0;
            return (spectrumLzf[i] + aW).clamp(-40.0, 140.0);
          });
        }

        // Slow & Impulse spectra
        final rawLzsList = parseBandList(jsonMap['CPBLZS250ms']);
        final List<double> spectrumLzs = rawLzsList.isNotEmpty && rawLzsList.any((v) => v > -100 && v != -32768)
            ? rawLzsList.map((v) => v > -100 && v != -32768 ? v : 20.0).toList()
            : spectrumLzf.map((v) => (v - 0.3).clamp(-40.0, 140.0)).toList();
        final List<double> spectrumLcs = spectrumLzs.map((v) => (v + (lcs - lzs)).clamp(-40.0, 140.0)).toList();
        final List<double> spectrumLas = spectrumLzs.map((v) => (v + (las - lzs)).clamp(-40.0, 140.0)).toList();

        final List<double> spectrumLzi = spectrumLzf.map((v) => (v + 1.8).clamp(-40.0, 140.0)).toList();
        final List<double> spectrumLci = spectrumLcf.map((v) => (v + 1.8).clamp(-40.0, 140.0)).toList();
        final List<double> spectrumLai = spectrumLaf.map((v) => (v + 1.8).clamp(-40.0, 140.0)).toList();

        // 1/3-Octave cumulative integrating Leq (CPBLZeq, CPBLCeq, CPBLAeq)
        final rawCpbLzeq = parseBandList(jsonMap['CPBLZeq']);
        final rawCpbLceq = parseBandList(jsonMap['CPBLCeq']);
        final rawCpbLaeq = parseBandList(jsonMap['CPBLAeq']);

        final List<double> spectrumLzeqCumul = rawCpbLzeq;
        final List<double> spectrumLceqCumul;
        final List<double> spectrumLaeqCumul;

        if (rawCpbLceq.any((v) => v > -100 && v != -32768)) {
          spectrumLceqCumul = rawCpbLceq;
        } else {
          spectrumLceqCumul = List.generate(spectrumLzeqCumul.length, (i) {
            final z = spectrumLzeqCumul[i];
            if (z <= -100 || z == -32768.0) return -32768.0;
            final f = i < AcousticData.extendedFrequencies.length ? AcousticData.extendedFrequencies[i] : '1k';
            return (z + (iecCWeighting[f] ?? 0.0)).clamp(-40.0, 140.0);
          });
        }

        if (rawCpbLaeq.any((v) => v > -100 && v != -32768)) {
          spectrumLaeqCumul = rawCpbLaeq;
        } else {
          spectrumLaeqCumul = List.generate(spectrumLzeqCumul.length, (i) {
            final z = spectrumLzeqCumul[i];
            if (z <= -100 || z == -32768.0) return -32768.0;
            final f = i < AcousticData.extendedFrequencies.length ? AcousticData.extendedFrequencies[i] : '1k';
            return (z + (iecAWeighting[f] ?? 0.0)).clamp(-40.0, 140.0);
          });
        }

        // Statistical percentiles (L10, L50, L90)
        // HBK 2255 setup has 5 percentiles: LN1=1%, LN2=10%, LN3=50%, LN4=90%, LN5=99%.
        // Check CPBLN2 (or CPBLN1 if 3-percentile profile) for L10, CPBLN3 for L50, CPBLN4 for L90.
        final rawN10 = parseBandList(jsonMap['CPBLN2'] ?? jsonMap['CPBLN1']);
        final rawN50 = parseBandList(jsonMap['CPBLN3'] ?? jsonMap['CPBLN2']);
        final rawN90 = parseBandList(jsonMap['CPBLN4'] ?? jsonMap['CPBLN3']);

        final List<double> spectrumL10 = rawN10.any((v) => v > -100 && v != -32768)
            ? rawN10
            : (spectrumLzeqCumul.any((v) => v > -100 && v != -32768)
                ? spectrumLzeqCumul.map((v) => v > -100 && v != -32768 ? v + 2.5 : 0.0).toList()
                : spectrumLzf.map((v) => v + 2.5).toList());

        final List<double> spectrumL50 = rawN50.any((v) => v > -100 && v != -32768)
            ? rawN50
            : (spectrumLzeqCumul.any((v) => v > -100 && v != -32768)
                ? spectrumLzeqCumul.map((v) => v > -100 && v != -32768 ? (v - 1.0).clamp(-40.0, 140.0) : 0.0).toList()
                : spectrumLzf.map((v) => (v - 1.0).clamp(-40.0, 140.0)).toList());

        final List<double> spectrumL90 = rawN90.any((v) => v > -100 && v != -32768)
            ? rawN90
            : (spectrumLzeqCumul.any((v) => v > -100 && v != -32768)
                ? spectrumLzeqCumul.map((v) => v > -100 && v != -32768 ? (v - 4.5).clamp(-40.0, 140.0) : 0.0).toList()
                : spectrumLzf.map((v) => (v - 4.5).clamp(-40.0, 140.0)).toList());

        // 1/3-Octave maximum and minimum levels
        final spectrumLzmax = parseBandList(jsonMap['CPBLZFmax'] ?? jsonMap['CPBLZSmax']);
        final spectrumLzmin = parseBandList(jsonMap['CPBLZFmin'] ?? jsonMap['CPBLZSmin']);

        // Active Measurement Index and Start Time from SLM Outputs
        final rawCounter = jsonMap['MeasurementCounter'];
        final int? measurementCounter = rawCounter is num
            ? rawCounter.toInt()
            : int.tryParse(rawCounter?.toString() ?? '');
        DateTime? measStartTime;
        final rawStartTime = jsonMap['StartTime']?.toString();
        if (rawStartTime != null && rawStartTime.isNotEmpty && !rawStartTime.startsWith('1970')) {
          try {
            // Strip any timezone suffix (+05:30 or Z) to preserve the SLM hardware local clock numerals
            final clean = rawStartTime.split('+').first.replaceAll('Z', '').trim();
            final p = DateTime.tryParse(clean);
            if (p != null) {
              measStartTime = DateTime(p.year, p.month, p.day, p.hour, p.minute, p.second);
            } else {
              measStartTime = DateTime.parse(rawStartTime).toLocal();
            }
          } catch (_) {}
        }
        final String? elapsedStr = jsonMap['ElapsedTime']?.toString();

        final liveData = AcousticData(
          timestamp: DateTime.now(),
          elapsedSeconds: 0,
          laf: laf,
          las: las,
          lai: lai,
          lcf: lcf,
          lzf: lzf,
          lcs: lcs,
          lzs: lzs,
          lci: lci,
          lzi: lzi,
          lcpeak: lcpeak,
          lzpeak: lzpeak,
          lcpeakMeas: lcpeakMeas,
          lcpeakCurrent: lcpeak1s,
          lzpeakMeas: lzpeakMeas,
          lzpeakCurrent: lzpeak1s,
          laeq: laeq,
          lafeq: lafeq,
          laieq: laieq,
          laeqMeas: laeq,
          laeqShort: laeqShort,
          lafmax: lafmax,
          lcfmax: lcfmax,
          lzfmax: lzfmax,
          lafmin: lafmin,
          lasmax: lasmax,
          lasmin: lasmin,
          laimax: laimax,
          laf10: laf10,
          laf50: laf50,
          laf90: laf90,
          lceq: lceq,
          lzeq: lzeq,
          spectrum13OctaveLzf: spectrumLzf,
          spectrum13OctaveLcf: spectrumLcf,
          spectrum13OctaveLaf: spectrumLaf,
          spectrum13OctaveLzs: spectrumLzs,
          spectrum13OctaveLcs: spectrumLcs,
          spectrum13OctaveLas: spectrumLas,
          spectrum13OctaveLzi: spectrumLzi,
          spectrum13OctaveLci: spectrumLci,
          spectrum13OctaveLai: spectrumLai,
          spectrum13OctaveLzeqShort: spectrumLzf,
          spectrum13OctaveLceqShort: spectrumLcf,
          spectrum13OctaveLaeqShort: spectrumLaf,
          spectrum13OctaveLzeqCumulative: spectrumLzeqCumul,
          spectrum13OctaveLceqCumulative: spectrumLceqCumul,
          spectrum13OctaveLaeqCumulative: spectrumLaeqCumul,
          spectrum13OctaveL10: spectrumL10,
          spectrum13OctaveL50: spectrumL50,
          spectrum13OctaveL90: spectrumL90,
          spectrum13OctaveLzmax: spectrumLzmax,
          spectrum13OctaveLzmin: spectrumLzmin,
          isCWeightingSynthesized: !hasDirectC,
          isAWeightingSynthesized: !hasDirectA,
          isSimulated: false,
          measurementCounter: measurementCounter,
          measurementStartTime: measStartTime,
          elapsedTimeString: elapsedStr,
        );

        onDataReceived?.call(liveData);
      }
    } catch (e) {
      debugPrint('WebXiClient poll cycle error: $e');
    }
  }

  /// Fetches the current hardware metadata configuration from `/WebXi/Applications/SLM/Setup`
  Future<Map<String, dynamic>?> fetchMetadataSetup() async {
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Setup');
      final response = await http.get(uri).timeout(const Duration(milliseconds: 3500));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          // Filter to Metadata-related keys
          final metadataMap = <String, dynamic>{};
          for (final entry in decoded.entries) {
            if (entry.key.startsWith('Metadata')) {
              metadataMap[entry.key] = entry.value;
            }
          }
          return metadataMap;
        }
      }
    } catch (e) {
      debugPrint('WebXiClient: fetchMetadataSetup failed: $e');
    }
    return null;
  }

  /// Fetches physical SLM profile logging mode status (ControlLoggingMode):
  /// 0 = Disabled, 1 = Enabled
  Future<int?> fetchControlLoggingMode() async {
    if (!_isConnected) return null;
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Setup/ControlLoggingMode');
      final res = await http.get(uri).timeout(const Duration(milliseconds: 2500));
      if (res.statusCode == 200) {
        final bodyStr = res.body.trim();
        final directInt = int.tryParse(bodyStr);
        if (directInt != null) return directInt;

        final decoded = jsonDecode(bodyStr);
        if (decoded is int) return decoded;
        if (decoded is num) return decoded.toInt();
        if (decoded is Map) {
          if (decoded.containsKey('Value')) {
            final val = decoded['Value'];
            if (val is num) return val.toInt();
            if (val is String) return int.tryParse(val);
          }
          if (decoded.containsKey('ControlLoggingMode')) {
            final val = decoded['ControlLoggingMode'];
            if (val is num) return val.toInt();
            if (val is Map && val.containsKey('Value')) {
              final subVal = val['Value'];
              if (subVal is num) return subVal.toInt();
              if (subVal is String) return int.tryParse(subVal);
            }
          }
        }
      }
    } catch (e) {
      debugPrint('WebXiClient: fetchControlLoggingMode failed: $e');
    }
    return null;
  }

  /// Sets physical SLM profile logging mode (ControlLoggingMode):
  /// 0 = Disabled, 1 = Enabled
  Future<bool> setControlLoggingMode(int mode) async {
    if (!_isConnected) return false;
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Setup');
      final bodyStr = jsonEncode({'ControlLoggingMode': mode});
      final res = await http.put(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: bodyStr,
      ).timeout(const Duration(milliseconds: 3000));
      return res.statusCode == 200 || res.statusCode == 204;
    } catch (e) {
      debugPrint('WebXiClient: setControlLoggingMode failed: $e');
      return false;
    }
  }

  /// Pushes metadata slot configuration to the physical instrument via `PUT /WebXi/Applications/SLM/Setup`
  Future<bool> pushMetadataSetup(Map<String, dynamic> payload) async {
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Setup');
      final bodyStr = jsonEncode(payload);
      final response = await http.put(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: bodyStr,
      ).timeout(const Duration(milliseconds: 4000));
      debugPrint('WebXiClient: pushMetadataSetup response: ${response.statusCode}');
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }

      // Fallback: If firmware returns 403 on combined batch, push enabled slots individually
      bool anySuccess = false;
      if (payload.containsKey('MetadataAll')) {
        await http.put(uri, headers: {'Content-Type': 'application/json'}, body: jsonEncode({'MetadataAll': payload['MetadataAll']})).catchError((_) => http.Response('', 500));
      }
      for (int slot = 1; slot <= 9; slot++) {
        final slotSub = <String, dynamic>{};
        for (final entry in payload.entries) {
          if (entry.key.startsWith('Metadata$slot')) {
            slotSub[entry.key] = entry.value;
          }
        }
        if (slotSub.isNotEmpty) {
          // If enabled, ensure MetadataNMetadata: 1 is sent first so firmware unlocks Name/Text
          if (slotSub['Metadata${slot}Metadata'] == 1) {
            await http.put(uri, headers: {'Content-Type': 'application/json'}, body: jsonEncode({'Metadata${slot}Metadata': 1})).catchError((_) => http.Response('', 500));
          }
          final subRes = await http.put(uri, headers: {'Content-Type': 'application/json'}, body: jsonEncode(slotSub)).timeout(const Duration(milliseconds: 2500)).catchError((_) => http.Response('', 500));
          if (subRes.statusCode >= 200 && subRes.statusCode < 300) {
            anySuccess = true;
          }
        }
      }
      return anySuccess;
    } catch (e) {
      debugPrint('WebXiClient: pushMetadataSetup failed: $e');
      return false;
    }
  }

  /// Configures instrument back-erase buffer duration: index 0..9 corresponds to 1s..10s
  Future<bool> setBackEraseTime(int seconds) async {
    final idx = (seconds - 1).clamp(0, 9);
    return await pushMetadataSetup({'ControlBackEraseTime': idx});
  }

  /// Pauses ongoing measurement (Note: dynamic back-erase duration override is unsupported by SLM firmware)
  Future<bool> pauseWithBackErase(int seconds) async {
    return await startPause();
  }

  /// Controls master MetadataAll prompt setting on SLM: 1 = enabled, 0 = disabled
  Future<bool> setMetadataAll(bool enabled) async {
    return await pushMetadataSetup({'MetadataAll': enabled ? 1 : 0});
  }

  /// Fetches physical SLM GNSS hardware status and coordinates from Web-XI.
  Future<SlmGpsStatus?> fetchSlmGpsStatus() async {
    if (!_isConnected) return null;
    try {
      int clockSource = 0;
      try {
        final timeRes = await http
            .get(Uri.parse('http://$_host:$_port/WebXi/Device/TimeInfo/ClockSourceInUse'))
            .timeout(const Duration(milliseconds: 1500));
        if (timeRes.statusCode == 200) {
          clockSource = int.tryParse(timeRes.body.trim()) ?? 0;
        }
      } catch (_) {}

      double? lat;
      double? lon;
      double? alt;
      double? prec;

      try {
        final outRes = await http
            .get(Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Outputs?Recursive'))
            .timeout(const Duration(milliseconds: 1500));
        if (outRes.statusCode == 200) {
          final map = json.decode(outRes.body) as Map<String, dynamic>;
          const sentinel = -1.7976931348623157e+308;
          if (map.containsKey('Latitude')) {
            final v = (map['Latitude'] as num?)?.toDouble();
            if (v != null && v != sentinel && !v.isNaN && v.abs() <= 90.0) lat = v;
          }
          if (map.containsKey('Longitude')) {
            final v = (map['Longitude'] as num?)?.toDouble();
            if (v != null && v != sentinel && !v.isNaN && v.abs() <= 180.0) lon = v;
          }
          if (map.containsKey('Altitude')) {
            final v = (map['Altitude'] as num?)?.toDouble();
            if (v != null && v != sentinel && !v.isNaN) alt = v;
          }
          if (map.containsKey('LatitudePrecision')) {
            final v = (map['LatitudePrecision'] as num?)?.toDouble();
            if (v != null && v != sentinel && !v.isNaN) prec = v;
          }
        }
      } catch (_) {}

      final isLocked = (clockSource == 4 || clockSource == 5) && lat != null && lon != null;
      return SlmGpsStatus(
        clockSource: clockSource,
        latitude: lat,
        longitude: lon,
        altitude: alt,
        precision: prec,
        isLocked: isLocked,
      );
    } catch (e) {
      debugPrint('WebXiClient: fetchSlmGpsStatus error: $e');
      return null;
    }
  }

  /// Fetches complete About Data (Transducer, Calibration, Serial, Versions, Timezone, and SLM Hardware GPS)
  Future<SlmAboutData?> fetchAboutData() async {
    if (!_isConnected) return null;
    try {
      final outRes = await http
          .get(Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Outputs'))
          .timeout(const Duration(milliseconds: 2000));
      if (outRes.statusCode == 200) {
        final map = json.decode(outRes.body) as Map<String, dynamic>;
        return SlmAboutData.fromJson(map);
      }
    } catch (e) {
      debugPrint('WebXiClient fetchAboutData error: $e');
    }
    return null;
  }

  /// Triggers active GPS acquisition on the physical SLM by energizing ServiceGpsLocation
  Future<bool> triggerGpsAcquisition() async {
    if (!_isConnected) return false;
    try {
      final res = await http.put(
        Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Setup'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'ServiceGpsLocation': 1}),
      ).timeout(const Duration(milliseconds: 2000));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (e) {
      debugPrint('WebXiClient triggerGpsAcquisition error: $e');
      return false;
    }
  }

  /// Pushes GPS coordinates to the SLM via Slot 1 (GPS Location)
  Future<bool> pushGpsToSlm(double lat, double lon, {double? alt}) async {
    final latDir = lat >= 0 ? 'N' : 'S';
    final lonDir = lon >= 0 ? 'E' : 'W';
    final latText = '${lat.abs().toStringAsFixed(6)}° $latDir';
    final lonText = '${lon.abs().toStringAsFixed(6)}° $lonDir${alt != null ? " (${alt.toStringAsFixed(1)}m)" : ""}';

    final payload = {
      'Metadata1Metadata': 1,
      'Metadata1Name': 'GPS Location',
      'Metadata1Type': 0,
      'Metadata1Text': '$latText, $lonText',
    };
    return await pushMetadataSetup(payload);
  }

  /// Pushes smart-device / annotation GPS companion record to physical SLM AppData.
  /// Adheres strictly to HBK's ArrayOfAnnotationMetadata XML schema and uploads
  /// a text note alongside its companion geotag, matching ENP / NP companion uploads.
  Future<bool> pushAnnotationGpsToSlm({
    required double lat,
    required double lon,
    double? alt,
    double uncertainty = 5.0,
    String? note,
    String? measurementId,
  }) async {
    if (!_isConnected) return false;
    try {
      final now = DateTime.now().toUtc();
      final isoDate = '${now.toIso8601String().split('.').first}Z';
      final fileId = 'hbkg_annot_${now.millisecondsSinceEpoch}';
      final txtFileName = '$fileId.txt';
      final metaFileName = '${fileId}Metadata.dat';

      final noteContent = note ??
          'HBKG Companion GPS: ${lat.toStringAsFixed(6)}, ${lon.toStringAsFixed(6)}${alt != null ? " (${alt.toStringAsFixed(1)}m)" : ""}';

      final xmlPayload = '<?xml version="1.0" encoding="utf-8"?>\r\n'
          '<ArrayOfAnnotationMetadata xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">\r\n'
          '  <AnnotationMetadata>\r\n'
          '    <Version>0</Version>\r\n'
          '    <Latitude>$lat</Latitude>\r\n'
          '    <Longitude>$lon</Longitude>\r\n'
          '    <Uncertainty>${uncertainty.toStringAsFixed(1)}</Uncertainty>\r\n'
          '    <Type>Text</Type>\r\n'
          '    <File>$txtFileName</File>\r\n'
          '    <CreationDate>$isoDate</CreationDate>\r\n'
          '    <DestinationOnSxu>${measurementId != null ? "Attached/$measurementId" : "UnAttached/$fileId"}</DestinationOnSxu>\r\n'
          '  </AnnotationMetadata>\r\n'
          '</ArrayOfAnnotationMetadata>';

      final baseTarget = measurementId != null
          ? 'http://$_host:$_port/WebXi/Applications/SLM/AppData/Attached/$measurementId'
          : 'http://$_host:$_port/WebXi/Applications/SLM/AppData/UnAttached';

      // 1. Upload companion text note file
      final txtUri = Uri.parse('$baseTarget?Name=$txtFileName');
      final txtRes = await http.post(
        txtUri,
        headers: {'Content-Type': 'text/plain; charset=utf-8'},
        body: utf8.encode(noteContent),
      ).timeout(const Duration(milliseconds: 3000));

      if (txtRes.statusCode < 200 || txtRes.statusCode >= 300) {
        debugPrint('WebXiClient: pushAnnotationGps txt upload failed: ${txtRes.statusCode}');
        return false;
      }

      // 2. Upload metadata XML companion file
      final metaUri = Uri.parse('$baseTarget?Name=$metaFileName');
      final metaRes = await http.post(
        metaUri,
        headers: {'Content-Type': 'application/xml; charset=utf-8'},
        body: utf8.encode(xmlPayload),
      ).timeout(const Duration(milliseconds: 3000));

      if (metaRes.statusCode >= 200 && metaRes.statusCode < 300) {
        debugPrint('WebXiClient: successfully uploaded annotation GPS to $baseTarget');
        return true;
      } else {
        debugPrint('WebXiClient: pushAnnotationGps metadata upload failed: ${metaRes.statusCode}');
        return false;
      }
    } catch (e) {
      debugPrint('WebXiClient: pushAnnotationGps error: $e');
      return false;
    }
  }

  /// Pushes an AcousticAnnotation (Text Note, Voice, Photo, or Video) and its companion XML metadata to physical SLM AppData.
  /// If [measurementId] is provided (e.g. "2026_11_15/2026_11_15_22_02_56"),
  /// it is uploaded to `Attached/<measurementId>`. Otherwise to `UnAttached`.
  Future<bool> pushAcousticAnnotation({
    required AcousticAnnotation annotation,
    String? measurementId,
    DateTime? measurementStartTime,
  }) async {
    if (!_isConnected) return false;
    try {
      // 1. Check if SLM is actively measuring; prefer exact prefix from CurrentMeasurement
      String? resolvedMeasurementId = measurementId;
      DateTime? resolvedStartTime = measurementStartTime != null
          ? (measurementStartTime.isUtc ? measurementStartTime.toLocal() : measurementStartTime)
          : null;
      try {
        final currUri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/CurrentMeasurement?recursive');
        final currRes = await http.get(currUri).timeout(const Duration(milliseconds: 3500));
        if (currRes.statusCode == 200) {
          final currMap = jsonDecode(currRes.body);
          if (currMap is Map<String, dynamic> && currMap.isNotEmpty) {
            for (final k in currMap.keys) {
              if (k.endsWith('.total.bkc') || k.endsWith('.logging.bkc')) {
                final pfx = k.split('.').first;
                final p = pfx.split('_');
                if (p.length >= 6) {
                  final d = '${p[0]}_${p[1]}_${p[2]}';
                  resolvedMeasurementId = '$d/$pfx';
                  // Ground truth: always align start time with actual SLM measurement leaf numerals
                  resolvedStartTime = DateTime(
                    int.parse(p[0]), int.parse(p[1]), int.parse(p[2]),
                    int.parse(p[3]), int.parse(p[4]), int.parse(p[5]),
                  );
                  break;
                }
              }
            }
          }
        }
      } catch (_) {}

      // If resolvedMeasurementId is known (e.g. "2026_11_19/2026_11_19_01_22_28"), parse start time
      if (resolvedStartTime == null && resolvedMeasurementId != null) {
        try {
          final leaf = resolvedMeasurementId.split('/').last;
          final p = leaf.split('_');
          if (p.length >= 6) {
            resolvedStartTime = DateTime(
              int.parse(p[0]), int.parse(p[1]), int.parse(p[2]),
              int.parse(p[3]), int.parse(p[4]), int.parse(p[5]),
            );
          }
        } catch (_) {}
      }

      final fileId = annotation.id;
      final bool isText = annotation.type == AnnotationType.text;

      // Determine payload file extension and MIME type
      String ext = '.txt';
      String contentType = 'text/plain; charset=utf-8';
      List<int> payloadBytes;

      if (isText || annotation.mediaFilePath == null) {
        ext = '.txt';
        contentType = 'text/plain; charset=utf-8';
        payloadBytes = utf8.encode(annotation.text);
      } else {
        final filePath = annotation.mediaFilePath!;
        final file = File(filePath);
        if (file.existsSync()) {
          payloadBytes = await file.readAsBytes();
          // B&K EnviroNoise Partner Gallery strictly requires lowercase '.jpg' for photos
          if (annotation.type == AnnotationType.photo) {
            ext = '.jpg';
          } else if (annotation.type == AnnotationType.voice) {
            ext = '.m4a';
          } else if (annotation.type == AnnotationType.video) {
            ext = '.mp4';
          } else {
            ext = p.extension(filePath).isNotEmpty ? p.extension(filePath) : '.dat';
          }
        } else {
          // Fallback to text descriptor if local file is missing
          payloadBytes = utf8.encode(annotation.text);
          ext = '.txt';
        }

        if (annotation.type == AnnotationType.voice) {
          contentType = annotation.mediaMimeType ?? 'audio/mp4';
        } else if (annotation.type == AnnotationType.photo) {
          contentType = 'image/jpeg';
        } else if (annotation.type == AnnotationType.video) {
          contentType = annotation.mediaMimeType ?? 'video/mp4';
        }
      }

      final payloadFileName = '$fileId$ext';
      final metaFileName = '${fileId}Metadata.dat';

      final destinationOnSxu = resolvedMeasurementId != null
          ? 'Attached/$resolvedMeasurementId'
          : 'UnAttached';

      final xmlPayload = annotation.toWebXiXmlDescriptor(
        payloadFileName: payloadFileName,
        destinationOnSxu: destinationOnSxu,
        measurementStartTime: resolvedStartTime,
      );

      final payloadUri = resolvedMeasurementId != null
          ? Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/AppData/Attached?Name=$resolvedMeasurementId/$payloadFileName')
          : Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/AppData/UnAttached?Name=$payloadFileName');

      // 1. Upload companion payload file (text note or media binary) with generous 60s timeout
      final payloadRes = await http.post(
        payloadUri,
        headers: {'Content-Type': contentType},
        body: payloadBytes,
      ).timeout(const Duration(seconds: 60));

      if (payloadRes.statusCode < 200 || payloadRes.statusCode >= 300) {
        debugPrint('WebXiClient: pushAcousticAnnotation payload upload failed: ${payloadRes.statusCode} (${payloadRes.body})');
        return false;
      }

      // 2. Upload metadata XML companion file
      final metaUri = resolvedMeasurementId != null
          ? Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/AppData/Attached?Name=$resolvedMeasurementId/$metaFileName')
          : Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/AppData/UnAttached?Name=$metaFileName');

      final metaRes = await http.post(
        metaUri,
        headers: {'Content-Type': 'application/xml; charset=utf-8'},
        body: utf8.encode(xmlPayload),
      ).timeout(const Duration(seconds: 15));

      final ok = (metaRes.statusCode >= 200 && metaRes.statusCode < 300);
      if (ok) {
        debugPrint('WebXiClient: successfully uploaded AcousticAnnotation (${annotation.type.name}) to ${resolvedMeasurementId != null ? "Attached/$resolvedMeasurementId" : "UnAttached"}');
      } else {
        debugPrint('WebXiClient: pushAcousticAnnotation metadata upload failed: ${metaRes.statusCode} (${metaRes.body})');
      }
      return ok;
    } catch (e) {
      debugPrint('WebXiClient: pushAcousticAnnotation error: $e');
      return false;
    }
  }

  /// Pushes an official B&K-compliant `markers.bkc` container and its companion
  /// `<GUID>Metadata.dat` to `/WebXi/Applications/SLM/AppData/Attached/<dateStr>/<timestampStr>/`
  Future<bool> pushMarkersToSlm({
    required String dateStr,
    required String timestampStr,
    required Uint8List markerBkcBytes,
    double latitude = 6.9003,
    double longitude = 79.9265,
    double uncertainty = 10.0,
  }) async {
    if (!_isConnected) return false;
    try {
      // SLM internal file system strictly requires underscores (YYYY_MM_DD)
      final cleanDateStr = dateStr.replaceAll('-', '_');
      final cleanTimestampStr = timestampStr.replaceAll('-', '_');

      // Generate official 36-character GUID for this marker container so ENP's Guid.TryParse succeeds
      final rand = DateTime.now().microsecondsSinceEpoch;
      final hex = rand.toRadixString(16).padLeft(12, '0');
      final last12 = hex.length > 12 ? hex.substring(hex.length - 12) : hex;
      final fileGuid = '00000000-0000-4000-8000-$last12';
      final bkcFileName = '$fileGuid.bkc';
      final metaFileName = '${fileGuid}Metadata.dat';

      // Upload marker BKC binary payload via deep relative path
      // Web-XI automatically creates intermediate directories when a full path is passed in ?Name=
      final bkcUri = Uri.parse(
        'http://$_host:$_port/WebXi/Applications/SLM/AppData/Attached?Name=$cleanDateStr/$cleanTimestampStr/$bkcFileName',
      );
      final bkcRes = await http.post(
        bkcUri,
        headers: {'Content-Type': 'application/octet-stream'},
        body: markerBkcBytes,
      ).timeout(const Duration(seconds: 15));

      if (bkcRes.statusCode < 200 || bkcRes.statusCode >= 300) {
        debugPrint('WebXiClient: pushMarkersToSlm bkc upload failed: ${bkcRes.statusCode} (${bkcRes.body})');
        return false;
      }

      // Upload companion Metadata.dat
      final isoDate = '${DateTime.now().toUtc().toIso8601String().split('.').first}Z';
      final metaXml = '<?xml version="1.0" encoding="utf-8"?>\r\n'
          '<ArrayOfAnnotationMetadata xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">\r\n'
          '  <AnnotationMetadata>\r\n'
          '    <Version>0</Version>\r\n'
          '    <Latitude>$latitude</Latitude>\r\n'
          '    <Longitude>$longitude</Longitude>\r\n'
          '    <Uncertainty>${uncertainty.toStringAsFixed(1)}</Uncertainty>\r\n'
          '    <Type>Markers</Type>\r\n'
          '    <File>$bkcFileName</File>\r\n'
          '    <CreationDate>$isoDate</CreationDate>\r\n'
          '    <ProfileTime>0001-01-01T00:00:00</ProfileTime>\r\n'
          '    <DestinationOnSxu>Attached/$cleanDateStr/$cleanTimestampStr/$bkcFileName</DestinationOnSxu>\r\n'
          '  </AnnotationMetadata>\r\n'
          '</ArrayOfAnnotationMetadata>';

      final metaUri = Uri.parse(
        'http://$_host:$_port/WebXi/Applications/SLM/AppData/Attached?Name=$cleanDateStr/$cleanTimestampStr/$metaFileName',
      );
      final metaRes = await http.post(
        metaUri,
        headers: {'Content-Type': 'application/xml; charset=utf-8'},
        body: utf8.encode(metaXml),
      ).timeout(const Duration(seconds: 5));

      if (metaRes.statusCode >= 200 && metaRes.statusCode < 300) {
        debugPrint('WebXiClient: successfully pushed markers to SLM ($cleanDateStr/$cleanTimestampStr/$bkcFileName)');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('WebXiClient: pushMarkersToSlm error: $e');
      return false;
    }
  }

  /// Fetches list of filenames in `/WebXi/Applications/SLM/AppData/Attached/<dateStr>/<timestampStr>`
  Future<List<String>> fetchAttachedAnnotations({
    required String dateStr,
    required String timestampStr,
  }) async {
    if (!_isConnected) return [];
    try {
      final cleanDateStr = dateStr.replaceAll('-', '_');
      final cleanTimestampStr = timestampStr.replaceAll('-', '_');
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/AppData/Attached/$cleanDateStr/$cleanTimestampStr');
      final res = await http.get(uri).timeout(const Duration(milliseconds: 3000));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          return decoded.keys.toList();
        }
      }
    } catch (e) {
      debugPrint('WebXiClient fetchAttachedAnnotations error: $e');
    }
    return [];
  }

  /// Downloads an attached annotation file from `/WebXi/Applications/SLM/AppData/Attached/<dateStr>/<timestampStr>/<fileName>`
  Future<Uint8List?> downloadAttachedFile({
    required String dateStr,
    required String timestampStr,
    required String fileName,
  }) async {
    if (!_isConnected) return null;
    try {
      final cleanDateStr = dateStr.replaceAll('-', '_');
      final cleanTimestampStr = timestampStr.replaceAll('-', '_');
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/AppData/Attached/$cleanDateStr/$cleanTimestampStr/$fileName');
      final res = await http.get(uri).timeout(const Duration(seconds: 30));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return res.bodyBytes;
      }
    } catch (e) {
      debugPrint('WebXiClient downloadAttachedFile error: $e');
    }
    return null;
  }

  /// Fetches authentic instrument setup XML from `/WebXi/Applications/SLM/Configuration/Settings/setup0.xml`
  Future<Uint8List?> fetchSetupXml() async {
    if (!_isConnected) return null;
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Configuration/Settings/setup0.xml');
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return res.bodyBytes;
      }
    } catch (e) {
      debugPrint('WebXiClient fetchSetupXml error: $e');
    }
    return null;
  }

  /// Fetches authentic instrument hardware & calibration profile from `/WebXi/Applications/SLM/Configuration/Settings/system.xml`
  Future<Uint8List?> fetchSystemXml() async {
    if (!_isConnected) return null;
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Configuration/Settings/system.xml');
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return res.bodyBytes;
      }
    } catch (e) {
      debugPrint('WebXiClient fetchSystemXml error: $e');
    }
    return null;
  }

  /// Fetches authentic instrument metadata setup from `/WebXi/Applications/SLM/Configuration/Settings/metadataSetup0.xml`
  Future<Uint8List?> fetchMetadataSetupXml() async {
    if (!_isConnected) return null;
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Configuration/Settings/metadataSetup0.xml');
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return res.bodyBytes;
      }
    } catch (e) {
      debugPrint('WebXiClient fetchMetadataSetupXml error: $e');
    }
    return null;
  }

  /// Queries files from physical SLM internal storage.
  /// Traverses `/WebXi/Applications/SLM/Data` dates and measurements.
  Future<List<SlmFileItem>> getFiles({String directory = ''}) async {
    if (!_isConnected) return [];

    final List<SlmFileItem> items = [];

    try {
      // 1. Query date folders: GET /WebXi/Applications/SLM/Data
      final dataUri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Data');
      final dataRes = await http.get(dataUri).timeout(const Duration(milliseconds: 3000));
      if (dataRes.statusCode >= 200 && dataRes.statusCode < 300) {
        final decodedData = jsonDecode(dataRes.body);
        if (decodedData is Map<String, dynamic>) {
          // Sort date keys descending (newest dates first)
          final dateKeys = decodedData.keys.toList()..sort((a, b) => b.compareTo(a));

          // Traverse each date folder
          for (final dateStr in dateKeys) {
            try {
              final dateUri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Data/$dateStr');
              final dateRes = await http.get(dateUri).timeout(const Duration(milliseconds: 3000));
              if (dateRes.statusCode >= 200 && dateRes.statusCode < 300) {
                final decodedDate = jsonDecode(dateRes.body);
                if (decodedDate is Map<String, dynamic>) {
                  final measKeys = decodedDate.keys.toList()..sort((a, b) => b.compareTo(a));

                  for (final measDir in measKeys) {
                    try {
                      final measUri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Data/$dateStr/$measDir');
                      final measRes = await http.get(measUri).timeout(const Duration(milliseconds: 3000));
                      if (measRes.statusCode >= 200 && measRes.statusCode < 300) {
                        final decodedMeas = jsonDecode(measRes.body);
                        if (decodedMeas is Map<String, dynamic>) {
                          // e.g. { "2026_09_21_01_04_54.total.bkc": "File: 54635" }
                          for (final entry in decodedMeas.entries) {
                            final fileName = entry.key;
                            final valStr = entry.value?.toString() ?? '';
                            int sizeBytes = 0;
                            final sizeMatch = RegExp(r'(\d+)').firstMatch(valStr);
                            if (sizeMatch != null) {
                              sizeBytes = int.tryParse(sizeMatch.group(1)!) ?? 0;
                            }

                            items.add(SlmFileItem.fromMeasurement(
                              dateStr: dateStr,
                              measurementDir: measDir,
                              fileName: fileName,
                              sizeBytes: sizeBytes,
                            ));
                          }
                        }
                      }
                    } catch (e) {
                      debugPrint('Error querying measurement $measDir: $e');
                    }
                  }
                }
              }
            } catch (e) {
              debugPrint('Error querying date $dateStr: $e');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('WebXiClient getFiles (/WebXi/Applications/SLM/Data) error: $e');
    }

    // Fallback: If no files found under SLM/Data, check /WebXi/FileSystem
    if (items.isEmpty) {
      try {
        final fsUri = Uri.parse('http://$_host:$_port/WebXi/FileSystem$directory');
        final fsRes = await http.get(fsUri).timeout(const Duration(milliseconds: 3000));
        if (fsRes.statusCode >= 200 && fsRes.statusCode < 300) {
          final decoded = jsonDecode(fsRes.body);
          if (decoded is List) {
            for (final item in decoded) {
              if (item is Map<String, dynamic>) {
                items.add(SlmFileItem.fromJson(item));
              }
            }
          }
        }
      } catch (_) {}
    }

    // Sort by modified date descending (newest first)
    items.sort((a, b) => b.modifiedDate.compareTo(a.modifiedDate));
    return items;
  }

  /// Downloads raw file bytes from physical SLM internal storage
  Future<Uint8List?> downloadFile(String path) async {
    if (!_isConnected) return null;
    try {
      final cleanPath = path.startsWith('/') ? path : '/$path';
      final uri = Uri.parse('http://$_host:$_port$cleanPath');
      final res = await http.get(uri).timeout(const Duration(seconds: 30));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return res.bodyBytes;
      }
    } catch (e) {
      debugPrint('WebXiClient: downloadFile error: $e');
    }
    return null;
  }

  /// Deletes a file on physical SLM internal storage
  Future<bool> deleteFile(String path) async {
    if (!_isConnected) return false;
    try {
      final cleanPath = path.startsWith('/') ? path : '/$path';
      final uri = Uri.parse('http://$_host:$_port$cleanPath');
      final res = await http.delete(uri).timeout(const Duration(seconds: 10));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (e) {
      debugPrint('WebXiClient: deleteFile error: $e');
      return false;
    }
  }
}


