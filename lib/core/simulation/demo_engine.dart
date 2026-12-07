import 'dart:async';
import 'dart:math';
import '../constants/app_constants.dart';
import '../models/acoustic_data.dart';
import '../models/tonal_detection_models.dart';
import '../network/webxi_client.dart';
import '../services/demo_audio_service.dart';

class DemoEngine {
  DemoProfile _profile = DemoProfile.eventBased; // Event-based is default per user direction
  FrequencyMode _frequencyMode = FrequencyMode.extended; // Extended (6.3 Hz) is default
  DateTime _demoStartTime = DateTime.now();
  Timer? _timer;
  final _random = Random();
  double _elapsed = 0.0;
  double _baseLevel = 54.0;
  double _currentLevel = 54.0;

  // Optional live Audio Service link for real-time acoustic file playback synchronization
  DemoAudioService? audioService;

  // Exponential RC detector states conforming to IEC 61672-1
  double _fastDetectorLevel = 54.0;
  double _slowDetectorLevel = 54.0;
  double _impulseDetectorLevel = 54.0;

  // Event-based mode state
  int _ticksUntilNextEvent = 25;
  double _eventIntensity = 0.0;

  void Function(AcousticData data)? onData;

  DemoProfile get profile => _profile;
  FrequencyMode get frequencyMode => _frequencyMode;
  bool get isRunning => _timer != null && _timer!.isActive;

  void _resetDetectors(double level) {
    _fastDetectorLevel = level;
    _slowDetectorLevel = level;
    _impulseDetectorLevel = level;
  }

  void _updateDetectors(double rawLevel, {double impulseBoost = 0.0}) {
    // Fast detector: tau = 125 ms, dt = 0.1 s -> alpha = 1 - exp(-0.1 / 0.125) = 0.5506
    _fastDetectorLevel += 0.5506 * (rawLevel - _fastDetectorLevel);

    // Slow detector: tau = 1000 ms, dt = 0.1 s -> alpha = 1 - exp(-0.1 / 1.0) = 0.0952
    _slowDetectorLevel += 0.0952 * (rawLevel - _slowDetectorLevel);

    // Impulse detector: tau_rise = 35 ms, tau_decay = 1500 ms
    final targetImp = rawLevel + impulseBoost;
    if (targetImp > _impulseDetectorLevel) {
      _impulseDetectorLevel += 0.942 * (targetImp - _impulseDetectorLevel);
    } else {
      _impulseDetectorLevel += 0.0645 * (targetImp - _impulseDetectorLevel);
    }
  }

  void setProfile(DemoProfile profile) {
    _profile = profile;
    switch (_profile) {
      case DemoProfile.audioPlayback:
        _baseLevel = 66.0;
        break;
      case DemoProfile.eventBased:
        _baseLevel = 54.0;
        break;
      case DemoProfile.realistic:
        _baseLevel = 58.0;
        break;
      case DemoProfile.brownNoise:
        _baseLevel = 54.0;
        break;
      case DemoProfile.greyNoise:
        _baseLevel = 68.0;
        break;
      case DemoProfile.pinkNoise:
      case DemoProfile.smooth:
        _baseLevel = 62.0;
        break;
      case DemoProfile.blueNoise:
        _baseLevel = 74.0;
        break;
      case DemoProfile.whiteNoise:
        _baseLevel = 70.0;
        break;
    }
    _currentLevel = _baseLevel;
    _resetDetectors(_baseLevel);
  }

  void setFrequencyMode(FrequencyMode mode) {
    _frequencyMode = mode;
  }

  void start() {
    _timer?.cancel();
    _elapsed = 0.0;
    _resetDetectors(_baseLevel);
    _demoStartTime = DateTime.now();
    _timer = Timer.periodic(AppConstants.liveUpdateInterval, (timer) {
      _elapsed += 0.1;
      final data = _generateNextSample();
      onData?.call(data);
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  AcousticData generateSample() => _generateNextSample();

  AcousticData _generateNextSample() {
    switch (_profile) {
      case DemoProfile.audioPlayback:
        return _generateAudioPlaybackSample();
      case DemoProfile.eventBased:
        return _generateEventSample();
      case DemoProfile.realistic:
        return _generateRealisticSample();
      case DemoProfile.brownNoise:
        return _generateBrownNoiseSample();
      case DemoProfile.greyNoise:
        return _generateGreyNoiseSample();
      case DemoProfile.pinkNoise:
      case DemoProfile.smooth:
        return _generatePinkNoiseSample();
      case DemoProfile.blueNoise:
        return _generateBlueNoiseSample();
      case DemoProfile.whiteNoise:
        return _generateWhiteNoiseSample();
    }
  }

  List<String> get _currentFrequencies {
    switch (_frequencyMode) {
      case FrequencyMode.infraSound:
        return AcousticData.infraSoundFrequencies;
      case FrequencyMode.extended:
        return AcousticData.extendedFrequencies;
      case FrequencyMode.normal:
        return AcousticData.normalFrequencies;
    }
  }

  List<double> _applyWeighting(List<double> zSpectrum, Map<String, double> weightingMap) {
    final freqs = _currentFrequencies;
    final res = <double>[];
    for (int i = 0; i < zSpectrum.length; i++) {
      final f = i < freqs.length ? freqs[i] : '';
      final w = weightingMap[f] ?? 0.0;
      res.add(double.parse(max(0.0, zSpectrum[i] + w).toStringAsFixed(1)));
    }
    return res;
  }

  AcousticData _buildData({
    required double laf,
    required double las,
    required double lai,
    required double lcpeak,
    required double lzpeak,
    required double laeq,
    required double lafeq,
    required double laieq,
    required double lceq,
    required double lzeq,
    required List<double> zFast,
    required bool isOverload,
    double? lcf,
    double? lzf,
    double? lcs,
    double? lzs,
    double? lci,
    double? lzi,
  }) {
    final cFast = _applyWeighting(zFast, WebXiClient.iecCWeighting);
    final aFast = _applyWeighting(zFast, WebXiClient.iecAWeighting);
    final zSlow = zFast.map((v) => double.parse((v - 0.3).toStringAsFixed(1))).toList();
    final cSlow = cFast.map((v) => double.parse((v - 0.3).toStringAsFixed(1))).toList();
    final aSlow = aFast.map((v) => double.parse((v - 0.3).toStringAsFixed(1))).toList();
    final zImp = zFast.map((v) => double.parse((v + 1.8).toStringAsFixed(1))).toList();
    final cImp = cFast.map((v) => double.parse((v + 1.8).toStringAsFixed(1))).toList();
    final aImp = aFast.map((v) => double.parse((v + 1.8).toStringAsFixed(1))).toList();
    final zEqShort = zFast.map((v) => double.parse((v - 0.4).toStringAsFixed(1))).toList();
    final cEqShort = cFast.map((v) => double.parse((v - 0.4).toStringAsFixed(1))).toList();
    final aEqShort = aFast.map((v) => double.parse((v - 0.4).toStringAsFixed(1))).toList();
    final zEqCumul = zFast.map((v) => double.parse((v - 0.2).toStringAsFixed(1))).toList();
    final cEqCumul = cFast.map((v) => double.parse((v - 0.2).toStringAsFixed(1))).toList();
    final aEqCumul = aFast.map((v) => double.parse((v - 0.2).toStringAsFixed(1))).toList();
    final l10 = zFast.map((v) => double.parse((v + 2.5).toStringAsFixed(1))).toList();
    final l50 = zFast.map((v) => double.parse((v - 1.0).toStringAsFixed(1))).toList();
    final l90 = zFast.map((v) => double.parse((v - 4.5).toStringAsFixed(1))).toList();

    final effLcf = lcf ?? double.parse((lceq - 0.3).toStringAsFixed(1));
    final effLzf = lzf ?? double.parse((lzeq - 0.2).toStringAsFixed(1));
    final effLcs = lcs ?? double.parse((lceq - 0.6).toStringAsFixed(1));
    final effLzs = lzs ?? double.parse((lzeq - 0.5).toStringAsFixed(1));
    final effLci = lci ?? double.parse((lceq + 1.4).toStringAsFixed(1));
    final effLzi = lzi ?? double.parse((lzeq + 1.6).toStringAsFixed(1));

    return AcousticData(
      timestamp: DateTime.now(),
      elapsedSeconds: _elapsed,
      laf: double.parse(laf.toStringAsFixed(1)),
      las: double.parse(las.toStringAsFixed(1)),
      lai: double.parse(lai.toStringAsFixed(1)),
      lcf: effLcf,
      lzf: effLzf,
      lcs: effLcs,
      lzs: effLzs,
      lci: effLci,
      lzi: effLzi,
      lcpeak: double.parse(lcpeak.toStringAsFixed(1)),
      lzpeak: double.parse(lzpeak.toStringAsFixed(1)),
      lcpeakMeas: double.parse((lcpeak + 1.2).toStringAsFixed(1)),
      lcpeakCurrent: double.parse(lcpeak.toStringAsFixed(1)),
      lzpeakMeas: double.parse((lzpeak + 1.5).toStringAsFixed(1)),
      lzpeakCurrent: double.parse(lzpeak.toStringAsFixed(1)),
      laeq: double.parse(laeq.toStringAsFixed(1)),
      lafeq: double.parse(lafeq.toStringAsFixed(1)),
      laieq: double.parse(laieq.toStringAsFixed(1)),
      laeqMeas: double.parse(laeq.toStringAsFixed(1)),
      laeqShort: double.parse((laeq + 0.3 * sin(_elapsed * 1.2)).clamp(20.0, 140.0).toStringAsFixed(1)),
      lafmax: double.parse((laf + 3.2).toStringAsFixed(1)),
      lcfmax: double.parse((effLcf + 3.8).toStringAsFixed(1)),
      lzfmax: double.parse((effLzf + 4.0).toStringAsFixed(1)),
      lafmin: double.parse((laf - 3.8).clamp(20.0, 140.0).toStringAsFixed(1)),
      lasmax: double.parse((las + 2.5).toStringAsFixed(1)),
      lasmin: double.parse((las - 3.2).clamp(20.0, 140.0).toStringAsFixed(1)),
      laimax: double.parse((lai + 4.5).toStringAsFixed(1)),
      laf10: double.parse((laf + 2.5).clamp(20.0, 140.0).toStringAsFixed(1)),
      laf50: double.parse((laf - 0.8).clamp(20.0, 140.0).toStringAsFixed(1)),
      laf90: double.parse((laf - 3.5).clamp(20.0, 140.0).toStringAsFixed(1)),
      lceq: double.parse(lceq.toStringAsFixed(1)),
      lzeq: double.parse(lzeq.toStringAsFixed(1)),
      spectrum13OctaveLzf: zFast,
      spectrum13OctaveLcf: cFast,
      spectrum13OctaveLaf: aFast,
      spectrum13OctaveLzs: zSlow,
      spectrum13OctaveLcs: cSlow,
      spectrum13OctaveLas: aSlow,
      spectrum13OctaveLzi: zImp,
      spectrum13OctaveLci: cImp,
      spectrum13OctaveLai: aImp,
      spectrum13OctaveLzeqShort: zEqShort,
      spectrum13OctaveLceqShort: cEqShort,
      spectrum13OctaveLaeqShort: aEqShort,
      spectrum13OctaveLzeqCumulative: zEqCumul,
      spectrum13OctaveLceqCumulative: cEqCumul,
      spectrum13OctaveLaeqCumulative: aEqCumul,
      spectrum13OctaveL10: l10,
      spectrum13OctaveL50: l50,
      spectrum13OctaveL90: l90,
      isCWeightingSynthesized: true,
      isAWeightingSynthesized: true,
      isSimulated: true,
      isOverload: isOverload,
      measurementCounter: 1,
      measurementStartTime: _demoStartTime,
      elapsedTimeString: '${(_elapsed ~/ 60).toString().padLeft(2, '0')}:${(_elapsed.toInt() % 60).toString().padLeft(2, '0')}',
    );
  }

  // ---------------------------------------------------------------------------
  // Profile 0: Audio Playback Simulation (Synchronized to DemoAudioService)
  // ---------------------------------------------------------------------------
  AcousticData _generateAudioPlaybackSample() {
    double targetLevel = _baseLevel;
    double centerHz = 1000.0;
    double lowRolloff = 1.2;
    double highRolloff = 1.3;
    double midEmphasis = 3.0;
    bool isImpulsive = false;
    double peakBonus = 0.0;

    if (audioService != null) {
      final metrics = audioService!.getAcousticProfileMetrics(_elapsed);
      final isAudioPlaying = audioService!.isPlaying;
      final isAudioPaused = audioService!.isPaused;

      if (isAudioPlaying) {
        targetLevel = (metrics['level'] as num).toDouble();
        centerHz = (metrics['centerHz'] as num).toDouble();
        lowRolloff = (metrics['lowRolloff'] as num).toDouble();
        highRolloff = (metrics['highRolloff'] as num).toDouble();
        midEmphasis = (metrics['midEmphasis'] as num).toDouble();
        isImpulsive = metrics['isImpulsive'] as bool;
        peakBonus = (metrics['impulsePeak'] as num).toDouble();
      } else if (isAudioPaused) {
        // Paused holds at ambient room floor
        targetLevel = 38.0 + sin(_elapsed * 0.5) * 1.5;
        midEmphasis = 1.0;
      } else {
        // Stopped returns to baseline ambient floor
        targetLevel = 35.0 + sin(_elapsed * 0.3) * 1.0;
        midEmphasis = 1.0;
      }
    } else {
      // Dynamic acoustic wave modulation mimicking recorded audio track playback
      final speechModulation = sin(_elapsed * 1.8) * 3.5 + cos(_elapsed * 0.7) * 2.2;
      final transientHit = sin(_elapsed * 5.2) > 0.85 ? 4.5 : 0.0;
      final microJitter = (_random.nextDouble() - 0.5) * 1.2;
      targetLevel = _baseLevel + speechModulation + transientHit + microJitter;
      isImpulsive = transientHit > 0;
      peakBonus = isImpulsive ? 3.5 : 0.0;
    }

    _currentLevel = targetLevel;
    _updateDetectors(_currentLevel, impulseBoost: isImpulsive ? 3.0 : 0.0);

    final laf = _fastDetectorLevel;
    final las = _slowDetectorLevel;
    final lai = _impulseDetectorLevel;
    final lcpeak = laf + 12.5 + peakBonus + _random.nextDouble() * 2.0;
    final lzpeak = lcpeak + 2.8;
    final laeq = _currentLevel + 0.8;
    final lafeq = laeq;
    final laieq = laeq + (isImpulsive ? 3.5 : 1.2);
    final lceq = laeq + 4.5;
    final lzeq = lceq + 2.2;

    return _buildData(
      laf: laf,
      las: las,
      lai: lai,
      lcpeak: lcpeak,
      lzpeak: lzpeak,
      laeq: laeq,
      lafeq: lafeq,
      laieq: laieq,
      lceq: lceq,
      lzeq: lzeq,
      zFast: _generateNaturalSpectrum(
        overallLevel: laf,
        centerHz: centerHz,
        lowRolloffPerOctave: lowRolloff,
        highRolloffPerOctave: highRolloff,
        midEmphasis: midEmphasis,
        peakBonus: peakBonus,
        isImpulsive: isImpulsive,
        randomJitter: 1.0,
      ),
      isOverload: lcpeak > 115.0,
    );
  }

  // ---------------------------------------------------------------------------
  // Profile 1: Event-based / Transient (First & Default)
  // ---------------------------------------------------------------------------
  AcousticData _generateEventSample() {
    _ticksUntilNextEvent--;
    if (_ticksUntilNextEvent <= 0) {
      _eventIntensity = 28.0 + _random.nextDouble() * 14.0; // impulsive spike
      _ticksUntilNextEvent = 25 + _random.nextInt(35);
    } else {
      _eventIntensity *= 0.82;
    }

    final ambient = _baseLevel + (_random.nextDouble() - 0.5) * 1.5;
    _currentLevel = ambient + _eventIntensity;
    _updateDetectors(_currentLevel, impulseBoost: _eventIntensity > 5 ? 7.5 : 1.2);

    final laf = _fastDetectorLevel;
    final las = _slowDetectorLevel;
    final lai = _impulseDetectorLevel;
    final lcpeak = laf + 14.0 + _random.nextDouble() * 4.0;
    final lzpeak = lcpeak + 4.0;
    final laeq = _baseLevel + 6.2;
    final lafeq = laeq;
    final laieq = laeq + 5.5; // Significant impulsive prominence KI
    final lceq = laeq + 8.2;
    final lzeq = lceq + 3.0;

    return _buildData(
      laf: laf,
      las: las,
      lai: lai,
      lcpeak: lcpeak,
      lzpeak: lzpeak,
      laeq: laeq,
      lafeq: lafeq,
      laieq: laieq,
      lceq: lceq,
      lzeq: lzeq,
      zFast: _generateNaturalSpectrum(
        overallLevel: laf,
        centerHz: 1000.0,
        lowRolloffPerOctave: 1.2,
        highRolloffPerOctave: 1.4,
        midEmphasis: _eventIntensity > 10 ? 4.5 : 2.0,
        isImpulsive: _eventIntensity > 10,
        randomJitter: 1.4,
      ),
      isOverload: lcpeak > 110.0,
    );
  }

  // ---------------------------------------------------------------------------
  // Profile 2: Realistic Environmental (Enhanced with Micro-Randomness)
  // ---------------------------------------------------------------------------
  AcousticData _generateRealisticSample() {
    // Multi-pole environmental swell: vehicle pass-by + distant traffic drift
    final vehicleSurge = max(0.0, sin(_elapsed * 0.32) * 7.5);
    final trafficDrift = sin(_elapsed * 0.11) * 2.2 + cos(_elapsed * 0.04) * 1.2;
    // Tiny micro-randomness for natural acoustic fluctuation
    final microJitter = (_random.nextDouble() - 0.5) * 1.4;
    _currentLevel = _baseLevel + vehicleSurge + trafficDrift + microJitter;
    _updateDetectors(_currentLevel, impulseBoost: vehicleSurge > 3 ? 3.5 : 1.0);

    final laf = _fastDetectorLevel;
    final las = _slowDetectorLevel;
    final lai = _impulseDetectorLevel;
    final lcpeak = laf + 11.2 + _random.nextDouble() * 2.8;
    final lzpeak = lcpeak + 2.6;
    final laeq = _baseLevel + 3.8;
    final lafeq = laeq;
    final laieq = laeq + 1.8;
    final lceq = laeq + 6.5;
    final lzeq = lceq + 2.3;

    return _buildData(
      laf: laf,
      las: las,
      lai: lai,
      lcpeak: lcpeak,
      lzpeak: lzpeak,
      laeq: laeq,
      lafeq: lafeq,
      laieq: laieq,
      lceq: lceq,
      lzeq: lzeq,
      zFast: _generateRealisticSpectrum(laf),
      isOverload: laf > 95.0,
    );
  }

  // ---------------------------------------------------------------------------
  // Profile 3: Brown / Brownian / Red Noise (-3 dB/oct in 1/3-octave, heavy rumble)
  // ---------------------------------------------------------------------------
  AcousticData _generateBrownNoiseSample() {
    final jitter = (_random.nextDouble() - 0.5) * 0.8;
    _currentLevel = _baseLevel + jitter;
    _updateDetectors(_currentLevel, impulseBoost: 0.4);

    final laf = _fastDetectorLevel;
    final las = _slowDetectorLevel;
    final lai = _impulseDetectorLevel;
    final laeq = _baseLevel;
    final lafeq = laeq;
    final laieq = laeq + 0.3; // Non-impulsive continuous noise
    // Low-frequency concentration means LCeq and LZeq are substantially higher than LAeq
    final lceq = laeq + 14.5;
    final lzeq = lceq + 3.5;
    final lcpeak = lceq + 8.5 + _random.nextDouble() * 1.2;
    final lzpeak = lcpeak + 3.5;

    return _buildData(
      laf: laf,
      las: las,
      lai: lai,
      lcpeak: lcpeak,
      lzpeak: lzpeak,
      laeq: laeq,
      lafeq: lafeq,
      laieq: laieq,
      lceq: lceq,
      lzeq: lzeq,
      zFast: _generateSlopeSpectrum(baseBandLevel: 68.0, dbPerBand: -1.0), // -3 dB/oct
      isOverload: false,
    );
  }

  // ---------------------------------------------------------------------------
  // Profile 4: Grey Noise (Inverted equal-loudness, sounds equal loudness to ears)
  // ---------------------------------------------------------------------------
  AcousticData _generateGreyNoiseSample() {
    final jitter = (_random.nextDouble() - 0.5) * 0.8;
    _currentLevel = _baseLevel + jitter;
    _updateDetectors(_currentLevel, impulseBoost: 0.3);

    final laf = _fastDetectorLevel;
    final las = _slowDetectorLevel;
    final lai = _impulseDetectorLevel;
    final laeq = _baseLevel;
    final lafeq = laeq;
    final laieq = laeq + 0.2;
    final lceq = laeq + 3.8;
    final lzeq = lceq + 2.5;
    final lcpeak = lceq + 7.5 + _random.nextDouble() * 1.2;
    final lzpeak = lcpeak + 2.5;

    return _buildData(
      laf: laf,
      las: las,
      lai: lai,
      lcpeak: lcpeak,
      lzpeak: lzpeak,
      laeq: laeq,
      lafeq: lafeq,
      laieq: laieq,
      lceq: lceq,
      lzeq: lzeq,
      zFast: _generateGreySpectrum(centerLevel: 56.0),
      isOverload: false,
    );
  }

  // ---------------------------------------------------------------------------
  // Profile 5: Pink Noise (Flat 0 dB/oct in 1/3-octave bands)
  // ---------------------------------------------------------------------------
  AcousticData _generatePinkNoiseSample() {
    final jitter = (_random.nextDouble() - 0.5) * 0.7;
    _currentLevel = _baseLevel + jitter;
    _updateDetectors(_currentLevel, impulseBoost: 0.4);

    final laf = _fastDetectorLevel;
    final las = _slowDetectorLevel;
    final lai = _impulseDetectorLevel;
    final laeq = _baseLevel;
    final lafeq = laeq;
    final laieq = laeq + 0.3;
    final lceq = laeq + 2.5;
    final lzeq = lceq + 1.8;
    final lcpeak = lceq + 8.2 + _random.nextDouble() * 1.2;
    final lzpeak = lcpeak + 2.0;

    return _buildData(
      laf: laf,
      las: las,
      lai: lai,
      lcpeak: lcpeak,
      lzpeak: lzpeak,
      laeq: laeq,
      lafeq: lafeq,
      laieq: laieq,
      lceq: lceq,
      lzeq: lzeq,
      zFast: _generateSlopeSpectrum(baseBandLevel: 49.5, dbPerBand: 0.0), // Flat 1/3-octave
      isOverload: false,
    );
  }

  // ---------------------------------------------------------------------------
  // Profile 6: Blue Noise (+6 dB/oct in 1/3-octave bands, high-frequency hiss)
  // ---------------------------------------------------------------------------
  AcousticData _generateBlueNoiseSample() {
    final jitter = (_random.nextDouble() - 0.5) * 0.8;
    _currentLevel = _baseLevel + jitter;
    _updateDetectors(_currentLevel, impulseBoost: 0.5);

    final laf = _fastDetectorLevel;
    final las = _slowDetectorLevel;
    final lai = _impulseDetectorLevel;
    final laeq = _baseLevel;
    final lafeq = laeq;
    final laieq = laeq + 0.3;
    // High-frequency dominance: A-weighting barely attenuates high frequencies
    final lceq = laeq + 0.8;
    final lzeq = lceq + 0.6;
    final lcpeak = lceq + 8.0 + _random.nextDouble() * 1.5;
    final lzpeak = lcpeak + 1.0;

    return _buildData(
      laf: laf,
      las: las,
      lai: lai,
      lcpeak: lcpeak,
      lzpeak: lzpeak,
      laeq: laeq,
      lafeq: lafeq,
      laieq: laieq,
      lceq: lceq,
      lzeq: lzeq,
      zFast: _generateSlopeSpectrum(baseBandLevel: 18.0, dbPerBand: 1.8), // +6 dB/oct
      isOverload: false,
    );
  }

  // ---------------------------------------------------------------------------
  // Profile 7: White Noise (+3 dB/oct in 1/3-octave bands, uniform PSD)
  // ---------------------------------------------------------------------------
  AcousticData _generateWhiteNoiseSample() {
    final jitter = (_random.nextDouble() - 0.5) * 0.8;
    _currentLevel = _baseLevel + jitter;
    _updateDetectors(_currentLevel, impulseBoost: 0.5);

    final laf = _fastDetectorLevel;
    final las = _slowDetectorLevel;
    final lai = _impulseDetectorLevel;
    final laeq = _baseLevel;
    final lafeq = laeq;
    final laieq = laeq + 0.3;
    final lceq = laeq + 1.8;
    final lzeq = lceq + 1.2;
    final lcpeak = lceq + 8.2 + _random.nextDouble() * 1.5;
    final lzpeak = lcpeak + 1.5;

    return _buildData(
      laf: laf,
      las: las,
      lai: lai,
      lcpeak: lcpeak,
      lzpeak: lzpeak,
      laeq: laeq,
      lafeq: lafeq,
      laieq: laieq,
      lceq: lceq,
      lzeq: lzeq,
      zFast: _generateSlopeSpectrum(baseBandLevel: 32.0, dbPerBand: 1.0), // +3 dB/oct
      isOverload: false,
    );
  }

  // ---------------------------------------------------------------------------
  // Spectrum Generators with Rigorous Acoustic Distribution & Micro-Randomness
  // ---------------------------------------------------------------------------

  int get _bandCount {
    switch (_frequencyMode) {
      case FrequencyMode.infraSound:
        return 44; // 1 Hz to 20 kHz
      case FrequencyMode.extended:
        return 36; // 6.3 Hz to 20 kHz (Default)
      case FrequencyMode.normal:
        return 33; // 12.5 Hz to 20 kHz
    }
  }

  /// Generates a natural, organic acoustic frequency distribution.
  /// The spectral peak naturally hovers near 1000 Hz (e.g. 800 Hz – 1250 Hz) without
  /// artificial low-end sub-bass boost or sharp high-end roll-off.
  List<double> _generateNaturalSpectrum({
    required double overallLevel,
    double centerHz = 1000.0,
    double lowRolloffPerOctave = 1.15,
    double highRolloffPerOctave = 1.35,
    double midEmphasis = 2.0,
    double peakBonus = 0.0,
    double randomJitter = 1.2,
    bool isImpulsive = false,
  }) {
    final freqs = _currentFrequencies;
    final bands = <double>[];

    // Gentle center drift around 1000 Hz (+/- 0.25 octaves: ~840 Hz to ~1190 Hz)
    // Allows the peak to breathe naturally near 1000 Hz without being pinned or artificial
    final effectiveCenterHz = centerHz * pow(2.0, sin(_elapsed * 0.4) * 0.25);

    for (int i = 0; i < freqs.length; i++) {
      final f = freqs[i];
      final hz = TonalFrequencies.parseLabelToHz(f) ?? 1000.0;

      // Distance from dynamic center in octaves
      final octaves = log(hz / effectiveCenterHz) / ln2;

      double bandLevel = overallLevel - 4.2;

      if (octaves < 0) {
        // Natural roll-off towards low frequencies (infrasound / sub-bass)
        bandLevel -= octaves.abs() * lowRolloffPerOctave;
      } else {
        // Natural roll-off towards high frequencies (air absorption)
        bandLevel -= octaves * highRolloffPerOctave;
      }

      // Broad natural body centered around 1000 Hz
      final bell = exp(-0.5 * pow(octaves / 1.8, 2));
      bandLevel += bell * midEmphasis;

      // Impulsive transient hit or peak prominence near 1000 Hz
      if (isImpulsive && octaves.abs() < 1.0) {
        bandLevel += 6.0;
      }
      if (peakBonus > 0 && octaves.abs() < 0.6) {
        bandLevel += peakBonus;
      }

      // Natural organic micro-fluctuation per band (+/- 0.6 dB)
      bandLevel += (_random.nextDouble() - 0.5) * randomJitter;

      bands.add(double.parse(max(15.0, bandLevel).toStringAsFixed(1)));
    }
    return bands;
  }

  /// Realistic Environmental Spectrum with peak centered naturally near 1000 Hz
  List<double> _generateRealisticSpectrum(double overallLevel) {
    return _generateNaturalSpectrum(
      overallLevel: overallLevel,
      centerHz: 1000.0,
      lowRolloffPerOctave: 1.1,
      highRolloffPerOctave: 1.3,
      midEmphasis: 2.5,
      randomJitter: 1.2,
    );
  }

  /// Straight-slope spectrum in 1/3-octave bands (for Pink, White, Blue, Brown)
  List<double> _generateSlopeSpectrum({required double baseBandLevel, required double dbPerBand}) {
    final count = _bandCount;
    final bands = <double>[];
    for (int i = 0; i < count; i++) {
      double lvl = baseBandLevel + (i * dbPerBand);
      // Subtle micro-jitter (+/- 0.35 dB)
      lvl += (_random.nextDouble() - 0.5) * 0.7;
      bands.add(double.parse(max(12.0, lvl).toStringAsFixed(1)));
    }
    return bands;
  }

  /// Grey noise spectrum (inverted A-weighting curve so A-weighted spectrum is flat)
  List<double> _generateGreySpectrum({required double centerLevel}) {
    final freqs = _currentFrequencies;
    final bands = <double>[];
    for (int i = 0; i < freqs.length; i++) {
      final f = freqs[i];
      final wA = WebXiClient.iecAWeighting[f] ?? 0.0;
      // Invert A-weighting
      double lvl = centerLevel - wA;
      // Micro-jitter (+/- 0.4 dB)
      lvl += (_random.nextDouble() - 0.5) * 0.8;
      bands.add(double.parse(max(12.0, lvl).toStringAsFixed(1)));
    }
    return bands;
  }
}
