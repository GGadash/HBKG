import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/session/session_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SLM Screen & Media Settings Defaults Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('AppState initializes with authoritative SLM screen & media defaults', () async {
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);

      // Default screen zoom must be 200% (2.0x)
      expect(appState.defaultScreenZoom, equals(2.0));
      expect(appState.defaultResampleMethod, equals('nearestNeighbor'));

      // Default media & video recording defaults
      expect(appState.defaultVideoContainer, equals('MP4'));
      expect(appState.defaultVideoProfile, equals('Still Image (Optimized)'));
      expect(appState.defaultVideoRateControl, equals('CRF'));
      expect(appState.defaultCrfQuality, equals(18.0));
      expect(appState.defaultCqQuality, equals(16.0));
      expect(appState.defaultVideoFps, equals('4 FPS (1x Native Default)'));

      // Default audio settings
      expect(appState.defaultAudioCodec, equals('FLAC'));
      expect(appState.defaultAudioQualityLevel, equals('High Quality (Hi-Res)'));
      expect(appState.defaultAudioCompressionEffort, equals(5.0));
      expect(appState.defaultAudioSampleRate, equals('48 kHz'));
      expect(appState.defaultAudioBitDepth, equals('24-bit'));
      expect(appState.defaultFlacCompression, equals(5.0));
      expect(appState.defaultFlacBitDepth, equals('24-bit'));
      expect(appState.defaultFlacSampleRate, equals('48 kHz'));
    });

    test('Updating screen and media defaults updates state and persists correctly', () async {
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);

      await appState.setDefaultScreenZoom(1.50);
      expect(appState.defaultScreenZoom, equals(1.50));

      await appState.setDefaultResampleMethod('lanczos');
      expect(appState.defaultResampleMethod, equals('lanczos'));

      await appState.setDefaultVideoSettings(
        container: 'MKV',
        profile: 'Standard Video',
        rateControl: 'CQ',
        cq: 20.0,
        fps: '8 FPS (2x Speed)',
      );
      expect(appState.defaultVideoContainer, equals('MKV'));
      expect(appState.defaultVideoProfile, equals('Standard Video'));
      expect(appState.defaultVideoRateControl, equals('CQ'));
      expect(appState.defaultCqQuality, equals(20.0));
      expect(appState.defaultVideoFps, equals('8 FPS (2x Speed)'));

      await appState.setDefaultAudioSettings(
        codec: 'AAC',
        aacBitrate: 256.0,
        aacProfile: 'HE-AAC v1',
        qualityLevel: 'Master (Lossless / 24-bit 48 kHz)',
        compressionEffort: 7.0,
        sampleRate: '96 kHz',
        bitDepth: '32-bit Float',
      );
      expect(appState.defaultAudioCodec, equals('AAC'));
      expect(appState.defaultAacBitrate, equals(256.0));
      expect(appState.defaultAacProfile, equals('HE-AAC v1'));
      expect(appState.defaultAudioQualityLevel, equals('Master (Lossless / 24-bit 48 kHz)'));
      expect(appState.defaultAudioCompressionEffort, equals(7.0));
      expect(appState.defaultAudioSampleRate, equals('96 kHz'));
      expect(appState.defaultAudioBitDepth, equals('32-bit Float'));
    });
  });
}
