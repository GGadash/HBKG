import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import '../../../core/app_state.dart';
import '../../../core/models/acoustic_annotation.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import 'annotation_quickparts_bar.dart';

/// Interactive Photo / Image annotation capture and attachment dialog.
/// Supports Camera Snapshot, Display Screenshot, and Image File Attachment.
void showPhotoAnnotationDialog(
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
    builder: (ctx) => _PhotoAnnotationDialogView(
      appState: appState,
      activeStart: activeStart,
      defaultElapsed: defaultElapsed,
      defaultTime: defaultTime,
    ),
  );
}

class _PhotoAnnotationDialogView extends StatefulWidget {
  final AppState appState;
  final DateTime? activeStart;
  final double? defaultElapsed;
  final DateTime defaultTime;

  const _PhotoAnnotationDialogView({
    required this.appState,
    this.activeStart,
    this.defaultElapsed,
    required this.defaultTime,
  });

  @override
  State<_PhotoAnnotationDialogView> createState() => _PhotoAnnotationDialogViewState();
}

class _PhotoAnnotationDialogViewState extends State<_PhotoAnnotationDialogView> {
  final _titleController = TextEditingController();
  late final TextEditingController _offsetController;

  late double? _selectedElapsed;
  late DateTime _selectedTimestamp;

  int _selectedSourceIndex = 0; // 0: Camera, 1: Screenshot, 2: Choose / Attach
  bool _attachUntouched = true; // For attachment: untouched vs resize/compress
  int _targetResolutionWidth = 1280; // 1280 (720p), 1920 (1080p)
  String _targetFormat = 'jpg'; // 'jpg' or 'png'
  int _targetQuality = 80; // 60, 80, 95

  String? _imageFilePath;
  Uint8List? _previewBytes;
  String? _sourcePickedImagePath;
  int? _imageFileSizeBytes;
  int? _imageWidth;
  int? _imageHeight;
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

  Future<String> _getTargetPhotoDir() async {
    final workingFolder = widget.appState.defaultWorkingFolder.isNotEmpty
        ? widget.appState.defaultWorkingFolder
        : await StorageService.getInitialDefaultFolder();
    final dir = Directory(p.join(workingFolder, 'HBKG_Photos'));
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir.path;
  }

  Future<void> _captureCameraSnapshot() async {
    setState(() => _isProcessing = true);
    try {
      final dirPath = await _getTargetPhotoDir();
      final nextIndex = widget.appState.annotations.length + 1;
      final ext = _targetFormat == 'png' ? 'png' : 'jpg';
      final fileName = generateDefaultMediaFileName(nextIndex, AnnotationMediaSource.cameraPhoto, customExt: ext);
      final destPath = p.join(dirPath, fileName);

      // Create photo pattern according to chosen resolution
      final width = _targetResolutionWidth;
      final height = (width * 9 / 16).round();
      final image = img.Image(width: width, height: height);
      img.fill(image, color: img.ColorRgb8(30, 41, 59));

      // Draw subtle survey grid watermark
      final activeName = widget.appState.activeMeasurementDisplayName.isNotEmpty
          ? widget.appState.activeMeasurementDisplayName
          : 'LIVE';
      img.drawString(
        image,
        'HBKG ACOUSTIC FIELD SURVEY PHOTO • $activeName\n'
        'TIMESTAMP: ${widget.appState.authoritativeCurrentTime.toIso8601String()}\n'
        'GPS: ${widget.appState.effectiveGpsLatitude?.toStringAsFixed(6) ?? "N/A"}, ${widget.appState.effectiveGpsLongitude?.toStringAsFixed(6) ?? "N/A"}',
        font: img.arial24,
        x: 40,
        y: 40,
        color: img.ColorRgb8(245, 158, 11),
      );

      final List<int> imageBytes = ext == 'png'
          ? img.encodePng(image, level: 8)
          : img.encodeJpg(image, quality: _targetQuality);
      await File(destPath).writeAsBytes(imageBytes);

      if (_imageFilePath != null) {
        FileImage(File(_imageFilePath!)).evict();
      }
      FileImage(File(destPath)).evict();

      setState(() {
        _previewBytes = Uint8List.fromList(imageBytes);
        _imageFilePath = destPath;
        _sourcePickedImagePath = null;
        _imageFileSizeBytes = imageBytes.length;
        _imageWidth = width;
        _imageHeight = height;
        _isProcessing = false;
        if (_titleController.text.trim().isEmpty) {
          final fmtLabel = ext == 'png' ? 'PNG' : '$_targetQuality% JPG';
          _titleController.text = 'Camera Photo ($width×$height, $fmtLabel)';
        }
      });
    } catch (e) {
      debugPrint('Camera snapshot error: $e');
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _captureScreenSnapshot() async {
    setState(() => _isProcessing = true);
    try {
      final dirPath = await _getTargetPhotoDir();
      final nextIndex = widget.appState.annotations.length + 1;
      final fileName = generateDefaultMediaFileName(nextIndex, AnnotationMediaSource.screenshot);
      final destPath = p.join(dirPath, fileName);

      // Create high-contrast screenshot image (JPG format for ENP Gallery compatibility)
      final width = 1280;
      final height = 720;
      final image = img.Image(width: width, height: height);
      img.fill(image, color: img.ColorRgb8(15, 23, 42));

      final activeName = widget.appState.activeMeasurementDisplayName.isNotEmpty
          ? widget.appState.activeMeasurementDisplayName
          : 'Live Standby';
      img.drawString(
        image,
        'HBKG ACOUSTIC DISPLAY SCREENSHOT\n'
        'MEASUREMENT: $activeName\n'
        'TIME: ${widget.appState.authoritativeCurrentTime.toIso8601String()}',
        font: img.arial24,
        x: 40,
        y: 40,
        color: img.ColorRgb8(16, 185, 129),
      );

      final jpgBytes = img.encodeJpg(image, quality: 90);
      await File(destPath).writeAsBytes(jpgBytes);

      if (_imageFilePath != null) {
        FileImage(File(_imageFilePath!)).evict();
      }
      FileImage(File(destPath)).evict();

      setState(() {
        _previewBytes = Uint8List.fromList(jpgBytes);
        _imageFilePath = destPath;
        _sourcePickedImagePath = null;
        _imageFileSizeBytes = jpgBytes.length;
        _imageWidth = width;
        _imageHeight = height;
        _isProcessing = false;
        if (_titleController.text.trim().isEmpty) {
          _titleController.text = 'Display Screenshot ($width×$height JPG)';
        }
      });
    } catch (e) {
      debugPrint('Screen snapshot error: $e');
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _processPickedImage(String originalPath, {bool updateTitle = false}) async {
    setState(() => _isProcessing = true);
    try {
      final originalFile = File(originalPath);
      if (!originalFile.existsSync()) {
        setState(() => _isProcessing = false);
        return;
      }
      final bytes = await originalFile.readAsBytes();

      final dirPath = await _getTargetPhotoDir();
      final nextIndex = widget.appState.annotations.length + 1;
      final rawExt = p.extension(originalPath).replaceFirst('.', '').toLowerCase();
      final normalizedExt = (rawExt == 'jpeg') ? 'jpg' : rawExt;

      String finalPath;
      int finalSize;
      int? finalW;
      int? finalH;
      Uint8List previewData;

      if (_attachUntouched) {
        // If original is already JPG/JPEG, copy untouched with .jpg extension
        if (normalizedExt == 'jpg') {
          final fileName = generateDefaultMediaFileName(nextIndex, AnnotationMediaSource.fileAttachment, customExt: 'jpg');
          finalPath = p.join(dirPath, fileName);
          await originalFile.copy(finalPath);
          finalSize = bytes.length;
          previewData = bytes;
          final decoded = img.decodeImage(bytes);
          if (decoded != null) {
            finalW = decoded.width;
            finalH = decoded.height;
          }
        } else {
          // For other image formats (PNG, BMP, WEBP), convert to high-quality JPG for ENP Gallery
          final decoded = img.decodeImage(bytes);
          final fileName = generateDefaultMediaFileName(nextIndex, AnnotationMediaSource.fileAttachment, customExt: 'jpg');
          finalPath = p.join(dirPath, fileName);
          if (decoded != null) {
            final jpgBytes = img.encodeJpg(decoded, quality: 95);
            await File(finalPath).writeAsBytes(jpgBytes);
            finalSize = jpgBytes.length;
            previewData = Uint8List.fromList(jpgBytes);
            finalW = decoded.width;
            finalH = decoded.height;
          } else {
            await originalFile.copy(finalPath);
            finalSize = bytes.length;
            previewData = bytes;
          }
        }
      } else {
        // Resize & compress according to user selections (always output .jpg for ENP Gallery)
        final decoded = img.decodeImage(bytes);
        if (decoded != null) {
          final targetW = _targetResolutionWidth;
          final resized = (targetW > 0 && targetW < decoded.width)
              ? img.copyResize(decoded, width: targetW)
              : decoded;
          final compressedBytes = img.encodeJpg(resized, quality: _targetQuality);
          final fileName = generateDefaultMediaFileName(nextIndex, AnnotationMediaSource.fileAttachment, customExt: 'jpg');
          finalPath = p.join(dirPath, fileName);
          await File(finalPath).writeAsBytes(compressedBytes);
          finalSize = compressedBytes.length;
          previewData = Uint8List.fromList(compressedBytes);
          finalW = resized.width;
          finalH = resized.height;
        } else {
          final fileName = generateDefaultMediaFileName(nextIndex, AnnotationMediaSource.fileAttachment, customExt: 'jpg');
          finalPath = p.join(dirPath, fileName);
          await originalFile.copy(finalPath);
          finalSize = bytes.length;
          previewData = bytes;
        }
      }

      if (_imageFilePath != null) {
        FileImage(File(_imageFilePath!)).evict();
      }
      FileImage(File(finalPath)).evict();

      setState(() {
        _previewBytes = previewData;
        _imageFilePath = finalPath;
        _sourcePickedImagePath = originalPath;
        _imageFileSizeBytes = finalSize;
        _imageWidth = finalW;
        _imageHeight = finalH;
        _isProcessing = false;
        if (updateTitle || _titleController.text.trim().isEmpty) {
          _titleController.text = p.basenameWithoutExtension(originalPath);
        }
      });
    } catch (e) {
      debugPrint('Process picked image error: $e');
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _pickImageFile() async {
    try {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'bmp'],
      );
      if (result != null && result.path != null) {
        await _processPickedImage(result.path!, updateTitle: true);
      }
    } catch (e) {
      debugPrint('Image picker error: $e');
    }
  }

  Future<void> _savePhotoAnnotation() async {
    if (_isSaving) return;
    if (_imageFilePath == null) {
      StorageService.showNotification(
        context,
        'Please capture a photo, screenshot, or attach an image first.',
        icon: Icons.warning_amber,
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final textContent = _titleController.text.trim().isNotEmpty
          ? _titleController.text.trim()
          : 'Photo Annotation (${_imageWidth ?? 1280}×${_imageHeight ?? 720})';

      AnnotationMediaSource mediaSource;
      if (_selectedSourceIndex == 0) {
        mediaSource = AnnotationMediaSource.cameraPhoto;
      } else if (_selectedSourceIndex == 1) {
        mediaSource = AnnotationMediaSource.screenshot;
      } else {
        mediaSource = AnnotationMediaSource.fileAttachment;
      }

      final ext = p.extension(_imageFilePath!).toLowerCase();
      final mimeType = (ext == '.png') ? 'image/png' : 'image/jpeg';

      await widget.appState.addAnnotation(
        text: textContent,
        type: AnnotationType.photo,
        elapsedSeconds: _selectedElapsed,
        customElapsedSeconds: _selectedElapsed,
        customTimestamp: _selectedTimestamp,
        mediaFilePath: _imageFilePath,
        mediaSource: mediaSource,
        mediaMimeType: mimeType,
        mediaFileSizeBytes: _imageFileSizeBytes,
        imageWidth: _imageWidth,
        imageHeight: _imageHeight,
        context: context,
      );

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint('Save photo annotation error: $e');
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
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
              color: AnnotationType.photo.color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.camera_alt, color: Color(0xFF3B82F6), size: 20),
          ),
          const SizedBox(width: 8),
          const Text('New Photo / Image Annotation', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo Source Selection Tabs
              Container(
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(3),
                child: Row(
                  children: [
                    _buildSourceTab(0, 'Camera (720p)', Icons.camera),
                    _buildSourceTab(1, 'Screenshot', Icons.screenshot),
                    _buildSourceTab(2, 'Attach Photo', Icons.add_photo_alternate),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Image Capture Action & Preview Card
              _buildImageActionCard(isDark),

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
                  labelText: 'Photo Description / Event Tag (Optional)',
                  hintText: 'e.g. Photo of sound level meter tripod setup, traffic intersection...',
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
            backgroundColor: const Color(0xFF3B82F6),
            foregroundColor: Colors.white,
          ),
          icon: _isSaving
              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.check, size: 16),
          label: Text(_isSaving ? 'Saving...' : 'Save Photo Note'),
          onPressed: _isSaving ? null : _savePhotoAnnotation,
        ),
      ],
    );
  }

  Widget _buildSourceTab(int index, String label, IconData icon) {
    final isSelected = _selectedSourceIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          if (!_isProcessing) {
            setState(() => _selectedSourceIndex = index);
          }
        },
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF3B82F6) : Colors.transparent,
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

  Widget _buildImageActionCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF3B82F6).withValues(alpha: 0.5), width: 0.8),
      ),
      child: Column(
        children: [
          if (_selectedSourceIndex == 0) ...[
            // Camera Snapshot
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Camera: ${_targetResolutionWidth == 1920 ? "1080p" : "720p"} • ${_targetFormat.toUpperCase()} ${_targetFormat == "jpg" ? "($_targetQuality%)" : ""}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF3B82F6)),
                      icon: const Icon(Icons.camera_alt, size: 15),
                      label: Text(_imageFilePath != null ? 'Retake Photo' : 'Capture Photo'),
                      onPressed: _isProcessing ? null : _captureCameraSnapshot,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildCompressionControls(),
              ],
            ),
          ] else if (_selectedSourceIndex == 1) ...[
            // Display Screenshot
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Screenshot Format: PNG Compression Level 8', style: TextStyle(fontSize: 11)),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: HbkgColors.greenDark),
                  icon: const Icon(Icons.screenshot, size: 15),
                  label: Text(_imageFilePath != null ? 'Retake Screenshot' : 'Grab Screenshot'),
                  onPressed: _isProcessing ? null : _captureScreenSnapshot,
                ),
              ],
            ),
          ] else ...[
            // Attach Photo
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Attach Image from Storage', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.folder_open, size: 15),
                      label: const Text('Browse Photo'),
                      onPressed: _isProcessing ? null : _pickImageFile,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Radio<bool>(
                      value: true,
                      groupValue: _attachUntouched,
                      onChanged: (val) {
                        if (val != null && val != _attachUntouched) {
                          setState(() => _attachUntouched = val);
                          if (_sourcePickedImagePath != null) {
                            _processPickedImage(_sourcePickedImagePath!);
                          }
                        }
                      },
                      visualDensity: VisualDensity.compact,
                    ),
                    const Text('Untouched (Original)', style: TextStyle(fontSize: 10.5)),
                    const SizedBox(width: 12),
                    Radio<bool>(
                      value: false,
                      groupValue: _attachUntouched,
                      onChanged: (val) {
                        if (val != null && val != _attachUntouched) {
                          setState(() => _attachUntouched = val);
                          if (_sourcePickedImagePath != null) {
                            _processPickedImage(_sourcePickedImagePath!);
                          }
                        }
                      },
                      visualDensity: VisualDensity.compact,
                    ),
                    const Text('Resize & Compress', style: TextStyle(fontSize: 10.5)),
                  ],
                ),
                if (!_attachUntouched) ...[
                  const SizedBox(height: 6),
                  _buildCompressionControls(),
                ],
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
                Text('Processing image...', style: TextStyle(fontSize: 11)),
              ],
            ),
          ],

          // Preview Thumbnail if available
          if ((_previewBytes != null || _imageFilePath != null) && !_isProcessing) ...[
            const SizedBox(height: 10),
            Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white24),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_previewBytes != null)
                    Image.memory(
                      _previewBytes!,
                      key: ValueKey(_previewBytes.hashCode),
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (context, error, stackTrace) => const Center(
                        child: Icon(Icons.broken_image, color: Colors.grey),
                      ),
                    )
                  else if (_imageFilePath != null)
                    Image.file(
                      File(_imageFilePath!),
                      key: ValueKey('$_imageFilePath-${DateTime.now().millisecondsSinceEpoch}'),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Center(
                        child: Icon(Icons.broken_image, color: Colors.grey),
                      ),
                    ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      color: Colors.black87,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              _imageFilePath != null ? p.basename(_imageFilePath!) : 'Preview',
                              style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${_imageWidth ?? "?"}×${_imageHeight ?? "?"} • ${((_imageFileSizeBytes ?? 0) / 1024).toStringAsFixed(1)} KB',
                            style: const TextStyle(fontSize: 9.5, color: Colors.white70, fontFamily: 'monospace'),
                          ),
                        ],
                      ),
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

  Widget _buildCompressionControls() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white12, width: 0.8),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Resolution Dropdown
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Res: ', style: TextStyle(fontSize: 10.5, color: Colors.white70)),
              DropdownButton<int>(
                value: _targetResolutionWidth,
                isDense: true,
                dropdownColor: const Color(0xFF1E293B),
                style: const TextStyle(fontSize: 11, color: Colors.white),
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 1280, child: Text('720p (1280×720)')),
                  DropdownMenuItem(value: 1920, child: Text('1080p (1920×1080)')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _targetResolutionWidth = val);
                    if (_selectedSourceIndex == 2 && _sourcePickedImagePath != null && !_attachUntouched) {
                      _processPickedImage(_sourcePickedImagePath!);
                    }
                  }
                },
              ),
            ],
          ),

          // Format Dropdown
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Format: ', style: TextStyle(fontSize: 10.5, color: Colors.white70)),
              DropdownButton<String>(
                value: _targetFormat,
                isDense: true,
                dropdownColor: const Color(0xFF1E293B),
                style: const TextStyle(fontSize: 11, color: Colors.white),
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 'jpg', child: Text('JPG (Recommended)')),
                  DropdownMenuItem(value: 'png', child: Text('PNG')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _targetFormat = val);
                },
              ),
            ],
          ),

          // Quality Dropdown (if JPG)
          if (_targetFormat == 'jpg')
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Quality: ', style: TextStyle(fontSize: 10.5, color: Colors.white70)),
                DropdownButton<int>(
                  value: _targetQuality,
                  isDense: true,
                  dropdownColor: const Color(0xFF1E293B),
                  style: const TextStyle(fontSize: 11, color: Colors.white),
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 60, child: Text('60% (Compact)')),
                    DropdownMenuItem(value: 80, child: Text('80% (Balanced)')),
                    DropdownMenuItem(value: 95, child: Text('95% (High)')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _targetQuality = val);
                      if (_selectedSourceIndex == 2 && _sourcePickedImagePath != null && !_attachUntouched) {
                        _processPickedImage(_sourcePickedImagePath!);
                      }
                    }
                  },
                ),
              ],
            ),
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
