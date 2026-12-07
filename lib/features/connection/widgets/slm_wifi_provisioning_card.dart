import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/services/ble_service.dart';
import '../../../core/services/wifi_provisioning_service.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';

class SlmWifiProvisioningCard extends StatefulWidget {
  final bool isCompact;

  const SlmWifiProvisioningCard({super.key, this.isCompact = false});

  @override
  State<SlmWifiProvisioningCard> createState() => _SlmWifiProvisioningCardState();
}

class _SlmWifiProvisioningCardState extends State<SlmWifiProvisioningCard> {
  final TextEditingController _ssidController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final WifiProvisioningService _wifiService = WifiProvisioningService.instance;
  final BleService _bleService = BleService.instance;

  bool _obscurePassword = true;
  bool _rememberNetwork = true;

  @override
  void initState() {
    super.initState();
    _wifiService.addListener(_onServiceChanged);
    if (_wifiService.savedNetworks.isNotEmpty) {
      _ssidController.text = _wifiService.savedNetworks.first.ssid;
      _passwordController.text = _wifiService.savedNetworks.first.password;
    }
  }

  @override
  void dispose() {
    _wifiService.removeListener(_onServiceChanged);
    _ssidController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _provisionWifi(AppState appState) async {
    final ssid = _ssidController.text.trim();
    final password = _passwordController.text;

    if (ssid.isEmpty) {
      StorageService.showNotification(
        context,
        'Please enter a Wi-Fi SSID name.',
        color: HbkgColors.amberWarning,
      );
      return;
    }

    bool success = false;

    // Mode 1: Connected via BLE
    if (_bleService.isConnected) {
      success = await _wifiService.provisionSlmOverBle(
        device: _bleService.connectedDevice!,
        ssid: ssid,
        password: password,
      );
    }
    // Mode 2: Connected via Web-XI HTTP (USB-C Ethernet / existing LAN)
    else if (appState.isConnected) {
      success = await _wifiService.provisionSlmOverWebXi(
        host: appState.deviceInfo.ipAddress,
        port: 80,
        ssid: ssid,
        password: password,
      );
    } else {
      StorageService.showNotification(
        context,
        'Connect to SLM via BLE or Web-XI first before sending Wi-Fi configuration.',
        color: HbkgColors.amberWarning,
      );
      return;
    }

    if (_rememberNetwork) {
      await _wifiService.saveNetwork(ssid, password);
    }

    if (mounted) {
      StorageService.showNotification(
        context,
        success
            ? 'SLM configured to connect to Wi-Fi "$ssid".'
            : (_wifiService.statusMessage ?? 'Failed to provision Wi-Fi.'),
        color: success ? HbkgColors.greenDark : HbkgColors.amberWarning,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
        final appState = context.watch<AppState>();
    final isProvisioning = _wifiService.isProvisioning;
    final canProvision = appState.isConnected || _bleService.isConnected;
    final savedNetworks = _wifiService.savedNetworks;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(widget.isCompact ? 12.0 : 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: HbkgColors.greenLive.withValues(alpha: 0.15),
                  child: const Icon(Icons.wifi, size: 18, color: HbkgColors.greenLive),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SLM Wi-Fi Provisioning & Network Setup',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Send Wi-Fi SSID & Password credentials to SLM over BLE or Web-XI.',
                        style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Saved Networks Quick Chips
            if (savedNetworks.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Saved Networks:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ...savedNetworks.map((net) {
                    final isSelected = _ssidController.text == net.ssid;
                    return ChoiceChip(
                      label: Text(net.ssid, style: const TextStyle(fontSize: 11)),
                      selected: isSelected,
                      visualDensity: VisualDensity.compact,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _ssidController.text = net.ssid;
                            _passwordController.text = net.password;
                          });
                        }
                      },
                    );
                  }),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // SSID Input
            TextField(
              controller: _ssidController,
              decoration: const InputDecoration(
                labelText: 'Wi-Fi Network SSID',
                hintText: 'e.g. FieldHotspot, Office_WiFi, or SLM-AP',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.wifi),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),

            // Password Input
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Wi-Fi Password',
                hintText: 'WPA2 / WPA3 Pre-Shared Key',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.password),
                isDense: true,
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, size: 18),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Options & Provisioning Action
            Row(
              children: [
                Checkbox(
                  value: _rememberNetwork,
                  onChanged: (val) => setState(() => _rememberNetwork = val ?? true),
                ),
                const Expanded(
                  child: Text('Remember network for future field sessions', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: HbkgColors.greenDark,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                icon: isProvisioning
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send, size: 16),
                label: Text(
                  isProvisioning ? 'Sending...' : 'Send Wi-Fi Setup to SLM',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                onPressed: (!canProvision || isProvisioning) ? null : () => _provisionWifi(appState),
              ),
            ),

            if (!canProvision) ...[
              const SizedBox(height: 6),
              const Text(
                'Note: Link SLM via BLE (above) or Web-XI IP connection to provision Wi-Fi credentials.',
                style: TextStyle(fontSize: 11, color: HbkgColors.amberWarning, fontStyle: FontStyle.italic),
              ),
            ],

            if (_wifiService.statusMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _wifiService.statusMessage!,
                style: const TextStyle(fontSize: 11, color: HbkgColors.blueSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
