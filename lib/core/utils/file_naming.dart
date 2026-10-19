/// Utility service for generating standardized, informative file names
/// with strict timestamp formatting matching `yyyy-MM-dd_HHhMMsSS`.
class FileNamingService {
  /// Formats a [DateTime] into `yyyy-MM-dd_HHhMMsSS`
  /// e.g. 2026-09-20 01:07:54 -> `2026-09-20_01h07s54`
  static String formatTimestamp(DateTime dt) {
    final yyyy = dt.year.toString().padLeft(4, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');

    return '$yyyy-$mm-${dd}_${hh}h${min}s$ss';
  }

  /// Sanitizes text for safe cross-platform file naming (Windows, macOS, Linux).
  /// Removes or replaces characters: `\ / : * ? " < > |` and spaces.
  static String sanitize(String? text, {String fallback = ''}) {
    if (text == null || text.trim().isEmpty) return fallback;
    final clean = text
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    return clean.isEmpty ? fallback : clean;
  }

  /// Generates a complete informative file name with metadata and timestamp.
  ///
  /// Example:
  /// `HBKG_Session_CityNoise_NorthGate_2026-09-20_01h07s54.csv`
  /// `HBKG_Display_CityNoise_NorthGate_2026-09-20_01h07s54.png`
  /// `HBKG_Video_CityNoise_NorthGate_2026-09-20_01h07s54.mp4`
  static String generateFileName({
    String prefix = 'HBKG',
    required String type, // e.g., 'Session', 'Display', 'Video', 'Audio', 'Report'
    String? project,
    String? location,
    String? operator,
    String? extraTag,
    required String extension, // e.g. 'csv', 'json', 'png', 'mp4'
    DateTime? timestamp,
  }) {
    final parts = <String>[];

    // 1. Informative Prefix & Type
    final cleanPrefix = sanitize(prefix, fallback: 'HBKG');
    if (cleanPrefix.isNotEmpty) parts.add(cleanPrefix);

    final cleanType = sanitize(type);
    if (cleanType.isNotEmpty) parts.add(cleanType);

    // 2. Project Name token
    if (project != null && project.trim().isNotEmpty) {
      final cleanProject = sanitize(project);
      if (cleanProject.isNotEmpty) parts.add(cleanProject);
    }

    // 3. Location / Site token
    if (location != null && location.trim().isNotEmpty) {
      final cleanLoc = sanitize(location);
      if (cleanLoc.isNotEmpty) parts.add(cleanLoc);
    }

    // 4. Operator / Extra token if specified
    if (extraTag != null && extraTag.trim().isNotEmpty) {
      final cleanTag = sanitize(extraTag);
      if (cleanTag.isNotEmpty) parts.add(cleanTag);
    }

    // 5. Strict Timestamp format: yyyy-MM-dd_HHhMMsSS
    final tsString = formatTimestamp(timestamp ?? DateTime.now());
    parts.add(tsString);

    final cleanExt = extension.replaceAll('.', '').toLowerCase();
    return '${parts.join('_')}.$cleanExt';
  }

  /// Live preview generator for UI configuration settings
  static String previewFileName({
    String prefix = 'HBKG',
    String type = 'Session',
    String project = 'CityNoise',
    String location = 'Site1',
    String extension = 'csv',
  }) {
    return generateFileName(
      prefix: prefix,
      type: type,
      project: project,
      location: location,
      extension: extension,
      timestamp: DateTime(2026, 9, 20, 1, 7, 54),
    );
  }
}
