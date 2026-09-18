import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/acoustic_data.dart';
import '../../theme/hbkg_style.dart';

class FrequencyAnalysisScreen extends StatelessWidget {
  const FrequencyAnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final data = appState.latestData;

    // Determine frequencies based on selected mode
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

    final spectrum = data.spectrum13Octave;

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Frequency Mode Selector & Broadband Summary Card
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '1/3-OCTAVE FREQUENCY ANALYSIS',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 1.1),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'IEC 61260 class 1 octave band filtering. ${frequencies.length} bands + broadband totals.',
                          style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                        ),
                      ],
                    ),

                    // 3 Frequency Range Modes
                    SegmentedButton<FrequencyMode>(
                      style: const ButtonStyle(visualDensity: VisualDensity.compact),
                      segments: const [
                        ButtonSegment(
                          value: FrequencyMode.infraSound,
                          label: Text('Infra-sound (1Hz)'),
                        ),
                        ButtonSegment(
                          value: FrequencyMode.extended,
                          label: Text('Extended (6.3Hz)'),
                        ),
                        ButtonSegment(
                          value: FrequencyMode.normal,
                          label: Text('Normal (12.5Hz)'),
                        ),
                      ],
                      selected: {appState.frequencyMode},
                      onSelectionChanged: (set) {
                        if (set.isNotEmpty) appState.setFrequencyMode(set.first);
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Dynamic Layout: Horizontal on wide desktop setup, vertical on mobile taller setup
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 900;

                  return isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Left: Frequency Spectrum Graph
                            Expanded(
                              flex: 3,
                              child: _buildSpectrumGraphCard(
                                context,
                                frequencies,
                                spectrum,
                                data.laeq,
                                data.lzeq,
                                accent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Right: Data Value Table
                            Expanded(
                              flex: 2,
                              child: _buildSpectrumTableCard(
                                context,
                                frequencies,
                                spectrum,
                                data.laeq,
                                data.lzeq,
                                accent,
                              ),
                            ),
                          ],
                        )
                      : SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Top: Graph
                              SizedBox(
                                height: 320,
                                child: _buildSpectrumGraphCard(
                                  context,
                                  frequencies,
                                  spectrum,
                                  data.laeq,
                                  data.lzeq,
                                  accent,
                                ),
                              ),
                              const SizedBox(height: 12),
                              // Bottom: Table
                              SizedBox(
                                height: 380,
                                child: _buildSpectrumTableCard(
                                  context,
                                  frequencies,
                                  spectrum,
                                  data.laeq,
                                  data.lzeq,
                                  accent,
                                ),
                              ),
                            ],
                          ),
                        );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpectrumGraphCard(
    BuildContext context,
    List<String> frequencies,
    List<double> spectrum,
    double laeq,
    double lzeq,
    Color accent,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'SPECTRUM BAR GRAPH',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                ),
                Row(
                  children: [
                    _buildLegendItem('1/3 Octave Bands', accent),
                    const SizedBox(width: 14),
                    _buildLegendItem('LAeq', Colors.white),
                    const SizedBox(width: 14),
                    _buildLegendItem('LZeq', HbkgColors.amberWarning),
                  ],
                ),
              ],
            ),
            const Divider(height: 20),

            // Bar Chart Canvas
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // 1/3 Octave Bands Bars
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(frequencies.length, (idx) {
                        final val = idx < spectrum.length ? spectrum[idx] : 45.0;
                        final heightFactor = (val / 110.0).clamp(0.04, 1.0);

                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                FractionallySizedBox(
                                  heightFactor: heightFactor,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.85),
                                      borderRadius:
                                          const BorderRadius.vertical(top: Radius.circular(2)),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                if (frequencies.length <= 36 || idx % 2 == 0)
                                  RotatedBox(
                                    quarterTurns: 3,
                                    child: Text(
                                      frequencies[idx],
                                      style: const TextStyle(
                                          fontSize: 8, color: HbkgColors.textMuted),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),

                  const VerticalDivider(width: 16),

                  // Broadband Totals: LAeq and LZeq
                  SizedBox(
                    width: 50,
                    child: Row(
                      children: [
                        // LAeq Bar
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1.5),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                FractionallySizedBox(
                                  heightFactor: (laeq / 110.0).clamp(0.05, 1.0),
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      borderRadius:
                                          BorderRadius.vertical(top: Radius.circular(2)),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const RotatedBox(
                                  quarterTurns: 3,
                                  child: Text('LAeq',
                                      style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // LZeq Bar
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1.5),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                FractionallySizedBox(
                                  heightFactor: (lzeq / 110.0).clamp(0.05, 1.0),
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      color: HbkgColors.amberWarning,
                                      borderRadius:
                                          BorderRadius.vertical(top: Radius.circular(2)),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const RotatedBox(
                                  quarterTurns: 3,
                                  child: Text('LZeq',
                                      style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: HbkgColors.amberWarning)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpectrumTableCard(
    BuildContext context,
    List<String> frequencies,
    List<double> spectrum,
    double laeq,
    double lzeq,
    Color accent,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'BAND DATA VALUES',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                ),
                Text('${frequencies.length} Bands',
                    style: const TextStyle(fontSize: 11, color: HbkgColors.textSecondary)),
              ],
            ),
            const Divider(height: 16),

            // Broadband Summary Row
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text('LAeq: ${laeq.toStringAsFixed(1)} dB',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  Text('LZeq: ${lzeq.toStringAsFixed(1)} dB',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: HbkgColors.amberWarning)),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Scrollable 1/3 Octave Table
            Expanded(
              child: Scrollbar(
                thumbVisibility: true,
                child: ListView.separated(
                  itemCount: frequencies.length,
                  separatorBuilder: (ctx, idx) => const Divider(height: 1),
                  itemBuilder: (ctx, idx) {
                    final freq = frequencies[idx];
                    final val = idx < spectrum.length ? spectrum[idx] : 45.0;

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 5.0),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 65,
                            child: Text(
                              freq.contains('k') ? '$freq Hz' : '$freq Hz',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: (val / 110.0).clamp(0.0, 1.0),
                                backgroundColor: Colors.white10,
                                color: accent,
                                minHeight: 6,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 65,
                            child: Text(
                              '${val.toStringAsFixed(1)} dB',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
      ],
    );
  }
}
