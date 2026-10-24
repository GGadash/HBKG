import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/slm_state.dart';
import '../../core/models/acoustic_data.dart';
import '../../core/models/app_metadata.dart';
import '../../core/session/session_manager.dart';
import '../../core/utils/storage_service.dart';
import '../../theme/hbkg_style.dart';
import '../common/adjustable_split_view.dart';
import '../common/acoustic_markers_card.dart';
import '../metadata/metadata_dialog.dart';
import '../slm_screen/widgets/slm_device_controls_card.dart';
import 'widgets/dashboard_parameter_dialog.dart';
import 'widgets/mobile_dashboard_view.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onNavigateToFrequency;
  final ValueNotifier<bool>? extendRangeNotifier;

  const DashboardScreen({
    super.key,
    this.onNavigateToFrequency,
    this.extendRangeNotifier,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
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
    final isMobile = MediaQuery.of(context).size.width < AppConstants.mobileBreakpoint;
    if (isMobile) {
      return Scaffold(
        body: MobileDashboardView(
          onNavigateToFrequency: widget.onNavigateToFrequency,
          extendRangeNotifier: widget.extendRangeNotifier,
        ),
      );
    }

    final appState = context.watch<AppState>();
    final sessionManager = context.watch<SessionManager>();
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final data = appState.latestData;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Disconnected Offline Notice (if not connected and not demo)
            if (appState.isOffline)
              Card(
                color: Colors.white.withValues(alpha: 0.04),
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: Colors.white24),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Colors.white12,
                        child: Icon(Icons.sensors_off, color: Colors.white70),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Instrument Offline',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'No physical HBK 2255 / B&K 2245 is currently connected. Go to Connection to link your instrument or visit Demo Studio for simulation.',
                              style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.science_outlined, size: 16),
                        label: const Text('Try Demo Studio'),
                        onPressed: () => appState.activateDemoMode(),
                      ),
                    ],
                  ),
                ),
              ),

            if (appState.isOffline) const SizedBox(height: 12),

            // Top Status & Independent Local Logging Bar
            _buildControlToolbar(context, appState, sessionManager, accent),

            const SizedBox(height: 12),

            // Active Project Metadata & Geolocation Bar
            _buildMetadataCard(context, appState),

            const SizedBox(height: 16),

            // Real-time Sound Level Bar Meter
            _buildLevelBarMeter(context, data.laf, accent, appState.isOffline),

            const SizedBox(height: 16),

            // Parameter Section Header with Customize Order Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.analytics_outlined, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Acoustic Parameters',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.tune, size: 14),
                  label: const Text('Customize Order', style: TextStyle(fontSize: 12)),
                  onPressed: () => showDashboardParameterDialog(context),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Main Acoustic Parameter Grid & Measurement Control Keypad with Adjustable Divider
            AdjustableSplitView(
              initialRatio: 0.65,
              minRatio: 0.38,
              maxRatio: 0.82,
              firstChild: LayoutBuilder(
                builder: (context, constraints) {
                  // Default 4 columns at 1080p, dynamically scales with splitter
                  final crossAxisCount = constraints.maxWidth > 850
                      ? 4
                      : (constraints.maxWidth > 580 ? 3 : (constraints.maxWidth > 360 ? 2 : 1));
                  final childAspectRatio = constraints.maxWidth > 850
                      ? 1.88
                      : (constraints.maxWidth > 580 ? 1.80 : (constraints.maxWidth > 360 ? 1.70 : 2.2));
                  final enabledParams = appState.dashboardParameterOrder
                      .where((p) => appState.dashboardEnabledParameters.contains(p))
                      .toList();
                  final displayParams = enabledParams.isNotEmpty
                      ? enabledParams
                      : AppState.defaultDashboardParameters;

                  return GridView.count(
                    crossAxisCount: crossAxisCount,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: childAspectRatio,
                    children: displayParams
                        .map((paramKey) => _buildTileForParam(context, paramKey, appState, data, accent))
                        .toList(),
                  );
                },
              ),
              secondChild: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SlmDeviceControlsCard(compact: true),
                  SizedBox(height: 12),
                  AcousticMarkersCard(compact: true),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Quick Link Card to Frequency Analysis
            Card(
              child: ListTile(
                onTap: widget.onNavigateToFrequency,
                leading: CircleAvatar(
                  backgroundColor: accent.withValues(alpha: 0.15),
                  child: Icon(Icons.graphic_eq, color: accent),
                ),
                title: const Text('1/3-Octave Frequency Analysis',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  'Active mode: ${appState.frequencyMode.name.toUpperCase()} (Extended: 6.3Hz - 20kHz, 36 bands default). Provenance: ${appState.dataProvenance}',
                  style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlToolbar(BuildContext context, AppState appState,
      SessionManager sessionManager, Color accent) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLogging = sessionManager.loggingState == LoggingState.logging;
    final isPaused = sessionManager.loggingState == LoggingState.paused;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            // Left: Device & Instrument Identity
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  appState.isConnected
                      ? Icons.sensors
                      : (appState.isDemo ? Icons.science_outlined : Icons.sensors_off_outlined),
                  color: appState.isConnected
                      ? accent
                      : (appState.isDemo ? HbkgColors.amberWarning : Colors.white38),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 2,
                        children: [
                          Text(
                            appState.isConnected
                                ? appState.deviceInfo.model
                                : (appState.isDemo ? 'Demo Data' : 'No Physical SLM Connected'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: appState.isConnected
                                  ? accent.withValues(alpha: 0.15)
                                  : (appState.isDemo
                                      ? HbkgColors.amberWarning.withValues(alpha: 0.15)
                                      : Colors.white10),
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(
                                color: appState.isConnected
                                    ? accent
                                    : (appState.isDemo ? HbkgColors.amberWarning : Colors.white24),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              appState.dataProvenance,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: appState.isConnected
                                    ? accent
                                    : (appState.isDemo ? HbkgColors.amberWarning : Colors.white60),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        appState.isConnected
                            ? 'Serial: ${appState.deviceInfo.serialNumber} | Batt: ${appState.deviceInfo.batteryPercent}% | Setup: ${appState.deviceInfo.activeProfile}'
                            : (appState.isDemo
                                ? 'Simulation Generator Active'
                                : 'Offline - Connect via Connection Tab'),
                        style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Right: Instrument Status & Local PC Logging Controls
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _buildSlmStateBadge(context, appState),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                  ),
                  icon: const Icon(Icons.flash_on, size: 13, color: Colors.amberAccent),
                  label: const Text('Wake/Identify', style: TextStyle(fontSize: 11)),
                  onPressed: appState.isConnected
                      ? () async {
                          final ok = await appState.identifyDevice();
                          if (context.mounted) {
                            StorageService.showNotification(
                              context,
                              ok ? 'SLM: Display awakened & front LED identified' : 'SLM: Wake/Identify command sent',
                              icon: Icons.flash_on,
                              duration: const Duration(seconds: 3),
                            );
                          }
                        }
                      : null,
                ),
                if (!isLogging && !isPaused)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      visualDensity: VisualDensity.compact,
                      side: BorderSide(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                    ),
                    icon: const Icon(Icons.fiber_manual_record, size: 12, color: HbkgColors.redOverload),
                    label: Text(
                      'Start Local Log',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: HbkgColors.adaptiveTextPrimary(context),
                      ),
                    ),
                    onPressed: appState.isOffline ? null : () => sessionManager.startLogging(),
                  )
                else ...[
                  if (isLogging)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.pause, size: 14),
                      label: const Text('Pause', style: TextStyle(fontSize: 11)),
                      onPressed: () => sessionManager.pauseLogging(),
                    )
                  else
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: HbkgColors.amberWarning,
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.play_arrow, size: 14),
                      label: const Text('Resume', style: TextStyle(fontSize: 11)),
                      onPressed: () => sessionManager.resumeLogging(),
                    ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: HbkgColors.redOverload,
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.stop, size: 14),
                    label: const Text('Stop', style: TextStyle(fontSize: 11)),
                    onPressed: () => sessionManager.stopLogging(),
                  ),
                ],
                Chip(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  label: Text(
                    isLogging
                        ? 'REC (${sessionManager.totalRowsLoggedOnDisk})'
                        : (isPaused ? 'PAUSED' : 'OFF'),
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                  backgroundColor: isLogging
                      ? accent.withValues(alpha: 0.2)
                      : (isPaused ? HbkgColors.amberWarning.withValues(alpha: 0.2) : null),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlmStateBadge(BuildContext context, AppState appState) {
    final slmState = appState.slmState;
    if (appState.isOffline) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.white24, width: 0.8),
        ),
        child: const Text(
          'DISCONNECTED',
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white60),
        ),
      );
    }

    if (slmState == SlmMeasurementState.activated) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.white24, width: 0.8),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.stop_circle_outlined, size: 12, color: Colors.white70),
            SizedBox(width: 4),
            Text(
              'IDLE / NOT MEASURING',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white70),
            ),
          ],
        ),
      );
    } else if (slmState == SlmMeasurementState.running) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: HbkgColors.greenDark.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: HbkgColors.greenLive, width: 1.0),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_circle_fill, size: 12, color: HbkgColors.greenLive),
            SizedBox(width: 4),
            Text(
              'MEASURING / RUNNING',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
            ),
          ],
        ),
      );
    } else if (slmState == SlmMeasurementState.paused) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: HbkgColors.amberWarning.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: HbkgColors.amberWarning, width: 1.0),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.pause_circle_filled, size: 12, color: HbkgColors.amberWarning),
            SizedBox(width: 4),
            Text(
              'MEASUREMENT PAUSED',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: HbkgColors.amberWarning),
            ),
          ],
        ),
      );
    } else {
      // resultMeasured
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: HbkgColors.blueSecondary.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: HbkgColors.blueSecondary, width: 1.0),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline, size: 12, color: HbkgColors.blueSecondary),
            SizedBox(width: 4),
            Text(
              'RESULTS MEASURED',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: HbkgColors.blueSecondary),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildLevelBarMeter(BuildContext context, double level, Color accent, bool isOffline) {
    final minDb = _extendRange ? 0.0 : 10.0;
    final maxDb = _extendRange ? 140.0 : 90.0;
    final clamped = level.clamp(minDb, maxDb);
    final ratio = isOffline ? 0.0 : ((clamped - minDb) / (maxDb - minDb)).clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    const Text('SOUND LEVEL METER (LAF)',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
                    InkWell(
                      borderRadius: BorderRadius.circular(4),
                      onTap: () => setState(() => _extendRange = !_extendRange),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: Checkbox(
                                value: _extendRange,
                                onChanged: (v) => setState(() => _extendRange = v ?? false),
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '0–140 dB',
                              style: TextStyle(
                                fontSize: 11,
                                color: HbkgColors.adaptiveTextSecondary(context),
                                fontWeight: _extendRange ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  isOffline ? '--.- dB' : '${level.toStringAsFixed(1)} dB',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isOffline ? Colors.white38 : accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 18,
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
            const SizedBox(height: 4),
            LayoutBuilder(
              builder: (context, c) {
                final isCompact = c.maxWidth < 420;
                if (!_extendRange) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('10 dB', style: TextStyle(fontSize: 10, color: HbkgColors.textMuted)),
                      if (!isCompact) const Text('30 dB', style: TextStyle(fontSize: 10, color: HbkgColors.textMuted)),
                      const Text('50 dB', style: TextStyle(fontSize: 10, color: HbkgColors.textMuted)),
                      if (!isCompact) const Text('70 dB', style: TextStyle(fontSize: 10, color: HbkgColors.textMuted)),
                      Text(isCompact ? '85 dB' : '85 dB (Alarm)', style: const TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                      const Text('90 dB', style: TextStyle(fontSize: 10, color: HbkgColors.redOverload)),
                    ],
                  );
                } else {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('0 dB', style: TextStyle(fontSize: 10, color: HbkgColors.textMuted)),
                      if (!isCompact) const Text('35 dB', style: TextStyle(fontSize: 10, color: HbkgColors.textMuted)),
                      const Text('70 dB', style: TextStyle(fontSize: 10, color: HbkgColors.textMuted)),
                      Text(isCompact ? '85 dB' : '85 dB (Alarm)', style: const TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                      if (!isCompact) const Text('105 dB', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                      const Text('140 dB', style: TextStyle(fontSize: 10, color: HbkgColors.redOverload)),
                    ],
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTileForParam(
    BuildContext context,
    String paramKey,
    AppState appState,
    AcousticData data,
    Color defaultAccent,
  ) {
    final isOffline = appState.isOffline;
    switch (paramKey) {
      case 'LAeq':
        return _buildParameterTile(
          context,
          title: 'LAeq (Meas)',
          subtitle: 'Cumulative Integrating Eq',
          value: isOffline
              ? '--.-'
              : (data.hasLaeqMeas
                  ? data.laeqMeas.toStringAsFixed(1)
                  : (data.hasLaeq ? data.laeq.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: Colors.white,
        );
      case 'LAF10':
        return _buildParameterTile(
          context,
          title: 'LAF10',
          subtitle: 'Statistical Percentile (L10)',
          value: isOffline ? '--.-' : (data.hasLaf10 ? data.laf10.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: const Color(0xFF38BDF8),
        );
      case 'LAF50':
        return _buildParameterTile(
          context,
          title: 'LAF50',
          subtitle: 'Statistical Percentile (L50 Median)',
          value: isOffline ? '--.-' : (data.hasLaf50 ? data.laf50.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: const Color(0xFF34D399),
        );
      case 'LAF90':
        return _buildParameterTile(
          context,
          title: 'LAF90',
          subtitle: 'Statistical Percentile (L90 Floor)',
          value: isOffline ? '--.-' : (data.hasLaf90 ? data.laf90.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: const Color(0xFFA78BFA),
        );
      case 'LAIeq - LAFeq':
        return _buildParameterTile(
          context,
          title: 'LAIeq - LAFeq',
          subtitle: 'Impulsive Prominence (KI)',
          value: isOffline
              ? '--.-'
              : ((data.hasLaieq && data.hasLafeq)
                  ? data.laieqMinusLafeq.toStringAsFixed(1)
                  : '---'),
          unit: 'dB',
          accentColor: const Color(0xFFFF4081),
        );
      case 'LCFeq - LAFeq':
      case 'LCeq - LAeq':
        return _buildParameterTile(
          context,
          title: 'LCFeq - LAFeq',
          subtitle: 'Low Freq Balance (C - A)',
          value: isOffline
              ? '--.-'
              : ((data.hasLceq && data.hasLaeq)
                  ? data.lceqMinusLaeq.toStringAsFixed(1)
                  : '---'),
          unit: 'dB',
          accentColor: Colors.cyanAccent,
        );
      case 'LAF':
        return _buildParameterTile(
          context,
          title: 'LAF',
          subtitle: 'Fast A-Weighted (Live)',
          value: isOffline ? '--.-' : data.laf.toStringAsFixed(1),
          unit: 'dB',
          accentColor: defaultAccent,
        );
      case 'LAS':
        return _buildParameterTile(
          context,
          title: 'LAS',
          subtitle: 'Slow A-Weighted (Live)',
          value: isOffline ? '--.-' : data.las.toStringAsFixed(1),
          unit: 'dB',
          accentColor: HbkgColors.blueSecondary,
        );
      case 'LAI':
        return _buildParameterTile(
          context,
          title: 'LAI',
          subtitle: 'Impulse A-Weighted (Live)',
          value: isOffline
              ? '--.-'
              : (data.lai > 0 ? data.lai.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: const Color(0xFFE879F9),
        );
      case 'LCF':
        return _buildParameterTile(
          context,
          title: 'LCF',
          subtitle: 'Fast C-Weighted (Live)',
          value: isOffline ? '--.-' : (data.lcf > 0 ? data.lcf.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: const Color(0xFF818CF8),
        );
      case 'LZF':
        return _buildParameterTile(
          context,
          title: 'LZF',
          subtitle: 'Fast Flat Z-Weighted (Live)',
          value: isOffline ? '--.-' : (data.lzf > 0 ? data.lzf.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: const Color(0xFFFDE047),
        );
      case 'LAeq,t':
        return _buildParameterTile(
          context,
          title: 'LAeq,t (Curr)',
          subtitle: 'Live Short-Term Eq (~125ms)',
          value: isOffline ? '--.-' : data.laeqShort.toStringAsFixed(1),
          unit: 'dB',
          accentColor: const Color(0xFF67E8F9),
        );
      case 'LCeq':
        return _buildParameterTile(
          context,
          title: 'LCeq (Meas)',
          subtitle: 'Cumulative C-Weighted Eq',
          value: isOffline
              ? '--.-'
              : (data.hasLceq ? data.effectiveLceq.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: HbkgColors.purpleTertiary,
        );
      case 'LZeq':
        return _buildParameterTile(
          context,
          title: 'LZeq (Meas)',
          subtitle: 'Cumulative Z-Weighted Eq',
          value: isOffline
              ? '--.-'
              : (data.hasLzeq ? data.lzeq.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: const Color(0xFFFFD54F),
        );
      case 'LCpeak,1s':
        return _buildParameterTile(
          context,
          title: 'LCpeak,1s (Curr)',
          subtitle: 'Live Short-Term Peak (1s)',
          value: isOffline ? '--.-' : data.lcpeakCurrent.toStringAsFixed(1),
          unit: 'dB',
          accentColor: Colors.amberAccent,
        );
      case 'LCpeak':
        return _buildParameterTile(
          context,
          title: 'LCpeak (Meas)',
          subtitle: 'Cumulative Measurement Peak',
          value: isOffline
              ? '--.-'
              : (data.hasLcpeakMeas ? data.lcpeakMeas.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: data.isOverload ? HbkgColors.redOverload : HbkgColors.amberWarning,
          badge: data.isOverload ? 'OVERLOAD' : null,
        );
      case 'LZpeak':
        return _buildParameterTile(
          context,
          title: 'LZpeak (Meas)',
          subtitle: 'Flat Unweighted Peak',
          value: isOffline
              ? '--.-'
              : (data.lzpeak > 0 && data.lzpeak != -32768.0 ? data.lzpeak.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: const Color(0xFFF472B6),
        );
      case 'LAFmax':
        return _buildParameterTile(
          context,
          title: 'LAFmax (Meas)',
          subtitle: 'Max Fast A-Level Recorded',
          value: isOffline
              ? '--.-'
              : (data.hasLafmax ? data.lafmax.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: const Color(0xFFFB923C),
        );
      case 'LAFmin':
        return _buildParameterTile(
          context,
          title: 'LAFmin (Meas)',
          subtitle: 'Min Ambient Background Floor',
          value: isOffline
              ? '--.-'
              : (data.hasLafmin ? data.lafmin.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: const Color(0xFF34D399),
        );
      default:
        return _buildParameterTile(
          context,
          title: paramKey,
          subtitle: 'Acoustic Metric',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: defaultAccent,
        );
    }
  }

  Widget _buildParameterTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String value,
    required String unit,
    required Color accentColor,
    String? badge,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 2.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      color: accentColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: HbkgColors.redOverload,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              style: TextStyle(fontSize: 10.5, color: HbkgColors.adaptiveTextSecondary(context)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    unit,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: HbkgColors.adaptiveTextSecondary(context)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataCard(BuildContext context, AppState appState) {
    final meta = appState.metadata;
    final selected = meta.selectedFields;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final chips = <Widget>[];

    if (selected.contains(MetadataField.gps)) {
      chips.add(_buildMetaChip(context, '🛰️', 'GPS', meta.gpsShort));
    }
    if (selected.contains(MetadataField.point) && meta.point.isNotEmpty) {
      chips.add(_buildMetaChip(context, '🎯', 'Point', meta.point));
    }
    if (selected.contains(MetadataField.location) && meta.location.isNotEmpty) {
      chips.add(_buildMetaChip(context, '📍', 'Site', meta.location));
    }
    if (selected.contains(MetadataField.project) && meta.project.isNotEmpty) {
      chips.add(_buildMetaChip(context, '🏷️', 'Project', meta.project));
    }
    if (selected.contains(MetadataField.operator) && meta.operator.isNotEmpty) {
      chips.add(_buildMetaChip(context, '👤', 'Operator', meta.operator));
    }
    if (selected.contains(MetadataField.client) && meta.client.isNotEmpty) {
      chips.add(_buildMetaChip(context, '🏢', 'Client', meta.client));
    }
    if (selected.contains(MetadataField.jobId) && meta.jobId.isNotEmpty) {
      chips.add(_buildMetaChip(context, '📋', 'Job', meta.jobId));
    }
    if (selected.contains(MetadataField.weather) && meta.weather.isNotEmpty) {
      chips.add(_buildMetaChip(context, '🌤️', 'Weather', meta.weather));
    }
    if (selected.contains(MetadataField.deviceInfo)) {
      final dev = appState.isConnected
          ? '${appState.deviceInfo.model} #${appState.deviceInfo.serialNumber}'
          : 'HBK 2255 (Offline)';
      chips.add(_buildMetaChip(context, '📱', 'Device', dev));
    }
    if (selected.contains(MetadataField.calibration)) {
      chips.add(_buildMetaChip(context, '🎚️', 'Mic Cal', '4966 (51.35 mV/Pa)'));
    }

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
        child: Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (chips.isEmpty)
              Text(
                'No metadata fields selected for display. Click Manage to configure.',
                style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: chips,
              ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
              icon: const Icon(Icons.tune, size: 14),
              label: const Text('Metadata & GPS', style: TextStyle(fontSize: 11)),
              onPressed: () => showMetadataDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaChip(BuildContext context, String emoji, String label, String value) {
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
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        runSpacing: 2,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 11)),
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

}
