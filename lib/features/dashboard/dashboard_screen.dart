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
    final data = appState.latestData;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Prominent Simulation Watermark / Badge if Demo
            if (appState.isDemo) _buildDemoBanner(context, appState),

            const SizedBox(height: 12),

            // Top Status & Independent Local Logging Bar
            _buildControlToolbar(context, appState, sessionManager),

            const SizedBox(height: 16),

            // Real-time Sound Level Bar Meter
            _buildLevelBarMeter(context, data.laf),

            const SizedBox(height: 16),

            // Main Acoustic Parameter Grid
            LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = constraints.maxWidth > 900
                    ? 4
                    : (constraints.maxWidth > 600 ? 3 : 2);
                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.4,
                  children: [
                    _buildParameterTile(
                      context,
                      title: 'LAF',
                      subtitle: 'Fast A-Weighted',
                      value: data.laf.toStringAsFixed(1),
                      unit: 'dB',
                      accentColor: HbkgColors.greenLive,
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
                  ],
                );
              },
            ),

            const SizedBox(height: 20),

            // Real-Time 1/3-Octave Spectrum Display
            _buildSpectrumDisplay(context, data.spectrum13Octave),
          ],
        ),
      ),
    );
  }

  Widget _buildDemoBanner(BuildContext context, AppState appState) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: HbkgColors.amberWarning.withValues(alpha: 0.15),
        border: Border.all(color: HbkgColors.amberWarning, width: 1.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.science_outlined, color: HbkgColors.amberWarning, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'DEMO SIMULATION ACTIVE — All measurements shown are simulated.',
              style: TextStyle(
                color: HbkgColors.amberWarning.withValues(alpha: 0.95),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          SegmentedButton<DemoProfile>(
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: const [
              ButtonSegment(value: DemoProfile.smooth, label: Text('Smooth')),
              ButtonSegment(value: DemoProfile.realistic, label: Text('Realistic')),
              ButtonSegment(value: DemoProfile.eventBased, label: Text('Event')),
            ],
            selected: {appState.demoEngine.profile},
            onSelectionChanged: (set) {
              if (set.isNotEmpty) appState.setDemoProfile(set.first);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildControlToolbar(
      BuildContext context, AppState appState, SessionManager sessionManager) {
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
            // Left: Device & Instrument State
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.sensors,
                  color: appState.isDemo ? HbkgColors.amberWarning : HbkgColors.greenLive,
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appState.deviceInfo.model,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      'Profile: ${appState.deviceInfo.activeProfile} | Batt: ${appState.deviceInfo.batteryPercent}%',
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
                      backgroundColor: HbkgColors.greenDark,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.fiber_manual_record, size: 16),
                    label: const Text('Start Local Log'),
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
                      ? HbkgColors.greenLive.withValues(alpha: 0.2)
                      : (isPaused ? HbkgColors.amberWarning.withValues(alpha: 0.2) : null),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelBarMeter(BuildContext context, double level) {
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
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold, color: HbkgColors.greenLive)),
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
                              HbkgColors.greenLive,
                              ratio > 0.6 ? HbkgColors.amberWarning : HbkgColors.greenLive,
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
                    fontSize: 18,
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
                    fontSize: 28,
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

  Widget _buildSpectrumDisplay(BuildContext context, List<double> spectrum) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '1/3-OCTAVE BAND REAL-TIME SPECTRUM',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                ),
                Text('20 Hz — 20 kHz',
                    style: TextStyle(fontSize: 11, color: HbkgColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 120,
              child: spectrum.isEmpty
                  ? const Center(child: Text('Awaiting spectrum data...'))
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(spectrum.length, (index) {
                        final bandVal = spectrum[index].clamp(0.0, 100.0);
                        final heightFactor = (bandVal / 100.0).clamp(0.05, 1.0);
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1.0),
                            child: FractionallySizedBox(
                              heightFactor: heightFactor,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: index % 3 == 0
                                      ? HbkgColors.greenLive
                                      : HbkgColors.blueSecondary.withValues(alpha: 0.8),
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
            ),
            const SizedBox(height: 6),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('20Hz', style: TextStyle(fontSize: 9, color: HbkgColors.textMuted)),
                Text('250Hz', style: TextStyle(fontSize: 9, color: HbkgColors.textMuted)),
                Text('1kHz', style: TextStyle(fontSize: 9, color: HbkgColors.textMuted)),
                Text('4kHz', style: TextStyle(fontSize: 9, color: HbkgColors.textMuted)),
                Text('20kHz', style: TextStyle(fontSize: 9, color: HbkgColors.textMuted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
