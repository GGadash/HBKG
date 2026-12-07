import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/models/time_history_models.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';

class HistorySettingsDialog extends StatefulWidget {
  final LoggingTimeInterval? currentInterval;
  final HistoryViewportSpan currentSpan;
  final HistoryDbScaleMode currentDbScale;
  final bool markersAbovePlot;
  final ValueChanged<LoggingTimeInterval>? onIntervalChanged;
  final ValueChanged<HistoryViewportSpan> onSpanChanged;
  final ValueChanged<HistoryDbScaleMode> onDbScaleChanged;
  final ValueChanged<bool> onMarkersPositionChanged;

  const HistorySettingsDialog({
    super.key,
    this.currentInterval,
    required this.currentSpan,
    required this.currentDbScale,
    required this.markersAbovePlot,
    this.onIntervalChanged,
    required this.onSpanChanged,
    required this.onDbScaleChanged,
    required this.onMarkersPositionChanged,
  });

  @override
  State<HistorySettingsDialog> createState() => _HistorySettingsDialogState();
}

class _HistorySettingsDialogState extends State<HistorySettingsDialog> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late HistoryPauseMode _pauseMode;
  late bool _showPauseBreakLine;
  late bool _autoSave;
  late HistoryViewportSpan _selectedSpan;
  late HistoryDbScaleMode _selectedDbScale;
  late bool _markersAbove;

  // Selected channel in Style customizer
  String _selectedChannel = 'live_laf';

  final List<({String id, String label})> _channels = const [
    // Total (SLM Hardware Certified)
    (id: 'total_slm_laeq', label: 'LAeq [SLM] (Hardware Leq Reference Line)'),
    (id: 'total_slm_lceq', label: 'LCeq [SLM] (Hardware Leq Reference Line)'),
    (id: 'total_slm_lzeq', label: 'LZeq [SLM] (Hardware Leq Reference Line)'),
    (id: 'total_slm_lafmax', label: 'LAFmax [SLM] (Hardware Max Hold)'),
    (id: 'total_slm_lcfmax', label: 'LCFmax [SLM] (Hardware Max Hold)'),
    (id: 'total_slm_lzfmax', label: 'LZFmax [SLM] (Hardware Max Hold)'),
    (id: 'total_slm_lcpeak', label: 'LCpeak [SLM] (Hardware Peak Hold)'),

    // Total (Calc Internal Linear Energy Integration)
    (id: 'total_calc_laeq', label: 'LAeq [Calc] (Workstation Energy Integration)'),
    (id: 'total_calc_lceq', label: 'LCeq [Calc] (Workstation Energy Integration)'),
    (id: 'total_calc_lzeq', label: 'LZeq [Calc] (Workstation Energy Integration)'),
    (id: 'total_calc_lafmax', label: 'LAFmax [Calc] (Running Max Hold)'),
    (id: 'total_calc_lcfmax', label: 'LCFmax [Calc] (Running Max Hold)'),
    (id: 'total_calc_lzfmax', label: 'LZFmax [Calc] (Running Max Hold)'),
    (id: 'total_calc_lcpeak', label: 'LCpeak [Calc] (Running Peak Hold)'),

    // Live Dynamic Curves (Fast, Slow, Impulse, 1s Peak)
    (id: 'live_laf', label: 'LAF (Live Fast Level A)'),
    (id: 'live_lcf', label: 'LCF (Live Fast Level C)'),
    (id: 'live_lzf', label: 'LZF (Live Fast Level Z)'),
    (id: 'live_las', label: 'LAS (Live Slow Level A)'),
    (id: 'live_lcs', label: 'LCS (Live Slow Level C)'),
    (id: 'live_lzs', label: 'LZS (Live Slow Level Z)'),
    (id: 'live_lai', label: 'LAI (Live Impulse Level A)'),
    (id: 'live_lci', label: 'LCI (Live Impulse Level C)'),
    (id: 'live_lzi', label: 'LZI (Live Impulse Level Z)'),
    (id: 'live_lcpeak_1s', label: 'LCpeak,1s (1s Rolling Peak C)'),

    // Extended / Optional Channels (Deselected by default)
    (id: 'live_c_minus_a', label: 'C-A (Low-Frequency Noise Differential: LCF - LAF)'),

    // Backward compatibility aliases
    (id: 'total_laeq', label: 'LAeq (Total Reference Line - Legacy)'),
    (id: 'total_lceq', label: 'LCeq (Total Reference Line - Legacy)'),
    (id: 'total_lzeq', label: 'LZeq (Total Reference Line - Legacy)'),
  ];

  static const List<Color> _palettePresets = [
    Color(0xFFDC2626), // Red
    Color(0xFFEF4444), // Light Red
    Color(0xFFE11D48), // Rose Red (LAS)
    Color(0xFFDB2777), // Magenta Rose (LAI)
    Color(0xFFEC4899), // Vivid Fuchsia-Pink (Calc LAeq)
    Color(0xFFF97316), // Orange
    Color(0xFFF59E0B), // Amber
    Color(0xFF16A34A), // Green
    Color(0xFF22C55E), // Light Green
    Color(0xFF10B981), // Emerald
    Color(0xFF06B6D4), // Cyan
    Color(0xFF2563EB), // Blue
    Color(0xFF3B82F6), // Light Blue
    Color(0xFF8B5CF6), // Purple
    Color(0xFFFFFFFF), // White
    Color(0xFF94A3B8), // Slate
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    final appState = context.read<AppState>();
    _pauseMode = appState.timeHistoryPauseMode;
    _showPauseBreakLine = appState.timeHistoryShowPauseBreakLine;
    _autoSave = appState.timeHistoryAutoSave;
    _selectedSpan = widget.currentSpan;
    _selectedDbScale = widget.currentDbScale;
    _markersAbove = widget.markersAbovePlot;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appState = context.watch<AppState>();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 660),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Row(
                children: [
                  const Icon(Icons.settings_suggest_rounded, color: HbkgColors.greenLive, size: 22),
                  const SizedBox(width: 10),
                  const Text(
                    'Time History / Log Settings',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: HbkgColors.greenLive,
              unselectedLabelColor: isDark ? Colors.white60 : Colors.black54,
              indicatorColor: HbkgColors.greenLive,
              tabs: const [
                Tab(icon: Icon(Icons.pause_circle_outline, size: 18), text: 'Pause & Display'),
                Tab(icon: Icon(Icons.palette_outlined, size: 18), text: 'Trace Styles'),
                Tab(icon: Icon(Icons.info_outline, size: 18), text: 'Parameters & Info'),
                Tab(icon: Icon(Icons.save_outlined, size: 18), text: 'Defaults & Storage'),
              ],
            ),
            const Divider(height: 1),

            // Tab Content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildPauseAndDisplayTab(context, appState, isDark),
                  _buildTraceStylesTab(context, appState, isDark),
                  _buildParametersAndInfoTab(context, appState, isDark),
                  _buildDefaultsAndStorageTab(context, appState, isDark),
                ],
              ),
            ),

            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: PAUSE & DISPLAY
  // ---------------------------------------------------------------------------
  Widget _buildPauseAndDisplayTab(BuildContext context, AppState appState, bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        const Text(
          'Pause Logging Behavior',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
        ),
        const SizedBox(height: 4),
        Text(
          'Choose how the time axis behaves when logging is paused and later resumed:',
          style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white70 : Colors.black87),
        ),
        const SizedBox(height: 8),

        Card(
          child: Column(
            children: [
              RadioListTile<HistoryPauseMode>(
                value: HistoryPauseMode.showGap,
                groupValue: _pauseMode,
                title: const Text('Show Timeline Gap', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                subtitle: const Text(
                  'Wall clock keeps running. Waveform leaves a blank unplotted gap during pause.',
                  style: TextStyle(fontSize: 11),
                ),
                onChanged: (mode) {
                  if (mode != null) {
                    setState(() => _pauseMode = mode);
                    appState.setTimeHistoryPauseMode(mode);
                  }
                },
              ),
              const Divider(height: 1),
              RadioListTile<HistoryPauseMode>(
                value: HistoryPauseMode.continuous,
                groupValue: _pauseMode,
                title: const Text('Continuous (Exclude Pause Duration)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                subtitle: const Text(
                  'Timer halts during pause. When resumed, new data points connect directly where left off.',
                  style: TextStyle(fontSize: 11),
                ),
                onChanged: (mode) {
                  if (mode != null) {
                    setState(() => _pauseMode = mode);
                    appState.setTimeHistoryPauseMode(mode);
                  }
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
        SwitchListTile(
          value: _showPauseBreakLine,
          title: const Text('Draw Vertical Break Line on Pause', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          subtitle: const Text(
            'Displays an amber dashed line with "❚❚ PAUSE" annotation where recording resumed.',
            style: TextStyle(fontSize: 11),
          ),
          onChanged: (val) {
            setState(() => _showPauseBreakLine = val);
            appState.setTimeHistoryShowPauseBreakLine(val);
          },
        ),

        const SizedBox(height: 14),
        const Text(
          'Pause Gap Waveform Bridging',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
        ),
        const SizedBox(height: 4),
        Text(
          'Choose whether the logged curve connects across a pause interval or leaves the area blank:',
          style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white70 : Colors.black87),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              RadioListTile<bool>(
                value: false,
                groupValue: appState.timeHistoryConnectPauseGap,
                title: const Text('Keep Blank / Disconnected (Default)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                subtitle: const Text(
                  'Leaves pause periods completely empty without connecting lines. Total acoustic energy integration strictly considers active logged time.',
                  style: TextStyle(fontSize: 11),
                ),
                onChanged: (val) {
                  if (val != null) {
                    appState.setTimeHistoryConnectPauseGap(val);
                  }
                },
              ),
              const Divider(height: 1),
              RadioListTile<bool>(
                value: true,
                groupValue: appState.timeHistoryConnectPauseGap,
                title: const Text('Connect Line Across Gap', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                subtitle: const Text(
                  'Draws a continuous line connecting the point prior to pause to the first point after resume.',
                  style: TextStyle(fontSize: 11),
                ),
                onChanged: (val) {
                  if (val != null) {
                    appState.setTimeHistoryConnectPauseGap(val);
                  }
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        const Text(
          'Missing Data & Dropouts Gap Handling',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
        ),
        const SizedBox(height: 4),
        Text(
          'Configure waveform behavior when an acoustic channel experiences transient packet loss or unlogged sentinels:',
          style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white70 : Colors.black87),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              RadioListTile<HistoryMissingDataMode>(
                value: HistoryMissingDataMode.keepEmpty,
                groupValue: appState.timeHistoryMissingDataMode,
                title: const Text('Keep Empty / Blank Gap (Default)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                subtitle: const Text(
                  'Trace breaks cleanly across missing data without plunging to 0 dB (0 dB is acoustic silence, 20 µPa).',
                  style: TextStyle(fontSize: 11),
                ),
                onChanged: (val) {
                  if (val != null) {
                    appState.setTimeHistoryMissingDataMode(val);
                  }
                },
              ),
              const Divider(height: 1),
              RadioListTile<HistoryMissingDataMode>(
                value: HistoryMissingDataMode.connectLines,
                groupValue: appState.timeHistoryMissingDataMode,
                title: const Text('Connect Lines Across Gap', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                subtitle: const Text(
                  'Bridges a straight line between the last valid sample and the recovery sample.',
                  style: TextStyle(fontSize: 11),
                ),
                onChanged: (val) {
                  if (val != null) {
                    appState.setTimeHistoryMissingDataMode(val);
                  }
                },
              ),
              const Divider(height: 1),
              RadioListTile<HistoryMissingDataMode>(
                value: HistoryMissingDataMode.holdPrevious,
                groupValue: appState.timeHistoryMissingDataMode,
                title: const Text('Hold Last Valid Value', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                subtitle: const Text(
                  'Holds the prior valid reading across the gap to prevent dropouts during continuous logging.',
                  style: TextStyle(fontSize: 11),
                ),
                onChanged: (val) {
                  if (val != null) {
                    appState.setTimeHistoryMissingDataMode(val);
                  }
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        const Text(
          'Timeline & Marker Ribbons Placement',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
        ),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Below Timeline Axis')),
            ButtonSegment(value: true, label: Text('Above Plot Canvas')),
          ],
          selected: {_markersAbove},
          onSelectionChanged: (set) {
            if (set.isNotEmpty) {
              setState(() => _markersAbove = set.first);
              widget.onMarkersPositionChanged(set.first);
            }
          },
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: TRACE STYLES & APPEARANCE (Per-Trace Customizer)
  // ---------------------------------------------------------------------------
  Widget _buildTraceStylesTab(BuildContext context, AppState appState, bool isDark) {
    final currentStyle = appState.getTraceStyle(_selectedChannel);

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Row(
          children: [
            const Text('Select Acoustic Trace: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedChannel,
                    isDense: true,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
                    items: _channels.map((ch) {
                      final style = appState.getTraceStyle(ch.id);
                      return DropdownMenuItem(
                        value: ch.id,
                        child: Row(
                          children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: style.color, shape: BoxShape.circle)),
                            const SizedBox(width: 8),
                            Text(ch.label),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedChannel = val);
                    },
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),
        // Color Picker Section
        const Text('1. Line Color', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final col in _palettePresets)
              InkWell(
                onTap: () {
                  appState.setTraceStyle(_selectedChannel, currentStyle.copyWith(color: col));
                  setState(() {});
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: col,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: currentStyle.color.value == col.value ? Colors.white : Colors.black26,
                      width: currentStyle.color.value == col.value ? 2.5 : 1.0,
                    ),
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: 16),
        // Thickness Section (3 levels)
        const Text('2. Line Thickness', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        SegmentedButton<TraceThickness>(
          segments: const [
            ButtonSegment(value: TraceThickness.thin, label: Text('Thin (1.2px)')),
            ButtonSegment(value: TraceThickness.medium, label: Text('Medium (2.2px)')),
            ButtonSegment(value: TraceThickness.thick, label: Text('Thick (3.5px)')),
          ],
          selected: {currentStyle.thickness},
          onSelectionChanged: (set) {
            if (set.isNotEmpty) {
              appState.setTraceStyle(_selectedChannel, currentStyle.copyWith(thickness: set.first));
              setState(() {});
            }
          },
        ),

        const SizedBox(height: 16),
        // Line Style Section (Solid, Dashed, Dotted)
        const Text('3. Line Style', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        SegmentedButton<TraceLineStyle>(
          segments: const [
            ButtonSegment(value: TraceLineStyle.solid, label: Text('Solid (—)')),
            ButtonSegment(value: TraceLineStyle.dashed, label: Text('Dashed (-- )')),
            ButtonSegment(value: TraceLineStyle.dotted, label: Text('Dotted (···)')),
          ],
          selected: {currentStyle.style},
          onSelectionChanged: (set) {
            if (set.isNotEmpty) {
              appState.setTraceStyle(_selectedChannel, currentStyle.copyWith(style: set.first));
              setState(() {});
            }
          },
        ),

        const SizedBox(height: 16),
        // Smoothness Section (Sharp, Smooth, Spline)
        const Text('4. Waveform Smoothness', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        SegmentedButton<TraceSmoothness>(
          segments: const [
            ButtonSegment(value: TraceSmoothness.sharp, label: Text('Normal / Sharp')),
            ButtonSegment(value: TraceSmoothness.smooth, label: Text('Smooth (0.2)')),
            ButtonSegment(value: TraceSmoothness.spline, label: Text('Spline (0.35)')),
          ],
          selected: {currentStyle.smoothness},
          onSelectionChanged: (set) {
            if (set.isNotEmpty) {
              appState.setTraceStyle(_selectedChannel, currentStyle.copyWith(smoothness: set.first));
              setState(() {});
            }
          },
        ),

        const SizedBox(height: 18),
        // Live Sample Preview Box
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? Colors.black26 : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
          ),
          child: Row(
            children: [
              const Text('Trace Preview:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              const SizedBox(width: 12),
              Expanded(
                child: CustomPaint(
                  size: const Size(double.infinity, 20),
                  painter: _TracePreviewPainter(currentStyle),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
        // Reset to Defaults Button
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            icon: const Icon(Icons.restore, size: 15),
            label: const Text('Reset All Trace Styles to Default', style: TextStyle(fontSize: 11)),
            onPressed: () async {
              await appState.resetTraceStylesToDefault();
              if (mounted) setState(() {});
            },
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 3: PARAMETERS & METROLOGICAL INFO
  // ---------------------------------------------------------------------------
  Widget _buildParametersAndInfoTab(BuildContext context, AppState appState, bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        // 1. Mandatory Scientific & Metrological Advisory Banner
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: HbkgColors.amberWarning.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: HbkgColors.amberWarning.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.info_outline, color: HbkgColors.amberWarning, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Internal Calculation vs. Certified SLM Values',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: HbkgColors.amberWarning),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '• Official SLM Mode: When an active measurement is running on the hardware sound level meter or an SLM project (.bkc) is loaded, cumulative metrics (LAeq, LCpeak, LAFmax) are certified and evaluated directly by the SLM DSP coprocessor at full 51.2 kHz ADC bandwidth.\n\n'
                '• App Log Mode (Internal Calculation): During App Logging in Live Standby, cumulative metrics are computed internally by the workstation/phone via linear energy integration across 250ms samples. While closely matching steady noise (±0.2 dB), calculated values may deviate in rapidly fluctuating or impulsive noise. They must not be taken as legal/certified sound measurement values. Always use the SLM\'s official measurement mode for certified compliance.',
                style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black87, height: 1.35),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 2. Instrument Setup & Channel Mapping Advisory
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF2563EB).withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF2563EB).withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Color(0xFF3B82F6), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Advisory Notice: Channel Mapping & Instrument Setup',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF3B82F6)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Some acoustic parameters may not be mapped or enabled in the current instrument setup/profile. Check and verify instrument configuration (A/C/Z weightings, Fast/Slow detectors, and 1s peak holds) before relying on specific channels.',
                style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black87, height: 1.35),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        const Text(
          'Parameter Nomenclature & Standards',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
        ),
        const SizedBox(height: 4),
        Text(
          'International acoustic standards and long descriptors for plotted channels:',
          style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white70 : Colors.black87),
        ),
        const SizedBox(height: 8),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Column(
              children: [
                _buildParameterInfoRow('Total (SLM)', 'Certified Hardware Cumulative Metrics', 'Direct DSP integration from HBK 2255 / 2245 hardware meter across 100% of raw audio energy. Available during active SLM measurement or loaded project file.', isDark),
                const Divider(height: 12),
                _buildParameterInfoRow('Total (Calc)', 'Workstation Linear Energy Integration', 'Calculated by app using Leq = 10*log10(Σ 10^(Li/10)*Δti / Σ Δti). Strictly integrates active logged points, excluding paused intervals.', isDark),
                const Divider(height: 12),
                _buildParameterInfoRow('LAF', 'Fast A-Weighted Level (250ms cadence)', 'Exponential detector with time constant tau = 125 ms. Responds rapidly to speech, traffic fly-bys, and fluctuating noise (IEC 61672-1).', isDark),
                const Divider(height: 12),
                _buildParameterInfoRow('LCF', 'Fast C-Weighted Level (250ms cadence)', 'Exponential detector with tau = 125 ms with flat low-frequency response down to 31.5 Hz for bass, engine, and rumble assessment.', isDark),
                const Divider(height: 12),
                _buildParameterInfoRow('LZF', 'Fast Z-Weighted Level (250ms cadence)', 'Exponential detector with tau = 125 ms with unweighted flat frequency response (10 Hz - 20 kHz) representing unaltered sound pressure.', isDark),
                const Divider(height: 12),
                _buildParameterInfoRow('LAS', 'Slow A-Weighted Level (250ms cadence)', 'Exponential detector with time constant tau = 1000 ms (1s). Heavily damped for steady background noise surveys and environmental compliance.', isDark),
                const Divider(height: 12),
                _buildParameterInfoRow('LCS', 'Slow C-Weighted Level (250ms cadence)', 'Exponential detector with tau = 1000 ms (1s) and C-weighting for steady low-frequency noise assessment.', isDark),
                const Divider(height: 12),
                _buildParameterInfoRow('LZS', 'Slow Z-Weighted Level (250ms cadence)', 'Exponential detector with tau = 1000 ms (1s) and flat unweighted response for engineering analysis.', isDark),
                const Divider(height: 12),
                _buildParameterInfoRow('LAI', 'Impulse A-Weighted Level', 'Asymmetric detector with tau_rise = 35 ms and tau_decay = 1500 ms for transient impact sounds.', isDark),
                const Divider(height: 12),
                _buildParameterInfoRow('LCpeak,1s', '1-Second Rolling Peak Level', 'Highest instantaneous peak sound pressure with rise time < 50 µs over the latest 1s window (IEC 61672-1).', isDark),
                const Divider(height: 12),
                _buildParameterInfoRow('C-A', 'LCF - LAF (Optional)', 'Low-Frequency Noise Differential (DIN 45680 / ISO 1996). Values ≥ 15 dB indicate structural low-frequency prominence.', isDark),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),
        const Text(
          'Data Gaps & Missing Values Metrology',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
        ),
        const SizedBox(height: 4),
        Text(
          'How pause breaks, packet losses, and disabled channels are handled on the timeline:',
          style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white70 : Colors.black87),
        ),
        const SizedBox(height: 8),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• Pause Gaps: When logging is paused, the elapsed duration is excluded from cumulative Leq calculations. The display leaves a clean blank gap (or connects lines if configured in Tab 1) without distorting total acoustic energy.',
                  style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black87, height: 1.35),
                ),
                const SizedBox(height: 6),
                Text(
                  '• Missing Telemetry & Wi-Fi Dropouts: If a channel is unconfigured on the instrument or experiences transient packet loss, the SLM outputs sentinel values (-32768) or temporary zeros. In physical acoustics, 0.0 dB is acoustic silence (20 µPa), which is physically impossible in ambient room noise (~50 dB). The app leaves these intervals empty by default, avoiding false plunging spikes.',
                  style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black87, height: 1.35),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),
        const Text(
          'Extended Channels (Optional / Deselected by Default)',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
        ),
        const SizedBox(height: 4),
        Text(
          'Additional secondary acoustic channels available for specialized environmental investigation:',
          style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white70 : Colors.black87),
        ),
        const SizedBox(height: 8),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Column(
              children: [
                _buildExtendedChannelTile('LAFmax,1s', 'Rolling 1-second maximum Fast level', isDark),
                const Divider(height: 10),
                _buildExtendedChannelTile('LAFmin,1s', 'Rolling 1-second minimum Fast level (ambient floor)', isDark),
                const Divider(height: 10),
                _buildExtendedChannelTile('LCFmax,1s', 'Rolling 1-second maximum C-weighted Fast level', isDark),
                const Divider(height: 10),
                _buildExtendedChannelTile('LZFmax,1s', 'Rolling 1-second maximum unweighted Fast level', isDark),
                const Divider(height: 10),
                _buildExtendedChannelTile('LAIeq,1s - LAFeq,1s', 'Impulsive Prominence Indicator KI (ISO 1996-2)', isDark),
                const Divider(height: 10),
                _buildExtendedChannelTile('C-A', 'LCF - LAF: Low-Frequency Noise Differential (DIN 45680 / ISO 1996)', isDark),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildParameterInfoRow(String shortLabel, String longLabel, String description, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 78,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: HbkgColors.greenLive.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            shortLabel,
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(longLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(description, style: TextStyle(fontSize: 10, color: isDark ? Colors.white60 : Colors.black54)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExtendedChannelTile(String name, String desc, bool isDark) {
    return Row(
      children: [
        const Icon(Icons.tune, size: 14, color: Colors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              Text(desc, style: TextStyle(fontSize: 9.5, color: isDark ? Colors.white60 : Colors.black54)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Text('Optional', style: TextStyle(fontSize: 9.5, color: Colors.grey)),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 4: DEFAULTS & STORAGE
  // ---------------------------------------------------------------------------
  Widget _buildDefaultsAndStorageTab(BuildContext context, AppState appState, bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        const Text(
          'Default Plot Settings',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
        ),
        const SizedBox(height: 12),

        // Default Viewport Span
        Row(
          children: [
            const Text('Default Viewport Span: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const Spacer(),
            DropdownButton<HistoryViewportSpan>(
              value: _selectedSpan,
              isDense: true,
              items: HistoryViewportSpan.values.map((s) {
                return DropdownMenuItem(value: s, child: Text(s.label));
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedSpan = val);
                  widget.onSpanChanged(val);
                }
              },
            ),
          ],
        ),

        const Divider(height: 20),
        // Default dB Scale
        Row(
          children: [
            const Text('Vertical dB Scale: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const Spacer(),
            DropdownButton<HistoryDbScaleMode>(
              value: _selectedDbScale,
              isDense: true,
              items: HistoryDbScaleMode.values.map((m) {
                return DropdownMenuItem(value: m, child: Text(m.label));
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedDbScale = val);
                  widget.onDbScaleChanged(val);
                }
              },
            ),
          ],
        ),

        const SizedBox(height: 20),
        const Text(
          'Storage & Archive Location',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Target Directory: <WorkingFolder>/history-saved/',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
              ),
              const SizedBox(height: 4),
              Text(
                '${appState.defaultWorkingFolder}\\history-saved',
                style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace', color: Colors.grey),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.folder_open, size: 14),
                label: const Text('Open Archive Folder', style: TextStyle(fontSize: 11)),
                onPressed: () async {
                  await StorageService.openFolder(
                    '${appState.defaultWorkingFolder}\\history-saved',
                  );
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
        SwitchListTile(
          value: _autoSave,
          title: const Text('Auto-Save Completed Logs to Disk', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          subtitle: const Text(
            'Automatically archives in-memory sessions on Stop or mode change without manual export.',
            style: TextStyle(fontSize: 11),
          ),
          onChanged: (val) {
            setState(() => _autoSave = val);
            appState.setTimeHistoryAutoSave(val);
          },
        ),
      ],
    );
  }
}

class _TracePreviewPainter extends CustomPainter {
  final TraceStyleConfig style;

  _TracePreviewPainter(this.style);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = style.color
      ..strokeWidth = style.thickness.width
      ..style = PaintingStyle.stroke;

    final path = Path();
    final midY = size.height / 2;
    path.moveTo(0, midY);

    if (style.smoothness == TraceSmoothness.sharp) {
      path.lineTo(size.width * 0.25, midY - 6);
      path.lineTo(size.width * 0.50, midY + 6);
      path.lineTo(size.width * 0.75, midY - 4);
      path.lineTo(size.width, midY);
    } else {
      path.cubicTo(
        size.width * 0.25,
        midY - 8,
        size.width * 0.75,
        midY + 8,
        size.width,
        midY,
      );
    }

    if (style.style == TraceLineStyle.solid) {
      canvas.drawPath(path, paint);
    } else {
      // Draw dashed/dotted path approximation for preview
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TracePreviewPainter oldDelegate) => true;
}
