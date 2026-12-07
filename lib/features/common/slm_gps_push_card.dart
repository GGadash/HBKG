import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/utils/storage_service.dart';
import '../../theme/hbkg_style.dart';

/// Card for managing and pushing Main Station GPS (Slot 1) and
/// Annotation Companion GPS (AppData XML) to physical SLM.
class SlmGpsPushCard extends StatefulWidget {
  final bool compact;

  const SlmGpsPushCard({super.key, this.compact = false});

  @override
  State<SlmGpsPushCard> createState() => _SlmGpsPushCardState();
}

class _SlmGpsPushCardState extends State<SlmGpsPushCard> {
  bool _isPushingUnified = false;
  bool _isPushingMain = false;
  bool _isPushingAnnotation = false;
  bool _isAcquiring = false;
  bool _isRefreshingSlm = false;
  bool _showAdvancedChannels = false;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isConnected = appState.isConnected;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLocked = appState.isSlmGpsLocked;

    final meta = appState.metadata;
    final hasMainGps = meta.latitude != null && meta.longitude != null;
    final hasAnnotationGps = appState.annotationLat != null && appState.annotationLon != null;
    final hasHostGps = appState.hasHostGps;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isDark ? Colors.white12 : Colors.black12,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(widget.compact ? 10.0 : 14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Row
            Row(
              children: [
                const Icon(Icons.satellite_alt_rounded, size: 18, color: HbkgColors.blueSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'GPS & Geotag Push to SLM',
                    style: TextStyle(
                      fontSize: widget.compact ? 12 : 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                // Auto-Push Toggle
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Auto-Geotag',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Transform.scale(
                      scale: 0.75,
                      child: Switch(
                        value: appState.autoPushGps,
                        onChanged: (val) async {
                          await appState.setAutoPushGps(val);
                          if (context.mounted && val) {
                            StorageService.showNotification(
                              context,
                              'Auto-Geotag enabled (Syncs on connect & measurement)',
                              color: HbkgColors.greenDark,
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Description / Help banner
            if (!widget.compact) ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.blue.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Physical SLMs (HBK 2255) record GNSS coordinates outdoors. When measuring indoors, HBKG Studio pushes host device coordinates to SLM AppData and metadata slots so Enviro Noise Partner desktop maps automatically display location pushpins.',
                  style: TextStyle(fontSize: 10.5, height: 1.3),
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Physical SLM Hardware GNSS Status Box
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isLocked
                      ? HbkgColors.greenLive.withValues(alpha: 0.5)
                      : (isDark ? Colors.white10 : Colors.black12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isLocked ? Icons.check_circle : Icons.satellite_outlined,
                        size: 14,
                        color: isLocked ? HbkgColors.greenLive : Colors.amberAccent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'PHYSICAL SLM GNSS HARDWARE',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: isLocked ? HbkgColors.greenLive : Colors.amberAccent,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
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
                            mainAxisSize: MainAxisSize.min,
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
                  const SizedBox(height: 4),
                  Text(
                    isConnected
                        ? (isLocked
                            ? '🟢 Satellite Lock Active (${appState.slmGpsStatus?.clockSourceName})'
                            : '🟡 Indoors / No Satellite Fix (${appState.slmGpsStatus?.clockSourceName ?? "Internet NTP"})')
                        : '⚪ SLM Offline',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    appState.slmGpsStatus?.coordinatesFormatted ??
                        (isConnected ? 'No GNSS satellite fix recorded.' : 'Connect to SLM to check internal GNSS status.'),
                    style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Host Device Location Status Box
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: hasHostGps
                      ? HbkgColors.blueSecondary.withValues(alpha: 0.5)
                      : (isDark ? Colors.white10 : Colors.black12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 14, color: HbkgColors.blueSecondary),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'HOST DEVICE (MOBILE/PC) GEOTAG LOCATION',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: HbkgColors.blueSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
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
                                        ? 'Acquired: ${appState.metadata.gpsShort}'
                                        : 'Could not acquire IP geolocation',
                                    isError: !ok,
                                    color: ok ? HbkgColors.greenDark : Colors.redAccent,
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
                  const SizedBox(height: 4),
                  Text(
                    hasHostGps
                        ? '${appState.metadata.gpsFormatted} (±${appState.annotationGpsUncertainty.toStringAsFixed(1)}m)'
                        : 'No host coordinates set.',
                    style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Master Save / Geotag Button
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: HbkgColors.blueSecondary,
                padding: const EdgeInsets.symmetric(vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              ),
              icon: _isPushingUnified
                  ? const SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.bookmark_add_outlined, size: 15),
              label: const Text(
                'Save Host (Mobile/PC) GPS into HBKG Export Files & Geotags',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
              ),
              onPressed: (!isConnected || !hasHostGps || _isPushingUnified)
                  ? null
                  : () async {
                      setState(() => _isPushingUnified = true);
                      final ok = await appState.pushHostGpsToSlm();
                      setState(() => _isPushingUnified = false);
                      if (context.mounted) {
                        StorageService.showNotification(
                          context,
                          ok
                              ? 'Host (Mobile/PC) GPS saved into export metadata & companion geotag!'
                              : 'Failed to save Host GPS to SLM export channels',
                          isError: !ok,
                          color: ok ? HbkgColors.greenDark : Colors.redAccent,
                        );
                      }
                    },
            ),

            const SizedBox(height: 6),

            // Secondary Toggles & Action row (Wrap prevents any narrow overflow)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: appState.autoGeotagDownloadedBkc,
                      visualDensity: VisualDensity.compact,
                      onChanged: (val) {
                        if (val != null) appState.setAutoGeotagDownloadedBkc(val);
                      },
                    ),
                    const Text(
                      'Patch BKC Downloads',
                      style: TextStyle(fontSize: 10.5),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      ),
                      icon: const Icon(Icons.edit_location_alt_outlined, size: 12),
                      label: const Text('Edit', style: TextStyle(fontSize: 10.5)),
                      onPressed: () => _showEditGpsDialog(context, appState),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: Icon(
                        _showAdvancedChannels ? Icons.expand_less : Icons.tune,
                        size: 16,
                      ),
                      tooltip: 'Advanced Channel Controls (Slot 1 & AppData)',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _showAdvancedChannels = !_showAdvancedChannels),
                    ),
                  ],
                ),
              ],
            ),

            // Advanced Separate Channels (Collapsible)
            if (_showAdvancedChannels) ...[
              const Divider(height: 16),
              // Section 1: Main GPS (Slot 1)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.02),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'MAIN GPS (Slot 1)',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: HbkgColors.blueSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            hasMainGps ? meta.gpsShort : 'No Coordinates Set',
                            style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (appState.lastMainGpsPushStatus != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        appState.lastMainGpsPushStatus!,
                        style: TextStyle(
                          fontSize: 9.5,
                          color: appState.lastMainGpsPushStatus!.contains('Pushed')
                              ? HbkgColors.greenDark
                              : Colors.orangeAccent,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      ),
                      icon: _isPushingMain
                          ? const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.upload_file_outlined, size: 14),
                      label: const Text('Push Main GPS (Slot 1)', style: TextStyle(fontSize: 11)),
                      onPressed: (!isConnected || !hasMainGps || _isPushingMain)
                          ? null
                          : () async {
                              setState(() => _isPushingMain = true);
                              final ok = await appState.pushMainGpsToSlm();
                              setState(() => _isPushingMain = false);
                              if (context.mounted) {
                                StorageService.showNotification(
                                  context,
                                  ok ? 'Main GPS written to SLM Slot 1' : 'Failed to push Main GPS',
                                  isError: !ok,
                                  color: ok ? HbkgColors.greenDark : Colors.redAccent,
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 6),

              // Section 2: Annotation GPS (AppData XML)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.02),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: HbkgColors.amberWarning.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'ANNOTATION GPS (AppData XML)',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: HbkgColors.amberWarning,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            hasAnnotationGps
                                ? '${appState.annotationLat!.toStringAsFixed(4)}°, ${appState.annotationLon!.toStringAsFixed(4)}°'
                                : 'No Coordinates Set',
                            style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (appState.lastAnnotationGpsPushStatus != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        appState.lastAnnotationGpsPushStatus!,
                        style: TextStyle(
                          fontSize: 9.5,
                          color: appState.lastAnnotationGpsPushStatus!.contains('Pushed')
                              ? HbkgColors.greenDark
                              : Colors.orangeAccent,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      ),
                      icon: _isPushingAnnotation
                          ? const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.cloud_upload_outlined, size: 14),
                      label: const Text('Push Annotation GPS (AppData)', style: TextStyle(fontSize: 11)),
                      onPressed: (!isConnected || !hasAnnotationGps || _isPushingAnnotation)
                          ? null
                          : () async {
                              setState(() => _isPushingAnnotation = true);
                              final ok = await appState.pushAnnotationGpsToSlm();
                              setState(() => _isPushingAnnotation = false);
                              if (context.mounted) {
                                StorageService.showNotification(
                                  context,
                                  ok
                                      ? 'Annotation GPS uploaded to SLM AppData'
                                      : 'Failed to upload Annotation GPS',
                                  isError: !ok,
                                  color: ok ? HbkgColors.greenDark : Colors.redAccent,
                                );
                              }
                            },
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

  void _showEditGpsDialog(BuildContext context, AppState appState) {
    final meta = appState.metadata;
    final latCtrl = TextEditingController(text: meta.latitude?.toString() ?? '');
    final lonCtrl = TextEditingController(text: meta.longitude?.toString() ?? '');
    final altCtrl = TextEditingController(text: meta.altitude?.toString() ?? '');
    final uncCtrl = TextEditingController(text: appState.annotationGpsUncertainty.toString());
    final noteCtrl = TextEditingController(text: appState.annotationGpsNote);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.edit_location_alt, color: HbkgColors.blueSecondary),
            SizedBox(width: 8),
            Text('Edit GPS Coordinates & Geotag', style: TextStyle(fontSize: 15)),
          ],
        ),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Host Geotag Coordinates (Slot 1 & AppData):',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: latCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Latitude (decimal degrees, e.g. 6.900295)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: lonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Longitude (decimal degrees, e.g. 79.926210)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: altCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Altitude (meters, optional)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const Divider(height: 20),
                const Text(
                  'Annotation Geotag Options (AppData):',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: uncCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Uncertainty (meters, e.g. 5.0)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Annotation Note / Description',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final lat = double.tryParse(latCtrl.text.trim());
              final lon = double.tryParse(lonCtrl.text.trim());
              final alt = double.tryParse(altCtrl.text.trim());
              final unc = double.tryParse(uncCtrl.text.trim()) ?? 5.0;
              final note = noteCtrl.text.trim();

              if (lat != null && lon != null) {
                await appState.setGpsCoordinates(latitude: lat, longitude: lon, altitude: alt);
                appState.setAnnotationGpsCoordinates(
                  lat: lat,
                  lon: lon,
                  alt: alt,
                  uncertainty: unc,
                  note: note,
                );
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save Coordinates'),
          ),
        ],
      ),
    );
  }
}
