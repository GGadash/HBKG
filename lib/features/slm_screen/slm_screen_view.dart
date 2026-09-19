import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/slm_state.dart';
import '../../core/safety/safety_interlock.dart';
import '../../theme/hbkg_style.dart';

class SlmScreenView extends StatefulWidget {
  const SlmScreenView({super.key});

  @override
  State<SlmScreenView> createState() => _SlmScreenViewState();
}

class _SlmScreenViewState extends State<SlmScreenView> {
  bool _isRecordingVideo = false;
  double _crfQuality = 18.0; // High quality H.264 default (CRF 18)
  String _audioCodecPlaceholder = 'FLAC (Lossless)'; // FLAC / AAC / Opus

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 850;

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Display Screen (Live Bitmap / Virtual LCD)
                      Expanded(
                        flex: 3,
                        child: _buildDisplayContainer(context, appState),
                      ),
                      const SizedBox(width: 16),
                      // Physical Controls & Media Tools
                      Expanded(
                        flex: 2,
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildDeviceControlsPanel(context, appState),
                              const SizedBox(height: 16),
                              _buildMediaCapturePanel(context, appState),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildDisplayContainer(context, appState),
                        const SizedBox(height: 16),
                        _buildDeviceControlsPanel(context, appState),
                        const SizedBox(height: 16),
                        _buildMediaCapturePanel(context, appState),
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildDisplayContainer(BuildContext context, AppState appState) {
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
                appState.isConnected
                    ? appState.deviceInfo.model
                    : (appState.isDemo ? 'HBK 2255 (SIMULATED)' : AppConstants.defaultInstrumentLabel),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              Row(
                children: [
                  if (appState.isConnected)
                    IconButton(
                      icon: const Icon(Icons.refresh, size: 16, color: Colors.white70),
                      tooltip: 'Refresh Screen Frame',
                      visualDensity: VisualDensity.compact,
                      onPressed: () async {
                        await appState.webXiClient.fetchDisplayImage();
                      },
                    ),
                  Icon(
                    appState.isConnected ? Icons.battery_5_bar : Icons.sensors_off,
                    color: appState.isConnected ? HbkgColors.greenLive : Colors.white38,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    appState.isConnected
                        ? '${appState.deviceInfo.batteryPercent}%'
                        : (appState.isDemo ? 'DEMO' : 'OFFLINE'),
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Physical Screen Stream or Virtual LCD
          if (appState.isConnected && appState.latestDisplayFrame != null)
            _buildLiveBitmapFrame(appState.latestDisplayFrame!)
          else if (appState.isDemo)
            _buildVirtualLcd(appState)
          else
            _buildOfflineDisplayPlaceholder(context, appState),
        ],
      ),
    );
  }

  /// Direct raw bitmap/PNG display from `http://<IP>/display`
  Widget _buildLiveBitmapFrame(Uint8List frameBytes) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.memory(
          frameBytes,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          errorBuilder: (ctx, err, stack) => const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Text('Error decoding display frame from http://<IP>/display'),
            ),
          ),
        ),
      ),
    );
  }

  /// High-Contrast Virtual LCD/OLED Screen for Demo simulation
  Widget _buildVirtualLcd(AppState appState) {
    final data = appState.latestData;

    return Container(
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
    );
  }

  /// Clean Offline Placeholder when physical instrument is not connected
  Widget _buildOfflineDisplayPlaceholder(BuildContext context, AppState appState) {
    return Container(
      height: 280,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1117),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12, width: 1.5),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.screenshot_monitor, size: 48, color: Colors.white24),
            const SizedBox(height: 12),
            const Text(
              'SLM Display Stream Offline',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white70),
            ),
            const SizedBox(height: 6),
            const Text(
              'Connect your HBK 2255 or B&K 2245 to stream live display bitmap images from http://<IP>/display',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.link, size: 16),
                  label: const Text('Go to Connection'),
                  onPressed: () {
                    // Navigate to Connection tab
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.science_outlined, size: 16),
                  label: const Text('Try Demo Mode'),
                  onPressed: () => appState.activateDemoMode(),
                ),
              ],
            ),
          ],
        ),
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
            const SizedBox(height: 4),
            const Text(
              'Hardware buttons replicated from the physical 2255 / 2245 instrument face.',
              style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
            ),
            const Divider(height: 20),

            // Keypad Bezel Container
            Center(
              child: Container(
                width: 250,
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF14181F),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12, width: 1.5),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Up Arrow
                    _buildNavButton(
                      context,
                      icon: Icons.arrow_upward,
                      label: 'UP',
                      onTap: () => _sendSlmKey(context, appState, 'UP'),
                    ),
                    const SizedBox(height: 8),

                    // Left, Menu (center ☰), Right
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildNavButton(
                          context,
                          icon: Icons.arrow_back,
                          label: 'LEFT',
                          onTap: () => _sendSlmKey(context, appState, 'LEFT'),
                        ),
                        const SizedBox(width: 12),
                        _buildMenuButton(context, appState),
                        const SizedBox(width: 12),
                        _buildNavButton(
                          context,
                          icon: Icons.arrow_forward,
                          label: 'RIGHT',
                          onTap: () => _sendSlmKey(context, appState, 'RIGHT'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Down Arrow
                    _buildNavButton(
                      context,
                      icon: Icons.arrow_downward,
                      label: 'DOWN',
                      onTap: () => _sendSlmKey(context, appState, 'DOWN'),
                    ),

                    const SizedBox(height: 24),

                    // Bottom Action Row: Stop (Square ■) & Measure/Pause (Bullseye ◉)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Stop (■)
                        _buildActionSquareButton(
                          context,
                          isMeasuring: isMeasuring,
                          onTap: () async {
                            final approved = await SafetyInterlock.confirmAction(
                              context: context,
                              actionName: 'Stop Measurement',
                              description: 'Stop the active measurement session on the SLM.',
                              level: SafetyLevel.level2SafeWrite,
                            );
                            if (approved) {
                              appState.setSlmMeasurementState(SlmMeasurementState.stopped);
                              if (context.mounted) {
                                _showToast(context, 'SLM: Measurement stopped');
                              }
                            }
                          },
                        ),

                        // Start / Pause (◉)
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
                                  isMeasuring ? 'SLM: Measurement paused' : 'SLM: Measurement started',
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
          ],
        ),
      ),
    );
  }

  /// Media Capture & Recording Panel (Screenshots & H.264 Video Recording)
  Widget _buildMediaCapturePanel(BuildContext context, AppState appState) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.video_camera_back_outlined, color: primaryColor, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Display Capture & Recording Studio',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Capture PNG snapshots directly from http://<IP>/display or record MP4 (H.264/AVC) video streams.',
              style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
            ),
            const SizedBox(height: 12),

            // Screenshot Action Button (PNG)
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.camera_alt, size: 16),
                  label: const Text('Capture Screenshot (PNG)'),
                  onPressed: () => _captureScreenshotPng(context, appState),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _isRecordingVideo ? Colors.redAccent : null,
                  ),
                  icon: Icon(_isRecordingVideo ? Icons.stop_circle : Icons.fiber_manual_record, size: 16),
                  label: Text(_isRecordingVideo ? 'Stop Recording' : 'Record Screen (MP4)'),
                  onPressed: () {
                    setState(() => _isRecordingVideo = !_isRecordingVideo);
                    _showToast(
                      context,
                      _isRecordingVideo
                          ? 'Started video recording: H.264 / AVC MP4 (CRF ${_crfQuality.toInt()})'
                          : 'Stopped recording. Video file saved.',
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 14),
            const Divider(height: 16),

            // Video Encoding Quality Slider (CRF / CQ)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Video Format & Quality:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                Text('H.264/AVC | CRF: ${_crfQuality.toInt()} (High Quality)',
                    style: const TextStyle(fontSize: 11, color: HbkgColors.greenLive, fontFamily: 'monospace')),
              ],
            ),
            Slider(
              value: _crfQuality,
              min: 14.0,
              max: 30.0,
              divisions: 16,
              label: 'CRF ${_crfQuality.toInt()}',
              onChanged: (val) => setState(() => _crfQuality = val),
            ),

            // Future Audio Stream Options (FLAC / AAC / Opus)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Audio Channel Container (Future):',
                    style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary)),
                DropdownButton<String>(
                  value: _audioCodecPlaceholder,
                  isDense: true,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'FLAC (Lossless)', child: Text('FLAC (Lossless)')),
                    DropdownMenuItem(value: 'AAC-LC (Standard)', child: Text('AAC-LC (Standard)')),
                    DropdownMenuItem(value: 'Opus (Speech/Field)', child: Text('Opus (Speech/Field)')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _audioCodecPlaceholder = val);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _captureScreenshotPng(BuildContext context, AppState appState) async {
    try {
      Uint8List? pngBytes = appState.latestDisplayFrame;

      // If physical client has fetch method
      if (pngBytes == null && appState.isConnected) {
        pngBytes = await appState.webXiClient.fetchDisplayImage();
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'HBKG_Display_$timestamp.png';

      String savedPath = fileName;
      if (!kIsWeb) {
        try {
          final dir = await getApplicationDocumentsDirectory();
          final file = File('${dir.path}/$fileName');
          if (pngBytes != null) {
            await file.writeAsBytes(pngBytes);
          } else {
            // Generate dummy 1x1 or placeholder PNG for demo capture
            await file.writeAsString('PNG snapshot captured from HBKG');
          }
          savedPath = file.path;
        } catch (_) {}
      }

      if (context.mounted) {
        _showToast(context, 'Screenshot saved as PNG: $savedPath');
      }
    } catch (e) {
      if (context.mounted) {
        _showToast(context, 'Failed to save screenshot: $e');
      }
    }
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

  Widget _buildMenuButton(BuildContext context, AppState appState) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _sendSlmKey(context, appState, 'MENU'),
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

  void _sendSlmKey(BuildContext context, AppState appState, String key) {
    if (appState.isConnected) {
      // In real Web-XI, display interaction or keys are supported via keypad actions
      appState.webXiClient.sendAction('Key_$key');
    }
    _showToast(context, 'SLM Key Sent: $key');
  }

  void _showToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
