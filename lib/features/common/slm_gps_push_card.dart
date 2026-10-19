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
  bool _isPushingMain = false;
  bool _isPushingAnnotation = false;
  bool _isAcquiring = false;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isConnected = appState.isConnected;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final meta = appState.metadata;
    final hasMainGps = meta.latitude != null && meta.longitude != null;
    final hasAnnotationGps = appState.annotationLat != null && appState.annotationLon != null;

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
                      'Auto-Push',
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
                              'Auto-Push enabled (Syncs on connect & start)',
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

            // Description / Help banner (non-compact or expandable)
            if (!widget.compact) ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.blue.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Distinguishes 2 GPS channels per HBK standards:\n'
                  '• Main GPS: Native station coordinates embedded into Slot 1 & .bkc files.\n'
                  '• Annotation GPS: Companion geotag stored in AppData matching ENP/NP mobile uploads.',
                  style: TextStyle(fontSize: 10.5, height: 1.3),
                ),
              ),
              const SizedBox(height: 10),
            ],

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
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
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
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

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
                          'ANNOTATION GPS (AppData)',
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
                              ? '${appState.annotationLat!.toStringAsFixed(4)}°, ${appState.annotationLon!.toStringAsFixed(4)}° (±${appState.annotationGpsUncertainty.toStringAsFixed(1)}m)'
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
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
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
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Acquire & Edit Coordinates Toolbar
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    ),
                    icon: _isAcquiring
                        ? const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.gps_fixed, size: 13),
                    label: const Text('Acquire Location', style: TextStyle(fontSize: 10.5)),
                    onPressed: _isAcquiring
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
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  ),
                  icon: const Icon(Icons.edit_location_alt_outlined, size: 13),
                  label: const Text('Edit', style: TextStyle(fontSize: 10.5)),
                  onPressed: () => _showEditGpsDialog(context, appState),
                ),
              ],
            ),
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
                  'Main Station Coordinates (Slot 1):',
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
