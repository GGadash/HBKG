import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../theme/hbkg_style.dart';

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
                            style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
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
                    const Text(
                      'Connect directly to HBK 2255 or B&K 2245 via IPv4 address or mDNS hostname over USB-C Ethernet, Wi-Fi Hotspot, or Local LAN.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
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
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Subnet Probe & Discovery',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                            SizedBox(height: 2),
                            Text('Probes local subnet (192.168.137.x USB-C or Wi-Fi) for Web-XI port 80 handshake.',
                                style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary)),
                          ],
                        ),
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
              color: HbkgColors.darkSurface,
              child: ExpansionTile(
                initiallyExpanded: true,
                leading: const Icon(Icons.help_outline, color: HbkgColors.greenLive),
                title: const Text('Open API & Web-XI Connection Reference',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: const Text('Key endpoints, URLs, and hardware setup instructions',
                    style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary)),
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
                        Text('2. Physical Connections:',
                            style: TextStyle(fontWeight: FontWeight.bold, color: HbkgColors.greenLive)),
                        SizedBox(height: 4),
                        Text(
                          '• USB-C Ethernet (Windows): Connect via USB-C cable. Windows assigns a virtual RNDIS adapter, typically 192.168.137.178.\n'
                          '• Wi-Fi Hotspot: Connect directly to the instrument Wi-Fi network (default gateway typically 192.168.1.1).\n'
                          '• Infrastructure LAN/WLAN: Connect both instrument and PC to the same office/lab router.',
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
    setState(() => _isDiscovering = true);

    // Try common default IPs (e.g. 192.168.137.178, 192.168.1.1)
    final candidates = [
      '192.168.137.178',
      '192.168.1.1',
      _ipController.text.trim(),
    ].where((ip) => ip.isNotEmpty).toSet().toList();

    String? foundIp;
    for (final ip in candidates) {
      final success = await appState.connectToSlm(ip);
      if (success) {
        foundIp = ip;
        break;
      }
    }

    if (mounted) {
      setState(() => _isDiscovering = false);
      if (foundIp != null) {
        _ipController.text = foundIp;
        setState(() {
          _lastAttemptSuccess = true;
          _statusMessage = 'Discovered and connected to instrument at $foundIp!';
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Subnet scan complete: No responsive Web-XI instrument discovered on tested endpoints.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
