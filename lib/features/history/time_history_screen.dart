import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/models/acoustic_annotation.dart';
import '../../core/models/marker_model.dart';
import '../../core/models/time_history_models.dart';
import '../../core/services/time_history_service.dart';
import '../../core/utils/storage_service.dart';
import '../../theme/hbkg_style.dart';
import '../common/acoustic_markers_card.dart';
import '../metadata/widgets/field_annotations_card.dart';
import 'widgets/history_settings_dialog.dart';
import 'widgets/saved_logs_manager_dialog.dart';

/// Full-featured Time History / Log Screen conforming to IEC 61672 and B&K Standards.
/// Provides dual-mode logging (SLM Hardware vs. App-Side Real-Time), multi-parameter
/// time-series plotting, time-span zoom, acoustic event markers on timeline, and statistical summaries.
class TimeHistoryScreen extends StatefulWidget {
  const TimeHistoryScreen({super.key});

  @override
  State<TimeHistoryScreen> createState() => _TimeHistoryScreenState();
}

class _TimeHistoryScreenState extends State<TimeHistoryScreen> {
  // Global key for high-resolution smart PNG capture of the plot card
  final GlobalKey _chartCaptureKey = GlobalKey();

  // Dual Logging Mode
  LoggingSourceMode _sourceMode = LoggingSourceMode.appRealTime;

  // Parameter Combinations (Multi-Select Sets)
  final Set<String> _selectedTotalSlmChannels = {'total_slm_laeq'}; // Default: LAeq only
  final Set<String> _selectedTotalCalcChannels = {'total_calc_laeq'}; // Default: LAeq only
  final Set<String> _selectedLiveChannels = {'live_laf'}; // Default: LAF only
  bool _wasHardwareMeasuring = false;
  bool _isMobileParametersExpanded = false; // Mobile collapsible ribbon state

  // Resolution & Viewport
  LoggingTimeInterval _timeInterval = LoggingTimeInterval.s1;
  HistoryViewportSpan _viewportSpan = HistoryViewportSpan.auto;
  HistoryDbScaleMode _dbScaleMode = HistoryDbScaleMode.autoScale;
  bool _markersAbovePlot = false; // true = above plot, false = below timeline

  Timer? _pauseTickerTimer;

  void _updatePauseTicker(AppState appState) {
    final bool isHardwareSession = (appState.isMeasuring || appState.isPaused);
    final bool isSessionActive = appState.timeHistorySessionStart != null &&
        (appState.isTimeHistoryLoggingActive || isHardwareSession);
    final bool isPaused = appState.isTimeHistoryLoggingPaused || appState.isPaused;
    final bool needsAnimation = isSessionActive &&
        isPaused &&
        appState.timeHistoryPauseMode == HistoryPauseMode.showGap;

    if (needsAnimation) {
      final bool isRunningInTest = WidgetsBinding.instance.runtimeType.toString().contains('Test') ||
          (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST'));
      if (_pauseTickerTimer == null && !isRunningInTest) {
        // Smooth 50ms tick to continuously advance the empty gap and time horizontal axis while paused
        _pauseTickerTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
          if (mounted) {
            setState(() {});
          }
        });
      }
    } else {
      _pauseTickerTimer?.cancel();
      _pauseTickerTimer = null;
    }
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _pauseTickerTimer?.cancel();
    _pauseTickerTimer = null;
    super.dispose();
  }

  void _showSlmHardwareLogInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: HbkgColors.blueSecondary, size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'SLM Hardware Log Direct Import',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: HbkgColors.blueSecondary.withValues(alpha: 0.4)),
              ),
              child: const Text(
                'Feature Planned for Future Release',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: HbkgColors.blueSecondary),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Direct importation and streaming of hardware logging profiles stored in the physical B&K 2255 / 2245 sound level meter is currently in development.',
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            const Text(
              'Implementation Roadmap:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              '• Web-XI Sequence Streams: Real-time packet parsing via /WebXi/Sequences/SLM/Logging/ WebSocket endpoints.\n'
              '• BKC File Import: Direct binary downloading and decoding of /WebXi/Applications/SLM/Files/Projects/<Project>/Logging.bkc project archives.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 10),
            const Text(
              'Recommendation: Use "App Log" mode for real-time high-resolution profile logging with live multi-parameter graphing and full session archiving.',
              style: TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  /// Warning dialog before changing logging mode during an active session
  Future<bool> _promptModeChange(
    BuildContext context,
    AppState appState,
    String changeTitle,
  ) async {
    if (!appState.isTimeHistoryLoggingActive || appState.timeHistoryBuffer.isEmpty) {
      return true;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: HbkgColors.amberWarning, size: 22),
            const SizedBox(width: 8),
            Text(changeTitle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Changing the logging mode requires starting a new session. The current log will be saved to your history-saved archive.',
          style: TextStyle(fontSize: 12.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save & Continue'),
          ),
        ],
      ),
    );

    if (result == true) {
      // Auto-save current session before resetting
      if (context.mounted) {
        await TimeHistoryService.saveSessionJson(
          context: context,
          appState: appState,
          points: appState.timeHistoryBuffer.points,
          measurementDisplayName: appState.activeMeasurementDisplayName,
          interval: _timeInterval,
          span: _viewportSpan,
          dbScale: _dbScaleMode,
          showNotification: false,
        );
      }
      appState.clearTimeHistorySession();
      return true;
    }
    return false;
  }

  /// Safety confirmation before stopping active logging session
  Future<void> _handleStopLogging(BuildContext context, AppState appState) async {
    if (appState.timeHistoryBuffer.isEmpty) {
      appState.stopTimeHistoryLogging();
      return;
    }

    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Stop Logging Session', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: const Text(
          'Do you want to save the recorded log session or discard it?',
          style: TextStyle(fontSize: 12.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('cancel'),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop('discard'),
            child: const Text('Discard & Do Not Save'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop('save'),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (choice == 'save') {
      appState.stopTimeHistoryLogging();
      if (context.mounted) {
        await TimeHistoryService.saveSessionJson(
          context: context,
          appState: appState,
          points: appState.timeHistoryBuffer.points,
          measurementDisplayName: appState.activeMeasurementDisplayName,
          interval: _timeInterval,
          span: _viewportSpan,
          dbScale: _dbScaleMode,
        );
      }
    } else if (choice == 'discard') {
      appState.stopTimeHistoryLogging();
      appState.clearTimeHistorySession();
    }
  }

  /// Safety confirmation before clearing active session
  Future<void> _handleClearSession(BuildContext context, AppState appState) async {
    if (appState.timeHistoryBuffer.isEmpty) {
      appState.clearTimeHistorySession();
      return;
    }

    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Session & Plot', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: const Text(
          'Do you want to save the recorded log session before clearing the plot and resetting the buffer?',
          style: TextStyle(fontSize: 12.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('cancel'),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop('discard'),
            child: const Text('Discard & Clear'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop('save_clear'),
            child: const Text('Save & Clear'),
          ),
        ],
      ),
    );

    if (choice == 'save_clear') {
      if (context.mounted) {
        await TimeHistoryService.saveSessionJson(
          context: context,
          appState: appState,
          points: appState.timeHistoryBuffer.points,
          measurementDisplayName: appState.activeMeasurementDisplayName,
          interval: _timeInterval,
          span: _viewportSpan,
          dbScale: _dbScaleMode,
        );
      }
      appState.clearTimeHistorySession();
    } else if (choice == 'discard') {
      appState.clearTimeHistorySession();
    }
  }

  /// High-resolution PNG snapshot of the plot card
  Future<void> _capturePlotImage(
    BuildContext context,
    AppState appState, {
    bool isBundle = false,
    String? customBaseName,
  }) async {
    try {
      final boundary = _chartCaptureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 2.0); // 2.0x retina resolution
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final pngBytes = byteData.buffer.asUint8List();
      if (context.mounted) {
        await TimeHistoryService.saveChartImage(
          context: context,
          appState: appState,
          pngBytes: pngBytes,
          measurementDisplayName: appState.activeMeasurementDisplayName,
          customBaseName: customBaseName,
          showNotification: !isBundle,
        );
      }
    } catch (e) {
      debugPrint('Failed to capture plot image: $e');
    }
  }

  /// Prompts user with export media files checkbox dialog for HTML reports
  Future<bool?> _promptHtmlExportOptions(BuildContext context, AppState appState) async {
    bool exportMedia = appState.exportMediaWithHtmlReport;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.html_outlined, color: HbkgColors.blueSecondary, size: 20),
              SizedBox(width: 8),
              Text('Export HTML Acoustic Report', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Generate an interactive, publication-quality HTML report with timeline markers, channel traces, and field annotations (.history_report.html).',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: exportMedia,
                title: const Text(
                  'Export annotation media files with HTML report',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Copies attached voice, photo, and video files to a companion <name>_media/ folder for local playback.',
                  style: TextStyle(fontSize: 10.5),
                ),
                onChanged: (val) {
                  setDlgState(() => exportMedia = val ?? true);
                  appState.setExportMediaWithHtmlReport(val ?? true);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: HbkgColors.greenDark),
              icon: const Icon(Icons.file_download, size: 16),
              label: const Text('Save Report'),
              onPressed: () => Navigator.of(ctx).pop(exportMedia),
            ),
          ],
        ),
      ),
    );
    return result;
  }

  /// Prompts user to clear acoustic markers if workflow is configured to promptAfterExport
  Future<void> _checkPromptClearMarkersAfterSave(BuildContext context, AppState appState) async {
    if (!context.mounted) return;
    if (appState.markerClearingWorkflow != MarkerClearingWorkflow.promptAfterExport) return;
    if (appState.markerEngine.markers.isEmpty) return;

    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle_outline, color: HbkgColors.greenLive, size: 20),
            SizedBox(width: 8),
            Text('Session Export Complete', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'History plot and data saved successfully.\n\nDo you want to clear current acoustic markers for a fresh measurement run?',
          style: TextStyle(fontSize: 12.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Markers'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            icon: const Icon(Icons.delete_sweep_outlined, size: 16),
            label: const Text('Clear Markers'),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (shouldClear == true) {
      appState.markerEngine.clear();
      if (context.mounted) {
        StorageService.showNotification(
          context,
          'Acoustic markers cleared from memory.',
          icon: Icons.cleaning_services_outlined,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    _updatePauseTicker(appState);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bool isHardwareMeasuring = (appState.isMeasuring || appState.isPaused || appState.isResultMeasured || appState.activeSavedMeasurement != null);

    // Auto-coordinate Total SLM vs Calc: when SLM measurement becomes active, auto-untick Calc values so only SLM is active by default
    if (isHardwareMeasuring && !_wasHardwareMeasuring) {
      _wasHardwareMeasuring = true;
      _selectedTotalCalcChannels.clear();
      if (_selectedTotalSlmChannels.isEmpty) {
        _selectedTotalSlmChannels.add('total_slm_laeq');
      }
    } else if (!isHardwareMeasuring && _wasHardwareMeasuring) {
      _wasHardwareMeasuring = false;
      if (_selectedTotalCalcChannels.isEmpty) {
        _selectedTotalCalcChannels.add('total_calc_laeq');
      }
    }

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 750;

            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                if (_isMobileParametersExpanded) {
                  setState(() => _isMobileParametersExpanded = false);
                }
              },
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Header with Title, Mode Switcher, Transport Controls, Saved Logs & Settings
                    _buildHeader(context, appState, isDark, isMobile),
                    const SizedBox(height: 8),

                    // Capturable Area for Save Plot as Image (PNG) with Integrated Parameter Legend
                    RepaintBoundary(
                      key: _chartCaptureKey,
                      child: Container(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 2. Noise Value Bar (Acoustic Summary Statistics - MOVED ABOVE PLOT & CONTROLS!)
                            _buildSummaryStatisticsCard(context, appState, isDark),
                            const SizedBox(height: 8),

                            // 3. Control Bar: Parameter Buttons with Visual Line Swatches & Viewport Span
                            _buildControlsCard(context, appState, isDark, isMobile),
                            const SizedBox(height: 8),

                            // 4. Main Time History Chart Card
                            _buildChartCard(context, appState, isDark, isMobile),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // 5. Thumb-Zone Acoustic Event Markers Bar (DIRECTLY BELOW PLOT!)
                    _buildMarkersSection(context, appState, isDark),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. HEADER SECTION (Title, Mode Switcher, Transport Controls, Saved Logs, Settings)
  // ---------------------------------------------------------------------------
  Widget _buildHeader(BuildContext context, AppState appState, bool isDark, bool isMobile) {
    final isLogging = appState.isTimeHistoryLoggingActive;
    final isPaused = appState.isTimeHistoryLoggingPaused;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
        child: Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // Left: Title & Active Measurement Badge
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                const Icon(Icons.history_toggle_off_rounded, color: HbkgColors.greenLive, size: 20),
                const Text(
                  'Time History / Log',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                if (appState.activeMeasurementDisplayName.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: HbkgColors.blueSecondary.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      appState.activeMeasurementDisplayName,
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: HbkgColors.blueSecondary),
                    ),
                  ),
              ],
            ),

            // Center: Transport Controls (Start / Pause / Resume / Stop / Clear)
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!isLogging) ...[
                  // Start Button
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: HbkgColors.greenLive,
                      foregroundColor: Colors.black,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    ),
                    icon: const Icon(Icons.play_arrow, size: 16),
                    label: const Text('Start Logging', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    onPressed: () {
                      appState.startTimeHistoryLogging();
                      if (!appState.isConnected && !appState.isDemo) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Logging started. Connect to SLM or activate Demo Mode to stream live acoustic telemetry.'),
                            duration: Duration(seconds: 3),
                          ),
                        );
                      }
                    },
                  ),
                ] else ...[
                  // Pause / Resume Button
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: isPaused ? HbkgColors.greenLive : HbkgColors.amberWarning,
                      foregroundColor: Colors.black,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    ),
                    icon: Icon(isPaused ? Icons.play_arrow : Icons.pause, size: 15),
                    label: Text(
                      isPaused ? 'Resume' : 'Pause',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    onPressed: () {
                      if (isPaused) {
                        appState.resumeTimeHistoryLogging();
                      } else {
                        appState.pauseTimeHistoryLogging();
                      }
                    },
                  ),
                  // Stop Button
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    ),
                    icon: const Icon(Icons.stop, size: 15),
                    label: const Text('Stop', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    onPressed: () => _handleStopLogging(context, appState),
                  ),
                ],

                // Clear Session Button
                IconButton(
                  icon: const Icon(Icons.cleaning_services_outlined, size: 16),
                  tooltip: 'Clear Plot & Log Session',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _handleClearSession(context, appState),
                ),
              ],
            ),

            // Right: Dual Mode Picker, Saved Logs & Settings
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Mode 1: SLM Hardware Logging (Planned for future release)
                Tooltip(
                  message: 'SLM Hardware Log Direct Import (Planned for future release)',
                  child: InkWell(
                    onTap: () => _showSlmHardwareLogInfoDialog(context),
                    borderRadius: BorderRadius.circular(6),
                    child: Opacity(
                      opacity: 0.5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isDark ? Colors.white24 : Colors.black26,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 13,
                              color: isDark ? Colors.white60 : Colors.black54,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'SLM Log',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.normal,
                                color: isDark ? Colors.white60 : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Mode 2: App Real-Time Logging
                InkWell(
                  onTap: () async {
                    if (_sourceMode == LoggingSourceMode.appRealTime) return;
                    final ok = await _promptModeChange(context, appState, 'Switch to App Real-Time Logging?');
                    if (!ok) return;
                    setState(() => _sourceMode = LoggingSourceMode.appRealTime);
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _sourceMode == LoggingSourceMode.appRealTime
                          ? HbkgColors.greenLive.withValues(alpha: 0.15)
                          : (isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: _sourceMode == LoggingSourceMode.appRealTime ? HbkgColors.greenLive : Colors.transparent,
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _sourceMode == LoggingSourceMode.appRealTime ? HbkgColors.greenLive : Colors.grey,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'App Log',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: _sourceMode == LoggingSourceMode.appRealTime ? FontWeight.bold : FontWeight.normal,
                            color: _sourceMode == LoggingSourceMode.appRealTime ? HbkgColors.greenLive : (isDark ? Colors.white60 : Colors.black54),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 4),
                // Saved Logs Archive Button
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  icon: const Icon(Icons.history_edu_rounded, size: 14),
                  label: const Text('Saved Logs', style: TextStyle(fontSize: 10.5)),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => SavedLogsManagerDialog(
                        onLoadLog: (loadedPoints) {
                          appState.timeHistoryBuffer.loadPoints(loadedPoints);
                          setState(() {});
                        },
                      ),
                    );
                  },
                ),

                // Settings Dialog Button
                IconButton(
                  icon: const Icon(Icons.settings_outlined, size: 17),
                  tooltip: 'History Settings (Defaults, Pause & Appearance)',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => HistorySettingsDialog(
                        currentInterval: _timeInterval,
                        currentSpan: _viewportSpan,
                        currentDbScale: _dbScaleMode,
                        markersAbovePlot: _markersAbovePlot,
                        onIntervalChanged: (val) => setState(() => _timeInterval = val),
                        onSpanChanged: (val) => setState(() => _viewportSpan = val),
                        onDbScaleChanged: (val) => setState(() => _dbScaleMode = val),
                        onMarkersPositionChanged: (val) => setState(() => _markersAbovePlot = val),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. ACOUSTIC SUMMARY STATISTICS (MOVED ABOVE PLOT & CONTROLS)
  // ---------------------------------------------------------------------------
  Widget _buildSummaryStatisticsCard(BuildContext context, AppState appState, bool isDark) {
    final live = appState.liveData;
    final bool isHardwareMeasuring = (appState.isMeasuring || appState.isResultMeasured || appState.activeSavedMeasurement != null);
    final buffer = appState.timeHistoryBuffer;
    final bool isAppCalcActive = !isHardwareMeasuring && appState.isTimeHistoryLoggingActive && buffer.isNotEmpty;

    // LAeq Total
    double? laeqVal;
    String laeqMode = '';
    if (isHardwareMeasuring) {
      final v = live?.laeq ?? appState.demoData.laeq;
      if (v > 0 && v > -32000) {
        laeqVal = v;
        laeqMode = '(SLM)';
      }
    } else if (isAppCalcActive) {
      laeqVal = buffer.calculatedCumulativeLaeq;
      laeqMode = '(Calc)';
    }

    // LAFmax Total
    double? lafmaxVal;
    String lafmaxMode = '';
    if (isHardwareMeasuring) {
      final v = live?.lafmax ?? appState.demoData.lafmax;
      if (v > 0 && v > -32000) {
        lafmaxVal = v;
        lafmaxMode = '(SLM)';
      }
    } else if (isAppCalcActive) {
      lafmaxVal = buffer.calculatedLafMax;
      lafmaxMode = '(Calc)';
    }

    // LAFmin Total
    double? lafminVal;
    String lafminMode = '';
    if (isHardwareMeasuring) {
      final v = live?.lafmin ?? appState.demoData.lafmin;
      if (v > 0 && v > -32000) {
        lafminVal = v;
        lafminMode = '(SLM)';
      }
    } else if (isAppCalcActive) {
      lafminVal = buffer.calculatedLafMin;
      lafminMode = '(Calc)';
    }

    // LCpeak Total
    double? lcpeakTotalVal;
    String lcpeakTotalMode = '';
    if (isHardwareMeasuring) {
      final v = live?.lcpeakMeas ?? appState.demoData.lcpeakMeas;
      if (v > 0 && v > -32000) {
        lcpeakTotalVal = v;
        lcpeakTotalMode = '(SLM)';
      }
    } else if (isAppCalcActive) {
      lcpeakTotalVal = buffer.calculatedLcpeak;
      lcpeakTotalMode = '(Calc)';
    }

    // Live Instantaneous Fast & Rolling Peak
    final liveLaf = live?.laf ?? appState.demoData.laf;
    final lcpeak = live?.lcpeak ?? appState.demoData.lcpeak;
    final lcpeakCurrent = (live?.lcpeakCurrent != null && (live?.lcpeakCurrent ?? -32000) > 0)
        ? live!.lcpeakCurrent
        : (lcpeak > 0 ? lcpeak : appState.demoData.lcpeakCurrent);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
        child: Wrap(
          spacing: 14,
          runSpacing: 6,
          alignment: WrapAlignment.spaceAround,
          children: [
            _buildStatMetric(
              laeqMode.isNotEmpty ? 'LAeq $laeqMode' : 'LAeq (Total)',
              laeqVal != null ? '${laeqVal.toStringAsFixed(1)} dB' : '---',
              const Color(0xFFDC2626),
              isCalc: laeqMode == '(Calc)',
            ),
            _buildStatMetric(
              'LAF (Live)',
              (liveLaf > 0 && liveLaf > -32000) ? '${liveLaf.toStringAsFixed(1)} dB' : '---',
              Colors.white70,
            ),
            _buildStatMetric(
              lafmaxMode.isNotEmpty ? 'LAFmax $lafmaxMode' : 'LAFmax (Total)',
              lafmaxVal != null ? '${lafmaxVal.toStringAsFixed(1)} dB' : '---',
              Colors.cyanAccent,
              isCalc: lafmaxMode == '(Calc)',
            ),
            _buildStatMetric(
              lafminMode.isNotEmpty ? 'LAFmin $lafminMode' : 'LAFmin (Total)',
              lafminVal != null ? '${lafminVal.toStringAsFixed(1)} dB' : '---',
              Colors.blueAccent,
              isCalc: lafminMode == '(Calc)',
            ),
            _buildStatMetric(
              lcpeakTotalMode.isNotEmpty ? 'LCpeak $lcpeakTotalMode' : 'LCpeak (Total)',
              lcpeakTotalVal != null ? '${lcpeakTotalVal.toStringAsFixed(1)} dB' : '---',
              HbkgColors.amberWarning,
              isCalc: lcpeakTotalMode == '(Calc)',
            ),
            _buildStatMetric(
              'LCpeak,1s',
              (lcpeakCurrent > 0 && lcpeakCurrent > -32000) ? '${lcpeakCurrent.toStringAsFixed(1)} dB' : '---',
              const Color(0xFFF59E0B),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatMetric(String label, String value, Color color, {bool isCalc = false}) {
    return Builder(
      builder: (ctx) => InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: isCalc
            ? () {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    duration: Duration(seconds: 4),
                    content: Text(
                      'Calculated internally by app from streamed live telemetry. Approximate and provided for guidance only; use SLM measurement mode for official/certified readings.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                );
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
                  if (isCalc) ...[
                    const SizedBox(width: 3),
                    const Icon(Icons.info_outline, size: 10, color: HbkgColors.amberWarning),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. CONTROLS CARD (Total & Live Parameter Combinations with Visual Line Swatches)
  // ---------------------------------------------------------------------------
  Widget _buildControlsCard(BuildContext context, AppState appState, bool isDark, bool isMobile) {
    final bool isHardwareMeasuring = (appState.isMeasuring || appState.isResultMeasured || appState.activeSavedMeasurement != null);
    final bool isAppCalcActive = !isHardwareMeasuring && appState.isTimeHistoryLoggingActive && appState.timeHistoryBuffer.isNotEmpty;

    if (isMobile && !_isMobileParametersExpanded) {
      return _buildMobileCollapsedCard(context, appState, isDark, isHardwareMeasuring, isAppCalcActive);
    }

    final totalActiveCount = _selectedTotalSlmChannels.length + _selectedTotalCalcChannels.length + _selectedLiveChannels.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isMobile) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.tune, size: 14, color: HbkgColors.greenLive),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Parameters ($totalActiveCount active)',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(4),
                    onTap: () => setState(() => _isMobileParametersExpanded = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white12 : Colors.black12,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('▲ Collapse', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Divider(height: 1),
              const SizedBox(height: 6),
            ],
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // SECTION A: TOTAL (SLM HARDWARE DSP INTEGRATION)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Total (SLM): ',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: isHardwareMeasuring
                                ? HbkgColors.greenLive.withValues(alpha: 0.15)
                                : Colors.grey.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            isHardwareMeasuring ? 'SLM Live' : 'SLM Idle',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.bold,
                              color: isHardwareMeasuring ? HbkgColors.greenLive : Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_slm_laeq',
                      label: 'LAeq',
                      tooltip: 'Total Cumulative LAeq directly from SLM Hardware DSP (IEC 61672-1 whole measurement average)',
                      isSelected: _selectedTotalSlmChannels.contains('total_slm_laeq'),
                      isEnabled: isHardwareMeasuring,
                      onChanged: (v) => setState(() => v ? _selectedTotalSlmChannels.add('total_slm_laeq') : _selectedTotalSlmChannels.remove('total_slm_laeq')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_slm_lceq',
                      label: 'LCeq',
                      tooltip: 'Total Cumulative LCeq directly from SLM Hardware DSP (C-weighted)',
                      isSelected: _selectedTotalSlmChannels.contains('total_slm_lceq'),
                      isEnabled: isHardwareMeasuring,
                      onChanged: (v) => setState(() => v ? _selectedTotalSlmChannels.add('total_slm_lceq') : _selectedTotalSlmChannels.remove('total_slm_lceq')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_slm_lzeq',
                      label: 'LZeq',
                      tooltip: 'Total Cumulative LZeq directly from SLM Hardware DSP (Flat unweighted)',
                      isSelected: _selectedTotalSlmChannels.contains('total_slm_lzeq'),
                      isEnabled: isHardwareMeasuring,
                      onChanged: (v) => setState(() => v ? _selectedTotalSlmChannels.add('total_slm_lzeq') : _selectedTotalSlmChannels.remove('total_slm_lzeq')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_slm_lafmax',
                      label: 'LAFmax',
                      tooltip: 'Highest Fast RMS level reached during measurement (Hardware Max Hold)',
                      isSelected: _selectedTotalSlmChannels.contains('total_slm_lafmax'),
                      isEnabled: isHardwareMeasuring,
                      onChanged: (v) => setState(() => v ? _selectedTotalSlmChannels.add('total_slm_lafmax') : _selectedTotalSlmChannels.remove('total_slm_lafmax')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_slm_lcfmax',
                      label: 'LCFmax',
                      tooltip: 'Highest C-weighted Fast RMS level reached during measurement (Hardware Max Hold)',
                      isSelected: _selectedTotalSlmChannels.contains('total_slm_lcfmax'),
                      isEnabled: isHardwareMeasuring,
                      onChanged: (v) => setState(() => v ? _selectedTotalSlmChannels.add('total_slm_lcfmax') : _selectedTotalSlmChannels.remove('total_slm_lcfmax')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_slm_lzfmax',
                      label: 'LZFmax',
                      tooltip: 'Highest Z-weighted Fast RMS level reached during measurement (Hardware Max Hold)',
                      isSelected: _selectedTotalSlmChannels.contains('total_slm_lzfmax'),
                      isEnabled: isHardwareMeasuring,
                      onChanged: (v) => setState(() => v ? _selectedTotalSlmChannels.add('total_slm_lzfmax') : _selectedTotalSlmChannels.remove('total_slm_lzfmax')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_slm_lcpeak',
                      label: 'LCpeak',
                      tooltip: 'Cumulative peak sound pressure watermark reached across whole measurement (Hardware Peak Hold)',
                      isSelected: _selectedTotalSlmChannels.contains('total_slm_lcpeak'),
                      isEnabled: isHardwareMeasuring,
                      onChanged: (v) => setState(() => v ? _selectedTotalSlmChannels.add('total_slm_lcpeak') : _selectedTotalSlmChannels.remove('total_slm_lcpeak')),
                    ),
                  ],
                ),

                // SECTION B: TOTAL (CALC INTERNAL LINEAR ENERGY INTEGRATION)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Total (Calc): ',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: isAppCalcActive
                                ? HbkgColors.amberWarning.withValues(alpha: 0.15)
                                : Colors.grey.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            isAppCalcActive ? 'Calc Active' : 'Calc Idle',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.bold,
                              color: isAppCalcActive ? HbkgColors.amberWarning : Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_calc_laeq',
                      label: 'LAeq',
                      tooltip: 'Calculated Cumulative LAeq via true linear energy integration (Workstation/App)',
                      isSelected: _selectedTotalCalcChannels.contains('total_calc_laeq'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedTotalCalcChannels.add('total_calc_laeq') : _selectedTotalCalcChannels.remove('total_calc_laeq')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_calc_lceq',
                      label: 'LCeq',
                      tooltip: 'Calculated Cumulative LCeq via true linear energy integration',
                      isSelected: _selectedTotalCalcChannels.contains('total_calc_lceq'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedTotalCalcChannels.add('total_calc_lceq') : _selectedTotalCalcChannels.remove('total_calc_lceq')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_calc_lzeq',
                      label: 'LZeq',
                      tooltip: 'Calculated Cumulative LZeq via true linear energy integration',
                      isSelected: _selectedTotalCalcChannels.contains('total_calc_lzeq'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedTotalCalcChannels.add('total_calc_lzeq') : _selectedTotalCalcChannels.remove('total_calc_lzeq')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_calc_lafmax',
                      label: 'LAFmax',
                      tooltip: 'Calculated highest Fast RMS level recorded across this app logging session',
                      isSelected: _selectedTotalCalcChannels.contains('total_calc_lafmax'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedTotalCalcChannels.add('total_calc_lafmax') : _selectedTotalCalcChannels.remove('total_calc_lafmax')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_calc_lcfmax',
                      label: 'LCFmax',
                      tooltip: 'Calculated highest C-weighted Fast RMS level recorded across this app logging session',
                      isSelected: _selectedTotalCalcChannels.contains('total_calc_lcfmax'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedTotalCalcChannels.add('total_calc_lcfmax') : _selectedTotalCalcChannels.remove('total_calc_lcfmax')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_calc_lzfmax',
                      label: 'LZFmax',
                      tooltip: 'Calculated highest Z-weighted Fast RMS level recorded across this app logging session',
                      isSelected: _selectedTotalCalcChannels.contains('total_calc_lzfmax'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedTotalCalcChannels.add('total_calc_lzfmax') : _selectedTotalCalcChannels.remove('total_calc_lzfmax')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'total_calc_lcpeak',
                      label: 'LCpeak',
                      tooltip: 'Calculated peak sound pressure watermark recorded across this app logging session',
                      isSelected: _selectedTotalCalcChannels.contains('total_calc_lcpeak'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedTotalCalcChannels.add('total_calc_lcpeak') : _selectedTotalCalcChannels.remove('total_calc_lcpeak')),
                    ),
                  ],
                ),

                // SECTION C: LIVE REAL-TIME PARAMETERS (DYNAMIC CURVES)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    Text('Live: ', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextSecondary(context))),
                    // Fast Detectors
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'live_laf',
                      label: 'LAF',
                      tooltip: 'Fast A-Weighted Level (tau = 125 ms)',
                      isSelected: _selectedLiveChannels.contains('live_laf'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedLiveChannels.add('live_laf') : _selectedLiveChannels.remove('live_laf')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'live_lcf',
                      label: 'LCF',
                      tooltip: 'Fast C-Weighted Level (tau = 125 ms)',
                      isSelected: _selectedLiveChannels.contains('live_lcf'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedLiveChannels.add('live_lcf') : _selectedLiveChannels.remove('live_lcf')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'live_lzf',
                      label: 'LZF',
                      tooltip: 'Fast Z-Weighted Level (tau = 125 ms)',
                      isSelected: _selectedLiveChannels.contains('live_lzf'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedLiveChannels.add('live_lzf') : _selectedLiveChannels.remove('live_lzf')),
                    ),

                    // Slow Detectors
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'live_las',
                      label: 'LAS',
                      tooltip: 'Slow A-Weighted Level (tau = 1000 ms)',
                      isSelected: _selectedLiveChannels.contains('live_las'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedLiveChannels.add('live_las') : _selectedLiveChannels.remove('live_las')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'live_lcs',
                      label: 'LCS',
                      tooltip: 'Slow C-Weighted Level (tau = 1000 ms)',
                      isSelected: _selectedLiveChannels.contains('live_lcs'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedLiveChannels.add('live_lcs') : _selectedLiveChannels.remove('live_lcs')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'live_lzs',
                      label: 'LZS',
                      tooltip: 'Slow Z-Weighted Level (tau = 1000 ms)',
                      isSelected: _selectedLiveChannels.contains('live_lzs'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedLiveChannels.add('live_lzs') : _selectedLiveChannels.remove('live_lzs')),
                    ),

                    // Impulse Detectors
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'live_lai',
                      label: 'LAI',
                      tooltip: 'Impulse A-Weighted Level (tau = 35/1500 ms)',
                      isSelected: _selectedLiveChannels.contains('live_lai'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedLiveChannels.add('live_lai') : _selectedLiveChannels.remove('live_lai')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'live_lci',
                      label: 'LCI',
                      tooltip: 'Impulse C-Weighted Level (tau = 35/1500 ms)',
                      isSelected: _selectedLiveChannels.contains('live_lci'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedLiveChannels.add('live_lci') : _selectedLiveChannels.remove('live_lci')),
                    ),
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'live_lzi',
                      label: 'LZI',
                      tooltip: 'Impulse Z-Weighted Level (tau = 35/1500 ms)',
                      isSelected: _selectedLiveChannels.contains('live_lzi'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedLiveChannels.add('live_lzi') : _selectedLiveChannels.remove('live_lzi')),
                    ),

                    // Live 1-Second Rolling Peak
                    _buildParamChip(
                      context: context,
                      appState: appState,
                      channelId: 'live_lcpeak_1s',
                      label: 'LCpeak,1s',
                      tooltip: '1-Second rolling peak sound pressure (<50µs rise time)',
                      isSelected: _selectedLiveChannels.contains('live_lcpeak_1s'),
                      isEnabled: true,
                      onChanged: (v) => setState(() => v ? _selectedLiveChannels.add('live_lcpeak_1s') : _selectedLiveChannels.remove('live_lcpeak_1s')),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MOBILE COLLAPSED PARAMETER SUMMARY CARD (Saves vertical space on phone screens)
  // ---------------------------------------------------------------------------
  Widget _buildMobileCollapsedCard(BuildContext context, AppState appState, bool isDark, bool isHardwareMeasuring, bool isAppCalcActive) {
    final activeChips = <Widget>[];

    for (final channelId in _selectedTotalSlmChannels) {
      final label = _channelShortLabel(channelId);
      activeChips.add(_buildCollapsedActiveBadge(context, appState, 'SLM: $label', channelId, isDark));
    }
    for (final channelId in _selectedTotalCalcChannels) {
      final label = _channelShortLabel(channelId);
      activeChips.add(_buildCollapsedActiveBadge(context, appState, 'Calc: $label', channelId, isDark));
    }
    for (final channelId in _selectedLiveChannels) {
      final label = _channelShortLabel(channelId);
      activeChips.add(_buildCollapsedActiveBadge(context, appState, 'Live: $label', channelId, isDark));
    }

    final totalActiveCount = _selectedTotalSlmChannels.length + _selectedTotalCalcChannels.length + _selectedLiveChannels.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Action Row: Section Title + Edit Parameters Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.tune, size: 14, color: HbkgColors.greenLive),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Parameters ($totalActiveCount active)',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                // Edit Parameters Button
                InkWell(
                  borderRadius: BorderRadius.circular(5),
                  onTap: () => setState(() => _isMobileParametersExpanded = true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: HbkgColors.greenLive.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: HbkgColors.greenLive.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '▾ Edit ($totalActiveCount)',
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: HbkgColors.greenLive),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Multi-Line Wrapping Active Parameter Badges (Flows to 2+ lines on narrow mobile screens)
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => setState(() => _isMobileParametersExpanded = true),
              child: activeChips.isNotEmpty
                  ? Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: activeChips,
                    )
                  : Text(
                      'No parameters active — tap Edit to select',
                      style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: isDark ? Colors.white54 : Colors.black45),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCollapsedActiveBadge(BuildContext context, AppState appState, String displayLabel, String channelId, bool isDark) {
    final style = appState.getTraceStyle(channelId);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: style.color.withValues(alpha: 0.5), width: 1.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            displayLabel,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
              color: style.color,
            ),
          ),
          const SizedBox(height: 1),
          CustomPaint(
            size: const Size(24, 3),
            painter: _TraceLineSwatchPainter(
              color: style.color,
              thickness: style.thickness,
              style: style.style,
            ),
          ),
        ],
      ),
    );
  }

  String _channelShortLabel(String channelId) {
    switch (channelId.toLowerCase()) {
      case 'total_slm_laeq':
      case 'total_calc_laeq':
      case 'total_laeq':
        return 'LAeq';
      case 'total_slm_lceq':
      case 'total_calc_lceq':
      case 'total_lceq':
        return 'LCeq';
      case 'total_slm_lzeq':
      case 'total_calc_lzeq':
      case 'total_lzeq':
        return 'LZeq';
      case 'total_slm_lafmax':
      case 'total_calc_lafmax':
      case 'total_lafmax':
        return 'LAFmax';
      case 'total_slm_lcfmax':
      case 'total_calc_lcfmax':
      case 'total_lcfmax':
        return 'LCFmax';
      case 'total_slm_lzfmax':
      case 'total_calc_lzfmax':
      case 'total_lzfmax':
        return 'LZFmax';
      case 'total_slm_lcpeak':
      case 'total_calc_lcpeak':
      case 'total_lcpeak':
        return 'LCpeak';
      case 'live_laeq_1s':
        return 'LAeq,1s';
      case 'live_lceq_1s':
        return 'LCeq,1s';
      case 'live_lzeq_1s':
        return 'LZeq,1s';
      case 'live_lcpeak_1s':
        return 'LCpeak,1s';
      case 'live_c_minus_a':
        return 'C-A';
      case 'live_laf':
        return 'LAF';
      case 'live_lcf':
        return 'LCF';
      case 'live_lzf':
        return 'LZF';
      case 'live_las':
        return 'LAS';
      case 'live_lcs':
        return 'LCS';
      case 'live_lzs':
        return 'LZS';
      case 'live_lai':
        return 'LAI';
      case 'live_lci':
        return 'LCI';
      case 'live_lzi':
        return 'LZI';
      default:
        return channelId;
    }
  }

  Widget _buildParamChip({
    required BuildContext context,
    required AppState appState,
    required String channelId,
    required String label,
    required String tooltip,
    required bool isSelected,
    required bool isEnabled,
    required ValueChanged<bool> onChanged,
  }) {
    final style = appState.getTraceStyle(channelId);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 350),
      child: InkWell(
        borderRadius: BorderRadius.circular(5),
        onTap: isEnabled
            ? () => onChanged(!isSelected)
            : () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    duration: const Duration(seconds: 4),
                    content: Text(
                      'Cumulative parameter $label requires an active SLM Measurement run or loaded project file. During App Logging, internal approximation (Calc) is computed.',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                );
              },
        child: Opacity(
          opacity: isEnabled ? 1.0 : 0.45,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: isSelected
                  ? style.color.withValues(alpha: isDark ? 0.20 : 0.12)
                  : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03)),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: isSelected ? style.color.withValues(alpha: 0.7) : Colors.grey.withValues(alpha: 0.2),
                width: isSelected ? 1.2 : 0.8,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: Checkbox(
                        value: isSelected,
                        onChanged: isEnabled ? (v) => onChanged(v ?? false) : null,
                        activeColor: style.color,
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? style.color : (isDark ? Colors.white70 : Colors.black87),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                // Visual Line Style & Color Swatch
                CustomPaint(
                  size: const Size(28, 4),
                  painter: _TraceLineSwatchPainter(
                    color: isSelected ? style.color : style.color.withValues(alpha: 0.35),
                    thickness: style.thickness,
                    style: style.style,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. MAIN TIME HISTORY PLOT CARD (Wrapped in RepaintBoundary for PNG snapshot)
  // ---------------------------------------------------------------------------
  Widget _buildChartCard(BuildContext context, AppState appState, bool isDark, bool isMobile) {
    final buffer = appState.timeHistoryBuffer;
    final bool isHardwareSession = (appState.isMeasuring || appState.isPaused);
    final bool isSessionActive = (appState.timeHistorySessionStart != null &&
        (appState.isTimeHistoryLoggingActive || isHardwareSession));
    final bool isPaused = appState.isTimeHistoryLoggingPaused || appState.isPaused;
    final bool isIdle = !isSessionActive && buffer.isEmpty;

    // Real-time wall clock elapsed seconds since session start
    final double sessionWallClockElapsed = isSessionActive
        ? max(0.0, DateTime.now().difference(appState.timeHistorySessionStart!).inMilliseconds / 1000.0)
        : 0.0;

    // Calculate time window bounds:
    // When logging/measuring is active:
    // - In Show Gap mode: timeline rolls continuously forward with real wall-clock time so the blank gap visibly widens in real time!
    // - In Continuous (gap join) mode: while paused, the timeline freezes at the last logged point.
    double maxElapsed;
    if (isSessionActive) {
      if (appState.timeHistoryPauseMode == HistoryPauseMode.continuous) {
        if (isPaused) {
          // Freeze timeline at last logged point in continuous / gap join mode
          maxElapsed = buffer.isNotEmpty ? buffer.points.last.elapsedSeconds : 0.0;
        } else {
          final elapsed = max(0.0, sessionWallClockElapsed - appState.timeHistoryAccumulatedPauseSeconds);
          maxElapsed = buffer.isNotEmpty ? max(buffer.points.last.elapsedSeconds, elapsed) : elapsed;
        }
      } else {
        // Show Gap mode: roll forward continuously with real wall-clock time
        maxElapsed = buffer.isNotEmpty
            ? max(buffer.points.last.elapsedSeconds, sessionWallClockElapsed)
            : max(10.0, sessionWallClockElapsed);
      }
    } else {
      maxElapsed = buffer.isNotEmpty ? buffer.points.last.elapsedSeconds : 10.0;
    }

    double minElapsed = 0.0;
    double windowSpan = 60.0;

    if (_viewportSpan == HistoryViewportSpan.auto) {
      // Dynamic increment by 1 minute (starts at 60s, goes to 120s, 180s...)
      windowSpan = max(60.0, (maxElapsed / 60.0).ceil() * 60.0);
      minElapsed = 0.0;
    } else if (_viewportSpan == HistoryViewportSpan.full) {
      windowSpan = max(10.0, maxElapsed);
      minElapsed = 0.0;
    } else {
      // Fixed span (1m, 5m, 15m, 30m, 1h)
      windowSpan = _viewportSpan.durationSeconds.toDouble();
      if (maxElapsed > windowSpan) {
        minElapsed = maxElapsed - windowSpan;
      } else {
        minElapsed = 0.0; // Fill proportionally e.g. 15m of 1h fills 1/4
      }
    }

    final double axisMaxX = minElapsed + windowSpan;

    // Stable time interval for bottom titles and vertical grid lines (prevents jitter/wobble)
    final double timeAxisInterval = (windowSpan <= 60.0)
        ? 10.0
        : (windowSpan <= 300.0)
            ? 30.0
            : (windowSpan <= 900.0)
                ? 120.0
                : max(60.0, (windowSpan / 5).roundToDouble());

    // Fixed-time bucket downsampled points (bypasses decimation for spans <= 300s to ensure zero jitter)
    final visiblePoints = buffer.getDownsampledPoints(
      startTimeSeconds: minElapsed,
      endTimeSeconds: axisMaxX,
      maxTargetPoints: 5000,
    );

    // Total Reference Values for Current Window
    final bool isHardwareMeasuringRef = (appState.isMeasuring || appState.isPaused || appState.isResultMeasured || appState.activeSavedMeasurement != null);
    final live = appState.liveData;

    final Map<String, double?> totalSlmValues = {
      'total_slm_laeq': isHardwareMeasuringRef ? (live?.laeq ?? appState.demoData.laeq) : null,
      'total_slm_lceq': isHardwareMeasuringRef ? (live?.lceq ?? appState.demoData.lceq) : null,
      'total_slm_lzeq': isHardwareMeasuringRef ? (live?.lzeq ?? appState.demoData.lzeq) : null,
      'total_slm_lafmax': isHardwareMeasuringRef ? (live?.lafmax ?? appState.demoData.lafmax) : null,
      'total_slm_lcfmax': isHardwareMeasuringRef ? (live?.lcfmax ?? appState.demoData.lcfmax) : null,
      'total_slm_lzfmax': isHardwareMeasuringRef ? (live?.lzfmax ?? appState.demoData.lzfmax) : null,
      'total_slm_lcpeak': isHardwareMeasuringRef ? (live?.lcpeakMeas ?? appState.demoData.lcpeakMeas) : null,
    };

    final Map<String, double?> totalCalcValues = {
      'total_calc_laeq': buffer.calculatedCumulativeLaeq,
      'total_calc_lceq': buffer.calculatedCumulativeLceq,
      'total_calc_lzeq': buffer.calculatedCumulativeLzeq,
      'total_calc_lafmax': buffer.calculatedLafMax,
      'total_calc_lcfmax': buffer.calculatedLcfMax,
      'total_calc_lzfmax': buffer.calculatedLzfMax,
      'total_calc_lcpeak': buffer.calculatedLcpeak,
    };

    // Compute Y-axis bounds based on dB Scale Mode
    double calculatedMinY = _dbScaleMode.minY;
    double calculatedMaxY = _dbScaleMode.maxY;
    bool isClippedAbove = false;
    bool isClippedBelow = false;

    final activeChannels = <String>{
      ..._selectedLiveChannels,
      ..._selectedTotalSlmChannels,
      ..._selectedTotalCalcChannels,
    };
    final bool hasCminusA = _selectedLiveChannels.contains('live_c_minus_a');

    if (_dbScaleMode == HistoryDbScaleMode.autoScale) {
      final double defaultBaseMin = hasCminusA ? 0.0 : 20.0;
      final double defaultBaseMax = 80.0;
      calculatedMinY = defaultBaseMin;
      calculatedMaxY = defaultBaseMax;

      final bounds = buffer.getLevelBoundsInWindow(
        minElapsed,
        axisMaxX,
        activeChannels: activeChannels,
      );

      // Only extend beyond 80 dB if a selected parameter exceeds 80 dB
      if (bounds.max > defaultBaseMax) {
        calculatedMaxY = ((bounds.max + 2.0) / 10.0).ceil() * 10.0;
      }
      // If C-A is selected or values drop below base min, extend downwards in 10 dB increments
      if (bounds.min < defaultBaseMin) {
        calculatedMinY = ((bounds.min - 2.0) / 10.0).floor() * 10.0;
      }
      // Check active total reference lines
      for (final ch in _selectedTotalSlmChannels) {
        final v = totalSlmValues[ch];
        if (v != null && v > 0 && v < 200) {
          if (v > calculatedMaxY) {
            calculatedMaxY = ((v + 2.0) / 10.0).ceil() * 10.0;
          }
          if (v < calculatedMinY) {
            calculatedMinY = ((v - 2.0) / 10.0).floor() * 10.0;
          }
        }
      }
      for (final ch in _selectedTotalCalcChannels) {
        final v = totalCalcValues[ch];
        if (v != null && v > 0 && v < 200) {
          if (v > calculatedMaxY) {
            calculatedMaxY = ((v + 2.0) / 10.0).ceil() * 10.0;
          }
          if (v < calculatedMinY) {
            calculatedMinY = ((v - 2.0) / 10.0).floor() * 10.0;
          }
        }
      }
    } else {
      // Check for clipping in Common and Extended modes
      for (final p in visiblePoints) {
        if (p.laf > calculatedMaxY || p.lcf > calculatedMaxY || p.lcpeak > calculatedMaxY) {
          isClippedAbove = true;
        }
        if (p.laf > 0 && p.laf < calculatedMinY) {
          isClippedBelow = true;
        }
      }
    }

    // Build Series Traces
    final lines = <LineChartBarData>[];

    // 1. Live Dynamic Waveform Traces
    if (_selectedLiveChannels.contains('live_lcpeak_1s')) {
      lines.addAll(_buildConfiguredSeries(appState, 'live_lcpeak_1s', visiblePoints, (p) => p.lcpeak, calculatedMinY, calculatedMaxY));
    }
    if (_selectedLiveChannels.contains('live_c_minus_a')) {
      lines.addAll(_buildConfiguredSeries(
        appState,
        'live_c_minus_a',
        visiblePoints,
        (p) => (p.lcf > 0 && p.laf > 0) ? (p.lcf - p.laf) : -32768.0,
        calculatedMinY,
        calculatedMaxY,
      ));
    }
    // Fast Detectors
    if (_selectedLiveChannels.contains('live_laf')) {
      lines.addAll(_buildConfiguredSeries(appState, 'live_laf', visiblePoints, (p) => p.laf, calculatedMinY, calculatedMaxY));
    }
    if (_selectedLiveChannels.contains('live_lcf')) {
      lines.addAll(_buildConfiguredSeries(appState, 'live_lcf', visiblePoints, (p) => p.lcf, calculatedMinY, calculatedMaxY));
    }
    if (_selectedLiveChannels.contains('live_lzf')) {
      lines.addAll(_buildConfiguredSeries(appState, 'live_lzf', visiblePoints, (p) => p.lzf, calculatedMinY, calculatedMaxY));
    }
    // Slow Detectors
    if (_selectedLiveChannels.contains('live_las')) {
      lines.addAll(_buildConfiguredSeries(appState, 'live_las', visiblePoints, (p) => p.las, calculatedMinY, calculatedMaxY));
    }
    if (_selectedLiveChannels.contains('live_lcs')) {
      lines.addAll(_buildConfiguredSeries(appState, 'live_lcs', visiblePoints, (p) => p.lcs, calculatedMinY, calculatedMaxY));
    }
    if (_selectedLiveChannels.contains('live_lzs')) {
      lines.addAll(_buildConfiguredSeries(appState, 'live_lzs', visiblePoints, (p) => p.lzs, calculatedMinY, calculatedMaxY));
    }
    // Impulse Detectors
    if (_selectedLiveChannels.contains('live_lai')) {
      lines.addAll(_buildConfiguredSeries(appState, 'live_lai', visiblePoints, (p) => p.lai, calculatedMinY, calculatedMaxY));
    }
    if (_selectedLiveChannels.contains('live_lci')) {
      lines.addAll(_buildConfiguredSeries(appState, 'live_lci', visiblePoints, (p) => p.lci, calculatedMinY, calculatedMaxY));
    }
    if (_selectedLiveChannels.contains('live_lzi')) {
      lines.addAll(_buildConfiguredSeries(appState, 'live_lzi', visiblePoints, (p) => p.lzi, calculatedMinY, calculatedMaxY));
    }

    // 2. Total / Cumulative Horizontal Reference Lines
    for (final channelId in _selectedTotalSlmChannels) {
      final val = totalSlmValues[channelId];
      if (val != null && val > 0 && val > -32000) {
        final refStyle = appState.getTraceStyle(channelId);
        lines.add(LineChartBarData(
          spots: [
            FlSpot(minElapsed, val.clamp(calculatedMinY, calculatedMaxY)),
            FlSpot(axisMaxX, val.clamp(calculatedMinY, calculatedMaxY)),
          ],
          isCurved: false,
          color: refStyle.color,
          barWidth: refStyle.thickness.width,
          dotData: const FlDotData(show: false),
          dashArray: refStyle.style.dashArray ?? [6, 4],
        ));
      }
    }

    // Total (Calc Linear Energy Integration) Lines
    for (final channelId in _selectedTotalCalcChannels) {
      final val = totalCalcValues[channelId];
      if (val != null && val > 0 && val > -32000) {
        final refStyle = appState.getTraceStyle(channelId);
        lines.add(LineChartBarData(
          spots: [
            FlSpot(minElapsed, val.clamp(calculatedMinY, calculatedMaxY)),
            FlSpot(axisMaxX, val.clamp(calculatedMinY, calculatedMaxY)),
          ],
          isCurved: false,
          color: refStyle.color,
          barWidth: refStyle.thickness.width,
          dotData: const FlDotData(show: false),
          dashArray: refStyle.style.dashArray ?? [2, 3],
        ));
      }
    }

    // Locate pause breaks for vertical lines
    final pauseBreakPositions = <double>[];
    if (appState.timeHistoryShowPauseBreakLine) {
      for (final p in visiblePoints) {
        if (p.isPauseBreak) {
          pauseBreakPositions.add(p.elapsedSeconds);
        }
      }
      if (isPaused && buffer.isNotEmpty && appState.timeHistoryPauseMode == HistoryPauseMode.showGap) {
        final lastPointElapsed = buffer.points.last.elapsedSeconds;
        if (lastPointElapsed >= minElapsed && lastPointElapsed <= axisMaxX && !pauseBreakPositions.contains(lastPointElapsed)) {
          pauseBreakPositions.add(lastPointElapsed);
        }
      }
    }

    return Card(
      child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Plot Sub-Toolbar: [Span ▾] [Range: Auto | Common | Extended] ... [Save Plot ▾]
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  // Left side: Span Dropdown in left corner, followed by Range toggle buttons
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      // Span Dropdown (Left Corner)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Span: ',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: HbkgColors.adaptiveTextSecondary(context),
                              ),
                            ),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<HistoryViewportSpan>(
                                value: _viewportSpan,
                                isDense: true,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                                items: HistoryViewportSpan.values.map((s) {
                                  return DropdownMenuItem(value: s, child: Text(s.label));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _viewportSpan = val);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Range with 3 toggle buttons: [ Auto | Common | Extended ]
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          Text(
                            'Range: ',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: HbkgColors.adaptiveTextSecondary(context),
                            ),
                          ),
                          SegmentedButton<HistoryDbScaleMode>(
                            showSelectedIcon: false,
                            style: ButtonStyle(
                              visualDensity: VisualDensity.compact,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 6, vertical: 2)),
                            ),
                            segments: const [
                              ButtonSegment(
                                value: HistoryDbScaleMode.autoScale,
                                label: Text('Auto', style: TextStyle(fontSize: 9.5)),
                                tooltip: 'Auto (20-80 dB with smart expansion)',
                              ),
                              ButtonSegment(
                                value: HistoryDbScaleMode.commonScale,
                                label: Text('Common', style: TextStyle(fontSize: 9.5)),
                                tooltip: 'Common (10-90 dB)',
                              ),
                              ButtonSegment(
                                value: HistoryDbScaleMode.extendedScale,
                                label: Text('Extended', style: TextStyle(fontSize: 9.5)),
                                tooltip: 'Extended (0-150 dB)',
                              ),
                            ],
                            selected: {_dbScaleMode},
                            onSelectionChanged: (set) {
                              if (set.isNotEmpty) setState(() => _dbScaleMode = set.first);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Right side: Clipping Indicators & Save Plot Button
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (isClippedAbove)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFFDC2626)),
                          ),
                          child: Text(
                            '▲ CLIP (>${calculatedMaxY.toInt()} dB)',
                            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Color(0xFFEF4444)),
                          ),
                        ),
                      if (isClippedBelow)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFF2563EB)),
                          ),
                          child: Text(
                            '▼ CLIP (<${calculatedMinY.toInt()} dB)',
                            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Color(0xFF3B82F6)),
                          ),
                        ),

                      // Save Plot & Data Dropdown Button
                      PopupMenuButton<String>(
                        tooltip: 'Save Plot & Export Data',
                        icon: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.camera_alt_outlined, size: 14),
                            SizedBox(width: 4),
                            Text('Save Plot', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold)),
                            Icon(Icons.arrow_drop_down, size: 14),
                          ],
                        ),
                        onSelected: (val) async {
                          if (val == 'png') {
                            await _capturePlotImage(context, appState);
                            if (context.mounted) {
                              await _checkPromptClearMarkersAfterSave(context, appState);
                            }
                          } else if (val == 'csv') {
                            await TimeHistoryService.saveSessionCsv(
                              context: context,
                              appState: appState,
                              points: buffer.points,
                              measurementDisplayName: appState.activeMeasurementDisplayName,
                              interval: _timeInterval,
                            );
                            if (context.mounted) {
                              await _checkPromptClearMarkersAfterSave(context, appState);
                            }
                          } else if (val == 'html') {
                            final exportMedia = await _promptHtmlExportOptions(context, appState);
                            if (exportMedia == null) return;
                            if (context.mounted) {
                              await TimeHistoryService.saveSessionHtml(
                                context: context,
                                appState: appState,
                                points: buffer.points,
                                measurementDisplayName: appState.activeMeasurementDisplayName,
                                interval: _timeInterval,
                                exportMediaFiles: exportMedia,
                              );
                              if (context.mounted) {
                                await _checkPromptClearMarkersAfterSave(context, appState);
                              }
                            }
                          } else if (val == 'bundle') {
                            final exportMedia = await _promptHtmlExportOptions(context, appState);
                            if (exportMedia == null) return;
                            final snapshotPoints = buffer.points;
                            final DateTime baseTime = snapshotPoints.isNotEmpty ? snapshotPoints.first.deviceTimestamp : DateTime.now();
                            final sharedBaseName = TimeHistoryService.generateBaseFileName(
                              timestamp: baseTime,
                              measurementDisplayName: appState.activeMeasurementDisplayName,
                            );
                            // 1. Save PNG image
                            if (context.mounted) {
                              await _capturePlotImage(
                                context,
                                appState,
                                isBundle: true,
                                customBaseName: sharedBaseName.replaceAll('_history_log_', '_history_plot_'),
                              );
                            }
                            // 2. Save CSV data
                            if (context.mounted) {
                              await TimeHistoryService.saveSessionCsv(
                                context: context,
                                appState: appState,
                                points: snapshotPoints,
                                measurementDisplayName: appState.activeMeasurementDisplayName,
                                interval: _timeInterval,
                                customBaseName: sharedBaseName,
                                showNotification: false,
                              );
                            }
                            // 3. Save Interactive HTML Report (.history_report.html)
                            if (context.mounted) {
                              await TimeHistoryService.saveSessionHtml(
                                context: context,
                                appState: appState,
                                points: snapshotPoints,
                                measurementDisplayName: appState.activeMeasurementDisplayName,
                                interval: _timeInterval,
                                customBaseName: sharedBaseName,
                                exportMediaFiles: exportMedia,
                                showNotification: false,
                              );
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Saved Complete Bundle (PNG + CSV + HTML) - ${baseTime.hour.toString().padLeft(2, '0')}:${baseTime.minute.toString().padLeft(2, '0')}:${baseTime.second.toString().padLeft(2, '0')}'),
                                  backgroundColor: HbkgColors.greenLive,
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 3),
                                ),
                              );
                              await _checkPromptClearMarkersAfterSave(context, appState);
                            }
                          }
                        },
                        itemBuilder: (ctx) => const [
                          PopupMenuItem(
                            value: 'png',
                            child: Row(
                              children: [
                                Icon(Icons.image_outlined, size: 16),
                                SizedBox(width: 8),
                                Text('Save Plot Image (PNG)', style: TextStyle(fontSize: 11.5)),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'csv',
                            child: Row(
                              children: [
                                Icon(Icons.table_chart_outlined, size: 16),
                                SizedBox(width: 8),
                                Text('Save Log Data (CSV)', style: TextStyle(fontSize: 11.5)),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'html',
                            child: Row(
                              children: [
                                Icon(Icons.web_asset_outlined, size: 16, color: HbkgColors.blueSecondary),
                                SizedBox(width: 8),
                                Text('Save Interactive HTML Report (.history_report.html)', style: TextStyle(fontSize: 11.5)),
                              ],
                            ),
                          ),
                          PopupMenuDivider(),
                          PopupMenuItem(
                            value: 'bundle',
                            child: Row(
                              children: [
                                Icon(Icons.archive_outlined, size: 16, color: HbkgColors.greenLive),
                                SizedBox(width: 8),
                                Text('Save Complete Bundle (PNG + CSV + HTML)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Marker Ribbon (Position: Above Plot)
              if (_markersAbovePlot) ...[
                _buildMarkerRibbon(appState, minElapsed, axisMaxX, isDark),
                const SizedBox(height: 6),
              ],

              // Canvas Plot Area (Always renders LineChart in background so grid & scale remain visible)
              SizedBox(
                height: isMobile ? 260 : 320,
                child: Stack(
                  children: [
                    // Base: LineChart is ALWAYS rendered so grid, scales and axes remain visible
                    Positioned.fill(
                      child: LineChart(
                        LineChartData(
                          minX: minElapsed,
                          maxX: axisMaxX,
                          minY: calculatedMinY,
                          maxY: calculatedMaxY,
                          clipData: const FlClipData.all(),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: true,
                            horizontalInterval: (calculatedMaxY - calculatedMinY) <= 80 ? 10 : 20,
                            verticalInterval: timeAxisInterval,
                            getDrawingHorizontalLine: (v) => FlLine(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1), strokeWidth: 0.8),
                            getDrawingVerticalLine: (v) => FlLine(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0), strokeWidth: 0.8),
                          ),
                          extraLinesData: ExtraLinesData(
                            extraLinesOnTop: true,
                            verticalLines: [
                              for (final pauseX in pauseBreakPositions)
                                VerticalLine(
                                  x: pauseX,
                                  color: Colors.amberAccent.withValues(alpha: 0.8),
                                  strokeWidth: 1.2,
                                  dashArray: [4, 4],
                                  label: VerticalLineLabel(
                                    show: true,
                                    alignment: Alignment.topRight,
                                    style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: Colors.amberAccent),
                                    labelResolver: (_) => '❚❚ PAUSE',
                                  ),
                                ),
                            ],
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 34,
                                interval: (calculatedMaxY - calculatedMinY) <= 80 ? 10 : 20,
                                getTitlesWidget: (val, meta) => Text(
                                  '${val.toInt()}',
                                  style: TextStyle(fontSize: 9, color: HbkgColors.adaptiveTextSecondary(context)),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 22,
                                interval: timeAxisInterval,
                                getTitlesWidget: (val, meta) => Text(
                                  _formatSeconds(val),
                                  style: TextStyle(fontSize: 9, color: HbkgColors.adaptiveTextSecondary(context)),
                                ),
                              ),
                            ),
                          ),
                          borderData: FlBorderData(
                            show: true,
                            border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                          ),
                          lineBarsData: isIdle ? [] : lines,
                          lineTouchData: LineTouchData(
                            enabled: !isIdle,
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipItems: (touchedSpots) {
                                return touchedSpots.map((spot) {
                                  return LineTooltipItem(
                                    '${spot.y.toStringAsFixed(1)} dB (${_formatSeconds(spot.x)})',
                                    const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                                  );
                                }).toList();
                              },
                            ),
                          ),
                        ),
                        duration: Duration.zero,
                      ),
                    ),

                    // Idle floating prompt card overlay
                    if (isIdle)
                      Center(
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 320),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E293B).withValues(alpha: 0.92) : Colors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.history_toggle_off, size: 18, color: isDark ? Colors.white70 : Colors.black54),
                                  const SizedBox(width: 6),
                                  const Flexible(
                                    child: Text(
                                      'Time History Logging Idle',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Click "Start Logging" in the header or below to record profile.',
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 10.5, color: HbkgColors.adaptiveTextSecondary(context)),
                              ),
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: HbkgColors.greenLive,
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: const Icon(Icons.play_arrow, size: 15),
                                label: const Text('Start Logging', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                onPressed: () {
                                  appState.startTimeHistoryLogging();
                                  if (!appState.isConnected && !appState.isDemo) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Logging started. Connect to SLM or activate Demo Mode to stream live acoustic telemetry.'),
                                        duration: Duration(seconds: 3),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Active logging but no trace channels selected
                    if (!isIdle && lines.isEmpty)
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.black54 : Colors.white70,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Select at least one trace weighting parameter (A, C, Z) to display profile trace',
                            style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Marker Ribbon (Position: Below Timeline)
              if (!_markersAbovePlot) ...[
                const SizedBox(height: 6),
                _buildMarkerRibbon(appState, minElapsed, axisMaxX, isDark),
              ],
            ],
          ),
        ),
      );
  }

  List<LineChartBarData> _buildConfiguredSeries(
    AppState appState,
    String channelId,
    List<TimeHistoryPoint> points,
    double Function(TimeHistoryPoint) extractor,
    double minY,
    double maxY,
  ) {
    if (points.isEmpty) return const [];
    final style = appState.getTraceStyle(channelId);
    final bool connectPauseGap = appState.timeHistoryConnectPauseGap;
    final HistoryMissingDataMode missingMode = appState.timeHistoryMissingDataMode;

    final segments = <List<FlSpot>>[];
    List<FlSpot> currentSegment = [];
    double? lastValidVal;

    final bool isDifferential = (channelId == 'live_c_minus_a');

    for (final p in points) {
      if (p.isPauseBreak && !connectPauseGap) {
        if (currentSegment.isNotEmpty) {
          segments.add(currentSegment);
          currentSegment = [];
        }
        lastValidVal = null;
      }

      final rawVal = extractor(p);
      final bool isValid = isDifferential
          ? (rawVal > -300.0 && !rawVal.isNaN && !rawVal.isInfinite)
          : (rawVal > 0.0 && rawVal > -300.0 && !rawVal.isNaN && !rawVal.isInfinite);

      if (isValid) {
        lastValidVal = rawVal;
        currentSegment.add(FlSpot(p.elapsedSeconds, rawVal.clamp(minY, maxY)));
      } else {
        // Handle missing / packet dropout sample
        switch (missingMode) {
          case HistoryMissingDataMode.keepEmpty:
            if (currentSegment.isNotEmpty) {
              segments.add(currentSegment);
              currentSegment = [];
            }
            break;
          case HistoryMissingDataMode.connectLines:
            // Skip spot, keeping currentSegment open to bridge directly to next valid spot
            break;
          case HistoryMissingDataMode.holdPrevious:
            if (lastValidVal != null) {
              currentSegment.add(FlSpot(p.elapsedSeconds, lastValidVal.clamp(minY, maxY)));
            }
            break;
        }
      }
    }

    if (currentSegment.isNotEmpty) {
      segments.add(currentSegment);
    }

    if (segments.isEmpty) return const [];

    final seriesList = <LineChartBarData>[];
    for (final seg in segments) {
      if (seg.isEmpty) continue;
      seriesList.add(LineChartBarData(
        spots: seg,
        isCurved: style.smoothness.isCurved,
        curveSmoothness: style.smoothness.curveSmoothness,
        color: style.color,
        barWidth: style.thickness.width,
        dashArray: style.style.dashArray,
        dotData: FlDotData(
          show: seg.length == 1,
          getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
            radius: style.thickness.width * 1.5,
            color: style.color,
          ),
        ),
      ));
    }
    return seriesList;
  }

  // Visual marker duration ribbons along the timeline with dedicated 4-lane layout (M4 top to M1 bottom)
  // and overlaid field survey annotation point pins on the exact same timeline strip.
  Widget _buildMarkerRibbon(AppState appState, double minX, double maxX, bool isDark) {
    final engine = appState.markerEngine;
    final span = max(1.0, maxX - minX);

    return Container(
      height: 24,
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;

          return Stack(
            children: [
              // 1. Acoustic Event Duration Ribbons (M4 top to M1 bottom)
              for (final marker in engine.markers)
                Builder(
                  builder: (ctx) {
                    final startSec = marker.measurementStartOffsetSeconds ??
                        (appState.timeHistorySessionStart != null
                            ? max(0.0, marker.startTimestamp.difference(appState.timeHistorySessionStart!).inMilliseconds / 1000.0)
                            : (marker.startTimestamp.difference(appState.measurementStartAppTime ?? marker.startTimestamp).inMilliseconds / 1000.0));

                    final double endSec;
                    if (marker.isActive) {
                      endSec = max(startSec + 0.1, appState.currentSessionElapsedSeconds);
                    } else {
                      endSec = marker.measurementEndOffsetSeconds ??
                          (startSec + (marker.duration.inMilliseconds / 1000.0));
                    }

                    if (endSec < minX || startSec > maxX) return const SizedBox.shrink();

                    final clampedStart = max(minX, startSec);
                    final clampedEnd = min(maxX, endSec);
                    final leftPos = ((clampedStart - minX) / span) * w;
                    final ribbonWidth = max(3.0, ((clampedEnd - clampedStart) / span) * w);

                    // Dedicated Lane per Category (M4 top, M3, M2, M1 bottom)
                    final double topPos;
                    switch (marker.category) {
                      case MarkerCategory.exclude:
                        topPos = 1.0;
                        break;
                      case MarkerCategory.m3:
                        topPos = 6.5;
                        break;
                      case MarkerCategory.m2:
                        topPos = 12.0;
                        break;
                      case MarkerCategory.m1:
                        topPos = 17.5;
                        break;
                    }

                    final durText = (endSec - startSec).toStringAsFixed(1);

                    return Positioned(
                      left: leftPos,
                      width: ribbonWidth,
                      top: topPos,
                      height: 4.5,
                      child: Tooltip(
                        message: '${marker.category.shortCode}: ${marker.label.isNotEmpty ? marker.label : marker.category.defaultLabel} (${startSec.toStringAsFixed(1)}s - ${endSec.toStringAsFixed(1)}s, ${durText}s)',
                        child: Container(
                          decoration: BoxDecoration(
                            color: marker.category.color.withValues(alpha: 0.90),
                            borderRadius: BorderRadius.circular(2),
                            border: Border.all(
                              color: isDark ? Colors.black45 : Colors.white70,
                              width: 0.5,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),

              // 2. Field Survey Annotation Point Pins on the Same Timeline Ribbon
              for (final annot in appState.allSessionAnnotations)
                _TimelineAnnotationPin(
                  key: ValueKey(annot.id),
                  annot: annot,
                  annotSec: annot.elapsedSeconds ??
                      ((appState.measurementStartTime ?? appState.timeHistorySessionStart) != null
                          ? max(0.0, annot.deviceTimestamp.difference(appState.measurementStartTime ?? appState.timeHistorySessionStart!).inMilliseconds / 1000.0)
                          : 0.0),
                  minX: minX,
                  maxX: maxX,
                  span: span,
                  ribbonWidth: w,
                  activeStart: appState.measurementStartTime ?? appState.timeHistorySessionStart,
                  appState: appState,
                  onTap: () {
                    final sec = annot.elapsedSeconds ??
                        ((appState.measurementStartTime ?? appState.timeHistorySessionStart) != null
                            ? max(0.0, annot.deviceTimestamp.difference(appState.measurementStartTime ?? appState.timeHistorySessionStart!).inMilliseconds / 1000.0)
                            : 0.0);
                    _showAnnotationPreviewDialog(context, appState, annot, sec);
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  void _showAnnotationPreviewDialog(
    BuildContext context,
    AppState appState,
    AcousticAnnotation annot,
    double annotSec,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            AnnotationVectorIcon(type: annot.type, size: 20, color: annot.type.color),
            const SizedBox(width: 8),
            Text('${annot.type.label} #${annot.index}'),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.timer_outlined, size: 14, color: HbkgColors.blueSecondary),
                  const SizedBox(width: 5),
                  Text(
                    'Timeline Offset: +${annotSec.toStringAsFixed(1)} s',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 14, color: Colors.white38),
                  const SizedBox(width: 5),
                  Text(
                    annot.deviceTimestamp.toLocal().toString().split('.').first,
                    style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(ctx)),
                  ),
                ],
              ),
              if (annot.hasCoordinates) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: HbkgColors.greenLive),
                    const SizedBox(width: 5),
                    Text(
                      annot.gpsFormatted,
                      style: const TextStyle(fontSize: 11, color: HbkgColors.greenLive),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(ctx).brightness == Brightness.dark
                      ? Colors.black26
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.white12),
                ),
                child: SelectableText(
                  annot.text,
                  style: const TextStyle(fontSize: 12.5, height: 1.4),
                ),
              ),

              // Attached Multimedia Preview
              if (annot.type == AnnotationType.photo && annot.mediaFilePath != null && File(annot.mediaFilePath!).existsSync()) ...[
                const SizedBox(height: 10),
                InkWell(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (lightboxCtx) => Dialog(
                        backgroundColor: Colors.black87,
                        insetPadding: const EdgeInsets.all(16),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            InteractiveViewer(
                              child: Image.file(
                                File(annot.mediaFilePath!),
                                fit: BoxFit.contain,
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: IconButton(
                                icon: const Icon(Icons.close, color: Colors.white, size: 24),
                                onPressed: () => Navigator.of(lightboxCtx).pop(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    height: 130,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white24),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(File(annot.mediaFilePath!), fit: BoxFit.cover),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            color: Colors.black87,
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Photo Attachment', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                Text('Tap to expand full screen ↗', style: TextStyle(fontSize: 9.5, color: Colors.white70)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (annot.type == AnnotationType.voice && annot.mediaFilePath != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.volume_up, size: 18, color: Color(0xFFF59E0B)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.basename(annot.mediaFilePath!),
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${annot.formattedDuration.isNotEmpty ? "Duration: ${annot.formattedDuration} • " : ""}${annot.formattedFileSize}',
                              style: TextStyle(fontSize: 9.5, color: HbkgColors.adaptiveTextSecondary(ctx)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (annot.type == AnnotationType.video && annot.mediaFilePath != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B5CF6).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF8B5CF6).withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.videocam, size: 18, color: Color(0xFF8B5CF6)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.basename(annot.mediaFilePath!),
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${annot.formattedDuration.isNotEmpty ? "Duration: ${annot.formattedDuration} • " : ""}${annot.formattedFileSize}',
                              style: TextStyle(fontSize: 9.5, color: HbkgColors.adaptiveTextSecondary(ctx)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: HbkgColors.greenDark),
            icon: const Icon(Icons.edit, size: 14),
            label: const Text('Edit Note'),
            onPressed: () {
              Navigator.of(ctx).pop();
              showEditAnnotationDialog(context, appState, annot);
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. ACOUSTIC EVENT MARKERS SECTION (Large Thumb-Zone Buttons)
  // ---------------------------------------------------------------------------
  Widget _buildMarkersSection(BuildContext context, AppState appState, bool isDark) {
    return const AcousticMarkersCard(compact: false);
  }

  String _formatSeconds(double sec) {
    final s = sec.toInt();
    final m = s ~/ 60;
    final remainingS = s % 60;
    return '${m.toString().padLeft(2, '0')}:${remainingS.toString().padLeft(2, '0')}';
  }
}

// ---------------------------------------------------------------------------
// Draggable Field Survey Annotation Pin on Timeline Ribbon
// ---------------------------------------------------------------------------
class _TimelineAnnotationPin extends StatefulWidget {
  final AcousticAnnotation annot;
  final double annotSec;
  final double minX;
  final double maxX;
  final double span;
  final double ribbonWidth;
  final DateTime? activeStart;
  final AppState appState;
  final void Function() onTap;

  const _TimelineAnnotationPin({
    super.key,
    required this.annot,
    required this.annotSec,
    required this.minX,
    required this.maxX,
    required this.span,
    required this.ribbonWidth,
    required this.activeStart,
    required this.appState,
    required this.onTap,
  });

  @override
  State<_TimelineAnnotationPin> createState() => _TimelineAnnotationPinState();
}

class _TimelineAnnotationPinState extends State<_TimelineAnnotationPin> {
  bool _isDragging = false;
  double? _draggedSec;

  @override
  Widget build(BuildContext context) {
    final currentSec = _draggedSec ?? widget.annotSec;
    if (currentSec < widget.minX || currentSec > widget.maxX) return const SizedBox.shrink();

    final leftPos = ((currentSec - widget.minX) / widget.span) * widget.ribbonWidth;
    final clampedLeft = max(0.0, min(widget.ribbonWidth - 22.0, leftPos - 11.0)).toDouble();

    return Positioned(
      left: clampedLeft,
      top: 1.0,
      width: 22.0,
      height: 22.0,
      child: Tooltip(
        message: '${widget.annot.type.emoji} #${widget.annot.index} ${widget.annot.type.label} (+${currentSec.toStringAsFixed(1)}s):\n${widget.annot.text}\n(Long-press or double-tap to drag & adjust time)',
        child: GestureDetector(
          onTap: widget.onTap,
          onDoubleTap: () {
            setState(() {
              _isDragging = true;
              _draggedSec = currentSec;
            });
            StorageService.showNotification(
              context,
              'Drag mode active for Annotation #${widget.annot.index}. Drag horizontally to correct timestamp.',
              icon: Icons.open_with,
            );
          },
          onLongPressStart: (_) {
            setState(() {
              _isDragging = true;
              _draggedSec = currentSec;
            });
          },
          onHorizontalDragUpdate: (details) {
            if (!_isDragging) return;
            final deltaSec = (details.primaryDelta! / widget.ribbonWidth) * widget.span;
            setState(() {
              _draggedSec = max(widget.minX, min(widget.maxX, (_draggedSec ?? widget.annotSec) + deltaSec)).toDouble();
            });
          },
          onHorizontalDragEnd: (_) async {
            if (_isDragging && _draggedSec != null) {
              final newSec = _draggedSec!;
              DateTime? newTimestamp;
              if (widget.activeStart != null) {
                newTimestamp = widget.activeStart!.add(Duration(milliseconds: (newSec * 1000).toInt()));
              }
              await widget.appState.updateAnnotation(
                id: widget.annot.id,
                elapsedSeconds: newSec,
                deviceTimestamp: newTimestamp,
              );
              if (!mounted) return;
              setState(() => _isDragging = false);
              StorageService.showNotification(
                context,
                'Annotation #${widget.annot.index} moved to +${newSec.toStringAsFixed(1)}s',
                icon: Icons.check,
                color: HbkgColors.greenLive,
              );
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: widget.annot.type.color,
              shape: BoxShape.circle,
              border: Border.all(
                color: _isDragging ? Colors.amberAccent : Colors.white,
                width: _isDragging ? 2.2 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: _isDragging ? Colors.amber.withValues(alpha: 0.8) : Colors.black45,
                  blurRadius: _isDragging ? 6 : 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: AnnotationVectorIcon(
              type: widget.annot.type,
              size: 11.5,
              color: Colors.white,
              isMoving: _isDragging,
            ),
          ),
        ),
      ),
    );
  }
}

/// Miniature custom painter for rendering line style & color indicators directly below parameter checkboxes
class _TraceLineSwatchPainter extends CustomPainter {
  final Color color;
  final TraceThickness thickness;
  final TraceLineStyle style;

  const _TraceLineSwatchPainter({
    required this.color,
    required this.thickness,
    required this.style,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness.width
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final midY = size.height / 2;

    if (style == TraceLineStyle.solid) {
      canvas.drawLine(Offset(0, midY), Offset(size.width, midY), paint);
    } else if (style == TraceLineStyle.dashed) {
      double curX = 0;
      const dashWidth = 5.0;
      const dashSpace = 3.0;
      while (curX < size.width) {
        final endX = min(curX + dashWidth, size.width);
        canvas.drawLine(Offset(curX, midY), Offset(endX, midY), paint);
        curX += dashWidth + dashSpace;
      }
    } else if (style == TraceLineStyle.dotted) {
      double curX = 2.0;
      const dotSpace = 4.5;
      final dotPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      while (curX <= size.width) {
        canvas.drawCircle(Offset(curX, midY), max(1.0, thickness.width / 2.0), dotPaint);
        curX += dotSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TraceLineSwatchPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.thickness != thickness || oldDelegate.style != style;
}
