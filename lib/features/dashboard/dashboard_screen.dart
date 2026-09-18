import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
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
            // Top Status & Independent Local Logging Bar
            _buildControlToolbar(context, appState, sessionManager, accent),

            const SizedBox(height: 16),

            // Real-time Sound Level Bar Meter
            _buildLevelBarMeter(context, data.laf, accent),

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
                      value: data.laf.toStringAsFixed(1),
                      unit: 'dB',
                      accentColor: accent,
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LAS',
                      subtitle: 'Slow A-Weighted',
                      value: data.las.toStringAsFixed(1),
                      unit: 'dB',
                      accentColor: HbkgColors.blueSecondary,
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LCpeak',
                      subtitle: 'Peak C-Weighted',
                      value: data.lcpeak.toStringAsFixed(1),
                      unit: 'dB',
                      accentColor: data.isOverload ? HbkgColors.redOverload : HbkgColors.amberWarning,
                      badge: data.isOverload ? 'OVERLOAD' : null,
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LAeq',
                      subtitle: 'Equivalent Level',
                      value: data.laeq.toStringAsFixed(1),
                      unit: 'dB',
                      accentColor: Colors.white,
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LCeq',
                      subtitle: 'C-Weighted Eq',
                      value: data.lceq.toStringAsFixed(1),
                      unit: 'dB',
                      accentColor: HbkgColors.purpleTertiary,
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LCeq - LAeq',
                      subtitle: 'Low Freq Balance',
                      value: data.lceqMinusLaeq.toStringAsFixed(1),
                      unit: 'dB',
                      accentColor: Colors.cyanAccent,
                    ),
                    // Impulsive prominence: LAIeq - LAFeq per user requirement
                    _buildParameterTile(
                      context,
                      title: 'LAIeq - LAFeq',
                      subtitle: 'Impulsive Prominence',
                      value: data.laieqMinusLafeq.toStringAsFixed(1),
                      unit: 'dB',
                      accentColor: const Color(0xFFFF4081),
                    ),
                    _buildParameterTile(
                      context,
                      title: 'LZeq',
                      subtitle: 'Linear / Zero Weighting',
                      value: data.lzeq.toStringAsFixed(1),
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
                  'Active mode: ${appState.frequencyMode == FrequencyMode.extended ? "Extended (6.3Hz - 20kHz, 36 bands)" : (appState.frequencyMode == FrequencyMode.infraSound ? "Infra-sound (1Hz - 20kHz, 44 bands)" : "Normal (12.5Hz - 20kHz, 33 bands)")}. View live spectrum plot & band table in the Frequency Analysis tab.',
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
                  Icons.sensors,
                  color: accent,
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          appState.deviceInfo.model,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        if (appState.isDemo) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: HbkgColors.amberWarning.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(color: HbkgColors.amberWarning, width: 0.8),
                            ),
                            child: const Text('Realistic Demo',
                                style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: HbkgColors.amberWarning)),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      'Batt: ${appState.deviceInfo.batteryPercent}% | Setup: ${appState.deviceInfo.activeProfile}',
                      style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                    ),
                  ],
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
                    onPressed: () => sessionManager.startLogging(),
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

  Widget _buildLevelBarMeter(BuildContext context, double level, Color accent) {
    final clamped = level.clamp(20.0, 130.0);
    final ratio = (clamped - 20.0) / 110.0;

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
                Text('${level.toStringAsFixed(1)} dB',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold, color: accent)),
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
