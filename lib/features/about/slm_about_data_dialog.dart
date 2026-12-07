import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/models/slm_about_data.dart';
import '../../theme/hbkg_style.dart';

/// Modal dialog displaying the physical SLM's "About Data" screen
/// (Microphone, Calibration, Hardware, Firmware, TimeZone, and SLM Hardware GPS).
class SlmAboutDataDialog extends StatefulWidget {
  const SlmAboutDataDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => const SlmAboutDataDialog(),
    );
  }

  @override
  State<SlmAboutDataDialog> createState() => _SlmAboutDataDialogState();
}

class _SlmAboutDataDialogState extends State<SlmAboutDataDialog> {
  bool _isRefreshing = false;
  bool _isAcquiringGps = false;
  String? _actionMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData();
    });
  }

  Future<void> _refreshData() async {
    final appState = context.read<AppState>();
    if (!appState.isConnected) return;
    setState(() => _isRefreshing = true);
    await appState.refreshSlmAboutData();
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  Future<void> _triggerGpsAcquisition() async {
    final appState = context.read<AppState>();
    if (!appState.isConnected) return;
    setState(() {
      _isAcquiringGps = true;
      _actionMessage = 'Energizing SLM GPS subsystem (ServiceGpsLocation=1)...';
    });

    final success = await appState.triggerSlmGpsAcquisition();
    if (mounted) {
      setState(() {
        _isAcquiringGps = false;
        _actionMessage = success
            ? 'GPS subsystem active. Awaiting satellite lock...'
            : 'Failed to communicate with SLM GPS service.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appState = context.watch<AppState>();
    final isConnected = appState.isConnected;
    final about = appState.slmAboutData ?? SlmAboutData.empty;
    final hasValidGps = about.hasValidGps;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: isDark ? const Color(0xFF1E222B) : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        width: 620,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: HbkgColors.blueSecondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.developer_board,
                    color: HbkgColors.blueSecondary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SLM About Data',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isConnected
                            ? 'Instrument: ${about.serialNumber} (Connected)'
                            : 'No physical SLM connected',
                        style: TextStyle(
                          fontSize: 12,
                          color: isConnected ? Colors.green : Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isConnected)
                  IconButton(
                    icon: _isRefreshing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh, size: 22),
                    tooltip: 'Refresh SLM Outputs',
                    onPressed: _isRefreshing ? null : _refreshData,
                  ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // Scrollable Content
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SLM Internal Hardware GPS Card (Hero display)
                    _buildHardwareGpsCard(
                      context,
                      about: about,
                      hasValidGps: hasValidGps,
                      isConnected: isConnected,
                      isDark: isDark,
                    ),

                    if (_actionMessage != null) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          _actionMessage!,
                          style: TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: isDark ? Colors.blue[300] : Colors.blue[700],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    // Transducer & Sensitivity Card
                    _buildSectionHeader('Transducer & Calibration', Icons.mic),
                    const SizedBox(height: 10),
                    _buildInfoGrid([
                      _InfoItem('Microphone', about.transducer),
                      _InfoItem('Sensitivity', about.formattedSensitivity),
                      _InfoItem('Calibration Date', about.calibratedDate),
                    ], isDark),

                    const SizedBox(height: 20),

                    // Instrument & Hardware Revisions Card
                    _buildSectionHeader('Instrument System & Time', Icons.settings_system_daydream),
                    const SizedBox(height: 10),
                    _buildInfoGrid([
                      _InfoItem('Serial Number', about.serialNumber),
                      _InfoItem('Hardware Version', 'Rev ${about.hardwareVersion}'),
                      _InfoItem('Firmware Version', about.softwareVersion),
                      _InfoItem('Timezone', about.timeZone),
                      _InfoItem(
                        'Meter Clock',
                        about.slmTime != null
                            ? about.slmTime!.toLocal().toString().split('.').first
                            : '---',
                      ),
                    ], isDark),

                    const SizedBox(height: 20),

                    // Standards / Acoustic Guidance Banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF141820) : Colors.grey[100],
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark ? Colors.white12 : Colors.grey[300]!,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 18,
                            color: isDark ? Colors.cyan[300] : Colors.cyan[700],
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'In standalone mode without an active mobile BLE companion link, '
                              'the SLM utilizes its internal passive GNSS antenna. If satellite reception '
                              'is obstructed (e.g., indoors), coordinates show "---" (-DBL_MAX). '
                              'Standalone measurement recordings embed these hardware coordinates into BKC Sequences 141 & 142.',
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.4,
                                color: isDark ? Colors.grey[400] : Colors.grey[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Footer
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHardwareGpsCard(
    BuildContext context, {
    required SlmAboutData about,
    required bool hasValidGps,
    required bool isConnected,
    required bool isDark,
  }) {
    final statusColor = hasValidGps ? Colors.green : Colors.amber;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF12161F) : const Color(0xFFF4F7FC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: statusColor.withOpacity(0.4),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.gps_fixed, size: 20, color: statusColor),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'SLM INTERNAL HARDWARE GPS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      hasValidGps ? 'GNSS LOCKED' : 'NO SATELLITE LOCK',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Direct coordinates from SLM Sequences 141 & 142 (Internal Receiver / BLE A-GPS)',
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 14),

          // Big Coordinates Display
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Latitude (Seq 141)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      about.formattedLatitude,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: hasValidGps ? Colors.green[400] : (isDark ? Colors.white70 : Colors.black87),
                        fontFamily: 'monospace',
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Longitude (Seq 142)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      about.formattedLongitude,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: hasValidGps ? Colors.green[400] : (isDark ? Colors.white70 : Colors.black87),
                        fontFamily: 'monospace',
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isDark ? Colors.white12 : Colors.grey[300]!),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.terrain, size: 16, color: HbkgColors.blueSecondary),
                    const SizedBox(width: 6),
                    Text(
                      'Altitude: ',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                      ),
                    ),
                    Text(
                      about.formattedAltitude,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (hasValidGps ? Colors.green : Colors.amber).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: (hasValidGps ? Colors.green : Colors.amber).withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.gps_fixed,
                      size: 16,
                      color: hasValidGps ? Colors.green[400] : Colors.amber,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'GPS Precision / Uncertainty: ',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    Text(
                      about.formattedPrecision,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                        color: hasValidGps ? Colors.green[400] : Colors.amber,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          // Trigger Active Acquisition Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: _isAcquiringGps
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.satellite_alt, size: 16),
              label: Text(
                _isAcquiringGps
                    ? 'Energizing GPS Subsystem...'
                    : 'Actively Acquire / Refresh SLM GPS',
                style: const TextStyle(fontSize: 12),
              ),
              onPressed: isConnected && !_isAcquiringGps ? _triggerGpsAcquisition : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: statusColor,
                side: BorderSide(color: statusColor.withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: HbkgColors.blueSecondary),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoGrid(List<_InfoItem> items, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141820) : Colors.grey[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isDark ? Colors.white12 : Colors.grey[200]!),
      ),
      child: Column(
        children: items.map((item) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 150,
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    item.value,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _InfoItem {
  final String label;
  final String value;
  _InfoItem(this.label, this.value);
}
