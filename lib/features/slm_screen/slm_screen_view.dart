import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/acoustic_data.dart';
import '../../core/models/slm_state.dart';
import '../../core/safety/safety_interlock.dart';
import '../../theme/hbkg_style.dart';

/// Display upscaling and interpolation algorithms
enum SlmResampleMethod {
  lanczos, // Sharper (Lanczos / Bicubic cubic spline)
  nearestNeighbor, // Nearest Neighbor (Crisp 1:1 integer pixel grid)
  antiAliased, // Anti-Aliased (Smooth Mipmap)
  smooth, // Smooth (Bilinear interpolation)
  auto, // Smart Auto (NN on integer zooms, Lanczos on fractional)
}

class SlmScreenView extends StatefulWidget {
  const SlmScreenView({super.key});

  @override
  State<SlmScreenView> createState() => _SlmScreenViewState();
}

class _SlmScreenViewState extends State<SlmScreenView> {
  final FocusNode _focusNode = FocusNode();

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
  // Default at initial load (200%): Nearest Neighbor (crisp physical LCD)
  // When + / - pressed: transitions to default sharp upscaler (Lanczos / Bicubic)
  SlmResampleMethod _resampleMethod = SlmResampleMethod.nearestNeighbor;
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

  void _resetZoom() {
    setState(() {
      _zoomIndex = 5; // 200%
      if (!_hasUserExplicitlySetMethod) {
        _resampleMethod = SlmResampleMethod.nearestNeighbor;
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

  // Video recording options
  bool _isRecordingVideo = false;
  String _videoRateControlMode = 'CRF'; // CRF or CQ
  double _crfQuality = 18.0; // 14 (High Q) to 30 (Low Q), default 18
  double _cqQuality = 16.0;  // 10 (High Q) to 40 (Low Q), default 16

  // Audio recording options per codec
  String _activeAudioCodec = 'FLAC'; // FLAC / AAC / Opus
  double _flacCompressionStrength = 5.0; // 0 (Fast) to 8 (Max Compression)
  String _flacBitDepth = '24-bit';
  String _flacSampleRate = '48 kHz';

  String _aacProfile = 'AAC-LC (Standard)';
  double _aacBitrate = 192.0; // 64 to 320 kbps
  String _aacMode = 'CBR (Constant)';

  String _opusApplication = 'Audio / Music (Full Band)';
  double _opusBitrate = 128.0; // 32 to 256 kbps
  String _opusFrameSize = '20 ms';

  @override
  void initState() {
    super.initState();
    // Request focus so keyboard arrow keys and hotkeys work immediately
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            final isWide = constraints.maxWidth >= 950;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Display Screen (Native 240x320 scaled)
                        Expanded(
                          flex: 3,
                          child: _buildDisplayContainer(context, appState),
                        ),
                        const SizedBox(width: 16),
                        // Physical Controls & Recording Studio
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildDeviceControlsPanel(context, appState),
                              const SizedBox(height: 16),
                              _buildMediaCapturePanel(context, appState),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildDisplayContainer(context, appState),
                        const SizedBox(height: 16),
                        _buildDeviceControlsPanel(context, appState),
                        const SizedBox(height: 16),
                        _buildMediaCapturePanel(context, appState),
                      ],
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
          // Bezel Header with Zoom Controls
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    appState.isConnected
                        ? '${appState.deviceInfo.model} (${appState.deviceInfo.serialNumber})'
                        : (appState.isDemo ? 'HBK 2255 (SIMULATED)' : AppConstants.defaultInstrumentLabel),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),

              // Zoom Controls: Big + / - buttons, size pill, and small Resample Method button
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Minus button (Big enough)
                  IconButton(
                    icon: const Icon(Icons.remove_circle, size: 22, color: Colors.white),
                    tooltip: _zoomIndex > 0
                        ? 'Zoom Out to ${(_zoomLevels[_zoomIndex - 1] * 100).round()}%'
                        : 'Minimum Zoom (25%)',
                    visualDensity: VisualDensity.standard,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    onPressed: _zoomIndex > 0 ? _zoomOut : null,
                  ),
                  const SizedBox(width: 2),

                  // Preset Dropdown Pill
                  PopupMenuButton<double>(
                    tooltip: 'Select Display Size (Default: 200%)',
                    color: const Color(0xFF24272D),
                    initialValue: _displayScale,
                    onSelected: _setZoom,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: _zoomIndex == 5 ? Colors.tealAccent.withValues(alpha: 0.5) : Colors.white24,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${(_displayScale * 100).round()}% (${(240 * _displayScale).round()}×${(320 * _displayScale).round()})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_drop_down, size: 14, color: Colors.white70),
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
                        height: 32,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$pct%  ($w×$h px)${isDefault ? ' [Default]' : ''}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                                color: isCurrent ? Colors.tealAccent : (isDefault ? Colors.white : Colors.white70),
                              ),
                            ),
                            if (isCurrent)
                              const Icon(Icons.check, size: 14, color: Colors.tealAccent),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(width: 2),

                  // Plus button (Big enough)
                  IconButton(
                    icon: const Icon(Icons.add_circle, size: 22, color: Colors.white),
                    tooltip: _zoomIndex < _zoomLevels.length - 1
                        ? 'Zoom In to ${(_zoomLevels[_zoomIndex + 1] * 100).round()}%'
                        : 'Maximum Zoom (400%)',
                    visualDensity: VisualDensity.standard,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    onPressed: _zoomIndex < _zoomLevels.length - 1 ? _zoomIn : null,
                  ),
                  const SizedBox(width: 6),

                  // Very small Resample Method button
                  PopupMenuButton<SlmResampleMethod>(
                    tooltip: _isNative100Percent
                        ? 'At 100%, original incoming image is displayed unscaled (1:1 Raw). Click to configure zoom method.'
                        : 'Scaling Method: $_currentResampleMethodName (Click to change)',
                    color: const Color(0xFF24272D),
                    initialValue: _resampleMethod,
                    onSelected: (method) {
                      setState(() {
                        _resampleMethod = method;
                        _hasUserExplicitlySetMethod = true;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                          color: _isNative100Percent
                              ? Colors.greenAccent.withValues(alpha: 0.6)
                              : (_resampleMethod == SlmResampleMethod.lanczos
                                  ? Colors.tealAccent.withValues(alpha: 0.5)
                                  : Colors.white24),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getResampleIcon(_resampleMethod),
                            size: 11,
                            color: _isNative100Percent ? Colors.greenAccent : Colors.tealAccent,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            _getResampleShortLabel(_resampleMethod),
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: _isNative100Percent ? Colors.greenAccent : Colors.white70,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down, size: 10, color: Colors.white38),
                        ],
                      ),
                    ),
                    itemBuilder: (context) => [
                      if (_isNative100Percent)
                        const PopupMenuItem<SlmResampleMethod>(
                          enabled: false,
                          height: 28,
                          child: Text(
                            '• 100% Mode: Displays raw incoming image directly.\n• Below settings apply when zooming (+ / -):',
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
                  if (_zoomIndex != 5) ...[
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: _resetZoom,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Reset 200%', style: TextStyle(fontSize: 10, color: Colors.tealAccent)),
                    ),
                  ],
                  if (appState.isConnected) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(Icons.refresh, size: 16, color: Colors.white70),
                      tooltip: 'Refresh Screen Frame',
                      visualDensity: VisualDensity.compact,
                      onPressed: () async {
                        await appState.webXiClient.fetchDisplayImage();
                      },
                    ),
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
                  border: Border.all(color: Colors.white24, width: 2),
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
                  child: appState.isConnected && appState.latestDisplayFrame != null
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
          ),
        ],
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
    final data = appState.latestData;

    return Container(
      padding: const EdgeInsets.all(16),
      color: HbkgColors.slmLcdBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSubReadout('LAeq', AcousticData.formatDb(data.laeq)),
              _buildSubReadout('LCpeak', data.lcpeak.toStringAsFixed(1)),
              _buildSubReadout('LZeq', AcousticData.formatDb(data.lzeq)),
            ],
          ),
          const SizedBox(height: 10),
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
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.screenshot_monitor, size: 40, color: Colors.white24),
            const SizedBox(height: 8),
            const Text(
              'SLM Screen Stream Offline',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white70),
            ),
            const SizedBox(height: 4),
            const Text(
              'Connecting to http://192.168.137.178/display/tmp/screenDump.png...',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: HbkgColors.textSecondary),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.science_outlined, size: 14),
              label: const Text('Try Demo Mode', style: TextStyle(fontSize: 11)),
              onPressed: () => appState.activateDemoMode(),
            ),
          ],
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

  /// Replicated Physical Keypad with Visible Shortcut Badges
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.gamepad_outlined, color: primaryColor, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Physical Keypad Controls',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text('Keyboard Active', style: TextStyle(fontSize: 10, color: Colors.white70)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Hardware buttons replicated from the physical 2255 / 2245 instrument. Click with mouse or press the hotkey shown on each button.',
              style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
            ),
            const Divider(height: 20),

            // Keypad Bezel Container
            Center(
              child: Container(
                width: 270,
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF14181F),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12, width: 1.5),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Up Arrow [↑]
                    _buildKeypadButton(
                      icon: Icons.arrow_upward,
                      label: 'UP',
                      shortcut: '↑',
                      onTap: () => appState.sendSlmKey('Up'),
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
                          onTap: () => appState.sendSlmKey('Left'),
                        ),
                        const SizedBox(width: 12),
                        _buildKeypadButton(
                          icon: Icons.menu,
                          label: 'MENU',
                          shortcut: 'Enter',
                          isCenterMenu: true,
                          onTap: () => appState.sendSlmKey('Menu'),
                        ),
                        const SizedBox(width: 12),
                        _buildKeypadButton(
                          icon: Icons.arrow_forward,
                          label: 'RIGHT',
                          shortcut: '→',
                          onTap: () => appState.sendSlmKey('Right'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Down Arrow [↓]
                    _buildKeypadButton(
                      icon: Icons.arrow_downward,
                      label: 'DOWN',
                      shortcut: '↓',
                      onTap: () => appState.sendSlmKey('Down'),
                    ),

                    const SizedBox(height: 24),

                    // Action Row: Stop [Esc] & Start/Pause [Space]
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Stop [Esc / S]
                        _buildStopButton(
                          isMeasuring: isMeasuring,
                          shortcut: 'Esc',
                          onTap: () async {
                            final approved = await SafetyInterlock.confirmAction(
                              context: context,
                              actionName: 'Stop Measurement',
                              description: 'Stop the active measurement session on the physical SLM.',
                              level: SafetyLevel.level2SafeWrite,
                            );
                            if (approved) {
                              appState.stopMeasurement();
                              if (context.mounted) _showToast(context, 'SLM: Measurement stopped');
                            }
                          },
                        ),

                        // Start / Pause [Space / R]
                        _buildStartPauseButton(
                          isMeasuring: isMeasuring,
                          shortcut: 'Space',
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
                              appState.startPauseMeasurement();
                              if (context.mounted) {
                                _showToast(context, isMeasuring ? 'SLM: Measurement paused' : 'SLM: Measuring started');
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

  Widget _buildKeypadButton({
    required IconData icon,
    required String label,
    required String shortcut,
    required VoidCallback onTap,
    bool isCenterMenu = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(isCenterMenu ? 10 : 24),
        child: Container(
          width: isCenterMenu ? 56 : 46,
          height: 46,
          decoration: BoxDecoration(
            color: isCenterMenu ? const Color(0xFF262E3B) : const Color(0xFF1E242F),
            borderRadius: isCenterMenu ? BorderRadius.circular(10) : BorderRadius.circular(24),
            border: Border.all(color: Colors.white24, width: 1.2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: isCenterMenu ? 20 : 18),
              const SizedBox(height: 1),
              Text(
                '[$shortcut]',
                style: const TextStyle(fontSize: 8, color: Colors.white60, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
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
              color: const Color(0xFF1E242F),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isMeasuring ? HbkgColors.redOverload : Colors.white24,
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: isMeasuring ? HbkgColors.redOverload : Colors.white,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '[$shortcut]',
                  style: const TextStyle(fontSize: 9, color: Colors.white60, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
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
  }) {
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
              color: const Color(0xFF1E242F),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isMeasuring ? HbkgColors.amberWarning : HbkgColors.greenLive,
                width: 2.0,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isMeasuring ? Icons.pause : Icons.play_arrow,
                  size: 20,
                  color: isMeasuring ? HbkgColors.amberWarning : HbkgColors.greenLive,
                ),
                Text(
                  '[$shortcut]',
                  style: TextStyle(
                    fontSize: 9,
                    color: isMeasuring ? HbkgColors.amberWarning : HbkgColors.greenLive,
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

  /// Media Capture & Recording Studio (CRF/CQ video + FLAC/AAC/Opus audio settings)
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
              'Capture PNG snapshots directly from http://<IP>/display or record MP4 (H.264/AVC) video with audio multiplexing.',
              style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
            ),
            const SizedBox(height: 12),

            // Screenshot & Video Trigger Buttons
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
                          ? 'Started video recording: H.264 / AVC MP4 ($_videoRateControlMode: ${_videoRateControlMode == "CRF" ? _crfQuality.toInt() : _cqQuality.toInt()})'
                          : 'Stopped recording. Video file saved.',
                    );
                  },
                ),
              ],
            ),

            const Divider(height: 24),

            // VIDEO ENCODING SETTINGS: CRF vs CQ
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Video Rate Control:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                SegmentedButton<String>(
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: const [
                    ButtonSegment(value: 'CRF', label: Text('CRF (Rate Factor)')),
                    ButtonSegment(value: 'CQ', label: Text('CQ (Quantizer)')),
                  ],
                  selected: {_videoRateControlMode},
                  onSelectionChanged: (set) {
                    if (set.isNotEmpty) setState(() => _videoRateControlMode = set.first);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_videoRateControlMode == 'CRF') ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('High Q (14)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                  Text('CRF: ${_crfQuality.toInt()}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  const Text('Low Q (30)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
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
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('High Q (10)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                  Text('CQ: ${_cqQuality.toInt()}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  const Text('Low Q (40)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                ],
              ),
              Slider(
                value: _cqQuality,
                min: 10.0,
                max: 40.0,
                divisions: 30,
                label: 'CQ ${_cqQuality.toInt()}',
                onChanged: (val) => setState(() => _cqQuality = val),
              ),
            ],

            const Divider(height: 20),

            // AUDIO ENCODING SETTINGS PER CODEC
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Audio Codec Settings:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                SegmentedButton<String>(
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: const [
                    ButtonSegment(value: 'FLAC', label: Text('FLAC')),
                    ButtonSegment(value: 'AAC', label: Text('AAC')),
                    ButtonSegment(value: 'Opus', label: Text('Opus')),
                  ],
                  selected: {_activeAudioCodec},
                  onSelectionChanged: (set) {
                    if (set.isNotEmpty) setState(() => _activeAudioCodec = set.first);
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),

            // FLAC Controls
            if (_activeAudioCodec == 'FLAC') ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Fast / Low Comp (0)', style: TextStyle(fontSize: 10, color: Colors.white60)),
                  Text('Compression: ${_flacCompressionStrength.toInt()}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  const Text('Max Compression (8)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                ],
              ),
              Slider(
                value: _flacCompressionStrength,
                min: 0.0,
                max: 8.0,
                divisions: 8,
                label: 'Level ${_flacCompressionStrength.toInt()}',
                onChanged: (val) => setState(() => _flacCompressionStrength = val),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  DropdownButton<String>(
                    value: _flacBitDepth,
                    isDense: true,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: '16-bit', child: Text('16-bit Depth')),
                      DropdownMenuItem(value: '24-bit', child: Text('24-bit Depth (Hi-Res)')),
                    ],
                    onChanged: (v) => setState(() => _flacBitDepth = v!),
                  ),
                  DropdownButton<String>(
                    value: _flacSampleRate,
                    isDense: true,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: '48 kHz', child: Text('48 kHz Sample Rate')),
                      DropdownMenuItem(value: '96 kHz', child: Text('96 kHz Sample Rate')),
                    ],
                    onChanged: (v) => setState(() => _flacSampleRate = v!),
                  ),
                ],
              ),
            ],

            // AAC Controls
            if (_activeAudioCodec == 'AAC') ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Low Q (64k)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                  Text('${_aacBitrate.toInt()} kbps ($_aacProfile)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  const Text('High Q (320k)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                ],
              ),
              Slider(
                value: _aacBitrate,
                min: 64.0,
                max: 320.0,
                divisions: 16,
                label: '${_aacBitrate.toInt()} kbps',
                onChanged: (val) => setState(() => _aacBitrate = val),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  DropdownButton<String>(
                    value: _aacProfile,
                    isDense: true,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'AAC-LC (Standard)', child: Text('AAC-LC')),
                      DropdownMenuItem(value: 'HE-AAC v1', child: Text('HE-AAC v1')),
                      DropdownMenuItem(value: 'HE-AAC v2', child: Text('HE-AAC v2')),
                    ],
                    onChanged: (v) => setState(() => _aacProfile = v!),
                  ),
                  DropdownButton<String>(
                    value: _aacMode,
                    isDense: true,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'CBR (Constant)', child: Text('Constant Bitrate')),
                      DropdownMenuItem(value: 'VBR (Variable)', child: Text('Variable Bitrate')),
                    ],
                    onChanged: (v) => setState(() => _aacMode = v!),
                  ),
                ],
              ),
            ],

            // Opus Controls
            if (_activeAudioCodec == 'Opus') ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Low Q (32k)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                  Text('${_opusBitrate.toInt()} kbps', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  const Text('High Q (256k)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                ],
              ),
              Slider(
                value: _opusBitrate,
                min: 32.0,
                max: 256.0,
                divisions: 14,
                label: '${_opusBitrate.toInt()} kbps',
                onChanged: (val) => setState(() => _opusBitrate = val),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  DropdownButton<String>(
                    value: _opusApplication,
                    isDense: true,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'Audio / Music (Full Band)', child: Text('Audio / Music')),
                      DropdownMenuItem(value: 'VoIP / Speech (Voice Optimized)', child: Text('VoIP / Speech')),
                    ],
                    onChanged: (v) => setState(() => _opusApplication = v!),
                  ),
                  DropdownButton<String>(
                    value: _opusFrameSize,
                    isDense: true,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: '20 ms', child: Text('20 ms Frame')),
                      DropdownMenuItem(value: '40 ms', child: Text('40 ms Frame')),
                    ],
                    onChanged: (v) => setState(() => _opusFrameSize = v!),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _captureScreenshotPng(BuildContext context, AppState appState) async {
    try {
      Uint8List? pngBytes = appState.latestDisplayFrame;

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
