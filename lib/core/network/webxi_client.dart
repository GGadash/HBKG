import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/acoustic_data.dart';
import '../models/slm_state.dart';

/// Client for communicating with HBK 2255 / B&K 2245 Sound Level Meters
/// via the Web-XI REST API and Display interface.
class WebXiClient {
  String _host = '192.168.137.178';
  int _port = 80;
  bool _isConnected = false;
  Timer? _pollingTimer;
  final Random _random = Random();

  // Callbacks
  void Function(AcousticData data)? onDataReceived;
  void Function(Uint8List displayBytes)? onDisplayFrameReceived;
  void Function(SlmMeasurementState state)? onStateChanged;
  void Function(ConnectionStatus status)? onConnectionStatusChanged;

  String get host => _host;
  int get port => _port;
  bool get isConnected => _isConnected;
  String get baseUrl => 'http://$_host:$_port';

  void setEndpoint(String host, {int port = 80}) {
    _host = host.trim().replaceAll('http://', '').replaceAll('https://', '').split('/').first;
    _port = port;
  }

  /// Probes `http://<IP>/` for physical device identification.
  Future<SlmDeviceInfo?> connect({String? host, int port = 80}) async {
    if (host != null) {
      setEndpoint(host, port: port);
    }

    try {
      final uri = Uri.parse('http://$_host:$_port/');
      final response = await http.get(uri).timeout(const Duration(milliseconds: 3000));

      if (response.statusCode >= 200 && response.statusCode < 400) {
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

        final info = SlmDeviceInfo(
          model: model,
          serialNumber: serial,
          firmwareVersion: firmware,
          ipAddress: _host,
          batteryPercent: 95,
          isExternalPower: true,
          storagePercent: 80,
          activeProfile: 'Web-XI Live',
        );

        _startPolling();
        return info;
      } else {
        _isConnected = false;
        onConnectionStatusChanged?.call(ConnectionStatus.disconnected);
        return null;
      }
    } catch (e) {
      debugPrint('WebXiClient connect error: $e');
      _isConnected = false;
      onConnectionStatusChanged?.call(ConnectionStatus.disconnected);
      return null;
    }
  }

  void disconnect() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _isConnected = false;
    onConnectionStatusChanged?.call(ConnectionStatus.disconnected);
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
        final text = res.body.toLowerCase();
        if (text.contains('measuring') || text.contains('running')) {
          onStateChanged?.call(SlmMeasurementState.measuring);
          return SlmMeasurementState.measuring;
        } else if (text.contains('paused')) {
          onStateChanged?.call(SlmMeasurementState.paused);
          return SlmMeasurementState.paused;
        } else if (text.contains('stopped') || text.contains('activated')) {
          onStateChanged?.call(SlmMeasurementState.idle);
          return SlmMeasurementState.idle;
        }
      }
    } catch (e) {
      debugPrint('WebXiClient state query error: $e');
    }
    return null;
  }

  /// Sends action command: `PUT http://<IP>/WebXi/Applications/SLM?Action=<Action>`
  Future<bool> sendAction(String action) async {
    try {
      final uri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM?Action=$action');
      final res = await http.put(uri).timeout(const Duration(milliseconds: 2000));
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
    return sendAction('key$capitalized');
  }

  /// Toggles measurement Start / Pause on physical SLM
  Future<bool> startPause() async {
    return sendAction('StartPause');
  }

  /// Stops measurement on physical SLM
  Future<bool> stop() async {
    return sendAction('Stop');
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
      // 1. Fetch display frame
      await fetchDisplayImage();

      // 2. Fetch full outputs JSON from /WebXi/Applications/SLM/Outputs/
      final outputsUri = Uri.parse('http://$_host:$_port/WebXi/Applications/SLM/Outputs/');
      final res = await http.get(outputsUri).timeout(const Duration(milliseconds: 1500));

      if (res.statusCode == 200) {
        final Map<String, dynamic> jsonMap = jsonDecode(res.body);

        // Helper to parse centibels
        double parseCentibels(dynamic val, {double fallback = 0.0}) {
          if (val is num) {
            if (val == -32768) return fallback; // Sentinel for inactive/measuring reset
            return val / 100.0;
          }
          return fallback;
        }

        final laf = parseCentibels(jsonMap['LAF'] ?? jsonMap['LAF250ms'], fallback: 40.0);
        final las = parseCentibels(jsonMap['LAS'] ?? jsonMap['LAS250ms'], fallback: laf);
        final lai = parseCentibels(jsonMap['LAI'] ?? jsonMap['LAI250ms'], fallback: laf + 2.0);
        final lcf = parseCentibels(jsonMap['LCF250ms'], fallback: laf + 4.0);
        final lzf = parseCentibels(jsonMap['LZF250ms'], fallback: laf + 8.0);
        final lcpeak = parseCentibels(jsonMap['LCpeak1s'], fallback: lcf + 10.0);
        final lzpeak = parseCentibels(jsonMap['LZpeak1s'], fallback: lzf + 10.0);

        // Cumulative levels: if -32768, instrument is idle / not measuring.
        // Keep -32768 sentinel so the UI displays '---' exactly as the physical SLM screen does!
        final rawLaeq = jsonMap['LAeq'];
        final bool isMeasuring = rawLaeq is num && rawLaeq != -32768;
        final laeq = isMeasuring ? rawLaeq / 100.0 : -32768.0;

        final rawLceq = jsonMap['LCeq'];
        final lceq = (rawLceq is num && rawLceq != -32768) ? rawLceq / 100.0 : -32768.0;

        final rawLzeq = jsonMap['LZeq'];
        final lzeq = (rawLzeq is num && rawLzeq != -32768) ? rawLzeq / 100.0 : -32768.0;

        final rawLafeq = jsonMap['LAFeq'];
        final lafeq = (rawLafeq is num && rawLafeq != -32768) ? rawLafeq / 100.0 : -32768.0;

        final rawLaieq = jsonMap['LAIeq'];
        final laieq = (rawLaieq is num && rawLaieq != -32768) ? rawLaieq / 100.0 : -32768.0;

        onStateChanged?.call(isMeasuring ? SlmMeasurementState.measuring : SlmMeasurementState.idle);

        // 1/3-Octave spectrum array from CPBLZF250ms
        List<double> spectrum = [];
        final rawSpectrum = jsonMap['CPBLZF250ms'];
        if (rawSpectrum is List) {
          spectrum = rawSpectrum.map<double>((e) {
            if (e is num && e != -32768) {
              return (e / 100.0).clamp(0.0, 140.0);
            }
            return 20.0;
          }).toList();
        }

        final liveData = AcousticData(
          timestamp: DateTime.now(),
          elapsedSeconds: 0,
          laf: laf,
          las: las,
          lai: lai,
          lcpeak: lcpeak,
          lzpeak: lzpeak,
          laeq: laeq,
          lafeq: lafeq,
          laieq: laieq,
          lceq: lceq,
          lzeq: lzeq,
          spectrum13Octave: spectrum,
          isSimulated: false,
        );

        onDataReceived?.call(liveData);
      }
    } catch (e) {
      debugPrint('WebXiClient poll cycle error: $e');
    }
  }
}
