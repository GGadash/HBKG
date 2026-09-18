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
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.gamepad_outlined, color: primaryColor, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Physical SLM Display Keypad',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Hardware buttons replicated from the 2255 / 2245 built-in display (http://<ip>/display/). Safe remote interaction.',
              style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
            ),
            const Divider(height: 20),

            // Keypad Bezel Container
            Center(
              child: Container(
                width: 260,
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF14181F),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black54,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Up Arrow
                    _buildNavButton(
                      context,
                      icon: Icons.arrow_upward,
                      label: 'UP',
                      onTap: () => _sendSlmKey(context, 'UP'),
                    ),
                    const SizedBox(height: 10),

                    // Left, Menu (center ☰), Right
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildNavButton(
                          context,
                          icon: Icons.arrow_back,
                          label: 'LEFT',
                          onTap: () => _sendSlmKey(context, 'LEFT'),
                        ),
                        const SizedBox(width: 14),
                        // Center Menu ☰ Button
                        _buildMenuButton(context),
                        const SizedBox(width: 14),
                        _buildNavButton(
                          context,
                          icon: Icons.arrow_forward,
                          label: 'RIGHT',
                          onTap: () => _sendSlmKey(context, 'RIGHT'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Down Arrow
                    _buildNavButton(
                      context,
                      icon: Icons.arrow_downward,
                      label: 'DOWN',
                      onTap: () => _sendSlmKey(context, 'DOWN'),
                    ),

                    const SizedBox(height: 28),

                    // Bottom Action Row: Stop (Square ■) & Record/Measure (Bullseye ◉)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Stop (Solid Square ■)
                        _buildActionSquareButton(
                          context,
                          isMeasuring: isMeasuring,
                          onTap: () async {
                            final approved = await SafetyInterlock.confirmAction(
                              context: context,
                              actionName: 'Stop Measurement',
                              description: 'Stop the active measurement session on physical SLM.',
                              level: SafetyLevel.level2SafeWrite,
                            );
                            if (approved) {
                              appState.setSlmMeasurementState(SlmMeasurementState.stopped);
                              if (context.mounted) {
                                _showToast(context, 'SLM: Measurement stopped and saved');
                              }
                            }
                          },
                        ),

                        // Action / Record (Bullseye ◉)
                        _buildActionCircleButton(
                          context,
                          isMeasuring: isMeasuring,
                          onTap: () async {
                            final approved = await SafetyInterlock.confirmAction(
                              context: context,
                              actionName: isMeasuring ? 'Pause Measurement' : 'Start Measurement',
                              description: isMeasuring
                                  ? 'Pause ongoing measurement on SLM.'
                                  : 'Trigger start of measurement on SLM.',
                              level: SafetyLevel.level2SafeWrite,
                            );
                            if (approved) {
                              appState.setSlmMeasurementState(isMeasuring
                                  ? SlmMeasurementState.paused
                                  : SlmMeasurementState.measuring);
                              if (context.mounted) {
                                _showToast(
                                  context,
                                  isMeasuring ? 'SLM: Measurement paused' : 'SLM: Measuring started',
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),
            const Divider(height: 16),

            // Helpful Extra Quick Buttons
            const Text(
              'Helpful Remote Shortcuts',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.bookmark_add_outlined, size: 16),
                  label: const Text('Add Marker'),
                  onPressed: () {
                    _showToast(context, 'Event marker inserted at current timestamp');
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.timer_outlined, size: 16),
                  label: const Text('Time Weighting'),
                  onPressed: () {
                    _showToast(context, 'Time Weighting cycled: Fast / Slow / Impulse');
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.graphic_eq_outlined, size: 16),
                  label: const Text('Freq Weighting (A/C/Z)'),
                  onPressed: () {
                    _showToast(context, 'Broadband weighting cycled: A -> C -> Z');
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.camera_alt_outlined, size: 16),
                  label: const Text('Save Snapshot'),
                  onPressed: () {
                    _showToast(context, 'Display snapshot captured and stored');
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF1E242F),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24, width: 1.2),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }

  Widget _buildMenuButton(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _sendSlmKey(context, 'MENU'),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 48,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF262E3B),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white30, width: 1.2),
          ),
          child: const Center(
            child: Icon(Icons.menu, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  Widget _buildActionSquareButton(
    BuildContext context, {
    required bool isMeasuring,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: 'Stop / Reset (■)',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF1E242F),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isMeasuring ? HbkgColors.redOverload : Colors.white24,
                width: 1.5,
              ),
            ),
            child: Center(
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: isMeasuring ? HbkgColors.redOverload : Colors.white,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionCircleButton(
    BuildContext context, {
    required bool isMeasuring,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: isMeasuring ? 'Pause Measurement (◉)' : 'Start Measurement (◉)',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFF1E242F),
              shape: BoxShape.circle,
              border: Border.all(
                color: isMeasuring ? HbkgColors.amberWarning : HbkgColors.greenLive,
                width: 2.2,
              ),
            ),
            child: Center(
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: isMeasuring ? HbkgColors.amberWarning : HbkgColors.greenLive,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    isMeasuring ? Icons.pause : Icons.circle,
                    size: 10,
                    color: Colors.black87,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _sendSlmKey(BuildContext context, String key) {
    _showToast(context, 'SLM Key Sent: $key');
  }

  void _showToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
