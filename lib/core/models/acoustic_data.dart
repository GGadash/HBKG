class AcousticData {
  final DateTime timestamp;
  final double elapsedSeconds;
  final double laf;
  final double las;
  final double lcpeak;
  final double lzpeak;
  final double laeq;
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
    required this.lcpeak,
    required this.lzpeak,
    required this.laeq,
    required this.lceq,
    required this.lzeq,
    this.spectrum13Octave = const [],
    this.isOverload = false,
    this.isUnderRange = false,
    this.isSimulated = false,
  });

  // Derived acoustic parameters
  double get lceqMinusLaeq => lceq - laeq;

  Map<String, dynamic> toMap() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'elapsedSeconds': elapsedSeconds,
      'laf': laf,
      'las': las,
      'lcpeak': lcpeak,
      'lzpeak': lzpeak,
      'laeq': laeq,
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
      lcpeak: (map['lcpeak'] as num).toDouble(),
      lzpeak: (map['lzpeak'] as num).toDouble(),
      laeq: (map['laeq'] as num).toDouble(),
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

  // Standard 1/3-octave center frequencies (Hz) from 20 Hz to 20 kHz
  static const List<String> standardFrequencies = [
    '20', '25', '31.5', '40', '50', '63', '80', '100', '125', '160',
    '200', '250', '315', '400', '500', '630', '800', '1k', '1.25k', '1.6k',
    '2k', '2.5k', '3.15k', '4k', '5k', '6.3k', '8k', '10k', '12.5k', '16k', '20k'
  ];
}
