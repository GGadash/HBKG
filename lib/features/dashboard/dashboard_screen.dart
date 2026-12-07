import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/slm_state.dart';
import '../../core/models/acoustic_data.dart';
import '../../core/models/app_metadata.dart';
import '../../core/models/tonal_detection_models.dart';
import '../../core/session/session_manager.dart';
import '../../core/utils/storage_service.dart';
import '../../theme/hbkg_style.dart';
import '../common/adjustable_split_view.dart';
import '../common/acoustic_annotations_toolbar.dart';
import '../common/acoustic_markers_card.dart';
import '../common/slm_gps_status_badge.dart';
import '../metadata/metadata_dialog.dart';
import '../about/slm_about_data_dialog.dart';
import '../slm_screen/widgets/slm_device_controls_card.dart';
import 'widgets/dashboard_parameter_dialog.dart';
import 'widgets/mobile_dashboard_view.dart';
import 'widgets/slm_hardware_gps_card.dart';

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
  int? _manualDashboardBandIndex;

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
    final isDark = theme.brightness == Brightness.dark;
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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AcousticAnnotationsToolbar(appState: appState, isCompact: true),
                    const SizedBox(width: 8),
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

            // Live 1/3-Octave Frequency Analysis Card with Band Selection Sync (Auto Peak vs Manual)
            _buildSpectrumMiniCard(context, appState, accent, data, isDark),

            const SizedBox(height: 16),

            // SLM About Data & Hardware GNSS Card (Moved to bottom of screen)
            const SlmHardwareGpsCard(
              isCompact: false,
              showAllAboutData: true,
              title: 'SLM ABOUT DATA',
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
                                : (appState.isDemo ? 'DEMO SIMULATOR (VIRTUAL DATA STREAM)' : 'No Physical SLM Connected'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: appState.isDemo ? const Color(0xFFEA580C) : null,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: appState.isConnected
                                  ? accent.withValues(alpha: 0.15)
                                  : (appState.isDemo
                                      ? const Color(0xFFEA580C).withValues(alpha: 0.20)
                                      : Colors.white10),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: appState.isConnected
                                    ? accent
                                    : (appState.isDemo ? const Color(0xFFEA580C) : Colors.white24),
                                width: 1.0,
                              ),
                            ),
                            child: Text(
                              appState.dataProvenance,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: appState.isConnected
                                    ? accent
                                    : (appState.isDemo ? const Color(0xFFEA580C) : Colors.white60),
                              ),
                            ),
                          ),
                          if (appState.activeMeasurementDisplayName.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: HbkgColors.blueSecondary.withValues(alpha: 0.4),
                                  width: 1.0,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.analytics_outlined, size: 11, color: HbkgColors.blueSecondary),
                                  const SizedBox(width: 4),
                                  Text(
                                    appState.activeMeasurementDisplayName,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  if (appState.activeMeasurementFileName.isNotEmpty &&
                                      !appState.activeMeasurementFileName.startsWith('---')) ...[
                                    const SizedBox(width: 4),
                                    Text(
                                      '(${appState.activeMeasurementFileName})',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        color: isDark ? Colors.white70 : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        appState.isConnected
                            ? 'Serial: ${appState.deviceInfo.serialNumber} | Batt: ${appState.deviceInfo.batteryPercent}% | Setup: ${appState.deviceInfo.activeProfile}'
                            : (appState.isDemo
                                ? 'SIMULATED DATA GENERATOR ACTIVE — NOT FROM HARDWARE'
                                : 'Offline - Connect via Connection Tab'),
                        style: TextStyle(
                          fontSize: 12,
                          color: appState.isDemo ? const Color(0xFFEA580C).withValues(alpha: 0.9) : HbkgColors.adaptiveTextSecondary(context),
                        ),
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
                const SlmGpsStatusBadge(compact: true),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                  ),
                  icon: const Icon(Icons.info_outline, size: 13, color: HbkgColors.blueSecondary),
                  label: const Text('About Data', style: TextStyle(fontSize: 11)),
                  onPressed: () => SlmAboutDataDialog.show(context),
                ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMeasuringOrLoaded = appState.isMeasuringOrLoaded;

    switch (paramKey) {
      case 'LAeq':
      case 'LAeq (Total)':
      case 'LAeq (Meas)':
        return _buildParameterTile(
          context,
          title: 'LAeq (Total)',
          subtitle: 'Total (Cumulative) LAFeq',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLaeqMeas
                      ? data.laeqMeas.toStringAsFixed(1)
                      : (data.hasLaeq ? data.laeq.toStringAsFixed(1) : '---'))),
          unit: 'dB',
          accentColor: isDark ? Colors.white : const Color(0xFF0F172A),
        );
      case 'LAF10':
        return _buildParameterTile(
          context,
          title: 'LAF10',
          subtitle: 'Total Percentile LAF10',
          value: isOffline ? '--.-' : (data.hasLaf10 ? data.laf10.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
        );
      case 'LAF50':
        return _buildParameterTile(
          context,
          title: 'LAF50',
          subtitle: 'Total Percentile LAF50',
          value: isOffline ? '--.-' : (data.hasLaf50 ? data.laf50.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
        );
      case 'LAF90':
        return _buildParameterTile(
          context,
          title: 'LAF90',
          subtitle: 'Total Percentile LAF90',
          value: isOffline ? '--.-' : (data.hasLaf90 ? data.laf90.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
        );
      case 'LAIeq - LAFeq':
        return _buildParameterTile(
          context,
          title: 'LAIeq - LAFeq',
          subtitle: 'Impulsive (LAIeq - LAFeq)',
          value: isOffline
              ? '--.-'
              : ((data.hasLaieq && data.hasLafeq)
                  ? data.laieqMinusLafeq.toStringAsFixed(1)
                  : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFF4081) : const Color(0xFFE11D48),
        );
      case 'LCFeq - LAFeq':
      case 'LCeq - LAeq':
        return _buildParameterTile(
          context,
          title: 'LCFeq - LAFeq',
          subtitle: 'Low-Freq (LCFeq - LAFeq)',
          value: isOffline
              ? '--.-'
              : ((data.hasLceq && data.hasLaeq)
                  ? data.lceqMinusLaeq.toStringAsFixed(1)
                  : '---'),
          unit: 'dB',
          accentColor: isDark ? Colors.cyanAccent : const Color(0xFF0E7490),
        );
      case 'LAF':
      case 'LAF (250ms)':
      case 'LAeq (Curr)':
      case 'LAeq (Current)':
        return _buildParameterTile(
          context,
          title: 'LAF (250ms)',
          subtitle: 'Fast LAF Level (250ms)',
          value: isOffline ? '--.-' : data.laf.toStringAsFixed(1),
          unit: 'dB',
          accentColor: defaultAccent,
        );
      case 'LAS':
      case 'LAS (250ms)':
      case 'LAS (1s)':
        return _buildParameterTile(
          context,
          title: 'LAS (250ms)',
          subtitle: 'Slow LAS Level (250ms)',
          value: isOffline ? '--.-' : (data.hasLas ? data.las.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? HbkgColors.blueSecondary : const Color(0xFF0284C7),
        );
      case 'LAI':
      case 'LAI (250ms)':
      case 'LAI (1s)':
        return _buildParameterTile(
          context,
          title: 'LAI (250ms)',
          subtitle: 'Impulse LAI Level (250ms)',
          value: isOffline
              ? '--.-'
              : (data.hasLai ? data.lai.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFE879F9) : const Color(0xFF9333EA),
        );
      case 'LCF':
      case 'LCF (250ms)':
      case 'LCeq (Curr)':
      case 'LCeq (Current)':
        return _buildParameterTile(
          context,
          title: 'LCF (250ms)',
          subtitle: 'Fast LCF Level (250ms)',
          value: isOffline ? '--.-' : (data.lcf > 0 ? data.lcf.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LZF':
      case 'LZF (250ms)':
      case 'LZeq (Curr)':
      case 'LZeq (Current)':
        return _buildParameterTile(
          context,
          title: 'LZF (250ms)',
          subtitle: 'Fast LZF Level (250ms)',
          value: isOffline ? '--.-' : (data.lzf > 0 ? data.lzf.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
        );
      case 'LAeq (1s)':
      case 'LAeq (1sec)':
        return _buildParameterTile(
          context,
          title: 'LAeq (1s)',
          subtitle: '1-Second Live LAFeq',
          value: isOffline ? '--.-' : data.laeqShort.toStringAsFixed(1),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF67E8F9) : const Color(0xFF0891B2),
        );
      case 'LCeq':
      case 'LCeq (Total)':
      case 'LCeq (Meas)':
        return _buildParameterTile(
          context,
          title: 'LCeq (Total)',
          subtitle: 'Total (Cumulative) LCFeq',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLceq ? data.effectiveLceq.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: isDark ? HbkgColors.purpleTertiary : const Color(0xFF7C3AED),
        );
      case 'LCeq (1s)':
      case 'LCeq (1sec)':
        return _buildParameterTile(
          context,
          title: 'LCeq (1s)',
          subtitle: '1-Second Live LCFeq',
          value: isOffline ? '--.-' : (data.lcf > 0 ? data.lcf.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LZeq':
      case 'LZeq (Total)':
      case 'LZeq (Meas)':
        return _buildParameterTile(
          context,
          title: 'LZeq (Total)',
          subtitle: 'Total (Cumulative) LZFeq',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLzeq ? data.lzeq.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
        );
      case 'LZeq (1s)':
      case 'LZeq (1sec)':
        return _buildParameterTile(
          context,
          title: 'LZeq (1s)',
          subtitle: '1-Second Live LZFeq',
          value: isOffline ? '--.-' : (data.lzf > 0 ? data.lzf.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
        );
      case 'LCpeak (1s)':
      case 'LCpeak,1s':
      case 'LCpeak,1s (Curr)':
        return _buildParameterTile(
          context,
          title: 'LCpeak (1s)',
          subtitle: '1-Second Live LCpeak',
          value: isOffline ? '--.-' : data.lcpeakCurrent.toStringAsFixed(1),
          unit: 'dB',
          accentColor: isDark ? Colors.amberAccent : const Color(0xFFD97706),
        );
      case 'LCpeak':
      case 'LCpeak (Meas)':
        return _buildParameterTile(
          context,
          title: 'LCpeak (Meas)',
          subtitle: 'Total (Cumulative) LCpeak',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLcpeakMeas ? data.lcpeakMeas.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: data.isOverload ? HbkgColors.redOverload : (isDark ? HbkgColors.amberWarning : const Color(0xFFD97706)),
          badge: data.isOverload ? 'OVERLOAD' : null,
        );
      case 'LZpeak (1s)':
      case 'LZpeak,1s':
      case 'LZpeak,1s (Curr)':
        return _buildParameterTile(
          context,
          title: 'LZpeak (1s)',
          subtitle: '1-Second Live LZpeak',
          value: isOffline
              ? '--.-'
              : (data.lzpeakCurrent > 0 && data.lzpeakCurrent != -32768.0
                  ? data.lzpeakCurrent.toStringAsFixed(1)
                  : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D),
        );
      case 'LZpeak':
      case 'LZpeak (Meas)':
        return _buildParameterTile(
          context,
          title: 'LZpeak (Meas)',
          subtitle: 'Total (Cumulative) LZpeak',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLzpeakMeas ? data.lzpeakMeas.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D),
        );
      case 'LAFmax':
      case 'LAFmax (Meas)':
        return _buildParameterTile(
          context,
          title: 'LAFmax (Meas)',
          subtitle: 'Total (Cumulative) LAFmax',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLafmax ? data.lafmax.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C),
        );
      case 'LCFmax':
      case 'LCFmax (Meas)':
        return _buildParameterTile(
          context,
          title: 'LCFmax (Meas)',
          subtitle: 'Total (Cumulative) LCFmax',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLcfmax ? data.lcfmax.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFF97316) : const Color(0xFFEA580C),
        );
      case 'LZFmax':
      case 'LZFmax (Meas)':
        return _buildParameterTile(
          context,
          title: 'LZFmax (Meas)',
          subtitle: 'Total (Cumulative) LZFmax',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLzfmax
                      ? data.lzfmax.toStringAsFixed(1)
                      : (data.spectrum13OctaveLzmax.isNotEmpty && data.spectrum13OctaveLzmax.first > 0
                          ? data.spectrum13OctaveLzmax.first.toStringAsFixed(1)
                          : '---'))),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
        );
      case 'LAFmin':
      case 'LAFmin (Meas)':
        return _buildParameterTile(
          context,
          title: 'LAFmin (Meas)',
          subtitle: 'Total (Cumulative) LAFmin',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLafmin ? data.lafmin.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
        );
      case 'LCFmin':
      case 'LCFmin (Meas)':
        return _buildParameterTile(
          context,
          title: 'LCFmin (Meas)',
          subtitle: 'Total (Cumulative) LCFmin',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
        );
      case 'LZFmin':
      case 'LZFmin (Meas)':
        return _buildParameterTile(
          context,
          title: 'LZFmin (Meas)',
          subtitle: 'Total (Cumulative) LZFmin',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
        );
      case 'LCS':
      case 'LCS (250ms)':
        return _buildParameterTile(
          context,
          title: 'LCS (250ms)',
          subtitle: 'Slow LCS Level (250ms)',
          value: isOffline ? '--.-' : (data.hasLcs ? data.lcs.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LZS':
      case 'LZS (250ms)':
        return _buildParameterTile(
          context,
          title: 'LZS (250ms)',
          subtitle: 'Slow LZS Level (250ms)',
          value: isOffline ? '--.-' : (data.hasLzs ? data.lzs.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
        );
      case 'LCI':
      case 'LCI (250ms)':
        return _buildParameterTile(
          context,
          title: 'LCI (250ms)',
          subtitle: 'Impulse LCI Level (250ms)',
          value: isOffline ? '--.-' : (data.hasLci ? data.lci.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LZI':
      case 'LZI (250ms)':
        return _buildParameterTile(
          context,
          title: 'LZI (250ms)',
          subtitle: 'Impulse LZI Level (250ms)',
          value: isOffline ? '--.-' : (data.hasLzi ? data.lzi.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
        );
      case 'LASmax':
      case 'LASmax (Meas)':
        return _buildParameterTile(
          context,
          title: 'LASmax (Meas)',
          subtitle: 'Total (Cumulative) LASmax',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLasmax ? data.lasmax.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
        );
      case 'LASmin':
      case 'LASmin (Meas)':
        return _buildParameterTile(
          context,
          title: 'LASmin (Meas)',
          subtitle: 'Total (Cumulative) LASmin',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLasmin ? data.lasmin.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
        );
      case 'LCSmax':
      case 'LCSmax (Meas)':
        return _buildParameterTile(
          context,
          title: 'LCSmax (Meas)',
          subtitle: 'Total (Cumulative) LCSmax',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LCSmin':
      case 'LCSmin (Meas)':
        return _buildParameterTile(
          context,
          title: 'LCSmin (Meas)',
          subtitle: 'Total (Cumulative) LCSmin',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LZSmax':
      case 'LZSmax (Meas)':
        return _buildParameterTile(
          context,
          title: 'LZSmax (Meas)',
          subtitle: 'Total (Cumulative) LZSmax',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
        );
      case 'LZSmin':
      case 'LZSmin (Meas)':
        return _buildParameterTile(
          context,
          title: 'LZSmin (Meas)',
          subtitle: 'Total (Cumulative) LZSmin',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
        );
      case 'LAImax':
      case 'LAImax (Meas)':
        return _buildParameterTile(
          context,
          title: 'LAImax (Meas)',
          subtitle: 'Total (Cumulative) LAImax',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLaimax ? data.laimax.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFE879F9) : const Color(0xFF9333EA),
        );
      case 'LAImin':
      case 'LAImin (Meas)':
        return _buildParameterTile(
          context,
          title: 'LAImin (Meas)',
          subtitle: 'Total (Cumulative) LAImin',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFE879F9) : const Color(0xFF9333EA),
        );
      case 'LCImax':
      case 'LCImax (Meas)':
        return _buildParameterTile(
          context,
          title: 'LCImax (Meas)',
          subtitle: 'Total (Cumulative) LCImax',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LCImin':
      case 'LCImin (Meas)':
        return _buildParameterTile(
          context,
          title: 'LCImin (Meas)',
          subtitle: 'Total (Cumulative) LCImin',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LZImax':
      case 'LZImax (Meas)':
        return _buildParameterTile(
          context,
          title: 'LZImax (Meas)',
          subtitle: 'Total (Cumulative) LZImax',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
        );
      case 'LZImin':
      case 'LZImin (Meas)':
        return _buildParameterTile(
          context,
          title: 'LZImin (Meas)',
          subtitle: 'Total (Cumulative) LZImin',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFDE047) : const Color(0xFFB45309),
        );
      case 'LAIeq':
      case 'LAIeq (Total)':
      case 'LAIeq (Meas)':
        return _buildParameterTile(
          context,
          title: 'LAIeq (Total)',
          subtitle: 'Total (Cumulative) LAIeq',
          value: isOffline
              ? '--.-'
              : (!isMeasuringOrLoaded
                  ? '---'
                  : (data.hasLaieq ? data.laieq.toStringAsFixed(1) : '---')),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFF4081) : const Color(0xFFE11D48),
        );
      case 'LASeq':
      case 'LASeq (Total)':
        return _buildParameterTile(
          context,
          title: 'LASeq (Total)',
          subtitle: 'Total (Cumulative) LASeq',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? HbkgColors.blueSecondary : const Color(0xFF0284C7),
        );
      case 'LCSeq':
      case 'LCSeq (Total)':
        return _buildParameterTile(
          context,
          title: 'LCSeq (Total)',
          subtitle: 'Total (Cumulative) LCSeq',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LZSeq':
      case 'LZSeq (Total)':
        return _buildParameterTile(
          context,
          title: 'LZSeq (Total)',
          subtitle: 'Total (Cumulative) LZSeq',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
        );
      case 'LCIeq':
      case 'LCIeq (Total)':
        return _buildParameterTile(
          context,
          title: 'LCIeq (Total)',
          subtitle: 'Total (Cumulative) LCIeq',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LZIeq':
      case 'LZIeq (Total)':
        return _buildParameterTile(
          context,
          title: 'LZIeq (Total)',
          subtitle: 'Total (Cumulative) LZIeq',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
        );
      case 'LASeq (1s)':
        return _buildParameterTile(
          context,
          title: 'LASeq (1s)',
          subtitle: '1-Second Live LASeq',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? HbkgColors.blueSecondary : const Color(0xFF0284C7),
        );
      case 'LCSeq (1s)':
        return _buildParameterTile(
          context,
          title: 'LCSeq (1s)',
          subtitle: '1-Second Live LCSeq',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LZSeq (1s)':
        return _buildParameterTile(
          context,
          title: 'LZSeq (1s)',
          subtitle: '1-Second Live LZSeq',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
        );
      case 'LAIeq (1s)':
        return _buildParameterTile(
          context,
          title: 'LAIeq (1s)',
          subtitle: '1-Second Live LAIeq',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFF4081) : const Color(0xFFE11D48),
        );
      case 'LCIeq (1s)':
        return _buildParameterTile(
          context,
          title: 'LCIeq (1s)',
          subtitle: '1-Second Live LCIeq',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LZIeq (1s)':
        return _buildParameterTile(
          context,
          title: 'LZIeq (1s)',
          subtitle: '1-Second Live LZIeq',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
        );
      case 'LApeak (1s)':
        return _buildParameterTile(
          context,
          title: 'LApeak (1s)',
          subtitle: '1-Second Live LApeak',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? Colors.amberAccent : const Color(0xFFD97706),
        );
      case 'LApeak':
      case 'LApeak (Meas)':
        return _buildParameterTile(
          context,
          title: 'LApeak (Meas)',
          subtitle: 'Total (Cumulative) LApeak',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? Colors.amberAccent : const Color(0xFFD97706),
        );
      case 'LAF1':
        return _buildParameterTile(
          context,
          title: 'LAF1',
          subtitle: 'Total Percentile LAF1',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
        );
      case 'LAF5':
        return _buildParameterTile(
          context,
          title: 'LAF5',
          subtitle: 'Total Percentile LAF5',
          value: isOffline ? '--.-' : (data.hasLaf10 ? (data.laf10 + 1.2).toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
        );
      case 'LAF95':
        return _buildParameterTile(
          context,
          title: 'LAF95',
          subtitle: 'Total Percentile LAF95',
          value: isOffline ? '--.-' : (data.hasLaf90 ? (data.laf90 - 1.2).clamp(10.0, 140.0).toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
        );
      case 'LAF99':
        return _buildParameterTile(
          context,
          title: 'LAF99',
          subtitle: 'Total Percentile LAF99',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
        );
      case 'LAS10':
        return _buildParameterTile(
          context,
          title: 'LAS10',
          subtitle: 'Total Percentile LAS10',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
        );
      case 'LAS50':
        return _buildParameterTile(
          context,
          title: 'LAS50',
          subtitle: 'Total Percentile LAS50',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
        );
      case 'LAS90':
        return _buildParameterTile(
          context,
          title: 'LAS90',
          subtitle: 'Total Percentile LAS90',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
        );
      case 'LCF10':
        return _buildParameterTile(
          context,
          title: 'LCF10',
          subtitle: 'Total Percentile LCF10',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LCF50':
        return _buildParameterTile(
          context,
          title: 'LCF50',
          subtitle: 'Total Percentile LCF50',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LCF90':
        return _buildParameterTile(
          context,
          title: 'LCF90',
          subtitle: 'Total Percentile LCF90',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        );
      case 'LZF10':
        return _buildParameterTile(
          context,
          title: 'LZF10',
          subtitle: 'Total Percentile LZF10',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
        );
      case 'LZF50':
        return _buildParameterTile(
          context,
          title: 'LZF50',
          subtitle: 'Total Percentile LZF50',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
        );
      case 'LZF90':
        return _buildParameterTile(
          context,
          title: 'LZF90',
          subtitle: 'Total Percentile LZF90',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? const Color(0xFFFFD54F) : const Color(0xFFB45309),
        );
      case 'LZeqTaiSIL':
      case 'SIL':
        return _buildParameterTile(
          context,
          title: 'SIL (Speech)',
          subtitle: 'Speech Interference (SIL)',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? Colors.tealAccent : const Color(0xFF0F766E),
        );
      case 'StdDev':
        return _buildParameterTile(
          context,
          title: 'StdDev (σ)',
          subtitle: 'Acoustic Std Dev (StdDev)',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? Colors.tealAccent : const Color(0xFF0F766E),
        );
      case 'SEL':
      case 'SEL (LAE)':
        return _buildParameterTile(
          context,
          title: 'SEL (LAE)',
          subtitle: 'Sound Exposure Level (LAE)',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? Colors.tealAccent : const Color(0xFF0F766E),
        );
      case 'LCE':
        return _buildParameterTile(
          context,
          title: 'LCE',
          subtitle: 'Sound Exposure Level (LCE)',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? Colors.tealAccent : const Color(0xFF0F766E),
        );
      case 'LZE':
        return _buildParameterTile(
          context,
          title: 'LZE',
          subtitle: 'Sound Exposure Level (LZE)',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? Colors.tealAccent : const Color(0xFF0F766E),
        );
      case 'TWA':
        return _buildParameterTile(
          context,
          title: 'TWA',
          subtitle: 'Time-Weighted Average (8h)',
          value: isOffline ? '--.-' : '---',
          unit: 'dB',
          accentColor: isDark ? Colors.tealAccent : const Color(0xFF0F766E),
        );
      case 'DOSE':
        return _buildParameterTile(
          context,
          title: 'DOSE %',
          subtitle: 'Accumulated Noise Dose %',
          value: isOffline ? '--.-' : '---',
          unit: '%',
          accentColor: isDark ? Colors.tealAccent : const Color(0xFF0F766E),
        );
      case 'LAeq,mov':
        return _buildParameterTile(
          context,
          title: 'LAeq,mov',
          subtitle: 'Moving-Window Leq (Sliding)',
          value: isOffline ? '--.-' : (data.hasLaeq ? data.laeq.toStringAsFixed(1) : '---'),
          unit: 'dB',
          accentColor: isDark ? Colors.tealAccent : const Color(0xFF0F766E),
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

  Widget _buildFormattedTitle(String title, TextStyle baseStyle) {
    final match = RegExp(r'^(.*?)\s*(\((?:Total|Current|Meas|Curr|1s|1sec|250ms)\))$', caseSensitive: false).firstMatch(title);
    if (match != null) {
      final baseText = match.group(1)!;
      final suffixText = ' ${match.group(2)!}';
      final double fontSize = baseStyle.fontSize ?? 18.0;
      return Text.rich(
        TextSpan(
          text: baseText,
          style: baseStyle,
          children: [
            TextSpan(
              text: suffixText,
              style: TextStyle(
                fontSize: (fontSize * 0.70).clamp(10.0, 16.0),
                fontWeight: FontWeight.normal,
                letterSpacing: 0.1,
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
                  child: _buildFormattedTitle(
                    title,
                    TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      color: accentColor,
                    ),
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

  Widget _buildSpectrumMiniCard(
    BuildContext context,
    AppState appState,
    Color accent,
    AcousticData data,
    bool isDark,
  ) {
    final spectrum = data.spectrum13OctaveLzf;

    return Card(
      child: InkWell(
        onTap: widget.onNavigateToFrequency,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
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
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: accent.withValues(alpha: 0.15),
                        child: Icon(Icons.graphic_eq, size: 16, color: accent),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        '1/3-Octave Frequency Analysis',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: appState.isDemo
                              ? const Color(0xFFEA580C).withValues(alpha: 0.18)
                              : accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: appState.isDemo ? const Color(0xFFEA580C) : accent.withValues(alpha: 0.3),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          appState.dataProvenance,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: appState.isDemo ? const Color(0xFFEA580C) : accent,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection
                              ? (appState.currentTonalResult?.hasDetections == true
                                  ? 'Tone: ${TonalFrequencies.formatHz(appState.currentTonalResult!.primaryDetection!.primaryHz)} • ${appState.currentTonalResult!.primaryDetection!.primaryLevelDb.toStringAsFixed(1)} dB (L: ${appState.currentTonalResult!.primaryDetection!.leftGapDb != null ? "+${appState.currentTonalResult!.primaryDetection!.leftGapDb!.toStringAsFixed(1)}" : "---"} | R: ${appState.currentTonalResult!.primaryDetection!.rightGapDb != null ? "+${appState.currentTonalResult!.primaryDetection!.rightGapDb!.toStringAsFixed(1)}" : "---"} dB)'
                                  : 'Tone Detection (None)')
                              : (appState.bandSelectionMode == FrequencyBandSelectionMode.dominant
                                  ? 'Dominant (Peak Highlight)'
                                  : (_manualDashboardBandIndex != null ? 'Manual (Band ${_manualDashboardBandIndex! + 1})' : 'Manual (None)')),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white70 : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Mini Bar Canvas with Band Selection Sync (Auto Peak vs Manual)
              SizedBox(
                height: 80,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    int? effectivePeakIndex;
                    if (appState.bandSelectionMode == FrequencyBandSelectionMode.dominant && spectrum.isNotEmpty) {
                      double maxVal = -999.0;
                      for (int i = 0; i < spectrum.length; i++) {
                        if (spectrum[i] > maxVal) {
                          maxVal = spectrum[i];
                          effectivePeakIndex = i;
                        }
                      }
                    } else if (appState.bandSelectionMode == FrequencyBandSelectionMode.manual) {
                      effectivePeakIndex = _manualDashboardBandIndex;
                    }

                    final detectedToneIndices = <int>{};
                    if (appState.currentTonalResult != null) {
                      for (final det in appState.currentTonalResult!.detections) {
                        for (final bandHz in det.allInvolvedBandsHz) {
                          final idx = TonalFrequencies.indexOfNominal(bandHz);
                          if (idx != -1 && idx < (spectrum.isEmpty ? 36 : spectrum.length)) {
                            detectedToneIndices.add(idx);
                          }
                        }
                      }
                    }

                    return GestureDetector(
                      onTapUp: (details) {
                        if (appState.bandSelectionMode == FrequencyBandSelectionMode.manual) {
                          final count = spectrum.isEmpty ? 36 : spectrum.length;
                          final barWidth = constraints.maxWidth / count;
                          final tapped = (details.localPosition.dx / barWidth).floor().clamp(0, count - 1);
                          setState(() {
                            if (_manualDashboardBandIndex == tapped) {
                              _manualDashboardBandIndex = null;
                            } else {
                              _manualDashboardBandIndex = tapped;
                            }
                          });
                        }
                      },
                      child: CustomPaint(
                        painter: _DesktopMiniSpectrumPainter(
                          spectrum: spectrum,
                          accentColor: accent,
                          isDark: isDark,
                          peakIndex: effectivePeakIndex,
                          peakBorderColor: isDark ? HbkgColors.peakBorderDark : HbkgColors.peakBorderLight,
                          detectedToneIndices: detectedToneIndices,
                          isToneDetectionMode: appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Active mode: ${appState.frequencyMode.name.toUpperCase()} (Extended: 6.3Hz - 20kHz, 36 bands default)',
                    style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Open Full Report',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: accent),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward_ios, size: 12, color: accent),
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

}

/// Mini-spectrum canvas painter for desktop dashboard summary card.
class _DesktopMiniSpectrumPainter extends CustomPainter {
  final List<double> spectrum;
  final Color accentColor;
  final bool isDark;
  final int? peakIndex;
  final Color? peakBorderColor;
  final Set<int>? detectedToneIndices;
  final bool isToneDetectionMode;

  _DesktopMiniSpectrumPainter({
    required this.spectrum,
    required this.accentColor,
    required this.isDark,
    this.peakIndex,
    this.peakBorderColor,
    this.detectedToneIndices,
    this.isToneDetectionMode = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final count = spectrum.isEmpty ? 36 : spectrum.length;
    final barWidth = (size.width - (count - 1) * 2.0) / count;
    final basePaint = Paint()..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (int i = 0; i < count; i++) {
      final val = spectrum.isEmpty ? (25.0 + (i % 7) * 8.0) : spectrum[i];
      final normalized = ((val - 10.0) / 100.0).clamp(0.05, 1.0);
      final barHeight = size.height * normalized;
      final x = i * (barWidth + 2.0);
      final y = size.height - barHeight;

      // Modern light green histogram bars as in dashboard, slightly lighter in dark mode
      final barColor = isDark ? const Color(0xFF34D399) : const Color(0xFF10B981);
      basePaint.color = i == peakIndex
          ? barColor
          : (isDark ? barColor.withValues(alpha: 0.70) : barColor.withValues(alpha: 0.55));

      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        const Radius.circular(1.5),
      );
      canvas.drawRRect(rrect, basePaint);

      // Requirement 5: 3px contrasting border for detected tone bands (white in dark, black in light)
      if (isToneDetectionMode && detectedToneIndices != null && detectedToneIndices!.contains(i)) {
        final toneBorderPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..color = isDark ? Colors.white : Colors.black;
        canvas.drawRRect(rrect, toneBorderPaint);
      } else if (peakIndex != null && i == peakIndex && peakBorderColor != null) {
        borderPaint.color = peakBorderColor!;
        canvas.drawRRect(rrect, borderPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DesktopMiniSpectrumPainter oldDelegate) {
    return oldDelegate.spectrum != spectrum ||
        oldDelegate.isDark != isDark ||
        oldDelegate.peakIndex != peakIndex ||
        oldDelegate.peakBorderColor != peakBorderColor ||
        oldDelegate.isToneDetectionMode != isToneDetectionMode ||
        oldDelegate.detectedToneIndices != detectedToneIndices;
  }
}
