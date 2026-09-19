class AcousticData {
  final DateTime timestamp;
  final double elapsedSeconds;
  final double laf;
  final double las;
  final double lai; // Impulse time weighting
  final double lcpeak;
  final double lzpeak;
  final double laeq;
  final double lafeq; // Fast A-weighted Eq
  final double laieq; // Impulse A-weighted Eq
  final double lceq;
  final double lzeq;
  final List<double> spectrum13Octave;
  final bool isOverload;
  final bool isUnderRange;
  final bool isSimulated;

  AcousticData({
    required this.timestamp,
    required this.elapsedSeconds,
    required this.laf,
    required this.las,
    this.lai = 63.8,
    required this.lcpeak,
    required this.lzpeak,
    required this.laeq,
    this.lafeq = 63.2,
    this.laieq = 65.4,
    required this.lceq,
    required this.lzeq,
    this.spectrum13Octave = const [],
    this.isOverload = false,
    this.isUnderRange = false,
    this.isSimulated = false,
  });

  static final AcousticData empty = AcousticData(
    timestamp: DateTime.fromMillisecondsSinceEpoch(0),
    elapsedSeconds: 0,
    laf: 0.0,
    las: 0.0,
    lai: 0.0,
    lcpeak: 0.0,
    lzpeak: 0.0,
    laeq: 0.0,
    lafeq: 0.0,
    laieq: 0.0,
    lceq: 0.0,
    lzeq: 0.0,
    spectrum13Octave: const [],
    isOverload: false,
    isUnderRange: false,
    isSimulated: false,
  );

  // Derived acoustic parameters
  bool get hasCumulativeMetrics => laeq >= 0 && lceq >= 0;

  double get lceqMinusLaeq => (lceq >= 0 && laeq >= 0) ? lceq - laeq : -32768.0;
  double get laieqMinusLafeq => (laieq >= 0 && lafeq >= 0) ? laieq - lafeq : -32768.0; // Prominence of impulsive noise

  static String formatDb(double val) {
    if (val < 0 || val == -32768.0) return '---';
    return val.toStringAsFixed(1);
  }

  Map<String, dynamic> toMap() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'elapsedSeconds': elapsedSeconds,
      'laf': laf,
      'las': las,
      'lai': lai,
      'lcpeak': lcpeak,
      'lzpeak': lzpeak,
      'laeq': laeq,
      'lafeq': lafeq,
      'laieq': laieq,
      'lceq': lceq,
      'lzeq': lzeq,
      'spectrum13Octave': spectrum13Octave,
      'isOverload': isOverload ? 1 : 0,
      'isUnderRange': isUnderRange ? 1 : 0,
      'isSimulated': isSimulated ? 1 : 0,
    };
  }

  factory AcousticData.fromMap(Map<String, dynamic> map) {
    return AcousticData(
      timestamp: DateTime.parse(map['timestamp'] as String),
      elapsedSeconds: (map['elapsedSeconds'] as num).toDouble(),
      laf: (map['laf'] as num).toDouble(),
      las: (map['las'] as num).toDouble(),
      lai: (map['lai'] as num?)?.toDouble() ?? (map['laf'] as num).toDouble(),
      lcpeak: (map['lcpeak'] as num).toDouble(),
      lzpeak: (map['lzpeak'] as num).toDouble(),
      laeq: (map['laeq'] as num).toDouble(),
      lafeq: (map['lafeq'] as num?)?.toDouble() ?? (map['laeq'] as num).toDouble(),
      laieq: (map['laieq'] as num?)?.toDouble() ?? (map['laeq'] as num).toDouble() + 1.8,
      lceq: (map['lceq'] as num).toDouble(),
      lzeq: (map['lzeq'] as num).toDouble(),
      spectrum13Octave: (map['spectrum13Octave'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          [],
      isOverload: (map['isOverload'] as int? ?? 0) == 1,
      isUnderRange: (map['isUnderRange'] as int? ?? 0) == 1,
      isSimulated: (map['isSimulated'] as int? ?? 0) == 1,
    );
  }

  // Frequency bands based on mode:
  // Normal (12.5 Hz to 20 kHz, 33 bands)
  static const List<String> normalFrequencies = [
    '12.5', '16', '20', '25', '31.5', '40', '50', '63', '80', '100',
    '125', '160', '200', '250', '315', '400', '500', '630', '800',
    '1k', '1.25k', '1.6k', '2k', '2.5k', '3.15k', '4k', '5k', '6.3k', '8k',
    '10k', '12.5k', '16k', '20k'
  ];

  // Extended (6.3 Hz to 20 kHz, 36 bands) - Default
  static const List<String> extendedFrequencies = [
    '6.3', '8', '10',
    '12.5', '16', '20', '25', '31.5', '40', '50', '63', '80', '100',
    '125', '160', '200', '250', '315', '400', '500', '630', '800',
    '1k', '1.25k', '1.6k', '2k', '2.5k', '3.15k', '4k', '5k', '6.3k', '8k',
    '10k', '12.5k', '16k', '20k'
  ];

  // Infra-sound (1 Hz to 20 kHz, 44 bands)
  static const List<String> infraSoundFrequencies = [
    '1', '1.25', '1.6', '2', '2.5', '3.15', '4', '5',
    '6.3', '8', '10',
    '12.5', '16', '20', '25', '31.5', '40', '50', '63', '80', '100',
    '125', '160', '200', '250', '315', '400', '500', '630', '800',
    '1k', '1.25k', '1.6k', '2k', '2.5k', '3.15k', '4k', '5k', '6.3k', '8k',
    '10k', '12.5k', '16k', '20k'
  ];
}
