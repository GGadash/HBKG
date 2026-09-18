class AppConstants {
  // Exact branding per Section 1 of specification
  static const String appName = 'HBKG';
  static const String appFullName =
      'HBKG - SLM Remote Desktop Studio for Open API of HBK 2255 & B&K 2245, by Gadash';
  static const String appAuthor = 'Gadash (Akila DJ)';
  static const String appVersion = '1.5.0';

  // Artistic/Visual brand variants
  static const String brandVisualHbkg = 'HBK-G';
  static const String brandVisualLegacy = 'H-B&K-G';

  // Target Instruments
  static const String primaryInstrument = 'HBK 2255';
  static const String compatibilityInstrument = 'B&K 2245';

  // Default network hints (strictly fallback/hints, never hardcoded)
  static const String defaultHintIp = '192.168.137.178';
  static const int defaultHttpPort = 80;

  // Session and Table Limits
  static const int maxVisibleTableRows = 999;
  static const Duration liveUpdateInterval = Duration(milliseconds: 100);
}

enum SafetyLevel {
  /// Level 1: Read-only, inspection, polling, safe queries.
  level1ReadOnly,

  /// Level 2: Reversible/safe write (e.g. Start/Pause measurement, marker).
  /// Single confirmation or quick action.
  level2SafeWrite,

  /// Level 3: Consequential or disruptive changes (e.g. settings change, reset, file download/overwrite).
  /// Double confirmation required.
  level3Consequential,

  /// Level 4: Dangerous, system-level, calibration, or irreversible actions (factory reset, firmware, mass delete).
  /// Blocked remotely or triple-confirmed with explicit redirection to physical SLM.
  level4CriticalBlocked,
}

enum DemoProfile {
  smooth,
  realistic,
  eventBased,
}

enum ThemeSelection {
  hbkgStyle,
  colorful,
  blue,
  red,
  green,
}
