import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/models/slm_about_data.dart';
import '../../../core/models/slm_gps_integration_state.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import '../../about/slm_about_data_dialog.dart';

/// Professional GPS Panel adhering strictly to the HBK 2255 Web-XI GPS Integration Guide.
/// Displays:
/// - Three app-defined logical statuses: GPS Enabled (On/Off/Unknown),
///   Fix Acquired (Current/Waiting/Stale/Unverified/Unknown),
///   and Coordinates Saved (Saved in App/Saved in SLM/Not Saved).
/// - Exact coordinates in large monospace font.
/// - Telemetry metadata: source, position timestamp, age, precision, measurement ID.
/// - Standard action buttons: Refresh GPS, Retry GPS (5-10s loop), Save GPS Now,
///   Phone GPS fallback, and Manual Coordinates.
/// - Hardware guidance notes on open-sky reception limitations.
class SlmHardwareGpsCard extends StatefulWidget {
  final bool isCompact;
  final bool showAllAboutData;
  final String? title;

  const SlmHardwareGpsCard({
    super.key,
    this.isCompact = false,
    this.showAllAboutData = true,
    this.title,
  });

  @override
  State<SlmHardwareGpsCard> createState() => _SlmHardwareGpsCardState();
}

class _SlmHardwareGpsCardState extends State<SlmHardwareGpsCard> {
  bool _showAdvice = false;

  Future<void> _refreshGps(AppState appState) async {
    await appState.refreshSlmGpsStatus();
    if (mounted) {
      StorageService.showNotification(
        context,
        'SLM GPS refreshed from Web-XI outputs.',
        icon: Icons.refresh,
        color: HbkgColors.blueSecondary,
      );
    }
  }

  Future<void> _toggleRetryGps(AppState appState) async {
    if (appState.gpsIntegrationState.isRetrying) {
      appState.cancelGpsRetrySequence();
      if (mounted) {
        StorageService.showNotification(
          context,
          'GPS retry sequence cancelled.',
          icon: Icons.cancel_outlined,
          color: HbkgColors.amberWarning,
        );
      }
    } else {
      await appState.startGpsRetrySequence(maxAttempts: 6, intervalSeconds: 5);
      if (mounted) {
        StorageService.showNotification(
          context,
          'Auto-retrying SLM GPS read every 5s (Max 30s)...',
          icon: Icons.replay,
          color: HbkgColors.blueSecondary,
        );
      }
    }
  }

  Future<void> _saveGpsNow(AppState appState) async {
    final ok = await appState.saveGpsNowToCurrentMeasurement();
    if (mounted) {
      if (ok) {
        StorageService.showNotification(
          context,
          'GPS coordinates attached to measurement metadata in App.',
          icon: Icons.check_circle_outline,
          color: HbkgColors.greenDark,
        );
      } else {
        StorageService.showNotification(
          context,
          'No valid coordinates available to save. Acquire fix or use Phone/Manual fallback.',
          isError: true,
          color: HbkgColors.redOverload,
        );
      }
    }
  }

  Future<void> _triggerServiceAcquire(AppState appState) async {
    if (!appState.isConnected) return;
    final ok = await appState.triggerSlmGpsAcquisition();
    if (mounted) {
      StorageService.showNotification(
        context,
        ok ? 'ServiceGpsLocation acquisition command sent to meter.' : 'Failed to command meter GPS.',
        color: ok ? HbkgColors.greenDark : HbkgColors.redOverload,
      );
    }
  }

  void _showManualCoordinatesDialog(BuildContext context, AppState appState) {
    final latController = TextEditingController(
      text: appState.gpsIntegrationState.latitude?.toStringAsFixed(6) ?? '',
    );
    final lonController = TextEditingController(
      text: appState.gpsIntegrationState.longitude?.toStringAsFixed(6) ?? '',
    );
    final altController = TextEditingController(
      text: appState.gpsIntegrationState.altitude?.toStringAsFixed(1) ?? '15.0',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.edit_location_alt, color: Colors.purpleAccent, size: 22),
            SizedBox(width: 10),
            Text('Enter Coordinates Manually', style: TextStyle(fontSize: 15)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Explicitly recorded as Manual Input fallback in session metadata.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: latController,
              decoration: const InputDecoration(
                labelText: 'Latitude (-90.0 to +90.0)',
                hintText: 'e.g. 6.927079',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: lonController,
              decoration: const InputDecoration(
                labelText: 'Longitude (-180.0 to +180.0)',
                hintText: 'e.g. 79.861244',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: altController,
              decoration: const InputDecoration(
                labelText: 'Altitude (meters)',
                hintText: 'e.g. 15.0',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final lat = double.tryParse(latController.text.trim());
              final lon = double.tryParse(lonController.text.trim());
              final alt = double.tryParse(altController.text.trim());
              if (lat != null && lon != null && lat.abs() <= 90 && lon.abs() <= 180) {
                appState.setManualGpsCoordinates(lat: lat, lon: lon, alt: alt);
                Navigator.pop(ctx);
                StorageService.showNotification(
                  context,
                  'Manual coordinates saved to measurement metadata.',
                  icon: Icons.check,
                  color: Colors.purple,
                );
              }
            },
            child: const Text('Save Coordinates'),
          ),
        ],
      ),
    );
  }

  void _usePhoneGpsFallback(AppState appState) {
    final hostLat = appState.metadata.latitude;
    final hostLon = appState.metadata.longitude;
    final hostAlt = appState.metadata.altitude;

    if (hostLat != null && hostLon != null) {
      appState.setPhoneGpsFallback(lat: hostLat, lon: hostLon, alt: hostAlt);
      StorageService.showNotification(
        context,
        'Phone/Host GPS set as fallback geotag.',
        icon: Icons.smartphone,
        color: Colors.cyan,
      );
    } else {
      StorageService.showNotification(
        context,
        'Host GPS not available. Enter coordinates manually or check location permissions.',
        isError: true,
        color: HbkgColors.amberWarning,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appState = context.watch<AppState>();
    final isConnected = appState.isConnected;
    final gpsState = appState.gpsIntegrationState;
    final about = appState.slmAboutData ?? SlmAboutData.empty;

    // Determine coordinate values to display (SLM primary, or fallback)
    final double? displayLat = gpsState.latitude ?? (about.hasValidGps ? about.latitude : null);
    final double? displayLon = gpsState.longitude ?? (about.hasValidGps ? about.longitude : null);
    final bool hasValidGps = displayLat != null && displayLon != null && (displayLat != 0.0 || displayLon != 0.0);

    // Color code based on Fix status
    Color fixColor;
    switch (gpsState.fixStatus) {
      case GpsFixStatus.current:
        fixColor = Colors.green;
        break;
      case GpsFixStatus.stale:
      case GpsFixStatus.waiting:
        fixColor = Colors.amber;
        break;
      case GpsFixStatus.unverified:
        fixColor = Colors.orange;
        break;
      case GpsFixStatus.unknown:
        fixColor = isConnected ? Colors.amber : Colors.grey;
        break;
    }

    return Container(
      padding: EdgeInsets.all(widget.isCompact ? 10 : 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161A23) : const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isConnected ? fixColor.withValues(alpha: 0.35) : (isDark ? Colors.white12 : Colors.grey[300]!),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Header Row
          Row(
            children: [
              Icon(
                hasValidGps ? Icons.gps_fixed : Icons.developer_board,
                size: 16,
                color: fixColor,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  widget.title ?? (widget.showAllAboutData ? 'SLM ABOUT DATA' : 'SLM HARDWARE GPS'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              if (gpsState.measurementId != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    gpsState.measurementId!,
                    style: const TextStyle(fontSize: 9, fontFamily: 'monospace', fontWeight: FontWeight.w600),
                  ),
                ),
              const Spacer(),

              // Button to show SLM About Data modal dialog
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  visualDensity: VisualDensity.compact,
                  side: BorderSide(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                ),
                icon: const Icon(Icons.info_outline, size: 13, color: HbkgColors.blueSecondary),
                label: const Text('SLM About Data', style: TextStyle(fontSize: 10.5)),
                onPressed: () => SlmAboutDataDialog.show(context),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 2. Three App-Defined Logical Statuses Strip
          _buildThreeStatusesBar(context, gpsState, isConnected, isDark),
          const SizedBox(height: 10),

          // 3. Coordinates in Big Font
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Latitude (Seq 141)',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      displayLat != null
                          ? '${displayLat.abs().toStringAsFixed(6)}° ${displayLat >= 0 ? "N" : "S"}'
                          : '---',
                      style: TextStyle(
                        fontSize: widget.isCompact ? 15 : 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                        color: hasValidGps ? Colors.green[400] : (isDark ? Colors.white70 : Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Longitude (Seq 142)',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      displayLon != null
                          ? '${displayLon.abs().toStringAsFixed(6)}° ${displayLon >= 0 ? "E" : "W"}'
                          : '---',
                      style: TextStyle(
                        fontSize: widget.isCompact ? 15 : 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                        color: hasValidGps ? Colors.green[400] : (isDark ? Colors.white70 : Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 4. Source, Precision & Telemetry Row
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildSourceBadge(gpsState.source, isDark),
              // Dedicated GPS Precision / Uncertainty Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: (hasValidGps ? Colors.green : Colors.amber).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: (hasValidGps ? Colors.green : Colors.amber).withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.gps_fixed,
                      size: 11,
                      color: hasValidGps ? Colors.green[400] : Colors.amber,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Precision: ${about.formattedPrecision}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: hasValidGps
                            ? (isDark ? Colors.green[300] : Colors.green[800])
                            : (isDark ? Colors.amber[300] : Colors.amber[800]),
                      ),
                    ),
                  ],
                ),
              ),
              if (displayLat != null) ...[
                Text(
                  'Age: ${gpsState.formattedAge}',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: gpsState.isStale ? Colors.amber : (isDark ? Colors.grey[300] : Colors.grey[700]),
                  ),
                ),
                Text(
                  'Alt: ${about.formattedAltitude}',
                  style: TextStyle(fontSize: 9.5, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                ),
              ],
            ],
          ),
          if (widget.showAllAboutData) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: isDark ? Colors.white12 : Colors.grey[300]),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.settings_input_component, size: 13, color: HbkgColors.blueSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'INSTRUMENT HARDWARE & TRANSDUCER CONFIGURATION',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: isDark ? Colors.grey[400] : Colors.grey[700],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 5,
              children: [
                _buildDataChip('Microphone', about.transducer, isDark),
                _buildDataChip('Sensitivity', about.formattedSensitivity, isDark),
                _buildDataChip('Calibration Date', about.calibratedDate, isDark),
                _buildDataChip('Serial Number', about.serialNumber, isDark),
                _buildDataChip('Hardware Version', 'Rev ${about.hardwareVersion}', isDark),
                _buildDataChip('Firmware Version', about.softwareVersion, isDark),
                _buildDataChip('Timezone', about.timeZone, isDark),
                _buildDataChip(
                  'Meter Clock',
                  about.slmTime != null ? about.slmTime!.toLocal().toString().split('.').first : '---',
                  isDark,
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),

          // 5. Action Buttons Bar
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              // Refresh GPS Button
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.refresh, size: 14),
                label: const Text('Refresh GPS', style: TextStyle(fontSize: 10.5)),
                onPressed: isConnected ? () => _refreshGps(appState) : null,
              ),

              // Retry GPS (Auto-retry loop every 5-10s)
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: gpsState.isRetrying ? Colors.amber.withValues(alpha: 0.2) : null,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: gpsState.isRetrying
                    ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5))
                    : const Icon(Icons.replay, size: 14),
                label: Text(
                  gpsState.isRetrying ? 'Retrying (${gpsState.retryCountdownSeconds}s)...' : 'Retry GPS',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: gpsState.isRetrying ? Colors.amber : null,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: isConnected ? () => _toggleRetryGps(appState) : null,
              ),

              // Save GPS Now Button
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: HbkgColors.greenDark,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.bookmark_add_outlined, size: 14),
                label: const Text('Save GPS Now', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold)),
                onPressed: hasValidGps ? () => _saveGpsNow(appState) : null,
              ),

              // Fallback & More Options
              PopupMenuButton<String>(
                tooltip: 'GPS Fallback Options & Tools',
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.more_horiz, size: 18),
                onSelected: (val) {
                  if (val == 'phone') _usePhoneGpsFallback(appState);
                  if (val == 'manual') _showManualCoordinatesDialog(context, appState);
                  if (val == 'acquire') _triggerServiceAcquire(appState);
                  if (val == 'about') SlmAboutDataDialog.show(context);
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'phone',
                    height: 32,
                    child: Row(
                      children: [
                        Icon(Icons.smartphone, size: 15, color: Colors.cyan),
                        SizedBox(width: 8),
                        Text('Use Phone GPS (Fallback)', style: TextStyle(fontSize: 11.5)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'manual',
                    height: 32,
                    child: Row(
                      children: [
                        Icon(Icons.edit_location_alt, size: 15, color: Colors.purpleAccent),
                        SizedBox(width: 8),
                        Text('Enter Coordinates Manually', style: TextStyle(fontSize: 11.5)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'acquire',
                    height: 32,
                    child: Row(
                      children: [
                        Icon(Icons.satellite_alt, size: 15, color: Colors.green),
                        SizedBox(width: 8),
                        Text('Scan Satellite Signal (ServiceGpsLocation)', style: TextStyle(fontSize: 11.5)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'about',
                    height: 32,
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, size: 15, color: HbkgColors.blueSecondary),
                        SizedBox(width: 8),
                        Text('Instrument Hardware Info (About Data)', style: TextStyle(fontSize: 11.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          // 6. Expandable Field Advice Notice
          const SizedBox(height: 6),
          InkWell(
            onTap: () => setState(() => _showAdvice = !_showAdvice),
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(
                    _showAdvice ? Icons.arrow_drop_down : Icons.arrow_right,
                    size: 16,
                    color: Colors.grey,
                  ),
                  Expanded(
                    child: Text(
                      'Field Advice & Satellite Reception Notice',
                      style: TextStyle(
                        fontSize: 9.5,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_showAdvice) ...[
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark ? Colors.black26 : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
              ),
              child: Text(
                '• The HBK 2255 internal GPS receiver uses a passive patch antenna requiring clear open-sky line-of-sight.\n'
                '• Software refreshes read the latest Web-XI API values, but cannot force satellites to lock faster indoors.\n'
                '• For immediate geotagging indoors or in vehicles, connect via Bluetooth Low Energy (BLE) to stream Phone A-GPS, or select "Use Phone GPS".',
                style: TextStyle(
                  fontSize: 9.5,
                  height: 1.35,
                  color: isDark ? Colors.grey[300] : const Color(0xFF334155),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Builds the 3 app-defined logical statuses bar:
  /// 1. GPS Enabled (On / Off / Unknown)
  /// 2. GPS Fix Acquired (Current / Waiting / Stale / Unverified / Unknown)
  /// 3. GPS Coordinates Saved (Saved in App / Saved in SLM / Not Saved / Unknown)
  Widget _buildThreeStatusesBar(BuildContext context, SlmGpsIntegrationState state, bool isConnected, bool isDark) {
    Color enabledColor;
    switch (state.enabledStatus) {
      case GpsEnabledStatus.on:
        enabledColor = Colors.green;
        break;
      case GpsEnabledStatus.off:
        enabledColor = Colors.grey;
        break;
      case GpsEnabledStatus.unknown:
        enabledColor = isConnected ? Colors.amber : Colors.grey;
        break;
    }

    Color fixColor;
    switch (state.fixStatus) {
      case GpsFixStatus.current:
        fixColor = Colors.green;
        break;
      case GpsFixStatus.stale:
      case GpsFixStatus.waiting:
        fixColor = Colors.amber;
        break;
      case GpsFixStatus.unverified:
        fixColor = Colors.orange;
        break;
      case GpsFixStatus.unknown:
        fixColor = Colors.grey;
        break;
    }

    Color savedColor;
    switch (state.savedStatus) {
      case GpsSavedStatus.savedInSlm:
        savedColor = Colors.green;
        break;
      case GpsSavedStatus.savedInApp:
        savedColor = Colors.cyan;
        break;
      case GpsSavedStatus.notSaved:
        savedColor = Colors.redAccent;
        break;
      case GpsSavedStatus.unknown:
        savedColor = Colors.grey;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: isDark ? Colors.white12 : Colors.grey[300]!),
      ),
      child: Row(
        children: [
          // 1. GPS Enabled
          Expanded(
            child: _buildStatusItem(
              label: '1. Enabled',
              value: isConnected ? state.enabledStatusText : 'Offline',
              color: isConnected ? enabledColor : Colors.grey,
            ),
          ),
          Container(width: 1, height: 16, margin: const EdgeInsets.symmetric(horizontal: 4), color: isDark ? Colors.white12 : Colors.grey[300]!),

          // 2. Fix Acquired
          Expanded(
            child: _buildStatusItem(
              label: '2. Fix',
              value: isConnected ? state.fixStatusText : 'Unknown',
              color: isConnected ? fixColor : Colors.grey,
            ),
          ),
          Container(width: 1, height: 16, margin: const EdgeInsets.symmetric(horizontal: 4), color: isDark ? Colors.white12 : Colors.grey[300]!),

          // 3. Saved Persistence
          Expanded(
            child: _buildStatusItem(
              label: '3. Saved',
              value: state.savedStatusText,
              color: savedColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusItem({required String label, required String value, required Color color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 8.5, color: Colors.grey, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 1),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDataChip(String label, String value, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 9.5,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white70 : Colors.black87,
              fontFamily: (label.contains('Clock') || label.contains('Serial') || label.contains('Sensitivity')) ? 'monospace' : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSourceBadge(GpsLocationSource source, bool isDark) {
    Color bg;
    Color fg;
    String label;
    switch (source) {
      case GpsLocationSource.slmInternal:
        bg = Colors.green.withValues(alpha: 0.15);
        fg = Colors.greenAccent;
        label = 'SLM Internal GPS (Primary)';
        break;
      case GpsLocationSource.phoneBleAgps:
        bg = Colors.teal.withValues(alpha: 0.15);
        fg = Colors.tealAccent;
        label = 'Phone A-GPS (BLE)';
        break;
      case GpsLocationSource.phoneHostFallback:
        bg = Colors.cyan.withValues(alpha: 0.15);
        fg = Colors.cyanAccent;
        label = 'Phone GPS (Fallback)';
        break;
      case GpsLocationSource.manualInput:
        bg = Colors.purple.withValues(alpha: 0.15);
        fg = Colors.purpleAccent;
        label = 'Manual Coordinates';
        break;
      case GpsLocationSource.none:
        bg = Colors.grey.withValues(alpha: 0.15);
        fg = Colors.grey;
        label = 'No Geotag';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}
