import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/models/acoustic_annotation.dart';
import '../../core/models/marker_model.dart';
import '../../core/utils/storage_service.dart';
import '../../theme/hbkg_style.dart';
import '../metadata/widgets/all_annotations_dialog.dart';
import 'acoustic_annotations_toolbar.dart';

/// Reusable Acoustic Event Markings Card conforming to ENP and Acoustic Standards.
/// Provides M1–M4 event marking channels, pre-delay buffer (back-erase),
/// post-delay buffer, configurable auto-flagging threshold & target category,
/// and standalone JSON/CSV export capabilities.
class AcousticMarkersCard extends StatelessWidget {
  final bool compact;
  final bool ultraCompact;

  const AcousticMarkersCard({
    super.key,
    this.compact = false,
    this.ultraCompact = false,
  });

  Future<void> _exportMarkers(BuildContext context, AppState appState) async {
    final engine = appState.markerEngine;
    if (engine.markers.isEmpty) {
      StorageService.showNotification(
        context,
        'No markers recorded yet to export.',
        icon: Icons.info_outline,
        color: HbkgColors.amberWarning,
      );
      return;
    }

    // Seal active markers at export time to freeze accurate durations
    engine.stopAllMarkers();
    final now = DateTime.now();

    final timestampStr = now.toIso8601String().replaceAll(':', '-').split('.').first;
    final baseName = '${appState.fileNamePrefix}_AcousticMarkers_$timestampStr';
    final annotations = appState.allSessionAnnotations.isNotEmpty
        ? appState.allSessionAnnotations
        : appState.annotations;

    // 1. Prepare JSON content
    final jsonContent = const JsonEncoder.withIndent('  ').convert({
      'exportTimestamp': now.toIso8601String(),
      'preDelaySeconds': engine.preDelaySeconds,
      'postDelaySeconds': engine.postDelaySeconds,
      'totalMarkers': engine.markers.length,
      'markers': engine.markers.map((m) => m.toJson()).toList(),
      if (annotations.isNotEmpty) ...{
        'totalAnnotations': annotations.length,
        'annotations': annotations.map((a) => a.toJson()).toList(),
      },
    });

    // 2. Prepare CSV content
    final csvLines = [
      AcousticMarker.csvHeader(),
      ...engine.markers.map((m) => m.toCsvRow()),
      if (annotations.isNotEmpty) ...[
        '',
        '# --- Field Survey Annotations & Observations ---',
        AcousticAnnotation.csvHeader(),
        ...annotations.map((a) => a.toCsvRow()),
      ],
    ].join('\n');

    // Save JSON sidecar
    await StorageService.saveFile(
      context: context,
      appState: appState,
      fileName: '$baseName.markers.json',
      bytes: jsonContent.codeUnits,
      subFolder: 'Markers',
      bypassFolderConfirmation: true,
    );

    // Save CSV sidecar
    if (context.mounted) {
      await StorageService.saveFile(
        context: context,
        appState: appState,
        fileName: '$baseName.markers.csv',
        bytes: csvLines.codeUnits,
        subFolder: 'Markers',
        bypassFolderConfirmation: true,
      );
    }
  }

  void _showThresholdEditDialog(BuildContext context, MarkerEngine engine) {
    final controller = TextEditingController(text: engine.autoThresholdDb.toStringAsFixed(1));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.tune, color: HbkgColors.amberWarning, size: 20),
            SizedBox(width: 8),
            Text('Auto-Flag dB Threshold', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set sound level limit in dB. When exceeded, the configured marker channel will automatically flag the event.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Threshold (dB)',
                border: OutlineInputBorder(),
                suffixText: 'dB',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [65.0, 70.0, 75.0, 80.0, 85.0].map((preset) {
                return ActionChip(
                  label: Text('${preset.toInt()} dB', style: const TextStyle(fontSize: 11)),
                  onPressed: () {
                    controller.text = preset.toStringAsFixed(1);
                  },
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(controller.text.trim());
              if (val != null && val >= 20.0 && val <= 145.0) {
                engine.autoThresholdDb = val;
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final engine = appState.markerEngine;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeCount = engine.activeMarkers.length;

    if (ultraCompact) {
      return _buildUltraCompactStrip(context, engine, appState, isDark, activeCount);
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 12.0 : 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Row
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Icon(Icons.bookmark_outline, size: 18, color: HbkgColors.greenLive),
                    const Text(
                      'Acoustic Event Markers',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: activeCount > 0
                            ? HbkgColors.amberWarning.withValues(alpha: 0.2)
                            : (isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: activeCount > 0 ? HbkgColors.amberWarning : Colors.transparent,
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        activeCount > 0 ? '$activeCount ACTIVE' : '${engine.markers.length} LOGGED',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: activeCount > 0 ? HbkgColors.amberWarning : HbkgColors.adaptiveTextSecondary(context),
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (activeCount > 0)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          visualDensity: VisualDensity.compact,
                          side: const BorderSide(color: HbkgColors.redOverload),
                        ),
                        icon: const Icon(Icons.stop, size: 13, color: HbkgColors.redOverload),
                        label: const Text('Stop All', style: TextStyle(fontSize: 10.5, color: HbkgColors.redOverload)),
                        onPressed: () {
                          engine.stopAllMarkers();
                          StorageService.showNotification(
                            context,
                            'All acoustic markers stopped.',
                            icon: Icons.stop_circle_outlined,
                          );
                        },
                      ),
                    if (engine.markers.isNotEmpty)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.delete_sweep_outlined, size: 13),
                        label: const Text('Clear', style: TextStyle(fontSize: 10.5)),
                        onPressed: () => _promptClearMarkers(context, appState, engine),
                      ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        visualDensity: VisualDensity.compact,
                        side: const BorderSide(color: Colors.white24),
                        foregroundColor: Colors.white38,
                      ),
                      icon: const Icon(Icons.cloud_sync_outlined, size: 12, color: Colors.white38),
                      label: const Text('Auto Push', style: TextStyle(fontSize: 10, color: Colors.white38)),
                      onPressed: () {
                        StorageService.showNotification(
                          context,
                          'SLM Auto Marker Push is not supported by Web-XI firmware API. Markers are recorded locally and exported via .markers.json / .markers.csv sidecars.',
                          icon: Icons.cloud_off,
                          color: HbkgColors.amberWarning,
                        );
                      },
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        visualDensity: VisualDensity.compact,
                        side: const BorderSide(color: Colors.white24),
                        foregroundColor: Colors.white38,
                      ),
                      icon: const Icon(Icons.cloud_upload_outlined, size: 12, color: Colors.white38),
                      label: const Text('Manual Push', style: TextStyle(fontSize: 10, color: Colors.white38)),
                      onPressed: () {
                        StorageService.showNotification(
                          context,
                          'SLM Manual Marker Push is not supported by Web-XI firmware API. Markers are recorded locally and exported via .markers.json / .markers.csv sidecars.',
                          icon: Icons.cloud_off,
                          color: HbkgColors.amberWarning,
                        );
                      },
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.edit_note, size: 13, color: HbkgColors.greenLive),
                      label: const Text('Labels', style: TextStyle(fontSize: 10.5)),
                      onPressed: () => _showEditLabelsDialog(context, engine),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.file_download_outlined, size: 13),
                      label: const Text('Export', style: TextStyle(fontSize: 10.5)),
                      onPressed: () => _exportMarkers(context, appState),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Pre-delay and Post-delay selectors
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Pre-Delay: ', style: TextStyle(fontSize: 10.5, color: HbkgColors.adaptiveTextSecondary(context))),
                      DropdownButton<int>(
                        value: engine.preDelaySeconds,
                        isDense: true,
                        underline: const SizedBox(),
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextPrimary(context)),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('0s')),
                          DropdownMenuItem(value: 3, child: Text('3s')),
                          DropdownMenuItem(value: 5, child: Text('5s (Default)')),
                          DropdownMenuItem(value: 7, child: Text('7s')),
                          DropdownMenuItem(value: 10, child: Text('10s')),
                        ],
                        onChanged: (val) {
                          if (val != null) engine.preDelaySeconds = val;
                        },
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Post-Delay: ', style: TextStyle(fontSize: 10.5, color: HbkgColors.adaptiveTextSecondary(context))),
                      DropdownButton<int>(
                        value: engine.postDelaySeconds,
                        isDense: true,
                        underline: const SizedBox(),
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextPrimary(context)),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('0s')),
                          DropdownMenuItem(value: 1, child: Text('1s (Default)')),
                          DropdownMenuItem(value: 2, child: Text('2s')),
                          DropdownMenuItem(value: 3, child: Text('3s')),
                          DropdownMenuItem(value: 5, child: Text('5s')),
                        ],
                        onChanged: (val) {
                          if (val != null) engine.postDelaySeconds = val;
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Split Marker & Field Annotation Control Bar (M1–M4 on Left, Big Annotation Button on Right)
            LayoutBuilder(
              builder: (context, constraints) {
                final bool isNarrow = constraints.maxWidth < 680;

                final markerButtonsRow = Row(
                  children: [
                    Expanded(
                      child: _buildSmallMarkerButton(
                        category: MarkerCategory.m1,
                        label: engine.getLabel(MarkerCategory.m1),
                        shortCode: 'M1',
                        color: MarkerCategory.m1.color,
                        isActive: engine.isCategoryActive(MarkerCategory.m1),
                        elapsedSeconds: engine.getActiveElapsedSeconds(MarkerCategory.m1),
                        onTap: () => engine.toggleMarker(MarkerCategory.m1),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: _buildSmallMarkerButton(
                        category: MarkerCategory.m2,
                        label: engine.getLabel(MarkerCategory.m2),
                        shortCode: 'M2',
                        color: MarkerCategory.m2.color,
                        isActive: engine.isCategoryActive(MarkerCategory.m2),
                        elapsedSeconds: engine.getActiveElapsedSeconds(MarkerCategory.m2),
                        onTap: () => engine.toggleMarker(MarkerCategory.m2),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: _buildSmallMarkerButton(
                        category: MarkerCategory.m3,
                        label: engine.getLabel(MarkerCategory.m3),
                        shortCode: 'M3',
                        color: MarkerCategory.m3.color,
                        isActive: engine.isCategoryActive(MarkerCategory.m3),
                        elapsedSeconds: engine.getActiveElapsedSeconds(MarkerCategory.m3),
                        onTap: () => engine.toggleMarker(MarkerCategory.m3),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: _buildSmallMarkerButton(
                        category: MarkerCategory.exclude,
                        label: engine.getLabel(MarkerCategory.exclude),
                        shortCode: 'M4',
                        color: MarkerCategory.exclude.color,
                        isActive: engine.isCategoryActive(MarkerCategory.exclude),
                        elapsedSeconds: engine.getActiveElapsedSeconds(MarkerCategory.exclude),
                        onTap: () => engine.toggleMarker(MarkerCategory.exclude),
                      ),
                    ),
                  ],
                );

                if (isNarrow) {
                  return Column(
                    children: [
                      markerButtonsRow,
                      const SizedBox(height: 6),
                      _buildAnnotationButtonsRightSection(context, appState, isDark, isFullWidth: true),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(
                      child: markerButtonsRow,
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 1.2,
                      height: 38,
                      color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
                    ),
                    const SizedBox(width: 8),
                    _buildAnnotationButtonsRightSection(context, appState, isDark),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),

            // Auto-Flagging Row with Configurable Threshold and Marker Category
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.02) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: Switch(
                              value: engine.autoFlaggingEnabled,
                              onChanged: (val) => engine.autoFlaggingEnabled = val,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text('Auto-Flag: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          DropdownButton<String>(
                            value: engine.autoMetric,
                            isDense: true,
                            underline: const SizedBox(),
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: HbkgColors.amberWarning),
                            items: const [
                              DropdownMenuItem(value: 'LAmax', child: Text('LAmax')),
                              DropdownMenuItem(value: 'LCmax', child: Text('LCmax')),
                              DropdownMenuItem(value: 'LZmax', child: Text('LZmax')),
                              DropdownMenuItem(value: 'LCpeak', child: Text('LCpeak')),
                            ],
                            onChanged: (val) {
                              if (val != null) engine.autoMetric = val;
                            },
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: () => _showThresholdEditDialog(context, engine),
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.amber, width: 0.8),
                          ),
                          child: Text(
                            '≥ ${engine.autoThresholdDb.toStringAsFixed(1)} dB ✎',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.amber),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Target: ', style: TextStyle(fontSize: 10, color: HbkgColors.adaptiveTextSecondary(context))),
                          DropdownButton<MarkerCategory>(
                            value: engine.autoCategory,
                            isDense: true,
                            underline: const SizedBox(),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: engine.autoCategory.color,
                            ),
                            items: const [
                              DropdownMenuItem(value: MarkerCategory.m1, child: Text('M1 (General)')),
                              DropdownMenuItem(value: MarkerCategory.m2, child: Text('M2 (Source)')),
                              DropdownMenuItem(value: MarkerCategory.m3, child: Text('M3 (Secondary)')),
                              DropdownMenuItem(value: MarkerCategory.exclude, child: Text('M4 (Exclude)')),
                            ],
                            onChanged: (val) {
                              if (val != null) engine.autoCategory = val;
                            },
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Hold: ', style: TextStyle(fontSize: 10, color: HbkgColors.adaptiveTextSecondary(context))),
                          DropdownButton<int>(
                            value: engine.autoHoldSeconds,
                            isDense: true,
                            underline: const SizedBox(),
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextPrimary(context)),
                            items: const [
                              DropdownMenuItem(value: 1, child: Text('1s')),
                              DropdownMenuItem(value: 3, child: Text('3s')),
                              DropdownMenuItem(value: 5, child: Text('5s')),
                              DropdownMenuItem(value: 10, child: Text('10s')),
                            ],
                            onChanged: (val) {
                              if (val != null) engine.autoHoldSeconds = val;
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUltraCompactStrip(
    BuildContext context,
    MarkerEngine engine,
    AppState appState,
    bool isDark,
    int activeCount,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bookmark_outline, size: 14, color: HbkgColors.greenLive),
              const SizedBox(width: 3),
              Text(
                'Markers: ',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextSecondary(context)),
              ),
            ],
          ),
          _buildTinyMarkerBtn(engine, MarkerCategory.m1, 'M1', MarkerCategory.m1.color),
          _buildTinyMarkerBtn(engine, MarkerCategory.m2, 'M2', MarkerCategory.m2.color),
          _buildTinyMarkerBtn(engine, MarkerCategory.m3, 'M3', MarkerCategory.m3.color),
          _buildTinyMarkerBtn(engine, MarkerCategory.exclude, 'M4', MarkerCategory.exclude.color),
          if (activeCount > 0)
            InkWell(
              onTap: () {
                engine.stopAllMarkers();
                StorageService.showNotification(context, 'All acoustic markers stopped.', icon: Icons.stop_circle_outlined);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: HbkgColors.redOverload.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: HbkgColors.redOverload, width: 0.8),
                ),
                child: const Text('Stop', style: TextStyle(fontSize: 9.5, color: HbkgColors.redOverload, fontWeight: FontWeight.bold)),
              ),
            ),
          if (engine.markers.isNotEmpty)
            Tooltip(
              message: 'Clear All Markers from Memory',
              child: InkWell(
                onTap: () {
                  engine.clear();
                  StorageService.showNotification(context, 'All markers cleared.', icon: Icons.delete_outline);
                },
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.white24, width: 0.8),
                  ),
                  child: const Text('Clear', style: TextStyle(fontSize: 9.5, color: Colors.white70)),
                ),
              ),
            ),
          Tooltip(
            message: 'Push Markers to SLM (Auto Push - not supported by Web-XI firmware)',
            child: InkWell(
              onTap: () {
                StorageService.showNotification(
                  context,
                  'SLM Auto Marker Push is not supported by Web-XI firmware API. Markers are recorded locally and exported via .markers.json / .markers.csv sidecars.',
                  icon: Icons.cloud_off,
                  color: HbkgColors.amberWarning,
                );
              },
              borderRadius: BorderRadius.circular(4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.white24, width: 0.8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_sync_outlined, size: 10, color: Colors.white38),
                    SizedBox(width: 2),
                    Text('Auto', style: TextStyle(fontSize: 9, color: Colors.white38)),
                  ],
                ),
              ),
            ),
          ),
          Tooltip(
            message: 'Push Markers to SLM (Manual Push - not supported by Web-XI firmware)',
            child: InkWell(
              onTap: () {
                StorageService.showNotification(
                  context,
                  'SLM Manual Marker Push is not supported by Web-XI firmware API. Markers are recorded locally and exported via .markers.json / .markers.csv sidecars.',
                  icon: Icons.cloud_off,
                  color: HbkgColors.amberWarning,
                );
              },
              borderRadius: BorderRadius.circular(4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.white24, width: 0.8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_upload_outlined, size: 10, color: Colors.white38),
                    SizedBox(width: 2),
                    Text('Manual', style: TextStyle(fontSize: 9, color: Colors.white38)),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.file_download_outlined, size: 14),
            tooltip: 'Export Markers (.json & .csv)',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
            onPressed: () => _exportMarkers(context, appState),
          ),
        ],
      ),
    );
  }

  Widget _buildTinyMarkerBtn(MarkerEngine engine, MarkerCategory cat, String code, Color color) {
    final isActive = engine.isCategoryActive(cat);
    final elapsed = engine.getActiveElapsedSeconds(cat);
    final label = engine.getLabel(cat);
    return Tooltip(
      message: '$label (Click to toggle, pre-delay ${engine.preDelaySeconds}s)${isActive ? " [Active ${elapsed}s]" : ""}',
      child: InkWell(
        onTap: () => engine.toggleMarker(cat),
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: isActive && elapsed > 0 ? 46 : 32,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive ? color : color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color, width: isActive ? 1.5 : 1.0),
          ),
          child: Text(
            isActive && elapsed > 0 ? '$code ${elapsed}s' : code,
            style: TextStyle(
              fontSize: isActive && elapsed > 0 ? 8.5 : 10,
              fontWeight: FontWeight.bold,
              color: isActive ? Colors.white : color,
            ),
          ),
        ),
      ),
    );
  }

  void _showEditLabelsDialog(BuildContext context, MarkerEngine engine) {
    final controllers = {
      MarkerCategory.m1: TextEditingController(text: engine.getLabel(MarkerCategory.m1)),
      MarkerCategory.m2: TextEditingController(text: engine.getLabel(MarkerCategory.m2)),
      MarkerCategory.m3: TextEditingController(text: engine.getLabel(MarkerCategory.m3)),
      MarkerCategory.exclude: TextEditingController(text: engine.getLabel(MarkerCategory.exclude)),
    };

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.edit_note, color: HbkgColors.greenLive, size: 20),
            SizedBox(width: 8),
            Text('Edit Marker Category Labels', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Customize names for M1–M4 channels. Default ENP acoustic labels are Ambient, Residual, Background, and Exclude.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              ...[
                MarkerCategory.m1,
                MarkerCategory.m2,
                MarkerCategory.m3,
                MarkerCategory.exclude,
              ].map((cat) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: TextField(
                    controller: controllers[cat],
                    decoration: InputDecoration(
                      labelText: '${cat.shortCode} Channel Label',
                      prefixIcon: Container(
                        width: 12,
                        height: 12,
                        margin: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cat.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              engine.resetLabelsToDefault();
              Navigator.pop(ctx);
            },
            child: const Text('Reset to Defaults'),
          ),
          FilledButton(
            onPressed: () {
              controllers.forEach((cat, ctrl) {
                engine.setLabel(cat, ctrl.text);
              });
              Navigator.pop(ctx);
            },
            child: const Text('Save Labels'),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallMarkerButton({
    required MarkerCategory category,
    required String label,
    required String shortCode,
    required Color color,
    required bool isActive,
    int elapsedSeconds = 0,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
          decoration: BoxDecoration(
            color: isActive ? color.withValues(alpha: 0.9) : color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color, width: isActive ? 1.8 : 1.0),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isActive ? Colors.white : color,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      shortCode,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: isActive ? Colors.white : color,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 1),
              Text(
                isActive
                    ? (elapsedSeconds > 0 ? '${elapsedSeconds}s ON' : 'ACTIVE')
                    : (label.contains(':') ? label.split(':').last.trim() : label),
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w600,
                  color: isActive ? Colors.white70 : color.withValues(alpha: 0.9),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnnotationButtonsRightSection(
    BuildContext context,
    AppState appState,
    bool isDark, {
    bool isFullWidth = false,
  }) {
    final totalSessionCount = appState.allSessionAnnotations.length;

    final viewAllBtn = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => showDialog(
          context: context,
          builder: (_) => const AllAnnotationsDialog(),
        ),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
              width: 0.8,
            ),
          ),
          alignment: Alignment.center,
          child: Tooltip(
            message: 'View All Field Annotations & 90-Day Archive',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.list_alt, size: 16, color: HbkgColors.greenLive),
                if (totalSessionCount > 0) ...[
                  const SizedBox(width: 4),
                  Text(
                    '$totalSessionCount',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: HbkgColors.greenLive,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AcousticAnnotationsToolbar(
          appState: appState,
          isCompact: compact || (isFullWidth && MediaQuery.of(context).size.width < 500),
        ),
        viewAllBtn,
      ],
    );
  }

  void _promptClearMarkers(BuildContext context, AppState appState, MarkerEngine engine) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Acoustic Markers'),
        content: const Text(
          'Do you want to archive current acoustic markers before clearing, or discard them completely from active session memory?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Discard & Clear'),
            onPressed: () {
              Navigator.of(ctx).pop();
              engine.clear();
              StorageService.showNotification(
                context,
                'Acoustic markers discarded.',
                icon: Icons.delete_outline,
              );
            },
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: HbkgColors.greenDark),
            child: const Text('Save & Clear'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await appState.archiveAndClearCurrentMarkers(
                reason: 'User manual clear with archive',
                context: context,
              );
            },
          ),
        ],
      ),
    );
  }
}
