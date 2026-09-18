import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/slm_state.dart';
import '../../core/safety/safety_interlock.dart';
import '../../theme/hbkg_style.dart';

class SlmScreenView extends StatelessWidget {
  const SlmScreenView({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 800;

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Virtual Display (Left / Center)
                      Expanded(
                        flex: 3,
                        child: _buildVirtualSlmDevice(context, appState),
                      ),
                      const SizedBox(width: 16),
                      // Physical Controls (Beside on wide screens)
                      Expanded(
                        flex: 2,
                        child: _buildDeviceControlsPanel(context, appState),
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Virtual Display (Top)
                        _buildVirtualSlmDevice(context, appState),
                        const SizedBox(height: 16),
                        // Physical Controls (Stacked below on narrow/portrait screens)
                        _buildDeviceControlsPanel(context, appState),
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildVirtualSlmDevice(BuildContext context, AppState appState) {
    final data = appState.latestData;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HbkgColors.slmBezel,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bezel Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                appState.deviceInfo.model,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.battery_5_bar, color: HbkgColors.greenLive, size: 16),
                  const SizedBox(width: 4),
                  Text('${appState.deviceInfo.batteryPercent}%',
                      style: const TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // High-Contrast Virtual LCD/OLED Screen
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HbkgColors.slmLcdBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white12, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Display Status Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: appState.slmState == SlmMeasurementState.measuring
                            ? HbkgColors.greenDark
                            : Colors.grey.shade800,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        appState.slmState == SlmMeasurementState.measuring
                            ? 'RUNNING'
                            : (appState.slmState == SlmMeasurementState.paused ? 'PAUSED' : 'READY'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      'T: ${data.elapsedSeconds.toStringAsFixed(1)} s',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontFamily: 'monospace',
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Primary Large Readout (LAF)
                Center(
                  child: Column(
                    children: [
                      const Text(
                        'LAF',
                        style: TextStyle(
                          color: HbkgColors.slmLcdGreen,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            data.laf.toStringAsFixed(1),
                            style: const TextStyle(
                              color: HbkgColors.slmLcdText,
                              fontSize: 54,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'dB',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Secondary Readouts Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSubReadout('LAeq', '${data.laeq.toStringAsFixed(1)} dB'),
                    _buildSubReadout('LCpeak', '${data.lcpeak.toStringAsFixed(1)} dB'),
                    _buildSubReadout('LCeq', '${data.lceq.toStringAsFixed(1)} dB'),
                  ],
                ),
                const SizedBox(height: 14),

                // Mini Bar Indicator
                LinearProgressIndicator(
                  value: (data.laf - 20).clamp(0, 110) / 110,
                  backgroundColor: Colors.white12,
                  color: data.isOverload ? HbkgColors.redOverload : HbkgColors.slmLcdGreen,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubReadout(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _buildDeviceControlsPanel(BuildContext context, AppState appState) {
    final isMeasuring = appState.slmState == SlmMeasurementState.measuring;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.tune, color: HbkgColors.greenLive, size: 20),
                SizedBox(width: 8),
                Text(
                  'Physical SLM Remote Controls',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Commands sent via Web-XI to the physical sound level meter. Requires safety confirmation.',
              style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
            ),
            const Divider(height: 24),

            // Start / Pause
            FilledButton.icon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: isMeasuring ? HbkgColors.amberWarning : HbkgColors.greenDark,
              ),
              icon: Icon(isMeasuring ? Icons.pause : Icons.play_arrow),
              label: Text(isMeasuring ? 'Pause Measurement' : 'Start Measurement'),
              onPressed: () async {
                final approved = await SafetyInterlock.confirmAction(
                  context: context,
                  actionName: isMeasuring ? 'Pause Physical SLM' : 'Start Physical SLM',
                  description:
                      'Send command to ${appState.deviceInfo.model} to ${isMeasuring ? 'pause' : 'start'} measuring.',
                  level: SafetyLevel.level2SafeWrite,
                );
                if (approved) {
                  appState.setSlmMeasurementState(isMeasuring
                      ? SlmMeasurementState.paused
                      : SlmMeasurementState.measuring);
                }
              },
            ),

            const SizedBox(height: 12),

            // Stop & Save
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              icon: const Icon(Icons.stop),
              label: const Text('Stop & Save on SLM'),
              onPressed: () async {
                final approved = await SafetyInterlock.confirmAction(
                  context: context,
                  actionName: 'Stop Physical Measurement',
                  description:
                      'Stop the current physical measurement and save file to SLM internal memory.',
                  level: SafetyLevel.level2SafeWrite,
                );
                if (approved) {
                  appState.setSlmMeasurementState(SlmMeasurementState.stopped);
                }
              },
            ),

            const SizedBox(height: 12),

            // Add Marker / Event
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              icon: const Icon(Icons.bookmark_add_outlined),
              label: const Text('Insert Marker / Event'),
              onPressed: () async {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Marker inserted at current timestamp.')),
                );
              },
            ),

            const SizedBox(height: 16),

            // Critical Level 4 Example
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: HbkgColors.redOverload,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.lock_outline),
              label: const Text('System Calibration (Level 4)'),
              onPressed: () async {
                await SafetyInterlock.confirmAction(
                  context: context,
                  actionName: 'Microphone Calibration',
                  description: 'Acoustic calibration requires physical calibrator attachment.',
                  level: SafetyLevel.level4CriticalBlocked,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
