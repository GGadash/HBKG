import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../theme/hbkg_style.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  final List<FlSpot> _lafSpots = [];
  final List<FlSpot> _laeqSpots = [];
  final List<FlSpot> _lcpeakSpots = [];
  double _timeCounter = 0;
  static const int _maxPoints = 60; // 60 points window

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final data = appState.latestData;

    // Append latest data point to chart buffer
    _timeCounter += 0.5;
    if (_lafSpots.isEmpty || _lafSpots.last.x != _timeCounter) {
      _lafSpots.add(FlSpot(_timeCounter, data.laf));
      _laeqSpots.add(FlSpot(_timeCounter, data.laeq));
      _lcpeakSpots.add(FlSpot(_timeCounter, data.lcpeak));

      if (_lafSpots.length > _maxPoints) {
        _lafSpots.removeAt(0);
        _laeqSpots.removeAt(0);
        _lcpeakSpots.removeAt(0);
      }
    }

    final minX = _lafSpots.isNotEmpty ? _lafSpots.first.x : 0.0;
    final maxX = _lafSpots.isNotEmpty ? _lafSpots.last.x : 60.0;

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Chart Header & Trace Legend
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'ACOUSTIC TREND HISTORY',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                    ),
                    Wrap(
                      spacing: 16,
                      children: [
                        _buildLegendItem('LAF', HbkgColors.greenLive),
                        _buildLegendItem('LAeq', Colors.white),
                        _buildLegendItem('LCpeak', HbkgColors.amberWarning),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Live Line Chart Area
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.only(right: 20, left: 10, top: 24, bottom: 12),
                  child: LineChart(
                    LineChartData(
                      minY: 30,
                      maxY: 120,
                      minX: minX,
                      maxX: maxX > minX ? maxX : minX + 10,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: true,
                        horizontalInterval: 15,
                        verticalInterval: 10,
                        getDrawingHorizontalLine: (value) => const FlLine(
                          color: HbkgColors.darkBorder,
                          strokeWidth: 1,
                        ),
                        getDrawingVerticalLine: (value) => const FlLine(
                          color: HbkgColors.darkBorder,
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
                            interval: 10,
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
                        border: Border.all(color: HbkgColors.darkBorder),
                      ),
                      lineBarsData: [
                        // LAF Trace
                        LineChartBarData(
                          spots: _lafSpots,
                          isCurved: true,
                          color: HbkgColors.greenLive,
                          barWidth: 2.2,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: false),
                        ),
                        // LAeq Trace
                        LineChartBarData(
                          spots: _laeqSpots,
                          isCurved: false,
                          color: Colors.white70,
                          barWidth: 1.8,
                          dashArray: [4, 4],
                          dotData: const FlDotData(show: false),
                        ),
                        // LCpeak Trace
                        LineChartBarData(
                          spots: _lcpeakSpots,
                          isCurved: true,
                          color: HbkgColors.amberWarning,
                          barWidth: 1.5,
                          dotData: const FlDotData(show: false),
                        ),
                      ],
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

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
