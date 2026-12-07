import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/models/acoustic_data.dart';
import '../../../theme/hbkg_style.dart';
import 'slm_parameter_reference_dialog.dart';

/// Metadata definition for acoustic parameters in the dashboard catalog.
class AcousticParameterInfo {
  final String key;
  final String title;
  final String subtitle;
  final String category; // 'A-Weighted', 'C-Weighted', 'Z-Weighted Flat', 'Compliance & Analysis', 'Percentile'
  final bool isAvailableNow;
  final bool isExperimental;
  final String? note;

  const AcousticParameterInfo({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.category,
    this.isAvailableNow = true,
    this.isExperimental = false,
    this.note,
  });
}

/// Comprehensive catalog of SLM acoustic parameters
const List<AcousticParameterInfo> allSlmParameterCatalog = [
  // Primary Integrating Leq & Percentiles
  AcousticParameterInfo(
    key: 'LAeq (Total)',
    title: 'LAeq (Total)',
    subtitle: 'Total (Cumulative) LAFeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LCeq (Total)',
    title: 'LCeq (Total)',
    subtitle: 'Total (Cumulative) LCFeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LZeq (Total)',
    title: 'LZeq (Total)',
    subtitle: 'Total (Cumulative) LZFeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LAIeq (Total)',
    title: 'LAIeq (Total)',
    subtitle: 'Total (Cumulative) LAIeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LASeq (Total)',
    title: 'LASeq (Total)',
    subtitle: 'Total (Cumulative) LASeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LCSeq (Total)',
    title: 'LCSeq (Total)',
    subtitle: 'Total (Cumulative) LCSeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LZSeq (Total)',
    title: 'LZSeq (Total)',
    subtitle: 'Total (Cumulative) LZSeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LCIeq (Total)',
    title: 'LCIeq (Total)',
    subtitle: 'Total (Cumulative) LCIeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LZIeq (Total)',
    title: 'LZIeq (Total)',
    subtitle: 'Total (Cumulative) LZIeq',
    category: 'Integrating Leq',
  ),

  // Short-Term 1-Second Integrating Leq
  AcousticParameterInfo(
    key: 'LAeq (1s)',
    title: 'LAeq (1s)',
    subtitle: '1-Second Live LAFeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LCeq (1s)',
    title: 'LCeq (1s)',
    subtitle: '1-Second Live LCFeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LZeq (1s)',
    title: 'LZeq (1s)',
    subtitle: '1-Second Live LZFeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LASeq (1s)',
    title: 'LASeq (1s)',
    subtitle: '1-Second Live LASeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LCSeq (1s)',
    title: 'LCSeq (1s)',
    subtitle: '1-Second Live LCSeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LZSeq (1s)',
    title: 'LZSeq (1s)',
    subtitle: '1-Second Live LZSeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LAIeq (1s)',
    title: 'LAIeq (1s)',
    subtitle: '1-Second Live LAIeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LCIeq (1s)',
    title: 'LCIeq (1s)',
    subtitle: '1-Second Live LCIeq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LZIeq (1s)',
    title: 'LZIeq (1s)',
    subtitle: '1-Second Live LZIeq',
    category: 'Integrating Leq',
  ),

  // Fast Extrema (Max / Min)
  AcousticParameterInfo(
    key: 'LAFmax (Meas)',
    title: 'LAFmax (Meas)',
    subtitle: 'Total (Cumulative) LAFmax',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LCFmax (Meas)',
    title: 'LCFmax (Meas)',
    subtitle: 'Total (Cumulative) LCFmax',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LZFmax (Meas)',
    title: 'LZFmax (Meas)',
    subtitle: 'Total (Cumulative) LZFmax',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LAFmin (Meas)',
    title: 'LAFmin (Meas)',
    subtitle: 'Total (Cumulative) LAFmin',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LCFmin (Meas)',
    title: 'LCFmin (Meas)',
    subtitle: 'Total (Cumulative) LCFmin',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LZFmin (Meas)',
    title: 'LZFmin (Meas)',
    subtitle: 'Total (Cumulative) LZFmin',
    category: 'Peaks & Extrema',
  ),

  // Slow Extrema (Max / Min)
  AcousticParameterInfo(
    key: 'LASmax (Meas)',
    title: 'LASmax (Meas)',
    subtitle: 'Total (Cumulative) LASmax',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LASmin (Meas)',
    title: 'LASmin (Meas)',
    subtitle: 'Total (Cumulative) LASmin',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LCSmax (Meas)',
    title: 'LCSmax (Meas)',
    subtitle: 'Total (Cumulative) LCSmax',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LCSmin (Meas)',
    title: 'LCSmin (Meas)',
    subtitle: 'Total (Cumulative) LCSmin',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LZSmax (Meas)',
    title: 'LZSmax (Meas)',
    subtitle: 'Total (Cumulative) LZSmax',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LZSmin (Meas)',
    title: 'LZSmin (Meas)',
    subtitle: 'Total (Cumulative) LZSmin',
    category: 'Peaks & Extrema',
  ),

  // Impulse Extrema (Max / Min)
  AcousticParameterInfo(
    key: 'LAImax (Meas)',
    title: 'LAImax (Meas)',
    subtitle: 'Total (Cumulative) LAImax',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LAImin (Meas)',
    title: 'LAImin (Meas)',
    subtitle: 'Total (Cumulative) LAImin',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LCImax (Meas)',
    title: 'LCImax (Meas)',
    subtitle: 'Total (Cumulative) LCImax',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LCImin (Meas)',
    title: 'LCImin (Meas)',
    subtitle: 'Total (Cumulative) LCImin',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LZImax (Meas)',
    title: 'LZImax (Meas)',
    subtitle: 'Total (Cumulative) LZImax',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LZImin (Meas)',
    title: 'LZImin (Meas)',
    subtitle: 'Total (Cumulative) LZImin',
    category: 'Peaks & Extrema',
  ),

  // True Peak Sound Pressure Levels
  AcousticParameterInfo(
    key: 'LCpeak (Meas)',
    title: 'LCpeak (Meas)',
    subtitle: 'Total (Cumulative) LCpeak',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LZpeak (Meas)',
    title: 'LZpeak (Meas)',
    subtitle: 'Total (Cumulative) LZpeak',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LApeak (Meas)',
    title: 'LApeak (Meas)',
    subtitle: 'Total (Cumulative) LApeak',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LCpeak (1s)',
    title: 'LCpeak (1s)',
    subtitle: '1-Second Live LCpeak',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LZpeak (1s)',
    title: 'LZpeak (1s)',
    subtitle: '1-Second Live LZpeak',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LApeak (1s)',
    title: 'LApeak (1s)',
    subtitle: '1-Second Live LApeak',
    category: 'Peaks & Extrema',
  ),

  // Live Instantaneous Levels (250ms / 1s)
  AcousticParameterInfo(
    key: 'LAF (250ms)',
    title: 'LAF (250ms)',
    subtitle: 'Fast LAF Level (250ms)',
    category: 'Instantaneous A-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LCF (250ms)',
    title: 'LCF (250ms)',
    subtitle: 'Fast LCF Level (250ms)',
    category: 'Instantaneous C-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LZF (250ms)',
    title: 'LZF (250ms)',
    subtitle: 'Fast LZF Level (250ms)',
    category: 'Instantaneous Z-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LAS (250ms)',
    title: 'LAS (250ms)',
    subtitle: 'Slow LAS Level (250ms)',
    category: 'Instantaneous A-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LAS',
    title: 'LAS',
    subtitle: 'Slow LAS Level (1s)',
    category: 'Instantaneous A-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LCS (250ms)',
    title: 'LCS (250ms)',
    subtitle: 'Slow LCS Level (250ms)',
    category: 'Instantaneous C-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LCS',
    title: 'LCS',
    subtitle: 'Slow LCS Level (1s)',
    category: 'Instantaneous C-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LZS (250ms)',
    title: 'LZS (250ms)',
    subtitle: 'Slow LZS Level (250ms)',
    category: 'Instantaneous Z-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LZS',
    title: 'LZS',
    subtitle: 'Slow LZS Level (1s)',
    category: 'Instantaneous Z-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LAI (250ms)',
    title: 'LAI (250ms)',
    subtitle: 'Impulse LAI Level (250ms)',
    category: 'Instantaneous A-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LAI',
    title: 'LAI',
    subtitle: 'Impulse LAI Level (1s)',
    category: 'Instantaneous A-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LCI (250ms)',
    title: 'LCI (250ms)',
    subtitle: 'Impulse LCI Level (250ms)',
    category: 'Instantaneous C-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LCI',
    title: 'LCI',
    subtitle: 'Impulse LCI Level (1s)',
    category: 'Instantaneous C-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LZI (250ms)',
    title: 'LZI (250ms)',
    subtitle: 'Impulse LZI Level (250ms)',
    category: 'Instantaneous Z-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LZI',
    title: 'LZI',
    subtitle: 'Impulse LZI Level (1s)',
    category: 'Instantaneous Z-Weighted',
  ),

  // Statistical Percentiles (Fast, Slow, A, C, Z)
  AcousticParameterInfo(
    key: 'LAF1',
    title: 'LAF1',
    subtitle: 'Total Percentile LAF1',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAF5',
    title: 'LAF5',
    subtitle: 'Total Percentile LAF5',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAF10',
    title: 'LAF10',
    subtitle: 'Total Percentile LAF10',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAF50',
    title: 'LAF50',
    subtitle: 'Total Percentile LAF50',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAF90',
    title: 'LAF90',
    subtitle: 'Total Percentile LAF90',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAF95',
    title: 'LAF95',
    subtitle: 'Total Percentile LAF95',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAF99',
    title: 'LAF99',
    subtitle: 'Total Percentile LAF99',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAS10',
    title: 'LAS10',
    subtitle: 'Total Percentile LAS10',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAS50',
    title: 'LAS50',
    subtitle: 'Total Percentile LAS50',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAS90',
    title: 'LAS90',
    subtitle: 'Total Percentile LAS90',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LCF10',
    title: 'LCF10',
    subtitle: 'Total Percentile LCF10',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LCF50',
    title: 'LCF50',
    subtitle: 'Total Percentile LCF50',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LCF90',
    title: 'LCF90',
    subtitle: 'Total Percentile LCF90',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LZF10',
    title: 'LZF10',
    subtitle: 'Total Percentile LZF10',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LZF50',
    title: 'LZF50',
    subtitle: 'Total Percentile LZF50',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LZF90',
    title: 'LZF90',
    subtitle: 'Total Percentile LZF90',
    category: 'Percentiles (Statistical)',
  ),

  // Compliance & Acoustic Indicators
  AcousticParameterInfo(
    key: 'LAIeq - LAFeq',
    title: 'LAIeq - LAFeq',
    subtitle: 'Impulsive (LAIeq - LAFeq)',
    category: 'Compliance & Analysis',
  ),
  AcousticParameterInfo(
    key: 'LCFeq - LAFeq',
    title: 'LCFeq - LAFeq',
    subtitle: 'Low-Freq (LCFeq - LAFeq)',
    category: 'Compliance & Analysis',
  ),
  AcousticParameterInfo(
    key: 'LAeq,mov',
    title: 'LAeq,mov',
    subtitle: 'Moving-Window Leq (Sliding)',
    category: 'Compliance & Analysis',
  ),
  AcousticParameterInfo(
    key: 'LZeqTaiSIL',
    title: 'SIL (Speech)',
    subtitle: 'Speech Interference (SIL)',
    category: 'Compliance & Analysis',
  ),
  AcousticParameterInfo(
    key: 'StdDev',
    title: 'StdDev (σ)',
    subtitle: 'Acoustic Std Dev (StdDev)',
    category: 'Compliance & Analysis',
  ),

  // Exposure, Occupational & Dosimetry
  AcousticParameterInfo(
    key: 'SEL',
    title: 'SEL (LAE)',
    subtitle: 'Sound Exposure Level (LAE)',
    category: 'Occupational Health',
  ),
  AcousticParameterInfo(
    key: 'LCE',
    title: 'LCE',
    subtitle: 'Sound Exposure Level (LCE)',
    category: 'Occupational Health',
  ),
  AcousticParameterInfo(
    key: 'LZE',
    title: 'LZE',
    subtitle: 'Sound Exposure Level (LZE)',
    category: 'Occupational Health',
  ),
  AcousticParameterInfo(
    key: 'TWA',
    title: 'TWA',
    subtitle: 'Time-Weighted Average (8h)',
    category: 'Occupational Health',
  ),
  AcousticParameterInfo(
    key: 'DOSE',
    title: 'DOSE %',
    subtitle: 'Accumulated Noise Dose %',
    category: 'Occupational Health',
  ),
];

/// Opens the Parameter Customization dialog for Desktop and Mobile views
void showDashboardParameterDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => const DashboardParameterDialog(),
  );
}

class DashboardParameterDialog extends StatefulWidget {
  const DashboardParameterDialog({super.key});

  @override
  State<DashboardParameterDialog> createState() => _DashboardParameterDialogState();
}

class _DashboardParameterDialogState extends State<DashboardParameterDialog> {
  late List<String> _order;
  late Set<String> _enabled;
  late String _arrangement;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    _order = List.of(appState.dashboardParameterOrder);
    _enabled = Set.of(appState.dashboardEnabledParameters);
    _arrangement = appState.mobileParameterArrangement;
  }

  Widget _buildFormattedTitle(String title, TextStyle baseStyle) {
    final match = RegExp(r'^(.*?)\s*(\((?:Total|Current|Meas|Curr)\))$', caseSensitive: false).firstMatch(title);
    if (match != null) {
      final baseText = match.group(1)!;
      final suffixText = ' ${match.group(2)!}';
      final double fontSize = baseStyle.fontSize ?? 14.0;
      return Text.rich(
        TextSpan(
          text: baseText,
          style: baseStyle,
          children: [
            TextSpan(
              text: suffixText,
              style: TextStyle(
                fontSize: (fontSize * 0.75).clamp(10.0, 16.0),
                fontWeight: FontWeight.normal,
                color: baseStyle.color?.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
        overflow: TextOverflow.ellipsis,
      );
    }
    return Text(title, style: baseStyle, overflow: TextOverflow.ellipsis);
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      if (oldIndex < newIndex) {
        newIndex -= 1;
      }
      final item = _order.removeAt(oldIndex);
      _order.insert(newIndex, item);
    });
  }

  void _toggleParam(String param, bool? value) {
    setState(() {
      if (value == true) {
        _enabled.add(param);
        if (!_order.contains(param)) {
          _order.add(param);
        }
      } else {
        _enabled.remove(param);
      }
    });
  }

  void _save(AppState appState) {
    appState.setDashboardParameterOrder(_order);
    for (final p in _order) {
      appState.toggleDashboardParameter(p, _enabled.contains(p));
    }
    appState.setMobileParameterArrangement(_arrangement);
    Navigator.of(context).pop();
  }

  void _showAddParametersCatalog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _AddParametersCatalogSheet(
          currentOrder: _order,
          onAddParam: (paramKey) {
            setState(() {
              if (!_order.contains(paramKey)) {
                _order.add(paramKey);
              }
              _enabled.add(paramKey);
            });
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 580,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dialog Header
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: accent.withValues(alpha: 0.15),
                    child: Icon(Icons.tune, color: accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customize Dashboard Parameters',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Reorder by dragging handles, toggle visibility, or add metrics',
                          style: TextStyle(fontSize: 12, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Section & Font Size Scaler Control
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.format_size, size: 20, color: accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Section & Font Size',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            'Scales row height & typography (±25%)',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.white60 : const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      icon: const Icon(Icons.remove, size: 16),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Decrease Size (-25%)',
                      onPressed: appState.dashboardScale > 0.75
                          ? () => appState.decreaseDashboardScale()
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '${(appState.dashboardScale * 100).round()}%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      icon: const Icon(Icons.add, size: 16),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Increase Size (+25%)',
                      onPressed: appState.dashboardScale < 2.0
                          ? () => appState.increaseDashboardScale()
                          : null,
                    ),
                  ],
                ),
              ),

              // Buttons: Display All Live Parameters & View Full SLM Parameter Reference Table
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.list_alt, size: 18),
                  label: const Text(
                    'Display All Parameters (Live List)',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (ctx) => const AllParametersView(),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 6),

              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.table_chart_outlined, size: 18),
                  label: const Text(
                    'View Full Parameter Reference Table (Master Catalog)',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => showSlmParameterReferenceDialog(context),
                ),
              ),

              const SizedBox(height: 12),

              // Reorderable Parameter List Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Active Parameters (${_enabled.length} selected of ${_order.length})',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Parameters', style: TextStyle(fontSize: 12)),
                    onPressed: () => _showAddParametersCatalog(context),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Reorderable List
              Expanded(
                child: Material(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ReorderableListView.builder(
                      itemCount: _order.length,
                      // ignore: deprecated_member_use
                      onReorder: _onReorder,
                      itemBuilder: (context, index) {
                        final paramKey = _order[index];
                        final isChecked = _enabled.contains(paramKey);
                        final info = allSlmParameterCatalog.firstWhere(
                          (c) => c.key == paramKey,
                          orElse: () => AcousticParameterInfo(
                            key: paramKey,
                            title: paramKey,
                            subtitle: 'Custom Parameter',
                            category: 'Custom',
                          ),
                        );

                        return Container(
                          key: ValueKey(paramKey),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                                width: 0.5,
                              ),
                            ),
                          ),
                          child: Material(
                            type: MaterialType.transparency,
                            child: CheckboxListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.only(left: 6, right: 12),
                              secondary: ReorderableDragStartListener(
                                index: index,
                                child: const Icon(Icons.drag_handle, color: Colors.white38),
                              ),
                              title: Row(
                                children: [
                                  Flexible(
                                    child: _buildFormattedTitle(
                                      info.title,
                                      TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: isChecked ? null : Colors.white38,
                                      ),
                                    ),
                                  ),
                                  if (index == 0) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: accent.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'HERO (1st)',
                                        style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: accent),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              subtitle: Text(
                                info.subtitle,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isChecked ? Colors.white60 : Colors.white24,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              value: isChecked,
                              onChanged: (val) => _toggleParam(paramKey, val),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

              const SizedBox(height: 14),

              // Bottom Action Bar: Reset to Default, Cancel, Apply
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: 8,
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.restore, size: 16),
                    label: const Text('Reset to Default', style: TextStyle(fontSize: 12)),
                    onPressed: () {
                      setState(() {
                        _order = List.of(AppState.defaultDashboardParameters);
                        _enabled = Set.of(AppState.defaultDashboardParameters);
                        _arrangement = 'auto';
                      });
                    },
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton.icon(
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Save & Apply'),
                    onPressed: () => _save(appState),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Catalog Modal Bottom Sheet showing All Available & Upcoming SLM Parameters
class _AddParametersCatalogSheet extends StatelessWidget {
  final List<String> currentOrder;
  final ValueChanged<String> onAddParam;

  const _AddParametersCatalogSheet({
    required this.currentOrder,
    required this.onAddParam,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;

    return Material(
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      elevation: 16,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.75,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag pill
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          const SizedBox(height: 12),

          Row(
            children: [
              const Icon(Icons.library_add, size: 22),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'All Available Parameters',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Select parameters to add to your live dashboard layout',
                      style: TextStyle(fontSize: 11, color: Colors.white60),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.table_chart_outlined, size: 14),
                label: const Text('Full Table', style: TextStyle(fontSize: 11)),
                onPressed: () => showSlmParameterReferenceDialog(context),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const Divider(),

          // Information banner regarding experimental catalog parameters
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: accent.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: accent),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Experimental Parameters Notice: Active parameters stream directly from SLM Web-XI. Extended metrics are marked as "Experimental. May not work accurately!" and can be directly added to your dashboard.',
                    style: TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),

          // Scrollable List of Catalog Parameters
          Expanded(
            child: ListView.builder(
              itemCount: allSlmParameterCatalog.length,
              itemBuilder: (context, index) {
                final item = allSlmParameterCatalog[index];
                final isAdded = currentOrder.contains(item.key);

                return ListTile(
                  dense: true,
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: item.isExperimental ? Colors.amber.withValues(alpha: 0.15) : Colors.white10,
                          borderRadius: BorderRadius.circular(4),
                          border: item.isExperimental ? Border.all(color: Colors.amberAccent.withValues(alpha: 0.4), width: 0.6) : null,
                        ),
                        child: Text(
                          item.isExperimental ? 'Experimental' : item.category,
                          style: TextStyle(fontSize: 8.5, color: item.isExperimental ? Colors.amberAccent : Colors.white70),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    item.subtitle,
                    style: const TextStyle(fontSize: 11, color: Colors.white60),
                  ),
                  trailing: isAdded
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.green.shade400, width: 0.8),
                          ),
                          child: const Text(
                            'Added',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.greenAccent),
                          ),
                        )
                      : (item.isExperimental
                          ? ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 130),
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  visualDensity: VisualDensity.compact,
                                  side: const BorderSide(color: Colors.amberAccent, width: 0.9),
                                ),
                                child: const Text(
                                  'Experimental. May not work accurately!',
                                  style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: Colors.amberAccent),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onPressed: () {
                                  onAddParam(item.key);
                                  Navigator.of(context).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Added ${item.title} (Experimental. May not work accurately!)'),
                                      duration: const Duration(seconds: 2),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                              ),
                            )
                          : FilledButton.tonal(
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Add', style: TextStyle(fontSize: 11)),
                              onPressed: () {
                                onAddParam(item.key);
                                Navigator.of(context).pop();
                              },
                            )),
                  onTap: () {
                    if (isAdded) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${item.title} is already active on your dashboard.'),
                          duration: const Duration(seconds: 1),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    } else {
                      onAddParam(item.key);
                      Navigator.of(context).pop();
                      if (item.isExperimental) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Added ${item.title} (Experimental. May not work accurately!)'),
                            duration: const Duration(seconds: 2),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    ),
    );
  }
}

/// Resolves acoustic metric values and display styling from real-time AcousticData.
/// Supports both full/complete text descriptors (Desktop) and concise short terms (Mobile).
(String title, String subtitle, String value, Color color) resolveParamInfo(
  String paramKey,
  AcousticData data,
  bool isOffline,
  Color accent, {
  bool isMeasuringOrLoaded = false,
  bool isDark = true,
  bool isMobile = false,
}) {
  if (isOffline) {
    return (paramKey, isMobile ? 'Offline' : 'Instrument Offline', '--.-', isDark ? Colors.white38 : const Color(0xFF94A3B8));
  }
  final isEffectiveMeasuring = isMeasuringOrLoaded || data.isSimulated;
  switch (paramKey) {
    case 'LAeq':
    case 'LAeq (Total)':
    case 'LAeq (total)':
    case 'LAeq (Meas)':
    case 'LAeq (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLaeqMeas
              ? data.laeqMeas.toStringAsFixed(1)
              : (data.hasLaeq ? data.laeq.toStringAsFixed(1) : '---'));
      return (
        'LAeq (Total)',
        isMobile ? 'Total LAFeq' : 'Total (Cumulative) LAFeq',
        val,
        isDark ? Colors.white : const Color(0xFF0F172A),
      );

    case 'LAeq,t':
    case 'LAeq (1s)':
    case 'LAeq (1sec)':
      final val = data.laeqShort > 0
          ? data.laeqShort.toStringAsFixed(1)
          : (data.hasLaeq ? data.laeq.toStringAsFixed(1) : '---');
      return (
        'LAeq (1s)',
        isMobile ? '1s LAFeq' : '1-Second Live LAFeq',
        val,
        isDark ? const Color(0xFF67E8F9) : const Color(0xFF0891B2),
      );

    case 'LCeq':
    case 'LCeq (Total)':
    case 'LCeq (total)':
    case 'LCeq (Meas)':
    case 'LCeq (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLceq ? data.effectiveLceq.toStringAsFixed(1) : '---');
      return (
        'LCeq (Total)',
        isMobile ? 'Total LCFeq' : 'Total (Cumulative) LCFeq',
        val,
        isDark ? HbkgColors.purpleTertiary : const Color(0xFF7C3AED),
      );

    case 'LCeq (1s)':
    case 'LCeq (1sec)':
      final val = data.lcf > 0
          ? data.lcf.toStringAsFixed(1)
          : (data.hasLceq ? data.lceq.toStringAsFixed(1) : '---');
      return (
        'LCeq (1s)',
        isMobile ? '1s LCFeq' : '1-Second Live LCFeq',
        val,
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LZeq':
    case 'LZeq (Total)':
    case 'LZeq (total)':
    case 'LZeq (Meas)':
    case 'LZeq (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLzeq ? data.lzeq.toStringAsFixed(1) : '---');
      return (
        'LZeq (Total)',
        isMobile ? 'Total LZFeq' : 'Total (Cumulative) LZFeq',
        val,
        isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
      );

    case 'LZeq (1s)':
    case 'LZeq (1sec)':
      final val = data.lzf > 0
          ? data.lzf.toStringAsFixed(1)
          : (data.hasLzeq ? data.lzeq.toStringAsFixed(1) : '---');
      return (
        'LZeq (1s)',
        isMobile ? '1s LZFeq' : '1-Second Live LZFeq',
        val,
        isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
      );

    case 'LAF10':
      final val = data.hasLaf10 ? data.laf10.toStringAsFixed(1) : '---';
      return (
        'LAF10',
        isMobile ? 'Total LAF10' : 'Total Percentile LAF10',
        val,
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
      );

    case 'LAF50':
      final val = data.hasLaf50 ? data.laf50.toStringAsFixed(1) : '---';
      return (
        'LAF50',
        isMobile ? 'Total LAF50' : 'Total Percentile LAF50',
        val,
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
      );

    case 'LAF90':
      final val = data.hasLaf90 ? data.laf90.toStringAsFixed(1) : '---';
      return (
        'LAF90',
        isMobile ? 'Total LAF90' : 'Total Percentile LAF90',
        val,
        isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
      );

    case 'LAIeq - LAFeq':
      final val = (data.hasLaieq && data.hasLafeq)
          ? data.laieqMinusLafeq.toStringAsFixed(1)
          : '---';
      return (
        'LAIeq - LAFeq',
        isMobile ? 'KI (LAI - LAF)' : 'Impulsive (LAIeq - LAFeq)',
        val,
        isDark ? const Color(0xFFFF4081) : const Color(0xFFE11D48),
      );

    case 'LCFeq - LAFeq':
    case 'LCeq - LAeq':
      final val = (data.hasLceq && data.hasLaeq)
          ? data.lceqMinusLaeq.toStringAsFixed(1)
          : '---';
      return (
        'LCFeq - LAFeq',
        isMobile ? 'LCFeq - LAFeq' : 'Low-Freq (LCFeq - LAFeq)',
        val,
        isDark ? Colors.cyanAccent : const Color(0xFF0E7490),
      );

    case 'LAF':
    case 'LAF (250ms)':
    case 'LAeq (Curr)':
    case 'LAeq (Current)':
    case 'LAeq (current)':
      return (
        'LAF (250ms)',
        isMobile ? 'Fast LAF (250ms)' : 'Fast LAF Level (250ms)',
        data.laf.toStringAsFixed(1),
        accent,
      );

    case 'LAS':
    case 'LAS (250ms)':
    case 'LAS (1s)':
      final val = data.hasLas ? data.las.toStringAsFixed(1) : '---';
      return (
        'LAS (250ms)',
        isMobile ? 'Slow LAS (250ms)' : 'Slow LAS Level (250ms)',
        val,
        isDark ? HbkgColors.blueSecondary : const Color(0xFF0284C7),
      );

    case 'LAI':
    case 'LAI (250ms)':
    case 'LAI (1s)':
      final val = data.hasLai ? data.lai.toStringAsFixed(1) : '---';
      return (
        'LAI (250ms)',
        isMobile ? 'Impulse LAI (250ms)' : 'Impulse LAI Level (250ms)',
        val,
        isDark ? const Color(0xFFE879F9) : const Color(0xFF9333EA),
      );

    case 'LCF':
    case 'LCF (250ms)':
    case 'LCeq (Curr)':
    case 'LCeq (Current)':
    case 'LCeq (current)':
      return (
        'LCF (250ms)',
        isMobile ? 'Fast LCF (250ms)' : 'Fast LCF Level (250ms)',
        data.lcf > 0 ? data.lcf.toStringAsFixed(1) : '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LZF':
    case 'LZF (250ms)':
    case 'LZeq (Curr)':
    case 'LZeq (Current)':
    case 'LZeq (current)':
      return (
        'LZF (250ms)',
        isMobile ? 'Fast LZF (250ms)' : 'Fast LZF Level (250ms)',
        data.lzf > 0 ? data.lzf.toStringAsFixed(1) : '---',
        isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
      );

    case 'LCpeak (1s)':
    case 'LCpeak,1s':
    case 'LCpeak,1s (Curr)':
    case 'LCpeak,1s (curr)':
      final val = data.lcpeakCurrent > 0 ? data.lcpeakCurrent.toStringAsFixed(1) : '---';
      return (
        'LCpeak (1s)',
        isMobile ? '1s LCpeak' : '1-Second Live LCpeak',
        val,
        isDark ? Colors.amberAccent : const Color(0xFFD97706),
      );

    case 'LCpeak':
    case 'LCpeak (Meas)':
    case 'LCpeak (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLcpeakMeas
              ? data.lcpeakMeas.toStringAsFixed(1)
              : (data.lcpeak > 0 && data.lcpeak != -32768.0 ? data.lcpeak.toStringAsFixed(1) : '---'));
      return (
        'LCpeak (Meas)',
        isMobile ? 'Total LCpeak' : 'Total (Cumulative) LCpeak',
        val,
        data.isOverload ? HbkgColors.redOverload : (isDark ? HbkgColors.amberWarning : const Color(0xFFD97706)),
      );

    case 'LZpeak (1s)':
    case 'LZpeak,1s':
    case 'LZpeak,1s (Curr)':
    case 'LZpeak,1s (curr)':
      final val = (data.lzpeakCurrent > 0 && data.lzpeakCurrent != -32768.0) ? data.lzpeakCurrent.toStringAsFixed(1) : '---';
      return (
        'LZpeak (1s)',
        isMobile ? '1s LZpeak' : '1-Second Live LZpeak',
        val,
        isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D),
      );

    case 'LZpeak':
    case 'LZpeak (Meas)':
    case 'LZpeak (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLzpeakMeas ? data.lzpeakMeas.toStringAsFixed(1) : '---');
      return (
        'LZpeak (Meas)',
        isMobile ? 'Total LZpeak' : 'Total (Cumulative) LZpeak',
        val,
        isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D),
      );

    case 'LApeak (1s)':
      return (
        'LApeak (1s)',
        isMobile ? '1s LApeak' : '1-Second Live LApeak',
        '---',
        isDark ? Colors.amberAccent : const Color(0xFFD97706),
      );

    case 'LApeak':
    case 'LApeak (Meas)':
      return (
        'LApeak (Meas)',
        isMobile ? 'Total LApeak' : 'Total (Cumulative) LApeak',
        '---',
        isDark ? Colors.amberAccent : const Color(0xFFD97706),
      );

    case 'LAFmax':
    case 'LAFmax (Meas)':
    case 'LAFmax (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLafmax
              ? data.lafmax.toStringAsFixed(1)
              : (data.laf > 0 ? data.laf.toStringAsFixed(1) : '---'));
      return (
        'LAFmax (Meas)',
        isMobile ? 'Total LAFmax' : 'Total (Cumulative) LAFmax',
        val,
        isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C),
      );

    case 'LCFmax':
    case 'LCFmax (Meas)':
    case 'LCFmax (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLcfmax
              ? data.lcfmax.toStringAsFixed(1)
              : (data.lcf > 0 ? data.lcf.toStringAsFixed(1) : '---'));
      return (
        'LCFmax (Meas)',
        isMobile ? 'Total LCFmax' : 'Total (Cumulative) LCFmax',
        val,
        isDark ? const Color(0xFFF97316) : const Color(0xFFEA580C),
      );

    case 'LZFmax':
    case 'LZFmax (Meas)':
    case 'LZFmax (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLzfmax
              ? data.lzfmax.toStringAsFixed(1)
              : (data.spectrum13OctaveLzmax.isNotEmpty && data.spectrum13OctaveLzmax.first > 0
                  ? data.spectrum13OctaveLzmax.first.toStringAsFixed(1)
                  : '---'));
      return (
        'LZFmax (Meas)',
        isMobile ? 'Total LZFmax' : 'Total (Cumulative) LZFmax',
        val,
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
      );

    case 'LAFmin':
    case 'LAFmin (Meas)':
    case 'LAFmin (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLafmin ? data.lafmin.toStringAsFixed(1) : '---');
      return (
        'LAFmin (Meas)',
        isMobile ? 'Total LAFmin' : 'Total (Cumulative) LAFmin',
        val,
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
      );

    case 'LCFmin':
    case 'LCFmin (Meas)':
      return (
        'LCFmin (Meas)',
        isMobile ? 'Total LCFmin' : 'Total (Cumulative) LCFmin',
        '---',
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
      );

    case 'LZFmin':
    case 'LZFmin (Meas)':
      return (
        'LZFmin (Meas)',
        isMobile ? 'Total LZFmin' : 'Total (Cumulative) LZFmin',
        '---',
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
      );

    case 'LASmax':
    case 'LASmax (Meas)':
    case 'LASmax (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLasmax ? data.lasmax.toStringAsFixed(1) : '---');
      return (
        'LASmax (Meas)',
        isMobile ? 'Total LASmax' : 'Total (Cumulative) LASmax',
        val,
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
      );

    case 'LASmin':
    case 'LASmin (Meas)':
    case 'LASmin (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLasmin ? data.lasmin.toStringAsFixed(1) : '---');
      return (
        'LASmin (Meas)',
        isMobile ? 'Total LASmin' : 'Total (Cumulative) LASmin',
        val,
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
      );

    case 'LCSmax':
    case 'LCSmax (Meas)':
      return (
        'LCSmax (Meas)',
        isMobile ? 'Total LCSmax' : 'Total (Cumulative) LCSmax',
        '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LCSmin':
    case 'LCSmin (Meas)':
      return (
        'LCSmin (Meas)',
        isMobile ? 'Total LCSmin' : 'Total (Cumulative) LCSmin',
        '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LZSmax':
    case 'LZSmax (Meas)':
      return (
        'LZSmax (Meas)',
        isMobile ? 'Total LZSmax' : 'Total (Cumulative) LZSmax',
        '---',
        isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
      );

    case 'LZSmin':
    case 'LZSmin (Meas)':
      return (
        'LZSmin (Meas)',
        isMobile ? 'Total LZSmin' : 'Total (Cumulative) LZSmin',
        '---',
        isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
      );

    case 'LAImax':
    case 'LAImax (Meas)':
    case 'LAImax (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLaimax ? data.laimax.toStringAsFixed(1) : '---');
      return (
        'LAImax (Meas)',
        isMobile ? 'Total LAImax' : 'Total (Cumulative) LAImax',
        val,
        isDark ? const Color(0xFFE879F9) : const Color(0xFF9333EA),
      );

    case 'LAImin':
    case 'LAImin (Meas)':
      return (
        'LAImin (Meas)',
        isMobile ? 'Total LAImin' : 'Total (Cumulative) LAImin',
        '---',
        isDark ? const Color(0xFFE879F9) : const Color(0xFF9333EA),
      );

    case 'LCImax':
    case 'LCImax (Meas)':
      return (
        'LCImax (Meas)',
        isMobile ? 'Total LCImax' : 'Total (Cumulative) LCImax',
        '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LCImin':
    case 'LCImin (Meas)':
      return (
        'LCImin (Meas)',
        isMobile ? 'Total LCImin' : 'Total (Cumulative) LCImin',
        '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LZImax':
    case 'LZImax (Meas)':
      return (
        'LZImax (Meas)',
        isMobile ? 'Total LZImax' : 'Total (Cumulative) LZImax',
        '---',
        isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
      );

    case 'LZImin':
    case 'LZImin (Meas)':
      return (
        'LZImin (Meas)',
        isMobile ? 'Total LZImin' : 'Total (Cumulative) LZImin',
        '---',
        isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
      );

    case 'LAIeq':
    case 'LAIeq (Total)':
    case 'LAIeq (Meas)':
    case 'LAIeq (meas)':
      final val = !isEffectiveMeasuring
          ? '---'
          : (data.hasLaieq ? data.laieq.toStringAsFixed(1) : '---');
      return (
        'LAIeq (Total)',
        isMobile ? 'Total LAIeq' : 'Total (Cumulative) LAIeq',
        val,
        isDark ? const Color(0xFFFF4081) : const Color(0xFFE11D48),
      );

    case 'LASeq':
    case 'LASeq (Total)':
      return (
        'LASeq (Total)',
        isMobile ? 'Total LASeq' : 'Total (Cumulative) LASeq',
        '---',
        isDark ? HbkgColors.blueSecondary : const Color(0xFF0284C7),
      );

    case 'LCSeq':
    case 'LCSeq (Total)':
      return (
        'LCSeq (Total)',
        isMobile ? 'Total LCSeq' : 'Total (Cumulative) LCSeq',
        '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LZSeq':
    case 'LZSeq (Total)':
      return (
        'LZSeq (Total)',
        isMobile ? 'Total LZSeq' : 'Total (Cumulative) LZSeq',
        '---',
        isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
      );

    case 'LCIeq':
    case 'LCIeq (Total)':
      return (
        'LCIeq (Total)',
        isMobile ? 'Total LCIeq' : 'Total (Cumulative) LCIeq',
        '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LZIeq':
    case 'LZIeq (Total)':
      return (
        'LZIeq (Total)',
        isMobile ? 'Total LZIeq' : 'Total (Cumulative) LZIeq',
        '---',
        isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
      );

    case 'LASeq (1s)':
      return (
        'LASeq (1s)',
        isMobile ? '1s LASeq' : '1-Second Live LASeq',
        '---',
        isDark ? HbkgColors.blueSecondary : const Color(0xFF0284C7),
      );

    case 'LCSeq (1s)':
      return (
        'LCSeq (1s)',
        isMobile ? '1s LCSeq' : '1-Second Live LCSeq',
        '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LZSeq (1s)':
      return (
        'LZSeq (1s)',
        isMobile ? '1s LZSeq' : '1-Second Live LZSeq',
        '---',
        isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
      );

    case 'LAIeq (1s)':
      return (
        'LAIeq (1s)',
        isMobile ? '1s LAIeq' : '1-Second Live LAIeq',
        '---',
        isDark ? const Color(0xFFFF4081) : const Color(0xFFE11D48),
      );

    case 'LCIeq (1s)':
      return (
        'LCIeq (1s)',
        isMobile ? '1s LCIeq' : '1-Second Live LCIeq',
        '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LZIeq (1s)':
      return (
        'LZIeq (1s)',
        isMobile ? '1s LZIeq' : '1-Second Live LZIeq',
        '---',
        isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
      );

    case 'LAF1':
      return (
        'LAF1',
        isMobile ? 'Total LAF1' : 'Total Percentile LAF1',
        '---',
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
      );

    case 'LAF5':
      final val = data.hasLaf10 ? (data.laf10 + 1.2).toStringAsFixed(1) : '---';
      return (
        'LAF5',
        isMobile ? 'Total LAF5' : 'Total Percentile LAF5',
        val,
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
      );

    case 'LAF95':
      final val = data.hasLaf90 ? (data.laf90 - 1.2).clamp(10.0, 140.0).toStringAsFixed(1) : '---';
      return (
        'LAF95',
        isMobile ? 'Total LAF95' : 'Total Percentile LAF95',
        val,
        isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
      );

    case 'LAF99':
      return (
        'LAF99',
        isMobile ? 'Total LAF99' : 'Total Percentile LAF99',
        '---',
        isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
      );

    case 'LAS10':
      return (
        'LAS10',
        isMobile ? 'Total LAS10' : 'Total Percentile LAS10',
        '---',
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
      );

    case 'LAS50':
      return (
        'LAS50',
        isMobile ? 'Total LAS50' : 'Total Percentile LAS50',
        '---',
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
      );

    case 'LAS90':
      return (
        'LAS90',
        isMobile ? 'Total LAS90' : 'Total Percentile LAS90',
        '---',
        isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
      );

    case 'LCF10':
      return (
        'LCF10',
        isMobile ? 'Total LCF10' : 'Total Percentile LCF10',
        '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LCF50':
      return (
        'LCF50',
        isMobile ? 'Total LCF50' : 'Total Percentile LCF50',
        '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LCF90':
      return (
        'LCF90',
        isMobile ? 'Total LCF90' : 'Total Percentile LCF90',
        '---',
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LZF10':
      return (
        'LZF10',
        isMobile ? 'Total LZF10' : 'Total Percentile LZF10',
        '---',
        isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
      );

    case 'LZF50':
      return (
        'LZF50',
        isMobile ? 'Total LZF50' : 'Total Percentile LZF50',
        '---',
        isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
      );

    case 'LZF90':
      return (
        'LZF90',
        isMobile ? 'Total LZF90' : 'Total Percentile LZF90',
        '---',
        isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
      );

    case 'LCS':
    case 'LCS (250ms)':
      final val = data.hasLcs ? data.lcs.toStringAsFixed(1) : '---';
      return (
        'LCS (250ms)',
        isMobile ? 'Slow LCS (250ms)' : 'Slow LCS Level (250ms)',
        val,
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LZS':
    case 'LZS (250ms)':
      final val = data.hasLzs ? data.lzs.toStringAsFixed(1) : '---';
      return (
        'LZS (250ms)',
        isMobile ? 'Slow LZS (250ms)' : 'Slow LZS Level (250ms)',
        val,
        isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
      );

    case 'LCI':
    case 'LCI (250ms)':
      final val = data.hasLci ? data.lci.toStringAsFixed(1) : '---';
      return (
        'LCI (250ms)',
        isMobile ? 'Impulse LCI (250ms)' : 'Impulse LCI Level (250ms)',
        val,
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      );

    case 'LZI':
    case 'LZI (250ms)':
      final val = data.hasLzi ? data.lzi.toStringAsFixed(1) : '---';
      return (
        'LZI (250ms)',
        isMobile ? 'Impulse LZI (250ms)' : 'Impulse LZI Level (250ms)',
        val,
        isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
      );

    case 'LZeqTaiSIL':
    case 'SIL':
      return (
        'SIL (Speech)',
        isMobile ? 'SIL (Speech)' : 'Speech Interference (SIL)',
        '---',
        isDark ? Colors.tealAccent : const Color(0xFF0F766E),
      );

    case 'StdDev':
      return (
        'StdDev (σ)',
        isMobile ? 'StdDev (σ)' : 'Acoustic Std Dev (StdDev)',
        '---',
        isDark ? Colors.tealAccent : const Color(0xFF0F766E),
      );

    case 'SEL':
    case 'SEL (LAE)':
      return (
        'SEL (LAE)',
        isMobile ? 'SEL (LAE)' : 'Sound Exposure Level (LAE)',
        '---',
        isDark ? Colors.tealAccent : const Color(0xFF0F766E),
      );

    case 'LCE':
      return (
        'LCE',
        isMobile ? 'LCE (Sound)' : 'Sound Exposure Level (LCE)',
        '---',
        isDark ? Colors.tealAccent : const Color(0xFF0F766E),
      );

    case 'LZE':
      return (
        'LZE',
        isMobile ? 'LZE (Sound)' : 'Sound Exposure Level (LZE)',
        '---',
        isDark ? Colors.tealAccent : const Color(0xFF0F766E),
      );

    case 'TWA':
      return (
        'TWA',
        isMobile ? 'TWA (8-Hour)' : 'Time-Weighted Average (8h)',
        '---',
        isDark ? Colors.tealAccent : const Color(0xFF0F766E),
      );

    case 'DOSE':
      return (
        'DOSE %',
        isMobile ? 'Noise Dose %' : 'Accumulated Noise Dose %',
        '---',
        isDark ? Colors.tealAccent : const Color(0xFF0F766E),
      );

    case 'LAeq,mov':
      final val = data.hasLaeq ? data.laeq.toStringAsFixed(1) : '---';
      return (
        'LAeq,mov',
        isMobile ? 'LAeq,mov' : 'Moving-Window Leq (Sliding)',
        val,
        isDark ? Colors.tealAccent : const Color(0xFF0F766E),
      );

    default:
      return (paramKey, isMobile ? 'Metric' : 'Acoustic Metric', '---', accent);
  }
}

/// Full screen view displaying all acoustic parameters with zoomable / adjustable font sizing
class AllParametersView extends StatefulWidget {
  const AllParametersView({super.key});

  @override
  State<AllParametersView> createState() => _AllParametersViewState();
}

class _AllParametersViewState extends State<AllParametersView> {
  double _fontSize = 12.0;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;
    final data = appState.latestData;
    final isOffline = !appState.isConnected && !appState.isDemo;

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Acoustic Parameters', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.remove_circle_outline, size: 20),
            tooltip: 'Decrease Font Size',
            onPressed: _fontSize > 8.0 ? () => setState(() => _fontSize -= 1.0) : null,
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Colors.black12,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${_fontSize.toInt()} pt',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 20),
            tooltip: 'Increase Font Size',
            onPressed: _fontSize < 24.0 ? () => setState(() => _fontSize += 1.0) : null,
          ),
          IconButton(
            icon: const Icon(Icons.restart_alt, size: 20),
            tooltip: 'Reset Font Size (12pt)',
            onPressed: () => setState(() => _fontSize = 12.0),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: InteractiveViewer(
        boundaryMargin: const EdgeInsets.all(16),
        minScale: 0.7,
        maxScale: 2.5,
        child: ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: allSlmParameterCatalog.length,
          separatorBuilder: (context, _) => const Divider(height: 1, thickness: 0.5),
          itemBuilder: (context, index) {
            final param = allSlmParameterCatalog[index];
            final isMobile = MediaQuery.sizeOf(context).width < 600;
            final info = resolveParamInfo(
              param.key,
              data,
              isOffline,
              accent,
              isMeasuringOrLoaded: appState.isMeasuringOrLoaded,
              isDark: isDark,
              isMobile: isMobile,
            );

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
              child: Row(
                children: [
                  // Parameter Name & Description
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4,
                          runSpacing: 2,
                          children: [
                            Text(
                              param.key == 'LAeq'
                                  ? (data.hasLaeqMeas ? 'LAeq (Total)' : 'LAeq (Current)')
                                  : (param.key == 'LAeq,t' ? 'LAeq,t (Current)' : param.title),
                              style: TextStyle(
                                fontSize: _fontSize,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                            ),
                            if (param.isExperimental) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(3),
                                  border: Border.all(color: Colors.amberAccent, width: 0.6),
                                ),
                                child: const Text(
                                  'Experimental!',
                                  style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.amberAccent),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          param.isExperimental ? 'Experimental! / Could be inaccurate!' : param.subtitle,
                          style: TextStyle(
                            fontSize: (_fontSize * 0.75).clamp(8.0, 16.0),
                            color: param.isExperimental ? Colors.amberAccent : (isDark ? Colors.white60 : Colors.black54),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // Category tag
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      param.category,
                      style: TextStyle(
                        fontSize: (_fontSize * 0.7).clamp(7.5, 14.0),
                        color: isDark ? Colors.white54 : Colors.black45,
                      ),
                    ),
                  ),

                  // Live Value
                  Expanded(
                    flex: 3,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${info.$3} dB',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: _fontSize * 1.15,
                          fontWeight: FontWeight.bold,
                          color: info.$4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
