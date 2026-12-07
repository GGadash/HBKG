import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'video_encoding_service.dart';

/// Audio Loop Mode selection for Demo Playlist.
enum DemoLoopMode {
  playlist, // Loop entire playlist (Default per specification)
  track, // Repeat currently selected track continuously
  none, // Stop playback when playlist ends
}

/// A playable audio track in the Demo Playlist.
class DemoPlaylistItem {
  final String id;
  final String filePath;
  final String fileName;
  final String title;
  final String extension;
  final int fileSizeBytes;
  Duration duration;
  final String acousticCategory; // e.g., 'traffic', 'birds', 'industrial', 'impulse', 'music', 'general'

  DemoPlaylistItem({
    required this.id,
    required this.filePath,
    required this.fileName,
    required this.title,
    required this.extension,
    required this.fileSizeBytes,
    this.duration = Duration.zero,
    required this.acousticCategory,
  });

  String get formattedDuration {
    if (duration == Duration.zero) return '--:--';
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get formattedSize {
    if (fileSizeBytes <= 0) return '';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  String get formatBadge => extension.toUpperCase();
}

/// Service managing Demo Audio Playlist, Hardware/Speaker Playback, and Acoustic Synchronisation.
class DemoAudioService extends ChangeNotifier {
  static const Set<String> supportedExtensions = {
    'opus',
    'mp3',
    'aac',
    'm4a',
    'wav',
    'flac',
  };

  static final Map<String, String> _transcodeCache = {};
  Timer? _simulationTimer;

  final AudioPlayer _player = AudioPlayer();
  final List<DemoPlaylistItem> _playlist = [];
  int _currentIndex = 0;

  DemoLoopMode _loopMode = DemoLoopMode.playlist;
  bool _speakerOutputEnabled = true;
  double _volume = 0.85; // 0.0 to 1.0
  double _dbGain = 0.0; // -18.0 dB to +18.0 dB SPL calibration offset

  PlayerState _playerState = PlayerState.stopped;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;

  String? _currentFolderPath;
  StreamSubscription? _stateSub;
  StreamSubscription? _posSub;
  StreamSubscription? _durSub;
  StreamSubscription? _compSub;

  final Random _random = Random();

  DemoAudioService() {
    _initAudioListeners();
  }

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------
  List<DemoPlaylistItem> get playlist => List.unmodifiable(_playlist);
  int get currentIndex => _currentIndex;
  DemoPlaylistItem? get currentTrack =>
      (_currentIndex >= 0 && _currentIndex < _playlist.length) ? _playlist[_currentIndex] : null;

  DemoLoopMode get loopMode => _loopMode;
  bool get speakerOutputEnabled => _speakerOutputEnabled;
  double get volume => _volume;
  double get dbGain => _dbGain;

  PlayerState get playerState => _playerState;
  bool get isPlaying => _playerState == PlayerState.playing;
  bool get isPaused => _playerState == PlayerState.paused;
  bool get isStopped => _playerState == PlayerState.stopped || _playerState == PlayerState.completed;

  Duration get currentPosition => _currentPosition;
  Duration get totalDuration => _totalDuration;
  String? get currentFolderPath => _currentFolderPath;

  String get positionString {
    final m = _currentPosition.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = _currentPosition.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get durationString {
    final dur = _totalDuration != Duration.zero ? _totalDuration : (currentTrack?.duration ?? Duration.zero);
    if (dur == Duration.zero) return '00:00';
    final m = dur.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = dur.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ---------------------------------------------------------------------------
  // Audio Player Listeners & Lifecycle
  // ---------------------------------------------------------------------------
  void _initAudioListeners() {
    _stateSub = _player.onPlayerStateChanged.listen((state) {
      _playerState = state;
      notifyListeners();
    });

    _posSub = _player.onPositionChanged.listen((pos) {
      _currentPosition = pos;
      notifyListeners();
    });

    _durSub = _player.onDurationChanged.listen((dur) {
      _totalDuration = dur;
      if (currentTrack != null && dur > Duration.zero) {
        currentTrack!.duration = dur;
      }
      notifyListeners();
    });

    _compSub = _player.onPlayerComplete.listen((_) {
      _handlePlaybackCompleted();
    });
  }

  void _handlePlaybackCompleted() {
    if (_playlist.isEmpty) {
      _playerState = PlayerState.completed;
      notifyListeners();
      return;
    }

    switch (_loopMode) {
      case DemoLoopMode.track:
        seek(Duration.zero);
        resume();
        break;
      case DemoLoopMode.playlist:
        nextTrack();
        break;
      case DemoLoopMode.none:
        if (_currentIndex < _playlist.length - 1) {
          nextTrack();
        } else {
          stop();
        }
        break;
    }
  }

  // ---------------------------------------------------------------------------
  // Directory & Playlist Scanning
  // ---------------------------------------------------------------------------
  static String resolveDefaultAudioDirectory() {
    // 1. Relative executable directory audio folder (for Portable distribution)
    try {
      final exeDir = p.dirname(Platform.resolvedExecutable);
      final portableAudio = p.join(exeDir, 'audio');
      if (Directory(portableAudio).existsSync()) {
        return portableAudio;
      }
    } catch (_) {}

    // 2. Current working directory ./audio
    final currentAudio = p.join(Directory.current.path, 'audio');
    if (Directory(currentAudio).existsSync()) {
      return currentAudio;
    }

    return currentAudio;
  }

  /// Scans the target folder and populates the playlist with supported audio files.
  Future<void> scanFolder([String? folderPath]) async {
    final targetPath = folderPath ?? _currentFolderPath ?? resolveDefaultAudioDirectory();
    _currentFolderPath = targetPath;
    final dir = Directory(targetPath);

    if (!dir.existsSync()) {
      debugPrint('[DemoAudioService] Directory does not exist: $targetPath');
      return;
    }

    try {
      final entities = dir.listSync(recursive: false, followLinks: false);
      final newItems = <DemoPlaylistItem>[];

      for (final entity in entities) {
        if (entity is File) {
          final ext = p.extension(entity.path).toLowerCase().replaceFirst('.', '');
          if (supportedExtensions.contains(ext)) {
            final fileName = p.basename(entity.path);
            final title = _formatDisplayName(fileName);
            final category = _detectAcousticCategory(fileName);
            int size = 0;
            try {
              size = entity.lengthSync();
            } catch (_) {}

            newItems.add(DemoPlaylistItem(
              id: entity.path,
              filePath: entity.path,
              fileName: fileName,
              title: title,
              extension: ext,
              fileSizeBytes: size,
              acousticCategory: category,
            ));
          }
        }
      }

      // Sort natural order
      newItems.sort((a, b) => a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase()));

      _playlist.clear();
      _playlist.addAll(newItems);
      if (_currentIndex >= _playlist.length) {
        _currentIndex = 0;
      }

      debugPrint('[DemoAudioService] Loaded ${_playlist.length} audio files from $targetPath');
      notifyListeners();
      _preCacheOpusFiles(_playlist);
    } catch (e) {
      debugPrint('[DemoAudioService] Error scanning audio folder: $e');
    }
  }

  String _formatDisplayName(String fileName) {
    var name = p.withoutExtension(fileName);
    // Replace underscores and dashes with spaces
    name = name.replaceAll('_', ' ').replaceAll('-', ' ');
    // Remove known suffixes
    name = name.replaceAll(RegExp(r'\s+(LQ|MQ|HQ)\s+by\s+.*$', caseSensitive: false), '');
    name = name.replaceAll(RegExp(r'\s+by\s+.*$', caseSensitive: false), '');
    return name.trim();
  }

  String _detectAcousticCategory(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.contains('traffic') || lower.contains('car') || lower.contains('road')) {
      return 'traffic';
    }
    if (lower.contains('bird') || lower.contains('nature') || lower.contains('chirp')) {
      return 'birds';
    }
    if (lower.contains('compressor') || lower.contains('factory') || lower.contains('industrial') || lower.contains('metal')) {
      return 'industrial';
    }
    if (lower.contains('impulse') || lower.contains('drop') || lower.contains('hit') || lower.contains('thump')) {
      return 'impulse';
    }
    if (lower.contains('music') || lower.contains('dizi') || lower.contains('flute') || lower.contains('melodica') || lower.contains('techno')) {
      return 'music';
    }
    return 'general';
  }

  /// Appends custom files chosen from an external file picker to the playlist.
  Future<void> addCustomFiles(List<String> filePaths) async {
    for (final path in filePaths) {
      final file = File(path);
      if (file.existsSync()) {
        final ext = p.extension(path).toLowerCase().replaceFirst('.', '');
        if (supportedExtensions.contains(ext)) {
          // Avoid duplicates
          if (!_playlist.any((item) => item.filePath == path)) {
            final fileName = p.basename(path);
            int size = 0;
            try {
              size = file.lengthSync();
            } catch (_) {}

            _playlist.add(DemoPlaylistItem(
              id: path,
              filePath: path,
              fileName: fileName,
              title: _formatDisplayName(fileName),
              extension: ext,
              fileSizeBytes: size,
              acousticCategory: _detectAcousticCategory(fileName),
            ));
          }
        }
      }
    }
    notifyListeners();
    _preCacheOpusFiles(_playlist);
  }

  /// Resolves a file to a natively playable path on the active platform.
  /// On Windows, if the file is an Opus/Ogg format, it checks for a cached WAV transcode
  /// or invokes FFmpeg to transcode to `%TEMP%/hbkg_audio_cache/{name}_{size}.wav`.
  Future<String> resolvePlayableFilePath(String filePath, String extension) async {
    final ext = extension.toLowerCase();
    if (kIsWeb || !Platform.isWindows || (ext != 'opus' && ext != 'ogg')) {
      return filePath;
    }

    // 1. Check in-memory cache
    if (_transcodeCache.containsKey(filePath)) {
      final cached = _transcodeCache[filePath]!;
      if (File(cached).existsSync()) {
        return cached;
      }
    }

    // 2. Check if a converted .wav or .mp3 counterpart exists in the same folder
    try {
      final baseWithoutExt = p.withoutExtension(filePath);
      final wavBeside = '$baseWithoutExt.wav';
      if (File(wavBeside).existsSync()) {
        _transcodeCache[filePath] = wavBeside;
        return wavBeside;
      }
      final mp3Beside = '$baseWithoutExt.mp3';
      if (File(mp3Beside).existsSync()) {
        _transcodeCache[filePath] = mp3Beside;
        return mp3Beside;
      }
    } catch (_) {}

    // 3. Check persistent temp cache directory: %TEMP%/hbkg_audio_cache/<filename>_<size>.wav
    try {
      final cacheDir = Directory(p.join(Directory.systemTemp.path, 'hbkg_audio_cache'));
      if (!cacheDir.existsSync()) {
        cacheDir.createSync(recursive: true);
      }
      final file = File(filePath);
      final size = file.existsSync() ? file.lengthSync() : 0;
      final cachedWavPath = p.join(cacheDir.path, '${p.basenameWithoutExtension(filePath)}_$size.wav');
      final cachedWavFile = File(cachedWavPath);

      if (cachedWavFile.existsSync() && cachedWavFile.lengthSync() > 1024) {
        _transcodeCache[filePath] = cachedWavPath;
        return cachedWavPath;
      }

      // 4. Transcode on-the-fly using FFmpeg
      final ffmpegPath = await VideoEncodingService.findFfmpegPath();
      if (ffmpegPath != null) {
        debugPrint('[DemoAudioService] Transcoding Opus to WAV on Windows: $filePath -> $cachedWavPath');
        final res = await Process.run(ffmpegPath, [
          '-y',
          '-i', filePath,
          cachedWavPath,
        ]);
        if (res.exitCode == 0 && cachedWavFile.existsSync()) {
          _transcodeCache[filePath] = cachedWavPath;
          return cachedWavPath;
        } else {
          debugPrint('[DemoAudioService] FFmpeg transcode failed (exit ${res.exitCode}): ${res.stderr}');
        }
      } else {
        debugPrint('[DemoAudioService] FFmpeg not found for Opus transcode.');
      }
    } catch (e) {
      debugPrint('[DemoAudioService] Error resolving playable file: $e');
    }

    return filePath;
  }

  void _preCacheOpusFiles(List<DemoPlaylistItem> items) {
    if (kIsWeb || !Platform.isWindows) return;
    unawaited(Future(() async {
      for (final item in items) {
        final ext = item.extension.toLowerCase();
        if (ext == 'opus' || ext == 'ogg') {
          try {
            await resolvePlayableFilePath(item.filePath, item.extension);
          } catch (_) {}
        }
      }
    }));
  }

  // ---------------------------------------------------------------------------
  // Reordering, Shuffle & Move Handlers
  // ---------------------------------------------------------------------------
  void reorderTrack(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _playlist.length) return;
    if (newIndex < 0 || newIndex > _playlist.length) return;

    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    final item = _playlist.removeAt(oldIndex);
    _playlist.insert(newIndex, item);

    // Update current playing index if needed
    if (_currentIndex == oldIndex) {
      _currentIndex = newIndex;
    } else if (oldIndex < _currentIndex && newIndex >= _currentIndex) {
      _currentIndex -= 1;
    } else if (oldIndex > _currentIndex && newIndex <= _currentIndex) {
      _currentIndex += 1;
    }

    notifyListeners();
  }

  void moveTrackUp(int index) {
    if (index > 0 && index < _playlist.length) {
      reorderTrack(index, index - 1);
    }
  }

  void moveTrackDown(int index) {
    if (index >= 0 && index < _playlist.length - 1) {
      reorderTrack(index, index + 2);
    }
  }

  void shufflePlaylist() {
    if (_playlist.length <= 1) return;
    final current = currentTrack;
    _playlist.shuffle(_random);
    if (current != null) {
      final newIdx = _playlist.indexOf(current);
      if (newIdx != -1) {
        _currentIndex = newIdx;
      }
    }
    notifyListeners();
  }

  void sortAlphabetical() {
    if (_playlist.length <= 1) return;
    final current = currentTrack;
    _playlist.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    if (current != null) {
      final newIdx = _playlist.indexOf(current);
      if (newIdx != -1) {
        _currentIndex = newIdx;
      }
    }
    notifyListeners();
  }

  void removeTrack(int index) {
    if (index >= 0 && index < _playlist.length) {
      final isCurrent = index == _currentIndex;
      _playlist.removeAt(index);
      if (isCurrent) {
        if (_currentIndex >= _playlist.length) {
          _currentIndex = max(0, _playlist.length - 1);
        }
        if (isPlaying) {
          playTrackAtIndex(_currentIndex);
        } else {
          stop();
        }
      } else if (index < _currentIndex) {
        _currentIndex -= 1;
      }
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Playback Transport Controls
  // ---------------------------------------------------------------------------
  Future<void> playTrackAtIndex(int index) async {
    if (index < 0 || index >= _playlist.length) return;
    _currentIndex = index;
    final track = _playlist[_currentIndex];
    final playablePath = await resolvePlayableFilePath(track.filePath, track.extension);

    try {
      _cancelSimulationTimer();
      await _player.stop();
      _applySpeakerVolume();
      await _player.play(DeviceFileSource(playablePath));
      _playerState = PlayerState.playing;
      notifyListeners();
    } catch (e) {
      debugPrint('[DemoAudioService] Native player error playing track ${track.filePath} (playable: $playablePath): $e');
      _startSimulationFallback(track);
    }
  }

  void _startSimulationFallback(DemoPlaylistItem track) {
    _cancelSimulationTimer();
    _playerState = PlayerState.playing;
    _currentPosition = Duration.zero;
    final dur = track.duration > Duration.zero ? track.duration : const Duration(seconds: 30);
    _totalDuration = dur;
    notifyListeners();

    _simulationTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      if (_playerState != PlayerState.playing) {
        timer.cancel();
        return;
      }
      _currentPosition += const Duration(milliseconds: 250);
      if (_currentPosition >= dur) {
        timer.cancel();
        _handlePlaybackCompleted();
      } else {
        notifyListeners();
      }
    });
  }

  void _cancelSimulationTimer() {
    _simulationTimer?.cancel();
    _simulationTimer = null;
  }

  Future<void> play() async {
    if (_playlist.isEmpty) {
      await scanFolder();
    }
    if (_playlist.isEmpty) return;

    if (_playerState == PlayerState.paused) {
      await resume();
    } else {
      await playTrackAtIndex(_currentIndex);
    }
  }

  Future<void> pause() async {
    _cancelSimulationTimer();
    try {
      await _player.pause();
    } catch (_) {}
    _playerState = PlayerState.paused;
    notifyListeners();
  }

  Future<void> resume() async {
    if (_playerState == PlayerState.paused && _simulationTimer != null) {
      _playerState = PlayerState.playing;
      notifyListeners();
      return;
    }
    try {
      _applySpeakerVolume();
      await _player.resume();
      _playerState = PlayerState.playing;
    } catch (e) {
      await playTrackAtIndex(_currentIndex);
    }
    notifyListeners();
  }

  Future<void> stop() async {
    _cancelSimulationTimer();
    try {
      await _player.stop();
    } catch (_) {}
    _playerState = PlayerState.stopped;
    _currentPosition = Duration.zero;
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> nextTrack() async {
    if (_playlist.isEmpty) return;
    final nextIdx = (_currentIndex + 1) % _playlist.length;
    await playTrackAtIndex(nextIdx);
  }

  Future<void> previousTrack() async {
    if (_playlist.isEmpty) return;
    // If more than 3 seconds in, restart track
    if (_currentPosition.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }
    final prevIdx = (_currentIndex - 1 + _playlist.length) % _playlist.length;
    await playTrackAtIndex(prevIdx);
  }

  Future<void> seek(Duration position) async {
    _currentPosition = position;
    if (_simulationTimer != null) {
      notifyListeners();
      return;
    }
    try {
      await _player.seek(position);
      notifyListeners();
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Loop, Speaker & Volume Settings
  // ---------------------------------------------------------------------------
  void setLoopMode(DemoLoopMode mode) {
    _loopMode = mode;
    notifyListeners();
  }

  void cycleLoopMode() {
    switch (_loopMode) {
      case DemoLoopMode.playlist:
        _loopMode = DemoLoopMode.track;
        break;
      case DemoLoopMode.track:
        _loopMode = DemoLoopMode.none;
        break;
      case DemoLoopMode.none:
        _loopMode = DemoLoopMode.playlist;
        break;
    }
    notifyListeners();
  }

  void setSpeakerOutputEnabled(bool enabled) {
    _speakerOutputEnabled = enabled;
    _applySpeakerVolume();
    notifyListeners();
  }

  void setVolume(double val) {
    _volume = val.clamp(0.0, 1.0);
    _applySpeakerVolume();
    notifyListeners();
  }

  void volumeUp() {
    setVolume((_volume + 0.05).clamp(0.0, 1.0));
  }

  void volumeDown() {
    setVolume((_volume - 0.05).clamp(0.0, 1.0));
  }

  void setDbGain(double gain) {
    _dbGain = gain.clamp(-18.0, 18.0);
    notifyListeners();
  }

  void dbGainUp() {
    setDbGain((_dbGain + 1.0).clamp(-18.0, 18.0));
  }

  void dbGainDown() {
    setDbGain((_dbGain - 1.0).clamp(-18.0, 18.0));
  }

  void _applySpeakerVolume() {
    try {
      if (_speakerOutputEnabled) {
        _player.setVolume(_volume);
      } else {
        _player.setVolume(0.0);
      }
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Acoustic Simulation Metrics Generation Link
  // ---------------------------------------------------------------------------
  /// Provides real-time acoustic modulation parameters tailored to the active playing track.
  Map<String, dynamic> getAcousticProfileMetrics(double elapsedEngineSeconds) {
    final track = currentTrack;
    final cat = track?.acousticCategory ?? 'general';

    // Base target nominal sound level in dBA
    double baseNominal = 65.0;
    double lowRolloff = 1.0;
    double highRolloff = 1.0;
    double centerHz = 1000.0;
    double midEmphasis = 2.0;
    bool isImpulsive = false;
    double impulsePeak = 0.0;

    // Time-varying modulation driven by track position or engine elapsed
    final posSec = _currentPosition.inMilliseconds > 0
        ? _currentPosition.inMilliseconds / 1000.0
        : elapsedEngineSeconds;

    switch (cat) {
      case 'traffic':
        baseNominal = 72.0;
        centerHz = 250.0; // Low road noise emphasis
        lowRolloff = 0.6;
        highRolloff = 1.8;
        // Traffic pass-by swells
        final swell = sin(posSec * 0.4) * 5.0 + sin(posSec * 1.1) * 2.5;
        baseNominal += swell;
        break;

      case 'birds':
        baseNominal = 58.0;
        centerHz = 4000.0; // High frequency chirps (2k - 8k)
        lowRolloff = 2.5; // Very low bass
        highRolloff = 0.8;
        midEmphasis = 6.0;
        // Chirp fluttering
        final chirp = (sin(posSec * 8.0) > 0.6 ? 6.5 : 0.0) + sin(posSec * 2.5) * 2.0;
        baseNominal += chirp;
        break;

      case 'industrial':
        baseNominal = 78.0;
        centerHz = 500.0; // Machine drone
        lowRolloff = 0.8;
        highRolloff = 1.2;
        midEmphasis = 4.0;
        // Motor hum vibration
        final hum = sin(posSec * 12.0) * 1.5 + (sin(posSec * 0.5) * 3.0);
        baseNominal += hum;
        break;

      case 'impulse':
        baseNominal = 62.0;
        centerHz = 800.0;
        lowRolloff = 1.0;
        highRolloff = 1.2;
        // Sharp transient spikes
        final isHit = sin(posSec * 4.0) > 0.82;
        if (isHit) {
          isImpulsive = true;
          impulsePeak = 16.0;
          baseNominal += 12.0;
        }
        break;

      case 'music':
        baseNominal = 70.0;
        centerHz = 1000.0;
        lowRolloff = 1.0;
        highRolloff = 1.0;
        midEmphasis = 3.5;
        // Melodic envelope
        final melody = sin(posSec * 2.0) * 4.0 + cos(posSec * 0.8) * 3.0;
        baseNominal += melody;
        break;

      default:
        baseNominal = 65.0;
        centerHz = 1000.0;
        final wave = sin(posSec * 1.5) * 3.0;
        baseNominal += wave;
    }

    // Apply Volume and dB Gain scaling
    // Volume: 1.0 is unity (0 dB), 0.5 is -6 dB, 0.25 is -12 dB, 0.0 is -30 dB
    final volGainDb = _volume > 0.01 ? (20.0 * log(_volume) / ln10) : -30.0;
    final totalLevel = (baseNominal + _dbGain + (volGainDb * 0.4)).clamp(25.0, 130.0);

    return {
      'level': totalLevel,
      'centerHz': centerHz,
      'lowRolloff': lowRolloff,
      'highRolloff': highRolloff,
      'midEmphasis': midEmphasis,
      'isImpulsive': isImpulsive,
      'impulsePeak': impulsePeak,
      'isPlaying': isPlaying,
      'category': cat,
      'trackName': track?.title ?? 'No Track',
    };
  }

  @override
  void dispose() {
    _cancelSimulationTimer();
    _stateSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _compSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}
