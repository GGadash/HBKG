import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/services/slm_display_control_service.dart';

/// Informational and control dialog for physical SLM display Screen On / Screen Off.
/// Adheres strictly to the requirement that display controls are completely independent
/// of Find/Locate SLM (Action=Identify), controls only the physical LCD, and never
/// interrupts measurements, data streaming, or remote operations.
class SlmDisplayControlDialog extends StatefulWidget {
  final DisplayAction action;
  final DisplayActionResult? initialResult;

  const SlmDisplayControlDialog({
    super.key,
    required this.action,
    this.initialResult,
  });

  static Future<void> show(
    BuildContext context, {
    required DisplayAction action,
    DisplayActionResult? initialResult,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => SlmDisplayControlDialog(
        action: action,
        initialResult: initialResult,
      ),
    );
  }

  @override
  State<SlmDisplayControlDialog> createState() => _SlmDisplayControlDialogState();
}

class _SlmDisplayControlDialogState extends State<SlmDisplayControlDialog> {
  bool _isLoading = false;
  int? _currentTimeoutMinutes;
  String? _statusFeedback;

  @override
  void initState() {
    super.initState();
    _currentTimeoutMinutes = widget.initialResult?.currentTimeoutMinutes;
    if (_currentTimeoutMinutes == null) {
      _loadCurrentTimeout();
    }
  }

  Future<void> _loadCurrentTimeout() async {
    final appState = context.read<AppState>();
    if (!appState.isConnected && !appState.isDemo) return;

    setState(() => _isLoading = true);
    try {
      final cap = await appState.inspectDisplayCapabilities();
      if (mounted) {
        setState(() {
          _currentTimeoutMinutes = cap.currentPowerDisplayOffMinutes;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _applyTimeout(int minutes) async {
    final appState = context.read<AppState>();
    setState(() => _isLoading = true);
    try {
      final ok = await appState.setNativePowerDisplayOffTimeout(minutes);
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (ok) {
            _currentTimeoutMinutes = minutes;
            _statusFeedback = minutes == 0
                ? 'Auto screen-off set to "Never".'
                : 'Auto screen-off set to $minutes minutes.';
          } else {
            _statusFeedback = 'Failed to update auto screen-off timeout.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusFeedback = 'Error updating timeout: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isScreenOn = widget.action == DisplayAction.screenOn;

    final primaryColor = isScreenOn ? Colors.amber : Colors.indigoAccent;
    final fw = appState.deviceInfo.firmwareVersion.isNotEmpty
        ? appState.deviceInfo.firmwareVersion
        : '1.3.0.478';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: isDark ? const Color(0xFF1E242F) : Colors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
                    ),
                    child: Icon(
                      isScreenOn ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined,
                      color: primaryColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isScreenOn ? 'Screen On (Physical SLM)' : 'Screen Off (Physical SLM)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appState.isConnected
                              ? '${appState.deviceInfo.model} #${appState.deviceInfo.serialNumber} (FW: $fw)'
                              : (appState.isDemo ? 'Demo Virtual Twin Simulation' : 'SLM Offline'),
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? Colors.white60 : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Divider(height: 1, color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
              const SizedBox(height: 16),

              // Status Summary Card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF141923) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          appState.isDemo
                              ? Icons.science_outlined
                              : (isScreenOn ? Icons.light_mode : Icons.dark_mode),
                          size: 16,
                          color: primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            appState.isDemo
                                ? 'Simulation Mode (Virtual Hardware)'
                                : (isScreenOn ? 'Display-Wake Only' : 'Display Sleep & Power Management'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isScreenOn
                          ? (appState.isDemo
                              ? 'Virtual SLM physical display is turned ON and actively rendering.'
                              : 'A direct physical Screen-On control (without flashing the Locate LED ring) could not be found yet in the current Web-XI REST API documentation, and may not be available yet on firmware $fw.\n\n'
                                '• Status: We could not find a documented endpoint for direct LCD backlight activation on this version. Once discovered or made available by the manufacturer, it will be fully implemented.\n'
                                '• Hardware Observation: On the physical HBK 2255, when the screen is asleep, pressing any physical key locally wakes the LCD display without triggering an action.\n'
                                '• Independent from Locate: The Find/Locate SLM feature remains completely separate, avoiding unwanted LED ring flashes.')
                          : (appState.isDemo
                              ? 'Virtual SLM physical display is placed into low-power sleep mode. Measurements and data streaming continue uninterrupted.'
                              : 'A direct 0-second physical Screen-Off control could not be found yet in the current Web-XI REST API documentation, and may not be available yet on firmware $fw.\n\n'
                                '• Status: We could not find a documented direct screen-sleep endpoint on this version. Once discovered or made available, it will be fully implemented.\n'
                                '• Mobile App Insight: Apps like Enviro Noise Partner (ENP) on iOS turn off the SLM screen in seconds upon connection; this is likely handled through Bluetooth Low Energy (BLE) profiles or internal inactivity triggers rather than HTTP Web-XI.\n'
                                '• Measurement Continuity: Remote measurements, data streaming, and all app controls continue operating normally while the physical screen is off.'),
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: isDark ? Colors.white70 : const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),

              // Screen On Experimental Remote Key Pulse Section
              if (isScreenOn && (appState.isConnected || appState.isDemo)) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: isDark ? 0.08 : 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.science_outlined, size: 16, color: Colors.amberAccent),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Experimental Wake: Safe Remote Key Pulse',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.amberAccent),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sends a harmless virtual keyUp signal. If the physical display is asleep, this may trigger hardware backlight illumination without modifying settings.',
                        style: TextStyle(fontSize: 11, height: 1.35, color: isDark ? Colors.white60 : const Color(0xFF475569)),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.amberAccent,
                          side: const BorderSide(color: Colors.amberAccent),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        icon: const Icon(Icons.touch_app_outlined, size: 16),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Try Experimental Remote Key Pulse (keyUp)',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        onPressed: _isLoading
                            ? null
                            : () async {
                                setState(() => _isLoading = true);
                                try {
                                  final ok = await appState.attemptExperimentalKeyWake();
                                  if (mounted) {
                                    setState(() {
                                      _isLoading = false;
                                      _statusFeedback = ok
                                          ? 'Virtual keyUp signal sent (HTTP 200). Check if the physical screen awakened.'
                                          : 'Signal sent, but instrument reported unhandled response.';
                                    });
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    setState(() {
                                      _isLoading = false;
                                      _statusFeedback = 'Error sending wake pulse: $e';
                                    });
                                  }
                                }
                              },
                      ),
                      if (_statusFeedback != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _statusFeedback!,
                          style: const TextStyle(fontSize: 11, color: Colors.greenAccent, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              // Screen Off Native Power Management Section (Only shown for Screen Off)
              if (!isScreenOn && (appState.isConnected || appState.isDemo)) ...[
                const SizedBox(height: 16),
                Text(
                  'SLM Native Auto Screen-Off Timeout:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [0, 2, 5, 10].map((mins) {
                    final isSelected = _currentTimeoutMinutes == mins;
                    final label = mins == 0 ? 'Never' : '$mins min';
                    return ChoiceChip(
                      label: Text(label, style: const TextStyle(fontSize: 11)),
                      selected: isSelected,
                      selectedColor: Colors.indigoAccent.withValues(alpha: 0.25),
                      side: BorderSide(
                        color: isSelected ? Colors.indigoAccent : (isDark ? Colors.white24 : Colors.black12),
                      ),
                      onSelected: _isLoading ? null : (_) => _applyTimeout(mins),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                if (_statusFeedback != null)
                  Text(
                    _statusFeedback!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],

              const SizedBox(height: 20),

              // Action Buttons
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (!isScreenOn && _currentTimeoutMinutes != 2 && (appState.isConnected || appState.isDemo))
                    TextButton.icon(
                      icon: const Icon(Icons.flash_on, size: 16, color: Colors.indigoAccent),
                      label: const Text('Set 2 min Timeout', style: TextStyle(fontSize: 11)),
                      onPressed: _isLoading ? null : () => _applyTimeout(2),
                    ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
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
