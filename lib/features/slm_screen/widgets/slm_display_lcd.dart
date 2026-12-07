import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/models/acoustic_data.dart';
import '../../../core/models/slm_state.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';

/// Reusable SLM LCD Screen Display Widget.
///
/// Handles:
/// 1. Live Web-XI hardware LCD stream (240x320) via [appState.latestDisplayFrame].
/// 2. Simulated high-contrast LCD for demo mode.
/// 3. Offline display placeholder with reconnect actions.
/// 4. Sleep state overlay with tap-to-wake.
class SlmDisplayLcd extends StatelessWidget {
  final double scale;
  final FilterQuality filterQuality;
  final bool isAntiAlias;
  final GlobalKey? repaintKey;
  final VoidCallback? onWake;

  const SlmDisplayLcd({
    super.key,
    this.scale = 1.0,
    this.filterQuality = FilterQuality.none,
    this.isAntiAlias = false,
    this.repaintKey,
    this.onWake,
  });

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    final childWidget = ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Layer 1: Screen Image (with reduced opacity if sleeping or disconnected)
          Opacity(
            opacity: appState.isScreenSleeping
                ? 0.55
                : (!appState.isConnected && !appState.isDemo ? 0.35 : 1.0),
            child: appState.latestDisplayFrame != null
                ? Image.memory(
                    appState.latestDisplayFrame!,
                    width: 240 * scale,
                    height: 320 * scale,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    filterQuality: filterQuality,
                    isAntiAlias: isAntiAlias,
                  )
                : SizedBox(
                    width: 240 * scale,
                    height: 320 * scale,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox(
                        width: 240,
                        height: 320,
                        child: appState.isDemo
                            ? _buildVirtualLcd(appState)
                            : _buildOfflineDisplayPlaceholder(context, appState),
                      ),
                    ),
                  ),
          ),

          // Layer 2: Display Sleeping Overlay
          if (appState.isConnected && appState.isScreenSleeping)
            Positioned(
              top: 14,
              left: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade600, width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 2)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bedtime, size: 14, color: Colors.amber.shade400),
                        const SizedBox(width: 6),
                        Text(
                          'SLM DISPLAY SLEEPING',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber.shade300,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Physical screen powered down to conserve instrument battery. Background logging active.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 8.5, color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        visualDensity: VisualDensity.compact,
                        side: BorderSide(color: Colors.amber.shade400, width: 1.0),
                        backgroundColor: Colors.amber.shade900.withValues(alpha: 0.3),
                      ),
                      icon: const Icon(Icons.flash_on, size: 12, color: Colors.amberAccent),
                      label: const Text(
                        'Wake Screen Now',
                        style: TextStyle(fontSize: 9.5, color: Colors.amberAccent, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () async {
                        await appState.wakeSlmScreen();
                        onWake?.call();
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    if (repaintKey != null) {
      return RepaintBoundary(
        key: repaintKey,
        child: childWidget,
      );
    }
    return childWidget;
  }

  /// High-Contrast Virtual LCD Screen for Demo simulation
  Widget _buildVirtualLcd(AppState appState) {
    if (appState.isPhysicalDisplayAsleep) {
      return Container(
        padding: const EdgeInsets.all(24),
        color: Colors.black,
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.nights_stay_outlined, size: 40, color: Colors.white24),
            const SizedBox(height: 12),
            const Text(
              'SLM PHYSICAL DISPLAY ASLEEP',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white60,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Acoustic DSP running in low-power sleep mode.\nTap "Screen On" to illuminate display.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white38,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    }

    final data = appState.latestData;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      color: HbkgColors.slmLcdBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFEA580C),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'DEMO VIRTUAL TWIN — SIMULATED HARDWARE',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 8.0,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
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
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                'T: ${data.elapsedSeconds.toStringAsFixed(1)} s',
                style: const TextStyle(color: Colors.white70, fontFamily: 'monospace', fontSize: 11),
              ),
            ],
          ),
          const Spacer(),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  const Text(
                    'LAF',
                    style: TextStyle(color: HbkgColors.slmLcdGreen, fontSize: 18, fontWeight: FontWeight.bold),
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
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text('dB', style: TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSubReadout('LAeq', AcousticData.formatDb(data.laeq)),
                const SizedBox(width: 12),
                _buildSubReadout('LCpeak', data.lcpeak.toStringAsFixed(1)),
                const SizedBox(width: 12),
                _buildSubReadout('LZeq', AcousticData.formatDb(data.lzeq)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (data.laf - 20).clamp(0, 110) / 110,
            backgroundColor: Colors.white12,
            color: data.isOverload ? HbkgColors.redOverload : HbkgColors.slmLcdGreen,
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }

  Widget _buildSubReadout(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildOfflineDisplayPlaceholder(BuildContext context, AppState appState) {
    return Container(
      color: const Color(0xFF0D1117),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Center(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.screenshot_monitor, size: 36, color: Colors.white24),
              const SizedBox(height: 6),
              const Text(
                'SLM Screen Stream Offline',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white70),
              ),
              const SizedBox(height: 4),
              Text(
                'Stream: http://${appState.isConnected ? appState.deviceInfo.ipAddress : "192.168.137.214"}/display/tmp/screenDump.png',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 9.5, color: Colors.white38),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: HbkgColors.blueSecondary,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: const Size(0, 30),
                    ),
                    icon: const Icon(Icons.refresh, size: 14, color: Colors.black),
                    label: const Text('Check / Connect', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    onPressed: () async {
                      final ok = await appState.reconnectToLastSlm();
                      if (context.mounted) {
                        StorageService.showNotification(
                          context,
                          ok ? 'Connected to SLM!' : 'Connection check failed. Verify IP and network.',
                        );
                      }
                    },
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: const Size(0, 30),
                    ),
                    icon: const Icon(Icons.science_outlined, size: 14),
                    label: const Text('Try Demo Mode', style: TextStyle(fontSize: 11)),
                    onPressed: () => appState.activateDemoMode(),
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
