import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/models/acoustic_data.dart';
import '../../../core/models/slm_state.dart';
import '../../../core/models/marker_model.dart';
import '../../../core/session/session_manager.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import '../../common/adjustable_split_view.dart';
import '../../metadata/metadata_dialog.dart';

/// Mobile-optimized Sound Level Meter Dashboard.
///
/// Ergonomically designed for one-handed field operation on Android 10+ devices.
/// Features:
/// 1. Vertically adjustable split view with touch pill handle & snap points.
/// 2. Ultra-readable live digital acoustic readout with thumb-selectable weightings.
/// 3. Real-time gradient level bar meter (20–140 dB).
/// 4. Thumb-zone measurement control bar (Start / Pause / Stop / Wake).
/// 5. Live 1/3-octave mini spectrum preview with quick navigation.
/// 6. Fast acoustic event marker pills (M1 Ambient, M2 Residual, M3 Background, M4 Exclude).
/// 7. Progressive disclosure collapsible cards for secondary acoustic metrics.
class MobileDashboardView extends StatefulWidget {
  final VoidCallback? onNavigateToFrequency;
  final ValueNotifier<bool>? extendRangeNotifier;

  const MobileDashboardView({
    super.key,
    this.onNavigateToFrequency,
    this.extendRangeNotifier,
  });

  @override
  State<MobileDashboardView> createState() => _MobileDashboardViewState();
}

class _MobileDashboardViewState extends State<MobileDashboardView> {
  // Primary metric displayed on large digital readout
  // Options: 'LAF', 'LAeq,t', 'LAS', 'LAI', 'LCF', 'LZF', 'LAeq (Meas)'
  String _selectedMetric = 'LAF';
  late bool _extendRange;

  @override
  void initState() {
    super.initState();
    _extendRange = widget.extendRangeNotifier?.value ?? false;
    widget.extendRangeNotifier?.addListener(_onExtendRangeChanged);
  }

  void _onExtendRangeChanged() {
    if (mounted && widget.extendRangeNotifier != null) {
      setState(() => _extendRange = widget.extendRangeNotifier!.value);
    }
  }

  @override
  void dispose() {
    widget.extendRangeNotifier?.removeListener(_onExtendRangeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final sessionManager = context.watch<SessionManager>();
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final data = appState.latestData;

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return AdjustableSplitView(
            direction: Axis.vertical,
            initialRatio: 0.46,
            minRatio: 0.22,
            maxRatio: 0.80,
            dividerSize: 22.0,
            firstChild: _buildTopHudPane(
              context,
              appState,
              sessionManager,
              accent,
              data,
            ),
            secondChild: _buildBottomDetailsPane(
              context,
              appState,
              sessionManager,
              accent,
              data,
            ),
          );
        },
      ),
    );
  }

  // ===========================================================================
  // TOP SECTION: Primary Live Acoustic HUD & Thumb-Zone Controls
  // ===========================================================================

  Widget _buildTopHudPane(
    BuildContext context,
    AppState appState,
    SessionManager sessionManager,
    Color accent,
    AcousticData data,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOffline = appState.isOffline;
    final levelValue = _resolveMetricValue(data, isOffline);
    final (metricTitle, metricSubtitle) = _resolveMetricLabels();

    return Container(
      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Compact Header: Status, Battery, Measurement Badge, Wake/ID
          _buildCompactStatusBar(context, appState, accent),

          const SizedBox(height: 6),

          // 2. Main Large Digital Sound Level Readout
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Metric Label & Overload / Under-Range Badges
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          metricTitle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: accent,
                          ),
                        ),
                      ),
                      if (data.isOverload)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: HbkgColors.redOverload,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'OVERLOAD',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        )
                      else if (data.isUnderRange)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: HbkgColors.amberWarning,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'UNDERRANGE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        )
                      else
                        Text(
                          metricSubtitle,
                          style: TextStyle(
                            fontSize: 10,
                            color: HbkgColors.adaptiveTextSecondary(context),
                          ),
                        ),
                    ],
                  ),

                  const Spacer(),

                  // Big Numeric Display
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          levelValue,
                          style: TextStyle(
                            fontSize: 54,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.0,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: isOffline ? Colors.white38 : (data.isOverload ? HbkgColors.redOverload : accent),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'dB',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: HbkgColors.adaptiveTextSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Responsive dB Bar Meter
                  _buildMiniLevelBar(context, data.laf, accent, isOffline),
                ],
              ),
            ),
          ),

          const SizedBox(height: 6),

          // 3. Horizontal Metric Quick-Selector Chips
          SizedBox(
            height: 32,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildMetricChip('LAF', 'Fast A'),
                  _buildMetricChip('LAeq,t', 'Leq,t'),
                  _buildMetricChip('LAS', 'Slow A'),
                  _buildMetricChip('LCF', 'Fast C'),
                  _buildMetricChip('LZF', 'Flat Z'),
                  _buildMetricChip('LAeq', 'LAeq Meas'),
                ],
              ),
            ),
          ),

          const SizedBox(height: 6),

          // 4. Ergonomic Thumb-Zone Measurement Controls
          _buildThumbMeasurementControls(context, appState, sessionManager, accent),
        ],
      ),
    );
  }

  Widget _buildCompactStatusBar(
    BuildContext context,
    AppState appState,
    Color accent,
  ) {
    final isConnected = appState.isConnected;
    final isDemo = appState.isDemo;

    return Row(
      children: [
        // Status indicator dot
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isConnected
                ? Colors.greenAccent
                : (isDemo ? Colors.amberAccent : Colors.redAccent),
          ),
        ),
        const SizedBox(width: 6),
        // Device info
        Expanded(
          child: Text(
            isConnected
                ? '${appState.deviceInfo.model} #${appState.deviceInfo.serialNumber}'
                : (isDemo ? 'Demo Simulation' : 'Offline / No SLM'),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        // Battery
        if (isConnected) ...[
          Icon(
            appState.deviceInfo.batteryPercent <= 20
                ? Icons.battery_alert
                : Icons.battery_charging_full,
            size: 14,
            color: appState.deviceInfo.batteryPercent <= 20
                ? Colors.redAccent
                : Colors.greenAccent,
          ),
          const SizedBox(width: 2),
          Text(
            '${appState.deviceInfo.batteryPercent}%',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 8),
        ],
        // SLM State Chip
        _buildSlmStateBadge(appState),
        const SizedBox(width: 6),
        // Quick Wake / ID Button
        IconButton(
          icon: const Icon(Icons.flash_on, size: 16, color: Colors.amberAccent),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          tooltip: 'Wake SLM & Identify Front LED',
          onPressed: isConnected
              ? () async {
                  await appState.identifyDevice();
                  if (context.mounted) {
                    StorageService.showNotification(
                      context,
                      'SLM: Wake & Identify command executed',
                      icon: Icons.check_circle_outline,
                      color: Colors.greenAccent,
                    );
                  }
                }
              : null,
        ),
      ],
    );
  }

  Widget _buildSlmStateBadge(AppState appState) {
    final state = appState.slmState;
    String label = 'STOPPED';
    Color color = Colors.grey;

    if (appState.isOffline) {
      label = 'OFFLINE';
      color = Colors.redAccent;
    } else if (state == SlmMeasurementState.measuring || state == SlmMeasurementState.running) {
      label = 'MEASURING';
      color = Colors.greenAccent;
    } else if (state == SlmMeasurementState.paused) {
      label = 'PAUSED';
      color = Colors.amberAccent;
    } else if (state == SlmMeasurementState.activated) {
      label = 'LIVE';
      color = Colors.cyanAccent;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.6), width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildMetricChip(String metricKey, String shortLabel) {
    final isSelected = _selectedMetric == metricKey;
    final accent = Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.only(right: 6.0),
      child: ChoiceChip(
        label: Text(
          shortLabel,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        selected: isSelected,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        selectedColor: accent.withValues(alpha: 0.25),
        onSelected: (_) => setState(() => _selectedMetric = metricKey),
      ),
    );
  }

  Widget _buildMiniLevelBar(
    BuildContext context,
    double level,
    Color accent,
    bool isOffline,
  ) {
    final min = _extendRange ? 0.0 : 20.0;
    final max = 140.0;
    final clamped = isOffline ? min : level.clamp(min, max);
    final ratio = (clamped - min) / (max - min);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 10,
            child: Stack(
              children: [
                Container(color: Colors.black26),
                FractionallySizedBox(
                  widthFactor: ratio,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          accent,
                          ratio > 0.5 ? HbkgColors.amberWarning : accent,
                          ratio > 0.8 ? HbkgColors.redOverload : HbkgColors.amberWarning,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${min.toInt()} dB', style: const TextStyle(fontSize: 9, color: Colors.grey)),
            Text('${((min + max) / 2).toInt()} dB', style: const TextStyle(fontSize: 9, color: Colors.grey)),
            Text('140 dB', style: const TextStyle(fontSize: 9, color: Colors.grey)),
          ],
        ),
      ],
    );
  }

  Widget _buildThumbMeasurementControls(
    BuildContext context,
    AppState appState,
    SessionManager sessionManager,
    Color accent,
  ) {
    final isMeasuring = appState.slmState == SlmMeasurementState.measuring ||
        appState.slmState == SlmMeasurementState.running;
    final isPaused = appState.slmState == SlmMeasurementState.paused;
    final isKeypadArmed = appState.isKeypadArmed;

    return Row(
      children: [
        // Keypad Arm Guard Toggle
        IconButton(
          icon: Icon(
            isKeypadArmed ? Icons.lock_open : Icons.lock,
            size: 18,
            color: isKeypadArmed ? Colors.greenAccent : Colors.amberAccent,
          ),
          tooltip: isKeypadArmed ? 'Keypad Armed' : 'Keypad Locked (Tap to Arm)',
          onPressed: () {
            if (appState.isKeypadArmed) {
              appState.disarmKeypad();
            } else {
              appState.armKeypad();
            }
          },
        ),
        const SizedBox(width: 4),

        // Start / Run Button
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: isMeasuring ? Colors.grey.shade700 : Colors.green.shade600,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.play_arrow, size: 18),
            label: const Text('Start', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            onPressed: isKeypadArmed && !isMeasuring
                ? () async {
                    await appState.startPauseMeasurement();
                    if (sessionManager.loggingState != LoggingState.logging) {
                      sessionManager.startLogging();
                    }
                  }
                : null,
          ),
        ),
        const SizedBox(width: 6),

        // Pause / Resume Button
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: isPaused ? Colors.blue.shade600 : Colors.amber.shade700,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: Icon(isPaused ? Icons.play_arrow : Icons.pause, size: 18),
            label: Text(
              isPaused ? 'Resume' : 'Pause',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            onPressed: isKeypadArmed && (isMeasuring || isPaused)
                ? () async {
                    await appState.startPauseMeasurement();
                    if (isPaused) {
                      sessionManager.resumeLogging();
                    } else {
                      sessionManager.pauseLogging();
                    }
                  }
                : null,
          ),
        ),
        const SizedBox(width: 6),

        // Stop Button
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: isMeasuring || isPaused ? Colors.red.shade700 : Colors.grey.shade700,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.stop, size: 18),
            label: const Text('Stop', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            onPressed: isKeypadArmed && (isMeasuring || isPaused)
                ? () async {
                    await appState.stopMeasurement();
                    sessionManager.stopLogging();
                    if (context.mounted) {
                      StorageService.showNotification(
                        context,
                        'Measurement Stopped. Ready to save or review.',
                        icon: Icons.check_circle_outline,
                        color: Colors.greenAccent,
                      );
                    }
                  }
                : null,
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // BOTTOM SECTION: Mini-Spectrum, Event Markers & Progressive Disclosure Tiles
  // ===========================================================================

  Widget _buildBottomDetailsPane(
    BuildContext context,
    AppState appState,
    SessionManager sessionManager,
    Color accent,
    AcousticData data,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Live 1/3-Octave Spectrum Quick Card
          _buildSpectrumMiniCard(context, appState, accent, data),

          const SizedBox(height: 10),

          // 2. Acoustic Event Markers Thumb-Tagging Bar
          _buildAcousticMarkersSection(context, appState),

          const SizedBox(height: 10),

          // 3. Collapsible Card: Integrating Cumulative Leq & Balance
          _buildIntegratingMetricsCard(context, data, accent, appState.isOffline),

          const SizedBox(height: 8),

          // 4. Collapsible Card: Extrema & Peak Sound Levels
          _buildPeakMetricsCard(context, data, accent, appState.isOffline),

          const SizedBox(height: 8),

          // 5. Collapsible Card: Live Time-Weighted Levels (Fast, Slow, Impulse)
          _buildTimeWeightedMetricsCard(context, data, accent, appState.isOffline),

          const SizedBox(height: 8),

          // 6. Collapsible Card: Project Metadata & Geolocation
          _buildProjectMetadataCard(context, appState),
        ],
      ),
    );
  }

  Widget _buildSpectrumMiniCard(
    BuildContext context,
    AppState appState,
    Color accent,
    AcousticData data,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final spectrum = data.spectrum13OctaveLzf;

    return Card(
      child: InkWell(
        onTap: widget.onNavigateToFrequency,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.graphic_eq, size: 18, color: accent),
                      const SizedBox(width: 8),
                      const Text(
                        '1/3-Octave Live Spectrum',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      appState.dataProvenance,
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: accent),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Mini Bar Canvas
              SizedBox(
                height: 52,
                width: double.infinity,
                child: CustomPaint(
                  painter: _MiniSpectrumPainter(
                    spectrum: spectrum,
                    accentColor: accent,
                    isDark: isDark,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Mode: ${appState.frequencyMode.name.toUpperCase()} (6.3 Hz – 20 kHz)',
                    style: TextStyle(fontSize: 10, color: HbkgColors.adaptiveTextSecondary(context)),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Open Full Report',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: accent),
                      ),
                      Icon(Icons.arrow_forward_ios, size: 10, color: accent),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAcousticMarkersSection(BuildContext context, AppState appState) {
    final engine = appState.markerEngine;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bookmark_border, size: 16, color: Colors.amberAccent),
                    SizedBox(width: 6),
                    Text(
                      'Acoustic Event Markers',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Text(
                  '${engine.markers.length} Tagged',
                  style: TextStyle(fontSize: 10, color: HbkgColors.adaptiveTextSecondary(context)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _buildMarkerButton(context, engine, MarkerCategory.m1, engine.getLabel(MarkerCategory.m1), MarkerCategory.m1.color),
                _buildMarkerButton(context, engine, MarkerCategory.m2, engine.getLabel(MarkerCategory.m2), MarkerCategory.m2.color),
                _buildMarkerButton(context, engine, MarkerCategory.m3, engine.getLabel(MarkerCategory.m3), MarkerCategory.m3.color),
                _buildMarkerButton(context, engine, MarkerCategory.exclude, engine.getLabel(MarkerCategory.exclude), MarkerCategory.exclude.color),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMarkerButton(
    BuildContext context,
    MarkerEngine engine,
    MarkerCategory category,
    String label,
    Color color,
  ) {
    final isActive = engine.isCategoryActive(category);

    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () {
        engine.toggleMarker(category);
        setState(() {});
        StorageService.showNotification(
          context,
          isActive ? 'Stopped marker: $label' : 'Started marker: $label (Buffering active)',
          icon: Icons.bookmark,
          color: color,
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? color.withValues(alpha: 0.35) : color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isActive ? color : color.withValues(alpha: 0.4),
            width: isActive ? 1.5 : 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? Colors.white : color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntegratingMetricsCard(
    BuildContext context,
    AcousticData data,
    Color accent,
    bool isOffline,
  ) {
    return Card(
      child: ExpansionTile(
        initiallyExpanded: true,
        leading: Icon(Icons.show_chart, color: accent, size: 20),
        title: const Text(
          'Integrating Cumulative Leq',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
        subtitle: const Text('Cumulative exposure across measurement', style: TextStyle(fontSize: 10)),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAeq (Meas)',
                  isOffline ? '--.-' : (data.hasLaeqMeas ? data.laeqMeas.toStringAsFixed(1) : '---'),
                  'A-Weighted Cumulative Eq',
                  accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LCeq (Meas)',
                  isOffline ? '--.-' : (data.hasLceq ? data.effectiveLceq.toStringAsFixed(1) : '---'),
                  'C-Weighted Cumulative Eq',
                  HbkgColors.purpleTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LZeq (Meas)',
                  isOffline ? '--.-' : (data.hasLzeq ? data.lzeq.toStringAsFixed(1) : '---'),
                  'Flat Z-Weighted Cumulative Eq',
                  Colors.amberAccent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LCeq - LAeq',
                  isOffline ? '--.-' : ((data.hasLceq && data.hasLaeq) ? data.lceqMinusLaeq.toStringAsFixed(1) : '---'),
                  'Low Frequency Balance',
                  Colors.cyanAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAIeq - LAFeq',
                  isOffline ? '--.-' : ((data.hasLaieq && data.hasLafeq) ? data.laieqMinusLafeq.toStringAsFixed(1) : '---'),
                  'Impulsive Prominence (KI)',
                  const Color(0xFFFF4081),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAeq,t (Curr)',
                  isOffline ? '--.-' : data.laeqShort.toStringAsFixed(1),
                  'Short-Term Sub-Interval Eq',
                  const Color(0xFF67E8F9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPeakMetricsCard(
    BuildContext context,
    AcousticData data,
    Color accent,
    bool isOffline,
  ) {
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.flash_on, color: Colors.amberAccent, size: 20),
        title: const Text(
          'Extrema & Peak Sound Levels',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
        subtitle: const Text('Peak hold & maximum recorded levels', style: TextStyle(fontSize: 10)),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LCpeak,1s (Curr)',
                  isOffline ? '--.-' : data.lcpeakCurrent.toStringAsFixed(1),
                  'Live Short-Term 1s Peak',
                  Colors.amberAccent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LCpeak (Meas)',
                  isOffline ? '--.-' : (data.hasLcpeakMeas ? data.lcpeakMeas.toStringAsFixed(1) : '---'),
                  'Cumulative Measurement Peak',
                  data.isOverload ? HbkgColors.redOverload : Colors.amberAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LZpeak (Meas)',
                  isOffline ? '--.-' : (data.lzpeak > 0 && data.lzpeak != -32768.0 ? data.lzpeak.toStringAsFixed(1) : '---'),
                  'Flat Unweighted Peak',
                  const Color(0xFFF472B6),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAFmax',
                  isOffline ? '--.-' : (data.hasLafmax ? data.lafmax.toStringAsFixed(1) : '---'),
                  'Max Fast A-Level Recorded',
                  const Color(0xFFFB923C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildMetricTile(
            context,
            'LAFmin',
            isOffline ? '--.-' : (data.hasLafmin ? data.lafmin.toStringAsFixed(1) : '---'),
            'Minimum Ambient Background Floor',
            const Color(0xFF34D399),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeWeightedMetricsCard(
    BuildContext context,
    AcousticData data,
    Color accent,
    bool isOffline,
  ) {
    return Card(
      child: ExpansionTile(
        leading: Icon(Icons.speed, color: HbkgColors.blueSecondary, size: 20),
        title: const Text(
          'Instantaneous Time-Weighted Levels',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
        subtitle: const Text('Fast (F), Slow (S), and Impulse (I)', style: TextStyle(fontSize: 10)),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAF',
                  isOffline ? '--.-' : data.laf.toStringAsFixed(1),
                  'Fast A-Weighted',
                  accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAS',
                  isOffline ? '--.-' : data.las.toStringAsFixed(1),
                  'Slow A-Weighted',
                  HbkgColors.blueSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAI',
                  isOffline ? '--.-' : (data.lai > 0 ? data.lai.toStringAsFixed(1) : '---'),
                  'Impulse A-Weighted',
                  const Color(0xFFE879F9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LCF',
                  isOffline ? '--.-' : (data.lcf > 0 ? data.lcf.toStringAsFixed(1) : '---'),
                  'Fast C-Weighted',
                  const Color(0xFF818CF8),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LZF',
                  isOffline ? '--.-' : (data.lzf > 0 ? data.lzf.toStringAsFixed(1) : '---'),
                  'Fast Flat Z-Weighted',
                  const Color(0xFFFDE047),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProjectMetadataCard(BuildContext context, AppState appState) {
    final meta = appState.metadata;
    final accent = Theme.of(context).colorScheme.primary;

    return Card(
      child: ExpansionTile(
        leading: Icon(Icons.folder_open, color: accent, size: 20),
        title: const Text(
          'Project & Geolocation',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          meta.project.isEmpty ? 'Default Project' : meta.project,
          style: const TextStyle(fontSize: 10),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Project: ${meta.project.isEmpty ? "HBKG Survey" : meta.project}',
                  style: const TextStyle(fontSize: 11)),
              Text('Operator: ${meta.operator.isEmpty ? "Acoustic Eng." : meta.operator}',
                  style: const TextStyle(fontSize: 11)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Location: ${meta.location.isEmpty ? "Field Station" : meta.location}',
                  style: const TextStyle(fontSize: 11)),
              if (meta.latitude != null && meta.longitude != null)
                Text('GPS: ${meta.latitude!.toStringAsFixed(4)}, ${meta.longitude!.toStringAsFixed(4)}',
                    style: const TextStyle(fontSize: 11, color: Colors.cyanAccent)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.edit_note, size: 16),
              label: const Text('Edit Project Metadata', style: TextStyle(fontSize: 12)),
              onPressed: () => showMetadataDialog(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile(
    BuildContext context,
    String title,
    String value,
    String subtitle,
    Color color,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 2),
              const Text('dB', style: TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
          Text(
            subtitle,
            style: TextStyle(fontSize: 9, color: HbkgColors.adaptiveTextSecondary(context)),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // Helpers: Metric Resolution & Labels
  // ===========================================================================

  String _resolveMetricValue(AcousticData data, bool isOffline) {
    if (isOffline) return '--.-';

    switch (_selectedMetric) {
      case 'LAF':
        return data.laf.toStringAsFixed(1);
      case 'LAeq,t':
        return data.laeqShort.toStringAsFixed(1);
      case 'LAS':
        return data.las.toStringAsFixed(1);
      case 'LAI':
        return data.lai > 0 ? data.lai.toStringAsFixed(1) : '---';
      case 'LCF':
        return data.lcf > 0 ? data.lcf.toStringAsFixed(1) : '---';
      case 'LZF':
        return data.lzf > 0 ? data.lzf.toStringAsFixed(1) : '---';
      case 'LAeq':
        return data.hasLaeqMeas ? data.laeqMeas.toStringAsFixed(1) : '---';
      default:
        return data.laf.toStringAsFixed(1);
    }
  }

  (String, String) _resolveMetricLabels() {
    switch (_selectedMetric) {
      case 'LAF':
        return ('LAF', 'Fast A-Weighted Live');
      case 'LAeq,t':
        return ('LAeq,t', 'Short-Term Leq (~125ms)');
      case 'LAS':
        return ('LAS', 'Slow A-Weighted Live');
      case 'LAI':
        return ('LAI', 'Impulse A-Weighted Live');
      case 'LCF':
        return ('LCF', 'Fast C-Weighted Live');
      case 'LZF':
        return ('LZF', 'Flat Z-Weighted Live');
      case 'LAeq':
        return ('LAeq', 'Integrating Cumulative Leq');
      default:
        return ('LAF', 'Fast A-Weighted Live');
    }
  }
}

/// Lightweight mini-spectrum canvas painter for mobile summary cards.
class _MiniSpectrumPainter extends CustomPainter {
  final List<double> spectrum;
  final Color accentColor;
  final bool isDark;

  _MiniSpectrumPainter({
    required this.spectrum,
    required this.accentColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final count = spectrum.isEmpty ? 33 : spectrum.length;
    final barWidth = (size.width - (count - 1) * 1.5) / count;
    final basePaint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < count; i++) {
      final val = spectrum.isEmpty ? (25.0 + (i % 7) * 8.0) : spectrum[i];
      final normalized = ((val - 10.0) / 100.0).clamp(0.05, 1.0);
      final barHeight = size.height * normalized;
      final x = i * (barWidth + 1.5);
      final y = size.height - barHeight;

      basePaint.color = i == count ~/ 2
          ? accentColor
          : (isDark ? accentColor.withValues(alpha: 0.65) : accentColor.withValues(alpha: 0.45));

      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        const Radius.circular(1.5),
      );
      canvas.drawRRect(rrect, basePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniSpectrumPainter oldDelegate) {
    return oldDelegate.spectrum != spectrum || oldDelegate.isDark != isDark;
  }
}
