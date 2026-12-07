import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/models/acoustic_annotation.dart';
import '../../theme/hbkg_style.dart';
import '../metadata/widgets/field_annotations_card.dart';
import '../metadata/widgets/voice_annotation_dialog.dart';
import '../metadata/widgets/photo_annotation_dialog.dart';
import '../metadata/widgets/video_annotation_dialog.dart';
import '../metadata/widgets/annotation_settings_dialog.dart';

/// Unified Annotation Toolbar providing quick access to all 4 field annotation categories:
/// Text, Voice, Photo, Video, plus Settings.
/// In spacious views (Metadata tab, History tab), renders 5 dedicated buttons.
/// In compact views (Dashboard, SLM screen), renders a single compact button that pops up all 5 options.
class AcousticAnnotationsToolbar extends StatelessWidget {
  final AppState appState;
  final bool isCompact;
  final double? timelineOffsetSeconds;

  const AcousticAnnotationsToolbar({
    super.key,
    required this.appState,
    this.isCompact = false,
    this.timelineOffsetSeconds,
  });

  void _openTextDialog(BuildContext context) {
    showAddAnnotationDialog(context, appState, timelineOffsetSeconds: timelineOffsetSeconds);
  }

  void _openVoiceDialog(BuildContext context) {
    showVoiceAnnotationDialog(context, appState, timelineOffsetSeconds: timelineOffsetSeconds);
  }

  void _openPhotoDialog(BuildContext context) {
    showPhotoAnnotationDialog(context, appState, timelineOffsetSeconds: timelineOffsetSeconds);
  }

  void _openVideoDialog(BuildContext context) {
    showVideoAnnotationDialog(context, appState, timelineOffsetSeconds: timelineOffsetSeconds);
  }

  void _openSettingsDialog(BuildContext context) {
    showAnnotationSettingsDialog(context, appState);
  }

  void _openClearDialog(BuildContext context) {
    showClearAnnotationsDialog(context, appState);
  }

  @override
  Widget build(BuildContext context) {
    if (isCompact) {
      return _buildCompactToolbar(context);
    }
    return _buildSpaciousToolbar(context);
  }

  /// Compact mode: Single button popping up all 5 options
  Widget _buildCompactToolbar(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Add Field Survey Annotation (Text, Voice, Photo, Video)',
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onSelected: (val) {
        switch (val) {
          case 'text':
            _openTextDialog(context);
            break;
          case 'voice':
            _openVoiceDialog(context);
            break;
          case 'photo':
            _openPhotoDialog(context);
            break;
          case 'video':
            _openVideoDialog(context);
            break;
          case 'settings':
            _openSettingsDialog(context);
            break;
          case 'clear':
            _openClearDialog(context);
            break;
        }
      },
      itemBuilder: (ctx) => [
        PopupMenuItem(
          value: 'text',
          height: 38,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AnnotationType.text.color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const AnnotationVectorIcon(type: AnnotationType.text, size: 14, color: Color(0xFF10B981)),
              ),
              const SizedBox(width: 8),
              const Text('Add Text Note', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'voice',
          height: 38,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AnnotationType.voice.color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const AnnotationVectorIcon(type: AnnotationType.voice, size: 14, color: Color(0xFFF59E0B)),
              ),
              const SizedBox(width: 8),
              const Text('Add Voice Memo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'photo',
          height: 38,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AnnotationType.photo.color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const AnnotationVectorIcon(type: AnnotationType.photo, size: 14, color: Color(0xFF3B82F6)),
              ),
              const SizedBox(width: 8),
              const Text('Add Photo / Image', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'video',
          height: 38,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AnnotationType.video.color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const AnnotationVectorIcon(type: AnnotationType.video, size: 14, color: Color(0xFF8B5CF6)),
              ),
              const SizedBox(width: 8),
              const Text('Add Video Recording', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        const PopupMenuItem(
          value: 'settings',
          height: 34,
          child: Row(
            children: [
              Icon(Icons.settings, size: 14, color: Colors.grey),
              SizedBox(width: 8),
              Text('Annotation Settings', style: TextStyle(fontSize: 11)),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'clear',
          height: 34,
          child: Row(
            children: [
              Icon(Icons.delete_sweep_outlined, size: 14, color: Colors.orangeAccent),
              SizedBox(width: 8),
              Text('Clear Annotations', style: TextStyle(fontSize: 11, color: Colors.orangeAccent)),
            ],
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: HbkgColors.greenDark,
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_comment, size: 13, color: Colors.white),
            SizedBox(width: 4),
            Text(
              '+ ANNOTATION',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 0.4,
              ),
            ),
            SizedBox(width: 2),
            Icon(Icons.arrow_drop_down, size: 15, color: Colors.white),
          ],
        ),
      ),
    );
  }

  /// Spacious mode: 5 distinct dedicated buttons
  Widget _buildSpaciousToolbar(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // 1. Text Button
        _buildActionButton(
          label: '+ TEXT',
          type: AnnotationType.text,
          onTap: () => _openTextDialog(context),
        ),

        // 2. Voice Button
        _buildActionButton(
          label: '+ VOICE',
          type: AnnotationType.voice,
          onTap: () => _openVoiceDialog(context),
        ),

        // 3. Photo Button
        _buildActionButton(
          label: '+ PHOTO',
          type: AnnotationType.photo,
          onTap: () => _openPhotoDialog(context),
        ),

        // 4. Video Button
        _buildActionButton(
          label: '+ VIDEO',
          type: AnnotationType.video,
          onTap: () => _openVideoDialog(context),
        ),

        // 5. Settings Button
        Tooltip(
          message: 'Annotation & Media Settings',
          child: InkWell(
            onTap: () => _openSettingsDialog(context),
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white24, width: 0.8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.settings, size: 13, color: Colors.white70),
                  SizedBox(width: 4),
                  Text(
                    'SETTINGS',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 6. Clear Button
        _buildClearButton(context),
      ],
    );
  }

  Widget _buildClearButton(BuildContext context) {
    return Tooltip(
      message: 'Clear Field Annotations',
      child: InkWell(
        onTap: () => _openClearDialog(context),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.orange.withValues(alpha: 0.4), width: 0.8),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cleaning_services_outlined, size: 13, color: Colors.orangeAccent),
              SizedBox(width: 4),
              Text(
                'CLEAR',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orangeAccent),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required AnnotationType type,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: 'Add ${type.label} Annotation',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: type.color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: type.color, width: 1.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnnotationVectorIcon(type: type, size: 13, color: type.color),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: type.color,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog asking user whether to "Save & Clear" or "Clear Without Saving".
Future<void> showClearAnnotationsDialog(BuildContext context, AppState appState) async {
  final count = appState.annotations.length;
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.cleaning_services_outlined, color: Colors.orangeAccent, size: 20),
          SizedBox(width: 8),
          Text('Clear Annotations', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
      content: Text(
        count > 0
            ? 'There are currently $count active field annotation(s).\n\nDo you want to save them to the historical archive before clearing, or clear without saving?'
            : 'There are no active annotations to clear.',
        style: const TextStyle(fontSize: 13),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, 'cancel'),
          child: const Text('Cancel'),
        ),
        if (count > 0) ...[
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: const BorderSide(color: Colors.redAccent, width: 0.8),
            ),
            child: const Text('Clear Without Saving'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, 'save_and_clear'),
            style: ElevatedButton.styleFrom(
              backgroundColor: HbkgColors.greenDark,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save & Clear'),
          ),
        ],
      ],
    ),
  );

  if (!context.mounted || result == null || result == 'cancel') return;

  if (result == 'save_and_clear') {
    await appState.archiveAndClearActiveAnnotations(context: context);
  } else if (result == 'discard') {
    await appState.clearAllAnnotations(context: context);
  }
}
