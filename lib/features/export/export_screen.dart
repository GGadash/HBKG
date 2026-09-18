import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:provider/provider.dart';
import '../../core/session/session_manager.dart';
import '../../theme/hbkg_style.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  String _selectedFormat = 'CSV';
  bool _includeSpectrum = true;
  bool _isExporting = false;
  String? _lastExportPath;

  @override
  Widget build(BuildContext context) {
    final sessionManager = context.watch<SessionManager>();
    final rowCount = sessionManager.liveTableRows.length;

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
                    const Text(
                      'EXPORT CENTER',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Export active session measurements into standardized acoustic data formats. Available rows in active log: $rowCount.',
                      style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                    ),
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
                      children: ['CSV', 'XLSX', 'JSON', 'PDF', 'DOCX', 'HTML Report'].map((fmt) {
                        return ChoiceChip(
                          label: Text(fmt),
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
                      subtitle: const Text('Adds 20 Hz to 20 kHz spectrum levels to export',
                          style: TextStyle(fontSize: 11, color: HbkgColors.textSecondary)),
                      value: _includeSpectrum,
                      onChanged: (val) => setState(() => _includeSpectrum = val ?? true),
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
              onPressed: _isExporting || rowCount == 0 ? null : () => _performExport(sessionManager),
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
                                style: const TextStyle(fontSize: 11, color: HbkgColors.textSecondary)),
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

  Future<void> _performExport(SessionManager sessionManager) async {
    setState(() => _isExporting = true);

    try {
      final rows = sessionManager.liveTableRows;
      if (kIsWeb) {
        await Future.delayed(const Duration(milliseconds: 600));
        setState(() {
          _lastExportPath = 'In-Memory Web Preview: HBKG_Export_$_selectedFormat (${rows.length} records processed)';
          _isExporting = false;
        });
        return;
      }
      final docsDir = await getApplicationDocumentsDirectory();
      final exportDir = Directory(p.join(docsDir.path, 'HBKG', 'Exports'));
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }

      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      String filename = 'HBKG_Session_$timestamp';
      String fullPath = '';

      if (_selectedFormat == 'CSV') {
        fullPath = p.join(exportDir.path, '$filename.csv');
        final csvData = <List<dynamic>>[];
        // Header
        final header = [
          'Timestamp',
          'Elapsed_s',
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
        await File(fullPath).writeAsString(csvString);
      } else if (_selectedFormat == 'JSON') {
        fullPath = p.join(exportDir.path, '$filename.json');
        final jsonData = rows.map((r) => r.toMap()).toList();
        await File(fullPath).writeAsString(const JsonEncoder.withIndent('  ').convert(jsonData));
      } else if (_selectedFormat == 'XLSX') {
        fullPath = p.join(exportDir.path, '$filename.xlsx');
        final excel = Excel.createExcel();
        final sheet = excel[excel.getDefaultSheet() ?? 'Sheet1'];

        sheet.appendRow([
          TextCellValue('Timestamp'),
          TextCellValue('Elapsed (s)'),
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
        fullPath = p.join(exportDir.path, '$filename.pdf');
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
                      pw.Text('HBK 2255 / B&K 2245',
                          style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                    ],
                  ),
                ),
                pw.SizedBox(height: 10),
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
      } else {
        // HTML Report
        fullPath = p.join(exportDir.path, '$filename.html');
        final html = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>HBKG Acoustic Session Report</title>
  <style>
    body { font-family: sans-serif; background: #0F1115; color: #EEE; padding: 20px; }
    h1 { color: #00E676; }
    table { width: 100%; border-collapse: collapse; margin-top: 20px; }
    th, td { border: 1px solid #333; padding: 8px; text-align: left; font-size: 12px; }
    th { background: #181B22; color: #00E676; }
  </style>
</head>
<body>
  <h1>HBKG — Acoustic Measurement Session Report</h1>
  <p>Generated: ${DateTime.now().toIso8601String()}</p>
  <p>Total logged samples: ${rows.length}</p>
  <table>
    <tr><th>Timestamp</th><th>Elapsed (s)</th><th>LAF (dB)</th><th>LAeq (dB)</th><th>LCpeak (dB)</th></tr>
    ${rows.take(100).map((r) => '<tr><td>${r.timestamp.toIso8601String()}</td><td>${r.elapsedSeconds}</td><td>${r.laf}</td><td>${r.laeq}</td><td>${r.lcpeak}</td></tr>').join('\n')}
  </table>
</body>
</html>
''';
        await File(fullPath).writeAsString(html);
      }

      setState(() {
        _lastExportPath = fullPath;
        _isExporting = false;
      });
    } catch (e) {
      setState(() => _isExporting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export error: $e')),
        );
      }
    }
  }
}
