import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/slm_state.dart';
import '../../../core/safety/safety_interlock.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';

/// Replicated physical hardware keypad and measurement control buttons.
/// Provides Up/Down/Left/Right/Menu arrows, Stop [Esc], and Start/Pause [Space/R] actions.
class SlmDeviceControlsCard extends StatelessWidget {
  final bool compact;

  const SlmDeviceControlsCard({
    super.key,
    this.compact = false,
  });

  void _showToast(BuildContext context, String message) {
    StorageService.showNotification(
      context,
      message,
      duration: const Duration(seconds: 4),
    );
  }

  void _handleGuardedKey(BuildContext context, AppState appState, VoidCallback action) {
    if (!appState.isKeypadArmed) {
      _showToast(context, 'Keypad in Safe Lock mode. Acknowledge measurement screen to arm keys.');
      return;
    }
    action();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isMeasuring = appState.slmState == SlmMeasurementState.measuring;
    final isArmed = appState.isKeypadArmed;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 12.0 : 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(Icons.gamepad_outlined, color: primaryColor, size: 20),
                    const Text(
                      'SLM Keypad Controls',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Wake / Identify Button
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.flash_on, size: 13, color: Colors.amberAccent),
                      label: const Text('Identify/WakeUp', style: TextStyle(fontSize: 10.5)),
                      onPressed: appState.isConnected
                          ? () async {
                              final ok = await appState.identifyDevice();
                              if (context.mounted) {
                                _showToast(context, ok ? 'SLM: Device Identified (LED flashing)' : 'SLM: Identify command sent');
                              }
                            }
                          : null,
                    ),

                    // Arm / Safe Lock Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isArmed
                            ? HbkgColors.greenLive.withValues(alpha: 0.15)
                            : HbkgColors.amberWarning.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: isArmed ? HbkgColors.greenLive : HbkgColors.amberWarning,
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        isArmed ? 'ARMED' : 'SAFE LOCK',
                        style: TextStyle(
                          fontSize: 9.5,
                          color: isArmed ? HbkgColors.greenLive : HbkgColors.amberWarning,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    // Arm / Disarm Button
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        visualDensity: VisualDensity.compact,
                        side: BorderSide(
                          color: isArmed ? Colors.white24 : HbkgColors.amberWarning,
                        ),
                      ),
                      icon: Icon(
                        isArmed ? Icons.lock_open : Icons.lock,
                        size: 13,
                        color: isArmed ? Colors.white70 : HbkgColors.amberWarning,
                      ),
                      label: Text(
                        isArmed ? 'Lock' : 'Acknowledge / Arm',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: isArmed ? Colors.white70 : HbkgColors.amberWarning,
                        ),
                      ),
                      onPressed: () {
                        if (isArmed) {
                          appState.disarmKeypad();
                          _showToast(context, 'Keypad safe-locked');
                        } else {
                          appState.armKeypad();
                          _showToast(context, 'Keypad armed - remote controls active');
                        }
                      },
                    ),

                    // Measurement State Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isMeasuring ? 'RUNNING' : (appState.slmState == SlmMeasurementState.paused ? 'PAUSED' : 'READY'),
                        style: TextStyle(
                          fontSize: 9.5,
                          color: isMeasuring
                              ? HbkgColors.greenLive
                              : (appState.slmState == SlmMeasurementState.paused ? Colors.amberAccent : (Theme.of(context).brightness == Brightness.dark ? Colors.white70 : const Color(0xFF334155))),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Hardware buttons replicated from the physical 2255 / 2245 instrument. Acknowledge screen to arm remote keys; Center Menu automatically engages safe lock to protect device settings.',
              style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
            ),
            const Divider(height: 18),

            // Keypad Bezel Container - Dynamically scales up and down with available width
            LayoutBuilder(
              builder: (context, constraints) {
                final availWidth = constraints.maxWidth;
                const minBound = 210.0;
                const maxBound = 440.0;
                final targetWidth = (availWidth * 0.88).clamp(
                  math.min(minBound, availWidth),
                  math.min(maxBound, math.max(minBound, availWidth)),
                ).toDouble();

                return Center(
                  child: SizedBox(
                    width: targetWidth,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Container(
                        width: 270,
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF14181F) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
                            width: 1.5,
                          ),
                          boxShadow: isDark
                              ? null
                              : [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.06),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Up Arrow [↑]
                            _buildKeypadButton(
                              icon: Icons.arrow_upward,
                              label: 'UP',
                              shortcut: '↑',
                              isDark: isDark,
                              onTap: () => _handleGuardedKey(context, appState, () => appState.sendSlmKey('Up')),
                            ),
                            const SizedBox(height: 8),

                            // Left [←], Menu / OK [Enter], Right [→]
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _buildKeypadButton(
                                  icon: Icons.arrow_back,
                                  label: 'LEFT',
                                  shortcut: '←',
                                  isDark: isDark,
                                  onTap: () => _handleGuardedKey(context, appState, () => appState.sendSlmKey('Left')),
                                ),
                                const SizedBox(width: 12),
                                _buildKeypadButton(
                                  icon: Icons.menu,
                                  label: 'MENU',
                                  shortcut: 'Enter',
                                  isCenterMenu: true,
                                  isDark: isDark,
                                  onTap: () => _handleGuardedKey(context, appState, () async {
                                    await appState.sendSlmKey('Menu');
                                    if (context.mounted) {
                                      _showToast(context, 'Menu opened on SLM: remote keys auto-locked for safety');
                                    }
                                  }),
                                ),
                                const SizedBox(width: 12),
                                _buildKeypadButton(
                                  icon: Icons.arrow_forward,
                                  label: 'RIGHT',
                                  shortcut: '→',
                                  isDark: isDark,
                                  onTap: () => _handleGuardedKey(context, appState, () => appState.sendSlmKey('Right')),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Down Arrow [↓]
                            _buildKeypadButton(
                              icon: Icons.arrow_downward,
                              label: 'DOWN',
                              shortcut: '↓',
                              isDark: isDark,
                              onTap: () => _handleGuardedKey(context, appState, () => appState.sendSlmKey('Down')),
                            ),

                            const SizedBox(height: 18),

                            // Action Row: Stop [Esc] & Start/Pause [Space]
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                // Stop [Esc / S]
                                _buildStopButton(
                                  isMeasuring: isMeasuring,
                                  shortcut: 'Esc',
                                  isDark: isDark,
                                  onTap: () => _handleGuardedKey(context, appState, () async {
                                    final approved = await SafetyInterlock.confirmAction(
                                      context: context,
                                      actionName: 'Stop Measurement',
                                      description: 'Stop the active measurement session on the physical SLM.',
                                      level: SafetyLevel.level2SafeWrite,
                                    );
                                    if (approved) {
                                      await appState.stopMeasurement(context: context);
                                      if (context.mounted && isMeasuring) _showToast(context, 'SLM: Measurement stopped');
                                    }
                                  }),
                                ),

                                // Start / Pause [Space / R]
                                _buildStartPauseButton(
                                  isMeasuring: isMeasuring,
                                  shortcut: 'Space',
                                  isDark: isDark,
                                  onTap: () => _handleGuardedKey(context, appState, () async {
                                    final approved = await SafetyInterlock.confirmAction(
                                      context: context,
                                      actionName: isMeasuring ? 'Pause Measurement' : 'Start Measurement',
                                      description: isMeasuring
                                          ? 'Pause ongoing measurement on SLM.'
                                          : 'Trigger start of measurement on SLM.',
                                      level: SafetyLevel.level2SafeWrite,
                                    );
                                    if (approved) {
                                      appState.startPauseMeasurement();
                                      if (context.mounted) {
                                        _showToast(context, isMeasuring ? 'SLM: Measurement paused' : 'SLM: Measuring started');
                                      }
                                    }
                                  }),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            // Custom Pause with Back-Erase Buttons (3s, 7s, 10s)
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFE2E8F0).withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'CUSTOM BACK-ERASE PAUSE',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white60 : const Color(0xFF475569),
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _buildBackEraseButton(
                                        context: context,
                                        appState: appState,
                                        seconds: 3,
                                        isDark: isDark,
                                      ),
                                      const SizedBox(width: 8),
                                      _buildBackEraseButton(
                                        context: context,
                                        appState: appState,
                                        seconds: 7,
                                        isDark: isDark,
                                      ),
                                      const SizedBox(width: 8),
                                      _buildBackEraseButton(
                                        context: context,
                                        appState: appState,
                                        seconds: 10,
                                        isDark: isDark,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackEraseButton({
    required BuildContext context,
    required AppState appState,
    required int seconds,
    bool isDark = true,
  }) {
    return Tooltip(
      message: 'Custom ${seconds}s Back-Erase Pause is not supported by SLM Web-XI firmware',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            StorageService.showNotification(
              context,
              'Custom ${seconds}s Back-Erase Pause is not supported by SLM Web-XI firmware. The physical meter applies its configured 5s Back-Erase setting on resume from Start/Pause.',
              icon: Icons.info_outline,
              color: HbkgColors.amberWarning,
              duration: const Duration(seconds: 5),
            );
          },
          borderRadius: BorderRadius.circular(6),
          child: Container(
            width: 54,
            height: 32,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF14171E) : Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1), width: 1.0),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            alignment: Alignment.center,
            child: Text(
              '⏮ ${seconds}s',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadButton({
    required IconData icon,
    required String label,
    required String shortcut,
    required VoidCallback onTap,
    bool isCenterMenu = false,
    bool isDark = true,
  }) {
    final bgColor = isDark
        ? (isCenterMenu ? const Color(0xFF262E3B) : const Color(0xFF1E242F))
        : (isCenterMenu ? const Color(0xFF2563EB) : Colors.white);
    final borderColor = isDark
        ? Colors.white24
        : (isCenterMenu ? const Color(0xFF1D4ED8) : const Color(0xFFCBD5E1));
    final iconColor = isDark
        ? Colors.white
        : (isCenterMenu ? Colors.white : const Color(0xFF1E293B));
    final shortcutColor = isDark
        ? Colors.white60
        : (isCenterMenu ? Colors.white70 : const Color(0xFF64748B));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(isCenterMenu ? 10 : 24),
        child: Container(
          width: isCenterMenu ? 56 : 46,
          height: 46,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: isCenterMenu ? BorderRadius.circular(10) : BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: iconColor, size: isCenterMenu ? 20 : 18),
              const SizedBox(height: 1),
              Text(
                '[$shortcut]',
                style: TextStyle(fontSize: 8, color: shortcutColor, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStopButton({
    required bool isMeasuring,
    required String shortcut,
    required VoidCallback onTap,
    bool isDark = true,
  }) {
    return Tooltip(
      message: 'Stop / Reset [$shortcut]',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 58,
            height: 56,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E242F) : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isMeasuring ? HbkgColors.redOverload : (isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                width: 1.5,
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: isMeasuring ? HbkgColors.redOverload : (isDark ? Colors.white : const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '[$shortcut]',
                  style: TextStyle(
                    fontSize: 9,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStartPauseButton({
    required bool isMeasuring,
    required String shortcut,
    required VoidCallback onTap,
    bool isDark = true,
  }) {
    final activeColor = isMeasuring ? HbkgColors.amberWarning : (isDark ? HbkgColors.greenLive : const Color(0xFF16A34A));
    return Tooltip(
      message: isMeasuring ? 'Pause [$shortcut]' : 'Start [$shortcut]',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: Container(
            width: 60,
            height: 56,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E242F) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: activeColor,
                width: 2.0,
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isMeasuring ? Icons.pause : Icons.play_arrow,
                  size: 20,
                  color: activeColor,
                ),
                Text(
                  '[$shortcut]',
                  style: TextStyle(
                    fontSize: 9,
                    color: activeColor,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
