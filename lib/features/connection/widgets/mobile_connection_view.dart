import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/constants/app_constants.dart';
import '../../../theme/hbkg_style.dart';
import 'ble_connection_card.dart';
import 'slm_wifi_provisioning_card.dart';

/// Touch-optimized Mobile Connection and Field Discovery View
/// Designed for field acousticians using Android & iOS phones/tablets.
/// Features 1-tap Instrument Wi-Fi AP Mode (192.168.1.1),
/// Mobile Hotspot / Subnet LAN mode, live ping latency telemetry,
/// and SLM hardware identification & clock synchronization.
class MobileConnectionView extends StatefulWidget {
  const MobileConnectionView({super.key});

  @override
  State<MobileConnectionView> createState() => _MobileConnectionViewState();
}

class _MobileConnectionViewState extends State<MobileConnectionView> {
  final TextEditingController _ipController =
      TextEditingController(text: AppConstants.defaultApModeIp);

  int _selectedModeIndex = 0; // 0: Direct Instrument AP Mode, 1: Mobile Hotspot & Local LAN
  bool _isConnecting = false;
  bool _isDiscovering = false;
  bool _isPinging = false;
  String? _statusMessage;
  bool _lastAttemptSuccess = false;

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Hero Connection Status & Telemetry Card (Offline/Online status in top)
            _buildHeroStatusCard(context, appState),

            const SizedBox(height: 14),

            // 2. Field Connection Mode Selector (Direct AP vs Mobile Hotspot / Field Router / LAN)
            _buildModeSelector(context),

            const SizedBox(height: 14),

            // 3. Subnet Probe & Discovery Card (Scan Subnet button from desktop view)
            _buildSubnetProbeCard(context, appState),

            const SizedBox(height: 14),

            // 4. Dynamic Mode Guidance Card
            if (_selectedModeIndex == 0)
              _buildApModeGuidanceCard(context, appState)
            else
              _buildHotspotLanGuidanceCard(context, appState),

            const SizedBox(height: 14),

            // 5. Touch-Friendly Manual IP & Connect Section
            _buildManualConnectCard(context, appState),

            const SizedBox(height: 14),

            // 5B. Bluetooth LE Discovery & Device Connection
            const BleConnectionCard(isCompact: true),

            const SizedBox(height: 14),

            // 5C. SLM Wi-Fi Provisioning & Network Setup
            const SlmWifiProvisioningCard(isCompact: true),

            const SizedBox(height: 14),

            // 6. Hardware RTC Clock Synchronization Card
            _buildClockSyncCard(context, appState),

            const SizedBox(height: 14),

            // 7. Open API & Web-XI Protocol Reference (Desktop parity at bottom of tab)
            _buildWebXiReferenceCard(context),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // SECTION 2B: SUBNET PROBE & DISCOVERY CARD
  // ==========================================
  Widget _buildSubnetProbeCard(BuildContext context, AppState appState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: accent.withValues(alpha: 0.15),
                  child: Icon(Icons.radar, color: accent, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Subnet Probe & Discovery',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Probes local subnet (192.168.137.x USB-C / Wi-Fi) for Web-XI port 80 handshake.',
                        style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 42,
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: _isDiscovering
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search, size: 18),
                label: Text(
                  _isDiscovering ? 'Scanning Subnet...' : 'Scan Subnet',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                onPressed: _isDiscovering ? null : () => _runDiscovery(appState),
              ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Icon(
                      _lastAttemptSuccess ? Icons.check_circle_outline : Icons.info_outline,
                      size: 14,
                      color: _lastAttemptSuccess ? Colors.greenAccent : Colors.amberAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _statusMessage!,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // SECTION 7: OPEN API & WEB-XI REFERENCE CARD
  // ==========================================
  Widget _buildWebXiReferenceCard(BuildContext context) {
    return Card(
      elevation: 1,
      child: ExpansionTile(
        initiallyExpanded: false,
        leading: const Icon(Icons.help_outline, color: HbkgColors.greenLive),
        title: const Text(
          'Open API & Web-XI Reference',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        subtitle: Text(
          'Web-XI REST endpoints, URLs, and hardware port reference',
          style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        children: const [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '1. Web-XI Protocol Endpoints:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: HbkgColors.greenLive),
              ),
              SizedBox(height: 4),
              Text(
                '• Root Handshake: http://<IP>/ (returns device info and XML descriptors)\n'
                '• Display Bitmap Stream: http://<IP>/display or /display/ (raw live PNG stream)\n'
                '• Measurement State: http://<IP>/webxi/Applications/SLM/State\n'
                '• Start/Pause Action: PUT http://<IP>/WebXi/Applications/SLM?Action=StartPause\n'
                '• Acoustic Output Metrics: http://<IP>/webxi/applications/SLM/Outputs/<Parameter>\n'
                '  (Values are in centibels: raw integer / 100.0 = dB)',
                style: TextStyle(fontSize: 11, height: 1.45),
              ),
              SizedBox(height: 10),
              Text(
                '2. Physical Connections:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: HbkgColors.greenLive),
              ),
              SizedBox(height: 4),
              Text(
                '• USB-C Ethernet (RNDIS): Virtual adapter typically at 192.168.137.178 or .214.\n'
                '• Direct AP Mode: Connect to instrument Wi-Fi (default gateway 192.168.1.1).\n'
                '• Infrastructure Wi-Fi / Hotspot: Connect phone and SLM to same Wi-Fi subnet.',
                style: TextStyle(fontSize: 11, height: 1.4),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SECTION 1: HERO STATUS & TELEMETRY CARD
  // ==========================================
  Widget _buildHeroStatusCard(BuildContext context, AppState appState) {
    final isConnected = appState.isConnected;
    final isDemo = appState.isDemo;
    final isAp = isConnected && appState.deviceInfo.ipAddress.trim() == '192.168.1.1';
    final ping = appState.pingMs;

    Color statusColor;
    IconData statusIcon;
    String statusTitle;
    String statusSubtitle;

    if (isConnected) {
      statusColor = HbkgColors.greenLive;
      statusIcon = Icons.wifi;
      statusTitle = 'Connected: ${appState.deviceInfo.model}';
      statusSubtitle =
          'http://${appState.deviceInfo.ipAddress}:80 • SN: ${appState.deviceInfo.serialNumber} • FW: ${appState.deviceInfo.firmwareVersion}';
    } else if (isDemo) {
      statusColor = HbkgColors.amberWarning;
      statusIcon = Icons.science_outlined;
      statusTitle = 'Simulated Demo Mode Active';
      statusSubtitle = 'Virtual HBK 2255 simulated acoustic environment (Local 127.0.0.1)';
    } else {
      statusColor = Colors.grey.shade600;
      statusIcon = Icons.wifi_off_outlined;
      statusTitle = 'Offline (No Instrument Connected)';
      statusSubtitle = 'Connect to instrument AP Wi-Fi or local network below';
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isConnected
              ? HbkgColors.greenLive.withValues(alpha: 0.4)
              : (isDemo ? HbkgColors.amberWarning.withValues(alpha: 0.3) : Colors.transparent),
          width: 1.2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: statusColor.withValues(alpha: 0.15),
                  child: Icon(statusIcon, color: statusColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        statusTitle,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        statusSubtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: HbkgColors.adaptiveTextSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Telemetry Badges Row
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                // Status Pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isConnected ? 'LIVE' : (isDemo ? 'DEMO' : 'OFFLINE'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),

                // AP Mode / LAN Mode Tag
                if (isConnected)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isAp
                          ? HbkgColors.blueSecondary.withValues(alpha: 0.15)
                          : Colors.purple.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isAp
                            ? HbkgColors.blueSecondary.withValues(alpha: 0.4)
                            : Colors.purple.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isAp ? Icons.wifi_tethering : Icons.router,
                          size: 13,
                          color: isAp ? HbkgColors.blueSecondary : Colors.purpleAccent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isAp ? 'AP Mode (Direct)' : 'Network LAN',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isAp ? HbkgColors.blueSecondary : Colors.purpleAccent,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Live Round-Trip Ping Latency Chip (<50ms Green, 50-150ms Yellow, >150ms Red)
                if (isConnected || isDemo)
                  InkWell(
                    onTap: _isPinging ? null : () => _runPingTest(appState),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getPingColor(ping).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: _getPingColor(ping).withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.speed, size: 13, color: _getPingColor(ping)),
                          const SizedBox(width: 4),
                          Text(
                            ping != null ? '${ping}ms Latency' : 'Ping SLM',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: _getPingColor(ping),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Battery / Power info
                if (isConnected)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          appState.deviceInfo.isExternalPower
                              ? Icons.power
                              : Icons.battery_charging_full,
                          size: 13,
                          color: HbkgColors.greenLive,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${appState.deviceInfo.batteryPercent}% Power',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),

            // Action Buttons Bar
            Row(
              children: [
                if (isConnected) ...[
                  // Identify Instrument (Flashing Front LED)
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        visualDensity: VisualDensity.compact,
                        side: const BorderSide(color: HbkgColors.greenLive),
                      ),
                      icon: const Icon(Icons.highlight_outlined, size: 16, color: HbkgColors.greenLive),
                      label: const Text(
                        'Identify (LED)',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: HbkgColors.greenLive),
                      ),
                      onPressed: () => _identifyDevice(context, appState),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Diagnostics Modal Sheet
                  IconButton.filledTonal(
                    icon: const Icon(Icons.analytics_outlined, size: 18),
                    tooltip: 'Connection Diagnostics',
                    onPressed: () => _showDiagnosticsBottomSheet(context, appState),
                  ),
                  const SizedBox(width: 8),

                  // Disconnect
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.link_off, size: 16),
                    label: const Text('Disconnect', style: TextStyle(fontSize: 12)),
                    onPressed: () {
                      appState.disconnectFromSlm();
                      setState(() {
                        _statusMessage = 'Disconnected from instrument.';
                        _lastAttemptSuccess = true;
                      });
                    },
                  ),
                ] else if (isDemo) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.analytics_outlined, size: 16),
                      label: const Text('Diagnostics', style: TextStyle(fontSize: 12)),
                      onPressed: () => _showDiagnosticsBottomSheet(context, appState),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Exit Demo', style: TextStyle(fontSize: 12)),
                    onPressed: () {
                      appState.deactivateDemoMode();
                      setState(() {
                        _statusMessage = 'Exited Demo mode.';
                        _lastAttemptSuccess = true;
                      });
                    },
                  ),
                ] else ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        side: BorderSide(color: HbkgColors.amberWarning.withValues(alpha: 0.5)),
                      ),
                      icon: const Icon(Icons.science_outlined, size: 16, color: HbkgColors.amberWarning),
                      label: const Text(
                        'Launch Simulated Demo Studio',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: HbkgColors.amberWarning),
                      ),
                      onPressed: () {
                        appState.activateDemoMode();
                        setState(() {
                          _statusMessage = 'Switched to local simulated Demo mode.';
                          _lastAttemptSuccess = true;
                        });
                      },
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // SECTION 2: CONNECTION MODE SELECTOR
  // ==========================================
  Widget _buildModeSelector(BuildContext context) {
    return SegmentedButton<int>(
      segments: const [
        ButtonSegment<int>(
          value: 0,
          icon: Icon(Icons.wifi_tethering, size: 18),
          label: Text('Instrument AP Mode', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ),
        ButtonSegment<int>(
          value: 1,
          icon: Icon(Icons.router_outlined, size: 18),
          label: Text('Hotspot / LAN (Wi-Fi)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ),
      ],
      selected: {_selectedModeIndex},
      onSelectionChanged: (Set<int> newSelection) {
        setState(() {
          _selectedModeIndex = newSelection.first;
          if (_selectedModeIndex == 0) {
            _ipController.text = AppConstants.defaultApModeIp;
          } else {
            _ipController.text = AppConstants.defaultHintIp;
          }
        });
      },
    );
  }

  // ==========================================
  // SECTION 3A: INSTRUMENT AP MODE GUIDANCE
  // ==========================================
  Widget _buildApModeGuidanceCard(BuildContext context, AppState appState) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.wifi_tethering, color: HbkgColors.blueSecondary, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Direct Instrument Wi-Fi Access Point',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    '192.168.1.1',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: HbkgColors.blueSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Field standard: HBK 2255 and B&K 2245 broadcast their own standalone Wi-Fi network. No router, mobile data, or external internet required.',
              style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
            ),
            const SizedBox(height: 12),

            // Step-by-step guidance cards
            _buildStepTile(
              step: '1',
              title: 'Enable Instrument AP',
              description: 'On the SLM, open Menu → System Settings → Connectivity → Wi-Fi: Access Point.',
            ),
            const SizedBox(height: 8),
            _buildStepTile(
              step: '2',
              title: 'Connect Mobile Wi-Fi',
              description:
                  'On this phone, open Wi-Fi settings and select "HBK 2255 [Serial]" or "BK 2245 [Serial]". Enter the default password from instrument screen/label.',
            ),
            const SizedBox(height: 8),
            _buildStepTile(
              step: '3',
              title: 'Tap to Connect',
              description:
                  'Instrument gateway defaults to 192.168.1.1. Tap the green 1-tap connect button below.',
            ),
            const SizedBox(height: 12),

            // 1-Tap Connect to AP Button
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: HbkgColors.greenDark,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: _isConnecting && _ipController.text.trim() == AppConstants.defaultApModeIp
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.link, size: 18),
                label: const Text(
                  'Connect to AP (192.168.1.1)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                onPressed: _isConnecting
                    ? null
                    : () {
                        _ipController.text = AppConstants.defaultApModeIp;
                        _connectToDevice(appState);
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // SECTION 3B: HOTSPOT / FIELD LAN GUIDANCE
  // ==========================================
  Widget _buildHotspotLanGuidanceCard(BuildContext context, AppState appState) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.router_outlined, color: Colors.purpleAccent, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Mobile Hotspot & Local Subnet LAN',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: _isDiscovering
                      ? const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search, size: 14),
                  label: Text(_isDiscovering ? 'Scanning...' : 'Scan Subnet', style: const TextStyle(fontSize: 11)),
                  onPressed: _isDiscovering ? null : () => _runDiscovery(appState),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'HBKG can connect to your sound level meter via 3 supported Wi-Fi options:\n'
              '• SLM Wi-Fi Hotspot (AP Mode): Connect phone directly to SLM Access Point (192.168.1.1).\n'
              '• Phone Wi-Fi Hotspot: Connect SLM to phone\'s Personal Hotspot (192.168.137.x).\n'
              '• Shared Wi-Fi Network / Field Router: Connect both phone and SLM to an external Wi-Fi router or switch.',
              style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context), height: 1.35),
            ),
            const SizedBox(height: 12),

            _buildStepTile(
              step: '1',
              title: 'Start Hotspot or Join LAN',
              description: 'Turn on Personal Hotspot on your mobile device, or connect to site Wi-Fi.',
            ),
            const SizedBox(height: 8),
            _buildStepTile(
              step: '2',
              title: 'Set SLM to Wi-Fi Client',
              description: 'On instrument, navigate to Menu → System Settings → Connectivity → Wi-Fi: Client, and join your hotspot SSID.',
            ),
            const SizedBox(height: 8),
            _buildStepTile(
              step: '3',
              title: 'Check IP or Probe Subnet',
              description: 'Read the assigned IP address on instrument screen, or tap "Scan Subnet" above to automatically discover it.',
            ),
            const SizedBox(height: 12),

            // Quick Hotspot / LAN Preset Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: _isConnecting
                        ? null
                        : () {
                            _ipController.text = AppConstants.defaultHintIp;
                            _connectToDevice(appState);
                          },
                    child: const Text('192.168.137.214 (LAN)', style: TextStyle(fontSize: 11.5)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: _isConnecting
                        ? null
                        : () {
                            _ipController.text = AppConstants.defaultUsbIp;
                            _connectToDevice(appState);
                          },
                    child: const Text('192.168.137.178 (USB)', style: TextStyle(fontSize: 11.5)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepTile({
    required String step,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? Colors.white.withValues(alpha: 0.03)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white12
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
            child: Text(
              step,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SECTION 4: TOUCH-FRIENDLY MANUAL IP INPUT
  // ==========================================
  Widget _buildManualConnectCard(BuildContext context, AppState appState) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Manual IP / Hostname Connection',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              'Enter instrument IPv4 or mDNS address (e.g. 192.168.1.1 or BK2245-100868.local).',
              style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
            ),
            const SizedBox(height: 12),

            // Large Touch-friendly TextField
            TextField(
              controller: _ipController,
              keyboardType: TextInputType.url,
              autocorrect: false,
              style: const TextStyle(fontSize: 14, fontFamily: 'monospace'),
              decoration: InputDecoration(
                labelText: 'SLM IP Address or Hostname',
                hintText: '192.168.1.1',
                prefixIcon: const Icon(Icons.lan_outlined),
                suffixIcon: _ipController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          setState(() {
                            _ipController.clear();
                          });
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _connectToDevice(appState),
            ),

            const SizedBox(height: 10),

            // Quick Preset ActionChips
            const Text(
              'Quick Presets:',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.wifi_tethering, size: 14),
                  label: const Text('192.168.1.1 (AP)', style: TextStyle(fontSize: 11)),
                  onPressed: () {
                    _ipController.text = AppConstants.defaultApModeIp;
                    _connectToDevice(appState);
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.router, size: 14),
                  label: const Text('192.168.137.214 (LAN)', style: TextStyle(fontSize: 11)),
                  onPressed: () {
                    _ipController.text = AppConstants.defaultHintIp;
                    _connectToDevice(appState);
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.usb, size: 14),
                  label: const Text('192.168.137.178 (USB)', style: TextStyle(fontSize: 11)),
                  onPressed: () {
                    _ipController.text = AppConstants.defaultUsbIp;
                    _connectToDevice(appState);
                  },
                ),
                for (final ip in appState.recentIps)
                  if (ip != AppConstants.defaultApModeIp &&
                      ip != AppConstants.defaultHintIp &&
                      ip != AppConstants.defaultUsbIp)
                    ActionChip(
                      avatar: const Icon(Icons.history, size: 14),
                      label: Text(ip, style: const TextStyle(fontSize: 11)),
                      onPressed: () {
                        _ipController.text = ip;
                        _connectToDevice(appState);
                      },
                    ),
              ],
            ),

            const SizedBox(height: 14),

            // Primary Connect Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: HbkgColors.greenDark,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: _isConnecting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.link, size: 20),
                label: Text(
                  _isConnecting ? 'Connecting to SLM...' : 'Connect to SLM',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                onPressed: _isConnecting ? null : () => _connectToDevice(appState),
              ),
            ),

            // Status / Error Banner
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _lastAttemptSuccess
                      ? HbkgColors.greenLive.withValues(alpha: 0.1)
                      : HbkgColors.amberWarning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: _lastAttemptSuccess ? HbkgColors.greenLive : HbkgColors.amberWarning,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _lastAttemptSuccess ? Icons.check_circle : Icons.warning_amber_rounded,
                      size: 18,
                      color: _lastAttemptSuccess ? HbkgColors.greenLive : HbkgColors.amberWarning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _statusMessage!,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: _lastAttemptSuccess
                              ? HbkgColors.adaptiveTextPrimary(context)
                              : HbkgColors.amberWarning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // SECTION 5: CLOCK SYNCHRONIZATION CARD
  // ==========================================
  Widget _buildClockSyncCard(BuildContext context, AppState appState) {
    final slmTimeStr = appState.isConnected
        ? (appState.webXiClient.estimatedSlmTime?.toLocal().toString().split('.').first ??
            'Querying...')
        : (appState.isDemo
            ? '${DateTime.now().toString().split('.').first} (Demo)'
            : '--- (Offline)');

    final drift = appState.isConnected && appState.webXiClient.slmClockOffset != null
        ? (appState.webXiClient.slmClockOffset!.inMilliseconds / 1000.0)
        : 0.0;

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.schedule_outlined, color: HbkgColors.greenLive, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Hardware RTC Clock & Time Sync',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  icon: const Icon(Icons.sync, size: 14),
                  label: const Text('Sync Clock', style: TextStyle(fontSize: 11)),
                  onPressed: appState.isConnected ? () => _syncClockNow(context, appState) : null,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Synchronizes SLM hardware RTC with mobile host time via Web-XI Open API (PUT /WebXi/Applications/SLM?Action=DateTime).',
              style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
            ),
            const SizedBox(height: 12),

            // Time Readouts Grid
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.03)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white12
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('SLM RTC Clock', style: TextStyle(fontSize: 10, color: Colors.grey)),
                        const SizedBox(height: 2),
                        Text(
                          slmTimeStr,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.03)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white12
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Measured Drift', style: TextStyle(fontSize: 10, color: Colors.grey)),
                        const SizedBox(height: 2),
                        Text(
                          '${drift >= 0 ? '+' : ''}${drift.toStringAsFixed(2)}s',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            color: drift.abs() > 2.0
                                ? HbkgColors.amberWarning
                                : HbkgColors.greenLive,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            SwitchListTile.adaptive(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Auto Time Sync on Connect',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
              subtitle: Text(
                appState.autoTimeSync
                    ? 'Enabled: Automatically sets SLM hardware clock to phone time upon connection.'
                    : 'Disabled (Default): Instrument hardware clock operates independently.',
                style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
              ),
              value: appState.autoTimeSync,
              onChanged: (val) => appState.setAutoTimeSync(val),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // HELPER ACTIONS & METHODS
  // ==========================================
  Color _getPingColor(int? ping) {
    if (ping == null) return Colors.grey;
    if (ping < 50) return HbkgColors.greenLive;
    if (ping < 150) return HbkgColors.amberWarning;
    return Colors.redAccent;
  }

  Future<void> _runPingTest(AppState appState) async {
    setState(() => _isPinging = true);
    final ms = await appState.pingSlm();
    if (mounted) {
      setState(() => _isPinging = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ms != null ? 'SLM Round-Trip Latency: ${ms}ms' : 'Ping timeout / unreachable.'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _identifyDevice(BuildContext context, AppState appState) async {
    final ok = await appState.identifyDevice();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.highlight, color: HbkgColors.greenLive, size: 20),
              const SizedBox(width: 8),
              Text(ok ? 'Instrument LED flashing (Identify command sent)' : 'Identify command failed'),
            ],
          ),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _syncClockNow(BuildContext context, AppState appState) async {
    final ok = await appState.syncTimeWithSlm(isAuto: false);
    if (context.mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.amberAccent),
              SizedBox(width: 8),
              Text('Clock Sync Notification', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ok
                    ? 'Dispatched DateTime command (PUT /WebXi/Applications/SLM?Action=DateTime) to SLM successfully (HTTP 200).'
                    : 'Web-XI DateTime synchronization request failed.',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                ),
                child: const Text(
                  'Note: The physical SLM typically uses an internal ClockSource (e.g. ClockSource 6, NTP/Network/GPS sync). Because the instrument hardware clock source may lock the RTC, this sync command may not change the actual time displayed on the SLM screen.',
                  style: TextStyle(fontSize: 11.5, color: Colors.amber),
                ),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _connectToDevice(AppState appState) async {
    final ip = _ipController.text.trim();
    if (ip.isEmpty) return;

    setState(() {
      _isConnecting = true;
      _statusMessage = 'Connecting to http://$ip:80/ ...';
    });

    final success = await appState.connectToSlm(ip);

    if (mounted) {
      setState(() {
        _isConnecting = false;
        _lastAttemptSuccess = success;
        if (success) {
          _statusMessage =
              'Connected successfully to ${appState.deviceInfo.model} (SN: ${appState.deviceInfo.serialNumber}) at $ip.';
        } else {
          _statusMessage =
              'Could not connect to $ip. Please verify the device is powered on, connected to the same network or instrument AP, and Web-XI Open Interface is enabled.';
        }
      });
    }
  }

  Future<void> _runDiscovery(AppState appState) async {
    setState(() {
      _isDiscovering = true;
      _statusMessage = 'Probing local subnets and ARP cache for authentic Web-XI SLM...';
    });

    final Set<String> candidates = {};

    // 1. Current entry
    final currentIp = _ipController.text.trim();
    if (currentIp.isNotEmpty) candidates.add(currentIp);

    // 2. High-probability default / historical addresses
    candidates.addAll([
      AppConstants.defaultApModeIp,
      AppConstants.defaultHintIp,
      AppConstants.defaultUsbIp,
    ]);

    // 3. Scan Windows ARP table if on Windows desktop
    if (Platform.isWindows) {
      try {
        final arpRes = await Process.run('arp', ['-a']);
        if (arpRes.exitCode == 0) {
          final matches = RegExp(r'(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})').allMatches(arpRes.stdout.toString());
          for (final m in matches) {
            final ip = m.group(1)!;
            if (!ip.endsWith('.255') && !ip.startsWith('224.') && !ip.startsWith('239.') && ip != '255.255.255.255') {
              candidates.add(ip);
            }
          }
        }
      } catch (_) {}
    }

    // 4. Discover subnets from local IPv4 interfaces
    final List<String> subnetBases = [];
    try {
      final interfaces = await NetworkInterface.list(includeLoopback: false, type: InternetAddressType.IPv4);
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          final parts = addr.address.split('.');
          if (parts.length == 4) {
            final base = '${parts[0]}.${parts[1]}.${parts[2]}.';
            if (!subnetBases.contains(base)) {
              subnetBases.add(base);
            }
          }
        }
      }
    } catch (_) {}

    String? foundIp;

    Future<bool> verifySlm(String ip) async {
      try {
        final socket = await Socket.connect(ip, 80, timeout: const Duration(milliseconds: 250));
        socket.destroy();

        final uri = Uri.parse('http://$ip/WebXi/Applications/SLM/State');
        final res = await http.get(uri).timeout(const Duration(milliseconds: 1000));
        if (res.statusCode == 200) {
          final body = res.body.trim();
          if (body.contains('Activated') ||
              body.contains('Running') ||
              body.contains('Paused') ||
              body.contains('ResultMeasured') ||
              body.contains('WebXi')) {
            return true;
          }
        }
      } catch (_) {}
      return false;
    }

    // Probe candidates
    for (final ip in candidates) {
      if (await verifySlm(ip)) {
        foundIp = ip;
        break;
      }
    }

    // Subnet scan fallback
    if (foundIp == null) {
      for (final base in subnetBases) {
        final List<String> subnetIps = [
          '${base}1',
          '${base}214',
          '${base}178',
          for (int h = 2; h <= 20; h++) '$base$h',
        ];

        for (int i = 0; i < subnetIps.length; i += 10) {
          final batch = subnetIps.skip(i).take(10);
          final results = await Future.wait(batch.map((ip) async {
            final isSlm = await verifySlm(ip);
            return isSlm ? ip : null;
          }));
          for (final r in results) {
            if (r != null) {
              foundIp = r;
              break;
            }
          }
          if (foundIp != null) break;
        }
        if (foundIp != null) break;
      }
    }

    if (mounted) {
      setState(() => _isDiscovering = false);
      if (foundIp != null) {
        _ipController.text = foundIp;
        final success = await appState.connectToSlm(foundIp);
        setState(() {
          _lastAttemptSuccess = success;
          _statusMessage = success
              ? 'Discovered and connected to ${appState.deviceInfo.model} at $foundIp!'
              : 'Discovered B&K instrument at $foundIp.';
        });
      } else {
        setState(() {
          _statusMessage = 'Subnet scan complete: No responsive B&K Web-XI instrument discovered.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Subnet scan complete: No authentic B&K SLM discovered on local subnets.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // ==========================================
  // SECTION 6: DIAGNOSTICS & TELEMETRY SHEET
  // ==========================================
  void _showDiagnosticsBottomSheet(BuildContext context, AppState appState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final ping = appState.pingMs;
        final isConnected = appState.isConnected;
        final isDemo = appState.isDemo;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: ListView(
                controller: scrollController,
                children: [
                  const SizedBox(height: 8),
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade600,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.analytics_outlined, color: HbkgColors.greenLive),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Connection Telemetry & Diagnostics',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const Divider(),

                  // Ping latency assessment
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: _getPingColor(ping).withValues(alpha: 0.15),
                      child: Icon(Icons.speed, color: _getPingColor(ping)),
                    ),
                    title: Text(
                      ping != null ? '${ping}ms Round-Trip Latency' : 'No Active Latency Metric',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    subtitle: Text(
                      ping == null
                          ? 'Offline or latency measurement pending'
                          : (ping < 50
                              ? 'Low Latency (<50ms): Optimal for high-speed live display streaming'
                              : (ping < 150
                                  ? 'Moderate Latency (50-150ms): Acceptable for telemetry'
                                  : 'High Latency (>150ms): Consider moving closer to instrument AP')),
                      style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    trailing: OutlinedButton(
                      style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                      onPressed: () async {
                        await appState.pingSlm();
                        if (context.mounted) {
                          (context as Element).markNeedsBuild();
                        }
                      },
                      child: const Text('Ping Test'),
                    ),
                  ),

                  const SizedBox(height: 8),
                  const Text('Web-XI Protocol Endpoints Status',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),

                  _buildEndpointRow(
                    method: 'GET',
                    endpoint: '/',
                    description: 'Device Discovery & Service XML',
                    status: isConnected || isDemo ? 'Ready (200 OK)' : 'Offline',
                    isActive: isConnected || isDemo,
                  ),
                  _buildEndpointRow(
                    method: 'GET',
                    endpoint: '/display',
                    description: 'Real-Time Screen Dump (~8 FPS)',
                    status: isConnected
                        ? (appState.isScreenSleeping ? 'Screen Sleeping' : 'Active Stream')
                        : (isDemo ? 'Virtual Screen' : 'Offline'),
                    isActive: isConnected || isDemo,
                  ),
                  _buildEndpointRow(
                    method: 'GET',
                    endpoint: '/WebXi/Applications/SLM/State',
                    description: 'SLM State (Running / Paused / ResultMeasured)',
                    status: isConnected || isDemo ? appState.slmState.name : 'Offline',
                    isActive: isConnected || isDemo,
                  ),
                  _buildEndpointRow(
                    method: 'GET',
                    endpoint: '/WebXi/Applications/SLM/Outputs/',
                    description: 'Centibels Telemetry (LZeq, LAF, LCpeak)',
                    status: isConnected || isDemo ? 'Streaming (10 Hz)' : 'Offline',
                    isActive: isConnected || isDemo,
                  ),
                  _buildEndpointRow(
                    method: 'PUT',
                    endpoint: '/WebXi/Applications/SLM?Action=Identify',
                    description: 'Hardware LED Ring Flash & Wake',
                    status: isConnected ? 'Supported' : 'Standby',
                    isActive: isConnected,
                  ),

                  const SizedBox(height: 14),
                  const Text('Hardware Specifications & Battery',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.03)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white12
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Column(
                      children: [
                        _buildSpecRow('Model', appState.deviceInfo.model),
                        _buildSpecRow('Serial Number', appState.deviceInfo.serialNumber),
                        _buildSpecRow('Firmware Version', appState.deviceInfo.firmwareVersion),
                        _buildSpecRow('Active Profile', appState.deviceInfo.activeProfile),
                        _buildSpecRow(
                            'Battery Level', '${appState.deviceInfo.batteryPercent}% (${appState.deviceInfo.isExternalPower ? 'Mains Power' : 'Battery'})'),
                        _buildSpecRow('Internal Storage', '${appState.deviceInfo.storagePercent}% Available'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEndpointRow({
    required String method,
    required String endpoint,
    required String description,
    required String status,
    required bool isActive,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: method == 'GET'
                  ? HbkgColors.blueSecondary.withValues(alpha: 0.15)
                  : HbkgColors.greenLive.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              method,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: method == 'GET' ? HbkgColors.blueSecondary : HbkgColors.greenLive,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  endpoint,
                  style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace', fontWeight: FontWeight.bold),
                ),
                Text(
                  description,
                  style: TextStyle(fontSize: 10.5, color: HbkgColors.adaptiveTextSecondary(context)),
                ),
              ],
            ),
          ),
          Text(
            status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isActive ? HbkgColors.greenLive : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
