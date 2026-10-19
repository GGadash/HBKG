import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/models/acoustic_data.dart';
import '../../core/utils/file_naming.dart';
import '../../core/utils/storage_service.dart';
import '../../theme/hbkg_style.dart';
import '../common/acoustic_markers_card.dart';

enum LineStyleType { solid, dashed, dotted }

/// Configuration and plotting definition for an acoustic parameter trace
class ChartTraceConfig {
  final String id;
  final String label;
  final String category;
  final String description;
  bool isEnabled;
  Color color;
  final bool isLeq; // Acoustic Rule: Leqs must be solid and thicker than instantaneous levels
  LineStyleType lineStyle;
  double thickness;

  ChartTraceConfig({
    required this.id,
    required this.label,
    required this.category,
    required this.description,
    this.isEnabled = false,
    required this.color,
    this.isLeq = false,
    this.lineStyle = LineStyleType.solid,
    required this.thickness,
  });

  double extractValue(AcousticData data) {
    switch (id) {
      case 'laf':
        return data.laf > 0 ? data.laf : 0.0;
      case 'las':
        return data.las > 0 ? data.las : 0.0;
      case 'lai':
        return data.lai > 0 ? data.lai : 0.0;
      case 'lcf':
        return data.lcf > 0 ? data.lcf : 0.0;
      case 'lzf':
        return data.lzf > 0 ? data.lzf : 0.0;
      case 'laeq':
        return data.laeq > 0 ? data.laeq : 0.0;
      case 'laeq_short':
        return data.laeqShort > 0 ? data.laeqShort : 0.0;
      case 'lceq':
        return data.lceq > 0 ? data.lceq : 0.0;
      case 'lzeq':
        return data.lzeq > 0 ? data.lzeq : 0.0;
      case 'lcpeak':
        return data.lcpeak > 0 ? data.lcpeak : 0.0;
      case 'lcpeak_current':
        return data.lcpeakCurrent > 0 ? data.lcpeakCurrent : 0.0;
      case 'lceq_minus_laeq':
        return data.lceqMinusLaeq;
      default:
        return 0.0;
    }
  }

  List<int>? get dashArray {
    if (isLeq) return null; // Leq is strictly solid per acoustic standards
    switch (lineStyle) {
      case LineStyleType.solid:
        return null;
      case LineStyleType.dashed:
        return [6, 4];
      case LineStyleType.dotted:
        return [2, 3];
    }
  }
}

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  // Chart state
  bool _isPaused = false;
  int _bufferDurationSeconds = 60; // 60s, 120s, 300s, 600s
  double _timeCounter = 0;

  // Traces config
  late List<ChartTraceConfig> _traces;
  final Map<String, List<FlSpot>> _spotsMap = {};

  // Logged chart sample rows for export
  final List<Map<String, dynamic>> _chartHistoryBuffer = [];

  // Color palette presets
  static const List<Color> _swatches = [
    HbkgColors.greenLive,
    HbkgColors.amberWarning,
    HbkgColors.blueSecondary,
    HbkgColors.redOverload,
    Colors.tealAccent,
    Colors.purpleAccent,
    Colors.orangeAccent,
    Colors.cyanAccent,
    Colors.white,
    Colors.pinkAccent,
  ];

  @override
  void initState() {
    super.initState();
    _initTraces();
  }

  void _initTraces() {
    _traces = [
      ChartTraceConfig(
        id: 'laf',
        label: 'LAF',
        category: 'Instantaneous (L)',
        description: 'Instantaneous Fast A-weighted sound level',
        isEnabled: true,
        color: HbkgColors.greenLive,
        isLeq: false,
        lineStyle: LineStyleType.solid,
        thickness: 1.6,
      ),
      ChartTraceConfig(
        id: 'laeq',
        label: 'LAeq',
        category: 'Cumulative Leq',
        description: 'Cumulative integrating A-weighted equivalent continuous sound level',
        isEnabled: false,
        color: Colors.white,
        isLeq: true,
        lineStyle: LineStyleType.solid,
        thickness: 3.2,
      ),
      ChartTraceConfig(
        id: 'lcpeak',
        label: 'LCpeak',
        category: 'Peak Level',
        description: 'Peak C-weighted maximum acoustic pressure level',
        isEnabled: false,
        color: HbkgColors.amberWarning,
        isLeq: false,
        lineStyle: LineStyleType.solid,
        thickness: 1.6,
      ),
      ChartTraceConfig(
        id: 'las',
        label: 'LAS',
        category: 'Instantaneous (L)',
        description: 'Instantaneous Slow A-weighted level',
        isEnabled: false,
        color: Colors.tealAccent,
        isLeq: false,
        lineStyle: LineStyleType.solid,
        thickness: 1.6,
      ),
      ChartTraceConfig(
        id: 'lai',
        label: 'LAI',
        category: 'Instantaneous (L)',
        description: 'Instantaneous Impulse A-weighted level',
        isEnabled: false,
        color: Colors.lightGreenAccent,
        isLeq: false,
        lineStyle: LineStyleType.solid,
        thickness: 1.6,
      ),
      ChartTraceConfig(
        id: 'lcf',
        label: 'LCF',
        category: 'Instantaneous (L)',
        description: 'Instantaneous Fast C-weighted level',
        isEnabled: false,
        color: Colors.cyanAccent,
        isLeq: false,
        lineStyle: LineStyleType.solid,
        thickness: 1.6,
      ),
      ChartTraceConfig(
        id: 'lzf',
        label: 'LZF',
        category: 'Instantaneous (L)',
        description: 'Instantaneous Fast Z-weighted flat level',
        isEnabled: false,
        color: Colors.purpleAccent,
        isLeq: false,
        lineStyle: LineStyleType.solid,
        thickness: 1.6,
      ),
      ChartTraceConfig(
        id: 'laeq_short',
        label: 'LAeq,1s',
        category: 'Short-Term Leq',
        description: 'Short-term 1s sub-interval equivalent continuous level',
        isEnabled: true,
        color: Colors.orangeAccent,
        isLeq: true,
        lineStyle: LineStyleType.solid,
        thickness: 3.2,
      ),
      ChartTraceConfig(
        id: 'lceq',
        label: 'LCeq',
        category: 'Cumulative Leq',
        description: 'Cumulative integrating C-weighted equivalent continuous level',
        isEnabled: false,
        color: Colors.blueAccent,
        isLeq: true,
        lineStyle: LineStyleType.solid,
        thickness: 3.2,
      ),
      ChartTraceConfig(
        id: 'lzeq',
        label: 'LZeq',
        category: 'Cumulative Leq',
        description: 'Cumulative integrating Z-weighted equivalent continuous level',
        isEnabled: false,
        color: Colors.deepPurpleAccent,
        isLeq: true,
        lineStyle: LineStyleType.solid,
        thickness: 3.2,
      ),
      ChartTraceConfig(
        id: 'lcpeak_current',
        label: 'LCpeak,1s',
        category: 'Short-Term Peak',
        description: 'Current 1s short-term peak maximum level',
        isEnabled: true,
        color: Colors.redAccent,
        isLeq: false,
        lineStyle: LineStyleType.solid,
        thickness: 1.6,
      ),
      ChartTraceConfig(
        id: 'lceq_minus_laeq',
        label: 'LCeq - LAeq',
        category: 'Spectral Diff',
        description: 'Low-frequency noise spectral prominence indicator',
        isEnabled: false,
        color: Colors.pinkAccent,
        isLeq: false,
        lineStyle: LineStyleType.solid,
        thickness: 1.6,
      ),
    ];

    for (final t in _traces) {
      _spotsMap[t.id] = [];
    }
  }

  void _resetChart() {
    setState(() {
      _timeCounter = 0;
      for (final list in _spotsMap.values) {
        list.clear();
      }
      _chartHistoryBuffer.clear();
    });
    StorageService.showNotification(
      context,
      'Chart display buffer reset',
      icon: Icons.refresh,
    );
  }

  void _showTraceOptionsDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.tune, color: HbkgColors.greenLive, size: 22),
                  SizedBox(width: 8),
                  Text('Trace Parameters & Styling', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SizedBox(
                width: 680,
                height: 520,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: HbkgColors.blueSecondary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: HbkgColors.blueSecondary.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, size: 16, color: HbkgColors.blueSecondary),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Acoustic Standard: Cumulative and short-term Leq traces are drawn solid with thick line width (3.2) to maintain clear visual contrast against instantaneous time-weighted L levels (1.6).',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _traces.length,
                        separatorBuilder: (_, _) => const Divider(height: 10),
                        itemBuilder: (c, idx) {
                          final trace = _traces[idx];
                          return Row(
                            children: [
                              Checkbox(
                                value: trace.isEnabled,
                                onChanged: (val) {
                                  setDialogState(() => trace.isEnabled = val ?? false);
                                  setState(() {});
                                },
                              ),
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: trace.color,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white24),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          trace.label,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                        if (trace.isLeq) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: Colors.amber.withValues(alpha: 0.2),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Text('Leq (Thick)', style: TextStyle(fontSize: 9, color: Colors.amber, fontWeight: FontWeight.bold)),
                                          ),
                                        ],
                                      ],
                                    ),
                                    Text(
                                      trace.description,
                                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // Color selector popup
                              PopupMenuButton<Color>(
                                tooltip: 'Select Color',
                                icon: Icon(Icons.color_lens_outlined, size: 18, color: trace.color),
                                itemBuilder: (c) => _swatches.map((color) {
                                  return PopupMenuItem<Color>(
                                    value: color,
                                    child: Row(
                                      children: [
                                        Container(width: 18, height: 18, color: color),
                                        const SizedBox(width: 8),
                                        Text('#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase().substring(2)}', style: const TextStyle(fontSize: 11)),
                                      ],
                                    ),
                                  );
                                }).toList(),
                                onSelected: (selColor) {
                                  setDialogState(() => trace.color = selColor);
                                  setState(() {});
                                },
                              ),

                              // Line style
                              DropdownButton<LineStyleType>(
                                value: trace.isLeq ? LineStyleType.solid : trace.lineStyle,
                                underline: const SizedBox.shrink(),
                                items: [
                                  const DropdownMenuItem(value: LineStyleType.solid, child: Text('Solid', style: TextStyle(fontSize: 11))),
                                  if (!trace.isLeq) ...[
                                    const DropdownMenuItem(value: LineStyleType.dashed, child: Text('Dashed', style: TextStyle(fontSize: 11))),
                                    const DropdownMenuItem(value: LineStyleType.dotted, child: Text('Dotted', style: TextStyle(fontSize: 11))),
                                  ],
                                ],
                                onChanged: trace.isLeq
                                    ? null
                                    : (val) {
                                        if (val != null) {
                                          setDialogState(() => trace.lineStyle = val);
                                          setState(() {});
                                        }
                                      },
                              ),

                              const SizedBox(width: 8),

                              // Thickness
                              DropdownButton<double>(
                                value: trace.thickness,
                                underline: const SizedBox.shrink(),
                                items: const [
                                  DropdownMenuItem(value: 1.6, child: Text('Thin (1.6)', style: TextStyle(fontSize: 11))),
                                  DropdownMenuItem(value: 2.4, child: Text('Med (2.4)', style: TextStyle(fontSize: 11))),
                                  DropdownMenuItem(value: 3.2, child: Text('Thick (3.2)', style: TextStyle(fontSize: 11))),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setDialogState(() => trace.thickness = val);
                                    setState(() {});
                                  }
                                },
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _exportChartData(AppState appState) async {
    if (_chartHistoryBuffer.isEmpty) {
      StorageService.showNotification(
        context,
        'No chart history points available to export',
        icon: Icons.warning_amber_outlined,
      );
      return;
    }

    final meta = appState.metadata;
    final filename = FileNamingService.generateFileName(
      prefix: appState.fileNamePrefix,
      type: 'ChartTrend',
      project: meta.project,
      location: meta.location,
      operator: meta.operator,
      extension: 'csv',
      timestamp: DateTime.now(),
    );

    // Build CSV
    final headers = ['Time_s', ..._traces.where((t) => t.isEnabled).map((t) => t.label), 'ActiveMarkers'];
    final rows = <String>[headers.join(',')];

    for (final sample in _chartHistoryBuffer) {
      final line = <String>[
        sample['time'].toString(),
        ..._traces.where((t) => t.isEnabled).map((t) => (sample[t.id] ?? '').toString()),
        (sample['markers'] ?? '').toString(),
      ];
      rows.add(line.join(','));
    }

    final csvContent = utf8.encode(rows.join('\n'));
    await StorageService.saveFile(
      context: context,
      appState: appState,
      fileName: filename,
      bytes: csvContent,
      subFolder: 'Exports',
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final data = appState.latestData;
    final markerEngine = appState.markerEngine;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Append latest data point if not paused
    if (!_isPaused) {
      _timeCounter += 0.5;
      final maxPoints = (_bufferDurationSeconds * 2); // 2 samples per second

      // Record sample in spot lists
      for (final trace in _traces) {
        final list = _spotsMap[trace.id]!;
        final val = trace.extractValue(data);
        list.add(FlSpot(_timeCounter, val));
        if (list.length > maxPoints) {
          list.removeAt(0);
        }
      }

      // Record in export buffer
      final sampleMap = <String, dynamic>{
        'time': _timeCounter,
        'markers': markerEngine.activeMarkers.map((m) => m.category.label).join('; '),
      };
      for (final trace in _traces) {
        sampleMap[trace.id] = trace.extractValue(data);
      }
      _chartHistoryBuffer.add(sampleMap);
      if (_chartHistoryBuffer.length > maxPoints) {
        _chartHistoryBuffer.removeAt(0);
      }
    }

    // Determine min and max X
    final firstList = _spotsMap.values.firstWhere((l) => l.isNotEmpty, orElse: () => []);
    final minX = firstList.isNotEmpty ? firstList.first.x : 0.0;
    final maxX = firstList.isNotEmpty ? firstList.last.x : _bufferDurationSeconds.toDouble();

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Toolbar & Controls
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.show_chart, color: HbkgColors.greenLive, size: 22),
                        const SizedBox(width: 8),
                        const Text(
                          'ACOUSTIC TREND HISTORY',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.8),
                        ),
                        if (_isPaused) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.amber),
                            ),
                            child: const Text('PAUSED / FROZEN', style: TextStyle(fontSize: 10, color: Colors.amber, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ],
                    ),

                    // Controls Row
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Buffer Duration Selector
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Buffer:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            const SizedBox(width: 4),
                            DropdownButton<int>(
                              value: _bufferDurationSeconds,
                              underline: const SizedBox.shrink(),
                              isDense: true,
                              items: const [
                                DropdownMenuItem(value: 60, child: Text('60s', style: TextStyle(fontSize: 11))),
                                DropdownMenuItem(value: 120, child: Text('120s', style: TextStyle(fontSize: 11))),
                                DropdownMenuItem(value: 300, child: Text('300s', style: TextStyle(fontSize: 11))),
                                DropdownMenuItem(value: 600, child: Text('600s', style: TextStyle(fontSize: 11))),
                              ],
                              onChanged: (val) {
                                if (val != null) setState(() => _bufferDurationSeconds = val);
                              },
                            ),
                          ],
                        ),

                        // Pause / Resume Button
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: _isPaused ? Colors.amber : null,
                          ),
                          icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause, size: 16),
                          label: Text(_isPaused ? 'Resume' : 'Pause', style: const TextStyle(fontSize: 11)),
                          onPressed: () => setState(() => _isPaused = !_isPaused),
                        ),

                        // Reset Chart Button
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Reset', style: TextStyle(fontSize: 11)),
                          onPressed: _resetChart,
                        ),

                        // Trace Parameters & Styles Modal
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.tune, size: 16),
                          label: const Text('Traces & Styles', style: TextStyle(fontSize: 11)),
                          onPressed: _showTraceOptionsDialog,
                        ),

                        // Export Button
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: HbkgColors.greenDark,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.file_download_outlined, size: 16),
                          label: const Text('Export Data', style: TextStyle(fontSize: 11)),
                          onPressed: () => _exportChartData(appState),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Acoustic Event Markings Section (Ultra-Compact Strip with M1-M4 buttons & Export)
            const AcousticMarkersCard(ultraCompact: true),

            const SizedBox(height: 8),

            // Interactive Traces Legend Strip
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
                child: Row(
                  children: [
                    const Text('Traces: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _traces.where((t) => t.isEnabled).map((trace) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 14.0),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 14,
                                    height: trace.thickness,
                                    decoration: BoxDecoration(
                                      color: trace.color,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    trace.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: trace.color,
                                    ),
                                  ),
                                  if (trace.isLeq) ...[
                                    const SizedBox(width: 4),
                                    const Text('(Leq)', style: TextStyle(fontSize: 9, color: Colors.grey)),
                                  ],
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Live Line Chart Area
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 20, 24, 12),
                  child: LineChart(
                    LineChartData(
                      minY: 20,
                      maxY: 130,
                      minX: minX,
                      maxX: maxX > minX ? maxX : minX + 10,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: true,
                        horizontalInterval: 15,
                        verticalInterval: 10,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: isDark ? HbkgColors.darkBorder : const Color(0xFFE2E8F0),
                          strokeWidth: 1,
                        ),
                        getDrawingVerticalLine: (value) => FlLine(
                          color: isDark ? HbkgColors.darkBorder : const Color(0xFFE2E8F0),
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 24,
                            interval: (_bufferDurationSeconds / 6).clamp(5, 60).toDouble(),
                            getTitlesWidget: (val, meta) => Text(
                              '${val.toInt()}s',
                              style: const TextStyle(color: HbkgColors.textMuted, fontSize: 10),
                            ),
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 34,
                            interval: 15,
                            getTitlesWidget: (val, meta) => Text(
                              '${val.toInt()}dB',
                              style: const TextStyle(color: HbkgColors.textMuted, fontSize: 10),
                            ),
                          ),
                        ),
                      ),
                      borderData: FlBorderData(
                        show: true,
                        border: Border.all(color: isDark ? HbkgColors.darkBorder : const Color(0xFFCBD5E1)),
                      ),
                      lineBarsData: _traces.where((t) => t.isEnabled).map((trace) {
                        final spots = _spotsMap[trace.id] ?? [];
                        return LineChartBarData(
                          spots: spots,
                          isCurved: !trace.isLeq,
                          color: trace.color,
                          barWidth: trace.thickness,
                          dashArray: trace.dashArray,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: false),
                        );
                      }).toList(),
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
