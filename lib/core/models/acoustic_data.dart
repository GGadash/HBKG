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
  final double lcf;
  final double lzf;
  final double lcs;
  final double lzs;
  final double lci;
  final double lzi;

  // Distinct measurement vs live short-term metrics
  final double lcpeakMeas; // Cumulative measurement peak (or -32768 if not measuring)
  final double lcpeakCurrent; // Short-term current 1s peak
  final double laeqMeas; // Cumulative measurement Leq (or -32768 if not measuring)
  final double laeqShort; // Short-term current Leq (or LAF250ms)
  final double lafmax; // Maximum Fast A-weighted sound level recorded
  final double lafmin; // Minimum Fast A-weighted sound level recorded

  // Broadband Statistical Percentile Levels (L10, L50, L90)
  final double laf10;
  final double laf50;
  final double laf90;

  // Live Instantaneous Fast (F, ~250ms) per band
  final List<double> spectrum13OctaveLzf;
  final List<double> spectrum13OctaveLcf;
  final List<double> spectrum13OctaveLaf;

  // Live Slow (S) per band
  final List<double> spectrum13OctaveLzs;
  final List<double> spectrum13OctaveLcs;
  final List<double> spectrum13OctaveLas;

  // Live Impulse (I) per band
  final List<double> spectrum13OctaveLzi;
  final List<double> spectrum13OctaveLci;
  final List<double> spectrum13OctaveLai;

  // Short-Term Leq (t=250ms sub-interval) per band
  final List<double> spectrum13OctaveLzeqShort;
  final List<double> spectrum13OctaveLceqShort;
  final List<double> spectrum13OctaveLaeqShort;

  // Cumulative integrating Leq per band (during active measurement or loaded files)
  final List<double> spectrum13OctaveLzeqCumulative;
  final List<double> spectrum13OctaveLceqCumulative;
  final List<double> spectrum13OctaveLaeqCumulative;

  // Statistical Percentile spectra (L10, L50, L90)
  final List<double> spectrum13OctaveL10;
  final List<double> spectrum13OctaveL50;
  final List<double> spectrum13OctaveL90;

  // Max and Min spectra per band
  final List<double> spectrum13OctaveLzmax;
  final List<double> spectrum13OctaveLzmin;

  // Hardware provenance flags: True if synthesized from Z via IEC 61672:2013 curves
  final bool isCWeightingSynthesized;
  final bool isAWeightingSynthesized;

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
    double? lcf,
    double? lzf,
    double? lcs,
    double? lzs,
    double? lci,
    double? lzi,
    double? lcpeakMeas,
    double? lcpeakCurrent,
    double? laeqMeas,
    double? laeqShort,
    double? lafmax,
    double? lafmin,
    double? laf10,
    double? laf50,
    double? laf90,
    List<double>? spectrum13Octave, // Legacy alias for spectrum13OctaveLzf
    List<double>? spectrum13OctaveLzeq, // Legacy alias for spectrum13OctaveLzeqCumulative
    List<double>? spectrum13OctaveLzf,
    List<double>? spectrum13OctaveLcf,
    List<double>? spectrum13OctaveLaf,
    List<double>? spectrum13OctaveLzs,
    List<double>? spectrum13OctaveLcs,
    List<double>? spectrum13OctaveLas,
    List<double>? spectrum13OctaveLzi,
    List<double>? spectrum13OctaveLci,
    List<double>? spectrum13OctaveLai,
    List<double>? spectrum13OctaveLzeqShort,
    List<double>? spectrum13OctaveLceqShort,
    List<double>? spectrum13OctaveLaeqShort,
    List<double>? spectrum13OctaveLzeqCumulative,
    List<double>? spectrum13OctaveLceqCumulative,
    List<double>? spectrum13OctaveLaeqCumulative,
    List<double>? spectrum13OctaveL10,
    List<double>? spectrum13OctaveL50,
    List<double>? spectrum13OctaveL90,
    this.spectrum13OctaveLzmax = const [],
    this.spectrum13OctaveLzmin = const [],
    this.isCWeightingSynthesized = false,
    this.isAWeightingSynthesized = false,
    this.isOverload = false,
    this.isUnderRange = false,
    this.isSimulated = false,
  })  : lcf = (lcf != null && lcf > 0) ? lcf : (lceq > 0 ? lceq : 0.0),
        lzf = (lzf != null && lzf > 0) ? lzf : (lzeq > 0 ? lzeq : (laf > 0 ? laf + 8.0 : 0.0)),
        lcs = (lcs != null && lcs > 0) ? lcs : (lcf != null && lcf > 0 ? lcf - 0.2 : (las > 0 ? las + 4.0 : 0.0)),
        lzs = (lzs != null && lzs > 0) ? lzs : (lzf != null && lzf > 0 ? lzf - 0.3 : (las > 0 ? las + 8.0 : 0.0)),
        lci = (lci != null && lci > 0) ? lci : (lcf != null && lcf > 0 ? lcf + 1.8 : (lai > 0 ? lai + 4.0 : 0.0)),
        lzi = (lzi != null && lzi > 0) ? lzi : (lzf != null && lzf > 0 ? lzf + 1.8 : (lai > 0 ? lai + 8.0 : 0.0)),
        lcpeakMeas = lcpeakMeas ?? (lcpeak > 0 && lcpeak != -32768.0 ? lcpeak : -32768.0),
        lcpeakCurrent = lcpeakCurrent ?? (lcpeak > 0 ? lcpeak : 0.0),
        laeqMeas = laeqMeas ?? laeq,
        laeqShort = laeqShort ?? (lafeq > 0 ? lafeq : (laf > 0 ? laf : laeq)),
        lafmax = (lafmax != null && lafmax > 0) ? lafmax : (laf > 0 ? laf : -32768.0),
        lafmin = (lafmin != null && lafmin > 0) ? lafmin : (laf > 0 ? laf : -32768.0),
        laf10 = (laf10 != null && laf10 > 0 && laf10 != -32768.0) ? laf10 : -32768.0,
        laf50 = (laf50 != null && laf50 > 0 && laf50 != -32768.0) ? laf50 : -32768.0,
        laf90 = (laf90 != null && laf90 > 0 && laf90 != -32768.0) ? laf90 : -32768.0,
        spectrum13OctaveLzf = spectrum13OctaveLzf ?? spectrum13Octave ?? const [],
        spectrum13OctaveLcf = spectrum13OctaveLcf ?? const [],
        spectrum13OctaveLaf = spectrum13OctaveLaf ?? const [],
        spectrum13OctaveLzs = spectrum13OctaveLzs ?? const [],
        spectrum13OctaveLcs = spectrum13OctaveLcs ?? const [],
        spectrum13OctaveLas = spectrum13OctaveLas ?? const [],
        spectrum13OctaveLzi = spectrum13OctaveLzi ?? const [],
        spectrum13OctaveLci = spectrum13OctaveLci ?? const [],
        spectrum13OctaveLai = spectrum13OctaveLai ?? const [],
        spectrum13OctaveLzeqShort = spectrum13OctaveLzeqShort ?? const [],
        spectrum13OctaveLceqShort = spectrum13OctaveLceqShort ?? const [],
        spectrum13OctaveLaeqShort = spectrum13OctaveLaeqShort ?? const [],
        spectrum13OctaveLzeqCumulative = spectrum13OctaveLzeqCumulative ?? spectrum13OctaveLzeq ?? const [],
        spectrum13OctaveLceqCumulative = spectrum13OctaveLceqCumulative ?? const [],
        spectrum13OctaveLaeqCumulative = spectrum13OctaveLaeqCumulative ?? const [],
        spectrum13OctaveL10 = spectrum13OctaveL10 ?? const [],
        spectrum13OctaveL50 = spectrum13OctaveL50 ?? const [],
        spectrum13OctaveL90 = spectrum13OctaveL90 ?? const [];

  bool get hasLcpeakMeas => lcpeakMeas > 0 && lcpeakMeas != -32768.0;
  bool get hasLaeqMeas => laeqMeas > 0 && laeqMeas != -32768.0;
  bool get hasLafmax => lafmax > 0 && lafmax != -32768.0;
  bool get hasLafmin => lafmin > 0 && lafmin != -32768.0;
  bool get hasLaf10 => laf10 > 0 && laf10 != -32768.0;
  bool get hasLaf50 => laf50 > 0 && laf50 != -32768.0;
  bool get hasLaf90 => laf90 > 0 && laf90 != -32768.0;

  // Backward compatibility getters
  List<double> get spectrum13Octave => spectrum13OctaveLzf;
  List<double> get spectrum13OctaveLzeq => spectrum13OctaveLzeqCumulative;

  static final AcousticData empty = AcousticData(
    timestamp: DateTime.fromMillisecondsSinceEpoch(0),
    elapsedSeconds: 0,
    laf: 0.0,
    las: 0.0,
    lai: 0.0,
    lcf: 0.0,
    lzf: 0.0,
    lcpeak: 0.0,
    lzpeak: 0.0,
    laeq: 0.0,
    lafeq: 0.0,
    laieq: 0.0,
    lafmax: 0.0,
    lafmin: 0.0,
    laf10: -32768.0,
    laf50: -32768.0,
    laf90: -32768.0,
    lceq: 0.0,
    lzeq: 0.0,
    spectrum13Octave: const [],
    spectrum13OctaveLzeq: const [],
    spectrum13OctaveLzmax: const [],
    spectrum13OctaveLzmin: const [],
    isOverload: false,
    isUnderRange: false,
    isSimulated: false,
  );

  // Derived acoustic parameters
  bool get hasCumulativeMetrics =>
      (laeq >= 0 && laeq != -32768.0) ||
      (lceq >= 0 && lceq != -32768.0) ||
      (lzeq >= 0 && lzeq != -32768.0);

  bool get hasLaeq => laeq > 0 && laeq != -32768.0;
  bool get hasLceq => lceq > 0 && lceq != -32768.0;
  bool get hasLzeq => lzeq > 0 && lzeq != -32768.0;
  bool get hasLafeq => (lafeq > 0 && lafeq != -32768.0) || hasLaeq;
  bool get hasLaieq => (laieq > 0 && laieq != -32768.0) || (hasLaeq && lai > 0 && laf > 0);

  double get effectiveLceq => hasLceq ? lceq : -32768.0;
  double get effectiveLafeq => (lafeq >= 0 && lafeq != -32768.0) ? lafeq : (hasLaeq ? laeq : -32768.0);
  double get effectiveLaieq => hasLaieq ? (laieq >= 0 && laieq != -32768.0 ? laieq : laeq + (lai - laf)) : -32768.0;

  double get lceqMinusLaeq => (hasLceq && hasLaeq) ? (effectiveLceq - laeq) : -32768.0;
  double get lcfeqMinusLafeq => lceqMinusLaeq; // Alias for low-frequency balance (LCFeq - LAFeq / LCeq - LAeq)
  bool get hasLcfeqMinusLafeq => hasLceq && hasLaeq;
  double get laieqMinusLafeq => (hasLaieq && hasLafeq) ? (effectiveLaieq - effectiveLafeq) : -32768.0; // Prominence of impulsive noise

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
      'lcpeakMeas': lcpeakMeas,
      'lcpeakCurrent': lcpeakCurrent,
      'laeq': laeq,
      'lafeq': lafeq,
      'laieq': laieq,
      'laeqMeas': laeqMeas,
      'laeqShort': laeqShort,
      'lafmax': lafmax,
      'lafmin': lafmin,
      'laf10': laf10,
      'laf50': laf50,
      'laf90': laf90,
      'lceq': lceq,
      'lzeq': lzeq,
      'lcf': lcf,
      'lzf': lzf,
      'lcs': lcs,
      'lzs': lzs,
      'lci': lci,
      'lzi': lzi,
      'spectrum13OctaveLzf': spectrum13OctaveLzf,
      'spectrum13OctaveLcf': spectrum13OctaveLcf,
      'spectrum13OctaveLaf': spectrum13OctaveLaf,
      'spectrum13OctaveLzeqCumulative': spectrum13OctaveLzeqCumulative,
      'spectrum13OctaveLceqCumulative': spectrum13OctaveLceqCumulative,
      'spectrum13OctaveLaeqCumulative': spectrum13OctaveLaeqCumulative,
      'spectrum13OctaveL10': spectrum13OctaveL10,
      'spectrum13OctaveL50': spectrum13OctaveL50,
      'spectrum13OctaveL90': spectrum13OctaveL90,
      'spectrum13OctaveLzmax': spectrum13OctaveLzmax,
      'spectrum13OctaveLzmin': spectrum13OctaveLzmin,
      'isCWeightingSynthesized': isCWeightingSynthesized ? 1 : 0,
      'isAWeightingSynthesized': isAWeightingSynthesized ? 1 : 0,
      'isOverload': isOverload ? 1 : 0,
      'isUnderRange': isUnderRange ? 1 : 0,
      'isSimulated': isSimulated ? 1 : 0,
    };
  }

  Map<String, dynamic> toJson() => toMap();

  factory AcousticData.fromMap(Map<String, dynamic> map) {
    List<double> parseList(dynamic raw) {
      if (raw is List) {
        return raw.map<double>((e) => (e as num).toDouble()).toList();
      }
      return const [];
    }

    return AcousticData(
      timestamp: DateTime.parse(map['timestamp'] as String),
      elapsedSeconds: (map['elapsedSeconds'] as num).toDouble(),
      laf: (map['laf'] as num).toDouble(),
      las: (map['las'] as num).toDouble(),
      lai: (map['lai'] as num?)?.toDouble() ?? (map['laf'] as num).toDouble(),
      lcpeak: (map['lcpeak'] as num).toDouble(),
      lzpeak: (map['lzpeak'] as num).toDouble(),
      lcpeakMeas: (map['lcpeakMeas'] as num?)?.toDouble(),
      lcpeakCurrent: (map['lcpeakCurrent'] as num?)?.toDouble(),
      laeq: (map['laeq'] as num).toDouble(),
      lafeq: (map['lafeq'] as num?)?.toDouble() ?? (map['laeq'] as num).toDouble(),
      laieq: (map['laieq'] as num?)?.toDouble() ?? (map['laeq'] as num).toDouble() + 1.8,
      laeqMeas: (map['laeqMeas'] as num?)?.toDouble(),
      laeqShort: (map['laeqShort'] as num?)?.toDouble(),
      lafmax: (map['lafmax'] as num?)?.toDouble(),
      lafmin: (map['lafmin'] as num?)?.toDouble(),
      laf10: (map['laf10'] as num?)?.toDouble(),
      laf50: (map['laf50'] as num?)?.toDouble(),
      laf90: (map['laf90'] as num?)?.toDouble(),
      lceq: (map['lceq'] as num).toDouble(),
      lzeq: (map['lzeq'] as num).toDouble(),
      lcf: (map['lcf'] as num?)?.toDouble(),
      lzf: (map['lzf'] as num?)?.toDouble(),
      lcs: (map['lcs'] as num?)?.toDouble(),
      lzs: (map['lzs'] as num?)?.toDouble(),
      lci: (map['lci'] as num?)?.toDouble(),
      lzi: (map['lzi'] as num?)?.toDouble(),
      spectrum13OctaveLzf: parseList(map['spectrum13OctaveLzf'] ?? map['spectrum13Octave']),
      spectrum13OctaveLcf: parseList(map['spectrum13OctaveLcf']),
      spectrum13OctaveLaf: parseList(map['spectrum13OctaveLaf']),
      spectrum13OctaveLzeqCumulative: parseList(map['spectrum13OctaveLzeqCumulative'] ?? map['spectrum13OctaveLzeq']),
      spectrum13OctaveLceqCumulative: parseList(map['spectrum13OctaveLceqCumulative']),
      spectrum13OctaveLaeqCumulative: parseList(map['spectrum13OctaveLaeqCumulative']),
      spectrum13OctaveL10: parseList(map['spectrum13OctaveL10']),
      spectrum13OctaveL50: parseList(map['spectrum13OctaveL50']),
      spectrum13OctaveL90: parseList(map['spectrum13OctaveL90']),
      spectrum13OctaveLzmax: parseList(map['spectrum13OctaveLzmax']),
      spectrum13OctaveLzmin: parseList(map['spectrum13OctaveLzmin']),
      isCWeightingSynthesized: (map['isCWeightingSynthesized'] as int? ?? 0) == 1,
      isAWeightingSynthesized: (map['isAWeightingSynthesized'] as int? ?? 0) == 1,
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
