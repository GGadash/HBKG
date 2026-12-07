import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/acoustic_data.dart';
import '../../core/models/slm_state.dart';
import '../../core/network/webxi_client.dart';
import '../../core/services/video_encoding_service.dart';
import '../../core/utils/storage_service.dart';
import '../../core/utils/file_naming.dart';
import '../../theme/hbkg_style.dart';
import '../common/adjustable_split_view.dart';
import '../common/acoustic_annotations_toolbar.dart';
import '../common/acoustic_markers_card.dart';
import '../common/slm_gps_status_badge.dart';
import '../about/slm_about_data_dialog.dart';
import '../dashboard/widgets/slm_hardware_gps_card.dart';
import 'widgets/slm_device_controls_card.dart';
import 'widgets/mobile_slm_console_view.dart';
import 'widgets/slm_display_control_dialog.dart';
import '../../core/services/slm_display_control_service.dart';
import 'media_recording_dialog.dart';

/// Display upscaling and interpolation algorithms
enum SlmResampleMethod {
  lanczos, // Sharper (Lanczos / Bicubic cubic spline)
  nearestNeighbor, // Nearest Neighbor (Crisp 1:1 integer pixel grid)
  antiAliased, // Anti-Aliased (Smooth Mipmap)
  smooth, // Smooth (Bilinear interpolation)
  auto, // Smart Auto (NN on integer zooms, Lanczos on fractional)
}

class SlmScreenView extends StatefulWidget {
  static void Function(BuildContext)? openScreenshotOptionsCallback;
  static void Function(BuildContext)? openVideoOptionsCallback;

  const SlmScreenView({super.key});

  @override
  State<SlmScreenView> createState() => _SlmScreenViewState();
}

class _SlmScreenViewState extends State<SlmScreenView> {
  final FocusNode _focusNode = FocusNode();
  bool _isScreenInverted = false;

  static const List<double> _invertMatrix = <double>[
    -1.0,  0.0,  0.0, 0.0, 255.0,
     0.0, -1.0,  0.0, 0.0, 255.0,
     0.0,  0.0, -1.0, 0.0, 255.0,
     0.0,  0.0,  0.0, 1.0,   0.0,
  ];

  // Screen resolution scale (Native SLM screen: 240px wide x 320px tall)
  // Sizes: 25%, 50%, 75%, 100%, 150%, 200% (default), 250%, 300%, 350%, 400%
  static const List<double> _zoomLevels = [
    0.25,
    0.50,
    0.75,
    1.00,
    1.50,
    2.00, // Default 200% (index 5)
    2.50,
    3.00,
    3.50,
    4.00,
  ];

  int _zoomIndex = 5; // Default: 200% (2.0x, index 5)
  double get _displayScale => _zoomLevels[_zoomIndex];

  // Resizing / Interpolation method
  // Default at initial load: Smart Auto (NN on integer zooms, Lanczos on fractional)
  SlmResampleMethod _resampleMethod = SlmResampleMethod.auto;
  bool _hasUserExplicitlySetMethod = false;

  bool get _isNative100Percent => (_displayScale - 1.0).abs() < 0.001;

  String get _currentResampleMethodName {
    if (_isNative100Percent) {
      return '1:1 Native Raw (Original Incoming Stream)';
    }
    switch (_resampleMethod) {
      case SlmResampleMethod.lanczos:
        return 'Sharper (Lanczos / Bicubic)';
      case SlmResampleMethod.nearestNeighbor:
        return 'Nearest Neighbor';
      case SlmResampleMethod.antiAliased:
        return 'Anti-Aliased';
      case SlmResampleMethod.smooth:
        return 'Smooth (Bilinear)';
      case SlmResampleMethod.auto:
        return 'Smart Auto';
    }
  }

  String _getResampleShortLabel(SlmResampleMethod method) {
    if (_isNative100Percent) {
      return '1:1 Raw';
    }
    switch (method) {
      case SlmResampleMethod.lanczos:
        return 'Lanczos';
      case SlmResampleMethod.nearestNeighbor:
        return 'NN';
      case SlmResampleMethod.antiAliased:
        return 'Anti-Alias';
      case SlmResampleMethod.smooth:
        return 'Smooth';
      case SlmResampleMethod.auto:
        return 'Auto';
    }
  }

  IconData _getResampleIcon(SlmResampleMethod method) {
    if (_isNative100Percent) {
      return Icons.image_outlined;
    }
    switch (method) {
      case SlmResampleMethod.lanczos:
        return Icons.blur_linear;
      case SlmResampleMethod.nearestNeighbor:
        return Icons.grid_4x4;
      case SlmResampleMethod.antiAliased:
        return Icons.filter_vintage;
      case SlmResampleMethod.smooth:
        return Icons.blur_on;
      case SlmResampleMethod.auto:
        return Icons.auto_awesome;
    }
  }

  FilterQuality get _effectiveFilterQuality {
    // Note: At 100% (1.0x), ALWAYS display the exact original incoming image without any improving measures, filtering or interpolation
    if (_isNative100Percent) {
      return FilterQuality.none;
    }
    switch (_resampleMethod) {
      case SlmResampleMethod.nearestNeighbor:
        return FilterQuality.none;
      case SlmResampleMethod.smooth:
        return FilterQuality.low;
      case SlmResampleMethod.antiAliased:
        return FilterQuality.medium;
      case SlmResampleMethod.lanczos:
        return FilterQuality.high;
      case SlmResampleMethod.auto:
        final isIntegerScale = (_displayScale - _displayScale.round()).abs() < 0.001;
        return isIntegerScale ? FilterQuality.none : FilterQuality.high;
    }
  }

  void _zoomIn() {
    if (_zoomIndex < _zoomLevels.length - 1) {
      setState(() {
        _zoomIndex++;
        if (!_hasUserExplicitlySetMethod) {
          _resampleMethod = SlmResampleMethod.lanczos;
        }
      });
    }
  }

  void _zoomOut() {
    if (_zoomIndex > 0) {
      setState(() {
        _zoomIndex--;
        if (!_hasUserExplicitlySetMethod) {
          _resampleMethod = SlmResampleMethod.lanczos;
        }
      });
    }
  }

  SlmResampleMethod _parseResampleMethod(String name) {
    switch (name) {
      case 'lanczos':
        return SlmResampleMethod.lanczos;
      case 'nearestNeighbor':
        return SlmResampleMethod.nearestNeighbor;
      case 'antiAliased':
        return SlmResampleMethod.antiAliased;
      case 'smooth':
        return SlmResampleMethod.smooth;
      case 'auto':
        return SlmResampleMethod.auto;
      default:
        return SlmResampleMethod.nearestNeighbor;
    }
  }

  void _resetZoom() {
    final appState = context.read<AppState>();
    setState(() {
      final idx = _zoomLevels.indexOf(appState.defaultScreenZoom);
      _zoomIndex = idx != -1 ? idx : 5;
      if (!_hasUserExplicitlySetMethod) {
        _resampleMethod = _parseResampleMethod(appState.defaultResampleMethod);
      }
    });
  }

  void _setZoom(double scale) {
    final idx = _zoomLevels.indexOf(scale);
    if (idx != -1) {
      setState(() {
        _zoomIndex = idx;
        if (!_hasUserExplicitlySetMethod && idx != 5) {
          _resampleMethod = SlmResampleMethod.lanczos;
        }
      });
    }
  }

  // Screenshot capture options
  String _screenshotBitDepth = '24-bit Truecolor (Default)';
  int _screenshotPaletteCount = 256;
  int _screenshotResizeMultiplier = 1;
  String _screenshotInterpolation = 'Nearest Neighbor (Default)';

  // Video recording options & live capture engine
  final GlobalKey _screenRepaintKey = GlobalKey();
  bool _isRecordingVideo = false;
  bool _isEncoding = false;
  int _recordedFrameCount = 0;
  Timer? _videoRecordTimer;
  Directory? _videoRecordTempDir;

  @override
  void initState() {
    super.initState();

    SlmScreenView.openScreenshotOptionsCallback = _showScreenshotOptionsDialog;
    SlmScreenView.openVideoOptionsCallback = _showVideoOptionsDialog;

    final appState = context.read<AppState>();
    final idx = _zoomLevels.indexOf(appState.defaultScreenZoom);
    _zoomIndex = idx != -1 ? idx : 5;

    _resampleMethod = _parseResampleMethod(appState.defaultResampleMethod);

    // Request focus so keyboard arrow keys and hotkeys work immediately
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _videoRecordTimer?.cancel();
    _videoRecordTimer = null;
    try {
      _videoRecordTempDir?.deleteSync(recursive: true);
    } catch (_) {}
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < AppConstants.mobileBreakpoint;
    if (isMobile) {
      return const Scaffold(
        body: MobileSlmConsoleView(),
      );
    }

    final appState = context.watch<AppState>();

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          _handleHardwareKeyboard(event, appState);
        }
      },
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => _focusNode.requestFocus(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AdjustableSplitView(
                      initialRatio: 0.58,
                      minRatio: 0.35,
                      maxRatio: 0.80,
                      firstChild: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildDisplayContainer(context, appState),
                          const SizedBox(height: 12),
                          const SlmHardwareGpsCard(isCompact: false),
                        ],
                      ),
                      secondChild: const Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SlmDeviceControlsCard(compact: false),
                          SizedBox(height: 12),
                          AcousticMarkersCard(compact: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildMediaCapturePanel(context, appState),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _handleHardwareKeyboard(KeyDownEvent event, AppState appState) {
    final key = event.logicalKey;
    final isControl = HardwareKeyboard.instance.isControlPressed;
    if (isControl) {
      if (key == LogicalKeyboardKey.equal || key == LogicalKeyboardKey.numpadAdd) {
        _zoomIn();
        return;
      } else if (key == LogicalKeyboardKey.minus || key == LogicalKeyboardKey.numpadSubtract) {
        _zoomOut();
        return;
      } else if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
        _resetZoom();
        return;
      }
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      appState.sendSlmKey('Up');
    } else if (key == LogicalKeyboardKey.arrowDown) {
      appState.sendSlmKey('Down');
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      appState.sendSlmKey('Left');
    } else if (key == LogicalKeyboardKey.arrowRight) {
      appState.sendSlmKey('Right');
    } else if (key == LogicalKeyboardKey.enter) {
      appState.sendSlmKey('Menu');
    } else if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.keyR) {
      appState.startPauseMeasurement();
    } else if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyS) {
      appState.stopMeasurement();
    }
  }

  Widget _buildDisplayContainer(BuildContext context, AppState appState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bezelBg = isDark ? HbkgColors.slmBezel : const Color(0xFFF1F5F9);
    final bezelBorder = isDark ? Colors.white12 : const Color(0xFFCBD5E1);
    final textPrimary = isDark ? Colors.white70 : const Color(0xFF1E293B);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bezelBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bezelBorder),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black45 : Colors.black12,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bezel Header: Unified Single-Row Toolbar Above SLM Display
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              // Left: Instrument Info Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      appState.isConnected ? Icons.sensors : (appState.isDemo ? Icons.science_outlined : Icons.sensors_off),
                      size: 14,
                      color: appState.isConnected ? HbkgColors.greenLive : (appState.isDemo ? const Color(0xFFEA580C) : Colors.grey),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      appState.isConnected
                          ? '${appState.deviceInfo.model} (${appState.deviceInfo.serialNumber})'
                          : (appState.isDemo ? 'DEMO SIMULATOR (VIRTUAL TWIN)' : AppConstants.defaultInstrumentLabel),
                      style: TextStyle(
                        color: appState.isDemo ? const Color(0xFFEA580C) : textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),

              if (appState.activeMeasurementDisplayName.isNotEmpty)
                Container(
                  constraints: const BoxConstraints(maxWidth: 450),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: HbkgColors.blueSecondary.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.analytics_outlined, size: 12, color: HbkgColors.blueSecondary),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          appState.activeMeasurementDisplayName,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (appState.activeMeasurementFileName.isNotEmpty &&
                          !appState.activeMeasurementFileName.startsWith('---')) ...[
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '(${appState.activeMeasurementFileName})',
                            style: TextStyle(fontSize: 10, color: isDark ? Colors.white70 : const Color(0xFF64748B)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

              // Right: Zoom & Control Toolbar Group
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  // Unified Zoom Control Pill: [ − | 200% ▾ | + ]
                  Container(
                    height: 28,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E242F) : Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Minus button
                        Tooltip(
                          message: _zoomIndex > 0
                              ? 'Zoom Out to ${(_zoomLevels[_zoomIndex - 1] * 100).round()}%'
                              : 'Minimum Zoom (25%)',
                          child: InkWell(
                            onTap: _zoomIndex > 0 ? _zoomOut : null,
                            borderRadius: const BorderRadius.horizontal(left: Radius.circular(5)),
                            child: Container(
                              width: 26,
                              alignment: Alignment.center,
                              child: Text(
                                '−',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  height: 1.0,
                                  color: _zoomIndex > 0
                                      ? (isDark ? Colors.white : const Color(0xFF0F172A))
                                      : (isDark ? Colors.white24 : const Color(0xFF94A3B8)),
                                ),
                              ),
                            ),
                          ),
                        ),
                        VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                        ),

                        // Preset Dropdown (compact width, perfectly sized for percentage text)
                        PopupMenuButton<double>(
                          tooltip: 'Select Display Size (Default: 200%)',
                          color: isDark ? const Color(0xFF24272D) : Colors.white,
                          initialValue: _displayScale,
                          onSelected: _setZoom,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${(_displayScale * 100).round()}%',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.bold,
                                    color: _zoomIndex == 5
                                        ? Colors.tealAccent
                                        : (isDark ? Colors.white : const Color(0xFF0F172A)),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.arrow_drop_down,
                                  size: 14,
                                  color: isDark ? Colors.white60 : const Color(0xFF475569),
                                ),
                              ],
                            ),
                          ),
                          itemBuilder: (context) => _zoomLevels.map((scale) {
                            final pct = (scale * 100).round();
                            final w = (240 * scale).round();
                            final h = (320 * scale).round();
                            final isDefault = (scale == 2.0);
                            final isCurrent = (scale == _displayScale);
                            return PopupMenuItem<double>(
                              value: scale,
                              height: 30,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '$pct%  ($w×$h px)${isDefault ? ' [Default]' : ''}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                                      color: isCurrent
                                          ? Colors.teal
                                          : (isDark
                                              ? (isDefault ? Colors.white : Colors.white70)
                                              : (isDefault ? Colors.black : const Color(0xFF334155))),
                                    ),
                                  ),
                                  if (isCurrent)
                                    const Icon(Icons.check, size: 14, color: Colors.teal),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                        VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                        ),

                        // Plus button
                        Tooltip(
                          message: _zoomIndex < _zoomLevels.length - 1
                              ? 'Zoom In to ${(_zoomLevels[_zoomIndex + 1] * 100).round()}%'
                              : 'Maximum Zoom (400%)',
                          child: InkWell(
                            onTap: _zoomIndex < _zoomLevels.length - 1 ? _zoomIn : null,
                            borderRadius: const BorderRadius.horizontal(right: Radius.circular(5)),
                            child: Container(
                              width: 26,
                              alignment: Alignment.center,
                              child: Text(
                                '+',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  height: 1.0,
                                  color: _zoomIndex < _zoomLevels.length - 1
                                      ? (isDark ? Colors.white : const Color(0xFF0F172A))
                                      : (isDark ? Colors.white24 : const Color(0xFF94A3B8)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Resample Method button
                  PopupMenuButton<SlmResampleMethod>(
                    tooltip: _isNative100Percent
                        ? 'At 100%, original incoming image is displayed unscaled (1:1 Raw). Click to configure zoom method.'
                        : 'Scaling Method: $_currentResampleMethodName (Click to change)',
                    color: isDark ? const Color(0xFF24272D) : Colors.white,
                    initialValue: _resampleMethod,
                    onSelected: (method) {
                      setState(() {
                        _resampleMethod = method;
                        _hasUserExplicitlySetMethod = true;
                      });
                    },
                    child: Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E242F) : Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: _isNative100Percent
                              ? Colors.green
                              : (_resampleMethod == SlmResampleMethod.lanczos
                                  ? Colors.teal
                                  : (isDark ? Colors.white24 : const Color(0xFFCBD5E1))),
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getResampleIcon(_resampleMethod),
                            size: 13,
                            color: _isNative100Percent ? Colors.green : Colors.teal,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _getResampleShortLabel(_resampleMethod),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: _isNative100Percent ? Colors.green : (isDark ? Colors.white70 : const Color(0xFF334155)),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(Icons.arrow_drop_down, size: 12, color: isDark ? Colors.white38 : Colors.black38),
                        ],
                      ),
                    ),
                    itemBuilder: (context) => [
                      if (_isNative100Percent)
                        const PopupMenuItem<SlmResampleMethod>(
                          enabled: false,
                          height: 28,
                          child: Text(
                            '\u2022 100% Mode: Displays raw incoming image directly.\n\u2022 Below settings apply when zooming (+ / -):',
                            style: TextStyle(fontSize: 10, color: Colors.tealAccent, fontStyle: FontStyle.italic),
                          ),
                        ),
                      _buildResampleMenuItem(
                        SlmResampleMethod.lanczos,
                        'Sharper (Lanczos / Bicubic)',
                        'Edge-preserving cubic kernel (sharp upscale default)',
                        Icons.blur_linear,
                      ),
                      _buildResampleMenuItem(
                        SlmResampleMethod.nearestNeighbor,
                        'Nearest Neighbor',
                        'Razor-sharp 1:1 pixel grid (default for 200% LCD)',
                        Icons.grid_4x4,
                      ),
                      _buildResampleMenuItem(
                        SlmResampleMethod.antiAliased,
                        'Anti-Aliased',
                        'Smooth anti-aliased reconstruction with mipmaps',
                        Icons.filter_vintage,
                      ),
                      _buildResampleMenuItem(
                        SlmResampleMethod.smooth,
                        'Smooth (Bilinear)',
                        'Soft linear interpolation',
                        Icons.blur_on,
                      ),
                      _buildResampleMenuItem(
                        SlmResampleMethod.auto,
                        'Smart Auto',
                        'NN on 200% / integers, Lanczos on fractional',
                        Icons.auto_awesome,
                      ),
                    ],
                  ),

                  // Reset 200% button
                  if (_zoomIndex != 5)
                    Container(
                      height: 28,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.teal.withValues(alpha: 0.15) : Colors.teal.shade50,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.teal.withValues(alpha: 0.4), width: 1.0),
                      ),
                      child: TextButton(
                        onPressed: _resetZoom,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Reset 200%', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Colors.tealAccent)),
                      ),
                    ),

                  // Hardware Actions Toolbar
                  if (appState.isConnected || appState.isDemo) ...[
                    // 1. Independent Screen On Button (Physical SLM Display wake only, no Locate LED ring)
                    Container(
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.35), width: 1.0),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.wb_sunny_outlined, size: 20, color: Colors.amberAccent),
                        tooltip: 'Screen On: Turn on SLM Display',
                        constraints: const BoxConstraints.tightFor(width: 38, height: 32),
                        padding: EdgeInsets.zero,
                        onPressed: () => _handlePhysicalScreenOn(context, appState),
                      ),
                    ),
                    // 2. Independent Screen Off Button (Physical SLM Display sleep, no measurement interruption)
                    Container(
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        color: Colors.indigoAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.indigoAccent.withValues(alpha: 0.35), width: 1.0),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.nights_stay_outlined, size: 20, color: Colors.indigoAccent),
                        tooltip: 'Screen Off: Turn off SLM Display',
                        constraints: const BoxConstraints.tightFor(width: 38, height: 32),
                        padding: EdgeInsets.zero,
                        onPressed: () => _handlePhysicalScreenOff(context, appState),
                      ),
                    ),
                    // 3. Wake / Find / Identify Button (Find SLM - Flashes Front LED Ring)
                    Container(
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.4), width: 1.0),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.flash_on, size: 20, color: Colors.amberAccent),
                        tooltip: 'Wake Screen & Identify Front LED',
                        constraints: const BoxConstraints.tightFor(width: 38, height: 32),
                        padding: EdgeInsets.zero,
                        onPressed: (appState.isConnected || appState.isDemo)
                            ? () async {
                                final ok = await appState.identifyDevice();
                                if (context.mounted) {
                                  _showToast(context, ok ? 'SLM: Device Identified (LED flashing)' : 'SLM: Wake/Identify command sent');
                                }
                              }
                            : null,
                      ),
                    ),
                    // Check Screen Status Diagnostic Button
                    Container(
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        color: HbkgColors.blueSecondary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: HbkgColors.blueSecondary.withValues(alpha: 0.3), width: 1.0),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.troubleshoot, size: 20, color: HbkgColors.blueSecondary),
                        tooltip: 'Check Screen Status & Refresh Diagnostics',
                        constraints: const BoxConstraints.tightFor(width: 38, height: 32),
                        padding: EdgeInsets.zero,
                        onPressed: () => _showScreenDiagnosticDialog(context, appState),
                      ),
                    ),
                    // Refresh Screen Frame Button
                    Container(
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white24, width: 1.0),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.refresh, size: 20, color: Colors.white),
                        tooltip: 'Refresh Screen Frame',
                        constraints: const BoxConstraints.tightFor(width: 38, height: 32),
                        padding: EdgeInsets.zero,
                        onPressed: () async {
                          await appState.webXiClient.fetchDisplayImage();
                        },
                      ),
                    ),
                    // Display Invert Button
                    Container(
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        color: _isScreenInverted
                            ? Colors.cyan.withValues(alpha: 0.18)
                            : Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: _isScreenInverted ? Colors.cyanAccent.withValues(alpha: 0.5) : Colors.white24,
                          width: 1.0,
                        ),
                      ),
                      child: IconButton(
                        icon: Icon(
                          _isScreenInverted ? Icons.invert_colors : Icons.invert_colors_off,
                          size: 20,
                          color: _isScreenInverted ? Colors.cyanAccent : Colors.white70,
                        ),
                        tooltip: _isScreenInverted ? 'Normal Display (Invert On)' : 'Invert Display Colours',
                        constraints: const BoxConstraints.tightFor(width: 38, height: 32),
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          setState(() => _isScreenInverted = !_isScreenInverted);
                        },
                      ),
                    ),
                    // SLM About Data Button (Enlarged)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      decoration: BoxDecoration(
                        color: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: HbkgColors.blueSecondary.withValues(alpha: 0.4), width: 1.2),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.info_outline, size: 24, color: HbkgColors.blueSecondary),
                        tooltip: 'SLM About Data & Hardware Info',
                        constraints: const BoxConstraints.tightFor(width: 44, height: 36),
                        padding: EdgeInsets.zero,
                        onPressed: () => SlmAboutDataDialog.show(context),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const SlmGpsStatusBadge(compact: true),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Physical Screen Stream or Virtual LCD centered at requested pixel scale
          Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                width: 240 * _displayScale,
                height: 320 * _displayScale,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: appState.isScreenSleeping
                        ? Colors.amber.shade700
                        : (!appState.isConnected && !appState.isDemo ? Colors.redAccent.shade700 : Colors.white24),
                    width: 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black87,
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: RepaintBoundary(
                    key: _screenRepaintKey,
                    child: Stack(
                      alignment: Alignment.center,
                    children: [
                      // Layer 1: Screen Image (with reduced opacity if sleeping or disconnected)
                      Positioned.fill(
                        child: ColorFiltered(
                          colorFilter: _isScreenInverted
                              ? const ColorFilter.matrix(_invertMatrix)
                              : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                          child: Opacity(
                            opacity: appState.isScreenSleeping
                                ? 0.55
                                : (!appState.isConnected && !appState.isDemo ? 0.35 : 1.0),
                            child: appState.latestDisplayFrame != null
                                ? Image.memory(
                                    appState.latestDisplayFrame!,
                                    width: 240 * _displayScale,
                                    height: 320 * _displayScale,
                                    fit: BoxFit.contain,
                                    gaplessPlayback: true,
                                    filterQuality: _effectiveFilterQuality,
                                    isAntiAlias: !_isNative100Percent && (_effectiveFilterQuality != FilterQuality.none),
                                  )
                                : SizedBox(
                                    width: 240 * _displayScale,
                                    height: 320 * _displayScale,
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
                                BoxShadow(color: Colors.black87, blurRadius: 10, offset: Offset(0, 3)),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.bedtime_outlined, color: Colors.amber, size: 15),
                                    SizedBox(width: 6),
                                    Text(
                                      'Display Sleeping (LEDs Off)',
                                      style: TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                const Text(
                                  'Acoustic DSP is live. Frame is paused.',
                                  style: TextStyle(color: Colors.white70, fontSize: 9.5),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 6),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: HbkgColors.greenLive,
                                    foregroundColor: Colors.black,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                                    minimumSize: const Size(0, 24),
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: const Icon(Icons.wb_sunny, size: 12, color: Colors.black),
                                  label: const Text('Wake Screen', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                  onPressed: () async {
                                    await appState.wakeSlmScreen();
                                    if (context.mounted) _showToast(context, 'Wake command sent to SLM display');
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Layer 3: Disconnected / Broken Connection Overlay
                      if (!appState.isConnected && !appState.isDemo && appState.latestDisplayFrame != null)
                        Positioned(
                          top: 14,
                          left: 10,
                          right: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.90),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.redAccent, width: 1.5),
                              boxShadow: const [
                                BoxShadow(color: Colors.black87, blurRadius: 10, offset: Offset(0, 3)),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.link_off, color: Colors.redAccent, size: 15),
                                    SizedBox(width: 6),
                                    Text(
                                      'SLM Disconnected / Offline',
                                      style: TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                const Text(
                                  'Showing last received screen',
                                  style: TextStyle(color: Colors.white60, fontSize: 9.5),
                                ),
                                const SizedBox(height: 6),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.redAccent.shade700,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    minimumSize: const Size(0, 24),
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: const Icon(Icons.refresh, size: 12),
                                  label: const Text('Check / Connect', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                  onPressed: () async {
                                    final ok = await appState.reconnectToLastSlm();
                                    if (context.mounted) {
                                      _showToast(context, ok ? 'Reconnected to SLM!' : 'Connection check failed: verify instrument IP / Wi-Fi');
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handlePhysicalScreenOn(BuildContext context, AppState appState) async {
    final res = await appState.requestPhysicalScreenOn();
    if (context.mounted) {
      if (appState.isDemo) {
        _showToast(context, res.message);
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
    if (context.mounted) {
      if (appState.isDemo) {
        _showToast(context, res.message);
      } else {
        await SlmDisplayControlDialog.show(
          context,
          action: DisplayAction.screenOff,
          initialResult: res,
        );
      }
    }
  }

  void _showScreenDiagnosticDialog(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return FutureBuilder<SlmScreenDiagnosticResult>(
            future: appState.checkSlmScreenStatus(),
            builder: (ctx, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const AlertDialog(
                  title: Row(
                    children: [
                      Icon(Icons.troubleshoot, color: HbkgColors.blueSecondary),
                      SizedBox(width: 8),
                      Text('Diagnosing SLM Screen...'),
                    ],
                  ),
                  content: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text(
                          'Querying Web-XI display properties & sampling frame rate...',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final diag = snapshot.data ??
                  SlmScreenDiagnosticResult(
                    isAvailable: false,
                    isSleeping: false,
                    fps: 0,
                    message: 'Diagnostic check could not be completed.',
                    timestamp: DateTime.now(),
                  );

              final isSleeping = diag.isSleeping;
              final isAwake = diag.isAwakeAndActive;

              return AlertDialog(
                title: Row(
                  children: [
                    Icon(
                      isSleeping
                          ? Icons.bedtime
                          : (isAwake ? Icons.check_circle : Icons.warning_amber),
                      color: isSleeping
                          ? Colors.amber
                          : (isAwake ? HbkgColors.greenLive : Colors.redAccent),
                    ),
                    const SizedBox(width: 8),
                    const Text('SLM Screen Diagnostic', style: TextStyle(fontSize: 16)),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSleeping
                            ? Colors.amber.withValues(alpha: 0.15)
                            : (isAwake
                                ? HbkgColors.greenLive.withValues(alpha: 0.15)
                                : Colors.redAccent.withValues(alpha: 0.15)),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSleeping
                              ? Colors.amber
                              : (isAwake ? HbkgColors.greenLive : Colors.redAccent),
                          width: 1.2,
                        ),
                      ),
                      child: Text(
                        diag.message,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '\u2022 Display Streaming: ${diag.isAvailable ? "Enabled (NetworkWebserverDisplay = 1)" : "Disabled"}\n'
                      '\u2022 Display Power State: ${isSleeping ? "Sleeping / Standby (LEDs Off)" : "Awake & Live"}\n'
                      '\u2022 Screen Frame Freshness: ${isSleeping ? "Static Buffer (0 FPS)" : "~${diag.fps.toStringAsFixed(1)} FPS Active"}\n'
                      '\u2022 Timestamp: ${diag.timestamp.toLocal().toString().split(".")[0]}',
                      style: const TextStyle(fontSize: 11, height: 1.5, color: HbkgColors.textSecondary, fontFamily: 'monospace'),
                    ),
                  ],
                ),
                actions: [
                  if (isSleeping)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: HbkgColors.greenLive,
                        foregroundColor: Colors.black,
                      ),
                      icon: const Icon(Icons.wb_sunny, size: 14, color: Colors.black),
                      label: const Text('Wake Screen Now'),
                      onPressed: () async {
                        await appState.wakeSlmScreen();
                        if (context.mounted) {
                          Navigator.of(dialogCtx).pop();
                          _showToast(context, 'Display wake command sent to SLM');
                        }
                      },
                    ),
                  TextButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    child: const Text('Close'),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  PopupMenuItem<SlmResampleMethod> _buildResampleMenuItem(
    SlmResampleMethod method,
    String title,
    String subtitle,
    IconData icon,
  ) {
    final isCurrent = (_resampleMethod == method);
    return PopupMenuItem<SlmResampleMethod>(
      value: method,
      child: Row(
        children: [
          Icon(icon, size: 16, color: isCurrent ? Colors.tealAccent : Colors.white70),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                    color: isCurrent ? Colors.tealAccent : Colors.white,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 10, color: Colors.white54),
                ),
              ],
            ),
          ),
          if (isCurrent) ...[
            const SizedBox(width: 8),
            const Icon(Icons.check, size: 14, color: Colors.tealAccent),
          ],
        ],
      ),
    );
  }

  /// High-Contrast Virtual LCD/OLED Screen for Demo simulation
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
              'Acoustic DSP running in low-power sleep mode.\nClick "Screen On" above to illuminate display.',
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
              const Text(
                'Connecting to http://192.168.137.178/display/tmp/screenDump.png...',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10.5, color: HbkgColors.textSecondary),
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
                        _showToast(context, ok ? 'Connected to SLM!' : 'Connection check failed. Verify IP and network.');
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
                    label: const Text('Demo Mode', style: TextStyle(fontSize: 11)),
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

  Widget _buildSubReadout(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        Text(
          value.contains('dB') ? value : '$value dB',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  /// Media Capture & Recording Studio (Big prominent buttons + compact Options dialogs)
  Widget _buildMediaCapturePanel(BuildContext context, AppState appState) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.video_camera_back_outlined, color: primaryColor, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Display Capture & Recording Studio',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Capture PNG snapshots directly from the SLM display or record H.264/MP4 video with audio multiplexing.',
              style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
            ),
            const SizedBox(height: 14),

            LayoutBuilder(
              builder: (ctx, constraints) {
                final isWide = constraints.maxWidth > 700;
                final leftColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: const Color(0xFF0F172A),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                            icon: const Icon(Icons.camera_alt, size: 18, color: Color(0xFF0F172A)),
                            label: const Text(
                              'Save Screenshot (PNG)',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                            ),
                            onPressed: () => _captureScreenshotPng(context, appState),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                          ),
                          icon: const Icon(Icons.tune, size: 16),
                          label: const Text('Options', style: TextStyle(fontSize: 12)),
                          onPressed: () => _showScreenshotOptionsDialog(context),
                        ),
                        const SizedBox(width: 8),
                        AcousticAnnotationsToolbar(appState: appState, isCompact: true),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.black26 : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                      ),
                      child: Text(
                        '$_screenshotBitDepth • ${_screenshotResizeMultiplier}x (${240 * _screenshotResizeMultiplier}×${320 * _screenshotResizeMultiplier} px) • $_screenshotInterpolation',
                        style: TextStyle(fontSize: 10.5, color: HbkgColors.adaptiveTextSecondary(context), fontFamily: 'monospace'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                );

                final rightColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: _isRecordingVideo
                                  ? Colors.redAccent.shade700
                                  : (_isEncoding ? Colors.blueGrey : primaryColor),
                              foregroundColor: _isRecordingVideo || _isEncoding ? Colors.white : const Color(0xFF0F172A),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                            icon: _isEncoding
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : Icon(
                                    _isRecordingVideo ? Icons.stop_circle : Icons.videocam,
                                    size: 18,
                                    color: _isRecordingVideo ? Colors.white : const Color(0xFF0F172A),
                                  ),
                            label: Text(
                              _isRecordingVideo
                                  ? 'Stop Recording & Save (${appState.defaultVideoContainer}) ($_recordedFrameCount frames)'
                                  : (_isEncoding ? 'Encoding ${appState.defaultVideoContainer} Video...' : 'Record Video (${appState.defaultVideoContainer})'),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: _isRecordingVideo || _isEncoding ? Colors.white : const Color(0xFF0F172A),
                              ),
                            ),
                            onPressed: _isEncoding
                                ? null
                                : () async {
                                    if (_isRecordingVideo) {
                                      await _stopVideoRecording(appState);
                                    } else {
                                      await checkAndShowAudioAdvisory(context);
                                      if (mounted) {
                                        await _startVideoRecording(appState);
                                      }
                                    }
                                  },
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                          ),
                          icon: const Icon(Icons.tune, size: 16),
                          label: const Text('Options', style: TextStyle(fontSize: 12)),
                          onPressed: () => showMediaRecordingSettingsDialog(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.black26 : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                      ),
                      child: Text(
                        '${appState.defaultVideoContainer} • ${appState.defaultVideoFps.split(" ")[0]} FPS • ${appState.defaultVideoProfile} • ${appState.defaultVideoRateControl} ${appState.defaultVideoRateControl == "CRF" ? appState.defaultCrfQuality.toInt() : appState.defaultCqQuality.toInt()} • Audio: ${appState.defaultAudioCodec == "None" ? "No Audio / Mute" : appState.defaultAudioCodec}',
                        style: TextStyle(fontSize: 10.5, color: HbkgColors.adaptiveTextSecondary(context), fontFamily: 'monospace'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: leftColumn),
                      const SizedBox(width: 16),
                      Expanded(child: rightColumn),
                    ],
                  );
                } else {
                  return Column(
                    children: [
                      leftColumn,
                      const SizedBox(height: 12),
                      rightColumn,
                    ],
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showScreenshotOptionsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final is8Bit = _screenshotBitDepth.contains('8-bit');

            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.tune, color: HbkgColors.blueSecondary),
                  SizedBox(width: 8),
                  Text('Screenshot Export Options', style: TextStyle(fontSize: 16)),
                ],
              ),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Configure color bit-depth, indexed palette counts, resize scaling, and pixel interpolation algorithms.',
                        style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                      ),
                      const Divider(height: 20),

                      // 1. Bit-Depth Mode
                      const Text('Color Mode & Bit-Depth:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _screenshotBitDepth,
                        decoration: const InputDecoration(
                          labelText: 'Color Format',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: '24-bit Truecolor (Default)',
                            child: Text('24-bit Truecolor (RGB888 - Full Color Fidelity)'),
                          ),
                          DropdownMenuItem(
                            value: '8-bit Indexed Palette',
                            child: Text('8-bit Indexed Palette (Optimized Compact File)'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => _screenshotBitDepth = v);
                            setState(() => _screenshotBitDepth = v);
                          }
                        },
                      ),
                      const SizedBox(height: 12),

                      // 2. Palette Count (only when 8-bit)
                      if (is8Bit) ...[
                        const Text('Color Palette Reduction:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<int>(
                          initialValue: _screenshotPaletteCount,
                          decoration: const InputDecoration(
                            labelText: 'Palette Size',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 256, child: Text('256 Colors (Standard Web/Retro Palette)')),
                            DropdownMenuItem(value: 128, child: Text('128 Colors (High Compression)')),
                            DropdownMenuItem(value: 64, child: Text('64 Colors (Small File Size)')),
                            DropdownMenuItem(value: 32, child: Text('32 Colors (Extreme Reduction)')),
                            DropdownMenuItem(value: 16, child: Text('16 Colors (4-bit Legacy Spectrum)')),
                            DropdownMenuItem(value: 8, child: Text('8 Colors (Primary Colors Only)')),
                            DropdownMenuItem(value: 4, child: Text('4 Colors (Monochrome/Quad)')),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() => _screenshotPaletteCount = v);
                              setState(() => _screenshotPaletteCount = v);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                      ],

                      // 3. Resize Multiplier
                      const Text('Export Resolution & Scale:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        initialValue: _screenshotResizeMultiplier,
                        decoration: const InputDecoration(
                          labelText: 'Resize Multiplier',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('1x Native (240 \u00D7 320 px - Original SLM Display)')),
                          DropdownMenuItem(value: 2, child: Text('2x Medium (480 \u00D7 640 px - Recommended)')),
                          DropdownMenuItem(value: 4, child: Text('4x High Resolution (960 \u00D7 1280 px)')),
                          DropdownMenuItem(value: 8, child: Text('8x Ultra HD (1920 \u00D7 2560 px - Print Quality)')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => _screenshotResizeMultiplier = v);
                            setState(() => _screenshotResizeMultiplier = v);
                          }
                        },
                      ),
                      const SizedBox(height: 12),

                      // 4. Resize Interpolation Method
                      const Text('Resample / Interpolation Algorithm:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _screenshotInterpolation,
                        decoration: const InputDecoration(
                          labelText: 'Interpolation Method',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Nearest Neighbor (Default)',
                            child: Text('Nearest Neighbor (Crisp 1:1 Pixel Grid)'),
                          ),
                          DropdownMenuItem(
                            value: 'Lanczos',
                            child: Text('Lanczos (High-Order Cubic Window Sinc)'),
                          ),
                          DropdownMenuItem(
                            value: 'Bicubic',
                            child: Text('Bicubic (Smooth Cubic Spline)'),
                          ),
                          DropdownMenuItem(
                            value: 'Bilinear',
                            child: Text('Bilinear (Smooth Linear Interpolation)'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => _screenshotInterpolation = v);
                            setState(() => _screenshotInterpolation = v);
                          }
                        },
                      ),
                      const Divider(height: 20),

                      // 5. Default Save Folder Setting
                      const Text('Default Save Folder:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark ? Colors.black26 : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.folder_outlined, size: 18, color: HbkgColors.blueSecondary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                context.read<AppState>().defaultWorkingFolder.isEmpty
                                    ? 'Documents\\HBKG\\Screenshots'
                                    : '${context.read<AppState>().defaultWorkingFolder}\\Screenshots',
                                style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              ),
                              icon: const Icon(Icons.folder_open, size: 14),
                              label: const Text('Browse', style: TextStyle(fontSize: 11)),
                              onPressed: () async {
                                final appState = context.read<AppState>();
                                final picked = await StorageService.pickFolder(context, initialDirectory: appState.defaultWorkingFolder);
                                if (picked != null && picked.isNotEmpty) {
                                  await appState.setDefaultWorkingFolder(picked);
                                  setDialogState(() {});
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Close'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.of(dialogCtx).pop();
                    _showToast(context, 'Screenshot options updated.');
                  },
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showVideoOptionsDialog(BuildContext context) {
    showMediaRecordingSettingsDialog(context);
  }

  Future<Uint8List?> _captureCurrentFrameBytes(AppState appState) async {
    if (appState.latestDisplayFrame != null) {
      return appState.latestDisplayFrame;
    }
    if (appState.isConnected) {
      final fetched = await appState.webXiClient.fetchDisplayImage();
      if (fetched != null) return fetched;
    }
    // Fallback: visual rasterization via RepaintBoundary
    try {
      final boundary = _screenRepaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 1.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        return byteData?.buffer.asUint8List();
      }
    } catch (e) {
      debugPrint('SLM screen capture error: $e');
    }
    return null;
  }

  Future<void> _startVideoRecording(AppState appState) async {
    try {
      if (appState.autoWakeOnScreenshot && appState.isConnected) {
        await appState.wakeSlmScreen();
      }

      appState.startRecordingKeepAwake();
      final tempDir = await Directory.systemTemp.createTemp('hbkg_screen_rec_');

      setState(() {
        _videoRecordTempDir = tempDir;
        _isRecordingVideo = true;
        _recordedFrameCount = 0;
      });

      // Frame rate resolution
      int fps = 4;
      final fpsStr = appState.defaultVideoFps;
      if (fpsStr.contains('8 FPS')) {
        fps = 8;
      } else if (fpsStr.contains('2 FPS')) {
        fps = 2;
      } else if (fpsStr.contains('1 FPS')) {
        fps = 1;
      } else if (fpsStr.contains('60 FPS')) {
        fps = 60;
      } else if (fpsStr.contains('30 FPS')) {
        fps = 30;
      } else if (fpsStr.contains('24 FPS')) {
        fps = 24;
      } else if (fpsStr.contains('15 FPS')) {
        fps = 15;
      } else if (fpsStr.contains('10 FPS')) {
        fps = 10;
      }

      // Capture initial frame immediately
      final initialFrame = await _captureCurrentFrameBytes(appState);
      if (initialFrame != null && _videoRecordTempDir != null) {
        _recordedFrameCount++;
        final framePath = p.join(_videoRecordTempDir!.path, 'frame_${_recordedFrameCount.toString().padLeft(5, '0')}.png');
        await File(framePath).writeAsBytes(initialFrame);
      }

      final intervalMs = (1000 / fps).round();
      _videoRecordTimer?.cancel();
      _videoRecordTimer = Timer.periodic(Duration(milliseconds: intervalMs), (_) async {
        if (!_isRecordingVideo || _videoRecordTempDir == null) return;

        final bytes = await _captureCurrentFrameBytes(appState);
        if (bytes != null && _videoRecordTempDir != null) {
          _recordedFrameCount++;
          final framePath = p.join(_videoRecordTempDir!.path, 'frame_${_recordedFrameCount.toString().padLeft(5, '0')}.png');
          await File(framePath).writeAsBytes(bytes);
          if (mounted && _recordedFrameCount % 4 == 0) {
            setState(() {});
          }
        }
      });

      if (mounted) {
        final audioLabel = appState.defaultEnableAudio ? appState.defaultAudioCodec : 'No Audio';
        _showToast(
          context,
          'Started recording: ${appState.defaultVideoContainer} ($fps FPS, ${appState.defaultVideoPreset}, ${appState.defaultVideoRateControl == "CRF" ? "CRF ${appState.defaultCrfQuality.toInt()}" : "CQ ${appState.defaultCqQuality.toInt()}"}, $audioLabel)',
        );
      }
    } catch (e) {
      debugPrint('Start recording error: $e');
      if (mounted) {
        _showToast(context, 'Failed to start video recording: $e');
      }
    }
  }

  Future<void> _stopVideoRecording(AppState appState) async {
    _videoRecordTimer?.cancel();
    _videoRecordTimer = null;
    appState.stopRecordingKeepAwake();

    final tempDir = _videoRecordTempDir;
    final totalFrames = _recordedFrameCount;

    setState(() {
      _isRecordingVideo = false;
      _isEncoding = true;
    });

    try {
      if (tempDir == null || totalFrames == 0) {
        if (mounted) _showToast(context, 'No frames were captured during this recording.');
        return;
      }

      final ffmpegPath = await VideoEncodingService.findFfmpegPath();
      if (ffmpegPath == null) {
        if (mounted) {
          _showToast(
            context,
            'FFmpeg not detected. Please install FFmpeg to encode video.',
          );
        }
        return;
      }

      int fps = 4;
      final fpsStr = appState.defaultVideoFps;
      if (fpsStr.contains('8 FPS')) {
        fps = 8;
      } else if (fpsStr.contains('2 FPS')) {
        fps = 2;
      } else if (fpsStr.contains('1 FPS')) {
        fps = 1;
      } else if (fpsStr.contains('60 FPS')) {
        fps = 60;
      } else if (fpsStr.contains('30 FPS')) {
        fps = 30;
      } else if (fpsStr.contains('24 FPS')) {
        fps = 24;
      } else if (fpsStr.contains('15 FPS')) {
        fps = 15;
      } else if (fpsStr.contains('10 FPS')) {
        fps = 10;
      }

      final ext = appState.defaultVideoContainer.toLowerCase();
      final tempOutFile = p.join(tempDir.path, 'encoded_output.$ext');

      final result = await VideoEncodingService.encodeFramesToVideo(
        framesDirectory: tempDir,
        outputFilePath: tempOutFile,
        fps: fps,
        preset: appState.defaultVideoPreset,
        tune: appState.defaultVideoProfile,
        rateControlMode: appState.defaultVideoRateControl,
        crfQuality: appState.defaultCrfQuality,
        cqQuality: appState.defaultCqQuality,
        enableAudio: appState.defaultEnableAudio,
        audioEncoder: appState.defaultEnableAudio ? appState.defaultAudioCodec : 'None',
        audioRateControl: appState.defaultAudioCodec == 'AAC'
            ? appState.defaultAacMode
            : appState.defaultOpusRateControl,
        audioBitrate: appState.defaultAudioCodec == 'AAC' ? appState.defaultAacBitrate : appState.defaultOpusBitrate,
        audioSampleRate: appState.defaultAudioSampleRate,
        audioBitDepth: appState.defaultAudioBitDepth,
        flacCompression: appState.defaultFlacCompression,
        opusComplexity: appState.defaultOpusComplexity,
        opusApplication: appState.defaultOpusApplication,
        opusFrameSize: appState.defaultOpusFrameSize,
        frameCount: totalFrames,
      );

      if (result.success && await File(tempOutFile).exists()) {
        final videoBytes = await File(tempOutFile).readAsBytes();
        final videoFileName = FileNamingService.generateFileName(
          prefix: appState.fileNamePrefix,
          type: 'Video',
          project: appState.metadata.project,
          location: appState.metadata.location,
          extension: ext,
          timestamp: DateTime.now(),
        );

        if (mounted) {
          await StorageService.saveFile(
            context: context,
            appState: appState,
            fileName: videoFileName,
            bytes: videoBytes,
            subFolder: 'Recordings',
            bypassFolderConfirmation: true,
          );
        }
      } else {
        if (mounted) {
          _showToast(
            context,
            'Video encoding error: ${result.errorMessage ?? "Process failed with code ${result.exitCode}"}',
          );
        }
      }
    } catch (e) {
      debugPrint('Video stop/encoding error: $e');
      if (mounted) {
        _showToast(context, 'Failed to process video recording: $e');
      }
    } finally {
      if (tempDir != null) {
        try {
          await tempDir.delete(recursive: true);
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _videoRecordTempDir = null;
          _isEncoding = false;
          _recordedFrameCount = 0;
        });
      }
    }
  }

  Future<void> _captureScreenshotPng(BuildContext context, AppState appState) async {
    try {
      if (appState.autoWakeOnScreenshot && appState.isConnected) {
        // Automatically wake SLM screen so snapshot captures fresh live frame
        await appState.wakeSlmScreen();
        await Future.delayed(const Duration(milliseconds: 200));
      }

      Uint8List? pngBytes = await _captureCurrentFrameBytes(appState);

      final fileName = FileNamingService.generateFileName(
        prefix: appState.fileNamePrefix,
        type: 'Display',
        project: appState.metadata.project,
        location: appState.metadata.location,
        extension: 'png',
        timestamp: DateTime.now(),
      );

      if (context.mounted) {
        final dataBytes = pngBytes ?? utf8.encode('PNG snapshot captured from HBKG');
        await StorageService.saveFile(
          context: context,
          appState: appState,
          fileName: fileName,
          bytes: dataBytes,
          subFolder: 'Screenshots',
          bypassFolderConfirmation: true,
        );
      }
    } catch (e) {
      if (context.mounted) {
        _showToast(context, 'Failed to save screenshot: $e');
      }
    }
  }

  void _showToast(BuildContext context, String message) {
    StorageService.showNotification(
      context,
      message,
      duration: const Duration(seconds: 4),
    );
  }
}
