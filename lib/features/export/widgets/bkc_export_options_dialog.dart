import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/services/enp_project_export_service.dart';
import '../../../core/services/marker_bkc_service.dart';
import '../../../core/services/gps_geotag_service.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';

/// Modal dialog for configuring BKC export, GPS preservation vs overwrite,
/// companion bundling (metadata.xml, setup.xml, system.xml, markers.bkc),
/// and 1-tap Enviro Noise Partner (.enp) / Noise Partner (.np) container export.
class BkcExportOptionsDialog extends StatefulWidget {
  final String baseName;
  final Uint8List rawBkcBytes;
  final Uint8List? metadataXml;
  final Uint8List? setupXml;
  final Uint8List? systemXml;

  const BkcExportOptionsDialog({
    super.key,
    required this.baseName,
    required this.rawBkcBytes,
    this.metadataXml,
    this.setupXml,
    this.systemXml,
  });

  static Future<void> show(
    BuildContext context, {
    required String baseName,
    required Uint8List rawBkcBytes,
    Uint8List? metadataXml,
    Uint8List? setupXml,
    Uint8List? systemXml,
  }) {
    return showDialog(
      context: context,
      builder: (ctx) => BkcExportOptionsDialog(
        baseName: baseName,
        rawBkcBytes: rawBkcBytes,
        metadataXml: metadataXml,
        setupXml: setupXml,
        systemXml: systemXml,
      ),
    );
  }

  @override
  State<BkcExportOptionsDialog> createState() => _BkcExportOptionsDialogState();
}

class _BkcExportOptionsDialogState extends State<BkcExportOptionsDialog> {
  bool _overwriteSlmGps = false; // Default: FALSE (Preserve SLM GPS intact)
  bool _pushHostGpsToMetadata = true; // Default: TRUE
  bool _bundleCompanions = true; // Default: TRUE
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasNativeGps = GpsGeotagService.hasValidGps(widget.rawBkcBytes);
    final nativeCoords = GpsGeotagService.readGpsCoordinates(widget.rawBkcBytes);

    final hostLat = appState.metadata.latitude;
    final hostLon = appState.metadata.longitude;
    final hostAlt = appState.metadata.altitude;

    final outputBkcName = _overwriteSlmGps
        ? '${widget.baseName}-GPS-HBKG.total.bkc'
        : '${widget.baseName}-HBKG.total.bkc';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Padding(
          padding: const EdgeInsets.all(22.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: HbkgColors.greenLive.withValues(alpha: 0.15),
                    child: const Icon(Icons.folder_zip, color: HbkgColors.greenLive, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'BKC Export & Geotag Packaging',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Configure GPS preservation, companion XML bundling & project export.',
                          style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // File & Native GPS Status Box
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.description_outlined, size: 14),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Source File: ${widget.baseName}.total.bkc (${(widget.rawBkcBytes.length / 1024).toStringAsFixed(1)} KB)',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          hasNativeGps ? Icons.gps_fixed : Icons.gps_not_fixed,
                          size: 14,
                          color: hasNativeGps ? Colors.green : Colors.amber,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          hasNativeGps && nativeCoords != null
                              ? 'SLM Hardware GPS: ${nativeCoords["latitude"]!.toStringAsFixed(6)}°, ${nativeCoords["longitude"]!.toStringAsFixed(6)}° (Valid Lock)'
                              : 'SLM Hardware GPS: --- (No Lock / -DBL_MAX)',
                          style: TextStyle(
                            fontSize: 11,
                            color: hasNativeGps ? Colors.green : Colors.amber,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Checkbox 1: Overwrite SLM GPS
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: _overwriteSlmGps,
                onChanged: (val) => setState(() => _overwriteSlmGps = val ?? false),
                title: const Text(
                  'Overwrite SLM GPS with Host / Mobile GPS',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Preserves SLM native GPS by default. When checked, in-place patches Host GPS (${hostLat?.toStringAsFixed(4) ?? "---"}, ${hostLon?.toStringAsFixed(4) ?? "---"}${hostAlt != null ? ', ${hostAlt.toStringAsFixed(0)}m' : ''}) into binary Sequences 141 & 142 for map display in Enviro Noise Partner.',
                  style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                ),
              ),
              const Divider(height: 16),

              // Checkbox 2: Push Host GPS to Metadata Slot 1
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: _pushHostGpsToMetadata,
                onChanged: (val) => setState(() => _pushHostGpsToMetadata = val ?? true),
                title: const Text(
                  'Include Host GPS in Metadata Slot 1 (metadata.xml)',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Records Host/Phone geolocation in companion metadata.xml without altering SLM raw hardware measurement sequences.',
                  style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                ),
              ),
              const Divider(height: 16),

              // Checkbox 3: Bundle Companion Files
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: _bundleCompanions,
                onChanged: (val) => setState(() => _bundleCompanions = val ?? true),
                title: const Text(
                  'Bundle Companion Files (metadata, setup, system, markers)',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Generates complete companion package so the measurement is fully self-contained for NAS ingest and PC software import.',
                  style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                ),
              ),
              const SizedBox(height: 12),

              // Output Filename Preview
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black26 : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    const Text('Export Target: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    Expanded(
                      child: Text(
                        outputBkcName,
                        style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace', color: HbkgColors.greenLive, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Action Buttons
              if (_isProcessing)
                const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()))
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.archive_outlined, size: 16),
                      label: const Text('Export .np Project', style: TextStyle(fontSize: 12)),
                      onPressed: () => _exportAsProjectContainer(isNoisePartner: true, appState: appState),
                    ),
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.map_outlined, size: 16),
                      label: const Text('Export .enp Project', style: TextStyle(fontSize: 12)),
                      onPressed: () => _exportAsProjectContainer(isNoisePartner: false, appState: appState),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: HbkgColors.greenDark),
                      icon: const Icon(Icons.download, size: 16),
                      label: const Text('Save BKC Bundle', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      onPressed: () => _saveBkcBundle(appState),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveBkcBundle(AppState appState) async {
    setState(() => _isProcessing = true);
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final targetDir = Directory(p.join(docsDir.path, 'HBKG', 'Exports'));
      if (!targetDir.existsSync()) targetDir.createSync(recursive: true);

      final file = await EnpProjectExportService.bundleBkcWithCompanions(
        baseName: widget.baseName,
        bkcBytes: widget.rawBkcBytes,
        destinationDir: targetDir,
        overwriteSlmGps: _overwriteSlmGps,
        hostLatitude: appState.metadata.latitude,
        hostLongitude: appState.metadata.longitude,
        hostAltitude: appState.metadata.altitude,
        metadata: appState.metadata,
        serialNumber: appState.isConnected ? appState.deviceInfo.serialNumber : '2255-100868',
        markersBkc: appState.markerEngine.markers.isNotEmpty
            ? MarkerBkcService.generateMarkersBkc(
                markers: appState.markerEngine.markers,
                measurementStartTime: appState.liveData?.measurementStartTime ?? DateTime.now(),
              )
            : null,
      );

      if (mounted) {
        Navigator.pop(context);
        StorageService.showNotification(
          context,
          'Saved BKC bundle to: ${file?.path ?? targetDir.path}',
          icon: Icons.check_circle_outline,
          color: HbkgColors.greenDark,
        );
      }
    } catch (e) {
      if (mounted) {
        StorageService.showNotification(
          context,
          'Export error: $e',
          color: HbkgColors.redOverload,
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _exportAsProjectContainer({required bool isNoisePartner, required AppState appState}) async {
    setState(() => _isProcessing = true);
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final targetDir = Directory(p.join(docsDir.path, 'HBKG', 'Projects'));
      if (!targetDir.existsSync()) targetDir.createSync(recursive: true);

      Uint8List bkcData = widget.rawBkcBytes;
      if (_overwriteSlmGps && appState.metadata.latitude != null && appState.metadata.longitude != null) {
        bkcData = GpsGeotagService.patchBkcGps(
          widget.rawBkcBytes,
          latitude: appState.metadata.latitude!,
          longitude: appState.metadata.longitude!,
          altitude: appState.metadata.altitude ?? 0.0,
        );
      }

      final entry = EnpMeasurementEntry(
        index: 1,
        name: '${appState.isConnected ? appState.deviceInfo.serialNumber : "2255-100868"} 01',
        guid: '00000000-0000-4000-8000-${DateTime.now().millisecondsSinceEpoch.toRadixString(16).padLeft(12, "0")}',
        startTime: DateTime.now(),
        serialNumber: appState.isConnected ? appState.deviceInfo.serialNumber : '2255-100868',
        markersBkc: appState.markerEngine.markers.isNotEmpty
            ? MarkerBkcService.generateMarkersBkc(
                markers: appState.markerEngine.markers,
                measurementStartTime: appState.liveData?.measurementStartTime ?? DateTime.now(),
              )
            : null,
        bkcBytes: bkcData,
        metadataXml: widget.metadataXml,
        setupXml: widget.setupXml,
        systemXml: widget.systemXml,
      );

      final projectName = appState.metadata.project.isNotEmpty ? appState.metadata.project : 'HBKG_${widget.baseName}';
      final file = await EnpProjectExportService.exportProjectContainer(
        projectName: projectName,
        measurements: [entry],
        outputDirectory: targetDir,
        isNoisePartner: isNoisePartner,
      );

      if (mounted) {
        Navigator.pop(context);
        StorageService.showNotification(
          context,
          'Exported ${isNoisePartner ? "Noise Partner (.np)" : "Enviro Noise Partner (.enp)"} to: ${file?.path ?? targetDir.path}',
          icon: Icons.check_circle_outline,
          color: HbkgColors.greenDark,
        );
      }
    } catch (e) {
      if (mounted) {
        StorageService.showNotification(
          context,
          'Project export error: $e',
          color: HbkgColors.redOverload,
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }
}
