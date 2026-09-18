import 'dart:async';
import 'dart:math';
import '../constants/app_constants.dart';
import '../models/acoustic_data.dart';

class DemoEngine {
  DemoProfile _profile = DemoProfile.smooth;
  Timer? _timer;
  final _random = Random();
  double _elapsed = 0.0;
  double _baseLevel = 63.5;
  double _currentLevel = 63.5;

  // Event-based mode state
  int _ticksUntilNextEvent = 30;
  double _eventIntensity = 0.0;

  void Function(AcousticData data)? onData;

  DemoProfile get profile => _profile;

  void setProfile(DemoProfile profile) {
    _profile = profile;
    if (_profile == DemoProfile.smooth) {
      _baseLevel = 62.0;
    } else if (_profile == DemoProfile.realistic) {
      _baseLevel = 58.0;
    } else {
      _baseLevel = 52.0;
    }
  }

  void start() {
    _timer?.cancel();
    _elapsed = 0.0;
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

  AcousticData _generateNextSample() {
    switch (_profile) {
      case DemoProfile.smooth:
        return _generateSmoothSample();
      case DemoProfile.realistic:
        return _generateRealisticSample();
      case DemoProfile.eventBased:
        return _generateEventSample();
    }
  }

  AcousticData _generateSmoothSample() {
    // Gentle sinusoidal drift + mild white noise (+/- 0.8 dB)
    final slowWave = sin(_elapsed * 0.8) * 2.5;
    final noise = (_random.nextDouble() - 0.5) * 1.2;
    _currentLevel = _baseLevel + slowWave + noise;

    final laf = _currentLevel;
    final las = _currentLevel - 0.4;
    final lcpeak = laf + 8.5 + _random.nextDouble() * 2.0;
    final lzpeak = lcpeak + 2.1;
    final laeq = _baseLevel + 1.2;
    final lceq = laeq + 4.5;
    final lzeq = lceq + 2.0;

    return AcousticData(
      timestamp: DateTime.now(),
      elapsedSeconds: _elapsed,
      laf: double.parse(laf.toStringAsFixed(1)),
      las: double.parse(las.toStringAsFixed(1)),
      lcpeak: double.parse(lcpeak.toStringAsFixed(1)),
      lzpeak: double.parse(lzpeak.toStringAsFixed(1)),
      laeq: double.parse(laeq.toStringAsFixed(1)),
      lceq: double.parse(lceq.toStringAsFixed(1)),
      lzeq: double.parse(lzeq.toStringAsFixed(1)),
      spectrum13Octave: _generateSpectrum(laf, slope: -0.8),
      isSimulated: true,
      isOverload: false,
    );
  }

  AcousticData _generateRealisticSample() {
    // Urban traffic: slow surges (vehicles approaching/passing) + engine hum
    final vehicleSurge = max(0.0, sin(_elapsed * 0.35) * 9.0);
    final jitter = (_random.nextDouble() - 0.5) * 2.8;
    _currentLevel = _baseLevel + vehicleSurge + jitter;

    final laf = _currentLevel;
    final las = _currentLevel * 0.9 + _baseLevel * 0.1;
    final lcpeak = laf + 11.0 + _random.nextDouble() * 3.5;
    final lzpeak = lcpeak + 3.0;
    final laeq = _baseLevel + 4.2;
    final lceq = laeq + 6.8;
    final lzeq = lceq + 2.4;

    return AcousticData(
      timestamp: DateTime.now(),
      elapsedSeconds: _elapsed,
      laf: double.parse(laf.toStringAsFixed(1)),
      las: double.parse(las.toStringAsFixed(1)),
      lcpeak: double.parse(lcpeak.toStringAsFixed(1)),
      lzpeak: double.parse(lzpeak.toStringAsFixed(1)),
      laeq: double.parse(laeq.toStringAsFixed(1)),
      lceq: double.parse(lceq.toStringAsFixed(1)),
      lzeq: double.parse(lzeq.toStringAsFixed(1)),
      spectrum13Octave: _generateSpectrum(laf, slope: -1.2, lowBoost: 7.0),
      isSimulated: true,
      isOverload: laf > 95.0,
    );
  }

  AcousticData _generateEventSample() {
    // Background ~50 dBA with sudden explosive peaks (construction, hammering)
    _ticksUntilNextEvent--;
    if (_ticksUntilNextEvent <= 0) {
      _eventIntensity = 28.0 + _random.nextDouble() * 14.0; // spike up to ~92 dB
      _ticksUntilNextEvent = 25 + _random.nextInt(40);
    } else {
      // Exponential decay
      _eventIntensity *= 0.82;
    }

    final ambient = _baseLevel + (_random.nextDouble() - 0.5) * 1.5;
    _currentLevel = ambient + _eventIntensity;

    final laf = _currentLevel;
    final las = ambient + _eventIntensity * 0.5;
    final lcpeak = laf + 14.0 + _random.nextDouble() * 4.0;
    final lzpeak = lcpeak + 4.5;
    final laeq = _baseLevel + 6.5;
    final lceq = laeq + 8.0;
    final lzeq = lceq + 3.0;

    return AcousticData(
      timestamp: DateTime.now(),
      elapsedSeconds: _elapsed,
      laf: double.parse(laf.toStringAsFixed(1)),
      las: double.parse(las.toStringAsFixed(1)),
      lcpeak: double.parse(lcpeak.toStringAsFixed(1)),
      lzpeak: double.parse(lzpeak.toStringAsFixed(1)),
      laeq: double.parse(laeq.toStringAsFixed(1)),
      lceq: double.parse(lceq.toStringAsFixed(1)),
      lzeq: double.parse(lzeq.toStringAsFixed(1)),
      spectrum13Octave: _generateSpectrum(laf, slope: -0.5, isImpulsive: _eventIntensity > 10),
      isSimulated: true,
      isOverload: lcpeak > 110.0,
    );
  }

  List<double> _generateSpectrum(double overallLevel,
      {double slope = -1.0, double lowBoost = 0.0, bool isImpulsive = false}) {
    // Generate 31 bands (20 Hz - 20 kHz) with realistic acoustic roll-off
    final bands = <double>[];
    for (int i = 0; i < 31; i++) {
      double bandLevel = overallLevel - 8.0 + (i * slope);
      if (i < 8) {
        bandLevel += lowBoost; // Engine rumble / low frequency emphasis
      }
      if (isImpulsive && i >= 10 && i <= 22) {
        bandLevel += 8.0; // Mid-high frequency impact content
      }
      bandLevel += (_random.nextDouble() - 0.5) * 2.5;
      bands.add(double.parse(max(15.0, bandLevel).toStringAsFixed(1)));
    }
    return bands;
  }
}
