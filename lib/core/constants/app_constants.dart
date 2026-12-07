class AppConstants {
  // Exact branding per Section 1 of specification
  static const String appName = 'HBKG';
  static const String appFullName =
      'HBKG - SLM Remote Desktop Studio for Open API of HBK 2255 & B&K 2245, by Gadash';
  static const String appAuthor = 'Gadash (Akila DJ)';
  static const String appVersion = '2.0.0';

  // Artistic/Visual brand variants
  static const String brandVisualHbkg = 'HBK-G';
  static const String brandVisualLegacy = 'H-B&K-G';

  // Target Instruments
  static const String primaryInstrument = 'HBK 2255';
  static const String compatibilityInstrument = 'B&K 2245';
  static const String defaultInstrumentLabel = 'HBK 2255 / B&K 2245';

  // Sponsor & Support Links
  static const String developerGithub = 'https://github.com/GGadash/';
  static const String sponsorUrlMain = 'https://ko-fi.com/gadash';
  static const String sponsorUrlProject = 'https://ko-fi.com/s/06caf1c2f0';

  // Default network hints (strictly fallback/hints, never hardcoded)
  static const String defaultHintIp = '192.168.137.214';
  static const String defaultApModeIp = '192.168.1.1';
  static const String defaultUsbIp = '192.168.137.178';
  static const int defaultHttpPort = 80;

  // Session and Table Limits
  static const int maxVisibleTableRows = 999;
  static const Duration liveUpdateInterval = Duration(milliseconds: 100);

  // Responsive Breakpoints (Material Design 3)
  static const double mobileBreakpoint = 600.0;
  static const double tabletBreakpoint = 840.0;
  static const double desktopBreakpoint = 950.0;
}

enum SafetyLevel {
  /// Level 1: Read-only, inspection, polling, safe queries.
  level1ReadOnly,

  /// Level 2: Reversible/safe write (e.g. Start/Pause measurement, marker).
  level2SafeWrite,

  /// Level 3: Consequential changes (e.g. settings change, file download).
  level3Consequential,
}

enum DemoProfile {
  /// Audio Playback Simulation: stream synthesized spectrum modeled after pre-recorded audio files
  audioPlayback,

  /// First & Default: Event-based / Transient impulsive setting
  eventBased,

  /// Second: Realistic environmental profile with organic micro-randomness
  realistic,

  /// Synthesized Noise Profiles:
  brownNoise,
  greyNoise,
  pinkNoise,
  blueNoise,
  whiteNoise,

  /// Legacy alias for smooth pink noise
  smooth,
}

enum FrequencyMode {
  /// 1 Hz to 20 kHz (44 bands)
  infraSound,

  /// 6.3 Hz to 20 kHz (36 bands) - Default
  extended,

  /// 12.5 Hz to 20 kHz (33 bands)
  normal,
}

enum ThemeSelection {
  hbkgStyle,
  colorful,
  blue,
  red,
  green,
}
