import '../../core/services/enp_project_export_service.dart';
import '../../core/services/marker_bkc_service.dart';
import '../../core/services/gps_geotag_service.dart';
import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/session/session_manager.dart';
import '../../core/utils/file_naming.dart';
import '../../core/utils/storage_service.dart';
import '../../theme/hbkg_style.dart';
import '../common/slm_gps_status_badge.dart';
import '../metadata/metadata_dialog.dart';
import 'widgets/mobile_export_view.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  String _selectedFormat = 'CSV';
  bool _includeSpectrum = true;
  bool _includeMetadata = true;
  bool _isExporting = false;
  String? _lastExportPath;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < AppConstants.mobileBreakpoint ||
            (constraints.maxHeight < 500 && constraints.maxWidth < AppConstants.desktopBreakpoint);
        if (isMobile) {
          return const MobileExportView();
        }
        return _buildDesktopLayout(context);
      },
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    final sessionManager = context.watch<SessionManager>();
    final appState = context.watch<AppState>();
    final meta = appState.metadata;
    final rowCount = sessionManager.liveTableRows.length;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    String sampleExt = _selectedFormat.toLowerCase();
    if (_selectedFormat == 'HTML Report') sampleExt = 'html';
    if (_selectedFormat == 'DOCX') sampleExt = 'docx';
    if (_selectedFormat == 'BKC') sampleExt = 'bkc';
    if (_selectedFormat == 'ENP Archive') sampleExt = 'enp';
    if (_selectedFormat == 'NP Archive') sampleExt = 'np';

    final previewFileName = FileNamingService.previewFileName(
      prefix: appState.fileNamePrefix,
      type: 'Session',
      project: meta.project,
      location: meta.location,
      extension: sampleExt,
    );

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'EXPORT CENTER',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                        ),
                        const Spacer(),
                        const SlmGpsStatusBadge(compact: true),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Export active session measurements into standardized acoustic data formats. Available rows in active log: $rowCount.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    if (appState.activeMeasurementDisplayName.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: HbkgColors.blueSecondary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: HbkgColors.blueSecondary.withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.analytics_outlined, size: 14, color: HbkgColors.blueSecondary),
                            const SizedBox(width: 6),
                            Text(
                              'Target Measurement: ${appState.activeMeasurementDisplayName}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                            if (appState.activeMeasurementFileName.isNotEmpty && !appState.activeMeasurementFileName.startsWith('---')) ...[
                              const SizedBox(width: 6),
                              Text(
                                '(${appState.activeMeasurementFileName})',
                                style: const TextStyle(fontSize: 11, color: Colors.white70),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Format Selection Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Export Format',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: ['CSV', 'XLSX', 'JSON', 'PDF', 'DOCX', 'HTML Report', 'BKC', 'ENP Archive', 'NP Archive'].map((fmt) {
                        return ChoiceChip(
                          label: Text(
                            fmt,
                            style: const TextStyle(
                              color: null,
                            ),
                          ),
                          selected: _selectedFormat == fmt,
                          onSelected: (selected) {
                            if (selected) setState(() => _selectedFormat = fmt);
                          },
                        );
                      }).toList(),
                    ),
                    const Divider(height: 24),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Include 1/3-Octave Spectrum Bands (31 columns)'),
                      subtitle: Text('Adds 20 Hz to 20 kHz spectrum levels to export',
                          style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context))),
                      value: _includeSpectrum,
                      onChanged: (val) => setState(() => _includeSpectrum = val ?? true),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Metadata & File Naming Template Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.assignment_outlined, size: 18, color: HbkgColors.greenLive),
                        const SizedBox(width: 8),
                        const Text(
                          'Metadata & File Naming Engine',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.tune, size: 14),
                          label: const Text('Configure Metadata & GPS', style: TextStyle(fontSize: 11)),
                          onPressed: () => showMetadataDialog(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Active metadata chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _buildChip(context, '🏷️', 'Project', meta.project),
                        _buildChip(context, '📍', 'Site', meta.location),
                        _buildChip(context, '👤', 'Operator', meta.operator),
                        _buildChip(context, '🛰️', 'GPS', meta.gpsShort),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // File Naming Preview Container
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.drive_file_rename_outline, size: 14, color: HbkgColors.greenLive),
                              const SizedBox(width: 6),
                              const Text(
                                'Informative File Name Preview:',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            previewFileName,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: HbkgColors.greenLive,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Strict timestamp format: yyyy-MM-dd_HHhMMsSS (e.g. 2026-09-20_01h07s54)',
                            style: TextStyle(fontSize: 10, color: HbkgColors.adaptiveTextSecondary(context)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Include Active Metadata Headers & Parameter Summary'),
                      subtitle: Text(
                        'Embeds Project, Site, Operator, and GPS coordinates directly into file headers (CSV comments, JSON metadata object, XLSX metadata sheet, PDF header)',
                        style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                      value: _includeMetadata,
                      onChanged: (val) => setState(() => _includeMetadata = val ?? true),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Export Actions
            FilledButton.icon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: HbkgColors.greenDark,
              ),
              icon: _isExporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.file_download_outlined),
              label: Text(_isExporting ? 'Generating Export...' : 'Export Session Data ($_selectedFormat)'),
              onPressed: _isExporting || rowCount == 0 ? null : () => _performExport(sessionManager, appState),
            ),

            if (_lastExportPath != null) ...[
              const SizedBox(height: 16),
              Card(
                color: HbkgColors.greenLive.withValues(alpha: 0.1),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: HbkgColors.greenLive),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Export Completed Successfully!',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 2),
                            Text('Saved to: $_lastExportPath',
                                style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _performExport(SessionManager sessionManager, AppState appState) async {
    setState(() => _isExporting = true);

    try {
      final rows = sessionManager.liveTableRows;
      final meta = appState.metadata;
      String ext = _selectedFormat.toLowerCase();
      if (_selectedFormat == 'HTML Report') ext = 'html';
      if (_selectedFormat == 'DOCX') ext = 'docx';
      if (_selectedFormat == 'BKC') ext = 'total.bkc';
      if (_selectedFormat == 'ENP Archive') ext = 'enp';
      if (_selectedFormat == 'NP Archive') ext = 'np';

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
        await Future.delayed(const Duration(milliseconds: 600));
        setState(() {
          _lastExportPath = 'In-Memory Web Preview: $filename (${rows.length} records processed)';
          _isExporting = false;
        });
        return;
      }
      final docsDir = await getApplicationDocumentsDirectory();
      final exportDir = Directory(p.join(docsDir.path, 'HBKG', 'Exports'));
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }

      String fullPath = '';

      if (_selectedFormat == 'CSV') {
        fullPath = p.join(exportDir.path, filename);
        final csvData = <List<dynamic>>[];
        // Header
        final header = [
          'Timestamp',
          'Elapsed_s',
          if (_includeMetadata) ...['Project', 'Location', 'Operator', 'GPS'],
          'LAF_dB',
          'LAS_dB',
          'LCpeak_dB',
          'LAeq_dB',
          'LCeq_dB',
          'LCeq_minus_LAeq_dB'
        ];
        if (_includeSpectrum) {
          header.addAll(List.generate(31, (i) => 'Band_${i + 1}_dB'));
        }
        csvData.add(header);

        // Rows
        for (final row in rows) {
          final rowData = [
            row.timestamp.toIso8601String(),
            row.elapsedSeconds,
            if (_includeMetadata) ...[meta.project, meta.location, meta.operator, meta.gpsShort],
            row.laf,
            row.las,
            row.lcpeak,
            row.laeq,
            row.lceq,
            row.lceqMinusLaeq,
          ];
          if (_includeSpectrum) {
            rowData.addAll(row.spectrum13Octave);
          }
          csvData.add(rowData);
        }

        final csvString = const ListToCsvConverter().convert(csvData);
        final fullContent = _includeMetadata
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
      } else if (_selectedFormat == 'JSON') {
        fullPath = p.join(exportDir.path, filename);
        final jsonExportData = {
          'exportFormat': 'HBKG_JSON_v1',
          'exportTimestamp': FileNamingService.formatTimestamp(DateTime.now()),
          if (_includeMetadata)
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
      } else if (_selectedFormat == 'XLSX') {
        fullPath = p.join(exportDir.path, filename);
        final excel = Excel.createExcel();

        if (_includeMetadata) {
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
          if (_includeMetadata) ...[TextCellValue('Project'), TextCellValue('Location')],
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
            if (_includeMetadata) ...[TextCellValue(meta.project), TextCellValue(meta.location)],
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
      } else if (_selectedFormat == 'PDF') {
        fullPath = p.join(exportDir.path, filename);
        final pdf = pw.Document();
        final count = rows.length;
        final maxPeak = rows.map((r) => r.lcpeak).fold<double>(0.0, (a, b) => a > b ? a : b);
        final lastLaf = rows.isNotEmpty ? rows.last.laf : 0.0;
        final lastLaeq = rows.isNotEmpty ? rows.last.laeq : 0.0;

        pdf.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(32),
            build: (pw.Context context) {
              return [
                pw.Header(
                  level: 0,
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('HBKG Acoustic Session Report',
                          style: pw.TextStyle(
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.teal)),
                      pw.Text(appState.isConnected ? '${appState.deviceInfo.model} #${appState.deviceInfo.serialNumber}' : 'HBK 2255 / B&K 2245',
                          style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                    ],
                  ),
                ),
                pw.SizedBox(height: 6),
                if (_includeMetadata) ...[
                  pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                      borderRadius: pw.BorderRadius.all(pw.Radius.circular(4)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Project: ${meta.project}   |   Site: ${meta.location}', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                        pw.Text('Operator: ${meta.operator}   |   GPS: ${meta.gpsFormatted}', style: const pw.TextStyle(fontSize: 9)),
                        if (meta.client.isNotEmpty) pw.Text('Client: ${meta.client}   |   Job: ${meta.jobId}', style: const pw.TextStyle(fontSize: 9)),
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
                        pw.Text('LAeq (Final)',
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                        pw.Text('${lastLaeq.toStringAsFixed(1)} dB',
                            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                      ]),
                      pw.Column(children: [
                        pw.Text('LCpeak (Max)',
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                        pw.Text('${maxPeak.toStringAsFixed(1)} dB',
                            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                      ]),
                      pw.Column(children: [
                        pw.Text('LAF (Final)',
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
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
                pw.SizedBox(height: 16),
                pw.Text('HBKG - SLM Remote Desktop Studio by Gadash',
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
              ];
            },
          ),
        );

        final bytes = await pdf.save();
        await File(fullPath).writeAsBytes(bytes);
      } else if (_selectedFormat == 'DOCX') {
        fullPath = p.join(exportDir.path, '$filename.docx');
        final archive = Archive();

        // 1. [Content_Types].xml
        const contentTypesXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
            '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
            '<Default Extension="xml" ContentType="application/xml"/>'
            '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
            '</Types>';
        archive.addFile(
            ArchiveFile('[Content_Types].xml', contentTypesXml.length, utf8.encode(contentTypesXml)));

        // 2. _rels/.rels
        const relsXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
            '</Relationships>';
        archive.addFile(ArchiveFile('_rels/.rels', relsXml.length, utf8.encode(relsXml)));

        // 3. word/document.xml
        final buffer = StringBuffer();
        buffer.write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
        buffer.write('<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">');
        buffer.write('<w:body>');
        buffer.write(
            '<w:p><w:pPr><w:pStyle w:val="Heading1"/></w:pPr><w:r><w:rPr><w:b/><w:sz w:val="40"/></w:rPr><w:t>HBKG Acoustic Measurement Session Report</w:t></w:r></w:p>');
        buffer.write('<w:p><w:r><w:t>Instrument: HBK 2255 / B&amp;K 2245</w:t></w:r></w:p>');
        buffer.write('<w:p><w:r><w:t>Generated: ${DateTime.now().toIso8601String()}</w:t></w:r></w:p>');
        buffer.write('<w:p><w:r><w:t>Total Logged Samples: ${rows.length}</w:t></w:r></w:p>');
        buffer.write('<w:p/>');

        // Table
        buffer.write('<w:tbl>');
        buffer.write(
            '<w:tblPr><w:tblBorders><w:top w:val="single" w:sz="4"/><w:left w:val="single" w:sz="4"/><w:bottom w:val="single" w:sz="4"/><w:right w:val="single" w:sz="4"/><w:insideH w:val="single" w:sz="4"/><w:insideV w:val="single" w:sz="4"/></w:tblBorders></w:tblPr>');

        // Header Row
        buffer.write('<w:tr>');
        for (final header in [
          'Elapsed (s)',
          'LAF (dB)',
          'LAeq (dB)',
          'LCpeak (dB)',
          'LCeq - LAeq (dB)'
        ]) {
          buffer.write('<w:tc><w:p><w:r><w:rPr><w:b/></w:rPr><w:t>$header</w:t></w:r></w:p></w:tc>');
        }
        buffer.write('</w:tr>');

        // Data Rows
        for (final row in rows.take(150)) {
          buffer.write('<w:tr>');
          for (final val in [
            row.elapsedSeconds.toStringAsFixed(1),
            row.laf.toStringAsFixed(1),
            row.laeq.toStringAsFixed(1),
            row.lcpeak.toStringAsFixed(1),
            row.lceqMinusLaeq.toStringAsFixed(1),
          ]) {
            buffer.write('<w:tc><w:p><w:r><w:t>$val</w:t></w:r></w:p></w:tc>');
          }
          buffer.write('</w:tr>');
        }

        buffer.write('</w:tbl>');
        buffer.write('<w:p/>');
        buffer.write(
            '<w:p><w:r><w:rPr><w:i/><w:color w:val="888888"/></w:rPr><w:t>HBKG - SLM Remote Desktop Studio by Gadash</w:t></w:r></w:p>');
        buffer.write('</w:body>');
        buffer.write('</w:document>');

        final docxContent = buffer.toString();
        archive.addFile(
            ArchiveFile('word/document.xml', docxContent.length, utf8.encode(docxContent)));

        final zipBytes = ZipEncoder().encode(archive);
        if (zipBytes != null) {
          await File(fullPath).writeAsBytes(zipBytes);
        }
      } else if (_selectedFormat == 'HTML') {
        // HTML Report
        fullPath = p.join(exportDir.path, filename);
        final metaHtml = _includeMetadata
            ? '''
  <div class="meta-box">
    <p><strong>Project:</strong> ${meta.project} &nbsp;&bull;&nbsp; <strong>Site / Location:</strong> ${meta.location}</p>
    <p><strong>Operator:</strong> ${meta.operator} &nbsp;&bull;&nbsp; <strong>GPS Coordinates:</strong> ${meta.gpsFormatted}</p>
    <p><strong>Client:</strong> ${meta.client} &nbsp;&bull;&nbsp; <strong>Job Reference:</strong> ${meta.jobId}</p>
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
      } else if (_selectedFormat == 'BKC') {
        fullPath = p.join(exportDir.path, filename);
        if (appState.activeSavedMeasurement?.rawBytes != null && appState.activeSavedMeasurement!.rawBytes!.isNotEmpty) {
          await File(fullPath).writeAsBytes(appState.activeSavedMeasurement!.rawBytes!);
        } else {
          // Export structured measurement bundle
          final sessionBundle = {
            'FileType': 'BKC_Container',
            'Instrument': appState.isConnected ? appState.deviceInfo.model : 'HBK 2255',
            'Serial': appState.isConnected ? appState.deviceInfo.serialNumber : '100868',
            'Metadata': meta.toWebXiPayload(),
            'Records': rows.map((r) => r.toJson()).toList(),
          };
          await File(fullPath).writeAsString(jsonEncode(sessionBundle));
        }
      } else if (_selectedFormat == 'ENP Archive' || _selectedFormat == 'NP Archive') {
        final isNoisePartner = _selectedFormat == 'NP Archive';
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
          bkcBytes: bkcDataOrCopy(bkcBytes),
          markersBkc: markersBkc,
        );

        final projectName = meta.project.isNotEmpty ? meta.project : 'HBKG_Session';
        final file = await EnpProjectExportService.exportProjectContainer(
          projectName: projectName,
          measurements: [entry],
          outputDirectory: exportDir,
          isNoisePartner: isNoisePartner,
        );
        fullPath = file?.path ?? p.join(exportDir.path, filename);
      }

      setState(() {
        _lastExportPath = fullPath;
        _isExporting = false;
      });
      if (mounted && fullPath.isNotEmpty) {
        StorageService.showSaveSuccessNotification(context, fullPath);
      }
    } catch (e) {
      setState(() => _isExporting = false);
      if (mounted) {
        StorageService.showNotification(
          context,
          'Export error: $e',
          icon: Icons.error_outline,
          isError: true,
        );
      }
    }
  }

  Widget _buildChip(BuildContext context, String emoji, String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 11)),
          const SizedBox(width: 5),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: HbkgColors.adaptiveTextSecondary(context),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: HbkgColors.adaptiveTextPrimary(context),
            ),
          ),
        ],
      ),
    );
  }
  Uint8List bkcDataOrCopy(Uint8List src) => Uint8List.fromList(src);

}