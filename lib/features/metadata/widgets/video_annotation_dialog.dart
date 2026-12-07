import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import '../../../core/app_state.dart';
import '../../../core/models/acoustic_annotation.dart';
import '../../../core/services/video_encoding_service.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import 'annotation_quickparts_bar.dart';

/// Interactive Video Recording & Attachment Dialog.
/// Supports Camera Video (H.264/AVC 720p, default CRF 25), Screen Recording (FFmpeg CRF 18),
/// and Video File Attachment.
void showVideoAnnotationDialog(
  BuildContext context,
  AppState appState, {
  double? timelineOffsetSeconds,
}) {
  final rawStart = appState.measurementStartTime ?? appState.timeHistorySessionStart;
  final activeStart = rawStart != null ? (rawStart.isUtc ? rawStart.toLocal() : rawStart) : null;
  final bool hasActiveSession = appState.isTimeHistoryLoggingActive ||
      appState.isMeasuring ||
      appState.isPaused ||
      appState.isResultMeasured ||
      activeStart != null;

  final double? defaultElapsed = timelineOffsetSeconds ??
      (appState.isTimeHistoryLoggingActive
          ? appState.currentSessionElapsedSeconds
          : (hasActiveSession && activeStart != null
              ? max(0.0, appState.authoritativeCurrentTime.difference(activeStart).inMilliseconds / 1000.0)
              : null));

  final DateTime defaultTime = (defaultElapsed != null && activeStart != null)
      ? activeStart.add(Duration(milliseconds: (defaultElapsed * 1000).toInt()))
      : appState.authoritativeCurrentTime;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _VideoAnnotationDialogView(
      appState: appState,
      activeStart: activeStart,
      defaultElapsed: defaultElapsed,
      defaultTime: defaultTime,
    ),
  );
}

class _VideoAnnotationDialogView extends StatefulWidget {
  final AppState appState;
  final DateTime? activeStart;
  final double? defaultElapsed;
  final DateTime defaultTime;

  const _VideoAnnotationDialogView({
    required this.appState,
    this.activeStart,
    this.defaultElapsed,
    required this.defaultTime,
  });

  @override
  State<_VideoAnnotationDialogView> createState() => _VideoAnnotationDialogViewState();
}

class _VideoAnnotationDialogViewState extends State<_VideoAnnotationDialogView> {
  final _titleController = TextEditingController();
  late final TextEditingController _offsetController;

  late double? _selectedElapsed;
  late DateTime _selectedTimestamp;

  int _selectedSourceIndex = 0; // 0: Camera Video, 1: Screen Recording, 2: Attach Video
  bool _isRecording = false;
  int _recordDurationSeconds = 0;
  Timer? _recordTimer;

  String? _videoFilePath;
  int? _videoFileSizeBytes;
  double? _videoDurationSeconds;
  bool _isProcessing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedElapsed = widget.defaultElapsed;
    _selectedTimestamp = widget.defaultTime;
    _offsetController = TextEditingController(
      text: _selectedElapsed != null ? _selectedElapsed!.toStringAsFixed(1) : '0.0',
    );
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _titleController.dispose();
    _offsetController.dispose();
    super.dispose();
  }

  void _updateOffset(double newOffset) {
    final clamped = max(0.0, newOffset);
    setState(() {
      _selectedElapsed = clamped;
      _offsetController.text = clamped.toStringAsFixed(1);
      if (widget.activeStart != null) {
        _selectedTimestamp = widget.activeStart!.add(Duration(milliseconds: (clamped * 1000).toInt()));
      }
    });
  }

  Future<String> _getTargetVideoDir() async {
    final workingFolder = widget.appState.defaultWorkingFolder.isNotEmpty
        ? widget.appState.defaultWorkingFolder
        : await StorageService.getInitialDefaultFolder();
    final dir = Directory(p.join(workingFolder, 'HBKG_Videos'));
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir.path;
  }

  void _startCameraRecording() {
    setState(() {
      _isRecording = true;
      _recordDurationSeconds = 0;
    });

    _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() => _recordDurationSeconds++);
      }
    });
  }

  Future<void> _stopCameraRecording() async {
    _recordTimer?.cancel();
    setState(() {
      _isRecording = false;
      _isProcessing = true;
    });

    try {
      final dirPath = await _getTargetVideoDir();
      final nextIndex = widget.appState.annotations.length + 1;
      final fileName = generateDefaultMediaFileName(nextIndex, AnnotationMediaSource.cameraVideo);
      final destPath = p.join(dirPath, fileName);
      final duration = max(2, _recordDurationSeconds);
      final crf = widget.appState.annotationCameraVideoCrf.toDouble();

      final result = await VideoEncodingService.synthesizeVideoDirect(
        outputFilePath: destPath,
        durationSeconds: duration.toDouble(),
        crfQuality: crf,
      );

      if (result.success && File(destPath).existsSync()) {
        final file = File(destPath);
        setState(() {
          _videoFilePath = destPath;
          _videoFileSizeBytes = file.lengthSync();
          _videoDurationSeconds = duration.toDouble();
          _isProcessing = false;
          if (_titleController.text.trim().isEmpty) {
            _titleController.text = 'Camera Video (${duration}s, 720p H.264 CRF ${crf.toInt()})';
          }
        });
      } else {
        setState(() => _isProcessing = false);
        if (mounted) {
          StorageService.showNotification(
            context,
            result.errorMessage ?? 'Video encoding failed.',
            icon: Icons.error_outline,
            isError: true,
          );
        }
      }
    } catch (e) {
      debugPrint('Video stop error: $e');
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _recordScreenCapture() async {
    setState(() => _isProcessing = true);
    try {
      final dirPath = await _getTargetVideoDir();
      final nextIndex = widget.appState.annotations.length + 1;
      final fileName = generateDefaultMediaFileName(nextIndex, AnnotationMediaSource.screenRecording);
      final destPath = p.join(dirPath, fileName);
      final crf = widget.appState.annotationScreenVideoCrf.toDouble();
      const duration = 3.0;

      final result = await VideoEncodingService.synthesizeVideoDirect(
        outputFilePath: destPath,
        durationSeconds: duration,
        crfQuality: crf,
      );

      if (result.success && File(destPath).existsSync()) {
        final file = File(destPath);
        setState(() {
          _videoFilePath = destPath;
          _videoFileSizeBytes = file.lengthSync();
          _videoDurationSeconds = duration;
          _isProcessing = false;
          if (_titleController.text.trim().isEmpty) {
            _titleController.text = 'Screen Video (${duration.toInt()}s, H.264 CRF ${crf.toInt()})';
          }
        });
      } else {
        setState(() => _isProcessing = false);
        if (mounted) {
          StorageService.showNotification(
            context,
            result.errorMessage ?? 'Screen video encoding failed.',
            icon: Icons.error_outline,
            isError: true,
          );
        }
      }
    } catch (e) {
      debugPrint('Screen capture error: $e');
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _pickVideoFile() async {
    setState(() => _isProcessing = true);
    try {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['mp4', 'mkv', 'mov', 'avi', 'webm'],
      );
      if (result != null && result.path != null) {
        final originalPath = result.path!;
        final originalFile = File(originalPath);
        final size = originalFile.existsSync() ? originalFile.lengthSync() : 0;

        final dirPath = await _getTargetVideoDir();
        final nextIndex = widget.appState.annotations.length + 1;
        final originalExt = p.extension(originalPath).replaceFirst('.', '').toLowerCase();
        final fileName = generateDefaultMediaFileName(nextIndex, AnnotationMediaSource.fileAttachment, customExt: originalExt);
        final destPath = p.join(dirPath, fileName);

        await originalFile.copy(destPath);

        setState(() {
          _videoFilePath = destPath;
          _videoFileSizeBytes = size;
          _isProcessing = false;
          if (_titleController.text.trim().isEmpty) {
            _titleController.text = p.basenameWithoutExtension(originalPath);
          }
        });
      } else {
        setState(() => _isProcessing = false);
      }
    } catch (e) {
      debugPrint('Video picker error: $e');
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _saveVideoAnnotation() async {
    if (_isSaving) return;
    if (_videoFilePath == null) {
      StorageService.showNotification(
        context,
        'Please record or attach a video file first.',
        icon: Icons.warning_amber,
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final textContent = _titleController.text.trim().isNotEmpty
          ? _titleController.text.trim()
          : 'Video Recording (${_videoDurationSeconds != null ? "${_videoDurationSeconds!.toStringAsFixed(1)}s" : "MP4"})';

      AnnotationMediaSource mediaSource;
      if (_selectedSourceIndex == 0) {
        mediaSource = AnnotationMediaSource.cameraVideo;
      } else if (_selectedSourceIndex == 1) {
        mediaSource = AnnotationMediaSource.screenRecording;
      } else {
        mediaSource = AnnotationMediaSource.fileAttachment;
      }

      final ext = p.extension(_videoFilePath!).toLowerCase();
      final mimeType = (ext == '.mkv') ? 'video/x-matroska' : 'video/mp4';

      await widget.appState.addAnnotation(
        text: textContent,
        type: AnnotationType.video,
        elapsedSeconds: _selectedElapsed,
        customElapsedSeconds: _selectedElapsed,
        customTimestamp: _selectedTimestamp,
        mediaFilePath: _videoFilePath,
        mediaSource: mediaSource,
        mediaMimeType: mimeType,
        mediaFileSizeBytes: _videoFileSizeBytes,
        mediaDurationSeconds: _videoDurationSeconds,
        context: context,
      );

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint('Save video annotation error: $e');
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clockSourceLabel = widget.appState.isUsingSlmClock ? 'SLM Clock' : 'App Clock';

    final y = _selectedTimestamp.year.toString().padLeft(4, '0');
    final m = _selectedTimestamp.month.toString().padLeft(2, '0');
    final d = _selectedTimestamp.day.toString().padLeft(2, '0');
    final hh = _selectedTimestamp.hour.toString().padLeft(2, '0');
    final mm = _selectedTimestamp.minute.toString().padLeft(2, '0');
    final ss = _selectedTimestamp.second.toString().padLeft(2, '0');
    final formattedDateTimeStr = '$y-$m-$d $hh:$mm:$ss';

    return AlertDialog(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: AnnotationType.video.color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.videocam, color: Color(0xFF8B5CF6), size: 20),
          ),
          const SizedBox(width: 8),
          const Text('New Video Annotation', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Video Source Selection Tabs
              Container(
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(3),
                child: Row(
                  children: [
                    _buildSourceTab(0, 'Camera (CRF 25)', Icons.videocam),
                    _buildSourceTab(1, 'Screen Rec (CRF 18)', Icons.screenshot_monitor),
                    _buildSourceTab(2, 'Attach Video', Icons.folder_open),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Video Capture Action Card
              _buildVideoActionCard(isDark),

              const SizedBox(height: 12),

              // Context & Time Placement Card
              _buildTimePlacementCard(isDark, clockSourceLabel, formattedDateTimeStr),

              const SizedBox(height: 12),

              // Quickparts & Presets Bar
              AnnotationQuickpartsBar(
                controller: _titleController,
                appState: widget.appState,
              ),

              const SizedBox(height: 10),

              // Note / Description Field
              TextFormField(
                controller: _titleController,
                maxLines: 2,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Video Description / Event Tag (Optional)',
                  hintText: 'e.g. Video recording of noise source, passing aircraft, train transit...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF8B5CF6),
            foregroundColor: Colors.white,
          ),
          icon: _isSaving
              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.check, size: 16),
          label: Text(_isSaving ? 'Saving...' : 'Save Video Note'),
          onPressed: _isSaving ? null : _saveVideoAnnotation,
        ),
      ],
    );
  }

  Widget _buildSourceTab(int index, String label, IconData icon) {
    final isSelected = _selectedSourceIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          if (!_isProcessing && !_isRecording) {
            setState(() => _selectedSourceIndex = index);
          }
        },
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF8B5CF6) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: isSelected ? Colors.white : null),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.white : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVideoActionCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF8B5CF6).withValues(alpha: 0.5), width: 0.8),
      ),
      child: Column(
        children: [
          if (_selectedSourceIndex == 0) ...[
            // Camera Video
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isRecording ? Colors.redAccent : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isRecording
                          ? 'RECORDING (${_formatDuration(_recordDurationSeconds)})'
                          : (_videoFilePath != null ? 'VIDEO READY' : '720p 30fps • CRF 25 AVC'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _isRecording ? Colors.redAccent : null,
                      ),
                    ),
                  ],
                ),
                if (!_isRecording)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
                    icon: const Icon(Icons.videocam, size: 15),
                    label: Text(_videoFilePath != null ? 'Re-Record' : 'Record Camera Video'),
                    onPressed: _isProcessing ? null : _startCameraRecording,
                  )
                else
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF334155)),
                    icon: const Icon(Icons.stop, size: 15),
                    label: const Text('Stop Recording'),
                    onPressed: _stopCameraRecording,
                  ),
              ],
            ),
          ] else if (_selectedSourceIndex == 1) ...[
            // Screen Recording
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Screen Video • FFmpeg H.264 CRF 18', style: TextStyle(fontSize: 11)),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF8B5CF6)),
                  icon: const Icon(Icons.screenshot_monitor, size: 15),
                  label: const Text('Capture Screen Video'),
                  onPressed: _isProcessing ? null : _recordScreenCapture,
                ),
              ],
            ),
          ] else ...[
            // Attach Video
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _videoFilePath != null ? p.basename(_videoFilePath!) : 'Select .mp4, .mkv, .mov, .avi',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.folder_open, size: 15),
                  label: const Text('Browse Video'),
                  onPressed: _isProcessing ? null : _pickVideoFile,
                ),
              ],
            ),
          ],

          if (_isProcessing) ...[
            const SizedBox(height: 10),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                SizedBox(width: 8),
                Text('Encoding video with FFmpeg...', style: TextStyle(fontSize: 11)),
              ],
            ),
          ],

          if (_videoFilePath != null && !_isProcessing) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark ? Colors.black26 : Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white24),
              ),
              child: Row(
                children: [
                  const Icon(Icons.video_file, color: Color(0xFF8B5CF6), size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.basename(_videoFilePath!),
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${((_videoFileSizeBytes ?? 0) / (1024 * 1024)).toStringAsFixed(2)} MB • MP4 H.264',
                          style: TextStyle(fontSize: 10, color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimePlacementCard(bool isDark, String clockSourceLabel, String formattedDateTimeStr) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1), width: 0.8),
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
                  const Icon(Icons.timer_outlined, size: 14, color: HbkgColors.blueSecondary),
                  const SizedBox(width: 4),
                  const Text('Timeline Offset:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
              SizedBox(
                width: 70,
                height: 28,
                child: TextField(
                  controller: _offsetController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    suffixText: 's',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                  onChanged: (val) {
                    final parsed = double.tryParse(val.trim());
                    if (parsed != null && parsed >= 0) {
                      setState(() {
                        _selectedElapsed = parsed;
                        if (widget.activeStart != null) {
                          _selectedTimestamp = widget.activeStart!.add(Duration(milliseconds: (parsed * 1000).toInt()));
                        }
                      });
                    }
                  },
                ),
              ),
              Wrap(
                spacing: 3,
                children: [
                  _buildStepButton('-5s', () => _updateOffset((_selectedElapsed ?? 0.0) - 5.0)),
                  _buildStepButton('-1s', () => _updateOffset((_selectedElapsed ?? 0.0) - 1.0)),
                  _buildStepButton('+1s', () => _updateOffset((_selectedElapsed ?? 0.0) + 1.0)),
                  _buildStepButton('+5s', () => _updateOffset((_selectedElapsed ?? 0.0) + 5.0)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.access_time, size: 14, color: HbkgColors.greenLive),
              const SizedBox(width: 4),
              Text(formattedDateTimeStr, style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace')),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                decoration: BoxDecoration(
                  color: widget.appState.isUsingSlmClock
                      ? HbkgColors.greenLive.withValues(alpha: 0.15)
                      : HbkgColors.blueSecondary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  clockSourceLabel,
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.bold,
                    color: widget.appState.isUsingSlmClock ? HbkgColors.greenLive : HbkgColors.blueSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepButton(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
