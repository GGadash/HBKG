import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/constants/app_constants.dart';
import 'package:hbkg/core/network/webxi_client.dart';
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

      // Default screen zoom must be 200% (2.0x), and resample method must be Smart Auto ('auto')
      expect(appState.defaultScreenZoom, equals(2.0));
      expect(appState.defaultResampleMethod, equals('auto'));

      // Default media & video recording defaults
      expect(appState.defaultVideoContainer, equals('MP4'));
      expect(appState.defaultVideoPreset, equals('Slow'));
      expect(appState.defaultVideoProfile, equals('Still Image (Optimized)'));
      expect(appState.defaultVideoRateControl, equals('CRF'));
      expect(appState.defaultCrfQuality, equals(18.0));
      expect(appState.defaultCqQuality, equals(16.0));
      expect(appState.defaultVideoFps, equals('4 FPS (1x Native Default)'));

      // Default audio settings: Disabled by default (No audio / Mute)
      expect(appState.defaultEnableAudio, isFalse);
      expect(appState.defaultAudioCodec, equals('AAC'));
      expect(appState.defaultAudioQualityLevel, equals('High Quality (Hi-Res)'));
      expect(appState.defaultAudioCompressionEffort, equals(5.0));
      expect(appState.defaultAudioSampleRate, equals('48 kHz'));
      expect(appState.defaultAudioBitDepth, equals('24-bit'));
      expect(appState.defaultFlacCompression, equals(5.0));
      expect(appState.defaultFlacBitDepth, equals('24-bit'));
      expect(appState.defaultFlacSampleRate, equals('48 kHz'));
      expect(appState.defaultOpusRateControl, equals('VBR (Variable)'));
      expect(appState.defaultOpusComplexity, equals(10.0));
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
        preset: 'Very Fast',
        profile: 'Standard Video',
        rateControl: 'CQ',
        cq: 20.0,
        fps: '8 FPS (2x Speed)',
      );
      expect(appState.defaultVideoContainer, equals('MKV'));
      expect(appState.defaultVideoPreset, equals('Very Fast'));
      expect(appState.defaultVideoProfile, equals('Standard Video'));
      expect(appState.defaultVideoRateControl, equals('CQ'));
      expect(appState.defaultCqQuality, equals(20.0));
      expect(appState.defaultVideoFps, equals('8 FPS (2x Speed)'));

      await appState.setDefaultAudioSettings(
        enableAudio: true,
        codec: 'AAC',
        aacBitrate: 256.0,
        aacProfile: 'AAC-LC (Standard)',
        qualityLevel: 'Master (Lossless / 24-bit 48 kHz)',
        compressionEffort: 7.0,
        sampleRate: '96 kHz',
        bitDepth: '32-bit Float',
        opusRateControl: 'CBR (Constant)',
        opusComplexity: 8.0,
      );
      expect(appState.defaultEnableAudio, isTrue);
      expect(appState.defaultAudioCodec, equals('AAC'));
      expect(appState.defaultAacBitrate, equals(256.0));
      expect(appState.defaultAacProfile, equals('AAC-LC (Standard)'));
      expect(appState.defaultAudioQualityLevel, equals('Master (Lossless / 24-bit 48 kHz)'));
      expect(appState.defaultAudioCompressionEffort, equals(7.0));
      expect(appState.defaultAudioSampleRate, equals('96 kHz'));
      expect(appState.defaultAudioBitDepth, equals('32-bit Float'));
      expect(appState.defaultOpusRateControl, equals('CBR (Constant)'));
      expect(appState.defaultOpusComplexity, equals(8.0));
    });

    test('Developer GitHub URL in AppConstants is authoritative', () {
      expect(AppConstants.developerGithub, equals('https://github.com/GGadash/'));
    });

    test('Screen sleep power management defaults and persistence', () async {
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);

      // Both must default to true for seamless user experience
      expect(appState.autoWakeOnScreenshot, isTrue);
      expect(appState.keepAwakeDuringRecording, isTrue);

      await appState.setAutoWakeOnScreenshot(false);
      expect(appState.autoWakeOnScreenshot, isFalse);

      await appState.setKeepAwakeDuringRecording(false);
      expect(appState.keepAwakeDuringRecording, isFalse);
    });

    test('SlmScreenDiagnosticResult getters evaluate correctly', () {
      final awake = SlmScreenDiagnosticResult(
        isAvailable: true,
        isSleeping: false,
        fps: 8.2,
        message: 'Active display stream detected (~8.2 FPS). Instrument display is awake.',
        timestamp: DateTime.now(),
      );
      expect(awake.isAwakeAndActive, isTrue);
      expect(awake.isSleeping, isFalse);

      final sleeping = SlmScreenDiagnosticResult(
        isAvailable: true,
        isSleeping: true,
        fps: 0.0,
        message: 'Screen buffer is static (0.0 FPS). Physical display backlight/LEDs appear to be OFF.',
        timestamp: DateTime.now(),
      );
      expect(sleeping.isSleeping, isTrue);
      expect(sleeping.isAwakeAndActive, isFalse);
    });
  });
}
