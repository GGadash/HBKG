import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/models/acoustic_data.dart';
import '../../../core/models/slm_state.dart';
import '../../../core/models/marker_model.dart';
import '../../../core/models/tonal_detection_models.dart';
import '../../../core/session/session_manager.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import '../../common/slm_gps_status_badge.dart';
import '../../metadata/metadata_dialog.dart';
import '../../about/slm_about_data_dialog.dart';
import 'dashboard_parameter_dialog.dart';
import 'slm_hardware_gps_card.dart';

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
    final appState = context.watch<AppState>();
    final sessionManager = context.watch<SessionManager>();
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final data = appState.latestData;

    return SafeArea(
      child: Container(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF0F172A)
            : const Color(0xFFF8FAFC),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTopHudPane(
                context,
                appState,
                sessionManager,
                accent,
                data,
              ),
              const SizedBox(height: 8),
              _buildBottomDetailsPane(
                context,
                appState,
                sessionManager,
                accent,
                data,
              ),
            ],
          ),
        ),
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

    final enabledParams = appState.mobileDashboardParameterOrder.where((p) {
      if (appState.dashboardEnabledParameters.contains(p)) return true;
      if (p.endsWith(' (Total)') &&
          appState.dashboardEnabledParameters.contains(p.replaceAll(' (Total)', ''))) {
        return true;
      }
      if (p.endsWith(' (Current)') &&
          (appState.dashboardEnabledParameters.contains('LAeq,t') ||
              appState.dashboardEnabledParameters.contains(p.replaceAll(' (Current)', '')))) {
        return true;
      }
      if (p.endsWith(' (Meas)') &&
          appState.dashboardEnabledParameters.contains(p.replaceAll(' (Meas)', ''))) {
        return true;
      }
      if (appState.dashboardEnabledParameters.contains('$p (Meas)')) {
        return true;
      }
      return false;
    }).toList();
    final List<String> activeParams = List.of(enabledParams);
    for (final p in AppState.defaultMobileDashboardParameters) {
      if (activeParams.length >= 10) break;
      if (!activeParams.contains(p)) {
        activeParams.add(p);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Compact Header: Status, Battery, Measurement Badge, Customize Button, Wake/ID
        _buildCompactStatusBar(context, appState, accent),

        const SizedBox(height: 6),

        // 2. Top Part: Real-Time Horizontal dB Bar Meter for LAF (10-90 dB default, 0-140 dB extended)
        _buildHorizontalLafBar(context, data.laf, accent, isOffline),

        const SizedBox(height: 6),

        // 3. Four-Part Parameter Section:
        // Top-Left: Big LAeq (Label + Value below)
        // Top-Right: 2 Horizontal Rows (LAF10, LAF50)
        // Bottom-Left: 2 Horizontal Rows (LAF90, LCpeak)
        // Bottom-Right: 2 Horizontal Rows (LAIeq-LAFeq, LCFeq-LAFeq)
        _buildFourPartParameterSection(
          context,
          activeParams,
          data,
          accent,
          isOffline,
          isDark,
          appState.isMeasuringOrLoaded,
          appState.dashboardScale,
        ),

        const SizedBox(height: 6),

        // 4. Ergonomic Thumb-Zone Measurement Controls (Order: Lock, Stop, Pause, Start)
        _buildThumbMeasurementControls(context, appState, sessionManager, accent),
      ],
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

  Widget _buildFourPartParameterSection(
    BuildContext context,
    List<String> activeParams,
    AcousticData data,
    Color accent,
    bool isOffline,
    bool isDark,
    bool isMeasuringOrLoaded,
    double scale,
  ) {
    // 10 Parameters matching PPTX layout:
    // Left: Top Hero LAeq (spans 3 rows), then LCeq, LAIeq-LAFeq, LCFeq-LAFeq
    // Right: LAF10, LAF50, LAF90, LAFmax, LCFmax, LCpeak
    final param0 = activeParams.isNotEmpty ? activeParams[0] : 'LAeq (Total)';
    final param1 = activeParams.length > 1 ? activeParams[1] : 'LAF10';
    final param2 = activeParams.length > 2 ? activeParams[2] : 'LAF50';
    final param3 = activeParams.length > 3 ? activeParams[3] : 'LAF90';
    final param4 = activeParams.length > 4 ? activeParams[4] : 'LCeq (Total)';
    final param5 = activeParams.length > 5 ? activeParams[5] : 'LAFmax (Meas)';
    final param6 = activeParams.length > 6 ? activeParams[6] : 'LAIeq - LAFeq';
    final param7 = activeParams.length > 7 ? activeParams[7] : 'LCFmax (Meas)';
    final param8 = activeParams.length > 8 ? activeParams[8] : 'LCFeq - LAFeq';
    final param9 = activeParams.length > 9 ? activeParams[9] : 'LCpeak (Meas)';

    final info0 = _resolveParamInfo(param0, data, isOffline, accent, isMeasuringOrLoaded, isDark);
    final info1 = _resolveParamInfo(param1, data, isOffline, accent, isMeasuringOrLoaded, isDark);
    final info2 = _resolveParamInfo(param2, data, isOffline, accent, isMeasuringOrLoaded, isDark);
    final info3 = _resolveParamInfo(param3, data, isOffline, accent, isMeasuringOrLoaded, isDark);
    final info4 = _resolveParamInfo(param4, data, isOffline, accent, isMeasuringOrLoaded, isDark);
    final info5 = _resolveParamInfo(param5, data, isOffline, accent, isMeasuringOrLoaded, isDark);
    final info6 = _resolveParamInfo(param6, data, isOffline, accent, isMeasuringOrLoaded, isDark);
    final info7 = _resolveParamInfo(param7, data, isOffline, accent, isMeasuringOrLoaded, isDark);
    final info8 = _resolveParamInfo(param8, data, isOffline, accent, isMeasuringOrLoaded, isDark);
    final info9 = _resolveParamInfo(param9, data, isOffline, accent, isMeasuringOrLoaded, isDark);

    final halfHeight = (126.0 * scale).roundToDouble();

    return Column(
      children: [
        // Top Half: Left = Hero LAeq (same height as triple box, single line), Right = 3 Rows (LAF10, LAF50, LAF90)
        SizedBox(
          height: halfHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildHeroBox(context, info0, isDark, accent, data, scale),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildTripleRowBox(context, info1, info2, info3, isDark, scale),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // Bottom Half: Left = 3 Rows (LCeq, LAIeq-LAFeq, LCFeq-LAFeq), Right = 3 Rows (LAFmax, LCFmax, LCpeak)
        SizedBox(
          height: halfHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildTripleRowBox(context, info4, info6, info8, isDark, scale),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildTripleRowBox(context, info5, info7, info9, isDark, scale),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormattedTitle(
    String title,
    TextStyle baseStyle, {
    Color? suffixColor,
  }) {
    final match = RegExp(r'^(.*?)\s*(\((?:Total|Current|Meas|Curr|1s|1sec|250ms)\))$', caseSensitive: false).firstMatch(title);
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
                fontSize: (fontSize * 0.72).clamp(9.0, 18.0),
                fontWeight: FontWeight.normal,
                letterSpacing: 0.1,
                color: suffixColor ?? baseStyle.color?.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
        overflow: TextOverflow.ellipsis,
      );
    }
    return Text(title, style: baseStyle, overflow: TextOverflow.ellipsis);
  }

  Widget _buildHeroBox(
    BuildContext context,
    (String, String, String, Color) info,
    bool isDark,
    Color accent,
    AcousticData data,
    double scale,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: (10.0 * scale).clamp(8.0, 16.0),
        vertical: (8.0 * scale).clamp(6.0, 14.0),
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left: Parameter Title + optional OVLD
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildFormattedTitle(
                    info.$1,
                    TextStyle(
                      fontSize: (16.0 * scale).clamp(14.0, 26.0),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  if (data.isOverload) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: HbkgColors.redOverload,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const Text('OVLD', style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ],
                ],
              ),
              const SizedBox(width: 8),
              // Right: Value and Unit in same line
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    info.$3,
                    style: TextStyle(
                      fontSize: (22.0 * scale).clamp(18.0, 34.0),
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: data.isOverload ? HbkgColors.redOverload : info.$4,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'dB',
                    style: TextStyle(
                      fontSize: (12.0 * scale).clamp(10.0, 18.0),
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white60 : const Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTripleRowBox(
    BuildContext context,
    (String, String, String, Color) infoA,
    (String, String, String, Color) infoB,
    (String, String, String, Color) infoC,
    bool isDark,
    double scale,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: (5.0 * scale).clamp(3.0, 10.0),
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: _buildSingleRowParameter(context, infoA, isDark, scale),
            ),
          ),
          Divider(height: 1, thickness: 0.5, color: isDark ? Colors.white10 : Colors.black12),
          Expanded(
            child: Center(
              child: _buildSingleRowParameter(context, infoB, isDark, scale),
            ),
          ),
          Divider(height: 1, thickness: 0.5, color: isDark ? Colors.white10 : Colors.black12),
          Expanded(
            child: Center(
              child: _buildSingleRowParameter(context, infoC, isDark, scale),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSingleRowParameter(
    BuildContext context,
    (String, String, String, Color) info,
    bool isDark,
    double scale,
  ) {
    final isExp = info.$2.contains('Experimental');
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: _buildFormattedTitle(
                  info.$1,
                  TextStyle(
                    fontSize: (13.5 * scale).clamp(11.5, 20.0),
                    fontWeight: FontWeight.bold,
                    color: info.$4,
                  ),
                ),
              ),
              if (isExp) ...[
                const SizedBox(width: 3),
                const Text(
                  '*',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amberAccent),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '${info.$3} dB',
          style: TextStyle(
            fontSize: (14.5 * scale).clamp(12.5, 22.0),
            fontWeight: FontWeight.w900,
            fontFamily: 'monospace',
            fontFeatures: const [FontFeature.tabularFigures()],
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
      ],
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
                : (isDemo ? const Color(0xFFEA580C) : Colors.redAccent),
          ),
        ),
        const SizedBox(width: 6),
        // Device info & Active Measurement
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isConnected
                    ? '${appState.deviceInfo.model} #${appState.deviceInfo.serialNumber}'
                    : (isDemo ? 'DEMO SIMULATOR ACTIVE' : 'Offline / No SLM'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isDemo ? const Color(0xFFEA580C) : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              if (appState.activeMeasurementDisplayName.isNotEmpty)
                Text(
                  appState.activeMeasurementDisplayName +
                      (appState.activeMeasurementFileName.isNotEmpty && !appState.activeMeasurementFileName.startsWith('---')
                          ? ' (${appState.activeMeasurementFileName})'
                          : ''),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: HbkgColors.blueSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
            ],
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
        const SizedBox(width: 4),
        const SlmGpsStatusBadge(compact: true),
        const SizedBox(width: 4),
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
        // SLM About Data Dialog Button
        IconButton(
          icon: const Icon(Icons.info_outline, size: 16, color: HbkgColors.blueSecondary),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          tooltip: 'SLM About Data & Hardware Info',
          onPressed: () => SlmAboutDataDialog.show(context),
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

    if (appState.isDemo) {
      label = 'DEMO SIM';
      color = const Color(0xFFEA580C);
    } else if (appState.isOffline) {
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
        // 1. Keypad Arm Guard Toggle (Lock)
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

        // 2. Stop Button (HBK 2255 left position)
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
        const SizedBox(width: 6),

        // 3. Pause / Resume Button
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

        // 4. Start / Run Button (HBK 2255 right position)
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Live 1/3-Octave Spectrum Quick Card (50% Increased Height: 80dp)
        _buildSpectrumMiniCard(context, appState, accent, data),

        const SizedBox(height: 8),

        // 2. Acoustic Event Markers Thumb-Tagging Bar
        _buildAcousticMarkersSection(context, appState),

        const SizedBox(height: 8),

        // 3. Collapsible Card: Integrating Cumulative Leq & Balance (Collapsed by default)
        _buildIntegratingMetricsCard(context, data, accent, appState.isOffline),

        const SizedBox(height: 8),

        // 4. Collapsible Card: Extrema & Peak Sound Levels (Collapsed by default)
        _buildPeakMetricsCard(
          context,
          data,
          accent,
          appState.isOffline,
          appState.isMeasuringOrLoaded,
        ),

        const SizedBox(height: 8),

        // 5. Collapsible Card: Live Time-Weighted Levels (Fast, Slow, Impulse) (Collapsed by default)
        _buildTimeWeightedMetricsCard(context, data, accent, appState.isOffline),

        const SizedBox(height: 8),

        // 6. Collapsible Card: Project Metadata & Geolocation (Collapsed by default)
        _buildProjectMetadataCard(context, appState),

        const SizedBox(height: 8),

        // 7. SLM About Data & Hardware GNSS Coordinates Card
        const SlmHardwareGpsCard(
          isCompact: true,
          showAllAboutData: true,
          title: 'SLM ABOUT DATA',
        ),
      ],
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
                      color: (appState.isDemo ? const Color(0xFFEA580C) : accent).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      appState.dataProvenance,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: appState.isDemo ? const Color(0xFFEA580C) : accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Mini Bar Canvas with Band Selection Sync (Tone Detection vs Dominant vs Manual)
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
                          if (idx != -1 && idx < (spectrum.isEmpty ? 33 : spectrum.length)) {
                            detectedToneIndices.add(idx);
                          }
                        }
                      }
                    }

                    return GestureDetector(
                      onTapUp: (details) {
                        if (appState.bandSelectionMode == FrequencyBandSelectionMode.manual) {
                          final count = spectrum.isEmpty ? 33 : spectrum.length;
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
                        painter: _MiniSpectrumPainter(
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
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Mode: ${appState.frequencyMode.name.toUpperCase()} • ${appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection ? (appState.currentTonalResult?.hasDetections == true ? "Tone: ${TonalFrequencies.formatHz(appState.currentTonalResult!.primaryDetection!.primaryHz)} • ${appState.currentTonalResult!.primaryDetection!.primaryLevelDb.toStringAsFixed(1)} dB (L: ${appState.currentTonalResult!.primaryDetection!.leftGapDb != null ? "+${appState.currentTonalResult!.primaryDetection!.leftGapDb!.toStringAsFixed(1)}" : "---"} | R: ${appState.currentTonalResult!.primaryDetection!.rightGapDb != null ? "+${appState.currentTonalResult!.primaryDetection!.rightGapDb!.toStringAsFixed(1)}" : "---"} dB)" : "Tone Detection (None)") : (appState.bandSelectionMode == FrequencyBandSelectionMode.dominant ? "Dominant (Peak Highlight)" : (_manualDashboardBandIndex != null ? "Manual (Band ${_manualDashboardBandIndex! + 1})" : "Manual (None)"))}',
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
                    const Icon(Icons.bookmark_border, size: 16, color: Colors.amberAccent),
                    const SizedBox(width: 6),
                    const Text(
                      'Acoustic Event Markers',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    if (appState.activeMeasurementDisplayName.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: HbkgColors.blueSecondary.withValues(alpha: 0.4), width: 0.8),
                        ),
                        child: Text(
                          appState.activeMeasurementDisplayName,
                          style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.white70),
                        ),
                      ),
                    ],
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
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(
                      color: appState.autoSyncMarkersToSlm ? HbkgColors.greenLive.withValues(alpha: 0.5) : Colors.white24,
                    ),
                    foregroundColor: appState.autoSyncMarkersToSlm ? HbkgColors.greenLive : Colors.white38,
                  ),
                  icon: Icon(
                    appState.autoSyncMarkersToSlm ? Icons.cloud_sync : Icons.cloud_off_outlined,
                    size: 12,
                    color: appState.autoSyncMarkersToSlm ? HbkgColors.greenLive : Colors.white38,
                  ),
                  label: Text(
                    appState.autoSyncMarkersToSlm ? 'Auto Push: ON' : 'Auto Push: OFF',
                    style: TextStyle(
                      fontSize: 10,
                      color: appState.autoSyncMarkersToSlm ? HbkgColors.greenLive : Colors.white38,
                      fontWeight: appState.autoSyncMarkersToSlm ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  onPressed: () async {
                    final next = !appState.autoSyncMarkersToSlm;
                    await appState.setAutoSyncMarkersToSlm(next);
                    if (context.mounted) {
                      StorageService.showNotification(
                        context,
                        next
                            ? 'SLM Auto Push ENABLED: Markers will sync to instrument on measurement stop.'
                            : 'SLM Auto Push DISABLED: Markers remain local until manually pushed.',
                        icon: next ? Icons.cloud_sync : Icons.cloud_off,
                        color: next ? HbkgColors.greenLive : HbkgColors.amberWarning,
                      );
                    }
                  },
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(
                      color: appState.isConnected ? HbkgColors.blueSecondary.withValues(alpha: 0.6) : Colors.white24,
                    ),
                    foregroundColor: appState.isConnected ? HbkgColors.blueSecondary : Colors.white38,
                  ),
                  icon: Icon(
                    Icons.cloud_upload_outlined,
                    size: 12,
                    color: appState.isConnected ? HbkgColors.blueSecondary : Colors.white38,
                  ),
                  label: Text(
                    'Push to SLM',
                    style: TextStyle(
                      fontSize: 10,
                      color: appState.isConnected ? HbkgColors.blueSecondary : Colors.white38,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => appState.syncMarkersToSlm(context: context),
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
        initiallyExpanded: false,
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
                  'LAeq (Total)',
                  isOffline ? '--.-' : (data.hasLaeqMeas ? data.laeqMeas.toStringAsFixed(1) : '---'),
                  'Total Leq (A)',
                  accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LCeq (Total)',
                  isOffline ? '--.-' : (data.hasLceq ? data.effectiveLceq.toStringAsFixed(1) : '---'),
                  'Total Leq (C)',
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
                  'LZeq (Total)',
                  isOffline ? '--.-' : (data.hasLzeq ? data.lzeq.toStringAsFixed(1) : '---'),
                  'Total Leq (Z)',
                  Colors.amberAccent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LCFeq - LAFeq',
                  isOffline ? '--.-' : ((data.hasLceq && data.hasLaeq) ? data.lceqMinusLaeq.toStringAsFixed(1) : '---'),
                  'LC-LA Balance',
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
                  'KI Penalty',
                  const Color(0xFFFF4081),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAeq (1s)',
                  isOffline ? '--.-' : data.laeqShort.toStringAsFixed(1),
                  '1s Leq (A)',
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
                  'Peak L10',
                  const Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAF50',
                  isOffline ? '--.-' : (data.hasLaf50 ? data.laf50.toStringAsFixed(1) : '---'),
                  'Median L50',
                  const Color(0xFF34D399),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAF90',
                  isOffline ? '--.-' : (data.hasLaf90 ? data.laf90.toStringAsFixed(1) : '---'),
                  'Floor L90',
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
    bool isMeasuringOrLoaded,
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
                  'LCpeak (1s)',
                  isOffline ? '--.-' : data.lcpeakCurrent.toStringAsFixed(1),
                  '1s Peak (C)',
                  Colors.amberAccent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LCpeak (Meas)',
                  isOffline ? '--.-' : (!isMeasuringOrLoaded ? '---' : (data.hasLcpeakMeas ? data.lcpeakMeas.toStringAsFixed(1) : '---')),
                  'Max Peak (C)',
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
                  isOffline ? '--.-' : (!isMeasuringOrLoaded ? '---' : (data.hasLzpeakMeas ? data.lzpeakMeas.toStringAsFixed(1) : '---')),
                  'Max Peak (Z)',
                  const Color(0xFFF472B6),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAFmax (Meas)',
                  isOffline ? '--.-' : (!isMeasuringOrLoaded ? '---' : (data.hasLafmax ? data.lafmax.toStringAsFixed(1) : '---')),
                  'Max LAF',
                  const Color(0xFFFB923C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildMetricTile(
            context,
            'LAFmin (Meas)',
            isOffline ? '--.-' : (!isMeasuringOrLoaded ? '---' : (data.hasLafmin ? data.lafmin.toStringAsFixed(1) : '---')),
            'Min LAF',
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
                  'LAF (250ms)',
                  isOffline ? '--.-' : data.laf.toStringAsFixed(1),
                  'Fast A (250ms)',
                  accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAS (250ms)',
                  isOffline ? '--.-' : (data.hasLas ? data.las.toStringAsFixed(1) : '---'),
                  'Slow A (250ms)',
                  HbkgColors.blueSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LAI (250ms)',
                  isOffline ? '--.-' : (data.hasLai ? data.lai.toStringAsFixed(1) : '---'),
                  'Impulse A (250ms)',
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
                  'LCF (250ms)',
                  isOffline ? '--.-' : (data.lcf > 0 ? data.lcf.toStringAsFixed(1) : '---'),
                  'Fast C (250ms)',
                  const Color(0xFF818CF8),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  'LZF (250ms)',
                  isOffline ? '--.-' : (data.lzf > 0 ? data.lzf.toStringAsFixed(1) : '---'),
                  'Fast Z (250ms)',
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
          _buildFormattedTitle(title, TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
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
    bool isMeasuringOrLoaded,
    bool isDark,
  ) {
    return resolveParamInfo(
      paramKey,
      data,
      isOffline,
      accent,
      isMeasuringOrLoaded: isMeasuringOrLoaded,
      isDark: isDark,
      isMobile: true,
    );
  }
}

/// Lightweight mini-spectrum canvas painter for mobile summary cards.
class _MiniSpectrumPainter extends CustomPainter {
  final List<double> spectrum;
  final Color accentColor;
  final bool isDark;
  final int? peakIndex;
  final Color? peakBorderColor;
  final Set<int>? detectedToneIndices;
  final bool isToneDetectionMode;

  _MiniSpectrumPainter({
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
    final count = spectrum.isEmpty ? 33 : spectrum.length;
    final barWidth = (size.width - (count - 1) * 1.5) / count;
    final basePaint = Paint()..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (int i = 0; i < count; i++) {
      final val = spectrum.isEmpty ? (25.0 + (i % 7) * 8.0) : spectrum[i];
      final normalized = ((val - 10.0) / 100.0).clamp(0.05, 1.0);
      final barHeight = size.height * normalized;
      final x = i * (barWidth + 1.5);
      final y = size.height - barHeight;

      // Modern light green histogram bars as praised by user, slightly lighter in dark mode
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
  bool shouldRepaint(covariant _MiniSpectrumPainter oldDelegate) {
    return oldDelegate.spectrum != spectrum ||
        oldDelegate.isDark != isDark ||
        oldDelegate.peakIndex != peakIndex ||
        oldDelegate.peakBorderColor != peakBorderColor ||
        oldDelegate.isToneDetectionMode != isToneDetectionMode ||
        oldDelegate.detectedToneIndices != detectedToneIndices;
  }
}
