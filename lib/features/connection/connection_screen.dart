import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../theme/hbkg_style.dart';
import 'widgets/mobile_connection_view.dart';
import 'widgets/ble_connection_card.dart';
import 'widgets/slm_wifi_provisioning_card.dart';

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  final TextEditingController _ipController =
      TextEditingController(text: AppConstants.defaultHintIp);
  bool _isConnecting = false;
  bool _isDiscovering = false;
  String? _statusMessage;
  bool _lastAttemptSuccess = false;

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < AppConstants.mobileBreakpoint ||
            (constraints.maxHeight < 500 && constraints.maxWidth < AppConstants.desktopBreakpoint);
        if (isMobile) {
          return const MobileConnectionView();
        }
        return _buildDesktopLayout(context);
      },
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    final appState = context.watch<AppState>();
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Active Connection Status Card (Truthful)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: appState.isConnected
                          ? HbkgColors.greenLive.withValues(alpha: 0.2)
                          : (appState.isDemo
                              ? HbkgColors.amberWarning.withValues(alpha: 0.2)
                              : Colors.grey.shade800),
                      child: Icon(
                        appState.isConnected
                            ? Icons.check_circle_outline
                            : (appState.isDemo ? Icons.science_outlined : Icons.sensors_off_outlined),
                        color: appState.isConnected
                            ? HbkgColors.greenLive
                            : (appState.isDemo ? HbkgColors.amberWarning : Colors.white70),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appState.isConnected
                                ? 'Connected: ${appState.deviceInfo.model}'
                                : (appState.isDemo
                                    ? 'Simulated Demo Mode Active'
                                    : 'Offline (No Instrument Connected)'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            appState.isConnected
                                ? 'IP: http://${appState.deviceInfo.ipAddress}:80 | Serial: ${appState.deviceInfo.serialNumber} | FW: ${appState.deviceInfo.firmwareVersion}'
                                : (appState.isDemo
                                    ? 'Simulated environment running locally on 127.0.0.1'
                                    : 'Enter instrument IPv4 address or hostname below to connect.'),
                            style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                          ),
                        ],
                      ),
                    ),
                    if (appState.isConnected)
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.link_off, size: 16),
                        label: const Text('Disconnect'),
                        onPressed: () {
                          appState.disconnectFromSlm();
                          setState(() {
                            _statusMessage = 'Disconnected from instrument.';
                            _lastAttemptSuccess = true;
                          });
                        },
                      )
                    else if (!appState.isDemo)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.science_outlined, size: 16),
                        label: const Text('Use Demo Studio'),
                        onPressed: () {
                          appState.activateDemoMode();
                          setState(() {
                            _statusMessage = 'Switched to local simulated Demo mode.';
                            _lastAttemptSuccess = true;
                          });
                        },
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Instrument Clock & Real-Time Synchronization Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule_outlined, color: HbkgColors.greenLive),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Instrument Clock & Real-Time Synchronization',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Hardware RTC synchronization via Web-XI Open API (PUT /WebXi/Applications/SLM?Action=DateTime). Note: Instrument internal clock source (NTP/GPS) may restrict software modifications.',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.grey.shade700,
                            foregroundColor: Colors.white70,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.sync, size: 16),
                          label: const Text('Sync SLM Clock Now', style: TextStyle(fontSize: 12)),
                          onPressed: appState.isConnected
                              ? () async {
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
                              : null,
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white.withValues(alpha: 0.04)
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
                                const Text('Instrument RTC Clock (Estimate)',
                                    style: TextStyle(fontSize: 11, color: Colors.grey)),
                                const SizedBox(height: 4),
                                Text(
                                  appState.isConnected
                                      ? (appState.webXiClient.estimatedSlmTime?.toLocal().toString().split('.').first ??
                                          'Querying...')
                                      : (appState.isDemo ? '${DateTime.now().toString().split('.').first} (Demo)' : '--- (Offline)'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white.withValues(alpha: 0.04)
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
                                const Text('Host PC Clock', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                const SizedBox(height: 4),
                                Text(
                                  DateTime.now().toString().split('.').first,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white.withValues(alpha: 0.04)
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
                                const Text('Measured Clock Drift', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                const SizedBox(height: 4),
                                Text(
                                  appState.isConnected && appState.webXiClient.slmClockOffset != null
                                      ? '${(appState.webXiClient.slmClockOffset!.inMilliseconds / 1000.0).toStringAsFixed(2)}s'
                                      : '0.00s',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.bold,
                                    color: (appState.webXiClient.slmClockOffset?.inSeconds.abs() ?? 0) > 2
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
                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Auto Time Sync on Connect',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      subtitle: Text(
                        appState.autoTimeSync
                            ? 'Enabled: Automatically sets SLM hardware clock to host PC time upon every successful connection.'
                            : 'Disabled (Default): SLM hardware clock operates independently without modification.',
                        style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                      value: appState.autoTimeSync,
                      onChanged: (val) => appState.setAutoTimeSync(val),
                    ),
                    if (appState.timeSyncStatus != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Last sync status: ${appState.timeSyncStatus}',
                        style: const TextStyle(fontSize: 11, color: HbkgColors.blueSecondary, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Bluetooth LE Discovery & Connection Card
            const BleConnectionCard(isCompact: false),

            const SizedBox(height: 16),

            // SLM Wi-Fi Provisioning & Network Setup Card
            const SlmWifiProvisioningCard(isCompact: false),

            const SizedBox(height: 16),

            // Manual IP Connection Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Manual Web-XI Connection',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      'Connect directly to HBK 2255 or B&K 2245 via IPv4 address or mDNS hostname over USB-C Ethernet, Wi-Fi Hotspot, or Local LAN.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ipController,
                            decoration: const InputDecoration(
                              labelText: 'SLM IP Address / Hostname',
                              hintText: 'e.g. 192.168.137.178, 192.168.1.1, or BK2245-123456.local',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.lan_outlined),
                            ),
                            onSubmitted: (_) => _connectToDevice(appState),
                          ),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                            backgroundColor: HbkgColors.greenDark,
                          ),
                          icon: _isConnecting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.link),
                          label: Text(_isConnecting ? 'Connecting...' : 'Connect to SLM'),
                          onPressed: _isConnecting ? null : () => _connectToDevice(appState),
                        ),
                      ],
                    ),

                    if (_statusMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _lastAttemptSuccess
                              ? primaryColor.withValues(alpha: 0.1)
                              : HbkgColors.amberWarning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: _lastAttemptSuccess ? primaryColor : HbkgColors.amberWarning,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _lastAttemptSuccess ? Icons.check_circle : Icons.warning_amber_rounded,
                              size: 18,
                              color: _lastAttemptSuccess ? primaryColor : HbkgColors.amberWarning,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _statusMessage!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _lastAttemptSuccess ? Colors.white : HbkgColors.amberWarning,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const Divider(height: 28),

                    // Recent Addresses History
                    const Text('Recent Addresses',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: appState.recentIps.map((ip) {
                        return ActionChip(
                          avatar: const Icon(Icons.history, size: 16),
                          label: Text(ip),
                          onPressed: () {
                            _ipController.text = ip;
                            _connectToDevice(appState);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Safe Local Network Discovery Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Subnet Probe & Discovery',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text('Probes local subnet (192.168.137.x USB-C or Wi-Fi) for Web-XI port 80 handshake.',
                                  style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context))),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.tonalIcon(
                          icon: _isDiscovering
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.search),
                          label: Text(_isDiscovering ? 'Scanning...' : 'Scan Subnet'),
                          onPressed: _isDiscovering ? null : () => _runDiscovery(appState),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // How to Connect Guidance (Accurate URLs)
            Card(
              child: ExpansionTile(
                initiallyExpanded: true,
                leading: const Icon(Icons.help_outline, color: HbkgColors.greenLive),
                title: const Text('Open API & Web-XI Connection Reference',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text('Key endpoints, URLs, and hardware setup instructions',
                    style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context))),
                children: const [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('1. Web-XI Protocol Endpoints:',
                            style: TextStyle(fontWeight: FontWeight.bold, color: HbkgColors.greenLive)),
                        SizedBox(height: 4),
                        Text(
                          '• Root Handshake: http://<IP>/ (returns device information and XML service descriptors)\n'
                          '• Display Bitmap Stream: http://<IP>/display or http://<IP>/display/ (raw PNG/bitmap image of the SLM display)\n'
                          '• Measurement State: http://<IP>/webxi/Applications/SLM/State\n'
                          '• Start / Pause Action: PUT http://<IP>/WebXi/Applications/SLM?Action=StartPause\n'
                          '• Acoustic Output Metrics: http://<IP>/webxi/applications/SLM/Outputs/<Parameter>\n'
                          '  (Note: Output values are in centibels: raw integer / 100.0 = dB)',
                          style: TextStyle(fontSize: 12, height: 1.45),
                        ),
                        SizedBox(height: 12),
                        Text('2. Wi-Fi & Physical Connection Modes:',
                            style: TextStyle(fontWeight: FontWeight.bold, color: HbkgColors.greenLive)),
                        SizedBox(height: 4),
                        Text(
                          'HBKG can connect to your sound level meter via 3 supported Wi-Fi topologies or USB-C:\n'
                          '1. SLM Wi-Fi Hotspot (AP Mode): Connect Phone/PC directly to the SLM\'s built-in Wi-Fi access point (default IP 192.168.1.1).\n'
                          '2. Phone / PC Mobile Wi-Fi Hotspot: Connect the SLM to your phone or PC\'s Wi-Fi hotspot (typically 192.168.137.x).\n'
                          '3. Shared Wi-Fi Network / Router / LAN: Connect both the SLM and Phone/PC into the same external Wi-Fi router, field hotspot, or Ethernet switch.\n'
                          '• USB-C Ethernet (Direct Cable): Connect via USB-C cable. Windows assigns a virtual RNDIS adapter (192.168.137.x).',
                          style: TextStyle(fontSize: 12, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
              'Could not connect to $ip. Please verify the device is powered on, connected to the same network/USB-C, and has the Web-XI Open Interface enabled. Main app remains offline (no simulated data assumed).';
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

    // 1. Current user entry
    final currentIp = _ipController.text.trim();
    if (currentIp.isNotEmpty) candidates.add(currentIp);

    // 2. High-probability default / historical addresses
    candidates.addAll(['192.168.137.214', '192.168.137.178']);

    // 3. Scan Windows ARP table (instantaneous check of active hosts)
    if (Platform.isWindows) {
      try {
        final arpRes = await Process.run('arp', ['-a']);
        if (arpRes.exitCode == 0) {
          final matches = RegExp(r'(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})').allMatches(arpRes.stdout.toString());
          for (final m in matches) {
            final ip = m.group(1)!;
            // Filter out broadcast and multicast
            if (!ip.endsWith('.255') && !ip.startsWith('224.') && !ip.startsWith('239.') && ip != '255.255.255.255') {
              candidates.add(ip);
            }
          }
        }
      } catch (_) {}
    }

    // 4. Discover subnets from all active local IPv4 interfaces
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

    // Helper to test if an IP is an authentic B&K SLM
    Future<bool> verifySlm(String ip) async {
      try {
        // Fast socket probe first (250ms)
        final socket = await Socket.connect(ip, 80, timeout: const Duration(milliseconds: 250));
        socket.destroy();

        // Query Web-XI SLM state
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

    // Phase 1: Test prioritized candidates (ARP entries & known IPs)
    for (final ip in candidates) {
      if (await verifySlm(ip)) {
        foundIp = ip;
        break;
      }
    }

    // Phase 2: If not found in ARP, probe common host offsets in local subnets
    if (foundIp == null) {
      for (final base in subnetBases) {
        final List<String> subnetIps = [
          '${base}214',
          '${base}178',
          for (int h = 2; h <= 30; h++) '$base$h',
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
              ? 'Discovered and connected to ${appState.deviceInfo.model} (SN: ${appState.deviceInfo.serialNumber}) at $foundIp!'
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
}
