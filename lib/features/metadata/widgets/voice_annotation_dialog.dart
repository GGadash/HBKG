import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../core/app_state.dart';
import '../../../core/models/acoustic_annotation.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import 'annotation_quickparts_bar.dart';

/// Interactive Voice Memo recording and attachment dialog.
/// Supports Device Microphone recording (record package), SLM Mic future roadmap toggle,
/// and external audio file browsing.
void showVoiceAnnotationDialog(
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
    builder: (ctx) => _VoiceAnnotationDialogView(
      appState: appState,
      activeStart: activeStart,
      defaultElapsed: defaultElapsed,
      defaultTime: defaultTime,
    ),
  );
}

class _VoiceAnnotationDialogView extends StatefulWidget {
  final AppState appState;
  final DateTime? activeStart;
  final double? defaultElapsed;
  final DateTime defaultTime;

  const _VoiceAnnotationDialogView({
    required this.appState,
    this.activeStart,
    this.defaultElapsed,
    required this.defaultTime,
  });

  @override
  State<_VoiceAnnotationDialogView> createState() => _VoiceAnnotationDialogViewState();
}

class _VoiceAnnotationDialogViewState extends State<_VoiceAnnotationDialogView> {
  final _titleController = TextEditingController();
  late final TextEditingController _offsetController;

  late double? _selectedElapsed;
  late DateTime _selectedTimestamp;

  int _selectedSourceIndex = 0; // 0: Device Mic, 1: SLM Mic, 2: Choose File
  bool _isRecording = false;
  bool _isPlaying = false;
  int _recordDurationSeconds = 0;
  Timer? _recordTimer;

  AudioRecorder? _audioRecorder;
  AudioPlayer? _audioPlayer;
  String? _recordedFilePath;
  int? _recordedFileSizeBytes;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedElapsed = widget.defaultElapsed;
    _selectedTimestamp = widget.defaultTime;
    _offsetController = TextEditingController(
      text: _selectedElapsed != null ? _selectedElapsed!.toStringAsFixed(1) : '0.0',
    );
    _audioRecorder = AudioRecorder();
    _audioPlayer = AudioPlayer();

    _audioPlayer?.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlaying = false);
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _audioRecorder?.dispose();
    _audioPlayer?.dispose();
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

  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder!.hasPermission()) {
        final workingFolder = widget.appState.defaultWorkingFolder.isNotEmpty
            ? widget.appState.defaultWorkingFolder
            : await StorageService.getInitialDefaultFolder();
        final audioDir = Directory(p.join(workingFolder, 'HBKG_Audio'));
        if (!audioDir.existsSync()) {
          audioDir.createSync(recursive: true);
        }

        final nextIndex = widget.appState.annotations.length + 1;
        final fileName = generateDefaultMediaFileName(nextIndex, AnnotationMediaSource.deviceMic);
        final filePath = p.join(audioDir.path, fileName);

        await _audioRecorder!.start(
          const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 128000, sampleRate: 44100),
          path: filePath,
        );

        setState(() {
          _isRecording = true;
          _recordDurationSeconds = 0;
          _recordedFilePath = filePath;
        });

        _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (mounted) {
            setState(() => _recordDurationSeconds++);
          }
        });
      } else {
        if (mounted) {
          StorageService.showNotification(
            context,
            'Microphone access permission was denied.',
            icon: Icons.mic_off,
            isError: true,
          );
        }
      }
    } catch (e) {
      debugPrint('Failed to start recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    try {
      _recordTimer?.cancel();
      final path = await _audioRecorder!.stop();
      if (path != null) {
        final file = File(path);
        final size = file.existsSync() ? file.lengthSync() : 0;
        setState(() {
          _isRecording = false;
          _recordedFilePath = path;
          _recordedFileSizeBytes = size;
        });
      }
    } catch (e) {
      debugPrint('Failed to stop recording: $e');
    }
  }

  Future<void> _togglePlayback() async {
    if (_recordedFilePath == null) return;
    try {
      if (_isPlaying) {
        await _audioPlayer!.pause();
        setState(() => _isPlaying = false);
      } else {
        await _audioPlayer!.play(DeviceFileSource(_recordedFilePath!));
        setState(() => _isPlaying = true);
      }
    } catch (e) {
      debugPrint('Audio playback error: $e');
    }
  }

  Future<void> _pickAudioFile() async {
    try {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['m4a', 'mp3', 'wav', 'aac', 'ogg', 'flac'],
      );
      if (result != null && result.path != null) {
        final pickedPath = result.path!;
        final file = File(pickedPath);
        final size = file.existsSync() ? file.lengthSync() : 0;
        setState(() {
          _recordedFilePath = pickedPath;
          _recordedFileSizeBytes = size;
          if (_titleController.text.trim().isEmpty) {
            _titleController.text = p.basenameWithoutExtension(pickedPath);
          }
        });
      }
    } catch (e) {
      debugPrint('Audio picker error: $e');
    }
  }

  Future<void> _saveVoiceAnnotation() async {
    if (_isSaving) return;
    if (_recordedFilePath == null && _selectedSourceIndex != 1) {
      StorageService.showNotification(
        context,
        'Please record audio or select an audio file first.',
        icon: Icons.warning_amber,
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final textContent = _titleController.text.trim().isNotEmpty
          ? _titleController.text.trim()
          : (_selectedSourceIndex == 1 ? 'Voice Note (SLM Mic stream pending license)' : 'Voice Memo (${_formatDuration(_recordDurationSeconds)})');

      AnnotationMediaSource mediaSource;
      if (_selectedSourceIndex == 0) {
        mediaSource = AnnotationMediaSource.deviceMic;
      } else if (_selectedSourceIndex == 1) {
        mediaSource = AnnotationMediaSource.slmMic;
      } else {
        mediaSource = AnnotationMediaSource.fileAttachment;
      }

      await widget.appState.addAnnotation(
        text: textContent,
        type: AnnotationType.voice,
        elapsedSeconds: _selectedElapsed,
        customElapsedSeconds: _selectedElapsed,
        customTimestamp: _selectedTimestamp,
        mediaFilePath: _recordedFilePath,
        mediaSource: mediaSource,
        mediaMimeType: 'audio/mp4',
        mediaFileSizeBytes: _recordedFileSizeBytes,
        mediaDurationSeconds: _recordDurationSeconds > 0 ? _recordDurationSeconds.toDouble() : null,
        context: context,
      );

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint('Save voice annotation error: $e');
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
              color: AnnotationType.voice.color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.volume_up, color: Color(0xFFF59E0B), size: 20),
          ),
          const SizedBox(width: 8),
          const Text('New Voice Memo Annotation', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Audio Source Selection Tabs
              Container(
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(3),
                child: Row(
                  children: [
                    _buildSourceTab(0, 'Device Mic (Main)', Icons.mic),
                    _buildSourceTab(1, 'SLM Mic', Icons.sensors),
                    _buildSourceTab(2, 'Choose Audio', Icons.folder_open),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Recording / Audio Management Card
              if (_selectedSourceIndex == 0) ...[
                _buildDeviceMicCard(isDark),
              ] else if (_selectedSourceIndex == 1) ...[
                _buildSlmMicCard(isDark),
              ] else ...[
                _buildChooseAudioCard(isDark),
              ],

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
                  labelText: 'Voice Memo Description / Tag (Optional)',
                  hintText: 'e.g. Brief audio sample of construction pile driver, bird noise...',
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
            backgroundColor: const Color(0xFFF59E0B),
            foregroundColor: Colors.white,
          ),
          icon: _isSaving
              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.check, size: 16),
          label: Text(_isSaving ? 'Saving...' : 'Save Voice Memo'),
          onPressed: _isSaving ? null : _saveVoiceAnnotation,
        ),
      ],
    );
  }

  Widget _buildSourceTab(int index, String label, IconData icon) {
    final isSelected = _selectedSourceIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          if (!_isRecording) {
            setState(() => _selectedSourceIndex = index);
          }
        },
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFF59E0B) : Colors.transparent,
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

  Widget _buildDeviceMicCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.5), width: 0.8),
      ),
      child: Column(
        children: [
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
                        : (_recordedFilePath != null ? 'AUDIO READY (${_formatDuration(_recordDurationSeconds)})' : 'READY TO RECORD'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: _isRecording ? Colors.redAccent : null,
                    ),
                  ),
                ],
              ),
              if (_recordedFileSizeBytes != null)
                Text(
                  '${(_recordedFileSizeBytes! / 1024).toStringAsFixed(1)} KB',
                  style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!_isRecording)
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
                  icon: const Icon(Icons.fiber_manual_record, size: 16),
                  label: Text(_recordedFilePath != null ? 'Re-Record' : 'Record Mic'),
                  onPressed: _startRecording,
                )
              else
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF334155)),
                  icon: const Icon(Icons.stop, size: 16),
                  label: const Text('Stop Recording'),
                  onPressed: _stopRecording,
                ),
              if (_recordedFilePath != null && !_isRecording) ...[
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow, size: 16),
                  label: Text(_isPlaying ? 'Pause' : 'Play Review'),
                  onPressed: _togglePlayback,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSlmMicCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.6), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: Colors.amber),
              SizedBox(width: 6),
              Text('SLM Microphone Direct Audio', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Direct live audio streaming from the B&K 2255 microphone requires the BK72255-S licensed audio firmware profile on the instrument. For standard field surveys, Mobile/PC Microphone is recommended.',
            style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : const Color(0xFF78350F)),
          ),
        ],
      ),
    );
  }

  Widget _buildChooseAudioCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.5), width: 0.8),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _recordedFilePath != null
                      ? p.basename(_recordedFilePath!)
                      : 'No audio file selected (.m4a, .mp3, .wav, .aac)',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.file_open, size: 14),
                label: const Text('Browse'),
                onPressed: _pickAudioFile,
              ),
            ],
          ),
          if (_recordedFilePath != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow, size: 14),
                  label: Text(_isPlaying ? 'Pause' : 'Play'),
                  onPressed: _togglePlayback,
                ),
              ],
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
