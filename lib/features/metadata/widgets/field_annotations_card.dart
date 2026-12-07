import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/models/acoustic_annotation.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import '../../common/acoustic_annotations_toolbar.dart';
import 'all_annotations_dialog.dart';
import 'annotation_quickparts_bar.dart';

/// Field Survey Annotations Card placed at the top of the Metadata screen.
/// Supports ENP / Web-XI annotation types:
/// - Text Note: Fully functional with local persistence & Web-XI upload to physical SLM.
/// - Voice, Photo, Video: Informative placeholder buttons for planned v2.1 release.
class FieldAnnotationsCard extends StatelessWidget {
  final bool isMobile;

  const FieldAnnotationsCard({
    super.key,
    this.isMobile = false,
  });

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final annotations = appState.annotations;
    final isConnected = appState.isConnected;

    final textCount = annotations.where((a) => a.type == AnnotationType.text).length;
    final voiceCount = annotations.where((a) => a.type == AnnotationType.voice).length;
    final photoCount = annotations.where((a) => a.type == AnnotationType.photo).length;
    final videoCount = annotations.where((a) => a.type == AnnotationType.video).length;
    final unsyncedCount = annotations.where((a) => !a.isSyncedToSlm).length;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 14.0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
          width: 0.8,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Header Bar with Title and Hardware Sync Status
            Wrap(
              spacing: 6,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: HbkgColors.greenLive.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Icon(Icons.edit_note, color: HbkgColors.greenLive, size: 16),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'ANNOTATIONS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        'ENP/Web-XI',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                          color: HbkgColors.adaptiveTextSecondary(context),
                        ),
                      ),
                    ),
                  ],
                ),
                // Sync status indicator badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: !isConnected
                        ? Colors.white10
                        : (unsyncedCount > 0
                            ? HbkgColors.amberWarning.withValues(alpha: 0.15)
                            : HbkgColors.greenLive.withValues(alpha: 0.15)),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: !isConnected
                          ? Colors.white24
                          : (unsyncedCount > 0 ? HbkgColors.amberWarning : HbkgColors.greenLive),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        !isConnected
                            ? Icons.cloud_off
                            : (unsyncedCount > 0 ? Icons.cloud_upload_outlined : Icons.cloud_done),
                        size: 11,
                        color: !isConnected
                            ? Colors.white60
                            : (unsyncedCount > 0 ? HbkgColors.amberWarning : HbkgColors.greenLive),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        !isConnected
                            ? 'OFFLINE'
                            : (unsyncedCount > 0 ? '$unsyncedCount UNSYNCED' : 'SLM SYNCED'),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: !isConnected
                              ? Colors.white60
                              : (unsyncedCount > 0 ? HbkgColors.amberWarning : HbkgColors.greenLive),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Timestamped & geotagged field notes uploaded to SLM internal memory (/AppData)',
              style: TextStyle(
                fontSize: 10.5,
                color: HbkgColors.adaptiveTextSecondary(context),
              ),
            ),

            const SizedBox(height: 12),

            // 2. Summary Counters & Action Buttons Wrap
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Total Count Badge
                _buildCountChip(
                  context: context,
                  label: '${annotations.length} Total',
                  icon: Icons.notes,
                  color: HbkgColors.blueSecondary,
                ),
                _buildCountChip(
                  context: context,
                  label: '$textCount Text',
                  icon: Icons.text_snippet_outlined,
                  color: AnnotationType.text.color,
                ),
                _buildCountChip(
                  context: context,
                  label: '$voiceCount Voice',
                  icon: Icons.mic_none,
                  color: AnnotationType.voice.color,
                ),
                _buildCountChip(
                  context: context,
                  label: '$photoCount Photo',
                  icon: Icons.camera_alt_outlined,
                  color: AnnotationType.photo.color,
                ),
                _buildCountChip(
                  context: context,
                  label: '$videoCount Video',
                  icon: Icons.videocam_outlined,
                  color: AnnotationType.video.color,
                ),
                if (appState.archivedAnnotationsCount > 0)
                  _buildCountChip(
                    context: context,
                    label: '${appState.archivedAnnotationsCount} Archived (90d)',
                    icon: Icons.archive_outlined,
                    color: Colors.purpleAccent,
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // 3. Main Action Buttons Row (5 Dedicated Buttons + Auto Push + View All)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AcousticAnnotationsToolbar(
                  appState: appState,
                  isCompact: false,
                ),

                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Auto Push to SLM Toggle Chip
                    InkWell(
                      onTap: () => appState.setAutoPushAnnotations(!appState.autoPushAnnotations),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: appState.autoPushAnnotations
                              ? HbkgColors.greenLive.withValues(alpha: 0.15)
                              : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04)),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: appState.autoPushAnnotations ? HbkgColors.greenLive : (isDark ? Colors.white10 : Colors.black12),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              appState.autoPushAnnotations ? Icons.cloud_sync : Icons.cloud_off_outlined,
                              size: 13,
                              color: appState.autoPushAnnotations ? HbkgColors.greenLive : Colors.white38,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Auto Push: ${appState.autoPushAnnotations ? "ON" : "OFF"}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: appState.autoPushAnnotations ? HbkgColors.greenLive : HbkgColors.adaptiveTextSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Push Unsynced Button
                    if (unsyncedCount > 0)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                          visualDensity: VisualDensity.compact,
                          side: const BorderSide(color: HbkgColors.amberWarning, width: 0.9),
                          foregroundColor: HbkgColors.amberWarning,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        icon: const Icon(Icons.cloud_upload, size: 14, color: HbkgColors.amberWarning),
                        label: Text(
                          'Push ($unsyncedCount)',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        onPressed: isConnected
                            ? () => appState.pushAllUnsyncedAnnotations(context: context)
                            : () => StorageService.showNotification(
                                  context,
                                  'Connect sound level meter to push annotations.',
                                  icon: Icons.warning_amber,
                                  isError: true,
                                ),
                      ),

                    // View All Annotations Dialog Button
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      icon: const Icon(Icons.list_alt, size: 14),
                      label: Text(
                        'View All (${annotations.length})',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => showDialog(
                        context: context,
                        builder: (ctx) => const AllAnnotationsDialog(),
                      ),
                    ),

                    // Clear Annotations Button
                    if (annotations.isNotEmpty)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          visualDensity: VisualDensity.compact,
                          foregroundColor: HbkgColors.amberWarning,
                          side: const BorderSide(color: HbkgColors.amberWarning, width: 1.0),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        icon: const Icon(Icons.cleaning_services_outlined, size: 14),
                        label: const Text(
                          'Clear Active',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                        ),
                        onPressed: () => _confirmClearAnnotations(context, appState),
                      ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 10),

            // 4. Recent Annotations Preview (Last 2-3 items)
            if (annotations.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.02) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 16, color: HbkgColors.blueSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No field annotations logged yet. Click "Add Text Note" to log site conditions, acoustic sources, or surveyor observations.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: HbkgColors.adaptiveTextSecondary(context),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'RECENT OBSERVATIONS (${annotations.length > 3 ? "3 of ${annotations.length}" : "${annotations.length}"})',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: HbkgColors.adaptiveTextSecondary(context),
                    ),
                  ),
                  if (annotations.length > 3)
                    InkWell(
                      onTap: () => showDialog(
                        context: context,
                        builder: (ctx) => const AllAnnotationsDialog(),
                      ),
                      child: const Text(
                        'View All →',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: HbkgColors.blueSecondary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Column(
                children: annotations.reversed.take(3).map((annot) {
                  return _buildRecentItemTile(context, annot, appState, isDark);
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCountChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? color.withValues(alpha: 0.12) : color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 0.6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentItemTile(
    BuildContext context,
    AcousticAnnotation annot,
    AppState appState,
    bool isDark,
  ) {
    final timeStr = _formatTimestamp(annot.deviceTimestamp);
    final gpsStr = annot.hasCoordinates ? annot.gpsFormatted : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Index Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: annot.type.color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              '#${annot.index}',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: annot.type.color,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Content & Metadata
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '${annot.type.emoji} ${annot.type.label}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeStr,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: HbkgColors.adaptiveTextSecondary(context),
                      ),
                    ),
                    if (annot.elapsedSeconds != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '+${annot.elapsedSeconds!.toStringAsFixed(1)}s',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: HbkgColors.blueSecondary,
                        ),
                      ),
                    ],
                    const Spacer(),
                    // Sync Status Icon
                    Icon(
                      annot.isSyncedToSlm ? Icons.cloud_done : Icons.cloud_off,
                      size: 13,
                      color: annot.isSyncedToSlm ? HbkgColors.greenLive : Colors.white38,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  annot.text,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: HbkgColors.adaptiveTextPrimary(context),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (gpsStr != null) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 11, color: HbkgColors.blueSecondary),
                      const SizedBox(width: 3),
                      Text(
                        gpsStr,
                        style: TextStyle(
                          fontSize: 10,
                          color: HbkgColors.adaptiveTextSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Quick Action Icons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!annot.isSyncedToSlm && appState.isConnected)
                IconButton(
                  icon: const Icon(Icons.cloud_upload_outlined, size: 16),
                  tooltip: 'Push to SLM',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => appState.pushAnnotationToSlm(annot, context: context),
                ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 16),
                tooltip: 'Edit Note',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => showEditAnnotationDialog(context, appState, annot),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmClearAnnotations(BuildContext context, AppState appState) {
    showClearAnnotationsDialog(context, appState);
  }

  String _formatTimestamp(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm:$ss';
  }
}

/// Prompts user to confirm clearing active field annotations, offering options to Save & Clear or Clear without Saving.
void showClearAnnotationsDialog(BuildContext context, AppState appState) {
  final count = appState.annotations.length;
  if (count == 0) {
    StorageService.showNotification(
      context,
      'No active annotations to clear.',
      icon: Icons.info_outline,
    );
    return;
  }

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.cleaning_services_outlined, color: HbkgColors.amberWarning, size: 20),
          SizedBox(width: 8),
          Text('Clear Field Annotations'),
        ],
      ),
      content: Text(
        'You have $count active field annotation(s).\n\n'
        'Would you like to save them to the historical archive before clearing, or clear without saving?',
        style: const TextStyle(fontSize: 13),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: HbkgColors.amberWarning),
          onPressed: () async {
            Navigator.of(ctx).pop();
            await appState.clearAllAnnotations(context: context);
          },
          child: const Text('Clear without Saving'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: HbkgColors.greenLive),
          icon: const Icon(Icons.archive_outlined, size: 16),
          label: const Text('Save & Clear'),
          onPressed: () async {
            Navigator.of(ctx).pop();
            await appState.archiveAndClearActiveAnnotations(context: context);
          },
        ),
      ],
    ),
  );
}

/// Standalone dialog for adding a field survey text note with customizable timeline offset and timestamp
void showAddAnnotationDialog(BuildContext context, AppState appState, {double? timelineOffsetSeconds}) {
  final controller = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final rawStart = appState.measurementStartTime ?? appState.timeHistorySessionStart;
  final activeStart = rawStart != null ? (rawStart.isUtc ? rawStart.toLocal() : rawStart) : null;
  final bool hasActiveSession = appState.isTimeHistoryLoggingActive ||
      appState.isMeasuring ||
      appState.isPaused ||
      appState.isResultMeasured ||
      activeStart != null;

  // Determine initial elapsed offset
  final double? defaultElapsed = timelineOffsetSeconds ??
      (appState.isTimeHistoryLoggingActive
          ? appState.currentSessionElapsedSeconds
          : (hasActiveSession && activeStart != null
              ? max(0.0, appState.authoritativeCurrentTime.difference(activeStart).inMilliseconds / 1000.0)
              : null));

  // Determine initial absolute timestamp
  final DateTime defaultTime = (defaultElapsed != null && activeStart != null)
      ? activeStart.add(Duration(milliseconds: (defaultElapsed * 1000).toInt()))
      : appState.authoritativeCurrentTime;

  final gpsFormatted = appState.metadata.gpsFormatted;
  final hasGps = appState.hasHostGps;

  showDialog(
    context: context,
    builder: (ctx) {
      bool isSubmitting = false;
      double? selectedElapsed = defaultElapsed;
      DateTime selectedTimestamp = defaultTime;
      final offsetController = TextEditingController(
        text: selectedElapsed != null ? selectedElapsed.toStringAsFixed(1) : '0.0',
      );

      return StatefulBuilder(
        builder: (ctx, setState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final clockSourceLabel = appState.isUsingSlmClock ? 'SLM Clock' : 'App Clock';

          void updateOffset(double newOffset) {
            final clamped = max(0.0, newOffset);
            setState(() {
              selectedElapsed = clamped;
              offsetController.text = clamped.toStringAsFixed(1);
              if (activeStart != null) {
                selectedTimestamp = activeStart.add(Duration(milliseconds: (clamped * 1000).toInt()));
              }
            });
          }

          void pickCustomTime() async {
            final picked = await showTimePicker(
              context: ctx,
              initialTime: TimeOfDay.fromDateTime(selectedTimestamp),
              helpText: 'Select Annotation Time (HH:mm)',
            );
            if (picked != null) {
              setState(() {
                selectedTimestamp = DateTime(
                  selectedTimestamp.year,
                  selectedTimestamp.month,
                  selectedTimestamp.day,
                  picked.hour,
                  picked.minute,
                  selectedTimestamp.second,
                );
                if (activeStart != null) {
                  selectedElapsed = max(0.0, selectedTimestamp.difference(activeStart).inMilliseconds / 1000.0);
                  offsetController.text = selectedElapsed!.toStringAsFixed(1);
                }
              });
            }
          }

          final y = selectedTimestamp.year.toString().padLeft(4, '0');
          final m = selectedTimestamp.month.toString().padLeft(2, '0');
          final d = selectedTimestamp.day.toString().padLeft(2, '0');
          final hh = selectedTimestamp.hour.toString().padLeft(2, '0');
          final mm = selectedTimestamp.minute.toString().padLeft(2, '0');
          final ss = selectedTimestamp.second.toString().padLeft(2, '0');
          final formattedDateTimeStr = '$y-$m-$d $hh:$mm:$ss';

          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.note_alt_outlined, color: HbkgColors.greenLive, size: 22),
                const SizedBox(width: 8),
                const Text('New Field Survey Note'),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Context & Time Placement Card
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
                            width: 0.8,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Timeline Offset Section
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.timer_outlined, size: 15, color: HbkgColors.blueSecondary),
                                    const SizedBox(width: 5),
                                    const Text(
                                      'Timeline Offset:',
                                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                SizedBox(
                                  width: 75,
                                  height: 30,
                                  child: TextField(
                                    controller: offsetController,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                                    decoration: InputDecoration(
                                      suffixText: 's',
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5)),
                                    ),
                                    onChanged: (val) {
                                      final parsed = double.tryParse(val.trim());
                                      if (parsed != null && parsed >= 0) {
                                        setState(() {
                                          selectedElapsed = parsed;
                                          if (activeStart != null) {
                                            selectedTimestamp = activeStart.add(Duration(milliseconds: (parsed * 1000).toInt()));
                                          }
                                        });
                                      }
                                    },
                                  ),
                                ),
                                Wrap(
                                  spacing: 4,
                                  children: [
                                    _buildStepButton('-5s', () => updateOffset((selectedElapsed ?? 0.0) - 5.0)),
                                    _buildStepButton('-1s', () => updateOffset((selectedElapsed ?? 0.0) - 1.0)),
                                    _buildStepButton('+1s', () => updateOffset((selectedElapsed ?? 0.0) + 1.0)),
                                    _buildStepButton('+5s', () => updateOffset((selectedElapsed ?? 0.0) + 5.0)),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(height: 6),

                            // Quick reset buttons
                            Row(
                              children: [
                                const SizedBox(width: 20),
                                InkWell(
                                  onTap: () => updateOffset(0.0),
                                  borderRadius: BorderRadius.circular(4),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: HbkgColors.blueSecondary.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text('Start (0.0s)', style: TextStyle(fontSize: 10, color: HbkgColors.blueSecondary, fontWeight: FontWeight.bold)),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                InkWell(
                                  onTap: () {
                                    final now = appState.authoritativeCurrentTime;
                                    setState(() {
                                      selectedTimestamp = now;
                                      if (activeStart != null) {
                                        selectedElapsed = max(0.0, now.difference(activeStart).inMilliseconds / 1000.0);
                                        offsetController.text = selectedElapsed!.toStringAsFixed(1);
                                      }
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(4),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: HbkgColors.greenLive.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text('Live Clock Now', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive, fontWeight: FontWeight.bold)),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),
                            const Divider(height: 1),
                            const SizedBox(height: 8),

                            // 2. Absolute Timestamp Section
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.access_time, size: 15, color: HbkgColors.greenLive),
                                    const SizedBox(width: 5),
                                    const Text(
                                      'Absolute Time:',
                                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                                      decoration: BoxDecoration(
                                        color: isDark ? Colors.black26 : Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                                      ),
                                      child: Text(
                                        formattedDateTimeStr,
                                        style: const TextStyle(fontSize: 11, fontFamily: 'monospace', fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: appState.isUsingSlmClock
                                            ? HbkgColors.greenLive.withValues(alpha: 0.15)
                                            : HbkgColors.blueSecondary.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      child: Text(
                                        clockSourceLabel,
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: appState.isUsingSlmClock ? HbkgColors.greenLive : HbkgColors.blueSecondary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(Icons.edit_calendar, size: 16),
                                      tooltip: 'Pick Time (HH:mm)',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: pickCustomTime,
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),
                            const Divider(height: 1),
                            const SizedBox(height: 8),

                            // 3. Geotag / GPS Coordinates
                            Row(
                              children: [
                                Icon(
                                  hasGps ? Icons.location_on : Icons.location_off,
                                  size: 15,
                                  color: hasGps ? HbkgColors.greenLive : Colors.white38,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    hasGps ? 'Geotag: $gpsFormatted' : 'Geotag: No GPS fix (manual coordinates)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: hasGps ? HbkgColors.greenLive : HbkgColors.adaptiveTextSecondary(ctx),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Quickparts and Acoustic Presets
                      AnnotationQuickpartsBar(
                        controller: controller,
                        appState: appState,
                      ),

                      const SizedBox(height: 10),

                      // Note text field
                      TextFormField(
                        controller: controller,
                        autofocus: true,
                        maxLines: 4,
                        maxLength: 300,
                        decoration: const InputDecoration(
                          labelText: 'Survey Observation / Acoustic Event Note',
                          hintText: 'e.g., Heavy truck passage on highway, dog barking, HVAC unit switched off, wind gust over 5 m/s...',
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Please enter note content';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: HbkgColors.greenDark),
                icon: isSubmitting
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save, size: 15),
                label: Text(appState.autoPushAnnotations && appState.isConnected ? 'Save & Push to SLM' : 'Save Note'),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setState(() => isSubmitting = true);

                        final text = controller.text.trim();
                        await appState.addAnnotation(
                          text: text,
                          type: AnnotationType.text,
                          customElapsedSeconds: selectedElapsed,
                          customTimestamp: selectedTimestamp,
                          context: ctx,
                        );

                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                        }
                      },
              ),
            ],
          );
        },
      );
    },
  );
}

Widget _buildStepButton(String label, VoidCallback onPressed) {
  return InkWell(
    onTap: onPressed,
    borderRadius: BorderRadius.circular(4),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white24, width: 0.6),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
      ),
    ),
  );
}

/// Standalone dialog for editing an existing note's text content, timeline offset and timestamp
void showEditAnnotationDialog(BuildContext context, AppState appState, AcousticAnnotation annot) {
  final controller = TextEditingController(text: annot.text);
  final formKey = GlobalKey<FormState>();

  final activeStart = appState.measurementStartTime ?? appState.timeHistorySessionStart;
  double? editElapsed = annot.elapsedSeconds;
  DateTime editTimestamp = annot.deviceTimestamp;
  final offsetController = TextEditingController(
    text: editElapsed != null ? editElapsed.toStringAsFixed(1) : '',
  );

  showDialog(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;

          void updateOffset(double newOffset) {
            final clamped = max(0.0, newOffset);
            setState(() {
              editElapsed = clamped;
              offsetController.text = clamped.toStringAsFixed(1);
              if (activeStart != null) {
                editTimestamp = activeStart.add(Duration(milliseconds: (clamped * 1000).toInt()));
              }
            });
          }

          void pickCustomTime() async {
            final picked = await showTimePicker(
              context: ctx,
              initialTime: TimeOfDay.fromDateTime(editTimestamp),
              helpText: 'Select Annotation Time (HH:mm)',
            );
            if (picked != null) {
              setState(() {
                editTimestamp = DateTime(
                  editTimestamp.year,
                  editTimestamp.month,
                  editTimestamp.day,
                  picked.hour,
                  picked.minute,
                  editTimestamp.second,
                );
                if (activeStart != null) {
                  editElapsed = max(0.0, editTimestamp.difference(activeStart).inMilliseconds / 1000.0);
                  offsetController.text = editElapsed!.toStringAsFixed(1);
                }
              });
            }
          }

          final y = editTimestamp.year.toString().padLeft(4, '0');
          final m = editTimestamp.month.toString().padLeft(2, '0');
          final d = editTimestamp.day.toString().padLeft(2, '0');
          final hh = editTimestamp.hour.toString().padLeft(2, '0');
          final mm = editTimestamp.minute.toString().padLeft(2, '0');
          final ss = editTimestamp.second.toString().padLeft(2, '0');
          final formattedDateTimeStr = '$y-$m-$d $hh:$mm:$ss';

          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.edit_note, color: HbkgColors.greenLive, size: 22),
                const SizedBox(width: 8),
                Text('Edit Note #${annot.index}'),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Time Offset & Timestamp Adjustment Box
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
                            width: 0.8,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.timer_outlined, size: 15, color: HbkgColors.blueSecondary),
                                    const SizedBox(width: 5),
                                    const Text('Timeline Offset:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                SizedBox(
                                  width: 75,
                                  height: 30,
                                  child: TextField(
                                    controller: offsetController,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                                    decoration: InputDecoration(
                                      suffixText: 's',
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5)),
                                    ),
                                    onChanged: (val) {
                                      final parsed = double.tryParse(val.trim());
                                      if (parsed != null && parsed >= 0) {
                                        setState(() {
                                          editElapsed = parsed;
                                          if (activeStart != null) {
                                            editTimestamp = activeStart.add(Duration(milliseconds: (parsed * 1000).toInt()));
                                          }
                                        });
                                      }
                                    },
                                  ),
                                ),
                                Wrap(
                                  spacing: 4,
                                  children: [
                                    _buildStepButton('-5s', () => updateOffset((editElapsed ?? 0.0) - 5.0)),
                                    _buildStepButton('-1s', () => updateOffset((editElapsed ?? 0.0) - 1.0)),
                                    _buildStepButton('+1s', () => updateOffset((editElapsed ?? 0.0) + 1.0)),
                                    _buildStepButton('+5s', () => updateOffset((editElapsed ?? 0.0) + 5.0)),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.access_time, size: 15, color: HbkgColors.greenLive),
                                    const SizedBox(width: 5),
                                    Text(
                                      formattedDateTimeStr,
                                      style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                                    ),
                                  ],
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit_calendar, size: 15),
                                  tooltip: 'Pick Time (HH:mm)',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: pickCustomTime,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      AnnotationQuickpartsBar(
                        controller: controller,
                        appState: appState,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: controller,
                        autofocus: true,
                        maxLines: 4,
                        maxLength: 300,
                        decoration: const InputDecoration(
                          labelText: 'Annotation Text',
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Note content cannot be empty';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: HbkgColors.greenDark),
                child: const Text('Save Changes'),
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  await appState.updateAnnotation(
                    id: annot.id,
                    text: controller.text.trim(),
                    elapsedSeconds: editElapsed,
                    deviceTimestamp: editTimestamp,
                  );
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    StorageService.showNotification(
                      context,
                      'Updated Note #${annot.index}',
                      icon: Icons.check_circle_outline,
                    );
                  }
                },
              ),
            ],
          );
        },
      );
    },
  );
}
