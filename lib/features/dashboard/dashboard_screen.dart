import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/models/slm_state.dart';
import '../../core/session/session_manager.dart';
import '../../theme/hbkg_style.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Instrument Offline',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'No physical HBK 2255 / B&K 2245 is currently connected. Go to Connection to link your instrument or visit Demo Studio for simulation.',
                              style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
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

            const SizedBox(height: 16),

            // Real-time Sound Level Bar Meter
            _buildLevelBarMeter(context, data.laf, accent, appState.isOffline),

            const SizedBox(height: 16),

            // Main Acoustic Parameter Grid
            LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = constraints.maxWidth > 1100
                    ? 4
                    : (constraints.maxWidth > 700 ? 3 : 2);
                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.35,
                  children: [
                    _buildParameterTile(
                      context,
                      title: 'LAF',
                      subtitle: 'Fast A-Weighted',
                      value: appState.isOffline ? '--.-' : data.laf.toStringAsFixed(1),
                      unit: 'dB',
                      accentColor: accent,
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LAS',
                      subtitle: 'Slow A-Weighted',
                      value: appState.isOffline ? '--.-' : data.las.toStringAsFixed(1),
                      unit: 'dB',
                      accentColor: HbkgColors.blueSecondary,
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LCpeak',
                      subtitle: 'Peak C-Weighted',
                      value: appState.isOffline ? '--.-' : data.lcpeak.toStringAsFixed(1),
                      unit: 'dB',
                      accentColor: data.isOverload ? HbkgColors.redOverload : HbkgColors.amberWarning,
                      badge: data.isOverload ? 'OVERLOAD' : null,
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LAeq',
                      subtitle: 'Equivalent Level (Integration)',
                      value: appState.isOffline
                          ? '--.-'
                          : (data.hasCumulativeMetrics ? data.laeq.toStringAsFixed(1) : '---'),
                      unit: 'dB',
                      accentColor: Colors.white,
                      badge: (!appState.isOffline && !data.hasCumulativeMetrics) ? 'IDLE / NOT MEASURING' : null,
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LCeq',
                      subtitle: 'C-Weighted Eq',
                      value: appState.isOffline
                          ? '--.-'
                          : (data.hasCumulativeMetrics ? data.lceq.toStringAsFixed(1) : '---'),
                      unit: 'dB',
                      accentColor: HbkgColors.purpleTertiary,
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LCeq - LAeq',
                      subtitle: 'Low Freq Balance',
                      value: appState.isOffline
                          ? '--.-'
                          : (data.hasCumulativeMetrics ? data.lceqMinusLaeq.toStringAsFixed(1) : '---'),
                      unit: 'dB',
                      accentColor: Colors.cyanAccent,
                    ),
                    // Impulsive prominence: LAIeq - LAFeq
                    _buildParameterTile(
                      context,
                      title: 'LAIeq - LAFeq',
                      subtitle: 'Impulsive Prominence',
                      value: appState.isOffline
                          ? '--.-'
                          : (data.hasCumulativeMetrics ? data.laieqMinusLafeq.toStringAsFixed(1) : '---'),
                      unit: 'dB',
                      accentColor: const Color(0xFFFF4081),
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LZeq',
                      subtitle: 'Linear / Zero Weighting',
                      value: appState.isOffline
                          ? '--.-'
                          : (data.hasCumulativeMetrics ? data.lzeq.toStringAsFixed(1) : '---'),
                      unit: 'dB',
                      accentColor: const Color(0xFFFFD54F),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 16),

            // Quick Link Card to Frequency Analysis
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: accent.withValues(alpha: 0.15),
                  child: Icon(Icons.graphic_eq, color: accent),
                ),
                title: const Text('1/3-Octave Frequency Analysis',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  'Active mode: ${appState.frequencyMode.name.toUpperCase()} (Extended: 6.3Hz - 20kHz, 36 bands default). Provenance: ${appState.dataProvenance}',
                  style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          appState.isConnected
                              ? appState.deviceInfo.model
                              : (appState.isDemo ? 'HBK 2255 (Simulated)' : 'No Physical SLM Connected'),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(width: 6),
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
                      style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                    ),
                  ],
                ),
              ],
            ),

            // Center: SLM Hardware Measurement Controls
            if (appState.isConnected || appState.isDemo)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: appState.slmState == SlmMeasurementState.measuring
                          ? HbkgColors.amberWarning
                          : HbkgColors.greenLive,
                      side: BorderSide(
                        color: appState.slmState == SlmMeasurementState.measuring
                            ? HbkgColors.amberWarning
                            : HbkgColors.greenLive,
                      ),
                    ),
                    icon: Icon(
                      appState.slmState == SlmMeasurementState.measuring ? Icons.pause : Icons.play_arrow,
                      size: 16,
                    ),
                    label: Text(
                      appState.slmState == SlmMeasurementState.measuring ? 'Pause SLM' : 'Start SLM [Space]',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    onPressed: () => appState.startPauseMeasurement(),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.stop, size: 18, color: Colors.white70),
                    tooltip: 'Stop SLM Measurement [Esc]',
                    onPressed: () => appState.stopMeasurement(),
                  ),
                ],
              ),

            // Right: Separate Local PC Logging Controls
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isLogging && !isPaused)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.black,
                    ),
                    icon: const Icon(Icons.fiber_manual_record, size: 16),
                    label: const Text('Start Local Log', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: appState.isOffline ? null : () => sessionManager.startLogging(),
                  )
                else ...[
                  if (isLogging)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.pause, size: 16),
                      label: const Text('Pause Log'),
                      onPressed: () => sessionManager.pauseLogging(),
                    )
                  else
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: HbkgColors.amberWarning),
                      icon: const Icon(Icons.play_arrow, size: 16),
                      label: const Text('Resume Log'),
                      onPressed: () => sessionManager.resumeLogging(),
                    ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: HbkgColors.redOverload),
                    icon: const Icon(Icons.stop, size: 16),
                    label: const Text('Stop Log'),
                    onPressed: () => sessionManager.stopLogging(),
                  ),
                ],
                const SizedBox(width: 12),
                Chip(
                  label: Text(
                    isLogging
                        ? 'LOGGING (${sessionManager.totalRowsLoggedOnDisk} rec)'
                        : (isPaused ? 'PAUSED' : 'NOT LOGGING'),
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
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

  Widget _buildLevelBarMeter(BuildContext context, double level, Color accent, bool isOffline) {
    final clamped = level.clamp(20.0, 130.0);
    final ratio = isOffline ? 0.0 : (clamped - 20.0) / 110.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('SOUND LEVEL METER (LAF)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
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
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('20 dB', style: TextStyle(fontSize: 10, color: HbkgColors.textMuted)),
                Text('60 dB', style: TextStyle(fontSize: 10, color: HbkgColors.textMuted)),
                Text('85 dB (Alarm)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                Text('130 dB', style: TextStyle(fontSize: 10, color: HbkgColors.redOverload)),
              ],
            ),
          ],
        ),
      ),
    );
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
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: HbkgColors.redOverload,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: HbkgColors.textSecondary),
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  unit,
                  style: const TextStyle(fontSize: 13, color: HbkgColors.textSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
