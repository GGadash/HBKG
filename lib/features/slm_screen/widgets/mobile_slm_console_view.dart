import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/models/marker_model.dart';
import '../../../core/models/slm_state.dart';
import '../../../core/services/video_encoding_service.dart';
import '../../../core/utils/file_naming.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import '../../common/adjustable_split_view.dart';
import '../../common/acoustic_markers_card.dart';
import '../../common/slm_gps_status_badge.dart';
import '../../about/slm_about_data_dialog.dart';
import '../../dashboard/widgets/slm_hardware_gps_card.dart';
import '../../../core/services/slm_display_control_service.dart';
import 'slm_display_control_dialog.dart';
import '../media_recording_dialog.dart';
import 'slm_display_lcd.dart';

/// Mobile SLM Mirrored Console & Remote Keypad.
///
/// Designed for field acoustic monitoring on Android 10+ devices.
/// Influenced by the SLM Web Remote Display (/display/) and HBK Noise Partner.
///
/// Architecture:
/// - Top: Hardware Status Light Ring Emulation (Solid Green, Blinking Amber, Red Overload).
/// - Center: Mirrored 240x320 LCD with InteractiveViewer pinch-to-zoom (1.0x to 4.0x).
/// - Middle: Ergonomic Tactile D-pad Console with haptic vibration & long-press repeat.
/// - Bottom: Floating Media Capture Bar (Screenshot PNG & Video MP4).
/// - Tier 2: Modal bottom sheet for detailed media/stream options.
class MobileSlmConsoleView extends StatefulWidget {
  const MobileSlmConsoleView({super.key});

  @override
  State<MobileSlmConsoleView> createState() => _MobileSlmConsoleViewState();
}

class _MobileSlmConsoleViewState extends State<MobileSlmConsoleView> with SingleTickerProviderStateMixin {
  final GlobalKey _screenRepaintKey = GlobalKey();
  final TransformationController _transformController = TransformationController();

  // Video recording state
  bool _isRecordingVideo = false;
  bool _isEncoding = false;
  int _recordedFrameCount = 0;
  int _elapsedRecordSeconds = 0;
  Timer? _recordTimer;
  Timer? _frameCaptureTimer;
  Directory? _videoRecordTempDir;

  // Keypad long-press repeat timer
  Timer? _keyRepeatTimer;
  Timer? _keyInitialDelayTimer;

  // Pulse animation for status ring
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _isScreenInverted = false;
  double _currentZoomScale = 1.0;

  @override
  void initState() {
    super.initState();
    _transformController.addListener(_onTransformChanged);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  void _onTransformChanged() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    if ((scale - _currentZoomScale).abs() > 0.05 && mounted) {
      setState(() => _currentZoomScale = scale);
    }
  }

  void _zoomIn() {
    setState(() {
      _currentZoomScale = (_currentZoomScale + 0.5).clamp(1.0, 4.0);
      _transformController.value = Matrix4.identity()..scale(_currentZoomScale);
    });
  }

  void _zoomOut() {
    setState(() {
      _currentZoomScale = (_currentZoomScale - 0.5).clamp(1.0, 4.0);
      _transformController.value = Matrix4.identity()..scale(_currentZoomScale);
    });
  }

  void _resetZoom() {
    setState(() {
      _currentZoomScale = 1.0;
      _transformController.value = Matrix4.identity();
    });
    _showToast('Zoom reset to 100%');
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _frameCaptureTimer?.cancel();
    _keyRepeatTimer?.cancel();
    _keyInitialDelayTimer?.cancel();
    _pulseController.dispose();
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
    super.dispose();
  }

  void _showToast(String message, {IconData icon = Icons.info_outline, Color color = Colors.white}) {
    if (!mounted) return;
    StorageService.showNotification(context, message, icon: icon, color: color);
  }

  // ===========================================================================
  // KEYPAD ACTIONS & HAPTIC TOUCH FEEDBACK
  // ===========================================================================

  void _onKeyTapDown(AppState appState, String actionName, VoidCallback action) {
    HapticFeedback.lightImpact();

    if (!appState.isKeypadArmed) {
      _showToast('Keypad Locked. Tap lock icon above to arm remote keys.', color: Colors.amberAccent);
      return;
    }

    action();

    // Start long-press continuous stepping after 400ms delay
    _keyInitialDelayTimer?.cancel();
    _keyRepeatTimer?.cancel();
    _keyInitialDelayTimer = Timer(const Duration(milliseconds: 400), () {
      _keyRepeatTimer = Timer.periodic(const Duration(milliseconds: 160), (_) {
        HapticFeedback.selectionClick();
        action();
      });
    });
  }

  void _onKeyTapUp() {
    _keyInitialDelayTimer?.cancel();
    _keyRepeatTimer?.cancel();
  }

  // ===========================================================================
  // SCREENSHOT CAPTURE
  // ===========================================================================

  Future<void> _captureScreenshot(AppState appState) async {
    HapticFeedback.mediumImpact();

    if (appState.autoWakeOnScreenshot && appState.isConnected) {
      await appState.wakeSlmScreen();
    }

    Uint8List? pngBytes;
    if (appState.latestDisplayFrame != null) {
      pngBytes = appState.latestDisplayFrame;
    } else if (appState.isConnected) {
      pngBytes = await appState.webXiClient.fetchDisplayImage();
    }

    if (pngBytes == null) {
      // Rasterize from RepaintBoundary
      try {
        final boundary = _screenRepaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        if (boundary != null) {
          final image = await boundary.toImage(pixelRatio: 2.0);
          final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
          pngBytes = byteData?.buffer.asUint8List();
        }
      } catch (e) {
        debugPrint('Mobile screenshot rasterize error: $e');
      }
    }

    if (pngBytes == null || !mounted) {
      _showToast('Failed to grab display frame for screenshot.', color: Colors.redAccent);
      return;
    }

    final filename = FileNamingService.generateFileName(
      prefix: appState.fileNamePrefix,
      type: 'Screenshot',
      extension: 'png',
    );

    final file = await StorageService.saveFile(
      context: context,
      appState: appState,
      fileName: filename,
      bytes: pngBytes,
      subFolder: 'Screenshots',
    );

    if (mounted && file != null) {
      _showToast('Screenshot saved: $filename', icon: Icons.check_circle_outline, color: Colors.greenAccent);
    }
  }

  // ===========================================================================
  // VIDEO RECORDING
  // ===========================================================================

  Future<void> _toggleVideoRecording(AppState appState) async {
    HapticFeedback.mediumImpact();

    if (_isRecordingVideo) {
      await _stopVideoRecording(appState);
    } else {
      await checkAndShowAudioAdvisory(context);
      if (mounted) {
        await _startVideoRecording(appState);
      }
    }
  }

  Future<void> _startVideoRecording(AppState appState) async {
    try {
      if (appState.autoWakeOnScreenshot && appState.isConnected) {
        await appState.wakeSlmScreen();
      }
      appState.startRecordingKeepAwake();

      final tempDir = await Directory.systemTemp.createTemp('hbkg_mobile_rec_');
      setState(() {
        _videoRecordTempDir = tempDir;
        _isRecordingVideo = true;
        _recordedFrameCount = 0;
        _elapsedRecordSeconds = 0;
      });

      int fps = 4;
      if (appState.defaultVideoFps.contains('8 FPS')) fps = 8;
      if (appState.defaultVideoFps.contains('2 FPS')) fps = 2;
      final frameInterval = Duration(milliseconds: 1000 ~/ fps);

      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _elapsedRecordSeconds++);
      });

      _frameCaptureTimer = Timer.periodic(frameInterval, (_) async {
        if (!_isRecordingVideo || _videoRecordTempDir == null) return;
        final frameBytes = appState.latestDisplayFrame;
        if (frameBytes != null) {
          final frameIndex = _recordedFrameCount;
          _recordedFrameCount++;
          final frameFile = File('${_videoRecordTempDir!.path}/frame_${frameIndex.toString().padLeft(5, "0")}.png');
          await frameFile.writeAsBytes(frameBytes);
        }
      });

      _showToast('Recording started (${appState.defaultVideoFps}).', icon: Icons.videocam, color: Colors.redAccent);
    } catch (e) {
      _showToast('Failed to start recording: $e', color: Colors.redAccent);
    }
  }

  Future<void> _stopVideoRecording(AppState appState) async {
    _recordTimer?.cancel();
    _frameCaptureTimer?.cancel();
    appState.stopRecordingKeepAwake();

    setState(() {
      _isRecordingVideo = false;
      _isEncoding = true;
    });

    _showToast('Encoding video...', icon: Icons.hourglass_top, color: Colors.amberAccent);

    try {
      final tempDir = _videoRecordTempDir;
      if (tempDir == null || _recordedFrameCount < 2) {
        _showToast('Recording cancelled: not enough frames captured.', color: Colors.amberAccent);
        setState(() => _isEncoding = false);
        return;
      }

      final ext = appState.defaultVideoContainer.toLowerCase();
      final baseFileName = FileNamingService.generateFileName(
        prefix: appState.fileNamePrefix,
        type: 'DisplayRec',
        extension: ext,
      );

      String targetFolder = appState.defaultWorkingFolder;
      if (targetFolder.isEmpty) {
        targetFolder = await StorageService.getInitialDefaultFolder();
      }
      final outDir = Directory('$targetFolder${Platform.pathSeparator}Recordings');
      if (!await outDir.exists()) {
        await outDir.create(recursive: true);
      }
      final outputPath = '${outDir.path}${Platform.pathSeparator}$baseFileName';

      int fps = 4;
      if (appState.defaultVideoFps.contains('8 FPS')) fps = 8;
      if (appState.defaultVideoFps.contains('2 FPS')) fps = 2;

      final result = await VideoEncodingService.encodeFramesToVideo(
        framesDirectory: tempDir,
        outputFilePath: outputPath,
        fps: fps,
        preset: appState.defaultVideoProfile,
        rateControlMode: appState.defaultVideoRateControl,
        crfQuality: appState.defaultCrfQuality,
        cqQuality: appState.defaultCqQuality,
      );

      if (tempDir.existsSync()) {
        try {
          await tempDir.delete(recursive: true);
        } catch (_) {}
      }

      if (mounted) {
        setState(() => _isEncoding = false);
        if (result.success) {
          _showToast('Video saved: $baseFileName', icon: Icons.check_circle_outline, color: Colors.greenAccent);
        } else {
          _showToast('Video encoding: ${result.errorMessage ?? "Failed"}', color: Colors.redAccent);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isEncoding = false);
        _showToast('Encoding error: $e', color: Colors.redAccent);
      }
    }
  }

  // ===========================================================================
  // BUILD METHOD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;

    return SafeArea(
      child: AdjustableSplitView(
        direction: Axis.vertical,
        initialRatio: 0.46,
        minRatio: 0.20,
        maxRatio: 0.78,
        dividerSize: 20.0,
        firstChild: _buildTopScreenSection(context, appState, isDark, accent),
        secondChild: _buildBottomControlsSection(context, appState, isDark, accent),
      ),
    );
  }

  Widget _buildTopScreenSection(
    BuildContext context,
    AppState appState,
    bool isDark,
    Color accent,
  ) {
    return Container(
      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Hardware Status Light Ring Banner
          _buildStatusLightRingBanner(context, appState),

          const SizedBox(height: 4),

          // 2. Mirrored LCD Screen Container with Pinch-to-Zoom
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 240 / 320, // Strict native 3:4 aspect ratio of HBK 2255
                child: _buildMirroredLcdContainer(context, appState, isDark, accent),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControlsSection(
    BuildContext context,
    AppState appState,
    bool isDark,
    Color accent,
  ) {
    return Container(
      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Tactile Hardware Keypad Console
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _buildTactileKeypadConsole(context, appState, isDark, accent),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // 2. Acoustic Event Marker Section
                  const AcousticMarkersCard(compact: true),

                  const SizedBox(height: 10),

                  // 3. SLM About Data & Hardware Coordinates Card
                  const SlmHardwareGpsCard(isCompact: true),

                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),

          const SizedBox(height: 4),

          // 4. Floating Action & Media Capture Bar (Screenshot & Record integrated inside controls)
          _buildFloatingMediaBar(context, appState, isDark, accent),
        ],
      ),
    );
  }

  // ===========================================================================
  // 1. STATUS LIGHT RING BANNER
  // ===========================================================================

  Widget _buildStatusLightRingBanner(BuildContext context, AppState appState) {
    final (ringColor, statusText, isPulsing) = _resolveRingStatus(appState);

    if (isPulsing && !_pulseController.isAnimating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_pulseController.isAnimating) {
          _pulseController.repeat(reverse: true);
        }
      });
    } else if (!isPulsing && _pulseController.isAnimating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pulseController.isAnimating) {
          _pulseController.stop();
        }
      });
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF131B2A)
            : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ringColor.withValues(alpha: 0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: ringColor.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Illuminated LED Ring
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  final scale = isPulsing ? _pulseAnimation.value : 1.0;
                  return Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ringColor.withValues(alpha: scale),
                      boxShadow: [
                        BoxShadow(
                          color: ringColor.withValues(alpha: scale * 0.8),
                          blurRadius: 8 * scale,
                          spreadRadius: 1 * scale,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(width: 8),

              // Instrument Model & Status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            appState.isConnected
                                ? '${appState.deviceInfo.model} #${appState.deviceInfo.serialNumber}'
                                : (appState.isDemo ? 'DEMO SIMULATOR (VIRTUAL TWIN)' : 'SLM Offline'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: appState.isDemo ? const Color(0xFFEA580C) : null,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (appState.isConnected) ...[
                          const SizedBox(width: 6),
                          Icon(
                            appState.deviceInfo.batteryPercent <= 20 ? Icons.battery_alert : Icons.battery_std,
                            size: 13,
                            color: appState.deviceInfo.batteryPercent <= 20 ? Colors.redAccent : Colors.greenAccent,
                          ),
                          Text(
                            '${appState.deviceInfo.batteryPercent}%',
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ],
                    ),
                    if (appState.activeMeasurementDisplayName.isNotEmpty)
                      Text(
                        '${appState.activeMeasurementDisplayName} • $statusText' +
                            (appState.activeMeasurementFileName.isNotEmpty && !appState.activeMeasurementFileName.startsWith('---')
                                ? ' (${appState.activeMeasurementFileName})'
                                : ''),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: ringColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      )
                    else
                      Text(
                        statusText,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: ringColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),

              // Keypad Arm / Lock Toggle
              IconButton(
                icon: Icon(
                  appState.isKeypadArmed ? Icons.lock_open : Icons.lock,
                  size: 17,
                  color: appState.isKeypadArmed ? Colors.greenAccent : Colors.amberAccent,
                ),
                tooltip: appState.isKeypadArmed ? 'Keypad Armed (Tap to Lock)' : 'Keypad Locked (Tap to Arm)',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                onPressed: () {
                  if (appState.isKeypadArmed) {
                    appState.disarmKeypad();
                    _showToast('Remote keypad locked against accidental taps.');
                  } else {
                    appState.armKeypad();
                    _showToast('Remote keypad armed. Ready to control SLM.', color: Colors.greenAccent);
                  }
                },
              ),

              // Secondary Options Gear Button
              IconButton(
                icon: const Icon(Icons.settings_outlined, size: 17),
                tooltip: 'Console & Stream Settings',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                onPressed: () => _openSecondarySettingsSheet(context, appState),
              ),
            ],
          ),

          const SizedBox(height: 6),
          Divider(height: 1, color: Theme.of(context).brightness == Brightness.dark ? Colors.white12 : Colors.black12),
          const SizedBox(height: 5),

          // Row 2: Zoom Controls (- / + / %), Pinch Indicator, Invert, About Data & GPS Badge
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Zoom Segment: [-] [Pct%] [+]
                Container(
                  height: 24,
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? Colors.white12 : Colors.black12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: _currentZoomScale > 1.0 ? _zoomOut : null,
                        borderRadius: const BorderRadius.horizontal(left: Radius.circular(5)),
                        child: Container(
                          width: 22,
                          alignment: Alignment.center,
                          child: Text(
                            '−',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: _currentZoomScale > 1.0 ? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87) : Colors.grey,
                            ),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _resetZoom,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.center,
                          child: Text(
                            '${(_currentZoomScale * 100).round()}%',
                            style: TextStyle(
                              fontSize: 10,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.bold,
                              color: _currentZoomScale > 1.0 ? Colors.tealAccent : (Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black87),
                            ),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _currentZoomScale < 4.0 ? _zoomIn : null,
                        borderRadius: const BorderRadius.horizontal(right: Radius.circular(5)),
                        child: Container(
                          width: 22,
                          alignment: Alignment.center,
                          child: Text(
                            '+',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: _currentZoomScale < 4.0 ? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87) : Colors.grey,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 5),

                // Pinch to zoom Chip indicator (moved off LCD screen area)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.pinch, size: 11, color: HbkgColors.blueSecondary),
                      SizedBox(width: 3),
                      Text(
                        'Pinch 1x–4x',
                        style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: HbkgColors.blueSecondary),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Invert Screen Colors Button
                IconButton(
                  icon: Icon(
                    _isScreenInverted ? Icons.invert_colors : Icons.invert_colors_off,
                    size: 17,
                    color: _isScreenInverted ? Colors.cyanAccent : Colors.grey,
                  ),
                  tooltip: _isScreenInverted ? 'Normal Display (Invert On)' : 'Invert Display Colours',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  onPressed: () => setState(() => _isScreenInverted = !_isScreenInverted),
                ),

                // Screen On Button (Physical Display Wake Only)
                IconButton(
                  icon: const Icon(Icons.wb_sunny_outlined, size: 17, color: Colors.amberAccent),
                  tooltip: 'Screen On: Turn on SLM Display',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  onPressed: (appState.isConnected || appState.isDemo)
                      ? () => _handlePhysicalScreenOn(context, appState)
                      : null,
                ),

                // Screen Off Button (Physical Display Sleep)
                IconButton(
                  icon: const Icon(Icons.nights_stay_outlined, size: 17, color: Colors.indigoAccent),
                  tooltip: 'Screen Off: Turn off SLM Display',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  onPressed: (appState.isConnected || appState.isDemo)
                      ? () => _handlePhysicalScreenOff(context, appState)
                      : null,
                ),

                // SLM About Data Button (Added in mobile view)
                IconButton(
                  icon: const Icon(Icons.info_outline, size: 17, color: HbkgColors.blueSecondary),
                  tooltip: 'SLM About Data & Hardware Info',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  onPressed: () => SlmAboutDataDialog.show(context),
                ),

                const SizedBox(width: 2),

                // SLM GPS Status Badge
                SlmGpsStatusBadge(compact: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  (Color, String, bool) _resolveRingStatus(AppState appState) {
    if (appState.isDemo) {
      return (const Color(0xFFEA580C), 'DEMO SIMULATOR • Virtual Twin Stream', true);
    }
    if (appState.isOffline) {
      return (Colors.redAccent, 'OFFLINE • Connect via Hotspot / Wi-Fi', false);
    }
    if (appState.latestData.isOverload) {
      return (Colors.purpleAccent, 'OVERLOAD • Acoustic Input Clipping', true);
    }
    switch (appState.slmState) {
      case SlmMeasurementState.running:
        return (Colors.greenAccent, 'MEASURING • Integrating Live Acoustic Data', true);
      case SlmMeasurementState.paused:
        return (Colors.amberAccent, 'PAUSED • Measurement Halted', true);
      default:
        return (const Color(0xFF38BDF8), 'READY • Remote Display Connected', false);
    }
  }

  // ===========================================================================
  // 2. MIRRORED LCD SCREEN CONTAINER WITH PINCH-TO-ZOOM
  // ===========================================================================

  Widget _buildMirroredLcdContainer(
    BuildContext context,
    AppState appState,
    bool isDark,
    Color accent,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFF334155),
          width: 2.0,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Zoomable and Pannable LCD
            InteractiveViewer(
              transformationController: _transformController,
              minScale: 1.0,
              maxScale: 4.0,
              child: Center(
                child: ColorFiltered(
                  colorFilter: _isScreenInverted
                      ? const ColorFilter.matrix(<double>[
                          -1.0, 0.0, 0.0, 0.0, 255.0,
                          0.0, -1.0, 0.0, 0.0, 255.0,
                          0.0, 0.0, -1.0, 0.0, 255.0,
                          0.0, 0.0, 0.0, 1.0, 0.0,
                        ])
                      : const ColorFilter.matrix(<double>[
                          1.0, 0.0, 0.0, 0.0, 0.0,
                          0.0, 1.0, 0.0, 0.0, 0.0,
                          0.0, 0.0, 1.0, 0.0, 0.0,
                          0.0, 0.0, 0.0, 1.0, 0.0,
                        ]),
                  child: SlmDisplayLcd(
                    scale: 1.0,
                    repaintKey: _screenRepaintKey,
                    onWake: () => setState(() {}),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 3. TACTILE HARDWARE KEYPAD CONSOLE
  // ===========================================================================

  Widget _buildTactileKeypadConsole(
    BuildContext context,
    AppState appState,
    bool isDark,
    Color accent,
  ) {
    final isArmed = appState.isKeypadArmed;
    final isMeasuring = appState.slmState.isMeasuring;
    final isPaused = appState.slmState.isPaused;

    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14181F) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isArmed ? accent.withValues(alpha: 0.4) : (isDark ? Colors.white10 : Colors.black12),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: UP Arrow
          _buildConsoleKey(
            icon: Icons.keyboard_arrow_up,
            label: 'UP',
            isArmed: isArmed,
            isDark: isDark,
            onTap: () => _onKeyTapDown(appState, 'Up', () => appState.sendSlmKey('Up')),
          ),

          const SizedBox(height: 6),

          // Row 2: LEFT, MENU / OK (Center), RIGHT
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildConsoleKey(
                icon: Icons.keyboard_arrow_left,
                label: 'LEFT',
                isArmed: isArmed,
                isDark: isDark,
                onTap: () => _onKeyTapDown(appState, 'Left', () => appState.sendSlmKey('Left')),
              ),
              const SizedBox(width: 16),
              _buildConsoleKey(
                icon: Icons.menu,
                label: 'MENU',
                isCenterMenu: true,
                isArmed: isArmed,
                isDark: isDark,
                onTap: () => _onKeyTapDown(appState, 'Menu', () async {
                  await appState.sendSlmKey('Menu');
                  _showToast('Menu opened on SLM (Keypad safe-locked).');
                }),
              ),
              const SizedBox(width: 16),
              _buildConsoleKey(
                icon: Icons.keyboard_arrow_right,
                label: 'RIGHT',
                isArmed: isArmed,
                isDark: isDark,
                onTap: () => _onKeyTapDown(appState, 'Right', () => appState.sendSlmKey('Right')),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Row 3: DOWN Arrow
          _buildConsoleKey(
            icon: Icons.keyboard_arrow_down,
            label: 'DOWN',
            isArmed: isArmed,
            isDark: isDark,
            onTap: () => _onKeyTapDown(appState, 'Down', () => appState.sendSlmKey('Down')),
          ),

          const SizedBox(height: 12),

          // Row 4: Action Transport Keys (Stop & Start/Pause)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // STOP [■]
              _buildActionKey(
                icon: Icons.stop,
                label: 'STOP',
                color: isMeasuring || isPaused ? Colors.redAccent : Colors.grey,
                isArmed: isArmed,
                isDark: isDark,
                onTap: () {
                  HapticFeedback.heavyImpact();
                  if (!isArmed) {
                    _showToast('Keypad Locked. Arm keys to control SLM.', color: Colors.amberAccent);
                    return;
                  }
                  appState.stopMeasurement(context: context);
                  if (isMeasuring) _showToast('SLM: Measurement stopped');
                },
              ),

              // START / PAUSE [⦿]
              _buildActionKey(
                icon: isPaused ? Icons.play_arrow : (isMeasuring ? Icons.pause : Icons.play_arrow),
                label: isPaused ? 'RESUME' : (isMeasuring ? 'PAUSE' : 'START'),
                color: isMeasuring ? Colors.amberAccent : Colors.greenAccent,
                isArmed: isArmed,
                isPrimary: true,
                isDark: isDark,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  if (!isArmed) {
                    _showToast('Keypad Locked. Arm keys to control SLM.', color: Colors.amberAccent);
                    return;
                  }
                  appState.startPauseMeasurement();
                  _showToast(isMeasuring ? 'SLM: Measurement paused' : 'SLM: Measuring started', color: Colors.greenAccent);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConsoleKey({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool isArmed,
    bool isCenterMenu = false,
    bool isDark = true,
  }) {
    final size = isCenterMenu ? 54.0 : 48.0;
    final bgColor = isCenterMenu
        ? const Color(0xFF2563EB)
        : (isDark ? const Color(0xFF1E293B) : Colors.white);
    final borderColor = isArmed
        ? (isCenterMenu
            ? Colors.white38
            : (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)))
        : (isDark ? Colors.white10 : const Color(0xFFE2E8F0));
    final iconColor = isArmed
        ? (isCenterMenu || isDark ? Colors.white : const Color(0xFF1E293B))
        : (isDark ? Colors.white38 : const Color(0xFF94A3B8));

    return GestureDetector(
      onTapDown: (_) => onTap(),
      onTapUp: (_) => _onKeyTapUp(),
      onTapCancel: () => _onKeyTapUp(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(isCenterMenu ? 27 : 14),
          border: Border.all(
            color: borderColor,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.06),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Icon(
            icon,
            color: iconColor,
            size: isCenterMenu ? 26 : 28,
          ),
        ),
      ),
    );
  }

  Widget _buildActionKey({
    required IconData icon,
    required String label,
    required Color color,
    required bool isArmed,
    required VoidCallback onTap,
    bool isPrimary = false,
    bool isDark = true,
  }) {
    final unArmedColor = isDark ? Colors.grey : const Color(0xFF94A3B8);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 110,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isArmed ? (isDark ? 0.22 : 0.15) : (isDark ? 0.08 : 0.05)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: isArmed ? 0.8 : (isDark ? 0.3 : 0.4)),
            width: 1.5,
          ),
          boxShadow: isPrimary && isArmed
              ? [
                  BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 2)),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isArmed ? color : unArmedColor, size: 20),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isArmed ? color : unArmedColor,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 4. FLOATING MEDIA CAPTURE & RECORDING BAR
  // ===========================================================================

  Widget _buildFloatingMediaBar(
    BuildContext context,
    AppState appState,
    bool isDark,
    Color accent,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Screenshot Button (PNG) (Compact Width)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.camera_alt, size: 15),
              label: const Text('Screenshot', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              onPressed: () => _captureScreenshot(appState),
            ),

            const SizedBox(width: 6),

            // 2. Video Record Button (MP4) (Compact Width)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _isRecordingVideo ? Colors.redAccent : accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: Icon(
                _isRecordingVideo ? Icons.stop_circle : Icons.videocam,
                size: 16,
              ),
              label: Text(
                _isRecordingVideo
                    ? 'REC ${_elapsedRecordSeconds.toString().padLeft(2, "0")}s'
                    : (_isEncoding ? 'Encoding...' : 'Record MP4'),
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
              onPressed: _isEncoding ? null : () => _toggleVideoRecording(appState),
            ),

            const SizedBox(width: 8),

            // Screen On Button (Physical Display Wake Only)
            IconButton(
              icon: const Icon(Icons.wb_sunny_outlined, size: 18, color: Colors.amberAccent),
              tooltip: 'Screen On: Turn on SLM Display',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              onPressed: (appState.isConnected || appState.isDemo)
                  ? () => _handlePhysicalScreenOn(context, appState)
                  : null,
            ),

            // Screen Off Button (Physical Display Sleep)
            IconButton(
              icon: const Icon(Icons.nights_stay_outlined, size: 18, color: Colors.indigoAccent),
              tooltip: 'Screen Off: Turn off SLM Display',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              onPressed: (appState.isConnected || appState.isDemo)
                  ? () => _handlePhysicalScreenOff(context, appState)
                  : null,
            ),

            // 3. Wake / Identify Button (Find SLM - Flashes LED Ring)
            IconButton(
              icon: const Icon(Icons.flash_on, size: 18, color: Colors.amberAccent),
              tooltip: 'Wake Screen & Identify Front LED',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              onPressed: appState.isConnected
                  ? () async {
                      await appState.identifyDevice();
                      _showToast('SLM: Wake & Identify command sent', icon: Icons.check_circle_outline, color: Colors.greenAccent);
                    }
                  : null,
            ),

            // 4. Check Screen Status Diagnostic Button
            IconButton(
              icon: const Icon(Icons.troubleshoot, size: 18, color: HbkgColors.blueSecondary),
              tooltip: 'Check Screen Status & Diagnostics',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              onPressed: () => _showScreenDiagnosticDialog(context, appState),
            ),

            // 5. Refresh Screen Frame Button
            IconButton(
              icon: const Icon(Icons.refresh, size: 18, color: Colors.white70),
              tooltip: 'Refresh Screen Frame',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              onPressed: appState.isConnected
                  ? () async {
                      await appState.webXiClient.fetchDisplayImage();
                      _showToast('Screen frame refreshed', icon: Icons.refresh, color: Colors.cyanAccent);
                    }
                  : null,
            ),

            // 6. Media Settings Quick Button
            IconButton(
              icon: const Icon(Icons.tune, size: 18),
              tooltip: 'Media Recording Options',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              onPressed: () => showMediaRecordingSettingsDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 5. SECONDARY OPTIONS MODAL BOTTOM SHEET
  // ===========================================================================

  void _openSecondarySettingsSheet(BuildContext context, AppState appState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E242F) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Drag Handle Indicator
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(Icons.tune, color: HbkgColors.blueSecondary, size: 20),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'SLM Console & Media Settings',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  const Divider(height: 16),

              // Item 1: Media Recording Settings
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Colors.blueAccent,
                  child: Icon(Icons.movie_creation_outlined, color: Colors.white, size: 18),
                ),
                title: const Text('Media Recording Preferences', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text(
                  '${appState.defaultVideoContainer} • ${appState.defaultVideoFps} • Audio: ${appState.defaultAudioCodec}',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  showMediaRecordingSettingsDialog(context);
                },
              ),

              // Item 2: Event Markers Sheet
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Colors.amberAccent,
                  child: Icon(Icons.bookmark_border, color: Colors.black, size: 18),
                ),
                title: const Text('Acoustic Event Markers Quick Strip', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text(
                  '${appState.markerEngine.markers.length} markers recorded in session',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _openMarkersQuickStrip(context, appState);
                },
              ),

              // Item 3: Webserver Display Diagnostic
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Colors.tealAccent,
                  child: Icon(Icons.display_settings, color: Colors.black, size: 18),
                ),
                title: const Text('SLM Webserver Display Diagnostic', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: const Text('Verify /display/ stream endpoint on instrument', style: TextStyle(fontSize: 11)),
                trailing: const Icon(Icons.refresh, size: 18),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final frame = await appState.webXiClient.fetchDisplayImage();
                  final ok = frame != null || appState.isConnected;
                  if (context.mounted) {
                    _showToast(
                      ok ? 'SLM Webserver Display is active (/display/ OK).' : 'Webserver display disabled on SLM. Enable in instrument settings.',
                      icon: ok ? Icons.check_circle : Icons.warning_amber,
                      color: ok ? Colors.greenAccent : Colors.amberAccent,
                    );
                  }
                },
              ),

              // Item 4: SLM About Data & Hardware Coordinates
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: HbkgColors.blueSecondary,
                  child: Icon(Icons.info_outline, color: Colors.white, size: 18),
                ),
                title: const Text('SLM About Data & Hardware Info', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: const Text('View transducer, calibration, serial & hardware GPS', style: TextStyle(fontSize: 11)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  SlmAboutDataDialog.show(context);
                },
              ),

              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.pop(sheetCtx),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  },
);
}

  void _openMarkersQuickStrip(BuildContext context, AppState appState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E242F) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Acoustic Event Markers', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildMarkerPill(appState, MarkerCategory.m1, 'M1: Ambient', MarkerCategory.m1.color),
                      _buildMarkerPill(appState, MarkerCategory.m2, 'M2: Residual', MarkerCategory.m2.color),
                      _buildMarkerPill(appState, MarkerCategory.m3, 'M3: Background', MarkerCategory.m3.color),
                      _buildMarkerPill(appState, MarkerCategory.exclude, 'M4: Exclude', MarkerCategory.exclude.color),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMarkerPill(AppState appState, MarkerCategory cat, String defaultLabel, Color color) {
    final engine = appState.markerEngine;
    final isActive = engine.isCategoryActive(cat);
    final label = engine.getLabel(cat);

    return InkWell(
      onTap: () {
        engine.toggleMarker(cat);
        setState(() {});
        _showToast(isActive ? 'Stopped: $label' : 'Started: $label', icon: Icons.bookmark, color: color);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? color.withValues(alpha: 0.35) : color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isActive ? color : color.withValues(alpha: 0.4), width: isActive ? 1.5 : 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: isActive ? FontWeight.bold : FontWeight.normal, color: isActive ? Colors.white : color)),
          ],
        ),
      ),
    );
  }

  Future<void> _handlePhysicalScreenOn(BuildContext context, AppState appState) async {
    final res = await appState.requestPhysicalScreenOn();
    if (mounted) {
      if (appState.isDemo) {
        _showToast(res.message, icon: Icons.wb_sunny_outlined, color: Colors.amberAccent);
      } else {
        await SlmDisplayControlDialog.show(
          context,
          action: DisplayAction.screenOn,
          initialResult: res,
        );
      }
    }
  }

  Future<void> _handlePhysicalScreenOff(BuildContext context, AppState appState) async {
    final res = await appState.requestPhysicalScreenOff();
    if (mounted) {
      if (appState.isDemo) {
        _showToast(res.message, icon: Icons.nights_stay_outlined, color: Colors.indigoAccent);
      } else {
        await SlmDisplayControlDialog.show(
          context,
          action: DisplayAction.screenOff,
          initialResult: res,
        );
      }
    }
  }

  Future<void> _showScreenDiagnosticDialog(BuildContext context, AppState appState) async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.troubleshoot, color: HbkgColors.blueSecondary),
            SizedBox(width: 8),
            Text('SLM Screen Diagnostic', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: FutureBuilder(
          future: appState.checkSlmScreenStatus(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 100,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final diag = snapshot.data;
            if (diag == null) {
              return const Text('Diagnostic check failed. Instrument unreachable.');
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Display Service: ${diag.isAvailable ? "Active" : "Unavailable"}'),
                const SizedBox(height: 6),
                Text('Screen Power: ${diag.isAwakeAndActive ? "Awake & Live" : "Standby / Sleeping"}'),
                const SizedBox(height: 6),
                Text('Stream Rate: ${diag.fps.toStringAsFixed(1)} FPS'),
                const SizedBox(height: 8),
                Text(
                  diag.message,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
