import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// Saved Wi-Fi Network Profile
class SavedWifiNetwork {
  final String ssid;
  final String password;
  final DateTime lastUsed;

  const SavedWifiNetwork({
    required this.ssid,
    required this.password,
    required this.lastUsed,
  });

  Map<String, dynamic> toJson() => {
        'ssid': ssid,
        'password': password,
        'lastUsed': lastUsed.toIso8601String(),
      };

  factory SavedWifiNetwork.fromJson(Map<String, dynamic> json) => SavedWifiNetwork(
        ssid: json['ssid'] as String? ?? '',
        password: json['password'] as String? ?? '',
        lastUsed: DateTime.tryParse(json['lastUsed'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Service for provisioning Wi-Fi network credentials to physical SLM
/// over Web-XI (HTTP) or Bluetooth Low Energy (BLE), and managing saved SSIDs.
class WifiProvisioningService extends ChangeNotifier {
  static final WifiProvisioningService instance = WifiProvisioningService._internal();
  WifiProvisioningService._internal() {
    loadSavedNetworks();
  }

  static const String _storageKey = 'hbkg_saved_wifi_networks';
  List<SavedWifiNetwork> _savedNetworks = [];
  bool _isProvisioning = false;
  String? _statusMessage;

  List<SavedWifiNetwork> get savedNetworks => List.unmodifiable(_savedNetworks);
  bool get isProvisioning => _isProvisioning;
  String? get statusMessage => _statusMessage;

  /// Load all saved Wi-Fi networks from persistent storage
  Future<void> loadSavedNetworks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
        _savedNetworks = list
            .map((item) => SavedWifiNetwork.fromJson(item as Map<String, dynamic>))
            .where((n) => n.ssid.isNotEmpty)
            .toList();
        _savedNetworks.sort((a, b) => b.lastUsed.compareTo(a.lastUsed));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading saved Wi-Fi networks: $e');
    }
  }

  /// Save or update a Wi-Fi network in persistent storage
  Future<void> saveNetwork(String ssid, String password) async {
    if (ssid.trim().isEmpty) return;
    final trimmedSsid = ssid.trim();
    _savedNetworks.removeWhere((n) => n.ssid == trimmedSsid);
    _savedNetworks.insert(
      0,
      SavedWifiNetwork(
        ssid: trimmedSsid,
        password: password,
        lastUsed: DateTime.now(),
      ),
    );
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(_savedNetworks.map((n) => n.toJson()).toList());
      await prefs.setString(_storageKey, jsonStr);
    } catch (e) {
      debugPrint('Error saving Wi-Fi network: $e');
    }
  }

  /// Remove a Wi-Fi network from persistent storage
  Future<void> deleteNetwork(String ssid) async {
    _savedNetworks.removeWhere((n) => n.ssid == ssid);
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(_savedNetworks.map((n) => n.toJson()).toList());
      await prefs.setString(_storageKey, jsonStr);
    } catch (e) {
      debugPrint('Error deleting Wi-Fi network: $e');
    }
  }

  /// Send Wi-Fi credentials to SLM via Web-XI HTTP PUT /WebXi/Applications/SLM/Setup
  Future<bool> provisionSlmOverWebXi({
    required String host,
    int port = 80,
    required String ssid,
    required String password,
  }) async {
    _isProvisioning = true;
    _statusMessage = 'Sending Wi-Fi credentials to SLM at $host...';
    notifyListeners();

    try {
      final uri = Uri.parse('http://$host:$port/WebXi/Applications/SLM/Setup');
      final payload = jsonEncode({
        'NetworkWifiName': ssid,
        'NetworkPassword': password,
        'NetworkWifiMode': 1, // 1 = Client Mode (Connect to external Wi-Fi router / hotspot)
      });

      final response = await http
          .put(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: payload,
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _statusMessage = 'Success: SLM configured to connect to Wi-Fi "$ssid".';
        await saveNetwork(ssid, password);
        _isProvisioning = false;
        notifyListeners();
        return true;
      } else {
        _statusMessage = 'SLM rejected Wi-Fi setup (HTTP ${response.statusCode}).';
        _isProvisioning = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _statusMessage = 'Wi-Fi provisioning error: $e';
      _isProvisioning = false;
      notifyListeners();
      return false;
    }
  }

  /// Send Wi-Fi credentials to SLM over Bluetooth Low Energy GATT characteristic
  Future<bool> provisionSlmOverBle({
    required BluetoothDevice device,
    required String ssid,
    required String password,
  }) async {
    _isProvisioning = true;
    _statusMessage = 'Provisioning Wi-Fi to ${device.platformName} via BLE...';
    notifyListeners();

    try {
      final services = await device.discoverServices();
      for (final s in services) {
        for (final c in s.characteristics) {
          if (c.properties.write || c.properties.writeWithoutResponse) {
            final payload = jsonEncode({
              'NetworkWifiName': ssid,
              'NetworkPassword': password,
              'NetworkWifiMode': 1,
            });
            await c.write(utf8.encode(payload), withoutResponse: c.properties.writeWithoutResponse);
            _statusMessage = 'Success: Wi-Fi credentials sent to SLM over BLE.';
            await saveNetwork(ssid, password);
            _isProvisioning = false;
            notifyListeners();
            return true;
          }
        }
      }
      _statusMessage = 'No writable BLE provisioning service found on SLM.';
      _isProvisioning = false;
      notifyListeners();
      return false;
    } catch (e) {
      _statusMessage = 'BLE Wi-Fi provisioning error: $e';
      _isProvisioning = false;
      notifyListeners();
      return false;
    }
  }
}
