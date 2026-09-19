import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/acoustic_data.dart';
import '../../theme/hbkg_style.dart';

class DemoStudioScreen extends StatelessWidget {
  const DemoStudioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final data = appState.demoData;
    final engine = appState.demoEngine;

    // Frequencies for spectrum display
    List<String> frequencies;
    switch (appState.frequencyMode) {
      case FrequencyMode.infraSound:
        frequencies = AcousticData.infraSoundFrequencies;
        break;
      case FrequencyMode.extended:
        frequencies = AcousticData.extendedFrequencies;
        break;
      case FrequencyMode.normal:
        frequencies = AcousticData.normalFrequencies;
        break;
    }

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Banner: Explaining Demo Studio Isolation
            Card(
              color: HbkgColors.amberWarning.withValues(alpha: 0.1),
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: HbkgColors.amberWarning, width: 1.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: HbkgColors.amberWarning,
                      radius: 20,
                      child: Icon(Icons.science, color: Colors.black, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Demo Simulation Studio (Isolated Environment)',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Generates realistic acoustic profiles for offline exploration and evaluation. Main app views remain clean and unpolluted by simulated data.',
                            style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.8)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Global Demo Mode Toggle
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: appState.isDemo ? HbkgColors.amberWarning : Colors.white12,
                        foregroundColor: appState.isDemo ? Colors.black : Colors.white,
                      ),
                      icon: Icon(appState.isDemo ? Icons.check_circle : Icons.toggle_off_outlined),
                      label: Text(appState.isDemo ? 'Demo Active Globally' : 'Activate in Main Views'),
                      onPressed: () {
                        if (appState.isDemo) {
                          appState.deactivateDemoMode();
                        } else {
                          appState.activateDemoMode();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Simulator Profile & Generator Controls
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Simulation Parameters',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Profile Selector (Realistic default)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Acoustic Profile: ', style: TextStyle(fontSize: 12)),
                            const SizedBox(width: 6),
                            SegmentedButton<DemoProfile>(
                              style: const ButtonStyle(visualDensity: VisualDensity.compact),
                              segments: const [
                                ButtonSegment(
                                  value: DemoProfile.realistic,
                                  label: Text('Realistic (Default)'),
                                ),
                                ButtonSegment(
                                  value: DemoProfile.smooth,
                                  label: Text('Smooth Pink Noise'),
                                ),
                                ButtonSegment(
                                  value: DemoProfile.eventBased,
                                  label: Text('Event-based / Transient'),
                                ),
                              ],
                              selected: {engine.profile},
                              onSelectionChanged: (set) {
                                if (set.isNotEmpty) appState.setDemoProfile(set.first);
                              },
                            ),
                          ],
                        ),

                        // Frequency Mode Selector
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Frequency Mode: ', style: TextStyle(fontSize: 12)),
                            const SizedBox(width: 6),
                            SegmentedButton<FrequencyMode>(
                              style: const ButtonStyle(visualDensity: VisualDensity.compact),
                              segments: const [
                                ButtonSegment(
                                  value: FrequencyMode.infraSound,
                                  label: Text('1Hz - 20kHz'),
                                ),
                                ButtonSegment(
                                  value: FrequencyMode.extended,
                                  label: Text('6.3Hz - 20kHz (Default)'),
                                ),
                                ButtonSegment(
                                  value: FrequencyMode.normal,
                                  label: Text('12.5Hz - 20kHz'),
                                ),
                              ],
                              selected: {appState.frequencyMode},
                              onSelectionChanged: (set) {
                                if (set.isNotEmpty) appState.setFrequencyMode(set.first);
                              },
                            ),
                          ],
                        ),

                        // Lightweight Summary Save
                        OutlinedButton.icon(
                          icon: const Icon(Icons.save_alt, size: 16),
                          label: const Text('Save Demo Summary'),
                          onPressed: () => _saveDemoSummary(context, data),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Live Simulator Readouts Grid
            LayoutBuilder(
              builder: (context, constraints) {
                final count = constraints.maxWidth > 1000 ? 4 : (constraints.maxWidth > 650 ? 3 : 2);
                return GridView.count(
                  crossAxisCount: count,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.4,
                  children: [
                    _buildDemoTile('LAF (Simulated)', data.laf.toStringAsFixed(1), 'dB', accent),
                    _buildDemoTile('LAS (Simulated)', data.las.toStringAsFixed(1), 'dB', HbkgColors.blueSecondary),
                    _buildDemoTile('LAeq (Simulated)', data.laeq.toStringAsFixed(1), 'dB', Colors.white),
                    _buildDemoTile('LCpeak (Simulated)', data.lcpeak.toStringAsFixed(1), 'dB', HbkgColors.amberWarning),
                    _buildDemoTile('LCeq - LAeq', data.lceqMinusLaeq.toStringAsFixed(1), 'dB', Colors.cyanAccent),
                    _buildDemoTile('LAIeq - LAFeq', data.laieqMinusLafeq.toStringAsFixed(1), 'dB', const Color(0xFFFF4081)),
                    _buildDemoTile('LZeq (Simulated)', data.lzeq.toStringAsFixed(1), 'dB', const Color(0xFFFFD54F)),
                    _buildDemoTile('Elapsed Time', '${data.elapsedSeconds.toStringAsFixed(0)}s', 'sec', Colors.greenAccent),
                  ],
                );
              },
            ),

            const SizedBox(height: 16),

            // Simulated 1/3 Octave Spectrum Preview
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Simulated 1/3-Octave Spectrum Distribution',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'LAeq: ${data.laeq.toStringAsFixed(1)} dB | LZeq: ${data.lzeq.toStringAsFixed(1)} dB',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 160,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(frequencies.length, (idx) {
                          final val = idx < data.spectrum13Octave.length ? data.spectrum13Octave[idx] : 45.0;
                          final heightRatio = (val / 110.0).clamp(0.05, 1.0);

                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 1.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  FractionallySizedBox(
                                    heightFactor: heightRatio,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: accent.withValues(alpha: 0.8),
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  if (idx % 3 == 0)
                                    Text(
                                      frequencies[idx],
                                      style: const TextStyle(fontSize: 7, color: HbkgColors.textMuted),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDemoTile(String title, String value, String unit, Color color) {
    return Card(
      color: Colors.white.withValues(alpha: 0.03),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.bold)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                ),
                const SizedBox(width: 4),
                Text(unit, style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _saveDemoSummary(BuildContext context, AcousticData data) {
    final csv = StringBuffer();
    csv.writeln('Parameter,Value,Unit');
    csv.writeln('Timestamp,${data.timestamp.toIso8601String()},ISO');
    csv.writeln('LAF,${data.laf.toStringAsFixed(1)},dB');
    csv.writeln('LAS,${data.las.toStringAsFixed(1)},dB');
    csv.writeln('LAeq,${data.laeq.toStringAsFixed(1)},dB');
    csv.writeln('LCeq,${data.lceq.toStringAsFixed(1)},dB');
    csv.writeln('LZeq,${data.lzeq.toStringAsFixed(1)},dB');
    csv.writeln('LCpeak,${data.lcpeak.toStringAsFixed(1)},dB');
    csv.writeln('LZpeak,${data.lzpeak.toStringAsFixed(1)},dB');
    csv.writeln('LCeq-LAeq,${data.lceqMinusLaeq.toStringAsFixed(1)},dB');
    csv.writeln('LAIeq-LAFeq,${data.laieqMinusLafeq.toStringAsFixed(1)},dB');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle_outline, color: HbkgColors.greenLive),
            SizedBox(width: 8),
            Text('Demo Summary Saved'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Main values captured from active simulation:'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                csv.toString(),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
