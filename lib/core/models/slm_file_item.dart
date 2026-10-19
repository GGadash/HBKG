/// Representation of a file or directory located on the physical SLM internal memory.
class SlmFileItem {
  final String name;
  final String path;
  final int sizeBytes;
  final DateTime modifiedDate;
  final String fileType;
  final bool isDirectory;

  final String? dateGroup;
  final String? durationString;
  final String? measurementIndex;

  const SlmFileItem({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.modifiedDate,
    required this.fileType,
    this.isDirectory = false,
    this.dateGroup,
    this.durationString,
    this.measurementIndex,
  });

  /// Formats byte count into human-readable format (e.g. 4.2 MB)
  String get formattedSize {
    if (isDirectory) return '--';
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    if (sizeBytes < 1024 * 1024 * 1024) return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(sizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// Formatted date string (e.g. 2026-09-18 14:30)
  String get formattedDate {
    final y = modifiedDate.year.toString().padLeft(4, '0');
    final m = modifiedDate.month.toString().padLeft(2, '0');
    final d = modifiedDate.day.toString().padLeft(2, '0');
    final hh = modifiedDate.hour.toString().padLeft(2, '0');
    final mm = modifiedDate.minute.toString().padLeft(2, '0');
    final ss = modifiedDate.second.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm:$ss';
  }

  /// Parses Web-XI SLM Data hierarchy:
  /// dateStr: e.g. "2026_09_21"
  /// measurementDir: e.g. "2026_09_21_01_04_54$00_00_53$04$0"
  /// fileName: e.g. "2026_09_21_01_04_54.total.bkc"
  /// sizeBytes: file byte count
  factory SlmFileItem.fromMeasurement({
    required String dateStr,
    required String measurementDir,
    required String fileName,
    required int sizeBytes,
  }) {
    // Parse measurement dir: <timestamp>$<duration>$<idx>$<status>
    final parts = measurementDir.split(r'$');
    DateTime modDate = DateTime.now();
    String dur = '00:00:00';
    String idx = '01';

    if (parts.isNotEmpty) {
      final ts = parts[0].replaceAll('_', '');
      if (ts.length >= 14) {
        final yr = int.tryParse(ts.substring(0, 4)) ?? 2026;
        final mo = int.tryParse(ts.substring(4, 6)) ?? 1;
        final da = int.tryParse(ts.substring(6, 8)) ?? 1;
        final hr = int.tryParse(ts.substring(8, 10)) ?? 0;
        final mi = int.tryParse(ts.substring(10, 12)) ?? 0;
        final se = int.tryParse(ts.substring(12, 14)) ?? 0;
        modDate = DateTime(yr, mo, da, hr, mi, se);
      }
    }

    if (parts.length > 1) {
      dur = parts[1].replaceAll('_', ':');
    }
    if (parts.length > 2) {
      idx = parts[2];
    }

    String type = 'Measurement Project (.bkz)';
    if (fileName.endsWith('.total.bkc')) {
      type = 'Total Acoustic Results (.total.bkc)';
    } else if (fileName.endsWith('.bkc')) {
      type = 'Logged Profile Data (.bkc)';
    } else if (fileName.endsWith('.wav')) {
      type = 'Audio Recording (.wav)';
    } else if (fileName.endsWith('.xml') || fileName.endsWith('.json')) {
      type = 'Setup / Configuration';
    }

    final formattedDateGroup = dateStr.replaceAll('_', '-');
    final relativePath = '/WebXi/Applications/SLM/Data/$dateStr/$measurementDir/$fileName';

    return SlmFileItem(
      name: fileName,
      path: relativePath,
      sizeBytes: sizeBytes,
      modifiedDate: modDate,
      fileType: type,
      isDirectory: false,
      dateGroup: formattedDateGroup,
      durationString: dur,
      measurementIndex: idx,
    );
  }

  /// Parses Web-XI JSON file entry or directory entry
  factory SlmFileItem.fromJson(Map<String, dynamic> json) {
    final name = json['Name']?.toString() ?? json['name']?.toString() ?? 'Unnamed';
    final path = json['Path']?.toString() ?? json['path']?.toString() ?? '/$name';
    final size = (json['Size'] ?? json['size'] ?? json['Length'] ?? 0) as num;
    final isDir = (json['Type'] == 'Directory' || json['isDirectory'] == true || json['IsDirectory'] == true);

    DateTime modDate = DateTime.now();
    final dateRaw = json['Modified'] ?? json['date'] ?? json['LastModified'];
    if (dateRaw != null) {
      if (dateRaw is num) {
        modDate = DateTime.fromMillisecondsSinceEpoch((dateRaw * 1000).toInt());
      } else {
        modDate = DateTime.tryParse(dateRaw.toString()) ?? DateTime.now();
      }
    }

    String type = 'Measurement Project (.bkz)';
    if (name.endsWith('.total.bkc')) {
      type = 'Total Acoustic Results (.total.bkc)';
    } else if (name.endsWith('.bkc')) {
      type = 'Logged Profile Data (.bkc)';
    } else if (name.endsWith('.wav')) {
      type = 'Lossless Audio (.wav)';
    } else if (name.endsWith('.xml') || name.endsWith('.json')) {
      type = 'Setup / Configuration';
    } else if (name.endsWith('.log') || name.endsWith('.txt')) {
      type = 'Diagnostic Log';
    } else if (isDir) {
      type = 'Project Directory';
    }

    return SlmFileItem(
      name: name,
      path: path,
      sizeBytes: size.toInt(),
      modifiedDate: modDate,
      fileType: type,
      isDirectory: isDir,
    );
  }
}
