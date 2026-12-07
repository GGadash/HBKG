import 'enp_project_export_service.dart';
import 'gps_geotag_service.dart';
import 'marker_bkc_service.dart';
import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../models/acoustic_data.dart';
import '../session/session_manager.dart';
import '../utils/file_naming.dart';

/// Central service responsible for exporting acoustic measurement records into
/// standardized formats (CSV, XLSX, JSON, PDF, DOCX, HTML, BKC) and sharing via OS share sheet.
class ExportService {
  /// Generates a standardized acoustic export file and returns its absolute path.
  static Future<String> exportSession({
    required SessionManager sessionManager,
    required AppState appState,
    required String format,
    bool includeSpectrum = true,
    bool includeMetadata = true,
  }) async {
    List<AcousticData> rows = sessionManager.liveTableRows;
    if (rows.isEmpty && appState.isDemo) {
      rows = generateMockSessionRows();
    }

    final meta = appState.metadata;
    String ext = format.toLowerCase();
    if (format == 'HTML Report') ext = 'html';
    if (format == 'DOCX') ext = 'docx';
    if (format == 'BKC') ext = 'total.bkc';
    if (format == 'ENP Archive') ext = 'enp';
    if (format == 'NP Archive') ext = 'np';

    final filename = FileNamingService.generateFileName(
      prefix: appState.fileNamePrefix,
      type: 'Session',
      project: meta.project,
      location: meta.location,
      operator: meta.operator,
      extension: ext,
      timestamp: DateTime.now(),
    );

    if (kIsWeb) {
      return 'In-Memory Web Preview: $filename (${rows.length} records processed)';
    }

    Directory exportDir;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      exportDir = Directory(p.join(docsDir.path, 'HBKG', 'Exports'));
    } catch (_) {
      exportDir = Directory.systemTemp;
    }

    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }

    final fullPath = p.join(exportDir.path, filename);

    if (format == 'CSV') {
      final csvData = <List<dynamic>>[];
      final header = [
        'Timestamp',
        'Elapsed_s',
        if (includeMetadata) ...['Project', 'Location', 'Operator', 'GPS'],
        'LAF_dB',
        'LAS_dB',
        'LCpeak_dB',
        'LAeq_dB',
        'LCeq_dB',
        'LCeq_minus_LAeq_dB',
      ];
      if (includeSpectrum) {
        header.addAll(List.generate(31, (i) => 'Band_${i + 1}_dB'));
      }
      csvData.add(header);

      for (final row in rows) {
        final rowData = [
          row.timestamp.toIso8601String(),
          row.elapsedSeconds,
          if (includeMetadata) ...[meta.project, meta.location, meta.operator, meta.gpsShort],
          row.laf,
          row.las,
          row.lcpeak,
          row.laeq,
          row.lceq,
          row.lceqMinusLaeq,
        ];
        if (includeSpectrum) {
          rowData.addAll(row.spectrum13Octave);
        }
        csvData.add(rowData);
      }

      final csvString = const ListToCsvConverter().convert(csvData);
      final fullContent = includeMetadata
          ? [
              '# HBKG Acoustic Session Export',
              '# Project: ${meta.project}',
              '# Location: ${meta.location}',
              '# Operator: ${meta.operator}',
              '# GPS: ${meta.gpsFormatted}',
              '# Client: ${meta.client}',
              '# Job ID: ${meta.jobId}',
              '# Weather: ${meta.weather}',
              '# Instrument: ${appState.isConnected ? '${appState.deviceInfo.model} (SN: ${appState.deviceInfo.serialNumber})' : 'HBK 2255 / B&K 2245'}',
              '# Export Timestamp: ${FileNamingService.formatTimestamp(DateTime.now())}',
              '',
              csvString,
            ].join('\n')
          : csvString;

      await File(fullPath).writeAsString(fullContent);
    } else if (format == 'JSON') {
      final jsonExportData = {
        'exportFormat': 'HBKG_JSON_v1',
        'exportTimestamp': FileNamingService.formatTimestamp(DateTime.now()),
        if (includeMetadata)
          'metadata': {
            'project': meta.project,
            'location': meta.location,
            'operator': meta.operator,
            'gps': meta.gpsFormatted,
            'latitude': meta.latitude,
            'longitude': meta.longitude,
            'altitude': meta.altitude,
            'client': meta.client,
            'jobId': meta.jobId,
            'weather': meta.weather,
            'notes': meta.notes,
            'instrument': appState.isConnected
                ? '${appState.deviceInfo.model} (SN: ${appState.deviceInfo.serialNumber})'
                : 'HBK 2255 / B&K 2245',
          },
        'recordCount': rows.length,
        'records': rows.map((r) => r.toMap()).toList(),
      };
      await File(fullPath).writeAsString(const JsonEncoder.withIndent('  ').convert(jsonExportData));
    } else if (format == 'XLSX') {
      final excel = Excel.createExcel();

      if (includeMetadata) {
        final metaSheet = excel['Metadata'];
        metaSheet.appendRow([TextCellValue('Metadata Field'), TextCellValue('Value')]);
        metaSheet.appendRow([TextCellValue('Project'), TextCellValue(meta.project)]);
        metaSheet.appendRow([TextCellValue('Location'), TextCellValue(meta.location)]);
        metaSheet.appendRow([TextCellValue('Operator'), TextCellValue(meta.operator)]);
        metaSheet.appendRow([TextCellValue('GPS Coordinates'), TextCellValue(meta.gpsFormatted)]);
        metaSheet.appendRow([TextCellValue('Client / Authority'), TextCellValue(meta.client)]);
        metaSheet.appendRow([TextCellValue('Job Reference ID'), TextCellValue(meta.jobId)]);
        metaSheet.appendRow([TextCellValue('Weather & Wind'), TextCellValue(meta.weather)]);
        metaSheet.appendRow([TextCellValue('Instrument'), TextCellValue(appState.isConnected ? '${appState.deviceInfo.model} (SN: ${appState.deviceInfo.serialNumber})' : 'HBK 2255 / B&K 2245')]);
        metaSheet.appendRow([TextCellValue('Export Timestamp'), TextCellValue(FileNamingService.formatTimestamp(DateTime.now()))]);
      }

      final sheet = excel[excel.getDefaultSheet() ?? 'SessionData'];
      sheet.appendRow([
        TextCellValue('Timestamp'),
        TextCellValue('Elapsed (s)'),
        if (includeMetadata) ...[TextCellValue('Project'), TextCellValue('Location')],
        TextCellValue('LAF (dB)'),
        TextCellValue('LAS (dB)'),
        TextCellValue('LCpeak (dB)'),
        TextCellValue('LAeq (dB)'),
        TextCellValue('LCeq (dB)'),
      ]);

      for (final row in rows) {
        sheet.appendRow([
          TextCellValue(row.timestamp.toIso8601String()),
          DoubleCellValue(row.elapsedSeconds),
          if (includeMetadata) ...[TextCellValue(meta.project), TextCellValue(meta.location)],
          DoubleCellValue(row.laf),
          DoubleCellValue(row.las),
          DoubleCellValue(row.lcpeak),
          DoubleCellValue(row.laeq),
          DoubleCellValue(row.lceq),
        ]);
      }

      final bytes = excel.encode();
      if (bytes != null) {
        await File(fullPath).writeAsBytes(bytes);
      }
    } else if (format == 'PDF') {
      final pdf = pw.Document();
      final count = rows.length;
      final lastLaeq = rows.isNotEmpty ? rows.last.laeq : 0.0;
      final lastLaf = rows.isNotEmpty ? rows.last.laf : 0.0;
      final maxPeak = rows.isNotEmpty
          ? rows.map((r) => r.lcpeak).reduce((a, b) => a > b ? a : b)
          : 0.0;

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context ctx) {
            return [
              pw.Header(
                level: 0,
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('HBKG Acoustic Measurement Report',
                        style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.green800)),
                    pw.Text('HBK 2255 / B&K 2245',
                        style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
                  ],
                ),
              ),
              if (includeMetadata) ...[
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Project: ${meta.project} | Location: ${meta.location}',
                          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Operator: ${meta.operator} | GPS: ${meta.gpsFormatted}',
                          style: const pw.TextStyle(fontSize: 10)),
                      pw.Text('Client: ${meta.client} | Job: ${meta.jobId} | Weather: ${meta.weather}',
                          style: const pw.TextStyle(fontSize: 10)),
                    ],
                  ),
                ),
                pw.SizedBox(height: 10),
              ],
              pw.Text('Generated: ${DateTime.now().toIso8601String()}',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
              pw.Text('Total Measurement Records: $count',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
              pw.SizedBox(height: 16),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    pw.Column(children: [
                      pw.Text('LAeq (Final)', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      pw.Text('${lastLaeq.toStringAsFixed(1)} dB',
                          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    ]),
                    pw.Column(children: [
                      pw.Text('LCpeak (Max)', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      pw.Text('${maxPeak.toStringAsFixed(1)} dB',
                          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    ]),
                    pw.Column(children: [
                      pw.Text('LAF (Final)', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      pw.Text('${lastLaf.toStringAsFixed(1)} dB',
                          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    ]),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Text('Logged Sample Records (Sample View)',
                  style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.TableHelper.fromTextArray(
                headers: ['Elapsed (s)', 'LAF (dB)', 'LAeq (dB)', 'LCpeak (dB)', 'LCeq-LAeq (dB)'],
                data: rows.take(100).map((r) => [
                      r.elapsedSeconds.toStringAsFixed(1),
                      r.laf.toStringAsFixed(1),
                      r.laeq.toStringAsFixed(1),
                      r.lcpeak.toStringAsFixed(1),
                      r.lceqMinusLaeq.toStringAsFixed(1),
                    ]).toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
                cellHeight: 18,
                cellStyle: const pw.TextStyle(fontSize: 8),
              ),
            ];
          },
        ),
      );

      final bytes = await pdf.save();
      await File(fullPath).writeAsBytes(bytes);
    } else if (format == 'BKC') {
      if (appState.activeSavedMeasurement?.rawBytes != null &&
          appState.activeSavedMeasurement!.rawBytes!.isNotEmpty) {
        await File(fullPath).writeAsBytes(appState.activeSavedMeasurement!.rawBytes!);
      } else {
        final sessionBundle = {
          'FileType': 'BKC_Container',
          'Instrument': appState.isConnected ? appState.deviceInfo.model : 'HBK 2255',
          'Serial': appState.isConnected ? appState.deviceInfo.serialNumber : '100868',
          'Metadata': meta.toWebXiPayload(),
          'Records': rows.map((r) => r.toJson()).toList(),
        };
        await File(fullPath).writeAsString(jsonEncode(sessionBundle));
      }
    } else if (format == 'HTML Report') {
      final metaHtml = includeMetadata
          ? '''
  <div class="meta-box">
    <p><strong>Project:</strong> ${meta.project} &bull; <strong>Site / Location:</strong> ${meta.location}</p>
    <p><strong>Operator:</strong> ${meta.operator} &bull; <strong>GPS Coordinates:</strong> ${meta.gpsFormatted}</p>
    <p><strong>Client:</strong> ${meta.client} &bull; <strong>Job Reference:</strong> ${meta.jobId}</p>
    <p><strong>Weather:</strong> ${meta.weather}</p>
  </div>'''
          : '';
      final html = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>HBKG Acoustic Session Report - ${meta.project}</title>
  <style>
    body { font-family: sans-serif; background: #0F1115; color: #EEE; padding: 20px; }
    h1 { color: #00E676; margin-bottom: 4px; }
    .meta-box { background: #181B22; padding: 12px 16px; border-radius: 8px; border: 1px solid #333; margin: 16px 0; }
    .meta-box p { margin: 4px 0; font-size: 13px; }
    table { width: 100%; border-collapse: collapse; margin-top: 20px; }
    th, td { border: 1px solid #333; padding: 8px; text-align: left; font-size: 12px; }
    th { background: #181B22; color: #00E676; }
  </style>
</head>
<body>
  <h1>HBKG — Acoustic Measurement Session Report</h1>
  <p style="color: #888; font-size: 12px;">Export Timestamp: ${FileNamingService.formatTimestamp(DateTime.now())}</p>
$metaHtml
  <p>Total logged samples: ${rows.length}</p>
  <table>
    <tr><th>Timestamp</th><th>Elapsed (s)</th><th>LAF (dB)</th><th>LAeq (dB)</th><th>LCpeak (dB)</th></tr>
    ${rows.take(100).map((r) => '<tr><td>${r.timestamp.toIso8601String()}</td><td>${r.elapsedSeconds}</td><td>${r.laf}</td><td>${r.laeq}</td><td>${r.lcpeak}</td></tr>').join('\n')}
  </table>
</body>
</html>
''';
      await File(fullPath).writeAsString(html);
    } else if (format == 'ENP Archive' || format == 'NP Archive') {
      final isNoisePartner = format == 'NP Archive';
      Uint8List bkcBytes = appState.activeSavedMeasurement?.rawBytes ?? Uint8List(0);
      if (bkcBytes.isEmpty) {
        final templateFile = File('misc/save/2026_10_26_00_21_05.total.bkc');
        if (templateFile.existsSync()) {
          bkcBytes = templateFile.readAsBytesSync();
        } else {
          bkcBytes = Uint8List.fromList('SIMULATED_BKC_DATA_HEADER'.codeUnits);
        }
      }

      if (appState.metadata.latitude != null &&
          appState.metadata.longitude != null &&
          bkcBytes.isNotEmpty &&
          !GpsGeotagService.hasValidGps(bkcBytes)) {
        bkcBytes = GpsGeotagService.patchBkcGps(
          bkcBytes,
          latitude: appState.metadata.latitude!,
          longitude: appState.metadata.longitude!,
          altitude: appState.metadata.altitude ?? 0.0,
        );
      }

      final serial = appState.isConnected ? appState.deviceInfo.serialNumber : '2255-100868';
      final markersBkc = appState.markerEngine.markers.isNotEmpty
          ? MarkerBkcService.generateMarkersBkc(
              markers: appState.markerEngine.markers,
              measurementStartTime: appState.liveData?.measurementStartTime ?? DateTime.now(),
            )
          : null;
      final entry = EnpMeasurementEntry(
        index: 1,
        name: '$serial 01',
        guid: '00000000-0000-4000-8000-${DateTime.now().millisecondsSinceEpoch.toRadixString(16).padLeft(12, "0")}',
        startTime: DateTime.now(),
        serialNumber: serial,
        bkcBytes: bkcBytes,
        markersBkc: markersBkc,
      );

      final projectName = meta.project.isNotEmpty ? meta.project : 'HBKG_Session';
      final file = await EnpProjectExportService.exportProjectContainer(
        projectName: projectName,
        measurements: [entry],
        outputDirectory: exportDir,
        isNoisePartner: isNoisePartner,
      );
      return file?.path ?? fullPath;
    } else if (format == 'DOCX') {
      final archive = Archive();
      const contentTypesXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
          '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
          '<Default Extension="xml" ContentType="application/xml"/>'
          '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
          '</Types>';
      archive.addFile(
          ArchiveFile('[Content_Types].xml', contentTypesXml.length, utf8.encode(contentTypesXml)));

      const relsXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
          '</Relationships>';
      archive.addFile(ArchiveFile('_rels/.rels', relsXml.length, utf8.encode(relsXml)));

      final buffer = StringBuffer();
      buffer.write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
      buffer.write('<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">');
      buffer.write('<w:body>');
      buffer.write(
          '<w:p><w:pPr><w:pStyle w:val="Heading1"/></w:pPr><w:r><w:rPr><w:b/><w:sz w:val="40"/></w:rPr><w:t>HBKG Acoustic Measurement Session Report</w:t></w:r></w:p>');
      buffer.write('<w:p><w:r><w:t>Instrument: HBK 2255 / B&amp;K 2245</w:t></w:r></w:p>');
      buffer.write('<w:p><w:r><w:t>Generated: ${DateTime.now().toIso8601String()}</w:t></w:r></w:p>');
      buffer.write('<w:p><w:r><w:t>Total Logged Samples: ${rows.length}</w:t></w:r></w:p>');
      buffer.write('</w:body>');
      buffer.write('</w:document>');

      final docxContent = buffer.toString();
      archive.addFile(
          ArchiveFile('word/document.xml', docxContent.length, utf8.encode(docxContent)));

      final zipBytes = ZipEncoder().encode(archive);
      if (zipBytes != null) {
        await File(fullPath).writeAsBytes(zipBytes);
      }
    }

    return fullPath;
  }

  /// Triggers the native platform share sheet for the exported file.
  static Future<ShareResult> shareFile({
    required String filePath,
    String? subject,
    String? text,
  }) async {
    final xFile = XFile(filePath);
    return await SharePlus.instance.share(
      ShareParams(
        files: [xFile],
        subject: subject ?? 'HBKG Acoustic Report',
        text: text ?? 'HBKG Sound Level Meter Measurement Report',
      ),
    );
  }

  /// Generates simulated acoustic measurement rows for offline/demo export exploration
  static List<AcousticData> generateMockSessionRows({int count = 15}) {
    final now = DateTime.now();
    return List.generate(count, (i) {
      final elapsed = i * 1.0;
      final laeq = 55.0 + (i % 5) * 1.2;
      final laf = laeq + (i % 3) * 0.8;
      final lcpeak = laeq + 14.5;
      final lceq = laeq + 4.2;

      final spectrum = List.generate(31, (fIdx) {
        return (40.0 + (fIdx % 10) * 2.5 - (fIdx > 20 ? (fIdx - 20) * 1.5 : 0)).clamp(20.0, 95.0);
      });

      return AcousticData(
        timestamp: now.subtract(Duration(seconds: count - i)),
        elapsedSeconds: elapsed,
        laf: laf,
        las: laeq - 0.5,
        lcpeak: lcpeak,
        lzpeak: lcpeak + 2.0,
        laeq: laeq,
        lceq: lceq,
        lzeq: lceq + 1.0,
        spectrum13OctaveLzf: spectrum,
        spectrum13OctaveLcf: spectrum,
        spectrum13OctaveLaf: spectrum,
      );
    });
  }
}
