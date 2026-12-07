import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

/// Result of video encoding operation
class VideoEncodingResult {
  final bool success;
  final String? outputFilePath;
  final int fileSizeBytes;
  final int frameCount;
  final String? errorMessage;
  final int exitCode;

  const VideoEncodingResult({
    required this.success,
    this.outputFilePath,
    this.fileSizeBytes = 0,
    this.frameCount = 0,
    this.errorMessage,
    this.exitCode = 0,
  });
}

/// Service that locates FFmpeg on the host system and encodes image frames into standard MP4/MKV video files.
class VideoEncodingService {
  static String? _cachedFfmpegPath;

  /// Attempts to discover an available FFmpeg binary on the system.
  static Future<String?> findFfmpegPath() async {
    if (_cachedFfmpegPath != null && await File(_cachedFfmpegPath!).exists()) {
      return _cachedFfmpegPath;
    }

    final List<String> candidatePaths = [];

    // 1. Direct environment variable or user dBMacros path
    final userProfile = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '';
    if (userProfile.isNotEmpty) {
      candidatePaths.add(p.join(userProfile, 'dBMacros', 'ffmpeg.exe'));
    }

    // 2. Beside current application binary
    try {
      final appDir = p.dirname(Platform.resolvedExecutable);
      candidatePaths.add(p.join(appDir, 'ffmpeg.exe'));
      candidatePaths.add(p.join(appDir, 'ffmpeg', 'bin', 'ffmpeg.exe'));
    } catch (_) {}

    // 3. Common Windows directories
    if (Platform.isWindows) {
      final localAppData = Platform.environment['LOCALAPPDATA'] ?? '';
      if (localAppData.isNotEmpty) {
        candidatePaths.add(p.join(localAppData, 'Programs', 'ffmpeg', 'bin', 'ffmpeg.exe'));
      }
      final programFiles = Platform.environment['ProgramFiles'] ?? 'C:\\Program Files';
      candidatePaths.add(p.join(programFiles, 'ffmpeg', 'bin', 'ffmpeg.exe'));
      candidatePaths.add('C:\\ffmpeg\\bin\\ffmpeg.exe');
      candidatePaths.add('C:\\tools\\ffmpeg\\bin\\ffmpeg.exe');
    }

    // Check candidate paths
    for (final path in candidatePaths) {
      if (await File(path).exists()) {
        if (await _verifyFfmpeg(path)) {
          _cachedFfmpegPath = path;
          return path;
        }
      }
    }

    // 4. Try PATH lookup using 'where' (Windows) or 'which' (Linux/macOS)
    try {
      final lookupCmd = Platform.isWindows ? 'where.exe' : 'which';
      final res = await Process.run(lookupCmd, ['ffmpeg']);
      if (res.exitCode == 0) {
        final lines = (res.stdout as String)
            .split(RegExp(r'\r?\n'))
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty);
        for (final line in lines) {
          if (await File(line).exists() && await _verifyFfmpeg(line)) {
            _cachedFfmpegPath = line;
            return line;
          }
        }
      }
    } catch (e) {
      debugPrint('VideoEncodingService PATH lookup exception: $e');
    }

    return null;
  }

  /// Verifies an FFmpeg binary by invoking it with `-version`
  static Future<bool> _verifyFfmpeg(String path) async {
    try {
      final result = await Process.run(path, ['-version']).timeout(
        const Duration(seconds: 3),
      );
      return result.exitCode == 0;
    } catch (e) {
      debugPrint('VideoEncodingService verification failed for $path: $e');
      return false;
    }
  }

  /// Returns true if an active FFmpeg binary is available
  static Future<bool> isFfmpegAvailable() async {
    return (await findFfmpegPath()) != null;
  }

  /// Directly synthesizes a pristine H.264/AAC 720p MP4 video with FFmpeg via lavfi,
  /// avoiding slow per-frame image creation loops in Dart.
  static Future<VideoEncodingResult> synthesizeVideoDirect({
    required String outputFilePath,
    required double durationSeconds,
    double crfQuality = 25.0,
  }) async {
    final ffmpegPath = await findFfmpegPath();
    if (ffmpegPath == null) {
      return const VideoEncodingResult(
        success: false,
        errorMessage: 'FFmpeg binary was not found on this system.',
      );
    }

    final outDir = Directory(p.dirname(outputFilePath));
    if (!await outDir.exists()) {
      await outDir.create(recursive: true);
    }

    final destinationFile = File(outputFilePath);
    if (await destinationFile.exists()) {
      try {
        await destinationFile.delete();
      } catch (_) {}
    }

    final dur = max(1.0, durationSeconds);
    final crf = crfQuality.round().clamp(10, 45);

    final args = <String>[
      '-y',
      '-f', 'lavfi',
      '-i', 'color=c=0x0f172a:s=1280x720:d=${dur.toStringAsFixed(2)}',
      '-f', 'lavfi',
      '-i', 'anullsrc=r=44100:cl=stereo',
      '-t', dur.toStringAsFixed(2),
      '-c:v', 'libx264',
      '-preset', 'ultrafast',
      '-crf', '$crf',
      '-pix_fmt', 'yuv420p',
      '-c:a', 'aac',
      '-b:a', '128k',
      '-movflags', '+faststart',
      outputFilePath,
    ];

    try {
      final res = await Process.run(ffmpegPath, args);
      if (res.exitCode == 0 && await destinationFile.exists()) {
        final size = await destinationFile.length();
        return VideoEncodingResult(
          success: true,
          outputFilePath: outputFilePath,
          fileSizeBytes: size,
          frameCount: (dur * 30).round(),
          exitCode: 0,
        );
      } else {
        return VideoEncodingResult(
          success: false,
          errorMessage: 'FFmpeg direct synthesis failed (exit ${res.exitCode}): ${res.stderr}',
          exitCode: res.exitCode,
        );
      }
    } catch (e) {
      return VideoEncodingResult(
        success: false,
        errorMessage: 'FFmpeg execution error: $e',
      );
    }
  }

  /// Encodes a sequence of sequentially numbered PNG images (`frame_%05d.png`) into a video file.
  static Future<VideoEncodingResult> encodeFramesToVideo({
    required Directory framesDirectory,
    required String outputFilePath,
    int fps = 4,
    String preset = 'Slow',
    String tune = 'Still Image (Optimized)',
    String rateControlMode = 'CRF',
    double crfQuality = 18.0,
    double cqQuality = 16.0,
    bool enableAudio = false,
    String audioEncoder = 'None',
    String audioRateControl = 'CBR (Constant)',
    double audioBitrate = 192.0,
    String audioSampleRate = '48 kHz',
    String audioBitDepth = '24-bit',
    double flacCompression = 5.0,
    double opusComplexity = 10.0,
    String opusApplication = 'Audio / Music (Full Band)',
    String opusFrameSize = '20 ms',
    int frameCount = 0,
  }) async {
    final ffmpegPath = await findFfmpegPath();
    if (ffmpegPath == null) {
      return VideoEncodingResult(
        success: false,
        frameCount: frameCount,
        errorMessage: 'FFmpeg binary was not found on this system.',
      );
    }

    // Ensure parent output directory exists
    final outDir = Directory(p.dirname(outputFilePath));
    if (!await outDir.exists()) {
      await outDir.create(recursive: true);
    }

    // Delete existing destination file if present
    final destinationFile = File(outputFilePath);
    if (await destinationFile.exists()) {
      try {
        await destinationFile.delete();
      } catch (_) {}
    }

    // Map x264 preset (Full 10-preset x264 list in order: ultrafast, superfast, veryfast, faster, fast, medium, slow, slower, veryslow, placebo)
    String x264Preset = 'slow';
    final lowerPreset = preset.toLowerCase().replaceAll(' ', '').replaceAll('-', '');
    if (lowerPreset.contains('ultrafast')) {
      x264Preset = 'ultrafast';
    } else if (lowerPreset.contains('superfast')) {
      x264Preset = 'superfast';
    } else if (lowerPreset.contains('veryfast')) {
      x264Preset = 'veryfast';
    } else if (lowerPreset.contains('faster')) {
      x264Preset = 'faster';
    } else if (lowerPreset.contains('veryslow')) {
      x264Preset = 'veryslow';
    } else if (lowerPreset.contains('slower')) {
      x264Preset = 'slower';
    } else if (lowerPreset.contains('slow')) {
      x264Preset = 'slow';
    } else if (lowerPreset.contains('fast')) {
      x264Preset = 'fast';
    } else if (lowerPreset.contains('placebo')) {
      x264Preset = 'placebo';
    } else if (lowerPreset.contains('medium')) {
      x264Preset = 'medium';
    } else {
      x264Preset = 'slow';
    }

    // Map tune
    String x264Tune = 'stillimage';
    final lowerTune = tune.toLowerCase();
    if (lowerTune.contains('fast decode') || lowerTune.contains('fastdecode')) {
      x264Tune = 'fastdecode';
    } else if (lowerTune.contains('animation')) {
      x264Tune = 'animation';
    } else if (lowerTune.contains('film')) {
      x264Tune = 'film';
    } else if (lowerTune.contains('grain')) {
      x264Tune = 'grain';
    } else if (lowerTune.contains('standard') || lowerTune.contains('none')) {
      x264Tune = '';
    } else {
      x264Tune = 'stillimage';
    }

    // Build FFmpeg command arguments
    final inputPattern = p.join(framesDirectory.path, 'frame_%05d.png');
    final List<String> args = [
      '-y',
      '-framerate',
      '$fps',
      '-i',
      inputPattern,
    ];

    // Audio stream configuration (Disabled by default: -an)
    int sampleRateHz = 48000;
    if (audioSampleRate.contains('96')) {
      sampleRateHz = 96000;
    } else if (audioSampleRate.contains('44.1')) {
      sampleRateHz = 44100;
    } else if (audioSampleRate.contains('24')) {
      sampleRateHz = 24000;
    } else if (audioSampleRate.contains('16')) {
      sampleRateHz = 16000;
    }

    final lowerAudio = audioEncoder.toLowerCase();
    if (!enableAudio || lowerAudio.contains('none') || lowerAudio.contains('mute') || lowerAudio.isEmpty) {
      args.add('-an');
    } else if (lowerAudio.contains('aac')) {
      final br = audioBitrate > 0 ? '${audioBitrate.round()}k' : '192k';
      final mode = audioRateControl.toLowerCase();
      args.addAll([
        '-f',
        'lavfi',
        '-i',
        'anullsrc=channel_layout=stereo:sample_rate=$sampleRateHz',
        '-c:a',
        'aac',
      ]);
      if (mode.contains('vbr')) {
        args.addAll(['-q:a', '4']);
      } else {
        // CBR or ABR
        args.addAll(['-b:a', br]);
      }
      args.add('-shortest');
    } else if (lowerAudio.contains('opus')) {
      final br = audioBitrate > 0 ? '${audioBitrate.round()}k' : '128k';
      final mode = audioRateControl.toLowerCase();
      final app = opusApplication.toLowerCase();
      args.addAll([
        '-f',
        'lavfi',
        '-i',
        'anullsrc=channel_layout=stereo:sample_rate=48000',
        '-c:a',
        'opus',
        '-b:a',
        br,
        '-compression_level',
        opusComplexity.toInt().toString(),
      ]);
      if (mode.contains('cbr')) {
        args.addAll(['-vbr', 'off']);
      } else if (mode.contains('constrained')) {
        args.addAll(['-vbr', 'constrained']);
      } else {
        args.addAll(['-vbr', 'on']);
      }
      if (app.contains('voip') || app.contains('speech')) {
        args.addAll(['-application', 'voip']);
      } else if (app.contains('lowdelay') || app.contains('low delay')) {
        args.addAll(['-application', 'lowdelay']);
      } else {
        args.addAll(['-application', 'audio']);
      }
      args.add('-shortest');
    } else if (lowerAudio.contains('flac')) {
      args.addAll([
        '-f',
        'lavfi',
        '-i',
        'anullsrc=channel_layout=stereo:sample_rate=$sampleRateHz',
        '-c:a',
        'flac',
        '-compression_level',
        flacCompression.toInt().toString(),
      ]);
      if (audioBitDepth.contains('16')) {
        args.addAll(['-sample_fmt', 's16']);
      } else {
        args.addAll(['-sample_fmt', 's32']);
      }
      args.addAll([
        '-strict',
        '-2',
        '-shortest',
      ]);
    } else {
      args.add('-an');
    }

    // Video codec, pixel format, padding for even dimensions (required by libx264 yuv420p)
    args.addAll([
      '-c:v',
      'libx264',
      '-pix_fmt',
      'yuv420p',
      '-vf',
      'pad=ceil(iw/2)*2:ceil(ih/2)*2',
      '-preset',
      x264Preset,
    ]);
    if (x264Tune.isNotEmpty) {
      args.addAll(['-tune', x264Tune]);
    }

    // Rate control
    if (rateControlMode == 'CRF') {
      args.addAll(['-crf', crfQuality.toInt().toString()]);
    } else {
      args.addAll(['-q:v', cqQuality.toInt().toString()]);
    }

    // Container faststart optimization for instant streaming / playback
    args.addAll([
      '-movflags',
      '+faststart',
      outputFilePath,
    ]);

    try {
      debugPrint('Executing FFmpeg: $ffmpegPath ${args.join(" ")}');
      final result = await Process.run(ffmpegPath, args);

      if (result.exitCode == 0 && await destinationFile.exists()) {
        final size = await destinationFile.length();
        return VideoEncodingResult(
          success: true,
          outputFilePath: outputFilePath,
          fileSizeBytes: size,
          frameCount: frameCount,
          exitCode: 0,
        );
      } else {
        final errText = (result.stderr as String).trim();
        debugPrint('FFmpeg execution error (code ${result.exitCode}): $errText');
        return VideoEncodingResult(
          success: false,
          outputFilePath: outputFilePath,
          frameCount: frameCount,
          exitCode: result.exitCode,
          errorMessage: errText.isNotEmpty ? errText : 'FFmpeg process failed with code ${result.exitCode}',
        );
      }
    } catch (e) {
      debugPrint('VideoEncodingService execution exception: $e');
      return VideoEncodingResult(
        success: false,
        frameCount: frameCount,
        errorMessage: e.toString(),
      );
    }
  }
}
