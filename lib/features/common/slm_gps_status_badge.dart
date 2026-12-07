import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/utils/storage_service.dart';
import '../../theme/hbkg_style.dart';

/// Compact, reusable GPS status indicator badge and 1-tap geotag trigger.
/// Designed for toolbars and headers in Dashboard, SLM Screen, Frequency,
/// Export, and Device Files.
class SlmGpsStatusBadge extends StatelessWidget {
  final bool compact;
  final VoidCallback? onCustomTap;

  const SlmGpsStatusBadge({
    super.key,
    this.compact = false,
    this.onCustomTap,
  });

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isLocked = appState.isSlmGpsLocked;
    final hasHostGps = appState.hasHostGps;

    Color badgeColor;
    Color textColor;
    IconData icon;
    String label;
    String tooltip;

    if (isLocked) {
      badgeColor = HbkgColors.greenLive;
      textColor = HbkgColors.greenLive;
      icon = Icons.satellite_alt_rounded;
      label = compact ? 'GPS' : 'SLM GPS Locked';
      tooltip = 'SLM GPS Satellites Locked: ${appState.slmGpsStatus?.coordinatesFormatted ?? ""}\n'
          'Clock Source: ${appState.slmGpsStatus?.clockSourceName ?? "GPS"}\n'
          'Tap for Geotag details';
    } else if (hasHostGps) {
      badgeColor = HbkgColors.amberWarning;
      textColor = HbkgColors.amberWarning;
      icon = Icons.location_on_rounded;
      label = compact ? 'Host GPS' : 'Host GPS Ready';
      tooltip = 'Host GPS Ready: ${appState.metadata.gpsShort}\n'
          'SLM Indoors / No satellite fix (Auto-Geotag will push host location)\n'
          'Tap to push or configure Geotag';
    } else {
      badgeColor = Colors.grey;
      textColor = Colors.grey.shade400;
      icon = Icons.location_off_outlined;
      label = compact ? 'No GPS' : 'GPS Inactive';
      tooltip = 'GPS Inactive / No location set\nTap to acquire Host Location or push to SLM';
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onCustomTap ?? () => showGpsGeotagModal(context),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 6 : 8,
              vertical: compact ? 3 : 4,
            ),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: isDark ? 0.16 : 0.12),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: badgeColor.withValues(alpha: isDark ? 0.6 : 0.4),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pulsing dot indicator
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: badgeColor,
                    boxShadow: [
                      BoxShadow(
                        color: badgeColor.withValues(alpha: 0.5),
                        blurRadius: 3,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                Icon(icon, size: compact ? 12 : 13, color: textColor),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: compact ? 10 : 11,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Displays the interactive GPS & Geotagging quick-management modal.
  static void showGpsGeotagModal(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);
    showDialog(
      context: context,
      builder: (ctx) => ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: const _GpsGeotagModalDialog(),
      ),
    );
  }
}

class _GpsGeotagModalDialog extends StatefulWidget {
  const _GpsGeotagModalDialog();

  @override
  State<_GpsGeotagModalDialog> createState() => _GpsGeotagModalDialogState();
}

class _GpsGeotagModalDialogState extends State<_GpsGeotagModalDialog> {
  bool _isPushing = false;
  bool _isAcquiring = false;
  bool _isRefreshingSlm = false;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isConnected = appState.isConnected;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLocked = appState.isSlmGpsLocked;
    final hasHostGps = appState.hasHostGps;

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(16, 14, 14, 8),
      contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: Row(
        children: [
          const Icon(Icons.satellite_alt_rounded, size: 20, color: HbkgColors.blueSecondary),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'SLM GPS & Geotagging',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Physical SLM GNSS Hardware Status
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isLocked
                        ? HbkgColors.greenLive.withValues(alpha: 0.5)
                        : (isDark ? Colors.white12 : Colors.black12),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isLocked ? Icons.check_circle : Icons.satellite_outlined,
                          size: 15,
                          color: isLocked ? HbkgColors.greenLive : Colors.amberAccent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'SLM GNSS RECEIVER',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: isLocked ? HbkgColors.greenLive : Colors.amberAccent,
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: (!isConnected || _isRefreshingSlm)
                              ? null
                              : () async {
                                  setState(() => _isRefreshingSlm = true);
                                  await appState.refreshSlmGpsStatus();
                                  setState(() => _isRefreshingSlm = false);
                                },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            child: Row(
                              children: [
                                _isRefreshingSlm
                                    ? const SizedBox(
                                        width: 10,
                                        height: 10,
                                        child: CircularProgressIndicator(strokeWidth: 1.5),
                                      )
                                    : const Icon(Icons.refresh, size: 12),
                                const SizedBox(width: 3),
                                const Text('Refresh', style: TextStyle(fontSize: 10)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isConnected
                          ? (isLocked
                              ? '🟢 Satellite Lock Active (${appState.slmGpsStatus?.clockSourceName})'
                              : '🟡 Indoors / No Satellite Fix (ClockSource: ${appState.slmGpsStatus?.clockSourceName ?? "Internet NTP"})')
                          : '⚪ Instrument Offline',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      appState.slmGpsStatus?.coordinatesFormatted ??
                          (isConnected ? 'No GNSS satellite fix recorded.' : 'Connect to SLM to read GNSS status.'),
                      style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // 2. Host Device GPS Status
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: hasHostGps
                        ? HbkgColors.amberWarning.withValues(alpha: 0.5)
                        : (isDark ? Colors.white12 : Colors.black12),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.phone_android, size: 15, color: HbkgColors.blueSecondary),
                        const SizedBox(width: 6),
                        const Text(
                          'HOST DEVICE LOCATION',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: HbkgColors.blueSecondary,
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: _isAcquiring
                              ? null
                              : () async {
                                  setState(() => _isAcquiring = true);
                                  final ok = await appState.acquireGpsLocation();
                                  setState(() => _isAcquiring = false);
                                  if (context.mounted) {
                                    StorageService.showNotification(
                                      context,
                                      ok
                                          ? 'Acquired Location: ${appState.metadata.gpsShort}'
                                          : 'Failed to acquire location',
                                      color: ok ? HbkgColors.greenDark : Colors.redAccent,
                                      isError: !ok,
                                    );
                                  }
                                },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            child: Row(
                              children: [
                                _isAcquiring
                                    ? const SizedBox(
                                        width: 10,
                                        height: 10,
                                        child: CircularProgressIndicator(strokeWidth: 1.5),
                                      )
                                    : const Icon(Icons.gps_fixed, size: 12),
                                const SizedBox(width: 3),
                                const Text('Acquire', style: TextStyle(fontSize: 10)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hasHostGps ? appState.metadata.gpsFormatted : 'No host coordinates acquired yet.',
                      style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // 3. Automated Geotag Toggles
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Auto-Geotag Measurements to SLM', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                subtitle: const Text(
                  'Uploads companion geotag XML to SLM AppData on start & stop when indoors',
                  style: TextStyle(fontSize: 10.5),
                ),
                value: appState.autoPushGps,
                onChanged: (val) => appState.setAutoPushGps(val),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Auto-Geotag Downloaded BKC Files', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                subtitle: const Text(
                  'In-place patches missing GPS in downloaded .total.bkc for ENP Desktop map display',
                  style: TextStyle(fontSize: 10.5),
                ),
                value: appState.autoGeotagDownloadedBkc,
                onChanged: (val) => appState.setAutoGeotagDownloadedBkc(val),
              ),

              const SizedBox(height: 10),

              // 4. Primary Push Host GPS Button
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: HbkgColors.blueSecondary,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: _isPushing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.upload_rounded, size: 16),
                label: const Text(
                  'Push Host GPS to SLM',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                onPressed: (!isConnected || !hasHostGps || _isPushing)
                    ? null
                    : () async {
                        setState(() => _isPushing = true);
                        final ok = await appState.pushHostGpsToSlm();
                        setState(() => _isPushing = false);
                        if (context.mounted) {
                          StorageService.showNotification(
                            context,
                            ok
                                ? 'GPS coordinates and companion geotag pushed to SLM!'
                                : 'Failed to push GPS to SLM',
                            color: ok ? HbkgColors.greenDark : Colors.redAccent,
                            isError: !ok,
                          );
                        }
                      },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
