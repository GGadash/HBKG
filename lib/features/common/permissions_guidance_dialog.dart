import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../theme/hbkg_style.dart';
import 'welcome_help_dialog.dart';

/// Modal dialog providing interactive permissions guidance and direct request buttons
/// for GPS Location, Storage, and Bluetooth BLE across Windows and Android platforms.
class PermissionsGuidanceDialog extends StatefulWidget {
  final bool autoOpenWelcomeHelp;

  const PermissionsGuidanceDialog({
    super.key,
    this.autoOpenWelcomeHelp = false,
  });

  static Future<void> show(BuildContext context, {bool autoOpenWelcomeHelp = false}) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => PermissionsGuidanceDialog(autoOpenWelcomeHelp: autoOpenWelcomeHelp),
    );
  }

  @override
  State<PermissionsGuidanceDialog> createState() => _PermissionsGuidanceDialogState();
}

class _PermissionsGuidanceDialogState extends State<PermissionsGuidanceDialog> {
  bool _isChecking = false;
  PermissionStatus? _locationStatus;
  PermissionStatus? _storageStatus;
  PermissionStatus? _bluetoothStatus;

  @override
  void initState() {
    super.initState();
    _checkCurrentStatuses();
  }

  Future<void> _checkCurrentStatuses() async {
    if (kIsWeb) return;
    setState(() => _isChecking = true);

    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final loc = await Permission.location.status;
        final stor = await Permission.storage.status;
        final bt = await Permission.bluetooth.status;
        if (mounted) {
          setState(() {
            _locationStatus = loc;
            _storageStatus = stor;
            _bluetoothStatus = bt;
            _isChecking = false;
          });
        }
      } else {
        // Desktop platforms (Windows, macOS, Linux)
        if (mounted) {
          setState(() {
            _locationStatus = PermissionStatus.granted;
            _storageStatus = PermissionStatus.granted;
            _bluetoothStatus = PermissionStatus.granted;
            _isChecking = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _requestAllPermissions() async {
    if (kIsWeb) return;
    setState(() => _isChecking = true);

    try {
      if (Platform.isAndroid || Platform.isIOS) {
        // Request Location
        await Permission.location.request();

        // Request Bluetooth Scan and Connect (Android 12+)
        await [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
          Permission.bluetooth,
        ].request();

        // Request Storage
        if (Platform.isAndroid) {
          await Permission.storage.request();
        }
      }
    } catch (_) {}

    await _checkCurrentStatuses();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.security_rounded, color: primary, size: 24),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'App Permissions Guidance',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Hardware, GPS & Field Data Access',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.blue.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: isDark ? Colors.white10 : Colors.blue.withValues(alpha: 0.2)),
                ),
                child: const Text(
                  'To control your HBK 2255 / B&K 2245 sound level meter, log acoustic measurements, '
                  'geotag export projects, and stream live frequency data, HBKG requires access to the following device capabilities:',
                  style: TextStyle(fontSize: 11.5, height: 1.4),
                ),
              ),
              const SizedBox(height: 12),

              // 1. GPS / Location Permission
              _buildPermissionCard(
                icon: Icons.my_location,
                iconColor: Colors.tealAccent,
                title: '1. GPS Location Access',
                description:
                    'Required to acquire host (Mobile/PC) coordinates, embed geotags in BKC and Excel reports, '
                    'and transmit A-GPS location data to the SLM.',
                status: _locationStatus,
                isDark: isDark,
              ),

              const SizedBox(height: 10),

              // 2. Storage / File System Access
              _buildPermissionCard(
                icon: Icons.folder_shared_outlined,
                iconColor: Colors.amberAccent,
                title: '2. Storage & File Access',
                description:
                    'Required for exporting measurement reports (PDF/Excel), downloading raw BKC and WAV recordings '
                    'from SLM flash memory, and saving screen captures.',
                status: _storageStatus,
                isDark: isDark,
              ),

              const SizedBox(height: 10),

              // 3. Local Network & Bluetooth BLE
              _buildPermissionCard(
                icon: Icons.bluetooth_searching,
                iconColor: HbkgColors.blueSecondary,
                title: '3. Bluetooth (BLE) & Local Network',
                description:
                    'Required for discovering nearby instruments via BLE, Wi-Fi hotspot provisioning, '
                    'and bidirectional Web-XI REST / WebSocket telemetry.',
                status: _bluetoothStatus,
                isDark: isDark,
              ),

              const SizedBox(height: 14),

              if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) ...[
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: _isChecking
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.check_circle_outline, size: 16),
                        label: const Text('Grant / Request Permissions', style: TextStyle(fontSize: 11.5)),
                        onPressed: _isChecking ? null : _requestAllPermissions,
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.settings, size: 15),
                      label: const Text('Open Device Settings', style: TextStyle(fontSize: 11.5)),
                      onPressed: () => openAppSettings(),
                    ),
                  ],
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle, size: 16, color: Colors.greenAccent),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Desktop Environment: Network and file storage permissions are standard user privileges.',
                          style: TextStyle(fontSize: 11, color: Colors.greenAccent),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: HbkgColors.greenDark,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          ),
          onPressed: () {
            Navigator.of(context).pop();
            if (widget.autoOpenWelcomeHelp && context.mounted) {
              WelcomeHelpDialog.show(context);
            }
          },
          child: const Text('Continue'),
        ),
      ],
    );
  }

  Widget _buildPermissionCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required PermissionStatus? status,
    required bool isDark,
  }) {
    Color badgeColor = Colors.grey;
    String badgeText = 'Check Status';

    if (status != null) {
      if (status.isGranted || status.isLimited) {
        badgeColor = Colors.green;
        badgeText = 'Granted';
      } else if (status.isPermanentlyDenied) {
        badgeColor = Colors.red;
        badgeText = 'Settings Needed';
      } else {
        badgeColor = Colors.amber;
        badgeText = 'Not Granted';
      }
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: badgeColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: TextStyle(fontSize: 10.5, color: isDark ? Colors.grey[400] : Colors.grey[700], height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
