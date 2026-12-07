import 'dart:io';
import 'dart:typed_data';
import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/constants/app_constants.dart';
import 'package:hbkg/core/services/demo_audio_service.dart';
import 'package:hbkg/core/simulation/demo_engine.dart';

class MockGlobalAudioplayersPlatform extends GlobalAudioplayersPlatformInterface {
  @override
  Future<void> init() async {}

  @override
  Future<void> setGlobalAudioContext(AudioContext ctx) async {}

  @override
  Future<void> emitGlobalLog(String message) async {}

  @override
  Future<void> emitGlobalError(String code, String message) async {}

  @override
  Stream<GlobalAudioEvent> getGlobalEventStream() => const Stream.empty();
}

class MockAudioplayersPlatform extends AudioplayersPlatformInterface {
  @override
  Future<void> create(String playerId) async {}

  @override
  Future<void> dispose(String playerId) async {}

  @override
  Future<void> pause(String playerId) async {}

  @override
  Future<void> stop(String playerId) async {}

  @override
  Future<void> resume(String playerId) async {}

  @override
  Future<void> release(String playerId) async {}

  @override
  Future<void> seek(String playerId, Duration position) async {}

  @override
  Future<void> setBalance(String playerId, double balance) async {}

  @override
  Future<void> setPlaybackRate(String playerId, double playbackRate) async {}

  @override
  Future<void> setPlayerMode(String playerId, PlayerMode playerMode) async {}

  @override
  Future<void> setReleaseMode(String playerId, ReleaseMode releaseMode) async {}

  @override
  Future<void> setSourceBytes(String playerId, Uint8List bytes, {String? mimeType}) async {}

  @override
  Future<void> setSourceUrl(String playerId, String url, {bool? isLocal, String? mimeType}) async {}

  @override
  Future<void> setVolume(String playerId, double volume) async {}

  @override
  Future<void> setAudioContext(String playerId, AudioContext context) async {}

  @override
  Future<int?> getCurrentPosition(String playerId) async => 0;

  @override
  Future<int?> getDuration(String playerId) async => 0;

  @override
  Future<void> emitError(String playerId, String code, String message) async {}

  @override
  Future<void> emitLog(String playerId, String message) async {}

  @override
  Stream<AudioEvent> getEventStream(String playerId) => const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GlobalAudioplayersPlatformInterface.instance = MockGlobalAudioplayersPlatform();
    AudioplayersPlatformInterface.instance = MockAudioplayersPlatform();
  });

  group('DemoPlaylistItem & Extension Support', () {
    test('Verifies supported audio format extensions', () {
      expect(DemoAudioService.supportedExtensions.contains('opus'), isTrue);
      expect(DemoAudioService.supportedExtensions.contains('mp3'), isTrue);
      expect(DemoAudioService.supportedExtensions.contains('aac'), isTrue);
      expect(DemoAudioService.supportedExtensions.contains('m4a'), isTrue);
      expect(DemoAudioService.supportedExtensions.contains('wav'), isTrue);
      expect(DemoAudioService.supportedExtensions.contains('flac'), isTrue);

      // Rejects non-audio extensions
      expect(DemoAudioService.supportedExtensions.contains('txt'), isFalse);
      expect(DemoAudioService.supportedExtensions.contains('png'), isFalse);
      expect(DemoAudioService.supportedExtensions.contains('mp4'), isFalse);
    });

    test('DemoPlaylistItem formats duration and file size properly', () {
      final item = DemoPlaylistItem(
        id: 'sample_01',
        filePath: 'E:/audio/sample.opus',
        fileName: 'Traffic_city-traffic_LQ.opus',
        title: 'City Traffic',
        extension: 'opus',
        fileSizeBytes: 273024,
        duration: const Duration(minutes: 2, seconds: 15),
        acousticCategory: 'traffic',
      );

      expect(item.formattedDuration, equals('02:15'));
      expect(item.formattedSize, equals('266.6 KB'));
      expect(item.formatBadge, equals('OPUS'));

      final largeItem = DemoPlaylistItem(
        id: 'sample_02',
        filePath: 'E:/audio/large.wav',
        fileName: 'Large_Sound.wav',
        title: 'Large Sound',
        extension: 'wav',
        fileSizeBytes: 1048576 * 5, // 5 MB
        duration: Duration.zero,
        acousticCategory: 'general',
      );

      expect(largeItem.formattedDuration, equals('--:--'));
      expect(largeItem.formattedSize, equals('5.00 MB'));
      expect(largeItem.formatBadge, equals('WAV'));
    });
  });

  group('DemoAudioService Playlist Manipulation & Move Handlers', () {
    late DemoAudioService audioService;
    late Directory tempDir;

    setUp(() {
      audioService = DemoAudioService();
      tempDir = Directory.systemTemp.createTempSync('hbkg_test_audio_');
      // Create test dummy audio files
      File('${tempDir.path}/01_traffic.opus').writeAsStringSync('dummy');
      File('${tempDir.path}/02_birds.mp3').writeAsStringSync('dummy');
      File('${tempDir.path}/03_industrial.flac').writeAsStringSync('dummy');
      File('${tempDir.path}/04_music.wav').writeAsStringSync('dummy');
      File('${tempDir.path}/05_notes.txt').writeAsStringSync('ignore me');
    });

    tearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    test('Scans folder, filters audio extensions, and ignores non-audio files', () async {
      await audioService.scanFolder(tempDir.path);
      expect(audioService.playlist.length, equals(4));

      final names = audioService.playlist.map((e) => e.fileName).toList();
      expect(names, contains('01_traffic.opus'));
      expect(names, contains('02_birds.mp3'));
      expect(names, contains('03_industrial.flac'));
      expect(names, contains('04_music.wav'));
      expect(names, isNot(contains('05_notes.txt')));
    });

    test('Drag-and-drop reordering (reorderTrack) updates playlist order accurately', () async {
      await audioService.scanFolder(tempDir.path);

      // Initial order: 01_traffic, 02_birds, 03_industrial, 04_music
      expect(audioService.playlist[0].fileName, equals('01_traffic.opus'));
      expect(audioService.playlist[1].fileName, equals('02_birds.mp3'));

      // Move track 0 down to index 2
      audioService.reorderTrack(0, 2);

      // Expected order: 02_birds, 01_traffic, 03_industrial, 04_music
      expect(audioService.playlist[0].fileName, equals('02_birds.mp3'));
      expect(audioService.playlist[1].fileName, equals('01_traffic.opus'));
      expect(audioService.playlist[2].fileName, equals('03_industrial.flac'));
    });

    test('Manual move up and down handlers work cleanly with boundary safety', () async {
      await audioService.scanFolder(tempDir.path);

      // Move top track up (should be a no-op)
      audioService.moveTrackUp(0);
      expect(audioService.playlist[0].fileName, equals('01_traffic.opus'));

      // Move track 1 up
      audioService.moveTrackUp(1);
      expect(audioService.playlist[0].fileName, equals('02_birds.mp3'));
      expect(audioService.playlist[1].fileName, equals('01_traffic.opus'));

      // Move bottom track down (should be a no-op)
      final lastIdx = audioService.playlist.length - 1;
      audioService.moveTrackDown(lastIdx);
      expect(audioService.playlist[lastIdx].fileName, equals('04_music.wav'));

      // Move track 0 down
      audioService.moveTrackDown(0);
      expect(audioService.playlist[0].fileName, equals('01_traffic.opus'));
      expect(audioService.playlist[1].fileName, equals('02_birds.mp3'));
    });

    test('Sort A-Z orders playlist alphabetically', () async {
      await audioService.scanFolder(tempDir.path);
      audioService.reorderTrack(0, 4); // Put 01 at the end

      expect(audioService.playlist.last.fileName, equals('01_traffic.opus'));
      audioService.sortAlphabetical();
      expect(audioService.playlist.first.fileName, equals('01_traffic.opus'));
    });

    test('Volume and dB gain adjustments clamp to safe acoustic ranges', () {
      audioService.setVolume(0.5);
      expect(audioService.volume, equals(0.5));

      audioService.setVolume(1.5);
      expect(audioService.volume, equals(1.0));

      audioService.setVolume(-0.2);
      expect(audioService.volume, equals(0.0));

      audioService.setDbGain(6.0);
      expect(audioService.dbGain, equals(6.0));

      audioService.setDbGain(25.0);
      expect(audioService.dbGain, equals(18.0)); // Clamped to +18 dB

      audioService.setDbGain(-25.0);
      expect(audioService.dbGain, equals(-18.0)); // Clamped to -18 dB
    });

    test('Loop mode toggles correctly (playlist, track, none)', () {
      expect(audioService.loopMode, equals(DemoLoopMode.playlist));

      audioService.setLoopMode(DemoLoopMode.track);
      expect(audioService.loopMode, equals(DemoLoopMode.track));

      audioService.setLoopMode(DemoLoopMode.none);
      expect(audioService.loopMode, equals(DemoLoopMode.none));

      audioService.cycleLoopMode();
      expect(audioService.loopMode, equals(DemoLoopMode.playlist));
    });

    test('Physical speaker output toggles correctly', () {
      expect(audioService.speakerOutputEnabled, isTrue);

      audioService.setSpeakerOutputEnabled(false);
      expect(audioService.speakerOutputEnabled, isFalse);

      audioService.setSpeakerOutputEnabled(true);
      expect(audioService.speakerOutputEnabled, isTrue);
    });

    test('resolvePlayableFilePath resolves non-opus or transcodes opus', () async {
      final mp3Path = '${tempDir.path}/02_birds.mp3';
      final resolvedMp3 = await audioService.resolvePlayableFilePath(mp3Path, 'mp3');
      expect(resolvedMp3, equals(mp3Path));

      final opusPath = '${tempDir.path}/01_traffic.opus';
      final resolvedOpus = await audioService.resolvePlayableFilePath(opusPath, 'opus');
      expect(resolvedOpus, isNotEmpty);
    });
  });

  group('DemoEngine Acoustic Level & Spectrum Synchronization', () {
    late DemoEngine demoEngine;
    late DemoAudioService audioService;

    setUp(() {
      demoEngine = DemoEngine();
      audioService = DemoAudioService();
      demoEngine.audioService = audioService;
    });

    test('Profile 0 is Custom Actual Audio File / Playlist', () {
      expect(DemoProfile.audioPlayback.index, equals(0));

      demoEngine.setProfile(DemoProfile.audioPlayback);
      expect(demoEngine.profile, equals(DemoProfile.audioPlayback));
    });

    test('Generates valid acoustic data when audio playback is stopped', () {
      demoEngine.setProfile(DemoProfile.audioPlayback);
      demoEngine.setFrequencyMode(FrequencyMode.extended);

      final sample = demoEngine.generateSample();
      expect(sample.spectrum13Octave.length, equals(36));
      expect(sample.laf, greaterThan(20.0));
      expect(sample.laf, lessThan(60.0)); // Ambient floor
      expect(sample.laeq, greaterThan(20.0));
    });

    test('Acoustic profile metrics compute specific frequency signatures', () {
      final metrics = audioService.getAcousticProfileMetrics(1.0);
      expect(metrics.containsKey('level'), isTrue);
      expect(metrics.containsKey('centerHz'), isTrue);
      expect(metrics.containsKey('lowRolloff'), isTrue);
      expect(metrics.containsKey('highRolloff'), isTrue);
      expect(metrics.containsKey('category'), isTrue);
    });
  });
}
