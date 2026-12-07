import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import '../app_state.dart';
import '../models/time_history_models.dart';
import '../utils/storage_service.dart';
import 'html_report_service.dart';

/// Metadata item representing a saved time history session in history-saved/
class SavedTimeHistoryLogItem {
  final String fileName;
  final String filePath;
  final String? csvCompanionPath;
  final String? plotImagePath;
  final String? htmlCompanionPath;
  final DateTime sessionDate;
  final String measurementName;
  final int pointCount;
  final double durationSeconds;
  final double laeqAvg;
  final double lafmax;
  final double lcpeak;
  final String intervalLabel;
  final int fileSizeBytes;

  const SavedTimeHistoryLogItem({
    required this.fileName,
    required this.filePath,
    this.csvCompanionPath,
    this.plotImagePath,
    this.htmlCompanionPath,
    required this.sessionDate,
    required this.measurementName,
    required this.pointCount,
    required this.durationSeconds,
    required this.laeqAvg,
    required this.lafmax,
    required this.lcpeak,
    required this.intervalLabel,
    required this.fileSizeBytes,
  });
}

/// Service managing saving, loading, listing, deleting, and snapshotting
/// Time History sessions inside `<defaultWorkingFolder>/history-saved/`.
class TimeHistoryService {
  static const String subFolder = 'history-saved';

  /// Resolves the absolute Directory for `<defaultWorkingFolder>/history-saved/`
  static Future<Directory> getHistorySavedDirectory(AppState appState) async {
    String basePath = appState.defaultWorkingFolder;
    if (basePath.isEmpty) {
      basePath = await StorageService.getInitialDefaultFolder();
      appState.setDefaultWorkingFolder(basePath);
    }
    final dir = Directory('$basePath${Platform.pathSeparator}$subFolder');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Generates clean B&K timestamped base name e.g. "2026_11_14_02_20_00_history_log_2255-100868_01"
  static String generateBaseFileName({
    required DateTime timestamp,
    required String measurementDisplayName,
  }) {
    final y = timestamp.year.toString().padLeft(4, '0');
    final m = timestamp.month.toString().padLeft(2, '0');
    final d = timestamp.day.toString().padLeft(2, '0');
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');

    // Clean display name for filename (strip invalid chars, spaces to underscores)
    String cleanName = measurementDisplayName
        .replaceAll(RegExp(r'[^\w\s\-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    if (cleanName.isEmpty) cleanName = 'Session';

    return '${y}_${m}_${d}_${hh}_${mm}_${ss}_history_log_$cleanName';
  }

  /// Saves the active in-memory time history session as JSON
  static Future<File?> saveSessionJson({
    BuildContext? context,
    required AppState appState,
    required List<TimeHistoryPoint> points,
    required String measurementDisplayName,
    required LoggingTimeInterval interval,
    required HistoryViewportSpan span,
    required HistoryDbScaleMode dbScale,
    String? customBaseName,
    bool showNotification = true,
  }) async {
    if (points.isEmpty) return null;

    final startPoint = points.first;
    final endPoint = points.last;
    final duration = endPoint.elapsedSeconds - startPoint.elapsedSeconds;
    final now = DateTime.now();

    final baseName = customBaseName ??
        generateBaseFileName(
          timestamp: startPoint.deviceTimestamp,
          measurementDisplayName: measurementDisplayName,
        );
    final fileName = '$baseName.json';

    // Summary statistics
    double sumEnergy = 0.0;
    int energyCount = 0;
    double maxLaf = -999.0;
    double minLaf = 999.0;
    double maxLcpeak = -999.0;

    for (final p in points) {
      if (p.laeqShort > 0) {
        sumEnergy += pow(10, p.laeqShort / 10.0);
        energyCount++;
      }
      if (p.laf > maxLaf) maxLaf = p.laf;
      if (p.laf > 0 && p.laf < minLaf) minLaf = p.laf;
      if (p.lcpeak > maxLcpeak) maxLcpeak = p.lcpeak;
    }
    final avgLaeq = energyCount > 0 ? 10 * (log(sumEnergy / energyCount) / ln10) : 0.0;

    final Map<String, dynamic> sessionDoc = {
      'app': 'HBKG Acoustic Studio',
      'version': '1.0.0',
      'exportTimestamp': now.toIso8601String(),
      'sessionStartDeviceTime': startPoint.deviceTimestamp.toIso8601String(),
      'sessionStartSlmTime': startPoint.slmTimestamp?.toIso8601String(),
      'measurementDisplayName': measurementDisplayName,
      'durationSeconds': duration,
      'pointCount': points.length,
      'interval': {
        'name': interval.name,
        'label': interval.label,
        'seconds': interval.seconds,
      },
      'settings': {
        'viewportSpan': span.label,
        'dbScaleMode': dbScale.label,
      },
      'summary': {
        'laeqAvg': double.parse(avgLaeq.toStringAsFixed(1)),
        'lafmax': maxLaf > -900 ? double.parse(maxLaf.toStringAsFixed(1)) : 0.0,
        'lafmin': minLaf < 900 ? double.parse(minLaf.toStringAsFixed(1)) : 0.0,
        'lcpeak': maxLcpeak > -900 ? double.parse(maxLcpeak.toStringAsFixed(1)) : 0.0,
      },
      'data': points.map((p) => p.toJson()).toList(),
    };

    final jsonStr = const JsonEncoder.withIndent('  ').convert(sessionDoc);
    final bytes = utf8.encode(jsonStr);

    final dir = await getHistorySavedDirectory(appState);
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);

    if (showNotification && context != null && context.mounted) {
      StorageService.showSaveSuccessNotification(
        context,
        file.path,
        dir.path,
        'Log Data Saved (JSON)',
      );
    }
    return file;
  }

  /// Saves the active in-memory time history session as CSV
  static Future<File?> saveSessionCsv({
    BuildContext? context,
    required AppState appState,
    required List<TimeHistoryPoint> points,
    required String measurementDisplayName,
    required LoggingTimeInterval interval,
    String? customBaseName,
    bool showNotification = true,
  }) async {
    if (points.isEmpty) return null;

    final startPoint = points.first;
    final baseName = customBaseName ??
        generateBaseFileName(
          timestamp: startPoint.deviceTimestamp,
          measurementDisplayName: measurementDisplayName,
        );
    final fileName = '$baseName.csv';

    final buffer = StringBuffer();
    // Header comments conforming to B&K Studio CSV conventions
    buffer.writeln('# HBKG Acoustic Studio - Time History Profile Data');
    buffer.writeln('# Measurement: $measurementDisplayName');
    buffer.writeln('# Log Interval: ${interval.label}');
    buffer.writeln('# Export Date: ${DateTime.now().toIso8601String()}');
    buffer.writeln('# Total Samples: ${points.length}');
    buffer.writeln('#');
    buffer.writeln('# --- Total Measurement Statistics ---');
    buffer.writeln('# Scope,LAeq,LCeq,LZeq,LAFmax,LCFmax,LZFmax,LCpeak');

    // Hardware SLM Totals (empty values if measurement inactive / unavailable)
    final bool isSlmActive = appState.isMeasuring || appState.isPaused || appState.isResultMeasured;
    final live = appState.liveData;
    String fmtVal(double? v) => (v != null && v > 0 && v > -300) ? v.toStringAsFixed(1) : '';

    final slmLaeq = isSlmActive ? fmtVal(live?.laeq) : '';
    final slmLceq = isSlmActive ? fmtVal(live?.lceq) : '';
    final slmLzeq = isSlmActive ? fmtVal(live?.lzeq) : '';
    final slmLafmax = isSlmActive ? fmtVal(live?.lafmax) : '';
    final slmLcfmax = isSlmActive ? fmtVal(live?.lcfmax) : '';
    final slmLzfmax = isSlmActive ? fmtVal(live?.lzfmax) : '';
    final slmLcpeak = isSlmActive ? fmtVal(live?.lcpeakMeas) : '';
    buffer.writeln('# Total (SLM),$slmLaeq,$slmLceq,$slmLzeq,$slmLafmax,$slmLcfmax,$slmLzfmax,$slmLcpeak');

    // App Calculated Cumulative Totals
    final calcBuf = appState.timeHistoryBuffer;
    final calcLaeq = fmtVal(calcBuf.calculatedCumulativeLaeq);
    final calcLceq = fmtVal(calcBuf.calculatedCumulativeLceq);
    final calcLzeq = fmtVal(calcBuf.calculatedCumulativeLzeq);
    final calcLafmax = fmtVal(calcBuf.calculatedLafMax);
    final calcLcfmax = fmtVal(calcBuf.calculatedLcfMax);
    final calcLzfmax = fmtVal(calcBuf.calculatedLzfMax);
    final calcLcpeak = fmtVal(calcBuf.calculatedLcpeak);
    buffer.writeln('# Total (Calc),$calcLaeq,$calcLceq,$calcLzeq,$calcLafmax,$calcLcfmax,$calcLzfmax,$calcLcpeak');

    // Acoustic Event Markers metadata
    final markers = appState.markerEngine.markers;
    if (markers.isNotEmpty) {
      buffer.writeln('#');
      buffer.writeln('# --- Acoustic Event Markers ---');
      buffer.writeln('# Marker,Label,Offset_s,Duration_s,Start_Local,End_Local');
      for (final m in markers) {
        final offset = m.measurementStartOffsetSeconds ?? 0.0;
        final dur = m.duration.inMilliseconds / 1000.0;
        final startLocal = startPoint.deviceTimestamp.add(Duration(milliseconds: (offset * 1000).toInt()));
        final endLocal = startLocal.add(m.duration);
        final label = m.label.isNotEmpty ? m.label : m.category.defaultLabel;
        buffer.writeln('# ${m.category.shortCode},$label,${offset.toStringAsFixed(3)},${dur.toStringAsFixed(3)},$startLocal,$endLocal');
      }
    }

    // Field Survey Annotations & Observations metadata
    final annotations = appState.allSessionAnnotations.isNotEmpty ? appState.allSessionAnnotations : appState.annotations;
    if (annotations.isNotEmpty) {
      buffer.writeln('#');
      buffer.writeln('# --- Field Survey Annotations & Notes ---');
      buffer.writeln('# Index,Type,Offset_s,Timestamp_Local,Timestamp_UTC,Latitude,Longitude,Content');
      for (final a in annotations) {
        final offset = a.elapsedSeconds != null ? a.elapsedSeconds!.toStringAsFixed(3) : '';
        final localTs = a.deviceTimestamp.toIso8601String();
        final utcTs = a.utcTimestamp.toIso8601String();
        final lat = a.latitude?.toStringAsFixed(6) ?? '';
        final lon = a.longitude?.toStringAsFixed(6) ?? '';
        final cleanContent = a.text.replaceAll('"', '""').replaceAll('\n', ' ');
        buffer.writeln('# ${a.index},${a.type.label},$offset,$localTs,$utcTs,$lat,$lon,"$cleanContent"');
      }
    }

    buffer.writeln('#');
    buffer.writeln(
      'Index,Elapsed_s,Device_Time,SLM_Time,LAF,LAS,LAI,LCF,LCS,LCI,LZF,LZS,LZI,LCpeak,LZpeak,Total_SLM_LAeq,Total_Calc_LAeq,Pause_Break,Active_Markers',
    );

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      String activeMarkersStr = '';
      if (markers.isNotEmpty) {
        final activeList = <String>[];
        for (final m in markers) {
          final mStart = m.measurementStartOffsetSeconds ?? 0.0;
          final mEnd = m.measurementEndOffsetSeconds ?? (mStart + (m.duration.inMilliseconds / 1000.0));
          if (p.elapsedSeconds >= mStart && p.elapsedSeconds <= mEnd) {
            activeList.add(m.category.shortCode);
          }
        }
        if (activeList.isNotEmpty) {
          activeMarkersStr = activeList.join(';');
        }
      }

      buffer.writeln(
        '$i,'
        '${p.elapsedSeconds.toStringAsFixed(3)},'
        '${p.deviceTimestamp.toIso8601String()},'
        '${p.slmTimestamp?.toIso8601String() ?? ""},'
        '${fmtVal(p.laf)},'
        '${fmtVal(p.las)},'
        '${fmtVal(p.lai)},'
        '${fmtVal(p.lcf)},'
        '${fmtVal(p.lcs)},'
        '${fmtVal(p.lci)},'
        '${fmtVal(p.lzf)},'
        '${fmtVal(p.lzs)},'
        '${fmtVal(p.lzi)},'
        '${fmtVal(p.lcpeak)},'
        '${fmtVal(p.lzpeak)},'
        '${p.cumulativeLaeq != null && p.cumulativeLaeq! > 0 ? p.cumulativeLaeq!.toStringAsFixed(1) : ""},'
        '$calcLaeq,'
        '${p.isPauseBreak ? 1 : 0},'
        '$activeMarkersStr',
      );
    }

    final bytes = utf8.encode(buffer.toString());
    final dir = await getHistorySavedDirectory(appState);
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);

    if (showNotification && context != null && context.mounted) {
      StorageService.showSaveSuccessNotification(
        context,
        file.path,
        dir.path,
        'Log Data Exported (CSV)',
      );
    }
    return file;
  }

  /// Saves the interactive HTML report of the time history plot and markers
  static Future<File?> saveSessionHtml({
    BuildContext? context,
    required AppState appState,
    required List<TimeHistoryPoint> points,
    required String measurementDisplayName,
    required LoggingTimeInterval interval,
    String? customBaseName,
    bool? exportMediaFiles,
    bool showNotification = true,
  }) async {
    if (points.isEmpty) return null;

    final startPoint = points.first;
    final baseName = customBaseName ??
        generateBaseFileName(
          timestamp: startPoint.deviceTimestamp,
          measurementDisplayName: measurementDisplayName,
        );
    final fileName = '$baseName.history_report.html';

    final dir = await getHistorySavedDirectory(appState);
    final bool shouldExportMedia = exportMediaFiles ?? appState.exportMediaWithHtmlReport;
    final mediaSubfolderName = '${baseName}_media';

    if (shouldExportMedia) {
      final mediaDir = Directory('${dir.path}${Platform.pathSeparator}$mediaSubfolderName');
      final annotationsWithMedia = appState.allSessionAnnotations.where((a) => a.mediaFilePath != null);
      if (annotationsWithMedia.isNotEmpty) {
        if (!mediaDir.existsSync()) {
          mediaDir.createSync(recursive: true);
        }
        for (final a in annotationsWithMedia) {
          try {
            final src = File(a.mediaFilePath!);
            if (src.existsSync()) {
              final destPath = '${mediaDir.path}${Platform.pathSeparator}${p.basename(a.mediaFilePath!)}';
              await src.copy(destPath);
            }
          } catch (e) {
            debugPrint('Failed to copy media file for report: $e');
          }
        }
      }
    }

    final htmlContent = HtmlReportService.generateTimeHistoryPlotHtmlReport(
      appState: appState,
      points: points,
      measurementDisplayName: measurementDisplayName,
      interval: interval,
      exportMediaFiles: shouldExportMedia,
      mediaSubfolderName: mediaSubfolderName,
    );

    final bytes = utf8.encode(htmlContent);
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);

    if (showNotification && context != null && context.mounted) {
      StorageService.showSaveSuccessNotification(
        context,
        file.path,
        dir.path,
        'Interactive HTML Report Saved',
      );
    }
    return file;
  }

  /// Saves a high-resolution PNG snapshot of the plot area
  static Future<File?> saveChartImage({
    BuildContext? context,
    required AppState appState,
    required Uint8List pngBytes,
    required String measurementDisplayName,
    String? customBaseName,
    bool showNotification = true,
  }) async {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');

    String cleanName = measurementDisplayName
        .replaceAll(RegExp(r'[^\w\s\-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    if (cleanName.isEmpty) cleanName = 'Plot';

    final base = customBaseName ?? '${y}_${m}_${d}_${hh}_${mm}_${ss}_history_plot_$cleanName';
    final fileName = '$base.png';

    final dir = await getHistorySavedDirectory(appState);
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(pngBytes, flush: true);

    if (showNotification && context != null && context.mounted) {
      StorageService.showSaveSuccessNotification(
        context,
        file.path,
        dir.path,
        'Plot Image Saved (PNG)',
      );
    }
    return file;
  }

  /// Scans `<defaultWorkingFolder>/history-saved/` and returns list of saved sessions
  static Future<List<SavedTimeHistoryLogItem>> listSavedLogs(AppState appState) async {
    try {
      final dir = await getHistorySavedDirectory(appState);
      if (!await dir.exists()) return [];

      final files = await dir.list().toList();
      final items = <SavedTimeHistoryLogItem>[];

      for (final entity in files) {
        if (entity is File && entity.path.toLowerCase().endsWith('.json')) {
          try {
            final content = await entity.readAsString();
            final doc = jsonDecode(content);
            if (doc is Map<String, dynamic> && doc['data'] is List) {
              final rawDate = doc['sessionStartDeviceTime']?.toString() ??
                  doc['exportTimestamp']?.toString() ??
                  '';
              final sessionDate = DateTime.tryParse(rawDate) ?? (await entity.lastModified());
              final measName = doc['measurementDisplayName']?.toString() ?? 'SLM Log Session';
              final pointList = doc['data'] as List;
              final duration = (doc['durationSeconds'] as num?)?.toDouble() ?? 0.0;
              final summary = doc['summary'] as Map<String, dynamic>?;
              final intervalMap = doc['interval'] as Map<String, dynamic>?;

              final baseWithoutExt = entity.path.substring(0, entity.path.length - 5);
              final csvPath = '$baseWithoutExt.csv';
              final pngPath = entity.path.replaceAll('_log_', '_plot_').replaceAll('.json', '.png');
              final htmlPath = '$baseWithoutExt.history_plot.html';
              final altHtmlPath = '$baseWithoutExt.html';
              String? foundHtmlPath;
              if (await File(htmlPath).exists()) {
                foundHtmlPath = htmlPath;
              } else if (await File(altHtmlPath).exists()) {
                foundHtmlPath = altHtmlPath;
              }

              items.add(SavedTimeHistoryLogItem(
                fileName: entity.uri.pathSegments.last,
                filePath: entity.path,
                csvCompanionPath: await File(csvPath).exists() ? csvPath : null,
                plotImagePath: await File(pngPath).exists() ? pngPath : null,
                htmlCompanionPath: foundHtmlPath,
                sessionDate: sessionDate,
                measurementName: measName,
                pointCount: pointList.length,
                durationSeconds: duration,
                laeqAvg: (summary?['laeqAvg'] as num?)?.toDouble() ?? 0.0,
                lafmax: (summary?['lafmax'] as num?)?.toDouble() ?? 0.0,
                lcpeak: (summary?['lcpeak'] as num?)?.toDouble() ?? 0.0,
                intervalLabel: intervalMap?['label']?.toString() ?? '1 s',
                fileSizeBytes: await entity.length(),
              ));
            }
          } catch (_) {
            // Skip non-parseable or corrupt json files safely
          }
        }
      }

      // Sort newest first
      items.sort((a, b) => b.sessionDate.compareTo(a.sessionDate));
      return items;
    } catch (e) {
      debugPrint('Error listing saved history logs: $e');
      return [];
    }
  }

  /// Parses a saved JSON log file and reconstructs its points
  static Future<List<TimeHistoryPoint>?> loadSavedLogPoints(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      final doc = jsonDecode(content);
      if (doc is Map<String, dynamic> && doc['data'] is List) {
        final rawList = doc['data'] as List;
        return rawList
            .map((e) => TimeHistoryPoint.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('Error loading saved history points: $e');
    }
    return null;
  }

  /// Deletes specified files from the archive
  static Future<int> deleteSavedLogs(List<String> filePaths) async {
    int deletedCount = 0;
    for (final path in filePaths) {
      try {
        final f = File(path);
        if (await f.exists()) {
          await f.delete();
          deletedCount++;
        }
        // Also remove companion CSV and HTML if they exist
        final baseWithoutExt = path.endsWith('.json') ? path.substring(0, path.length - 5) : null;
        if (baseWithoutExt != null) {
          final csvF = File('$baseWithoutExt.csv');
          if (await csvF.exists()) await csvF.delete();
          final htmlF = File('$baseWithoutExt.history_plot.html');
          if (await htmlF.exists()) await htmlF.delete();
          final altHtmlF = File('$baseWithoutExt.html');
          if (await altHtmlF.exists()) await altHtmlF.delete();
        }
      } catch (e) {
        debugPrint('Failed to delete $path: $e');
      }
    }
    return deletedCount;
  }
}
