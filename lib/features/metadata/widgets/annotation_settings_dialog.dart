import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';

/// Settings dialog for field annotations, media formats, and hardware push.
void showAnnotationSettingsDialog(BuildContext context, AppState appState) {
  showDialog(
    context: context,
    builder: (ctx) => _AnnotationSettingsDialogView(appState: appState),
  );
}

class _AnnotationSettingsDialogView extends StatefulWidget {
  final AppState appState;

  const _AnnotationSettingsDialogView({required this.appState});

  @override
  State<_AnnotationSettingsDialogView> createState() => _AnnotationSettingsDialogViewState();
}

class _AnnotationSettingsDialogViewState extends State<_AnnotationSettingsDialogView> {
  late bool _autoPush;
  late String _cameraResolution;
  late int _imageQuality;
  late int _cameraCrf;
  late int _screenCrf;
  late bool _exportMediaWithReport;

  @override
  void initState() {
    super.initState();
    _autoPush = widget.appState.autoPushAnnotations;
    _cameraResolution = widget.appState.annotationCameraResolution;
    _imageQuality = widget.appState.annotationImageQuality;
    _cameraCrf = widget.appState.annotationCameraVideoCrf;
    _screenCrf = widget.appState.annotationScreenVideoCrf;
    _exportMediaWithReport = widget.appState.exportMediaWithHtmlReport;
  }

  Future<void> _saveSettings() async {
    await widget.appState.setAutoPushAnnotations(_autoPush);
    await widget.appState.setAnnotationSettings(
      cameraResolution: _cameraResolution,
      imageQuality: _imageQuality,
      cameraVideoCrf: _cameraCrf,
      screenVideoCrf: _screenCrf,
      exportMediaWithHtmlReport: _exportMediaWithReport,
    );
    if (mounted) {
      StorageService.showNotification(
        context,
        'Annotation settings saved successfully.',
        icon: Icons.check_circle_outline,
        color: HbkgColors.greenLive,
      );
      Navigator.of(context).pop();
    }
  }

  void _confirmClearAnnotations() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 22),
            SizedBox(width: 8),
            Text('Clear All Annotations?'),
          ],
        ),
        content: const Text(
          'This will clear all unsynced active field notes from the session queue. Archived annotations (90-day history) are retained.',
          style: TextStyle(fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            icon: const Icon(Icons.delete_sweep, size: 16),
            label: const Text('Clear Active Notes'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await widget.appState.clearAllAnnotations(context: context);
              if (mounted) {
                Navigator.of(context).pop(); // close settings
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.settings, color: HbkgColors.blueSecondary, size: 22),
          SizedBox(width: 8),
          Text('Annotation & Media Settings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hardware & Auto Push Section
              _buildSectionHeader('HARDWARE SYNC & PERSISTENCE'),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Auto-Push to Physical SLM', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                subtitle: const Text(
                  'Immediately upload new text notes and media descriptors to B&K 2255 /AppData memory when connected.',
                  style: TextStyle(fontSize: 10.5),
                ),
                value: _autoPush,
                onChanged: (val) => setState(() => _autoPush = val),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Bundle Media with HTML Report', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                subtitle: const Text(
                  'Export attached voice, photo, and video files in <report>_media/ subfolder alongside .history_report.html',
                  style: TextStyle(fontSize: 10.5),
                ),
                value: _exportMediaWithReport,
                onChanged: (val) => setState(() => _exportMediaWithReport = val),
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Image & Photo Settings
              _buildSectionHeader('PHOTO / IMAGE CAPTURE'),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(
                    child: Text('Camera Resolution:', style: TextStyle(fontSize: 11.5)),
                  ),
                  DropdownButton<String>(
                    value: _cameraResolution,
                    isDense: true,
                    style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white : Colors.black),
                    items: const [
                      DropdownMenuItem(value: '720p (1280x720)', child: Text('720p (1280×720) [Default]')),
                      DropdownMenuItem(value: '1080p (1920x1080)', child: Text('1080p (1920×1080)')),
                      DropdownMenuItem(value: '480p (854x480)', child: Text('480p (854×480)')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _cameraResolution = val);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text('JPEG Quality: $_imageQuality%', style: const TextStyle(fontSize: 11.5)),
                  ),
                  SizedBox(
                    width: 200,
                    child: Slider(
                      value: _imageQuality.toDouble(),
                      min: 50,
                      max: 100,
                      divisions: 10,
                      label: '$_imageQuality%',
                      onChanged: (val) => setState(() => _imageQuality = val.toInt()),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Video Recording Settings
              _buildSectionHeader('VIDEO RECORDING & CODECS'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text('Camera Video CRF (Quality): $_cameraCrf', style: const TextStyle(fontSize: 11.5)),
                  ),
                  SizedBox(
                    width: 200,
                    child: Slider(
                      value: _cameraCrf.toDouble(),
                      min: 18,
                      max: 32,
                      divisions: 14,
                      label: 'CRF $_cameraCrf',
                      onChanged: (val) => setState(() => _cameraCrf = val.toInt()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'CRF 25 is recommended for camera video. Lower CRF means higher visual quality and larger files.',
                style: TextStyle(fontSize: 10, color: HbkgColors.adaptiveTextSecondary(context)),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text('Screen Recording CRF: $_screenCrf', style: const TextStyle(fontSize: 11.5)),
                  ),
                  SizedBox(
                    width: 200,
                    child: Slider(
                      value: _screenCrf.toDouble(),
                      min: 15,
                      max: 28,
                      divisions: 13,
                      label: 'CRF $_screenCrf',
                      onChanged: (val) => setState(() => _screenCrf = val.toInt()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'CRF 18 is recommended for crisp text & acoustic spectrogram capture without compression artifacts.',
                style: TextStyle(fontSize: 10, color: HbkgColors.adaptiveTextSecondary(context)),
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // File Naming Schema
              _buildSectionHeader('FILE NAMING SCHEMA (2-DIGIT INDEXING)'),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black26 : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('• Voice Memos: voice_mic_01.m4a, voice_slm_01.m4a', style: TextStyle(fontSize: 10.5, fontFamily: 'monospace')),
                    SizedBox(height: 3),
                    Text('• Photos & Snapshots: photo_cam_01.jpg, photo_screen_01.png', style: TextStyle(fontSize: 10.5, fontFamily: 'monospace')),
                    SizedBox(height: 3),
                    Text('• Video Recordings: video_cam_01.mp4, video_screen_01.mp4', style: TextStyle(fontSize: 10.5, fontFamily: 'monospace')),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Clear All Annotations Action Button
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent, width: 0.8),
                ),
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('Clear All Active Annotations', style: TextStyle(fontSize: 11.5)),
                onPressed: _confirmClearAnnotations,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saveSettings,
          child: const Text('Save Settings'),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.5,
        color: HbkgColors.blueSecondary,
      ),
    );
  }
}
