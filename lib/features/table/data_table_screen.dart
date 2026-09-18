import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/session/session_manager.dart';
import '../../theme/hbkg_style.dart';

class DataTableScreen extends StatelessWidget {
  const DataTableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sessionManager = context.watch<SessionManager>();
    final rows = sessionManager.liveTableRows;
    final timeFormat = DateFormat('HH:mm:ss.S');

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Bounded Table Information Banner per Section 32
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: sessionManager.hasTruncatedRows
                    ? HbkgColors.amberWarning.withValues(alpha: 0.15)
                    : HbkgColors.greenLive.withValues(alpha: 0.1),
                border: Border.all(
                  color: sessionManager.hasTruncatedRows
                      ? HbkgColors.amberWarning
                      : HbkgColors.greenLive.withValues(alpha: 0.5),
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    sessionManager.hasTruncatedRows ? Icons.info_outline : Icons.check_circle_outline,
                    color: sessionManager.hasTruncatedRows
                        ? HbkgColors.amberWarning
                        : HbkgColors.greenLive,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      sessionManager.hasTruncatedRows
                          ? 'Showing latest ${AppConstants.maxVisibleTableRows} live rows in view. All ${sessionManager.totalRowsLoggedOnDisk} records are fully preserved in the SQLite disk log.'
                          : 'Live data table (${rows.length} rows in memory / disk log). Memory buffer limit: ${AppConstants.maxVisibleTableRows} rows.',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Tabular Data View
            Expanded(
              child: Card(
                child: rows.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.table_chart_outlined, size: 48, color: HbkgColors.textMuted),
                            SizedBox(height: 12),
                            Text('No logged measurement rows yet.'),
                            SizedBox(height: 4),
                            Text('Click "Start Local Log" on the Dashboard to record data.',
                                style: TextStyle(color: HbkgColors.textSecondary, fontSize: 12)),
                          ],
                        ),
                      )
                    : Scrollbar(
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SingleChildScrollView(
                            child: DataTable(
                              headingRowHeight: 40,
                              dataRowMinHeight: 32,
                              dataRowMaxHeight: 38,
                              horizontalMargin: 12,
                              columnSpacing: 20,
                              columns: const [
                                DataColumn(label: Text('Time', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('Elapsed (s)', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('LAF (dB)', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('LAS (dB)', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('LCpeak (dB)', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('LAeq (dB)', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('LCeq (dB)', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
                              ],
                              rows: rows.map((row) {
                                return DataRow(
                                  cells: [
                                    DataCell(Text(timeFormat.format(row.timestamp),
                                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
                                    DataCell(Text(row.elapsedSeconds.toStringAsFixed(1),
                                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
                                    DataCell(Text(row.laf.toStringAsFixed(1),
                                        style: const TextStyle(
                                            fontFamily: 'monospace',
                                            fontWeight: FontWeight.bold,
                                            color: HbkgColors.greenLive))),
                                    DataCell(Text(row.las.toStringAsFixed(1),
                                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
                                    DataCell(Text(row.lcpeak.toStringAsFixed(1),
                                        style: TextStyle(
                                            fontFamily: 'monospace',
                                            color: row.isOverload ? HbkgColors.redOverload : null))),
                                    DataCell(Text(row.laeq.toStringAsFixed(1),
                                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
                                    DataCell(Text(row.lceq.toStringAsFixed(1),
                                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (row.isOverload)
                                            const Padding(
                                              padding: EdgeInsets.only(right: 4.0),
                                              child: Text('OVL',
                                                  style: TextStyle(
                                                      color: HbkgColors.redOverload,
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold)),
                                            ),
                                          if (row.isSimulated)
                                            const Text('SIM',
                                                style: TextStyle(
                                                    color: HbkgColors.amberWarning,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
