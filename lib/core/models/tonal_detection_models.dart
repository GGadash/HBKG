/// Nominal 1/3-octave centre frequencies as defined in IEC 61260 and ISO standards.
class TonalFrequencies {
  /// Canonical sequence of nominal 1/3-octave centre frequencies (Hz)
  /// from 0.8 Hz up to 20,000 Hz (45 bands total).
  static const List<double> canonicalNominalHz = [
    0.8,
    1.0, 1.25, 1.6, 2.0, 2.5, 3.15, 4.0, 5.0,
    6.3, 8.0, 10.0, 12.5, 16.0, 20.0, 25.0,
    31.5, 40.0, 50.0, 63.0, 80.0, 100.0, 125.0,
    160.0, 200.0, 250.0, 315.0, 400.0, 500.0, 630.0, 800.0,
    1000.0, 1250.0, 1600.0, 2000.0, 2500.0, 3150.0, 4000.0, 5000.0, 6300.0, 8000.0,
    10000.0, 12500.0, 16000.0, 20000.0,
  ];

  /// Standard nominal bands from 1 Hz to 20 kHz (44 bands, excluding optional 0.8 Hz).
  static const List<double> standard1HzTo20kHz = [
    1.0, 1.25, 1.6, 2.0, 2.5, 3.15, 4.0, 5.0,
    6.3, 8.0, 10.0, 12.5, 16.0, 20.0, 25.0,
    31.5, 40.0, 50.0, 63.0, 80.0, 100.0, 125.0,
    160.0, 200.0, 250.0, 315.0, 400.0, 500.0, 630.0, 800.0,
    1000.0, 1250.0, 1600.0, 2000.0, 2500.0, 3150.0, 4000.0, 5000.0, 6300.0, 8000.0,
    10000.0, 12500.0, 16000.0, 20000.0,
  ];

  /// The 36 standard instrument extended spectrum nominal bands (6.3 Hz to 20 kHz).
  static const List<double> nominal6p3To20kHz = [
    6.3, 8.0, 10.0, 12.5, 16.0, 20.0, 25.0,
    31.5, 40.0, 50.0, 63.0, 80.0, 100.0, 125.0,
    160.0, 200.0, 250.0, 315.0, 400.0, 500.0, 630.0, 800.0,
    1000.0, 1250.0, 1600.0, 2000.0, 2500.0, 3150.0, 4000.0, 5000.0, 6300.0, 8000.0,
    10000.0, 12500.0, 16000.0, 20000.0,
  ];

  /// Exactly 15 nominal bands covering 1 to 25 Hz.
  static const List<double> nominal1To25Hz = [
    1.0, 1.25, 1.6, 2.0, 2.5, 3.15, 4.0, 5.0,
    6.3, 8.0, 10.0, 12.5, 16.0, 20.0, 25.0,
  ];

  /// Finds index of a nominal frequency in standard 36-band extended spectrum (6.3 Hz to 20 kHz).
  static int indexOfNominal(double hz) {
    for (int i = 0; i < nominal6p3To20kHz.length; i++) {
      if ((nominal6p3To20kHz[i] - hz).abs() < 0.01) return i;
    }
    return -1;
  }

  /// Converts a label (e.g. '1k', '1.25k', '10k', '6.3', '100') to nominal Hz (double).
  static double? parseLabelToHz(String label) {
    final clean = label.trim().toLowerCase().replaceAll('hz', '').trim();
    if (clean.endsWith('k')) {
      final numPart = clean.substring(0, clean.length - 1);
      final val = double.tryParse(numPart);
      if (val != null) return val * 1000.0;
    }
    return double.tryParse(clean);
  }

  /// Formats nominal Hz to concise label (e.g. 1000.0 -> '1 kHz', 6.3 -> '6.3 Hz').
  static String formatHz(double hz) {
    if (hz >= 1000.0) {
      final khz = hz / 1000.0;
      if (khz == khz.roundToDouble()) {
        return '${khz.toInt()} kHz';
      }
      return '${khz.toStringAsFixed(khz * 10 == (khz * 10).roundToDouble() ? 1 : 2)} kHz';
    }
    if (hz == hz.roundToDouble()) {
      return '${hz.toInt()} Hz';
    }
    return '$hz Hz';
  }

  /// Compact label matching existing SLM frequency charts ('1k', '12.5k', '6.3', etc.)
  static String formatCompact(double hz) {
    if (hz >= 1000.0) {
      final khz = hz / 1000.0;
      if (khz == khz.roundToDouble()) {
        return '${khz.toInt()}k';
      }
      final s = khz.toStringAsFixed(2);
      if (s.endsWith('0')) {
        return '${khz.toStringAsFixed(1)}k';
      }
      return '${s}k';
    }
    if (hz == hz.roundToDouble()) {
      return '${hz.toInt()}';
    }
    return '$hz';
  }
}

/// The 5 Tone Detection Methods defined in SLM_Tonal_Detection_v1_1.md
enum TonalMethodId {
  /// Method 1: CEA-Style Extended ISO (Custom) - Application Default
  ceaExtendedIso,

  /// Method 2: ISO 1996-2:2017 — Annex K
  isoAnnexK,

  /// Method 3: Enhanced ISO (Cirrus-Inspired)
  enhancedIsoCirrus,

  /// Method 4: BS 4142:2014+A1:2019 — Annex C
  bs4142AnnexC,

  /// Method 5: French Marked Tonality (NF S 31-010)
  frenchMarkedTonality;

  String get displayName {
    switch (this) {
      case TonalMethodId.ceaExtendedIso:
        return 'CEA-Style Extended ISO (Custom)';
      case TonalMethodId.isoAnnexK:
        return 'ISO 1996-2:2017 — Annex K';
      case TonalMethodId.enhancedIsoCirrus:
        return 'Enhanced ISO (Cirrus-Inspired)';
      case TonalMethodId.bs4142AnnexC:
        return 'BS 4142:2014+A1:2019 — Annex C';
      case TonalMethodId.frenchMarkedTonality:
        return 'French Marked Tonality (NF S 31-010)';
    }
  }

  String get shortName {
    switch (this) {
      case TonalMethodId.ceaExtendedIso:
        return 'Extended ISO (CEA-Style)';
      case TonalMethodId.isoAnnexK:
        return 'ISO 1996-2 Annex K';
      case TonalMethodId.enhancedIsoCirrus:
        return 'Enhanced ISO (Cirrus)';
      case TonalMethodId.bs4142AnnexC:
        return 'BS 4142 Annex C';
      case TonalMethodId.frenchMarkedTonality:
        return 'French NF S 31-010';
    }
  }
}

/// Selectable Rule Profiles.
/// Method 1 has 4 locked built-in profiles + 1 Custom Rule Set.
/// Methods 2–5 have Reference Preset + Custom Rules.
enum TonalProfileId {
  // Method 1 Profiles
  ceaBalancedLf,
  ceaCirrusBenchmarkedLf,
  ceaSensitiveLf,
  ceaHighSelectivityLf,
  ceaCustom,

  // Methods 2-5 Profiles
  referencePreset,
  customRules;

  String get displayName {
    switch (this) {
      case TonalProfileId.ceaBalancedLf:
        return 'Balanced Low-Frequency (Recommended)';
      case TonalProfileId.ceaCirrusBenchmarkedLf:
        return 'Cirrus-Benchmarked Low-Frequency';
      case TonalProfileId.ceaSensitiveLf:
        return 'Sensitive Low-Frequency';
      case TonalProfileId.ceaHighSelectivityLf:
        return 'High-Selectivity Low-Frequency';
      case TonalProfileId.ceaCustom:
        return 'Custom Rule Set';
      case TonalProfileId.referencePreset:
        return 'Reference Preset';
      case TonalProfileId.customRules:
        return 'Custom Rules';
    }
  }
}

/// A contiguous group of nominal 1/3-octave centre frequency bands with an assigned threshold.
class TonalBandGroup {
  final String id;
  final String label;
  final List<double> nominalBandsHz;
  final double thresholdDb;

  const TonalBandGroup({
    required this.id,
    required this.label,
    required this.nominalBandsHz,
    required this.thresholdDb,
  });

  /// Nominal starting frequency band in Hz.
  double get startHz => nominalBandsHz.isNotEmpty ? nominalBandsHz.first : 0.0;

  /// Nominal ending frequency band in Hz.
  double get endHz => nominalBandsHz.isNotEmpty ? nominalBandsHz.last : 0.0;

  bool containsBand(double hz) {
    for (final b in nominalBandsHz) {
      if ((b - hz).abs() < 0.01) return true;
    }
    return false;
  }

  TonalBandGroup copyWith({
    String? id,
    String? label,
    List<double>? nominalBandsHz,
    double? thresholdDb,
  }) {
    return TonalBandGroup(
      id: id ?? this.id,
      label: label ?? this.label,
      nominalBandsHz: nominalBandsHz ?? List.unmodifiable(this.nominalBandsHz),
      thresholdDb: thresholdDb ?? this.thresholdDb,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'nominalBandsHz': nominalBandsHz,
    'thresholdDb': thresholdDb,
  };

  factory TonalBandGroup.fromJson(Map<String, dynamic> json) => TonalBandGroup(
    id: json['id'] as String,
    label: json['label'] as String,
    nominalBandsHz: (json['nominalBandsHz'] as List).map((e) => (e as num).toDouble()).toList(),
    thresholdDb: (json['thresholdDb'] as num).toDouble(),
  );
}

/// Neighbor policy defining how many adjacent bands are required.
class TonalNeighborPolicy {
  final int interiorRequired; // 2 (or 4 for French)
  final int endpointRequired; // 1 (allowed for Method 1 & 3) or 2 (ISO/BS reference)
  final bool allowSkippingMissingBands; // Always false

  const TonalNeighborPolicy({
    required this.interiorRequired,
    required this.endpointRequired,
    this.allowSkippingMissingBands = false,
  });

  Map<String, dynamic> toJson() => {
    'interiorRequired': interiorRequired,
    'endpointRequired': endpointRequired,
    'allowSkippingMissingBands': allowSkippingMissingBands,
  };

  factory TonalNeighborPolicy.fromJson(Map<String, dynamic> json) => TonalNeighborPolicy(
    interiorRequired: json['interiorRequired'] as int? ?? 2,
    endpointRequired: json['endpointRequired'] as int? ?? 1,
    allowSkippingMissingBands: json['allowSkippingMissingBands'] as bool? ?? false,
  );
}

/// Comprehensive configuration of the active Tonal Detection method and profile.
class TonalMethodConfig {
  final TonalMethodId methodId;
  final TonalProfileId profileId;
  final String profileLabel;
  final bool isCustomized;
  final String weighting; // 'Z' default
  final bool allowWeightZ;
  final bool allowWeightC;
  final bool allowWeightA;
  final TonalNeighborPolicy neighborPolicy;
  final List<TonalBandGroup> thresholdGroups;
  final bool allowEndpointSingleNeighbor;
  final double pairDifferenceMaxDb; // Method 3 paired peak tolerance (default 3.0 dB)
  final bool enablePathA; // Method 3 isolated peak
  final bool enablePathB; // Method 3 paired peak
  final bool includeInfrasound0p8; // Optional 0.8 Hz
  final double customInfrasound0p8ThresholdDb;

  const TonalMethodConfig({
    required this.methodId,
    required this.profileId,
    required this.profileLabel,
    this.isCustomized = false,
    this.weighting = 'Z',
    this.allowWeightZ = true,
    this.allowWeightC = false,
    this.allowWeightA = false,
    required this.neighborPolicy,
    required this.thresholdGroups,
    this.allowEndpointSingleNeighbor = true,
    this.pairDifferenceMaxDb = 3.0,
    this.enablePathA = true,
    this.enablePathB = true,
    this.includeInfrasound0p8 = false,
    this.customInfrasound0p8ThresholdDb = 25.0,
  });

  /// Factory creating the default configuration:
  /// Method 1: CEA-Style Extended ISO (Custom) + Balanced Low-Frequency (Recommended)
  factory TonalMethodConfig.createDefault() {
    return TonalMethodConfig.createForMethod(
      TonalMethodId.ceaExtendedIso,
      TonalProfileId.ceaBalancedLf,
    );
  }

  /// Factory creating configuration for any method and profile.
  factory TonalMethodConfig.createForMethod(
    TonalMethodId method, [
    TonalProfileId? profile,
  ]) {
    switch (method) {
      case TonalMethodId.ceaExtendedIso:
        final selectedProfile = profile ?? TonalProfileId.ceaBalancedLf;
        return _buildMethod1Config(selectedProfile);

      case TonalMethodId.isoAnnexK:
        final selectedProfile = profile ?? TonalProfileId.referencePreset;
        return _buildMethod2Config(selectedProfile);

      case TonalMethodId.enhancedIsoCirrus:
        final selectedProfile = profile ?? TonalProfileId.referencePreset;
        return _buildMethod3Config(selectedProfile);

      case TonalMethodId.bs4142AnnexC:
        final selectedProfile = profile ?? TonalProfileId.referencePreset;
        return _buildMethod4Config(selectedProfile);

      case TonalMethodId.frenchMarkedTonality:
        final selectedProfile = profile ?? TonalProfileId.referencePreset;
        return _buildMethod5Config(selectedProfile);
    }
  }

  static TonalMethodConfig _buildMethod1Config(TonalProfileId profile) {
    double t1_5 = 25.0;
    double t6p3_20 = 20.0;
    bool customized = false;

    switch (profile) {
      case TonalProfileId.ceaBalancedLf:
        t1_5 = 25.0;
        t6p3_20 = 20.0;
        break;
      case TonalProfileId.ceaCirrusBenchmarkedLf:
        t1_5 = 25.0;
        t6p3_20 = 18.0;
        break;
      case TonalProfileId.ceaSensitiveLf:
        t1_5 = 20.0;
        t6p3_20 = 18.0;
        break;
      case TonalProfileId.ceaHighSelectivityLf:
        t1_5 = 30.0;
        t6p3_20 = 25.0;
        break;
      case TonalProfileId.ceaCustom:
        t1_5 = 25.0;
        t6p3_20 = 20.0;
        customized = true;
        break;
      default:
        t1_5 = 25.0;
        t6p3_20 = 20.0;
    }

    final groups = [
      TonalBandGroup(
        id: 'infra_1_5',
        label: 'Infrasound A (1–5 Hz)',
        nominalBandsHz: [1.0, 1.25, 1.6, 2.0, 2.5, 3.15, 4.0, 5.0],
        thresholdDb: t1_5,
      ),
      TonalBandGroup(
        id: 'infra_6p3_20',
        label: 'Infrasound B (6.3–20 Hz)',
        nominalBandsHz: [6.3, 8.0, 10.0, 12.5, 16.0, 20.0],
        thresholdDb: t6p3_20,
      ),
      const TonalBandGroup(
        id: 'low_25_125',
        label: 'Low Frequency (25–125 Hz)',
        nominalBandsHz: [25.0, 31.5, 40.0, 50.0, 63.0, 80.0, 100.0, 125.0],
        thresholdDb: 15.0,
      ),
      const TonalBandGroup(
        id: 'mid_160_400',
        label: 'Mid Frequency (160–400 Hz)',
        nominalBandsHz: [160.0, 200.0, 250.0, 315.0, 400.0],
        thresholdDb: 8.0,
      ),
      const TonalBandGroup(
        id: 'high_500_10k',
        label: 'High Frequency (500 Hz–10 kHz)',
        nominalBandsHz: [
          500.0, 630.0, 800.0, 1000.0, 1250.0, 1600.0, 2000.0, 2500.0, 3150.0,
          4000.0, 5000.0, 6300.0, 8000.0, 10000.0
        ],
        thresholdDb: 5.0,
      ),
      const TonalBandGroup(
        id: 'extended_high_12p5_20k',
        label: 'Extended High (12.5–20 kHz)',
        nominalBandsHz: [12500.0, 16000.0, 20000.0],
        thresholdDb: 5.0, // Method 1 project extension (5 dB, not Cirrus 6 dB)
      ),
    ];

    return TonalMethodConfig(
      methodId: TonalMethodId.ceaExtendedIso,
      profileId: profile,
      profileLabel: profile.displayName,
      isCustomized: customized,
      weighting: 'Z',
      neighborPolicy: const TonalNeighborPolicy(
        interiorRequired: 2,
        endpointRequired: 1, // Single-neighbor permitted at physical endpoints
      ),
      thresholdGroups: groups,
      allowEndpointSingleNeighbor: true,
    );
  }

  static TonalMethodConfig _buildMethod2Config(TonalProfileId profile) {
    final customized = profile == TonalProfileId.customRules;
    final groups = [
      const TonalBandGroup(
        id: 'iso_low_25_125',
        label: 'Low Frequency (25–125 Hz)',
        nominalBandsHz: [25.0, 31.5, 40.0, 50.0, 63.0, 80.0, 100.0, 125.0],
        thresholdDb: 15.0,
      ),
      const TonalBandGroup(
        id: 'iso_mid_160_400',
        label: 'Mid Frequency (160–400 Hz)',
        nominalBandsHz: [160.0, 200.0, 250.0, 315.0, 400.0],
        thresholdDb: 8.0,
      ),
      const TonalBandGroup(
        id: 'iso_high_500_10k',
        label: 'High Frequency (500 Hz–10 kHz)',
        nominalBandsHz: [
          500.0, 630.0, 800.0, 1000.0, 1250.0, 1600.0, 2000.0, 2500.0, 3150.0,
          4000.0, 5000.0, 6300.0, 8000.0, 10000.0
        ],
        thresholdDb: 5.0,
      ),
    ];

    return TonalMethodConfig(
      methodId: TonalMethodId.isoAnnexK,
      profileId: profile,
      profileLabel: profile == TonalProfileId.referencePreset ? 'Reference Preset' : 'Custom Rules',
      isCustomized: customized,
      weighting: 'Z',
      neighborPolicy: const TonalNeighborPolicy(
        interiorRequired: 2,
        endpointRequired: 2, // ISO Reference requires two neighbours (no endpoint fallback)
      ),
      thresholdGroups: groups,
      allowEndpointSingleNeighbor: customized,
    );
  }

  static TonalMethodConfig _buildMethod3Config(TonalProfileId profile) {
    final customized = profile == TonalProfileId.customRules;
    final groups = [
      const TonalBandGroup(
        id: 'cirrus_6p3_20',
        label: 'Low Frequency (6.3–20 Hz)',
        nominalBandsHz: [6.3, 8.0, 10.0, 12.5, 16.0, 20.0],
        thresholdDb: 18.0,
      ),
      const TonalBandGroup(
        id: 'cirrus_25_125',
        label: 'Low Frequency (25–125 Hz)',
        nominalBandsHz: [25.0, 31.5, 40.0, 50.0, 63.0, 80.0, 100.0, 125.0],
        thresholdDb: 15.0,
      ),
      const TonalBandGroup(
        id: 'cirrus_160_400',
        label: 'Mid Frequency (160–400 Hz)',
        nominalBandsHz: [160.0, 200.0, 250.0, 315.0, 400.0],
        thresholdDb: 8.0,
      ),
      const TonalBandGroup(
        id: 'cirrus_500_10k',
        label: 'High Frequency (500 Hz–10 kHz)',
        nominalBandsHz: [
          500.0, 630.0, 800.0, 1000.0, 1250.0, 1600.0, 2000.0, 2500.0, 3150.0,
          4000.0, 5000.0, 6300.0, 8000.0, 10000.0
        ],
        thresholdDb: 6.0, // Cirrus benchmark 6 dB
      ),
      const TonalBandGroup(
        id: 'cirrus_12p5_20k',
        label: 'Extended High (12.5–20 kHz)',
        nominalBandsHz: [12500.0, 16000.0, 20000.0],
        thresholdDb: 6.0, // Cirrus benchmark 6 dB
      ),
    ];

    return TonalMethodConfig(
      methodId: TonalMethodId.enhancedIsoCirrus,
      profileId: profile,
      profileLabel: profile == TonalProfileId.referencePreset ? 'Reference Preset' : 'Custom Rules',
      isCustomized: customized,
      weighting: 'Z',
      neighborPolicy: const TonalNeighborPolicy(
        interiorRequired: 2,
        endpointRequired: 1, // Single-neighbor endpoint allowed in Path A
      ),
      thresholdGroups: groups,
      allowEndpointSingleNeighbor: true,
      pairDifferenceMaxDb: 3.0,
      enablePathA: true,
      enablePathB: true,
    );
  }

  static TonalMethodConfig _buildMethod4Config(TonalProfileId profile) {
    final customized = profile == TonalProfileId.customRules;
    final groups = [
      const TonalBandGroup(
        id: 'bs_25_125',
        label: 'Low Frequency (25–125 Hz)',
        nominalBandsHz: [25.0, 31.5, 40.0, 50.0, 63.0, 80.0, 100.0, 125.0],
        thresholdDb: 15.0,
      ),
      const TonalBandGroup(
        id: 'bs_160_400',
        label: 'Mid Frequency (160–400 Hz)',
        nominalBandsHz: [160.0, 200.0, 250.0, 315.0, 400.0],
        thresholdDb: 8.0,
      ),
      const TonalBandGroup(
        id: 'bs_500_10k',
        label: 'High Frequency (500 Hz–10 kHz)',
        nominalBandsHz: [
          500.0, 630.0, 800.0, 1000.0, 1250.0, 1600.0, 2000.0, 2500.0, 3150.0,
          4000.0, 5000.0, 6300.0, 8000.0, 10000.0
        ],
        thresholdDb: 5.0,
      ),
    ];

    return TonalMethodConfig(
      methodId: TonalMethodId.bs4142AnnexC,
      profileId: profile,
      profileLabel: profile == TonalProfileId.referencePreset ? 'Reference Preset' : 'Custom Rules',
      isCustomized: customized,
      weighting: 'Z',
      neighborPolicy: const TonalNeighborPolicy(
        interiorRequired: 2,
        endpointRequired: 2, // BS Reference requires 2 neighbours
      ),
      thresholdGroups: groups,
      allowEndpointSingleNeighbor: customized,
    );
  }

  static TonalMethodConfig _buildMethod5Config(TonalProfileId profile) {
    final customized = profile == TonalProfileId.customRules;
    final groups = [
      const TonalBandGroup(
        id: 'french_50_315',
        label: 'Low Frequency (50–315 Hz)',
        nominalBandsHz: [50.0, 63.0, 80.0, 100.0, 125.0, 160.0, 200.0, 250.0, 315.0],
        thresholdDb: 10.0,
      ),
      const TonalBandGroup(
        id: 'french_400_1250',
        label: 'Mid Frequency (400–1250 Hz)',
        nominalBandsHz: [400.0, 500.0, 630.0, 800.0, 1000.0, 1250.0],
        thresholdDb: 5.0,
      ),
      const TonalBandGroup(
        id: 'french_1600_8k',
        label: 'High Frequency (1.6–8 kHz)',
        nominalBandsHz: [1600.0, 2000.0, 2500.0, 3150.0, 4000.0, 5000.0, 6300.0, 8000.0],
        thresholdDb: 5.0,
      ),
    ];

    return TonalMethodConfig(
      methodId: TonalMethodId.frenchMarkedTonality,
      profileId: profile,
      profileLabel: profile == TonalProfileId.referencePreset ? 'Reference Preset' : 'Custom Rules',
      isCustomized: customized,
      weighting: 'Z',
      neighborPolicy: const TonalNeighborPolicy(
        interiorRequired: 4, // 2 lower + 2 higher
        endpointRequired: 4, // Never relax for reference
      ),
      thresholdGroups: groups,
      allowEndpointSingleNeighbor: false,
    );
  }

  /// Looks up effective threshold for a nominal centre frequency band.
  double? getThresholdForBand(double nominalHz) {
    if (nominalHz == 0.8) {
      return includeInfrasound0p8 ? customInfrasound0p8ThresholdDb : null;
    }
    for (final group in thresholdGroups) {
      if (group.containsBand(nominalHz)) {
        return group.thresholdDb;
      }
    }
    return null;
  }

  TonalMethodConfig copyWith({
    TonalMethodId? methodId,
    TonalProfileId? profileId,
    String? profileLabel,
    bool? isCustomized,
    String? weighting,
    bool? allowWeightZ,
    bool? allowWeightC,
    bool? allowWeightA,
    TonalNeighborPolicy? neighborPolicy,
    List<TonalBandGroup>? thresholdGroups,
    bool? allowEndpointSingleNeighbor,
    double? pairDifferenceMaxDb,
    bool? enablePathA,
    bool? enablePathB,
    bool? includeInfrasound0p8,
    double? customInfrasound0p8ThresholdDb,
  }) {
    return TonalMethodConfig(
      methodId: methodId ?? this.methodId,
      profileId: profileId ?? this.profileId,
      profileLabel: profileLabel ?? this.profileLabel,
      isCustomized: isCustomized ?? this.isCustomized,
      weighting: weighting ?? this.weighting,
      allowWeightZ: allowWeightZ ?? this.allowWeightZ,
      allowWeightC: allowWeightC ?? this.allowWeightC,
      allowWeightA: allowWeightA ?? this.allowWeightA,
      neighborPolicy: neighborPolicy ?? this.neighborPolicy,
      thresholdGroups: thresholdGroups ?? this.thresholdGroups,
      allowEndpointSingleNeighbor: allowEndpointSingleNeighbor ?? this.allowEndpointSingleNeighbor,
      pairDifferenceMaxDb: pairDifferenceMaxDb ?? this.pairDifferenceMaxDb,
      enablePathA: enablePathA ?? this.enablePathA,
      enablePathB: enablePathB ?? this.enablePathB,
      includeInfrasound0p8: includeInfrasound0p8 ?? this.includeInfrasound0p8,
      customInfrasound0p8ThresholdDb: customInfrasound0p8ThresholdDb ?? this.customInfrasound0p8ThresholdDb,
    );
  }

  /// Returns the available nominal bands sequence covering the full spectrum for this method.
  List<double> get availableBandsForMethod {
    switch (methodId) {
      case TonalMethodId.ceaExtendedIso:
        return includeInfrasound0p8
            ? TonalFrequencies.canonicalNominalHz
            : TonalFrequencies.standard1HzTo20kHz;
      case TonalMethodId.enhancedIsoCirrus:
        return TonalFrequencies.nominal6p3To20kHz;
      case TonalMethodId.isoAnnexK:
      case TonalMethodId.bs4142AnnexC:
      case TonalMethodId.frenchMarkedTonality:
        if (!isCustomized && profileId == TonalProfileId.referencePreset) {
          if (methodId == TonalMethodId.frenchMarkedTonality) {
            return TonalFrequencies.nominal6p3To20kHz.where((f) => f >= 50.0 && f <= 8000.0).toList();
          }
          return TonalFrequencies.nominal6p3To20kHz.where((f) => f >= 25.0 && f <= 10000.0).toList();
        }
        return TonalFrequencies.nominal6p3To20kHz;
    }
  }

  /// Updates the ending frequency band of a group, keeping start of next group strictly contiguous (zero overlaps, zero gaps).
  TonalMethodConfig withUpdatedGroupEnd(int groupIndex, double newEndHz) {
    if (groupIndex < 0 || groupIndex >= thresholdGroups.length) return this;
    final bands = availableBandsForMethod;
    if (bands.isEmpty) return this;

    final targetEndIdx = bands.indexWhere((f) => (f - newEndHz).abs() < 0.01);
    if (targetEndIdx == -1) return this;

    final startIndices = <int>[];
    final endIndices = <int>[];
    for (int k = 0; k < thresholdGroups.length; k++) {
      final s = bands.indexWhere((f) => (f - thresholdGroups[k].startHz).abs() < 0.01);
      final e = bands.indexWhere((f) => (f - thresholdGroups[k].endHz).abs() < 0.01);
      startIndices.add(s != -1 ? s : 0);
      endIndices.add(e != -1 ? e : bands.length - 1);
    }

    final k = groupIndex;
    final minEnd = startIndices[k];
    final maxEnd = bands.length - 1 - (thresholdGroups.length - 1 - k);
    final clampedEnd = targetEndIdx.clamp(minEnd, maxEnd);
    endIndices[k] = clampedEnd;

    // Cascade shift to subsequent groups so each has at least 1 band and start strictly = prev end + 1
    for (int j = k + 1; j < thresholdGroups.length; j++) {
      startIndices[j] = endIndices[j - 1] + 1;
      if (endIndices[j] < startIndices[j]) {
        final subMax = bands.length - 1 - (thresholdGroups.length - 1 - j);
        endIndices[j] = startIndices[j].clamp(startIndices[j], subMax);
      }
    }
    // Very last group always ends at the end of available spectrum
    endIndices.last = bands.length - 1;

    // Build new continuous groups
    final newGroups = <TonalBandGroup>[];
    for (int j = 0; j < thresholdGroups.length; j++) {
      final subBands = bands.sublist(startIndices[j], endIndices[j] + 1);
      newGroups.add(TonalBandGroup(
        id: 'range_${j + 1}',
        label: 'Frequency Range ${j + 1} (${TonalFrequencies.formatHz(subBands.first)}–${TonalFrequencies.formatHz(subBands.last)})',
        nominalBandsHz: subBands,
        thresholdDb: thresholdGroups[j].thresholdDb,
      ));
    }

    return copyWith(
      thresholdGroups: newGroups,
      isCustomized: true,
    );
  }

  /// Adds a new frequency group by splitting the largest group (or splitGroupIndex).
  TonalMethodConfig withAddedGroup([int? splitGroupIndex]) {
    final bands = availableBandsForMethod;
    if (thresholdGroups.length >= bands.length) return this;

    int targetIdx = splitGroupIndex ?? -1;
    if (targetIdx < 0 || targetIdx >= thresholdGroups.length || thresholdGroups[targetIdx].nominalBandsHz.length < 2) {
      int maxLen = 0;
      targetIdx = -1;
      for (int i = 0; i < thresholdGroups.length; i++) {
        if (thresholdGroups[i].nominalBandsHz.length > maxLen) {
          maxLen = thresholdGroups[i].nominalBandsHz.length;
          targetIdx = i;
        }
      }
    }

    if (targetIdx == -1 || thresholdGroups[targetIdx].nominalBandsHz.length < 2) return this;

    final targetGroup = thresholdGroups[targetIdx];
    final grpBands = targetGroup.nominalBandsHz;
    final mid = grpBands.length ~/ 2;

    final firstHalf = grpBands.sublist(0, mid);
    final secondHalf = grpBands.sublist(mid);

    final newGroups = <TonalBandGroup>[];
    for (int i = 0; i < thresholdGroups.length; i++) {
      if (i == targetIdx) {
        newGroups.add(TonalBandGroup(
          id: 'range_${newGroups.length + 1}',
          label: 'Frequency Range ${newGroups.length + 1} (${TonalFrequencies.formatHz(firstHalf.first)}–${TonalFrequencies.formatHz(firstHalf.last)})',
          nominalBandsHz: firstHalf,
          thresholdDb: targetGroup.thresholdDb,
        ));
        newGroups.add(TonalBandGroup(
          id: 'range_${newGroups.length + 1}',
          label: 'Frequency Range ${newGroups.length + 1} (${TonalFrequencies.formatHz(secondHalf.first)}–${TonalFrequencies.formatHz(secondHalf.last)})',
          nominalBandsHz: secondHalf,
          thresholdDb: targetGroup.thresholdDb,
        ));
      } else {
        newGroups.add(thresholdGroups[i]);
      }
    }

    final relabeled = <TonalBandGroup>[];
    for (int i = 0; i < newGroups.length; i++) {
      final g = newGroups[i];
      relabeled.add(TonalBandGroup(
        id: 'range_${i + 1}',
        label: 'Frequency Range ${i + 1} (${TonalFrequencies.formatHz(g.startHz)}–${TonalFrequencies.formatHz(g.endHz)})',
        nominalBandsHz: g.nominalBandsHz,
        thresholdDb: g.thresholdDb,
      ));
    }

    return copyWith(
      thresholdGroups: relabeled,
      isCustomized: true,
    );
  }

  /// Removes a frequency group and merges its bands with adjacent group so there are never holes.
  TonalMethodConfig withRemovedGroup(int groupIndex) {
    if (thresholdGroups.length <= 1) return this;
    if (groupIndex < 0 || groupIndex >= thresholdGroups.length) return this;

    final newGroups = <TonalBandGroup>[];
    if (groupIndex > 0) {
      for (int i = 0; i < thresholdGroups.length; i++) {
        if (i == groupIndex - 1) {
          final mergedBands = [
            ...thresholdGroups[i].nominalBandsHz,
            ...thresholdGroups[groupIndex].nominalBandsHz,
          ];
          newGroups.add(TonalBandGroup(
            id: thresholdGroups[i].id,
            label: thresholdGroups[i].label,
            nominalBandsHz: mergedBands,
            thresholdDb: thresholdGroups[i].thresholdDb,
          ));
        } else if (i == groupIndex) {
          continue;
        } else {
          newGroups.add(thresholdGroups[i]);
        }
      }
    } else {
      final mergedBands = [
        ...thresholdGroups[0].nominalBandsHz,
        ...thresholdGroups[1].nominalBandsHz,
      ];
      newGroups.add(TonalBandGroup(
        id: thresholdGroups[1].id,
        label: thresholdGroups[1].label,
        nominalBandsHz: mergedBands,
        thresholdDb: thresholdGroups[1].thresholdDb,
      ));
      for (int i = 2; i < thresholdGroups.length; i++) {
        newGroups.add(thresholdGroups[i]);
      }
    }

    final relabeled = <TonalBandGroup>[];
    for (int i = 0; i < newGroups.length; i++) {
      final g = newGroups[i];
      relabeled.add(TonalBandGroup(
        id: 'range_${i + 1}',
        label: 'Frequency Range ${i + 1} (${TonalFrequencies.formatHz(g.startHz)}–${TonalFrequencies.formatHz(g.endHz)})',
        nominalBandsHz: g.nominalBandsHz,
        thresholdDb: g.thresholdDb,
      ));
    }

    return copyWith(
      thresholdGroups: relabeled,
      isCustomized: true,
    );
  }

  /// Updates threshold (dB) of a specific group.
  TonalMethodConfig withUpdatedGroupThreshold(int groupIndex, double newThresholdDb) {
    if (groupIndex < 0 || groupIndex >= thresholdGroups.length) return this;
    final clamped = newThresholdDb.clamp(0.0, 50.0);
    final newGroups = List<TonalBandGroup>.from(thresholdGroups);
    newGroups[groupIndex] = newGroups[groupIndex].copyWith(thresholdDb: clamped);
    return copyWith(
      thresholdGroups: newGroups,
      isCustomized: true,
    );
  }

  Map<String, dynamic> toJson() => {
    'methodId': methodId.name,
    'profileId': profileId.name,
    'profileLabel': profileLabel,
    'isCustomized': isCustomized,
    'weighting': weighting,
    'allowWeightZ': allowWeightZ,
    'allowWeightC': allowWeightC,
    'allowWeightA': allowWeightA,
    'neighborPolicy': neighborPolicy.toJson(),
    'thresholdGroups': thresholdGroups.map((g) => g.toJson()).toList(),
    'allowEndpointSingleNeighbor': allowEndpointSingleNeighbor,
    'pairDifferenceMaxDb': pairDifferenceMaxDb,
    'enablePathA': enablePathA,
    'enablePathB': enablePathB,
    'includeInfrasound0p8': includeInfrasound0p8,
    'customInfrasound0p8ThresholdDb': customInfrasound0p8ThresholdDb,
  };

  factory TonalMethodConfig.fromJson(Map<String, dynamic> json) {
    final method = TonalMethodId.values.firstWhere(
      (m) => m.name == json['methodId'],
      orElse: () => TonalMethodId.ceaExtendedIso,
    );
    final profile = TonalProfileId.values.firstWhere(
      (p) => p.name == json['profileId'],
      orElse: () => TonalProfileId.ceaBalancedLf,
    );
    return TonalMethodConfig(
      methodId: method,
      profileId: profile,
      profileLabel: json['profileLabel'] as String? ?? profile.displayName,
      isCustomized: json['isCustomized'] as bool? ?? false,
      weighting: json['weighting'] as String? ?? 'Z',
      allowWeightZ: json['allowWeightZ'] as bool? ?? true,
      allowWeightC: json['allowWeightC'] as bool? ?? false,
      allowWeightA: json['allowWeightA'] as bool? ?? false,
      neighborPolicy: json['neighborPolicy'] != null
          ? TonalNeighborPolicy.fromJson(json['neighborPolicy'] as Map<String, dynamic>)
          : const TonalNeighborPolicy(interiorRequired: 2, endpointRequired: 1),
      thresholdGroups: (json['thresholdGroups'] as List?)
              ?.map((e) => TonalBandGroup.fromJson(e as Map<String, dynamic>))
              .toList() ??
          _buildMethod1Config(profile).thresholdGroups,
      allowEndpointSingleNeighbor: json['allowEndpointSingleNeighbor'] as bool? ?? true,
      pairDifferenceMaxDb: (json['pairDifferenceMaxDb'] as num?)?.toDouble() ?? 3.0,
      enablePathA: json['enablePathA'] as bool? ?? true,
      enablePathB: json['enablePathB'] as bool? ?? true,
      includeInfrasound0p8: json['includeInfrasound0p8'] as bool? ?? false,
      customInfrasound0p8ThresholdDb: (json['customInfrasound0p8ThresholdDb'] as num?)?.toDouble() ?? 25.0,
    );
  }
}

/// Candidate band assessment status
enum TonalCandidateStatus {
  detected,
  notDetected,
  notAssessable,
  excluded,
}

/// Per-candidate evidence and results.
class TonalCandidateResult {
  final double nominalHz;
  final double levelDb;
  final TonalCandidateStatus status;
  final double? thresholdDb;
  final List<double> lowerNeighborHz;
  final List<double> lowerNeighborLevels;
  final List<double> upperNeighborHz;
  final List<double> upperNeighborLevels;
  final List<double> gapsDb;
  final double? minGapDb;
  final double? marginDb;
  final String? specialRule;
  final String? reason;

  const TonalCandidateResult({
    required this.nominalHz,
    required this.levelDb,
    required this.status,
    this.thresholdDb,
    this.lowerNeighborHz = const [],
    this.lowerNeighborLevels = const [],
    this.upperNeighborHz = const [],
    this.upperNeighborLevels = const [],
    this.gapsDb = const [],
    this.minGapDb,
    this.marginDb,
    this.specialRule,
    this.reason,
  });

  bool get isDetected => status == TonalCandidateStatus.detected;

  /// Left (lower) adjacent neighbor band center frequency in Hz, if available.
  double? get leftNeighborHz => lowerNeighborHz.isNotEmpty ? lowerNeighborHz.last : null;

  /// Measured level in dB of left (lower) adjacent neighbor band.
  double? get leftNeighborLevelDb => lowerNeighborLevels.isNotEmpty ? lowerNeighborLevels.last : null;

  /// Gap in dB between candidate band and left (lower) adjacent neighbor band.
  double? get leftGapDb => leftNeighborLevelDb != null ? (levelDb - leftNeighborLevelDb!) : null;

  /// Right (upper) adjacent neighbor band center frequency in Hz, if available.
  double? get rightNeighborHz => upperNeighborHz.isNotEmpty ? upperNeighborHz.first : null;

  /// Measured level in dB of right (upper) adjacent neighbor band.
  double? get rightNeighborLevelDb => upperNeighborLevels.isNotEmpty ? upperNeighborLevels.first : null;

  /// Gap in dB between candidate band and right (upper) adjacent neighbor band.
  double? get rightGapDb => rightNeighborLevelDb != null ? (levelDb - rightNeighborLevelDb!) : null;
}

/// Feature type of a detected tone.
enum TonalFeatureType {
  singleBand,
  pairedPeak,
}

/// A detected tonal feature (either single-band or Method 3 paired-peak).
class TonalDetectionFeature {
  final TonalFeatureType featureType;
  final double primaryHz;
  final double primaryLevelDb;
  final double? supportingHz;
  final double? supportingLevelDb;
  final List<double> allInvolvedBandsHz;
  final double thresholdDb;
  final double minGapDb;
  final double marginDb; // minGapDb - thresholdDb
  final List<double> lowerNeighborHz;
  final List<double> lowerNeighborLevels;
  final List<double> upperNeighborHz;
  final List<double> upperNeighborLevels;
  final List<double> gapsDb;
  final String? specialRule;
  final List<String> warnings;

  const TonalDetectionFeature({
    required this.featureType,
    required this.primaryHz,
    required this.primaryLevelDb,
    this.supportingHz,
    this.supportingLevelDb,
    required this.allInvolvedBandsHz,
    required this.thresholdDb,
    required this.minGapDb,
    required this.marginDb,
    this.lowerNeighborHz = const [],
    this.lowerNeighborLevels = const [],
    this.upperNeighborHz = const [],
    this.upperNeighborLevels = const [],
    this.gapsDb = const [],
    this.specialRule,
    this.warnings = const [],
  });

  bool get isPairedPeak => featureType == TonalFeatureType.pairedPeak;

  /// Left (lower) adjacent neighbor band center frequency in Hz, if available.
  double? get leftNeighborHz => lowerNeighborHz.isNotEmpty ? lowerNeighborHz.last : null;

  /// Measured level in dB of left (lower) adjacent neighbor band.
  double? get leftNeighborLevelDb => lowerNeighborLevels.isNotEmpty ? lowerNeighborLevels.last : null;

  /// Gap in dB between tone band and left (lower) adjacent neighbor band.
  double? get leftGapDb => leftNeighborLevelDb != null ? (primaryLevelDb - leftNeighborLevelDb!) : null;

  /// Right (upper) adjacent neighbor band center frequency in Hz, if available.
  double? get rightNeighborHz => upperNeighborHz.isNotEmpty ? upperNeighborHz.first : null;

  /// Measured level in dB of right (upper) adjacent neighbor band.
  double? get rightNeighborLevelDb => upperNeighborLevels.isNotEmpty ? upperNeighborLevels.first : null;

  /// Gap in dB between tone band and right (upper) adjacent neighbor band.
  double? get rightGapDb => rightNeighborLevelDb != null ? (primaryLevelDb - rightNeighborLevelDb!) : null;

  String get summaryLabel {
    if (isPairedPeak && supportingHz != null) {
      return 'Paired Peak: ${TonalFrequencies.formatHz(primaryHz)} (${primaryLevelDb.toStringAsFixed(1)} dB) & ${TonalFrequencies.formatHz(supportingHz!)} (${supportingLevelDb?.toStringAsFixed(1)} dB)';
    }
    return '${TonalFrequencies.formatHz(primaryHz)}: ${primaryLevelDb.toStringAsFixed(1)} dB (margin: +${marginDb.toStringAsFixed(1)} dB)';
  }
}

/// Overall Tone Analysis Result returned synchronously on every frame.
enum TonalAnalysisStatus {
  detected,
  notDetected,
  insufficientData,
  pendingWindow,
  dataUnreliable,
  stale,
}

class TonalAnalysisResult {
  final TonalMethodId methodId;
  final TonalProfileId profileId;
  final String profileLabel;
  final TonalAnalysisStatus status;
  final List<TonalDetectionFeature> detections;
  final Set<double> detectedBandsHz; // All highlighted band centres
  final TonalDetectionFeature? primaryDetection;
  final Map<double, TonalCandidateResult> candidateResults;
  final List<String> warnings;
  final bool isPreliminaryLive;
  final DateTime timestamp;
  final String weighting;
  final int assessedCount;
  final int unassessedCount;

  const TonalAnalysisResult({
    required this.methodId,
    required this.profileId,
    required this.profileLabel,
    required this.status,
    required this.detections,
    required this.detectedBandsHz,
    this.primaryDetection,
    required this.candidateResults,
    this.warnings = const [],
    this.isPreliminaryLive = true,
    required this.timestamp,
    this.weighting = 'Z',
    required this.assessedCount,
    required this.unassessedCount,
  });

  bool get hasDetections => detections.isNotEmpty;

  /// Returns candidate result for a nominal frequency if present.
  TonalCandidateResult? getResultForBand(double hz) {
    for (final entry in candidateResults.entries) {
      if ((entry.key - hz).abs() < 0.01) return entry.value;
    }
    return null;
  }
}
