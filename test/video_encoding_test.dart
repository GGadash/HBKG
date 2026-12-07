import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/services/video_encoding_service.dart';
import 'package:path/path.dart' as p;

void main() {
  group('VideoEncodingService Tests', () {
    test('findFfmpegPath detects installed FFmpeg binary on host system', () async {
      final path = await VideoEncodingService.findFfmpegPath();
      if (path == null) {
        // Gracefully skip on environments without FFmpeg installed
        return;
      }
      expect(await File(path).exists(), isTrue);
    });

    test('encodeFramesToVideo produces valid MP4 file from sequential frames', () async {
      final ffmpegPath = await VideoEncodingService.findFfmpegPath();
      if (ffmpegPath == null) {
        // Skip if FFmpeg is not installed
        return;
      }

      // Create a temporary directory with 4 synthetic 240x320 PNG images
      final tempDir = await Directory.systemTemp.createTemp('hbkg_unit_test_video_');
      
      // Generate or load sample PNG frame bytes (self-contained, no root dependency)
      final existingScreenshot = File('screenshots/03_slm_screen_live_remote.png');
      final Uint8List pngBytes;
      if (existingScreenshot.existsSync()) {
        pngBytes = await existingScreenshot.readAsBytes();
      } else {
        // Authoritative minimal 2x2 valid PNG header and payload
        pngBytes = Uint8List.fromList(const [
          0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
          0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
          0x00, 0x00, 0x00, 0x02, 0x00, 0x00, 0x00, 0x02,
          0x08, 0x02, 0x00, 0x00, 0x00, 0xFD, 0xD4, 0x9A,
          0x73, 0x00, 0x00, 0x00, 0x15, 0x49, 0x44, 0x41,
          0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
          0x1F, 0x63, 0x60, 0x60, 0x00, 0x00, 0x02, 0x04,
          0x00, 0x01, 0x5B, 0x64, 0x19, 0xE6, 0x00, 0x00,
          0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42,
          0x60, 0x82,
        ]);
      }

      for (int i = 1; i <= 4; i++) {
        final frameFile = File(p.join(tempDir.path, 'frame_${i.toString().padLeft(5, '0')}.png'));
        await frameFile.writeAsBytes(pngBytes);
      }

      final outMp4 = p.join(tempDir.path, 'test_output.mp4');
      final result = await VideoEncodingService.encodeFramesToVideo(
        framesDirectory: tempDir,
        outputFilePath: outMp4,
        fps: 4,
        preset: 'fast',
        tune: 'stillimage',
        rateControlMode: 'CRF',
        crfQuality: 18.0,
        audioEncoder: 'None (Mute Video)',
        frameCount: 4,
      );

      expect(result.success, isTrue);
      expect(result.exitCode, equals(0));
      expect(result.fileSizeBytes, greaterThan(100));
      expect(await File(outMp4).exists(), isTrue);

      // Test with default Slow preset and enableAudio: false (-an)
      final outSlowMp4 = p.join(tempDir.path, 'test_slow_no_audio.mp4');
      final resultSlow = await VideoEncodingService.encodeFramesToVideo(
        framesDirectory: tempDir,
        outputFilePath: outSlowMp4,
        fps: 4,
        preset: 'Slow',
        tune: 'Still Image (Optimized)',
        rateControlMode: 'CRF',
        crfQuality: 18.0,
        enableAudio: false,
        frameCount: 4,
      );

      expect(resultSlow.success, isTrue);
      expect(resultSlow.exitCode, equals(0));
      expect(resultSlow.fileSizeBytes, greaterThan(100));
      expect(await File(outSlowMp4).exists(), isTrue);

      // Clean up
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    });
  });
}
