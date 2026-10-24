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
import 'dashboard_parameter_dialog.dart';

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

    final enabledParams = appState.dashboardParameterOrder
        .where((p) => appState.dashboardEnabledParameters.contains(p))
        .toList();
    final activeParams = enabledParams.isNotEmpty
        ? enabledParams
        : AppState.defaultDashboardParameters;

    final heroParamKey = activeParams.first;
    final heroInfo = _resolveParamInfo(heroParamKey, data, isOffline, accent);

    final arrangement = appState.mobileParameterArrangement; // 'auto', '2x2', '3x3'
    int gridCount;
    int crossAxisCount;
    if (arrangement == '2x2') {
      gridCount = 4;
      crossAxisCount = 2;
    } else if (arrangement == '3x3') {
      gridCount = 9;
      crossAxisCount = 3;
    } else {
      gridCount = 4;
      crossAxisCount = 2;
    }

    final gridParamKeys = activeParams.skip(1).take(gridCount).toList();

    return Container(
      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Compact Header: Status, Battery, Measurement Badge, Customize Button, Wake/ID
            _buildCompactStatusBar(context, appState, accent),

            const SizedBox(height: 6),

            // 2. Top Part: Real-Time Horizontal dB Bar Meter for LAF (10-90 dB default, 0-140 dB extended)
            _buildHorizontalLafBar(context, data.laf, accent, isOffline),

            const SizedBox(height: 6),

            // 3. First Parameter: Big Text Size in a Relatively Bigger Box (Hero Box, LAeq default)
            _buildHeroParameterBox(context, heroInfo, data, accent, isOffline),

            const SizedBox(height: 6),

            // 4. Parameter Numbers Grid (4 to 9 parameters in 2x2, 3x3, or auto)
            _buildParameterGrid(context, gridParamKeys, crossAxisCount, data, accent, isOffline, isDark),

            const SizedBox(height: 6),

            // 5. Ergonomic Thumb-Zone Measurement Controls
            _buildThumbMeasurementControls(context, appState, sessionManager, accent),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalLafBar(
    BuildContext context,
    double laf,
    Color accent,
    bool isOffline,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final minDb = _extendRange ? 0.0 : 10.0;
    final maxDb = _extendRange ? 140.0 : 90.0;
    final clamped = isOffline ? minDb : laf.clamp(minDb, maxDb);
    final ratio = ((clamped - minDb) / (maxDb - minDb)).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
                  ),
                  const SizedBox(width: 5),
                  const Text(
                    'LAF (Live Bar)',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Text(
                isOffline ? '--.- dB' : '${laf.toStringAsFixed(1)} dB',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: isOffline ? Colors.white38 : accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 10,
              child: Stack(
                children: [
                  Container(color: isDark ? Colors.black45 : Colors.grey.shade300),
                  FractionallySizedBox(
                    widthFactor: ratio,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            accent,
                            ratio > 0.6 ? HbkgColors.amberWarning : accent,
                            ratio > 0.85 ? HbkgColors.redOverload : HbkgColors.amberWarning,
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
              Text('${minDb.toInt()} dB', style: TextStyle(fontSize: 8.5, color: HbkgColors.adaptiveTextSecondary(context))),
              Text('${((minDb + maxDb) / 2).toInt()} dB', style: TextStyle(fontSize: 8.5, color: HbkgColors.adaptiveTextSecondary(context))),
              Text('${maxDb.toInt()} dB', style: TextStyle(fontSize: 8.5, color: HbkgColors.adaptiveTextSecondary(context))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroParameterBox(
    BuildContext context,
    (String, String, String, Color) heroInfo,
    AcousticData data,
    Color accent,
    bool isOffline,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      heroInfo.$1,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    heroInfo.$2,
                    style: TextStyle(
                      fontSize: 10,
                      color: HbkgColors.adaptiveTextSecondary(context),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  if (data.isOverload)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: HbkgColors.redOverload,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const Text('OVERLOAD', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  IconButton(
                    icon: const Icon(Icons.tune, size: 14),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                    tooltip: 'Customize Parameter Order',
                    onPressed: () => showDashboardParameterDialog(context),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  heroInfo.$3,
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.0,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: isOffline ? Colors.white38 : (data.isOverload ? HbkgColors.redOverload : heroInfo.$4),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  'dB',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: HbkgColors.adaptiveTextSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParameterGrid(
    BuildContext context,
    List<String> gridParamKeys,
    int crossAxisCount,
    AcousticData data,
    Color accent,
    bool isOffline,
    bool isDark,
  ) {
    if (gridParamKeys.isEmpty) return const SizedBox.shrink();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: gridParamKeys.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
        childAspectRatio: crossAxisCount == 3 ? 1.70 : 2.5,
      ),
      itemBuilder: (context, i) {
        final pInfo = _resolveParamInfo(gridParamKeys[i], data, isOffline, accent);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      pInfo.$1,
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: pInfo.$4),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    'dB',
                    style: TextStyle(fontSize: 8.5, color: HbkgColors.adaptiveTextSecondary(context)),
                  ),
                ],
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  pInfo.$3,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(
                pInfo.$2,
                style: TextStyle(fontSize: 8, color: HbkgColors.adaptiveTextSecondary(context)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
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
        const SizedBox(width: 4),
        // Small Customize Parameter Order & Grid Layout Button
        IconButton(
          icon: const Icon(Icons.tune, size: 16),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          tooltip: 'Customize Parameter Order & Layout',
          onPressed: () => showDashboardParameterDialog(context),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Settings & Customization Quick Action Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.tune, size: 14),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Parameter Display & Settings',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => showDashboardParameterDialog(context),
                  child: const Text('Customize', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // 1. Live 1/3-Octave Spectrum Quick Card
          _buildSpectrumMiniCard(context, appState, accent, data),

          const SizedBox(height: 8),

          // 2. Acoustic Event Markers Thumb-Tagging Bar
          _buildAcousticMarkersSection(context, appState),

          const SizedBox(height: 8),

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
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAF10',
                  isOffline ? '--.-' : (data.hasLaf10 ? data.laf10.toStringAsFixed(1) : '---'),
                  'Statistical L10 Percentile',
                  const Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAF50',
                  isOffline ? '--.-' : (data.hasLaf50 ? data.laf50.toStringAsFixed(1) : '---'),
                  'Statistical L50 Median',
                  const Color(0xFF34D399),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAF90',
                  isOffline ? '--.-' : (data.hasLaf90 ? data.laf90.toStringAsFixed(1) : '---'),
                  'Statistical L90 Floor',
                  const Color(0xFFA78BFA),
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
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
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

  (String title, String subtitle, String value, Color color) _resolveParamInfo(
    String paramKey,
    AcousticData data,
    bool isOffline,
    Color accent,
  ) {
    if (isOffline) {
      return (paramKey, 'Offline', '--.-', Colors.white38);
    }
    switch (paramKey) {
      case 'LAeq':
        final val = data.hasLaeqMeas
            ? data.laeqMeas.toStringAsFixed(1)
            : (data.hasLaeq ? data.laeq.toStringAsFixed(1) : '---');
        return ('LAeq', 'Cumulative Leq', val, Colors.white);
      case 'LAF10':
        final val = data.hasLaf10 ? data.laf10.toStringAsFixed(1) : '---';
        return ('LAF10', 'Statistical L10', val, const Color(0xFF38BDF8));
      case 'LAF50':
        final val = data.hasLaf50 ? data.laf50.toStringAsFixed(1) : '---';
        return ('LAF50', 'Statistical L50', val, const Color(0xFF34D399));
      case 'LAF90':
        final val = data.hasLaf90 ? data.laf90.toStringAsFixed(1) : '---';
        return ('LAF90', 'Statistical L90', val, const Color(0xFFA78BFA));
      case 'LAIeq - LAFeq':
        final val = (data.hasLaieq && data.hasLafeq)
            ? data.laieqMinusLafeq.toStringAsFixed(1)
            : '---';
        return ('LAIeq - LAFeq', 'Impulse Prominence', val, const Color(0xFFFF4081));
      case 'LCFeq - LAFeq':
      case 'LCeq - LAeq':
        final val = (data.hasLceq && data.hasLaeq)
            ? data.lceqMinusLaeq.toStringAsFixed(1)
            : '---';
        return ('LCFeq - LAFeq', 'Low-Freq Balance', val, Colors.cyanAccent);
      case 'LAF':
        return ('LAF', 'Fast A-Weighted', data.laf.toStringAsFixed(1), accent);
      case 'LAS':
        return ('LAS', 'Slow A-Weighted', data.las.toStringAsFixed(1), HbkgColors.blueSecondary);
      case 'LAI':
        return ('LAI', 'Impulse A-Weighted', data.lai > 0 ? data.lai.toStringAsFixed(1) : '---', const Color(0xFFE879F9));
      case 'LCF':
        return ('LCF', 'Fast C-Weighted', data.lcf > 0 ? data.lcf.toStringAsFixed(1) : '---', const Color(0xFF818CF8));
      case 'LZF':
        return ('LZF', 'Flat Z-Weighted', data.lzf > 0 ? data.lzf.toStringAsFixed(1) : '---', const Color(0xFFFDE047));
      case 'LAeq,t':
        return ('LAeq,t', 'Short-Term Leq', data.laeqShort.toStringAsFixed(1), const Color(0xFF67E8F9));
      case 'LCeq':
        final val = data.hasLceq ? data.effectiveLceq.toStringAsFixed(1) : '---';
        return ('LCeq', 'C-Weighted Eq', val, HbkgColors.purpleTertiary);
      case 'LZeq':
        final val = data.hasLzeq ? data.lzeq.toStringAsFixed(1) : '---';
        return ('LZeq', 'Flat Z-Weighted Eq', val, const Color(0xFFFFD54F));
      case 'LCpeak,1s':
        return ('LCpeak,1s', 'Current 1s Peak', data.lcpeakCurrent.toStringAsFixed(1), Colors.amberAccent);
      case 'LCpeak':
        final val = data.hasLcpeakMeas ? data.lcpeakMeas.toStringAsFixed(1) : '---';
        return ('LCpeak', 'Measurement Peak', val, data.isOverload ? HbkgColors.redOverload : HbkgColors.amberWarning);
      case 'LZpeak':
        final val = (data.lzpeak > 0 && data.lzpeak != -32768.0) ? data.lzpeak.toStringAsFixed(1) : '---';
        return ('LZpeak', 'Flat Z-Peak', val, const Color(0xFFF472B6));
      case 'LAFmax':
        final val = data.hasLafmax ? data.lafmax.toStringAsFixed(1) : '---';
        return ('LAFmax', 'Maximum Level', val, const Color(0xFFFB923C));
      case 'LAFmin':
        final val = data.hasLafmin ? data.lafmin.toStringAsFixed(1) : '---';
        return ('LAFmin', 'Minimum Floor', val, const Color(0xFF34D399));
      default:
        return (paramKey, 'Acoustic Metric', '---', accent);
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
