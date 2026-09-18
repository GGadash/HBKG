import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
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
                      children: ['CSV', 'XLSX', 'JSON', 'HTML Report'].map((fmt) {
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
