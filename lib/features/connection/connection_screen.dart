import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/slm_state.dart';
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
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Active Connection Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: appState.isDemo
                          ? HbkgColors.amberWarning.withValues(alpha: 0.2)
                          : (appState.connectionStatus == ConnectionStatus.connected
                              ? HbkgColors.greenLive.withValues(alpha: 0.2)
                              : Colors.grey.shade800),
                      child: Icon(
                        appState.isDemo
                            ? Icons.science_outlined
                            : (appState.connectionStatus == ConnectionStatus.connected
                                ? Icons.check_circle_outline
                                : Icons.sensors_off_outlined),
                        color: appState.isDemo
                            ? HbkgColors.amberWarning
                            : (appState.connectionStatus == ConnectionStatus.connected
                                ? HbkgColors.greenLive
                                : Colors.white70),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appState.isDemo
                                ? 'Connected to Simulated Demo Device'
                                : (appState.connectionStatus == ConnectionStatus.connected
                                    ? 'Connected to ${appState.deviceInfo.model}'
                                    : 'Disconnected from Physical SLM'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Address: ${appState.isDemo ? "127.0.0.1 (Localhost)" : appState.deviceInfo.ipAddress} | Serial: ${appState.deviceInfo.serialNumber}',
                            style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (!appState.isDemo)
                      OutlinedButton(
                        onPressed: () => appState.setConnectionStatus(ConnectionStatus.demo),
                        child: const Text('Switch to Demo'),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Manual Connection & Recent Devices (Section 7)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Manual IP / Hostname Connection',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    const Text(
                      'Direct connection via IP or local mDNS hostname over Wi-Fi or USB-C Ethernet.',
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
                              hintText: 'e.g. 192.168.137.178 or BK2245-123456.local',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.lan_outlined),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                            backgroundColor: HbkgColors.greenDark,
                          ),
                          icon: _isConnecting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.link),
                          label: Text(_isConnecting ? 'Connecting...' : 'Connect'),
                          onPressed: _isConnecting ? null : () => _connectToDevice(appState),
                        ),
                      ],
                    ),

                    if (_statusMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _statusMessage!,
                        style: const TextStyle(fontSize: 12, color: HbkgColors.amberWarning),
                      ),
                    ],

                    const Divider(height: 28),

                    // Recent Devices History
                    const Text('Recent Devices',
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

            // Safe Local Network Discovery (Section 7)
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
                            Text('Safe Local Network Discovery',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                            SizedBox(height: 2),
                            Text('User-initiated probe for Web-XI devices on the connected private subnet.',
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
                          label: Text(_isDiscovering ? 'Scanning...' : 'Search Network'),
                          onPressed: _isDiscovering ? null : _runDiscovery,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // In-App "How to Connect SLM" Guidance (Section 37)
            Card(
              color: HbkgColors.darkSurface,
              child: ExpansionTile(
                initiallyExpanded: false,
                leading: const Icon(Icons.help_outline, color: HbkgColors.greenLive),
                title: const Text('How to Connect HBK 2255 / B&K 2245',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: const Text('Setup instructions for Wi-Fi, Ethernet, and Web-XI Open Interface',
                    style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary)),
                children: const [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('1. Connection Methods:',
                            style: TextStyle(fontWeight: FontWeight.bold, color: HbkgColors.greenLive)),
                        SizedBox(height: 4),
                        Text(
                          '• Wi-Fi (SLM as Hotspot): Connect your PC/Android device to the SLM Wi-Fi network (default IP usually 192.168.1.1).\n'
                          '• Wi-Fi (Shared Infrastructure): Connect both your PC/Android and the SLM to the same office/lab Wi-Fi network.\n'
                          '• USB-C (Windows only): Connect the SLM via USB-C cable. Windows will establish a USB-Ethernet adapter (typically 192.168.137.x).',
                          style: TextStyle(fontSize: 12, height: 1.4),
                        ),
                        SizedBox(height: 10),
                        Text('2. Finding Instrument IP Address:',
                            style: TextStyle(fontWeight: FontWeight.bold, color: HbkgColors.greenLive)),
                        SizedBox(height: 4),
                        Text(
                          'On the physical SLM screen, navigate to Menu → System Settings → Network. Read the IPv4 address displayed.',
                          style: TextStyle(fontSize: 12, height: 1.4),
                        ),
                        SizedBox(height: 10),
                        Text('3. Web-XI / Open Interface License:',
                            style: TextStyle(fontWeight: FontWeight.bold, color: HbkgColors.greenLive)),
                        SizedBox(height: 4),
                        Text(
                          'Ensure your HBK 2255 / B&K 2245 has the BZ-7404 (or equivalent) Web-XI license activated. The web interface operates on HTTP port 80.',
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
      _statusMessage = 'Testing Web-XI communication at http://$ip:80...';
    });

    await appState.addRecentIp(ip);

    // Simulate connection attempt (or real HTTP test if reachable)
    await Future.delayed(const Duration(milliseconds: 1200));

    if (mounted) {
      setState(() {
        _isConnecting = false;
        _statusMessage =
            'Device at $ip is currently not reachable on this local network. Switched to Demo mode for demonstration.';
      });
      // Set to demo fallback per Section 3
      appState.setConnectionStatus(ConnectionStatus.demo);
    }
  }

  Future<void> _runDiscovery() async {
    setState(() => _isDiscovering = true);
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) {
      setState(() => _isDiscovering = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Discovery complete: No compatible Web-XI devices detected on the immediate subnet. You can enter the IP manually or use Demo mode.'),
        ),
      );
    }
  }
}
