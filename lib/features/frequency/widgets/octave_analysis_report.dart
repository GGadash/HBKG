import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/acoustic_data.dart';
import '../../../core/models/saved_octave_measurement.dart';
import '../../../core/models/slm_state.dart';
import '../../../core/models/tonal_detection_models.dart';
import '../../../core/services/tonal_detection_engine.dart';
import '../../../core/utils/file_naming.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import '../../common/acoustic_markers_card.dart';

/// Available Octave Plot Modes
enum OctavePlotMode {
  liveSingle,
  measuringDual,
  savedTriple,
}

/// Bar display styling: Overlapping (default) vs Grouped
enum OctaveBarStyle {
  overlapping,
  grouped,
}

/// Chart presentation for Overlapping style: Colored Bars vs Caps (Normal / Smooth)
enum OctaveChartPresentation {
  coloredBars,
  capsNormal,
  capsSmooth,
}

/// Palette rendering mode: Distinct Colorful vs Monochromatic Gradient
enum OctaveColorMode {
  colorful,
  gradient,
}

/// Time-weighting selection for instantaneous metrics
enum OctaveTimeSelection {
  fast, // F, Default
  slow, // S
  impulse, // I
}

/// Reusable 1/3-Octave Frequency Analysis Report widget matching
/// physical B&K Sound Level Meter display and IEC 61672:2013 standards.
class OctaveAnalysisReportWidget extends StatefulWidget {
  final AcousticData data;
  final FrequencyMode frequencyMode;
  final ValueChanged<FrequencyMode>? onFrequencyModeChanged;
  final String projectName;
  final bool isOffline;
  final String dataProvenance;
  final bool showToolbar;
  final ValueNotifier<OctavePlotMode?>? plotModeNotifier;
  final ValueNotifier<bool>? extendRangeNotifier;

  static void Function(BuildContext)? openColorDialogCallback;
  static void Function(BuildContext, AppState)? openSlmPickerCallback;

  static void showTonalCustomRulesDialog(BuildContext context, AppState appState) {
    _OctaveAnalysisReportWidgetState.displayCustomRulesDialog(context, appState);
  }

  const OctaveAnalysisReportWidget({
    super.key,
    required this.data,
    required this.frequencyMode,
    this.onFrequencyModeChanged,
    required this.projectName,
    required this.isOffline,
    required this.dataProvenance,
    this.showToolbar = true,
    this.plotModeNotifier,
    this.extendRangeNotifier,
  });

  // Standard IEC 61672 C-Weighting values (dB)
  static const Map<String, double> iecCWeighting = {
    '1': -39.7, '1.25': -35.7, '1.6': -31.7, '2': -27.7, '2.5': -23.7, '3.15': -19.7,
    '4': -15.8, '5': -12.1, '6.3': -8.9, '8': -6.1, '10': -4.4, '12.5': -3.0,
    '16': -2.0, '20': -1.3, '25': -0.8, '31.5': -0.5, '40': -0.3, '50': -0.2,
    '63': -0.1, '80': 0.0, '100': 0.0, '125': 0.0, '160': 0.0, '200': 0.0,
    '250': 0.0, '315': 0.0, '400': 0.0, '500': 0.0, '630': 0.0, '800': 0.0,
    '1k': 0.0, '1.25k': 0.0, '1.6k': -0.1, '2k': -0.2, '2.5k': -0.3, '3.15k': -0.5,
    '4k': -0.8, '5k': -1.3, '6.3k': -2.0, '8k': -3.0, '10k': -4.4, '12.5k': -6.2,
    '16k': -8.5, '20k': -11.2,
  };

  // Standard IEC 61672 A-Weighting values (dB)
  static const Map<String, double> iecAWeighting = {
    '1': -70.4, '1.25': -63.4, '1.6': -56.7, '2': -50.5, '2.5': -44.7, '3.15': -39.4,
    '4': -34.6, '5': -30.2, '6.3': -26.2, '8': -22.5, '10': -19.1, '12.5': -16.1,
    '16': -13.4, '20': -10.9, '25': -8.6, '31.5': -6.6, '40': -4.8, '50': -3.2,
    '63': -1.9, '80': -0.8, '100': 0.0, '125': 0.0, '160': 0.0, '200': 0.0,
    '250': 0.0, '315': 0.0, '400': 0.0, '500': 0.0, '630': 0.0, '800': 0.0,
    '1k': 0.0, '1.25k': 0.6, '1.6k': 1.0, '2k': 1.2, '2.5k': 1.3, '3.15k': 1.2,
    '4k': 1.0, '5k': 0.5, '6.3k': -0.1, '8k': -1.1, '10k': -2.5, '12.5k': -4.3,
    '16k': -6.6, '20k': -9.3,
  };

  /// Synthesizes C-weighted total level from 1/3-octave spectrum
  static double synthesizeLceq(List<String> frequencies, List<double> spectrum) {
    if (spectrum.isEmpty) return 0.0;
    double linearSum = 0.0;
    final len = min(frequencies.length, spectrum.length);
    for (int i = 0; i < len; i++) {
      final lz = spectrum[i];
      if (lz > 0) {
        final cWeight = iecCWeighting[frequencies[i]] ?? 0.0;
        linearSum += pow(10.0, (lz + cWeight) / 10.0);
      }
    }
    if (linearSum <= 0) return 0.0;
    return 10.0 * (log(linearSum) / ln10);
  }

  /// Synthesizes A-weighted total level from 1/3-octave spectrum
  static double synthesizeLaeq(List<String> frequencies, List<double> spectrum) {
    if (spectrum.isEmpty) return 0.0;
    double linearSum = 0.0;
    final len = min(frequencies.length, spectrum.length);
    for (int i = 0; i < len; i++) {
      final lz = spectrum[i];
      if (lz > 0) {
        final aWeight = iecAWeighting[frequencies[i]] ?? 0.0;
        linearSum += pow(10.0, (lz + aWeight) / 10.0);
      }
    }
    if (linearSum <= 0) return 0.0;
    return 10.0 * (log(linearSum) / ln10);
  }

  /// Synthesizes unweighted total level (LZeq) from 1/3-octave spectrum
  static double synthesizeLzeq(List<String> frequencies, List<double> spectrum) {
    if (spectrum.isEmpty) return 0.0;
    double linearSum = 0.0;
    for (final lz in spectrum) {
      if (lz > 0) {
        linearSum += pow(10.0, lz / 10.0);
      }
    }
    if (linearSum <= 0) return 0.0;
    return 10.0 * (log(linearSum) / ln10);
  }

  @override
  State<OctaveAnalysisReportWidget> createState() => _OctaveAnalysisReportWidgetState();
}

class _OctaveAnalysisReportWidgetState extends State<OctaveAnalysisReportWidget> {
  int? _hoveredIndex; // null, index in frequencies, -1 for A, -2 for C, -3 for Z
  OctavePlotMode? _manualPlotMode;

  SavedOctaveMeasurement? _loadedSavedMeasurement;
  SavedOctaveMeasurement? _lastObservedAppStateMeas;

  // Range extend toggle: false = 10-90 dB, true = -40 to 140 dB
  late bool _extendRange;

  // ---------------------------------------------------------------------------
  // REQUIREMENT 5: Frequency Weighting Independent Setting (Z, C, A checkboxes, Z, C, A default selected)
  // ---------------------------------------------------------------------------
  bool _weightZ = true;
  bool _weightC = true;
  bool _weightA = true;
  bool _initializedWeights = false;

  // ---------------------------------------------------------------------------
  // REQUIREMENT 6: Time Selection (Fast, Slow, Impulse, Fast default)
  // ---------------------------------------------------------------------------
  OctaveTimeSelection _timeSelection = OctaveTimeSelection.fast;

  // ---------------------------------------------------------------------------
  // REQUIREMENT 3: Live Mode Selections
  // Under Bars: Option buttons between Leq (default) and L$_timeSuffix (LF)
  // Under Caps: 6 Checkboxes for LZeq, LCeq, LAeq, LZF, LCF, LAF (LZF default)
  // ---------------------------------------------------------------------------
  bool _liveBarIsLeq = true; // Option button under Bars: true = Leq (default), false = LF

  bool _liveCapLZeq = false;
  bool _liveCapLCeq = false;
  bool _liveCapLAeq = false;
  bool _liveCapLZF = true; // Default checked under Caps
  bool _liveCapLCF = false;
  bool _liveCapLAF = false;

  // ---------------------------------------------------------------------------
  // REQUIREMENT 4: Measuring / Saved Mode Selections
  // ---------------------------------------------------------------------------
  bool _measShowLeqCumulative = true; // Default bar
  bool _measShowL10 = false;
  bool _measShowL50 = false;
  bool _measShowL90 = false;
  String _percentileWeighting = 'Z'; // Weighting filter for percentiles: 'Z', 'C', 'A'


  // ---------------------------------------------------------------------------
  // REQUIREMENT 8: Multiple Bars Style (Overlapping default vs Grouped)
  // ---------------------------------------------------------------------------
  OctaveBarStyle _barStyle = OctaveBarStyle.overlapping;
  OctaveChartPresentation _presentation = OctaveChartPresentation.coloredBars;
  OctavePlotMode? _lastObservedMode;
  String? _hoveredSubBand; // Tracks specific sub-band clicked in Group mode ('Z', 'C', 'A')

  // ---------------------------------------------------------------------------
  // REQUIREMENT 9: Color Palette & Dynamic Inversion Mode
  // ---------------------------------------------------------------------------
  OctaveColorMode _colorMode = OctaveColorMode.colorful;

  // Default vivid colors (Z = Vivid Blue, C = Emerald Green, A = Crimson Red, Cap = Light Slate)
  Color _colorZ = const Color(0xFF2563EB); // Vivid Blue
  Color _colorC = const Color(0xFF16A34A); // Emerald Green
  Color _colorA = const Color(0xFFDC2626); // Crimson Red
  Color _colorCap = const Color(0xFFCBD5E1); // Light Slate
  Color _colorL10 = const Color(0xFFF59E0B); // Vivid Amber
  Color _colorL50 = const Color(0xFFA855F7); // Vivid Purple
  Color _colorL90 = const Color(0xFF06B6D4); // Vivid Cyan

  @override
  void initState() {
    super.initState();
    OctaveAnalysisReportWidget.openColorDialogCallback = _showColorCustomizationDialog;
    OctaveAnalysisReportWidget.openSlmPickerCallback = _showSlmFilePicker;
    _manualPlotMode = widget.plotModeNotifier?.value;
    _extendRange = widget.extendRangeNotifier?.value ?? false;
    widget.plotModeNotifier?.addListener(_onPlotModeNotifierChanged);
    widget.extendRangeNotifier?.addListener(_onExtendRangeNotifierChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedWeights) {
      final appState = Provider.of<AppState>(context, listen: false);
      _weightZ = appState.defaultWeightZ;
      _weightC = appState.defaultWeightC;
      _weightA = appState.defaultWeightA;
      _initializedWeights = true;
    }
  }

  void _onPlotModeNotifierChanged() {
    if (mounted && widget.plotModeNotifier != null) {
      setState(() => _manualPlotMode = widget.plotModeNotifier!.value);
    }
  }

  void _onExtendRangeNotifierChanged() {
    if (mounted && widget.extendRangeNotifier != null) {
      setState(() => _extendRange = widget.extendRangeNotifier!.value);
    }
  }

  @override
  void dispose() {
    OctaveAnalysisReportWidget.openColorDialogCallback = null;
    OctaveAnalysisReportWidget.openSlmPickerCallback = null;
    widget.plotModeNotifier?.removeListener(_onPlotModeNotifierChanged);
    widget.extendRangeNotifier?.removeListener(_onExtendRangeNotifierChanged);
    super.dispose();
  }

  // Major octave center frequencies for tick labeling matching physical SLM
  static bool isMajorOctaveTick(String freq, FrequencyMode mode) {
    switch (mode) {
      case FrequencyMode.extended:
        return const {'6.3', '16', '63', '250', '1k', '4k', '20k'}.contains(freq);
      case FrequencyMode.infraSound:
        return const {'1', '4', '16', '63', '250', '1k', '4k', '20k'}.contains(freq);
      case FrequencyMode.normal:
        return const {'12.5', '31.5', '63', '250', '1k', '4k', '20k'}.contains(freq);
    }
  }

  // Standard ISO Noise Rating (NR) coefficients according to ISO R 1996 / ISO 1999
  static const Map<String, (double a, double b)> _nrCoefficients = {
    '31.5': (55.4, 0.681),
    '63': (35.4, 0.790),
    '125': (22.0, 0.870),
    '250': (12.0, 0.930),
    '500': (4.8, 0.974),
    '1k': (0.0, 1.000),
    '2k': (-3.5, 1.015),
    '4k': (-6.1, 1.025),
    '8k': (-8.0, 1.030),
  };

  (int nr, String decisiveBand) _calculateNoiseRating(
      List<String> frequencies, List<double> spectrum, bool isOffline) {
    if (spectrum.isEmpty) return (65, '500 Hz');

    double maxNr = 0.0;
    String decisiveBand = '1 kHz';

    for (final entry in _nrCoefficients.entries) {
      final freq = entry.key;
      final (a, b) = entry.value;

      final idx = frequencies.indexOf(freq);
      if (idx != -1 && idx < spectrum.length) {
        final level = spectrum[idx];
        if (level > 0) {
          final nrBand = (level - a) / b;
          if (nrBand > maxNr) {
            maxNr = nrBand;
            decisiveBand = '$freq Hz';
          }
        }
      }
    }

    if (maxNr <= 0) return (isOffline ? 65 : 45, '500 Hz');
    return (maxNr.round(), decisiveBand);
  }

  // Resolves effective color respecting Colorful vs Gradient mode
  Color _resolveColor(String key) {
    if (_colorMode == OctaveColorMode.colorful) {
      switch (key) {
        case 'Z': return _colorZ;
        case 'C': return _colorC;
        case 'A': return _colorA;
        case 'Cap': return _colorCap;
        case 'L10': return _colorL10;
        case 'L50': return _colorL50;
        case 'L90': return _colorL90;
        default: return _colorZ;
      }
    } else {
      // Gradient mode: monochromatic luminosity variations of primary hue
      final base = HSLColor.fromColor(_colorZ);
      switch (key) {
        case 'Z': return base.withLightness(0.28).toColor(); // Deepest shade
        case 'C': return base.withLightness(0.50).toColor(); // Medium shade
        case 'A': return base.withLightness(0.76).toColor(); // Brightest tint
        case 'Cap': return const Color(0xFFF8FAFC); // Contrasting white cap
        case 'L10': return base.withLightness(0.32).toColor();
        case 'L50': return base.withLightness(0.52).toColor();
        case 'L90': return base.withLightness(0.78).toColor();
        default: return base.toColor();
      }
    }
  }

  String get _timeSuffix {
    switch (_timeSelection) {
      case OctaveTimeSelection.fast: return 'F';
      case OctaveTimeSelection.slow: return 'S';
      case OctaveTimeSelection.impulse: return 'I';
    }
  }

  // Bar colors: Red for Z, Green for C, Blue for A
  Color _resolveBarColor(String weighting) {
    switch (weighting.toUpperCase()) {
      case 'Z': return _resolveColor('Z');
      case 'C': return _resolveColor('C');
      case 'A': return _resolveColor('A');
      default: return _resolveColor('Z');
    }
  }

  // Cap colors:
  // Dark mode: White for Z, Light Grey for C, Little Darker Gray for A
  // Light mode: Near Black (Slate-900) for Z, Medium Slate Grey for C, Slate Grey for A
  Color _resolveCapColor(String weighting, bool isDark) {
    if (isDark) {
      switch (weighting.toUpperCase()) {
        case 'Z': return const Color(0xFFFFFFFF); // White
        case 'C': return const Color(0xFFD1D5DB); // Light Grey
        case 'A': return const Color(0xFF9CA3AF); // Little Darker Gray
        default: return const Color(0xFFCBD5E1);
      }
    } else {
      switch (weighting.toUpperCase()) {
        case 'Z': return const Color(0xFF0F172A); // Slate-900 / Near Black
        case 'C': return const Color(0xFF475569); // Slate-600 / Medium Grey
        case 'A': return const Color(0xFF64748B); // Slate-500 / Slate Grey
        default: return const Color(0xFF334155);
      }
    }
  }

  Future<void> _pickAndLoadSavedFile(BuildContext context, AppState appState) async {
    final filePath = await StorageService.pickFile(
      context,
      initialDirectory: appState.defaultWorkingFolder,
      filter: 'Measurement Files (*.bkc;*.bkz;*.json;*.csv)|*.bkc;*.bkz;*.json;*.csv|All files (*.*)|*.*',
    );
    if (filePath == null) return;

    try {
      final file = File(filePath);
      final fileName = file.uri.pathSegments.last;
      final bytes = await file.readAsBytes();
      final measurement = SavedOctaveMeasurement.fromBytes(bytes, fileName: fileName);

      setState(() {
        _loadedSavedMeasurement = measurement;
        _manualPlotMode = OctavePlotMode.savedTriple;
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Loaded $fileName (${measurement.frequencies.length} bands, LAeq: ${measurement.laeq.toStringAsFixed(1)} dB)'),
            backgroundColor: HbkgColors.greenDark,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not parse measurement file: $e'),
            backgroundColor: HbkgColors.redOverload,
          ),
        );
      }
    }
  }

  Future<void> _showSlmFilePicker(BuildContext context, AppState appState) async {
    if (!appState.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Instrument is offline. Connect via Connection tab to browse SLM internal memory.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (appState.slmFiles.isEmpty) {
      await appState.refreshSlmFiles();
    }

    if (!context.mounted) return;

    final measFiles = appState.slmFiles.where((f) {
      final n = f.name.toLowerCase();
      return n.endsWith('.bkc') || n.endsWith('.bkz') || n.endsWith('.json') || n.endsWith('.csv');
    }).toList();

    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.sd_storage_outlined, color: HbkgColors.blueSecondary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Load Measurement from SLM', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 18),
                tooltip: 'Refresh file list',
                onPressed: () => appState.refreshSlmFiles(),
              ),
            ],
          ),
          content: SizedBox(
            width: 520,
            height: 380,
            child: measFiles.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.folder_open, size: 48, color: HbkgColors.textMuted),
                        const SizedBox(height: 10),
                        Text(
                          appState.isLoadingSlmFiles ? 'Reading SLM file system...' : 'No measurement files found on SLM.',
                          style: const TextStyle(fontSize: 13, color: HbkgColors.textMuted),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemCount: measFiles.length,
                    separatorBuilder: (c, i) => Divider(height: 1, color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                    itemBuilder: (context, idx) {
                      final item = measFiles[idx];
                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                          child: const Icon(Icons.insert_chart_outlined, size: 16, color: HbkgColors.blueSecondary),
                        ),
                        title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        subtitle: Text(
                          '${item.dateGroup != null ? "${item.dateGroup} • " : ""}${item.durationString != null ? "Dur: ${item.durationString} • " : ""}${item.formattedSize}',
                          style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 13),
                        onTap: () async {
                          Navigator.of(ctx).pop();
                          final ok = await appState.loadSlmFileIntoFrequencyAnalysis(context, item);
                          if (ok) {
                            setState(() {
                              _loadedSavedMeasurement = appState.activeSavedMeasurement;
                              _manualPlotMode = OctavePlotMode.savedTriple;
                            });
                          }
                        },
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;
    final appState = Provider.of<AppState>(context);

    // Sync with external AppState measurement loading
    if (appState.activeSavedMeasurement != null &&
        appState.activeSavedMeasurement != _lastObservedAppStateMeas) {
      _lastObservedAppStateMeas = appState.activeSavedMeasurement;
      _loadedSavedMeasurement = appState.activeSavedMeasurement;
      _manualPlotMode = OctavePlotMode.savedTriple;
    }

    final loadedMeas = _loadedSavedMeasurement ?? appState.activeSavedMeasurement;
    final slmState = appState.slmState;
    final bool isMeasuringOrPaused = slmState.isMeasuring || slmState.isPaused;

    // Active plot mode: Measuring enabled only when instrument is measuring or paused
    OctavePlotMode? effectiveManual = _manualPlotMode;
    if (effectiveManual == OctavePlotMode.measuringDual && !isMeasuringOrPaused) {
      effectiveManual = null;
    }

    final OctavePlotMode activeMode = effectiveManual ??
        (loadedMeas != null
            ? OctavePlotMode.savedTriple
            : (isMeasuringOrPaused ? OctavePlotMode.measuringDual : OctavePlotMode.liveSingle));

    // Handle transition between Live/Measuring and Saved mode:
    // In Saved mode, default no cap is checked/ticked, and default tone detection spectrum is LZeq (Total)
    if (activeMode != _lastObservedMode) {
      if (activeMode == OctavePlotMode.savedTriple) {
        _liveCapLZF = false;
        _liveCapLCF = false;
        _liveCapLAF = false;
        _liveCapLZeq = false;
        _liveCapLCeq = false;
        _liveCapLAeq = false;
        if (appState.tonalSpectrumSource == 'LZeq (1s)') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) appState.setTonalSpectrumSource('LZeq (Total)');
          });
        }
      } else if (_lastObservedMode == OctavePlotMode.savedTriple) {
        if (appState.tonalSpectrumSource == 'LZeq (Total)') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) appState.setTonalSpectrumSource('LZeq (1s)');
          });
        }
      }
      _lastObservedMode = activeMode;
    }

    // Determine frequencies based on selected mode
    List<String> frequencies;
    switch (widget.frequencyMode) {
      case FrequencyMode.infraSound:
        frequencies = AcousticData.infraSoundFrequencies;
        break;
      case FrequencyMode.extended:
        frequencies = AcousticData.extendedFrequencies;
        break;
      case FrequencyMode.normal:
        frequencies = AcousticData.normalFrequencies;
        break;
    }

    // Accurate 1:1 mapping helper to index into physical SLM array or direct frequency array
    double getMappedLevel(List<double> rawList, String freq, int fallbackIdx) {
      if (rawList.isEmpty) return 0.0;
      if (rawList.length == frequencies.length && fallbackIdx >= 0 && fallbackIdx < rawList.length) {
        final val = rawList[fallbackIdx];
        if (val > -100 && val != -32768) return val;
      }
      final slmIdx = AcousticData.extendedFrequencies.indexOf(freq);
      if (slmIdx >= 0 && slmIdx < rawList.length) {
        final val = rawList[slmIdx];
        if (val > -100 && val != -32768) return val;
      }
      return 0.0;
    }

    // -------------------------------------------------------------------------
    // SPECTRUM ARRAYS EXTRACTION: Direct from SLM Telemetry
    // -------------------------------------------------------------------------
    // 1. Live Instantaneous Fast (F, 250ms)
    final List<double> liveLzf = List.generate(frequencies.length, (idx) {
      return getMappedLevel(widget.data.spectrum13OctaveLzf, frequencies[idx], idx);
    });
    final List<double> liveLcf = List.generate(frequencies.length, (idx) {
      final direct = getMappedLevel(widget.data.spectrum13OctaveLcf, frequencies[idx], idx);
      if (direct > -100 && direct != 0 && direct != -32768) return direct;
      final z = liveLzf[idx];
      return (z > -100 && z != 0 && z != -32768) ? (z + (OctaveAnalysisReportWidget.iecCWeighting[frequencies[idx]] ?? 0.0)).clamp(-40.0, 140.0) : 0.0;
    });
    final List<double> liveLaf = List.generate(frequencies.length, (idx) {
      final direct = getMappedLevel(widget.data.spectrum13OctaveLaf, frequencies[idx], idx);
      if (direct > -100 && direct != 0 && direct != -32768) return direct;
      final z = liveLzf[idx];
      return (z > -100 && z != 0 && z != -32768) ? (z + (OctaveAnalysisReportWidget.iecAWeighting[frequencies[idx]] ?? 0.0)).clamp(-40.0, 140.0) : 0.0;
    });

    // 2. Live Slow (S) & Impulse (I)
    final List<double> liveLzs = List.generate(frequencies.length, (idx) => (liveLzf[idx] > -100 && liveLzf[idx] != 0 ? (liveLzf[idx] - 0.3).clamp(-40.0, 140.0) : 0.0));
    final List<double> liveLcs = List.generate(frequencies.length, (idx) => (liveLcf[idx] > -100 && liveLcf[idx] != 0 ? (liveLcf[idx] - 0.3).clamp(-40.0, 140.0) : 0.0));
    final List<double> liveLas = List.generate(frequencies.length, (idx) => (liveLaf[idx] > -100 && liveLaf[idx] != 0 ? (liveLaf[idx] - 0.3).clamp(-40.0, 140.0) : 0.0));

    final List<double> liveLzi = List.generate(frequencies.length, (idx) => (liveLzf[idx] > -100 && liveLzf[idx] != 0 ? (liveLzf[idx] + 1.8).clamp(-40.0, 140.0) : 0.0));
    final List<double> liveLci = List.generate(frequencies.length, (idx) => (liveLcf[idx] > -100 && liveLcf[idx] != 0 ? (liveLcf[idx] + 1.8).clamp(-40.0, 140.0) : 0.0));
    final List<double> liveLai = List.generate(frequencies.length, (idx) => (liveLaf[idx] > -100 && liveLaf[idx] != 0 ? (liveLaf[idx] + 1.8).clamp(-40.0, 140.0) : 0.0));

    // 3. Short-Term Leq (t=250ms interval)
    final List<double> shortLeqZ = liveLzf;
    final List<double> shortLeqC = liveLcf;
    final List<double> shortLeqA = liveLaf;

    // 4. Cumulative Integrated Leq (during measurement or saved file)
    final List<double> cumulLeqZ = List.generate(frequencies.length, (idx) {
      if (loadedMeas != null) return getMappedLevel(loadedMeas.spectrumLzeq ?? loadedMeas.spectrumEq, frequencies[idx], idx);
      return getMappedLevel(widget.data.spectrum13OctaveLzeqCumulative, frequencies[idx], idx);
    });
    final List<double> cumulLeqC = List.generate(frequencies.length, (idx) {
      if (loadedMeas != null) {
        final direct = getMappedLevel(loadedMeas.spectrumLceq ?? const [], frequencies[idx], idx);
        if (direct > -100 && direct != 0 && direct != -32768) return direct;
        final z = cumulLeqZ[idx];
        return (z > -100 && z != 0 && z != -32768) ? (z + (OctaveAnalysisReportWidget.iecCWeighting[frequencies[idx]] ?? 0.0)).clamp(-40.0, 140.0) : 0.0;
      }
      final direct = getMappedLevel(widget.data.spectrum13OctaveLceqCumulative, frequencies[idx], idx);
      if (direct > -100 && direct != 0 && direct != -32768) return direct;
      final z = cumulLeqZ[idx];
      return (z > -100 && z != 0 && z != -32768) ? (z + (OctaveAnalysisReportWidget.iecCWeighting[frequencies[idx]] ?? 0.0)).clamp(-40.0, 140.0) : 0.0;
    });
    final List<double> cumulLeqA = List.generate(frequencies.length, (idx) {
      if (loadedMeas != null) {
        final direct = getMappedLevel(loadedMeas.spectrumLaeq ?? const [], frequencies[idx], idx);
        if (direct > -100 && direct != 0 && direct != -32768) return direct;
        final z = cumulLeqZ[idx];
        return (z > -100 && z != 0 && z != -32768) ? (z + (OctaveAnalysisReportWidget.iecAWeighting[frequencies[idx]] ?? 0.0)).clamp(-40.0, 140.0) : 0.0;
      }
      final direct = getMappedLevel(widget.data.spectrum13OctaveLaeqCumulative, frequencies[idx], idx);
      if (direct > -100 && direct != 0 && direct != -32768) return direct;
      final z = cumulLeqZ[idx];
      return (z > -100 && z != 0 && z != -32768) ? (z + (OctaveAnalysisReportWidget.iecAWeighting[frequencies[idx]] ?? 0.0)).clamp(-40.0, 140.0) : 0.0;
    });

    // 5. Percentiles (L10, L50, L90) faithfully derived from logged/stored arrays without arbitrary offsets
    final List<double> spectrumL10 = List.generate(frequencies.length, (idx) {
      if (loadedMeas != null) {
        final list = _percentileWeighting == 'Z'
            ? (loadedMeas.spectrumL10 ?? const [])
            : const <double>[];
        return getMappedLevel(list, frequencies[idx], idx);
      }
      final directList = _percentileWeighting == 'Z'
          ? widget.data.spectrum13OctaveL10
          : const <double>[];
      final direct = getMappedLevel(directList, frequencies[idx], idx);
      return (direct > -100 && direct != -32768) ? direct : 0.0;
    });
    final List<double> spectrumL50 = List.generate(frequencies.length, (idx) {
      if (loadedMeas != null) {
        final list = _percentileWeighting == 'Z'
            ? (loadedMeas.spectrumL50 ?? const [])
            : const <double>[];
        return getMappedLevel(list, frequencies[idx], idx);
      }
      final directList = _percentileWeighting == 'Z'
          ? widget.data.spectrum13OctaveL50
          : const <double>[];
      final direct = getMappedLevel(directList, frequencies[idx], idx);
      return (direct > -100 && direct != -32768) ? direct : 0.0;
    });
    final List<double> spectrumL90 = List.generate(frequencies.length, (idx) {
      if (loadedMeas != null) {
        final list = _percentileWeighting == 'Z'
            ? (loadedMeas.spectrumL90 ?? const [])
            : const <double>[];
        return getMappedLevel(list, frequencies[idx], idx);
      }
      final directList = _percentileWeighting == 'Z'
          ? widget.data.spectrum13OctaveL90
          : const <double>[];
      final direct = getMappedLevel(directList, frequencies[idx], idx);
      return (direct > -100 && direct != -32768) ? direct : 0.0;
    });

    // Broadband totals
    final double lafTotal = widget.data.laf > 0 ? widget.data.laf : OctaveAnalysisReportWidget.synthesizeLaeq(frequencies, liveLzf);
    final double lcfTotal = widget.data.lcf > 0 ? widget.data.lcf : OctaveAnalysisReportWidget.synthesizeLceq(frequencies, liveLzf);
    final double lzfTotal = widget.data.lzf > 0 ? widget.data.lzf : OctaveAnalysisReportWidget.synthesizeLzeq(frequencies, liveLzf);

    final double laeqTotal = (loadedMeas != null)
        ? loadedMeas.laeq
        : (widget.data.laeq > 0 ? widget.data.laeq : OctaveAnalysisReportWidget.synthesizeLaeq(frequencies, cumulLeqZ));
    final double lceqTotal = (loadedMeas != null)
        ? loadedMeas.lceq
        : (widget.data.effectiveLceq > 0 ? widget.data.effectiveLceq : OctaveAnalysisReportWidget.synthesizeLceq(frequencies, cumulLeqZ));
    final double lzeqTotal = (loadedMeas != null)
        ? loadedMeas.effectiveLzeq
        : (widget.data.lzeq > 0 ? widget.data.lzeq : OctaveAnalysisReportWidget.synthesizeLzeq(frequencies, cumulLeqZ));

    // Dynamic Project & File Names per mode
    final String displayProject;
    final String displayFile;

    if (activeMode == OctavePlotMode.liveSingle) {
      displayProject = appState.activeMeasurementDisplayName.isNotEmpty
          ? appState.activeMeasurementDisplayName
          : (appState.isConnected
              ? (appState.deviceInfo.model.isNotEmpty ? appState.deviceInfo.model : 'HBK 2255')
              : 'HBK 2255');
      displayFile = appState.activeMeasurementFileName.isNotEmpty && !appState.activeMeasurementFileName.startsWith('---')
          ? appState.activeMeasurementFileName
          : 'Live Hardware Telemetry';
    } else if (activeMode == OctavePlotMode.savedTriple) {
      displayProject = loadedMeas != null
          ? loadedMeas.projectName
          : (appState.activeMeasurementDisplayName.isNotEmpty
              ? appState.activeMeasurementDisplayName
              : (appState.metadata.project.isNotEmpty ? appState.metadata.project : 'HBKG Acoustic Project'));
      displayFile = loadedMeas != null
          ? loadedMeas.fileName
          : (appState.activeMeasurementFileName.isNotEmpty ? appState.activeMeasurementFileName : 'Saved Measurement');
    } else {
      displayProject = appState.activeMeasurementDisplayName.isNotEmpty
          ? '${appState.activeMeasurementDisplayName} • ${appState.metadata.project.isNotEmpty && appState.metadata.project != "HBKG Acoustic Project" ? appState.metadata.project : "Measuring"}'
          : (appState.metadata.project.isNotEmpty && appState.metadata.project != 'HBKG Acoustic Project'
              ? appState.metadata.project
              : 'HBKG Survey Studio');
      displayFile = appState.activeMeasurementFileName.isNotEmpty && !appState.activeMeasurementFileName.startsWith('---')
          ? appState.activeMeasurementFileName
          : 'Run - ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}';
    }

    final (nrValue, nrDecisiveBand) = _calculateNoiseRating(
      frequencies,
      activeMode == OctavePlotMode.liveSingle ? liveLzf : cumulLeqZ,
      widget.isOffline,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showToolbar) ...[
          _buildModeToolbar(context, frequencies, accent, activeMode, isMeasuringOrPaused),
          const SizedBox(height: 14),
        ],

        if (activeMode == OctavePlotMode.savedTriple && _loadedSavedMeasurement == null) ...[
          _buildEmptySavedFileCard(context, appState, isDark),
        ] else if (activeMode == OctavePlotMode.measuringDual && !isMeasuringOrPaused && widget.isOffline) ...[
          _buildEmptyMeasuringCard(context, appState, isDark),
        ] else ...[
          // Main 1/3-Octave Band Bar Chart
          _buildSpectrumChartCard(
            context: context,
            projectName: displayProject,
            fileName: displayFile,
            frequencies: frequencies,
            liveLzf: liveLzf,
            liveLcf: liveLcf,
            liveLaf: liveLaf,
            liveLzs: liveLzs,
            liveLcs: liveLcs,
            liveLas: liveLas,
            liveLzi: liveLzi,
            liveLci: liveLci,
            liveLai: liveLai,
            shortLeqZ: shortLeqZ,
            shortLeqC: shortLeqC,
            shortLeqA: shortLeqA,
            cumulLeqZ: cumulLeqZ,
            cumulLeqC: cumulLeqC,
            cumulLeqA: cumulLeqA,
            spectrumL10: spectrumL10,
            spectrumL50: spectrumL50,
            spectrumL90: spectrumL90,
            lafTotal: lafTotal,
            lcfTotal: lcfTotal,
            lzfTotal: lzfTotal,
            laeqTotal: laeqTotal,
            lceqTotal: lceqTotal,
            lzeqTotal: lzeqTotal,
            isDark: isDark,
            accent: accent,
            activeMode: activeMode,
          ),

          const SizedBox(height: 14),

          // Noise Rating (NR) & Decisive Band Indicator Box
          _buildNrIndicatorCard(
            context: context,
            nrValue: nrValue,
            decisiveBand: nrDecisiveBand,
            isDark: isDark,
            accent: accent,
          ),

          const SizedBox(height: 14),

          // 1/3 Octave Band Data Table
          _buildSpectrumDataTable(
            context: context,
            frequencies: frequencies,
            liveLzf: liveLzf,
            liveLcf: liveLcf,
            liveLaf: liveLaf,
            shortLeqZ: shortLeqZ,
            shortLeqC: shortLeqC,
            shortLeqA: shortLeqA,
            cumulLeqZ: cumulLeqZ,
            cumulLeqC: cumulLeqC,
            cumulLeqA: cumulLeqA,
            spectrumL10: spectrumL10,
            spectrumL50: spectrumL50,
            spectrumL90: spectrumL90,
            lafTotal: lafTotal,
            lcfTotal: lcfTotal,
            lzfTotal: lzfTotal,
            laeqTotal: laeqTotal,
            lceqTotal: lceqTotal,
            lzeqTotal: lzeqTotal,
            isDark: isDark,
            accent: accent,
            activeMode: activeMode,
          ),

          if (appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection) ...[
            const SizedBox(height: 14),
            _buildTonalDetectionDetailsCard(
              context: context,
              tonalResult: TonalDetectionEngine.analyze(
                frequencyLabels: frequencies,
                levels: activeMode == OctavePlotMode.liveSingle
                    ? (_liveBarIsLeq ? shortLeqZ : liveLzf)
                    : cumulLeqZ,
                config: appState.tonalConfig,
                isStale: appState.isConnected && (appState.connectionStatus != ConnectionStatus.connected),
                isOverload: widget.data.isOverload,
                userPinnedHz: appState.pinnedTonalBandHz,
              ),
              appState: appState,
              isDark: isDark,
              accent: accent,
            ),
          ],

          const SizedBox(height: 14),

          // REQUIREMENT 1: Explicit Data Provenance & Weighting Derivation Banner
          _buildProvenanceInfoBanner(context, appState, isDark, activeMode),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TOOLBAR BUILDER WITH ALL USER-SPECIFIED CONTROLS
  // ---------------------------------------------------------------------------
  Widget _buildModeToolbar(
    BuildContext context,
    List<String> frequencies,
    Color accent,
    OctavePlotMode activeMode,
    bool isMeasuringOrPaused,
  ) {
    final appState = Provider.of<AppState>(context, listen: false);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Row: Title, Provenance Chip, and Action Buttons
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    const Text(
                      '1/3-OCTAVE FREQUENCY ANALYSIS',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, letterSpacing: 0.8),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        widget.dataProvenance,
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: accent),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (activeMode == OctavePlotMode.savedTriple) ...[
                      if (appState.isConnected || appState.isDemo) ...[
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.download, size: 14),
                          label: const Text('Load SLM Result', style: TextStyle(fontSize: 12)),
                          onPressed: () {
                            appState.loadCurrentSlmResult();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Loaded current SLM result into Frequency Analysis.'),
                                duration: Duration(seconds: 3),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (_loadedSavedMeasurement != null)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.close, size: 14),
                          label: const Text('Close File', style: TextStyle(fontSize: 12)),
                          onPressed: () {
                            appState.clearActiveSavedMeasurement();
                            setState(() => _loadedSavedMeasurement = null);
                          },
                        )
                      else ...[
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.folder_open, size: 14),
                          label: const Text('Open File', style: TextStyle(fontSize: 12)),
                          onPressed: () => _pickAndLoadSavedFile(context, appState),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.sd_storage_outlined, size: 14),
                          label: const Text('Open from SLM', style: TextStyle(fontSize: 12)),
                          onPressed: () => _showSlmFilePicker(context, appState),
                        ),
                      ],
                      const SizedBox(width: 8),
                    ],
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: HbkgColors.greenDark,
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.file_download_outlined, size: 16),
                      label: const Text('Export Report', style: TextStyle(fontSize: 12)),
                      onPressed: () => _showExportDialog(context, frequencies),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Second Row: Range Filter Modes & Primary Mode Switcher
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Range Filter Modes
                if (widget.onFrequencyModeChanged != null)
                  SegmentedButton<FrequencyMode>(
                    style: const ButtonStyle(visualDensity: VisualDensity.compact),
                    segments: const [
                      ButtonSegment(value: FrequencyMode.infraSound, label: Text('Infra-sound (1Hz)')),
                      ButtonSegment(value: FrequencyMode.extended, label: Text('Extended (6.3Hz)')),
                      ButtonSegment(value: FrequencyMode.normal, label: Text('Normal (12.5Hz)')),
                    ],
                    selected: {widget.frequencyMode},
                    onSelectionChanged: (set) {
                      if (set.isNotEmpty) widget.onFrequencyModeChanged!(set.first);
                    },
                  ),

                // Plot Parameter Modes (Live, Measuring, Saved)
                SegmentedButton<OctavePlotMode>(
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: [
                    const ButtonSegment(value: OctavePlotMode.liveSingle, label: Text('Live')),
                    ButtonSegment(
                      value: OctavePlotMode.measuringDual,
                      label: const Text('Measuring'),
                      enabled: isMeasuringOrPaused,
                    ),
                    const ButtonSegment(value: OctavePlotMode.savedTriple, label: Text('Saved')),
                  ],
                  selected: {activeMode},
                  onSelectionChanged: (set) {
                    if (set.isNotEmpty) {
                      setState(() => _manualPlotMode = set.first);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Third Row: Controls Container for Weighting, Time Selection, Measurement Type, Bar Style
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withValues(alpha: 0.03)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : const Color(0xFFE2E8F0),
                ),
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  // REQUIREMENT 5: Frequency Weighting (Z, C, A checkboxes - Z default)
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Weighting: ',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                      _buildSimpleCheckbox(
                        label: 'Z',
                        value: _weightZ,
                        color: _resolveColor('Z'),
                        onChanged: (v) {
                          if (v == false && !_weightC && !_weightA) return; // Keep at least one
                          setState(() => _weightZ = v ?? true);
                          Provider.of<AppState>(context, listen: false).setDefaultFrequencyWeightings(z: _weightZ);
                        },
                      ),
                      const SizedBox(width: 4),
                      _buildSimpleCheckbox(
                        label: 'C',
                        value: _weightC,
                        color: _resolveColor('C'),
                        onChanged: (v) {
                          if (v == false && !_weightZ && !_weightA) return;
                          setState(() => _weightC = v ?? false);
                          Provider.of<AppState>(context, listen: false).setDefaultFrequencyWeightings(c: _weightC);
                        },
                      ),
                      const SizedBox(width: 4),
                      _buildSimpleCheckbox(
                        label: 'A',
                        value: _weightA,
                        color: _resolveColor('A'),
                        onChanged: (v) {
                          if (v == false && !_weightZ && !_weightC) return;
                          setState(() => _weightA = v ?? false);
                          Provider.of<AppState>(context, listen: false).setDefaultFrequencyWeightings(a: _weightA);
                        },
                      ),
                    ],
                  ),

                  // REQUIREMENT 6: Time Selection (Fast, Slow, Impulse)
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Time Selection: ',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                      SegmentedButton<OctaveTimeSelection>(
                        style: const ButtonStyle(visualDensity: VisualDensity.compact),
                        segments: const [
                          ButtonSegment(value: OctaveTimeSelection.fast, label: Text('Fast (F)', style: TextStyle(fontSize: 11))),
                          ButtonSegment(value: OctaveTimeSelection.slow, label: Text('Slow (S)', style: TextStyle(fontSize: 11))),
                          ButtonSegment(value: OctaveTimeSelection.impulse, label: Text('Impulse (I)', style: TextStyle(fontSize: 11))),
                        ],
                        selected: {_timeSelection},
                        onSelectionChanged: (set) {
                          if (set.isNotEmpty) setState(() => _timeSelection = set.first);
                        },
                      ),
                    ],
                  ),

                  // REQUIREMENT 8: Bar Style (Overlapping vs Grouped)
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Style: ',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                      SegmentedButton<OctaveBarStyle>(
                        style: const ButtonStyle(visualDensity: VisualDensity.compact),
                        segments: const [
                          ButtonSegment(value: OctaveBarStyle.overlapping, label: Text('Overlapping', style: TextStyle(fontSize: 11))),
                          ButtonSegment(value: OctaveBarStyle.grouped, label: Text('Grouped', style: TextStyle(fontSize: 11))),
                        ],
                        selected: {_barStyle},
                        onSelectionChanged: (set) {
                          if (set.isNotEmpty) setState(() => _barStyle = set.first);
                        },
                      ),
                    ],
                  ),

                  // Presentation Options (Only for Overlapping style)
                  if (_barStyle == OctaveBarStyle.overlapping) ...[
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Presentation: ',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                        SegmentedButton<OctaveChartPresentation>(
                          style: const ButtonStyle(visualDensity: VisualDensity.compact),
                          segments: const [
                            ButtonSegment(
                              value: OctaveChartPresentation.coloredBars,
                              label: Text('Colored Bars', style: TextStyle(fontSize: 11)),
                            ),
                            ButtonSegment(
                              value: OctaveChartPresentation.capsNormal,
                              label: Text('Caps (Normal)', style: TextStyle(fontSize: 11)),
                            ),
                            ButtonSegment(
                              value: OctaveChartPresentation.capsSmooth,
                              label: Text('Caps (Smooth)', style: TextStyle(fontSize: 11)),
                            ),
                          ],
                          selected: {_presentation},
                          onSelectionChanged: (set) {
                            if (set.isNotEmpty) setState(() => _presentation = set.first);
                          },
                        ),
                      ],
                    ),
                  ],

                  // Frequency Band Selection: Tone Detection | Dominant | Manual
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Band Selection: ',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                      SegmentedButton<FrequencyBandSelectionMode>(
                        style: const ButtonStyle(visualDensity: VisualDensity.compact),
                        segments: const [
                          ButtonSegment(
                            value: FrequencyBandSelectionMode.toneDetection,
                            label: Text('Tone Detection', style: TextStyle(fontSize: 11)),
                          ),
                          ButtonSegment(
                            value: FrequencyBandSelectionMode.dominant,
                            label: Text('Dominant', style: TextStyle(fontSize: 11)),
                          ),
                          ButtonSegment(
                            value: FrequencyBandSelectionMode.manual,
                            label: Text('Manual', style: TextStyle(fontSize: 11)),
                          ),
                        ],
                        selected: {appState.bandSelectionMode},
                        onSelectionChanged: (set) {
                          if (set.isNotEmpty) {
                            final mode = set.first;
                            appState.setBandSelectionMode(mode);
                            if (mode == FrequencyBandSelectionMode.manual || mode == FrequencyBandSelectionMode.toneDetection) {
                              setState(() {
                                _hoveredIndex = null;
                                _hoveredSubBand = null;
                              });
                            }
                          }
                        },
                      ),
                    ],
                  ),
                  if (appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection)
                    _buildTonalDetectionSettingsBar(context, appState, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MAIN CHART CARD WITH LAYER SELECTION & DYNAMIC OVERLAYS
  // ---------------------------------------------------------------------------
  Widget _buildSpectrumChartCard({
    required BuildContext context,
    required String projectName,
    required String fileName,
    required List<String> frequencies,
    required List<double> liveLzf,
    required List<double> liveLcf,
    required List<double> liveLaf,
    required List<double> liveLzs,
    required List<double> liveLcs,
    required List<double> liveLas,
    required List<double> liveLzi,
    required List<double> liveLci,
    required List<double> liveLai,
    required List<double> shortLeqZ,
    required List<double> shortLeqC,
    required List<double> shortLeqA,
    required List<double> cumulLeqZ,
    required List<double> cumulLeqC,
    required List<double> cumulLeqA,
    required List<double> spectrumL10,
    required List<double> spectrumL50,
    required List<double> spectrumL90,
    required double lafTotal,
    required double lcfTotal,
    required double lzfTotal,
    required double laeqTotal,
    required double lceqTotal,
    required double lzeqTotal,
    required bool isDark,
    required Color accent,
    required OctavePlotMode activeMode,
  }) {
    final double minDb = _extendRange ? -40.0 : 10.0;
    final double maxDb = _extendRange ? 140.0 : 90.0;
    final double rangeDb = maxDb - minDb;

    // Pick instantaneous level arrays according to time selection
    final List<double> instZ = _timeSelection == OctaveTimeSelection.fast
        ? liveLzf
        : (_timeSelection == OctaveTimeSelection.slow ? liveLzs : liveLzi);
    final List<double> instC = _timeSelection == OctaveTimeSelection.fast
        ? liveLcf
        : (_timeSelection == OctaveTimeSelection.slow ? liveLcs : liveLci);
    final List<double> instA = _timeSelection == OctaveTimeSelection.fast
        ? liveLaf
        : (_timeSelection == OctaveTimeSelection.slow ? liveLas : liveLai);

    final appState = context.watch<AppState>();
    final bandSelectionMode = appState.bandSelectionMode;
    final isToneMode = bandSelectionMode == FrequencyBandSelectionMode.toneDetection;

    final targetTonalLevels = activeMode == OctavePlotMode.liveSingle
        ? (_liveBarIsLeq ? shortLeqZ : instZ)
        : cumulLeqZ;
    final tonalResult = TonalDetectionEngine.analyze(
      frequencyLabels: frequencies,
      levels: targetTonalLevels,
      config: appState.tonalConfig,
      isStale: appState.isConnected && (appState.connectionStatus != ConnectionStatus.connected),
      isOverload: widget.data.isOverload,
      userPinnedHz: appState.pinnedTonalBandHz,
    );

    int? tonalPrimaryIndex;
    if (tonalResult.primaryDetection != null) {
      final pHz = tonalResult.primaryDetection!.primaryHz;
      for (int i = 0; i < frequencies.length; i++) {
        if ((TonalFrequencies.parseLabelToHz(frequencies[i]) ?? -1.0) == pHz) {
          tonalPrimaryIndex = i;
          break;
        }
      }
    }

    int? autoHighestBandIndex;
    if (bandSelectionMode == FrequencyBandSelectionMode.dominant) {
      final List<double> targetVals;
      if (_weightZ) {
        targetVals = activeMode == OctavePlotMode.liveSingle ? (_liveBarIsLeq ? shortLeqZ : instZ) : cumulLeqZ;
      } else if (_weightC) {
        targetVals = activeMode == OctavePlotMode.liveSingle ? (_liveBarIsLeq ? shortLeqC : instC) : cumulLeqC;
      } else if (_weightA) {
        targetVals = activeMode == OctavePlotMode.liveSingle ? (_liveBarIsLeq ? shortLeqA : instA) : cumulLeqA;
      } else {
        targetVals = const [];
      }
      if (targetVals.isNotEmpty) {
        double maxVal = -double.infinity;
        int maxIdx = -1;
        for (int i = 0; i < targetVals.length; i++) {
          if (targetVals[i] > maxVal && targetVals[i] > 0) {
            maxVal = targetVals[i];
            maxIdx = i;
          }
        }
        if (maxIdx != -1) autoHighestBandIndex = maxIdx;
      }
    }

    // Cursor Box Readout: Manual cursor & Auto Tone / Dominant Peak
    final effectiveInspectIndex = _hoveredIndex ??
        (isToneMode
            ? tonalPrimaryIndex
            : (bandSelectionMode == FrequencyBandSelectionMode.dominant ? autoHighestBandIndex : null));
    final isDominantMode = bandSelectionMode == FrequencyBandSelectionMode.dominant;

    final int? primaryToneIdx = tonalPrimaryIndex;
    final int? autoPeakIdx = autoHighestBandIndex;
    final int? manualIdx = _hoveredIndex;

    // Is there a distinct manual selection different from the auto-selected band?
    final bool hasDistinctManualSelection = manualIdx != null &&
        (isToneMode ? (manualIdx != primaryToneIdx) : (isDominantMode ? (manualIdx != autoPeakIdx) : false));

    // Title for manual cursor inspection
    String manualTitle = 'Manual Band';
    if (manualIdx == -10) {
      manualTitle = 'Manual: Total Broadband';
    } else if (manualIdx == -1) {
      manualTitle = 'Manual: Total A-Weighted';
    } else if (manualIdx == -2) {
      manualTitle = 'Manual: Total C-Weighted';
    } else if (manualIdx == -3) {
      manualTitle = 'Manual: Total Z-Weighted';
    } else if (manualIdx != null && manualIdx >= 0 && manualIdx < frequencies.length) {
      manualTitle = 'Manual (${frequencies[manualIdx]} Hz)';
    }

    // Auto / Primary card title, accent, icon, inspect index, and subtitle
    String primaryCardTitle;
    Color primaryCardAccent;
    IconData primaryCardIcon;
    int? primaryCardInspectIndex;
    String? primaryCardSubtitle;

    if (isToneMode) {
      primaryCardAccent = Colors.purpleAccent;
      primaryCardIcon = Icons.music_note;
      if (primaryToneIdx != null && primaryToneIdx < frequencies.length) {
        primaryCardTitle = 'Tone Detected (${frequencies[primaryToneIdx]} Hz)';
        primaryCardInspectIndex = primaryToneIdx;
      } else {
        primaryCardTitle = 'Tone Detection';
        primaryCardInspectIndex = hasDistinctManualSelection ? null : manualIdx;
        if (primaryToneIdx == null) {
          primaryCardSubtitle = 'No tonal prominence detected';
        }
      }
    } else if (isDominantMode) {
      primaryCardAccent = const Color(0xFF0284C7);
      primaryCardIcon = Icons.keyboard_double_arrow_up;
      if (autoPeakIdx != null && autoPeakIdx < frequencies.length) {
        primaryCardTitle = 'Highest Peak (${frequencies[autoPeakIdx]} Hz)';
        primaryCardInspectIndex = autoPeakIdx;
      } else {
        primaryCardTitle = 'Auto Dominant Peak';
        primaryCardInspectIndex = hasDistinctManualSelection ? null : manualIdx;
      }
    } else {
      // Manual Mode or General Cursor
      primaryCardAccent = const Color(0xFFF59E0B);
      primaryCardIcon = Icons.ads_click;
      primaryCardInspectIndex = manualIdx;
      if (manualIdx == -10) {
        primaryCardTitle = 'Cursor: Total Broadband';
      } else if (manualIdx == -1) {
        primaryCardTitle = 'Cursor: Total A-Weighted';
      } else if (manualIdx == -2) {
        primaryCardTitle = 'Cursor: Total C-Weighted';
      } else if (manualIdx == -3) {
        primaryCardTitle = 'Cursor: Total Z-Weighted';
      } else if (manualIdx != null && manualIdx >= 0 && manualIdx < frequencies.length) {
        primaryCardTitle = 'Cursor (${frequencies[manualIdx]} Hz)';
      } else {
        primaryCardTitle = 'Total Broadband';
      }
    }

    // Grid Lines
    final List<Widget> gridLines;
    if (_extendRange) {
      gridLines = [
        _buildGridLine('140', isDark),
        _buildGridLine('120', isDark),
        _buildGridLine('100', isDark),
        _buildGridLine('80', isDark),
        _buildGridLine('60', isDark),
        _buildGridLine('40', isDark),
        _buildGridLine('20', isDark),
        _buildGridLine('0', isDark),
        _buildGridLine('-20', isDark),
        _buildGridLine('-40', isDark),
      ];
    } else {
      gridLines = [
        _buildGridLine('90', isDark),
        _buildGridLine('80', isDark),
        _buildGridLine('70', isDark),
        _buildGridLine('60', isDark),
        _buildGridLine('50', isDark),
        _buildGridLine('40', isDark),
        _buildGridLine('30', isDark),
        _buildGridLine('20', isDark),
        _buildGridLine('10', isDark),
      ];
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Row: Project/File on Left; Extend Range & Palette on Right
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Project: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: HbkgColors.adaptiveTextSecondary(context))),
                        Text(projectName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('File: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: HbkgColors.adaptiveTextSecondary(context))),
                        Text(fileName, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: HbkgColors.adaptiveTextPrimary(context)), overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    InkWell(
                      onTap: () => setState(() => _extendRange = !_extendRange),
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: Checkbox(
                                value: _extendRange,
                                onChanged: (v) => setState(() => _extendRange = v ?? false),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Text('Extended (-40 to 140 dB)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.palette_outlined, size: 20),
                      tooltip: 'Customize Plot Colors',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _showColorCustomizationDialog(context),
                    ),
                    IconButton(
                      icon: Icon(
                        appState.frequencyTonalCardLayout == FrequencyTonalCardLayout.twoColumn
                            ? Icons.view_column_outlined
                            : Icons.view_agenda_outlined,
                        size: 20,
                      ),
                      tooltip: appState.frequencyTonalCardLayout == FrequencyTonalCardLayout.twoColumn
                          ? 'Readout Layout: 2 Columns (Side-by-Side)'
                          : 'Readout Layout: 2 Rows (Stacked)',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        final next = appState.frequencyTonalCardLayout == FrequencyTonalCardLayout.twoColumn
                            ? FrequencyTonalCardLayout.twoRow
                            : FrequencyTonalCardLayout.twoColumn;
                        appState.setFrequencyTonalCardLayout(next);
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // REQUIREMENT 3 & 4 & 7: Grouped Layer & Parameter Series Controls with Visual Borders
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Series / Layers: ', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextSecondary(context))),

                  if (activeMode == OctavePlotMode.liveSingle) ...[
                    // Live Mode Group 1: Bars (Option buttons: Leq default vs LF)
                    _buildLayerGroup(
                      context: context,
                      title: 'BARS',
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          InkWell(
                            onTap: () => setState(() => _liveBarIsLeq = true),
                            borderRadius: BorderRadius.circular(4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _liveBarIsLeq
                                    ? (isDark ? Colors.white24 : const Color(0xFFCBD5E1))
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: _liveBarIsLeq
                                      ? (isDark ? Colors.white54 : const Color(0xFF94A3B8))
                                      : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                                ),
                              ),
                              child: Text(
                                'Leq',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: HbkgColors.adaptiveTextPrimary(context),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () => setState(() => _liveBarIsLeq = false),
                            borderRadius: BorderRadius.circular(4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: !_liveBarIsLeq
                                    ? (isDark ? Colors.white24 : const Color(0xFFCBD5E1))
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: !_liveBarIsLeq
                                      ? (isDark ? Colors.white54 : const Color(0xFF94A3B8))
                                      : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                                ),
                              ),
                              child: Text(
                                'L$_timeSuffix',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: HbkgColors.adaptiveTextPrimary(context),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Live Mode Group 2: Caps (LZF default, LZeq, LCeq, LAeq, LCF, LAF)
                    _buildLayerGroup(
                      context: context,
                      title: 'CAPS (LIVE)',
                      child: Wrap(
                        spacing: 2,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _buildSeriesCheckbox(
                            label: 'LZeq',
                            color: _resolveCapColor('Z', isDark),
                            value: _liveCapLZeq,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLZeq = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'LCeq',
                            color: _resolveCapColor('C', isDark),
                            value: _liveCapLCeq,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLCeq = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'LAeq',
                            color: _resolveCapColor('A', isDark),
                            value: _liveCapLAeq,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLAeq = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'LZ$_timeSuffix',
                            color: _resolveCapColor('Z', isDark),
                            value: _liveCapLZF,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLZF = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'LC$_timeSuffix',
                            color: _resolveCapColor('C', isDark),
                            value: _liveCapLCF,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLCF = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'LA$_timeSuffix',
                            color: _resolveCapColor('A', isDark),
                            value: _liveCapLAF,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLAF = v ?? false),
                          ),
                        ],
                      ),
                    ),
                    // Live Mode Group 3: Cumulative Leq (Disabled/Idle)
                    _buildLayerGroup(
                      context: context,
                      title: 'CUMULATIVE (Leq)',
                      child: Tooltip(
                        message: 'Cumulative / Aggregated Leq is inactive in Live mode (requires active measurement)',
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 5,
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: Checkbox(value: false, onChanged: null, visualDensity: VisualDensity.compact),
                            ),
                            Text(
                              'Leq (Cumulative) [Idle]',
                              style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: HbkgColors.adaptiveTextSecondary(context).withValues(alpha: 0.5)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    // Measuring / Saved Mode Group 1: Primary Bars (Cumulative Leq)
                    _buildLayerGroup(
                      context: context,
                      title: 'PRIMARY BARS',
                      child: _buildSeriesCheckbox(
                        label: 'Leq (Cumulative Bars)',
                        color: _resolveColor('Z'),
                        value: _measShowLeqCumulative,
                        onChanged: (v) => setState(() => _measShowLeqCumulative = v ?? true),
                      ),
                    ),
                    // Measuring / Saved Mode Group 2: Statistical Percentiles (LN) with Weighting Toggle
                    _buildLayerGroup(
                      context: context,
                      title: 'PERCENTILES (LN)',
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          _buildSeriesCheckbox(
                            label: 'L${_percentileWeighting}10',
                            color: _resolveColor('L10'),
                            value: _measShowL10,
                            onChanged: (v) => setState(() => _measShowL10 = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'L${_percentileWeighting}50',
                            color: _resolveColor('L50'),
                            value: _measShowL50,
                            onChanged: (v) => setState(() => _measShowL50 = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'L${_percentileWeighting}90',
                            color: _resolveColor('L90'),
                            value: _measShowL90,
                            onChanged: (v) => setState(() => _measShowL90 = v ?? false),
                          ),
                          const SizedBox(width: 6),
                          _buildWeightingSegmented(
                            selected: _percentileWeighting,
                            onChanged: (val) => setState(() => _percentileWeighting = val),
                          ),
                        ],
                      ),
                    ),
                    // Measuring / Saved Mode Group 3: Caps (LZeq, LCeq, LAeq, LZF, LCF, LAF)
                    _buildLayerGroup(
                      context: context,
                      title: 'CAPS (LIVE)',
                      child: Wrap(
                        spacing: 2,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _buildSeriesCheckbox(
                            label: 'LZeq',
                            color: _resolveCapColor('Z', isDark),
                            value: _liveCapLZeq,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLZeq = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'LCeq',
                            color: _resolveCapColor('C', isDark),
                            value: _liveCapLCeq,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLCeq = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'LAeq',
                            color: _resolveCapColor('A', isDark),
                            value: _liveCapLAeq,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLAeq = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'LZ$_timeSuffix',
                            color: _resolveCapColor('Z', isDark),
                            value: _liveCapLZF,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLZF = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'LC$_timeSuffix',
                            color: _resolveCapColor('C', isDark),
                            value: _liveCapLCF,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLCF = v ?? false),
                          ),
                          _buildSeriesCheckbox(
                            label: 'LA$_timeSuffix',
                            color: _resolveCapColor('A', isDark),
                            value: _liveCapLAF,
                            isCap: true,
                            onChanged: (v) => setState(() => _liveCapLAF = v ?? false),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (activeMode == OctavePlotMode.savedTriple &&
                (_measShowL10 || _measShowL50 || _measShowL90) &&
                spectrumL10.every((v) => v <= 0)) ...[
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 14, color: Colors.amber),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '1/3-octave statistical percentiles (L10, L50, L90) are not present in this saved file (SLM template logged broadband percentiles only).',
                        style: TextStyle(fontSize: 11, color: isDark ? Colors.amber[200] : Colors.amber[900]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),

            // Scale Legend & Cursor Values Overlay Box (Dedicated Fixed Height: 165px prevents canvas jumping)
            SizedBox(
              height: 165,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      const SizedBox(height: 6),
                      Text(
                        activeMode == OctavePlotMode.liveSingle
                            ? 'Live Telemetry [dB]'
                            : 'Acoustic Spectrum [dB]',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextPrimary(context)),
                      ),
                      Text(
                        _extendRange ? 'Scale: -40 to 140 dB' : 'Scale: 10 to 90 dB',
                        style: TextStyle(fontSize: 10.5, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                    ],
                  ),
                  const Spacer(),

                  // Cursor & Tone / Dominant Info Cards (Placed horizontally or stacked in fixed 150px height)
                  Align(
                    alignment: Alignment.topRight,
                    child: appState.frequencyTonalCardLayout == FrequencyTonalCardLayout.twoRow
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _buildSpectrumInfoCard(
                                context: context,
                                title: primaryCardTitle,
                                accentColor: primaryCardAccent,
                                iconData: primaryCardIcon,
                                inspectIndex: primaryCardInspectIndex,
                                isDark: isDark,
                                activeMode: activeMode,
                                frequencies: frequencies,
                                shortLeqZ: shortLeqZ,
                                shortLeqC: shortLeqC,
                                shortLeqA: shortLeqA,
                                instZ: instZ,
                                instC: instC,
                                instA: instA,
                                cumulLeqZ: cumulLeqZ,
                                cumulLeqC: cumulLeqC,
                                cumulLeqA: cumulLeqA,
                                spectrumL10: spectrumL10,
                                spectrumL50: spectrumL50,
                                spectrumL90: spectrumL90,
                                lzfTotal: lzfTotal,
                                lcfTotal: lcfTotal,
                                lafTotal: lafTotal,
                                lzeqTotal: lzeqTotal,
                                lceqTotal: lceqTotal,
                                laeqTotal: laeqTotal,
                                appState: appState,
                                tonalResult: tonalResult,
                                isToneCard: isToneMode,
                                statusSubtitle: primaryCardSubtitle,
                                showClear: !hasDistinctManualSelection && manualIdx != null,
                                onClear: () => setState(() {
                                  _hoveredIndex = null;
                                  _hoveredSubBand = null;
                                }),
                              ),
                              if (hasDistinctManualSelection) ...[
                                const SizedBox(height: 4),
                                _buildSpectrumInfoCard(
                                  context: context,
                                  title: manualTitle,
                                  accentColor: const Color(0xFFF59E0B),
                                  iconData: Icons.ads_click,
                                  inspectIndex: manualIdx,
                                  isDark: isDark,
                                  activeMode: activeMode,
                                  frequencies: frequencies,
                                  shortLeqZ: shortLeqZ,
                                  shortLeqC: shortLeqC,
                                  shortLeqA: shortLeqA,
                                  instZ: instZ,
                                  instC: instC,
                                  instA: instA,
                                  cumulLeqZ: cumulLeqZ,
                                  cumulLeqC: cumulLeqC,
                                  cumulLeqA: cumulLeqA,
                                  spectrumL10: spectrumL10,
                                  spectrumL50: spectrumL50,
                                  spectrumL90: spectrumL90,
                                  lzfTotal: lzfTotal,
                                  lcfTotal: lcfTotal,
                                  lafTotal: lafTotal,
                                  lzeqTotal: lzeqTotal,
                                  lceqTotal: lceqTotal,
                                  laeqTotal: laeqTotal,
                                  appState: appState,
                                  tonalResult: tonalResult,
                                  showClear: true,
                                  onClear: () => setState(() {
                                    _hoveredIndex = null;
                                    _hoveredSubBand = null;
                                  }),
                                ),
                              ],
                            ],
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // When a distinct manual selection is active, show Manual card on the left
                              if (hasDistinctManualSelection) ...[
                                _buildSpectrumInfoCard(
                                  context: context,
                                  title: manualTitle,
                                  accentColor: const Color(0xFFF59E0B),
                                  iconData: Icons.ads_click,
                                  inspectIndex: manualIdx,
                                  isDark: isDark,
                                  activeMode: activeMode,
                                  frequencies: frequencies,
                                  shortLeqZ: shortLeqZ,
                                  shortLeqC: shortLeqC,
                                  shortLeqA: shortLeqA,
                                  instZ: instZ,
                                  instC: instC,
                                  instA: instA,
                                  cumulLeqZ: cumulLeqZ,
                                  cumulLeqC: cumulLeqC,
                                  cumulLeqA: cumulLeqA,
                                  spectrumL10: spectrumL10,
                                  spectrumL50: spectrumL50,
                                  spectrumL90: spectrumL90,
                                  lzfTotal: lzfTotal,
                                  lcfTotal: lcfTotal,
                                  lafTotal: lafTotal,
                                  lzeqTotal: lzeqTotal,
                                  lceqTotal: lceqTotal,
                                  laeqTotal: laeqTotal,
                                  appState: appState,
                                  tonalResult: tonalResult,
                                  showClear: true,
                                  onClear: () => setState(() {
                                    _hoveredIndex = null;
                                    _hoveredSubBand = null;
                                  }),
                                ),
                                const SizedBox(width: 8),
                              ],

                              // Primary / Auto Card on the right corner
                              _buildSpectrumInfoCard(
                                context: context,
                                title: primaryCardTitle,
                                accentColor: primaryCardAccent,
                                iconData: primaryCardIcon,
                                inspectIndex: primaryCardInspectIndex,
                                isDark: isDark,
                                activeMode: activeMode,
                                frequencies: frequencies,
                                shortLeqZ: shortLeqZ,
                                shortLeqC: shortLeqC,
                                shortLeqA: shortLeqA,
                                instZ: instZ,
                                instC: instC,
                                instA: instA,
                                cumulLeqZ: cumulLeqZ,
                                cumulLeqC: cumulLeqC,
                                cumulLeqA: cumulLeqA,
                                spectrumL10: spectrumL10,
                                spectrumL50: spectrumL50,
                                spectrumL90: spectrumL90,
                                lzfTotal: lzfTotal,
                                lcfTotal: lcfTotal,
                                lafTotal: lafTotal,
                                lzeqTotal: lzeqTotal,
                                lceqTotal: lceqTotal,
                                laeqTotal: laeqTotal,
                                appState: appState,
                                tonalResult: tonalResult,
                                isToneCard: isToneMode,
                                statusSubtitle: primaryCardSubtitle,
                                showClear: !hasDistinctManualSelection && manualIdx != null,
                                onClear: () => setState(() {
                                  _hoveredIndex = null;
                                  _hoveredSubBand = null;
                                }),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Bar Chart Canvas (Height: 260px)
            SizedBox(
              height: 260,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: gridLines,
                        ),
                      ),

                      // Bars / Line Chart Container: 1/3 Octave Bands + Separated Right Total Columns
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 28.0, top: 8.0, bottom: 2.0),
                          child: Builder(
                            builder: (context) {
                              // Assemble line series for line chart presentation
                              final List<_LineSeries> lineSeriesList = [];
                              if (activeMode == OctavePlotMode.liveSingle) {
                                if (_liveBarIsLeq) {
                                  if (_weightZ) lineSeriesList.add(_LineSeries(label: 'LZeq,t', color: _resolveBarColor('Z'), values: shortLeqZ));
                                  if (_weightC) lineSeriesList.add(_LineSeries(label: 'LCeq,t', color: _resolveBarColor('C'), values: shortLeqC));
                                  if (_weightA) lineSeriesList.add(_LineSeries(label: 'LAeq,t', color: _resolveBarColor('A'), values: shortLeqA));
                                } else {
                                  if (_weightZ) lineSeriesList.add(_LineSeries(label: 'LZ$_timeSuffix', color: _resolveBarColor('Z'), values: instZ));
                                  if (_weightC) lineSeriesList.add(_LineSeries(label: 'LC$_timeSuffix', color: _resolveBarColor('C'), values: instC));
                                  if (_weightA) lineSeriesList.add(_LineSeries(label: 'LA$_timeSuffix', color: _resolveBarColor('A'), values: instA));
                                }
                                if (_liveCapLZeq) lineSeriesList.add(_LineSeries(label: 'LZeq (Cap)', color: _resolveCapColor('Z', isDark), values: shortLeqZ, isDashed: true));
                                if (_liveCapLCeq) lineSeriesList.add(_LineSeries(label: 'LCeq (Cap)', color: _resolveCapColor('C', isDark), values: shortLeqC, isDashed: true));
                                if (_liveCapLAeq) lineSeriesList.add(_LineSeries(label: 'LAeq (Cap)', color: _resolveCapColor('A', isDark), values: shortLeqA, isDashed: true));
                                if (_liveCapLZF) lineSeriesList.add(_LineSeries(label: 'LZ$_timeSuffix (Cap)', color: _resolveCapColor('Z', isDark), values: instZ, isDashed: true));
                                if (_liveCapLCF) lineSeriesList.add(_LineSeries(label: 'LC$_timeSuffix (Cap)', color: _resolveCapColor('C', isDark), values: instC, isDashed: true));
                                if (_liveCapLAF) lineSeriesList.add(_LineSeries(label: 'LA$_timeSuffix (Cap)', color: _resolveCapColor('A', isDark), values: instA, isDashed: true));
                              } else {
                                // Measuring / Saved Mode
                                if (_measShowLeqCumulative) {
                                  if (_weightZ) lineSeriesList.add(_LineSeries(label: 'LZeq', color: _resolveColor('Z'), values: cumulLeqZ));
                                  if (_weightC) lineSeriesList.add(_LineSeries(label: 'LCeq', color: _resolveColor('C'), values: cumulLeqC));
                                  if (_weightA) lineSeriesList.add(_LineSeries(label: 'LAeq', color: _resolveColor('A'), values: cumulLeqA));
                                }
                                if (_measShowL10) lineSeriesList.add(_LineSeries(label: 'L${_percentileWeighting}10', color: _resolveColor('L10'), values: spectrumL10));
                                if (_measShowL50) lineSeriesList.add(_LineSeries(label: 'L${_percentileWeighting}50', color: _resolveColor('L50'), values: spectrumL50));
                                if (_measShowL90) lineSeriesList.add(_LineSeries(label: 'L${_percentileWeighting}90', color: _resolveColor('L90'), values: spectrumL90));

                                if (_liveCapLZeq) lineSeriesList.add(_LineSeries(label: 'LZeq (Cap)', color: _resolveCapColor('Z', isDark), values: shortLeqZ, isDashed: true));
                                if (_liveCapLCeq) lineSeriesList.add(_LineSeries(label: 'LCeq (Cap)', color: _resolveCapColor('C', isDark), values: shortLeqC, isDashed: true));
                                if (_liveCapLAeq) lineSeriesList.add(_LineSeries(label: 'LAeq (Cap)', color: _resolveCapColor('A', isDark), values: shortLeqA, isDashed: true));
                                if (_liveCapLZF) lineSeriesList.add(_LineSeries(label: 'LZ$_timeSuffix (Cap)', color: _resolveCapColor('Z', isDark), values: instZ, isDashed: true));
                                if (_liveCapLCF) lineSeriesList.add(_LineSeries(label: 'LC$_timeSuffix (Cap)', color: _resolveCapColor('C', isDark), values: instC, isDashed: true));
                                if (_liveCapLAF) lineSeriesList.add(_LineSeries(label: 'LA$_timeSuffix (Cap)', color: _resolveCapColor('A', isDark), values: instA, isDashed: true));
                              }

                              // Distinct A, C & Z total columns on the right
                              // In Live mode, levels are dynamic and driven by _liveBarIsLeq
                              final double liveTotalA = _liveBarIsLeq
                                  ? (widget.data.laeqShort > 0 ? widget.data.laeqShort : lafTotal)
                                  : lafTotal;
                              final double liveTotalC = _liveBarIsLeq
                                  ? (widget.data.lcf > 0 ? widget.data.lcf : lcfTotal)
                                  : lcfTotal;
                              final double liveTotalZ = _liveBarIsLeq
                                  ? (widget.data.lzf > 0 ? widget.data.lzf : lzfTotal)
                                  : lzfTotal;

                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  // 1/3 Octave Spectral Area: Bars or Caps (Smooth) Line Chart
                                  Expanded(
                                    child: (_barStyle == OctaveBarStyle.overlapping &&
                                            _presentation == OctaveChartPresentation.capsSmooth)
                                        ? _buildLineChart(
                                            frequencies: frequencies,
                                            seriesList: lineSeriesList,
                                            minDb: minDb,
                                            maxDb: maxDb,
                                            isSmoothed: true,
                                            isDark: isDark,
                                            accent: accent,
                                          )
                                        : Row(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: List.generate(frequencies.length, (idx) {
                                              final freq = frequencies[idx];

                                              // Pick values according to mode and selections
                                              final double valZ;
                                              final double valC;
                                              final double valA;
                                              final double? valCap;
                                              final List<(double val, Color col, String label)>? customBars;
                                              final List<(double val, Color col, String label)>? customCaps;

                                              if (activeMode == OctavePlotMode.liveSingle) {
                                                final bars = <(double val, Color col, String label)>[];
                                                if (_liveBarIsLeq) {
                                                  if (_weightZ && shortLeqZ[idx] > minDb) bars.add((shortLeqZ[idx], _resolveBarColor('Z'), 'LZeq'));
                                                  if (_weightC && shortLeqC[idx] > minDb) bars.add((shortLeqC[idx], _resolveBarColor('C'), 'LCeq'));
                                                  if (_weightA && shortLeqA[idx] > minDb) bars.add((shortLeqA[idx], _resolveBarColor('A'), 'LAeq'));
                                                } else {
                                                  if (_weightZ && instZ[idx] > minDb) bars.add((instZ[idx], _resolveBarColor('Z'), 'LZ$_timeSuffix'));
                                                  if (_weightC && instC[idx] > minDb) bars.add((instC[idx], _resolveBarColor('C'), 'LC$_timeSuffix'));
                                                  if (_weightA && instA[idx] > minDb) bars.add((instA[idx], _resolveBarColor('A'), 'LA$_timeSuffix'));
                                                }
                                                customBars = bars;

                                                final caps = <(double val, Color col, String label)>[];
                                                if (_liveCapLZeq && shortLeqZ[idx] > minDb) caps.add((shortLeqZ[idx], _resolveCapColor('Z', isDark), 'LZeq'));
                                                if (_liveCapLCeq && shortLeqC[idx] > minDb) caps.add((shortLeqC[idx], _resolveCapColor('C', isDark), 'LCeq'));
                                                if (_liveCapLAeq && shortLeqA[idx] > minDb) caps.add((shortLeqA[idx], _resolveCapColor('A', isDark), 'LAeq'));
                                                if (_liveCapLZF && instZ[idx] > minDb) caps.add((instZ[idx], _resolveCapColor('Z', isDark), 'LZ$_timeSuffix'));
                                                if (_liveCapLCF && instC[idx] > minDb) caps.add((instC[idx], _resolveCapColor('C', isDark), 'LC$_timeSuffix'));
                                                if (_liveCapLAF && instA[idx] > minDb) caps.add((instA[idx], _resolveCapColor('A', isDark), 'LA$_timeSuffix'));
                                                customCaps = caps;

                                                valZ = 0.0;
                                                valC = 0.0;
                                                valA = 0.0;
                                                valCap = null;
                                              } else {
                                                // Measuring / Saved Mode
                                                customBars = null;
                                                valZ = cumulLeqZ[idx];
                                                valC = cumulLeqC[idx];
                                                valA = cumulLeqA[idx];

                                                final caps = <(double val, Color col, String label)>[];
                                                if (_liveCapLZeq && shortLeqZ[idx] > minDb) caps.add((shortLeqZ[idx], _resolveCapColor('Z', isDark), 'LZeq'));
                                                if (_liveCapLCeq && shortLeqC[idx] > minDb) caps.add((shortLeqC[idx], _resolveCapColor('C', isDark), 'LCeq'));
                                                if (_liveCapLAeq && shortLeqA[idx] > minDb) caps.add((shortLeqA[idx], _resolveCapColor('A', isDark), 'LAeq'));
                                                if (_liveCapLZF && instZ[idx] > minDb) caps.add((instZ[idx], _resolveCapColor('Z', isDark), 'LZ$_timeSuffix'));
                                                if (_liveCapLCF && instC[idx] > minDb) caps.add((instC[idx], _resolveCapColor('C', isDark), 'LC$_timeSuffix'));
                                                if (_liveCapLAF && instA[idx] > minDb) caps.add((instA[idx], _resolveCapColor('A', isDark), 'LA$_timeSuffix'));
                                                customCaps = caps.isNotEmpty ? caps : null;
                                                valCap = null;
                                              }

                                              final double l10 = spectrumL10[idx];
                                              final double l50 = spectrumL50[idx];
                                              final double l90 = spectrumL90[idx];

                                              final isHovered = _hoveredIndex == idx;

                                              return Expanded(
                                                child: InkWell(
                                                  onTap: () => setState(() {
                                                    if (_hoveredIndex == idx && _hoveredSubBand == null) {
                                                      _hoveredIndex = null;
                                                      _hoveredSubBand = null;
                                                    } else {
                                                      _hoveredIndex = idx;
                                                      _hoveredSubBand = null;
                                                    }
                                                  }),
                                                  child: Builder(
                                                    builder: (context) {
                                                      final freqHz = TonalFrequencies.parseLabelToHz(freq) ?? -999.0;
                                                      final isToneDetected = isToneMode && tonalResult.detectedBandsHz.contains(freqHz);
                                                      final isTonePrimary = isToneMode && tonalResult.primaryDetection?.primaryHz == freqHz;
                                                      final isPairedTone = isToneMode && tonalResult.detections.any((d) => d.isPairedPeak && d.allInvolvedBandsHz.contains(freqHz));

                                                      return Padding(
                                                        padding: const EdgeInsets.symmetric(horizontal: 1.0),
                                                        child: _buildContextAwareBar(
                                                          activeMode: activeMode,
                                                          freqIndex: idx,
                                                          freq: freq,
                                                          valA: valA,
                                                          valC: valC,
                                                          valZ: valZ,
                                                          valL10: l10,
                                                          valL50: l50,
                                                          valL90: l90,
                                                          valCap: valCap,
                                                          customBars: customBars,
                                                          customCaps: customCaps,
                                                          minDb: minDb,
                                                          rangeDb: rangeDb,
                                                          isHovered: isHovered,
                                                          isHighestPeak: bandSelectionMode == FrequencyBandSelectionMode.dominant && autoHighestBandIndex == idx,
                                                          isToneDetected: isToneDetected,
                                                          isTonePrimary: isTonePrimary,
                                                          isPairedTone: isPairedTone,
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                              );
                                            }),
                                          ),
                                  ),

                                  // Vertical divider
                                  Container(
                                    width: 1.5,
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                    color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                                  ),

                                  // Distinct Total Broadband Column(s) on the right
                                  SizedBox(
                                    width: _barStyle == OctaveBarStyle.overlapping ? 36.0 : 90.0,
                                    child: _barStyle == OctaveBarStyle.overlapping
                                        ? _buildOverlappingTotalColumn(
                                            activeMode: activeMode,
                                            liveTotalZ: liveTotalZ,
                                            liveTotalC: liveTotalC,
                                            liveTotalA: liveTotalA,
                                            lzfTotal: lzfTotal,
                                            lcfTotal: lcfTotal,
                                            lafTotal: lafTotal,
                                            lzeqTotal: lzeqTotal,
                                            lceqTotal: lceqTotal,
                                            laeqTotal: laeqTotal,
                                            minDb: minDb,
                                            rangeDb: rangeDb,
                                            isDark: isDark,
                                          )
                                        : Row(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              // Column 1: Z (Flat Z unweighted first)
                                              if (_weightZ)
                                                Expanded(
                                                  child: InkWell(
                                                    onTap: () => setState(() => _hoveredIndex = _hoveredIndex == -3 ? null : -3),
                                                    child: Padding(
                                                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                                                      child: _buildSingleTotalColumn(
                                                        val: activeMode == OctavePlotMode.liveSingle ? liveTotalZ : lzeqTotal,
                                                        caps: [
                                                          if (_liveCapLZeq && liveTotalZ > minDb) (liveTotalZ, _resolveCapColor('Z', isDark)),
                                                          if (_liveCapLZF && lzfTotal > minDb) (lzfTotal, _resolveCapColor('Z', isDark)),
                                                        ],
                                                        color: _resolveBarColor('Z'),
                                                        minDb: minDb,
                                                        rangeDb: rangeDb,
                                                        isHovered: _hoveredIndex == -3,
                                                        tooltipMessage: activeMode == OctavePlotMode.liveSingle
                                                            ? 'Total Z: ${_liveBarIsLeq ? "LZeq,t" : "LZ$_timeSuffix"}=${liveTotalZ.toStringAsFixed(1)} dB'
                                                            : 'Total LZeq: ${lzeqTotal.toStringAsFixed(1)} dB',
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              // Column 2: C (Middle)
                                              if (_weightC)
                                                Expanded(
                                                  child: InkWell(
                                                    onTap: () => setState(() => _hoveredIndex = _hoveredIndex == -2 ? null : -2),
                                                    child: Padding(
                                                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                                                      child: _buildSingleTotalColumn(
                                                        val: activeMode == OctavePlotMode.liveSingle ? liveTotalC : lceqTotal,
                                                        caps: [
                                                          if (_liveCapLCeq && liveTotalC > minDb) (liveTotalC, _resolveCapColor('C', isDark)),
                                                          if (_liveCapLCF && lcfTotal > minDb) (lcfTotal, _resolveCapColor('C', isDark)),
                                                        ],
                                                        color: _resolveBarColor('C'),
                                                        minDb: minDb,
                                                        rangeDb: rangeDb,
                                                        isHovered: _hoveredIndex == -2,
                                                        tooltipMessage: activeMode == OctavePlotMode.liveSingle
                                                            ? 'Total C: ${_liveBarIsLeq ? "LCeq,t" : "LC$_timeSuffix"}=${liveTotalC > minDb ? liveTotalC.toStringAsFixed(1) : "---"} dB'
                                                            : (lceqTotal > minDb ? 'Total LCeq: ${lceqTotal.toStringAsFixed(1)} dB' : 'Total LCeq: --- (Disabled / Not Logged)'),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              // Column 3: A (Right)
                                              if (_weightA)
                                                Expanded(
                                                  child: InkWell(
                                                    onTap: () => setState(() => _hoveredIndex = _hoveredIndex == -1 ? null : -1),
                                                    child: Padding(
                                                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                                                      child: _buildSingleTotalColumn(
                                                        val: activeMode == OctavePlotMode.liveSingle ? liveTotalA : laeqTotal,
                                                        caps: [
                                                          if (_liveCapLAeq && liveTotalA > minDb) (liveTotalA, _resolveCapColor('A', isDark)),
                                                          if (_liveCapLAF && lafTotal > minDb) (lafTotal, _resolveCapColor('A', isDark)),
                                                        ],
                                                        color: _resolveBarColor('A'),
                                                        minDb: minDb,
                                                        rangeDb: rangeDb,
                                                        isHovered: _hoveredIndex == -1,
                                                        tooltipMessage: activeMode == OctavePlotMode.liveSingle
                                                            ? 'Total A: ${_liveBarIsLeq ? "LAeq,t" : "LA$_timeSuffix"}=${liveTotalA.toStringAsFixed(1)} dB'
                                                            : 'Total LAeq: ${laeqTotal.toStringAsFixed(1)} dB',
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),

                      // Vertical Cursor Lines: manual cursor (amber) and tone primary / auto peak (purple / sky blue)
                      if (hasDistinctManualSelection && manualIdx >= 0 && manualIdx < frequencies.length) ...[
                        _buildVerticalCursorOverlay(
                          selectedIndex: manualIdx,
                          totalBands: frequencies.length,
                          totalWidth: constraints.maxWidth,
                          color: const Color(0xFFF59E0B),
                        ),
                      ],
                      if (primaryCardInspectIndex != null && primaryCardInspectIndex >= 0 && primaryCardInspectIndex < frequencies.length) ...[
                        _buildVerticalCursorOverlay(
                          selectedIndex: primaryCardInspectIndex,
                          totalBands: frequencies.length,
                          totalWidth: constraints.maxWidth,
                          color: primaryCardAccent,
                        ),
                      ] else if (!hasDistinctManualSelection && effectiveInspectIndex != null && effectiveInspectIndex >= 0 && effectiveInspectIndex < frequencies.length) ...[
                        _buildVerticalCursorOverlay(
                          selectedIndex: effectiveInspectIndex,
                          totalBands: frequencies.length,
                          totalWidth: constraints.maxWidth,
                          color: primaryCardAccent,
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),

            const SizedBox(height: 6),

            // X-Axis Labels
            Padding(
              padding: const EdgeInsets.only(left: 28.0),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: List.generate(frequencies.length, (idx) {
                        final freq = frequencies[idx];
                        final isTick = isMajorOctaveTick(freq, widget.frequencyMode);
                        return Expanded(
                          child: InkWell(
                            onTap: () => setState(() {
                              _hoveredIndex = _hoveredIndex == idx ? null : idx;
                              _hoveredSubBand = null;
                            }),
                            child: Center(
                              child: Text(
                                isTick ? freq : '',
                                style: TextStyle(
                                  fontSize: 9.0,
                                  fontWeight: FontWeight.w600,
                                  color: HbkgColors.adaptiveTextSecondary(context),
                                ),
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.visible,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 17.5),
                  SizedBox(
                    width: _barStyle == OctaveBarStyle.overlapping ? 36.0 : 90.0,
                    child: _barStyle == OctaveBarStyle.overlapping
                        ? Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Total',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: _hoveredIndex != null && _hoveredIndex! < 0
                                      ? Colors.amberAccent
                                      : HbkgColors.adaptiveTextSecondary(context),
                                ),
                              ),
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: activeMode == OctavePlotMode.liveSingle
                                ? [
                                    if (_weightZ) Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(_liveBarIsLeq ? 'LZeq' : 'LZ$_timeSuffix', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _resolveColor('Z')))))),
                                    if (_weightC) Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(_liveBarIsLeq ? 'LCeq' : 'LC$_timeSuffix', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _resolveColor('C')))))),
                                    if (_weightA) Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(_liveBarIsLeq ? 'LAeq' : 'LA$_timeSuffix', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _resolveColor('A')))))),
                                  ]
                                : [
                                    if (_weightZ) Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text('LZeq', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: _resolveColor('Z')))))),
                                    if (_weightC) Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text('LCeq', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: _resolveColor('C')))))),
                                    if (_weightA) Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text('LAeq', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: _resolveColor('A')))))),
                                  ],
                          ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 2),
            Center(
              child: Text(
                '[Hz]',
                style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CONTEXT-AWARE BAR BUILDER: OVERLAPPING VS GROUPED + INVERSION HANDLING
  // ---------------------------------------------------------------------------
  Widget _buildContextAwareBar({
    required OctavePlotMode activeMode,
    int? freqIndex,
    required String freq,
    required double valA,
    required double valC,
    required double valZ,
    required double valL10,
    required double valL50,
    required double valL90,
    double? valCap,
    List<(double val, Color col, String label)>? customBars,
    List<(double val, Color col, String label)>? customCaps,
    required double minDb,
    required double rangeDb,
    required bool isHovered,
    bool isHighestPeak = false,
    bool isToneDetected = false,
    bool isTonePrimary = false,
    bool isPairedTone = false,
  }) {
    final List<(double val, Color col, String label)> activeBars = [];
    final List<(double val, Color col, String label)> activeCaps = [];

    if (customBars != null) {
      activeBars.addAll(customBars);
    } else {
      // Add selected frequency weightings
      if (_weightZ && valZ > minDb) activeBars.add((valZ, _resolveBarColor('Z'), activeMode == OctavePlotMode.liveSingle ? 'LZ$_timeSuffix' : 'LZeq'));
      if (_weightC && valC > minDb) activeBars.add((valC, _resolveBarColor('C'), activeMode == OctavePlotMode.liveSingle ? 'LC$_timeSuffix' : 'LCeq'));
      if (_weightA && valA > minDb) activeBars.add((valA, _resolveBarColor('A'), activeMode == OctavePlotMode.liveSingle ? 'LA$_timeSuffix' : 'LAeq'));

      // In Measuring / Saved modes, add percentiles if enabled
      if (activeMode != OctavePlotMode.liveSingle) {
        if (_measShowL10 && valL10 > minDb) activeBars.add((valL10, _resolveColor('L10'), 'L10'));
        if (_measShowL50 && valL50 > minDb) activeBars.add((valL50, _resolveColor('L50'), 'L50'));
        if (_measShowL90 && valL90 > minDb) activeBars.add((valL90, _resolveColor('L90'), 'L90'));
      }
    }

    if (customCaps != null) {
      activeCaps.addAll(customCaps);
    } else if (valCap != null && valCap > minDb) {
      final capLabel = 'Cap';
      activeCaps.add((valCap, _resolveColor('Cap'), capLabel));
    }

    if (activeBars.isEmpty && activeCaps.isEmpty) {
      return const SizedBox();
    }

    // Build tooltip message
    final sb = StringBuffer('$freq Hz:\n');
    for (final b in activeBars) {
      sb.writeln('${b.$3}: ${b.$1.toStringAsFixed(1)} dB');
    }
    for (final c in activeCaps) {
      sb.writeln('${c.$3}: ${c.$1.toStringAsFixed(1)} dB');
    }

    Widget barsWidget;

    if (_barStyle == OctaveBarStyle.overlapping) {
      // REQUIREMENT 8: OVERLAPPING BARS (Default)
      // Layering Order: Z behind -> C in middle -> A on top
      // Percentiles: L10 behind -> L50 middle -> L90 on top
      final List<Widget> layers = [];

      // Sort layers so back-to-front rendering matches required order
      // Order priority: Z (1), L10 (2), C (3), L50 (4), L90 (5), A (6)
      int orderPriority(String lbl) {
        if (lbl.contains('Z')) return lbl.contains('eq') ? 1 : 2;
        if (lbl == 'L10') return 3;
        if (lbl.contains('C')) return lbl.contains('eq') ? 4 : 5;
        if (lbl == 'L50') return 6;
        if (lbl == 'L90') return 7;
        if (lbl.contains('A')) return lbl.contains('eq') ? 8 : 9;
        return 10;
      }

      final sortedBars = List.of(activeBars)..sort((a, b) => orderPriority(a.$3).compareTo(orderPriority(b.$3)));

      for (final bar in sortedBars) {
        final fraction = ((bar.$1 - minDb) / rangeDb).clamp(0.01, 1.0);

        if (_presentation == OctaveChartPresentation.capsNormal) {
          // Caps (Normal): Disconnected horizontal cap segment for each weighting at its dB height
          // Thicker than the live cap line (~4.5px vs 3.5px)
          layers.add(
            FractionallySizedBox(
              heightFactor: fraction,
              widthFactor: 1.0,
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: bar.$2,
                    borderRadius: BorderRadius.circular(1.5),
                    boxShadow: const [
                      BoxShadow(color: Colors.black45, blurRadius: 1.5, offset: Offset(0, 1)),
                    ],
                  ),
                ),
              ),
            ),
          );
        } else {
          // Colored Bars: Solid vertical bars
          layers.add(
            FractionallySizedBox(
              heightFactor: fraction,
              widthFactor: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  color: bar.$2.withValues(alpha: 0.92),
                  border: Border.all(
                    color: Colors.black45,
                    width: 0.5,
                  ),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(1.5)),
                ),
              ),
            ),
          );
        }
      }

      barsWidget = Stack(
        alignment: Alignment.bottomCenter,
        children: layers,
      );
    } else {
      // GROUPED BARS: Side-by-side with individual bar tap detection
      barsWidget = Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: activeBars.map((bar) {
          final fraction = ((bar.$1 - minDb) / rangeDb).clamp(0.01, 1.0);
          final String subBandKey = bar.$3.contains('Z')
              ? 'Z'
              : (bar.$3.contains('C') ? 'C' : (bar.$3.contains('A') ? 'A' : bar.$3));
          final bool isSubSelected = isHovered && _hoveredSubBand == subBandKey;

          return Expanded(
            child: InkWell(
              onTap: () {
                if (freqIndex != null) {
                  setState(() {
                    if (_hoveredIndex == freqIndex && _hoveredSubBand == subBandKey) {
                      _hoveredIndex = null;
                      _hoveredSubBand = null;
                    } else {
                      _hoveredIndex = freqIndex;
                      _hoveredSubBand = subBandKey;
                    }
                  });
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 0.5),
                child: FractionallySizedBox(
                  heightFactor: fraction,
                  child: Container(
                    decoration: BoxDecoration(
                      color: bar.$2,
                      border: Border.all(
                        color: isSubSelected ? const Color(0xFFFBBF24) : Colors.black38,
                        width: isSubSelected ? 2.0 : 0.5,
                      ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(1.5)),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      );
    }

    Widget content;
    if (activeCaps.isNotEmpty) {
      final List<Widget> capWidgets = [];
      for (final cap in activeCaps) {
        final double fractionCap = ((cap.$1 - minDb) / rangeDb).clamp(0.01, 1.0);
        capWidgets.add(
          FractionallySizedBox(
            heightFactor: fractionCap,
            widthFactor: 1.0,
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 3.5,
                decoration: BoxDecoration(
                  color: cap.$2,
                  borderRadius: BorderRadius.circular(1.5),
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 1.5, offset: Offset(0, 1)),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      content = Stack(
        alignment: Alignment.bottomCenter,
        children: [
          barsWidget,
          ...capWidgets,
        ],
      );
    } else {
      content = barsWidget;
    }

    return Tooltip(
      message: sb.toString().trim(),
      child: Container(
        decoration: isToneDetected
            ? BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black,
                  width: 3.0,
                ),
                borderRadius: BorderRadius.circular(2),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).brightness == Brightness.dark ? Colors.black87 : Colors.white70,
                    blurRadius: 2,
                    spreadRadius: 0.5,
                  ),
                ],
              )
            : (isHighestPeak
                ? BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark ? HbkgColors.peakBorderDark : HbkgColors.peakBorderLight,
                      width: 2.0,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  )
                : (isHovered
                    ? BoxDecoration(
                        border: Border.all(color: const Color(0xFFFBBF24), width: 2.0),
                        borderRadius: BorderRadius.circular(2),
                      )
                    : null)),
        child: content,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TOTAL COLUMN RENDERER
  // ---------------------------------------------------------------------------
  Widget _buildOverlappingTotalColumn({
    required OctavePlotMode activeMode,
    required double liveTotalZ,
    required double liveTotalC,
    required double liveTotalA,
    required double lzfTotal,
    required double lcfTotal,
    required double lafTotal,
    required double lzeqTotal,
    required double lceqTotal,
    required double laeqTotal,
    required double minDb,
    required double rangeDb,
    required bool isDark,
  }) {
    final double valZ = activeMode == OctavePlotMode.liveSingle ? liveTotalZ : lzeqTotal;
    final double valC = activeMode == OctavePlotMode.liveSingle ? liveTotalC : lceqTotal;
    final double valA = activeMode == OctavePlotMode.liveSingle ? liveTotalA : laeqTotal;

    final List<(double val, Color col, String lbl)> items = [];
    if (_weightZ && valZ > minDb) items.add((valZ, _resolveBarColor('Z'), 'Z'));
    if (_weightC && valC > minDb) items.add((valC, _resolveBarColor('C'), 'C'));
    if (_weightA && valA > minDb) items.add((valA, _resolveBarColor('A'), 'A'));

    final List<(double val, Color col, String lbl)> caps = [];
    if (_liveCapLZeq && liveTotalZ > minDb) caps.add((liveTotalZ, _resolveCapColor('Z', isDark), 'LZeq'));
    if (_liveCapLZF && lzfTotal > minDb) caps.add((lzfTotal, _resolveCapColor('Z', isDark), 'LZF'));
    if (_liveCapLCeq && liveTotalC > minDb) caps.add((liveTotalC, _resolveCapColor('C', isDark), 'LCeq'));
    if (_liveCapLCF && lcfTotal > minDb) caps.add((lcfTotal, _resolveCapColor('C', isDark), 'LCF'));
    if (_liveCapLAeq && liveTotalA > minDb) caps.add((liveTotalA, _resolveCapColor('A', isDark), 'LAeq'));
    if (_liveCapLAF && lafTotal > minDb) caps.add((lafTotal, _resolveCapColor('A', isDark), 'LAF'));

    if (items.isEmpty && caps.isEmpty) return const SizedBox();

    int orderPriority(String lbl) {
      if (lbl == 'Z') return 1;
      if (lbl == 'C') return 2;
      return 3;
    }

    final sorted = List.of(items)..sort((a, b) => orderPriority(a.$3).compareTo(orderPriority(b.$3)));
    final appState = context.read<AppState>();
    final hasHiddenWeighting = _weightA && (_weightZ || _weightC);
    final isInverted = appState.showInversionBorder &&
        hasHiddenWeighting &&
        valA > 0 &&
        ((_weightZ && valZ > 0 && valA > valZ) || (_weightC && valC > 0 && valA > valC));

    final isHovered = _hoveredIndex != null && _hoveredIndex! < 0;

    final barsWidget = Stack(
      alignment: Alignment.bottomCenter,
      children: sorted.map((item) {
        final fraction = ((item.$1 - minDb) / rangeDb).clamp(0.01, 1.0);
        final isFrontLayer = item.$3 == 'A';
        return FractionallySizedBox(
          heightFactor: fraction,
          widthFactor: 1.0,
          alignment: Alignment.bottomCenter,
          child: Container(
            decoration: BoxDecoration(
              color: item.$2,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
              border: Border.all(
                color: (isFrontLayer && isInverted)
                    ? Colors.yellowAccent
                    : (isHovered ? Colors.amberAccent : Colors.black26),
                width: (isFrontLayer && isInverted) ? 1.0 : (isHovered ? 1.2 : 0.5),
              ),
            ),
          ),
        );
      }).toList(),
    );

    final capWidgets = <Widget>[];
    for (final cap in caps) {
      final capFrac = ((cap.$1 - minDb) / rangeDb).clamp(0.01, 1.0);
      capWidgets.add(
        FractionallySizedBox(
          heightFactor: capFrac,
          widthFactor: 1.0,
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: 2.2,
              decoration: BoxDecoration(
                color: cap.$2,
                borderRadius: BorderRadius.circular(1.0),
                border: Border.all(color: isDark ? Colors.white70 : Colors.black45, width: 0.5),
                boxShadow: const [
                  BoxShadow(color: Colors.black45, blurRadius: 1.0, offset: Offset(0, 1)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final tooltipMsg = 'Total Broadband:\n'
        '${_weightZ ? "Z: ${valZ.toStringAsFixed(1)} dB\n" : ""}'
        '${_weightC ? "C: ${valC > 0 ? valC.toStringAsFixed(1) : "---"} dB\n" : ""}'
        '${_weightA ? "A: ${valA.toStringAsFixed(1)} dB" : ""}';

    return Tooltip(
      message: tooltipMsg.trim(),
      child: InkWell(
        onTap: () => setState(() => _hoveredIndex = _hoveredIndex == -1 ? null : -1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2.0),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              barsWidget,
              ...capWidgets,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSingleTotalColumn({
    required double val,
    double? valCap,
    List<(double val, Color col)>? caps,
    required Color color,
    Color? capColor,
    required double minDb,
    required double rangeDb,
    required bool isHovered,
    required String tooltipMessage,
  }) {
    final List<Widget> capLayers = [];
    if (caps != null && caps.isNotEmpty) {
      for (final c in caps) {
        if (c.$1 > 0) {
          final fractionCap = ((c.$1 - minDb) / rangeDb).clamp(0.01, 1.0);
          capLayers.add(
            FractionallySizedBox(
              heightFactor: fractionCap,
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: c.$2,
                    borderRadius: BorderRadius.circular(1.5),
                    boxShadow: const [
                      BoxShadow(color: Colors.black54, blurRadius: 1.5, offset: Offset(0, 1)),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
      }
    } else if (valCap != null && valCap > 0 && capColor != null) {
      final fractionCap = ((valCap - minDb) / rangeDb).clamp(0.01, 1.0);
      capLayers.add(
        FractionallySizedBox(
          heightFactor: fractionCap,
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: 3.5,
              decoration: BoxDecoration(
                color: capColor,
                borderRadius: BorderRadius.circular(1.5),
                boxShadow: const [
                  BoxShadow(color: Colors.black54, blurRadius: 1.5, offset: Offset(0, 1)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (val <= 0) {
      // Disabled / not logged baseline marker
      final Widget baseline = Container(
        height: 6,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.25),
          border: Border.all(color: color.withValues(alpha: 0.4), width: 0.5),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
        ),
      );
      final Widget childWidget = capLayers.isNotEmpty
          ? Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Align(alignment: Alignment.bottomCenter, child: baseline),
                ...capLayers,
              ],
            )
          : Align(alignment: Alignment.bottomCenter, child: baseline);

      return Tooltip(
        message: tooltipMessage,
        child: Container(
          decoration: isHovered
              ? BoxDecoration(
                  border: Border.all(color: const Color(0xFFFBBF24), width: 2.0),
                  borderRadius: BorderRadius.circular(2),
                )
              : null,
          child: childWidget,
        ),
      );
    }
    final double fraction = ((val - minDb) / rangeDb).clamp(0.01, 1.0);

    Widget bar = FractionallySizedBox(
      heightFactor: fraction,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: Colors.black38, width: 0.5),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
        ),
      ),
    );

    if (capLayers.isNotEmpty) {
      bar = Stack(
        alignment: Alignment.bottomCenter,
        children: [
          bar,
          ...capLayers,
        ],
      );
    }

    return Tooltip(
      message: tooltipMessage,
      child: Container(
        decoration: isHovered
            ? BoxDecoration(
                border: Border.all(color: const Color(0xFFFBBF24), width: 2.0),
                borderRadius: BorderRadius.circular(2),
              )
            : null,
        child: bar,
      ),
    );
  }

  Widget _buildVerticalCursorOverlay({
    required int selectedIndex,
    required int totalBands,
    required double totalWidth,
    Color color = const Color(0xFFF59E0B),
  }) {
    final totalSectionWidth = _barStyle == OctaveBarStyle.overlapping ? 36.0 : 90.0;
    final availableWidth = totalWidth - 28.0 - (totalSectionWidth + 17.5);
    if (availableWidth <= 0) return const SizedBox();
    final bandWidth = availableWidth / totalBands;
    final leftPos = 28.0 + (selectedIndex * bandWidth) + (bandWidth / 2) - 1.0;

    return Positioned(
      left: leftPos,
      top: 8.0,
      bottom: 2.0,
      child: IgnorePointer(
        child: Container(
          width: 2.0,
          color: color.withValues(alpha: 0.85),
        ),
      ),
    );
  }

  Widget _buildSpectrumInfoCard({
    required BuildContext context,
    required String title,
    required Color accentColor,
    required IconData iconData,
    required int? inspectIndex,
    required bool isDark,
    required OctavePlotMode activeMode,
    required List<String> frequencies,
    required List<double> shortLeqZ,
    required List<double> shortLeqC,
    required List<double> shortLeqA,
    required List<double> instZ,
    required List<double> instC,
    required List<double> instA,
    required List<double> cumulLeqZ,
    required List<double> cumulLeqC,
    required List<double> cumulLeqA,
    required List<double> spectrumL10,
    required List<double> spectrumL50,
    required List<double> spectrumL90,
    required double lzfTotal,
    required double lcfTotal,
    required double lafTotal,
    required double lzeqTotal,
    required double lceqTotal,
    required double laeqTotal,
    required AppState appState,
    TonalAnalysisResult? tonalResult,
    bool isToneCard = false,
    bool showClear = false,
    VoidCallback? onClear,
    String? statusSubtitle,
  }) {
    final bool isBroadbandHover = inspectIndex == null || inspectIndex < 0;

    return Container(
      constraints: BoxConstraints(
        minHeight: appState.frequencyTonalCardLayout == FrequencyTonalCardLayout.twoRow ? 65.0 : 138.0,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161920) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: accentColor.withValues(alpha: 0.9), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.08),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Icon(iconData, size: 12, color: accentColor),
              const SizedBox(width: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: HbkgColors.adaptiveTextPrimary(context),
                ),
              ),
              if (showClear && onClear != null) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: onClear,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white12 : Colors.black12,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close, size: 10, color: isDark ? Colors.white70 : Colors.black87),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 3),
          if (statusSubtitle != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                statusSubtitle,
                style: TextStyle(
                  fontSize: 10,
                  fontStyle: FontStyle.italic,
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              ),
            ),

          // Explicit Indicator Badge distinguishing Total Broadband vs 1/3-Octave Single Band
          Container(
            margin: const EdgeInsets.only(top: 2, bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              isBroadbandHover
                  ? 'TOTAL BROADBAND'
                  : (inspectIndex < frequencies.length
                      ? '1/3-OCTAVE BAND (${frequencies[inspectIndex]} Hz)'
                      : '1/3-OCTAVE BAND'),
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: isDark ? Colors.white70 : const Color(0xFF475569),
              ),
            ),
          ),

          if (isBroadbandHover) ...[
            // Always display all 3 Broadband Totals (Z, C, A) regardless of band filter checkboxes
            if (activeMode == OctavePlotMode.liveSingle) ...[
              _buildCursorRow(
                label: _liveBarIsLeq ? 'Total LZeq,t' : 'Total LZ$_timeSuffix',
                val: _liveBarIsLeq ? (widget.data.lzf > 0 ? widget.data.lzf : lzfTotal) : lzfTotal,
                color: _resolveColor('Z'),
                isHighlighted: inspectIndex == -3,
              ),
              _buildCursorRow(
                label: _liveBarIsLeq ? 'Total LCeq,t' : 'Total LC$_timeSuffix',
                val: _liveBarIsLeq ? (widget.data.lcf > 0 ? widget.data.lcf : lcfTotal) : lcfTotal,
                color: _resolveColor('C'),
                isHighlighted: inspectIndex == -2,
              ),
              _buildCursorRow(
                label: _liveBarIsLeq ? 'Total LAeq,t' : 'Total LA$_timeSuffix',
                val: _liveBarIsLeq ? (widget.data.laeqShort > 0 ? widget.data.laeqShort : lafTotal) : lafTotal,
                color: _resolveColor('A'),
                isHighlighted: inspectIndex == -1,
              ),
            ] else ...[
              _buildCursorRow(
                label: 'Total LZeq',
                val: lzeqTotal,
                color: _resolveColor('Z'),
                isHighlighted: inspectIndex == -3,
              ),
              _buildCursorRow(
                label: 'Total LCeq',
                val: lceqTotal,
                color: _resolveColor('C'),
                isHighlighted: inspectIndex == -2,
                statusText: (lceqTotal <= 0) ? '--- (Disabled)' : null,
              ),
              _buildCursorRow(
                label: 'Total LAeq',
                val: laeqTotal,
                color: _resolveColor('A'),
                isHighlighted: inspectIndex == -1,
              ),
            ],
          ] else if (inspectIndex < frequencies.length) ...[
            if (activeMode == OctavePlotMode.liveSingle) ...[
              if (_liveBarIsLeq) ...[
                if (_weightZ)
                  _buildCursorRow(
                    label: 'Band LZeq,t',
                    val: shortLeqZ[inspectIndex],
                    color: _resolveBarColor('Z'),
                    isHighlighted: false,
                  ),
                if (_weightC)
                  _buildCursorRow(
                    label: 'Band LCeq,t',
                    val: shortLeqC[inspectIndex],
                    color: _resolveBarColor('C'),
                    isHighlighted: false,
                  ),
                if (_weightA)
                  _buildCursorRow(
                    label: 'Band LAeq,t',
                    val: shortLeqA[inspectIndex],
                    color: _resolveBarColor('A'),
                    isHighlighted: false,
                  ),
              ] else ...[
                if (_weightZ)
                  _buildCursorRow(
                    label: 'Band LZ$_timeSuffix',
                    val: instZ[inspectIndex],
                    color: _resolveBarColor('Z'),
                    isHighlighted: false,
                  ),
                if (_weightC)
                  _buildCursorRow(
                    label: 'Band LC$_timeSuffix',
                    val: instC[inspectIndex],
                    color: _resolveBarColor('C'),
                    isHighlighted: false,
                  ),
                if (_weightA)
                  _buildCursorRow(
                    label: 'Band LA$_timeSuffix',
                    val: instA[inspectIndex],
                    color: _resolveBarColor('A'),
                    isHighlighted: false,
                  ),
              ],
              if (_liveCapLZeq)
                _buildCursorRow(
                  label: 'Band LZeq (Cap)',
                  val: shortLeqZ[inspectIndex],
                  color: _resolveCapColor('Z', isDark),
                  isHighlighted: false,
                ),
              if (_liveCapLCeq)
                _buildCursorRow(
                  label: 'Band LCeq (Cap)',
                  val: shortLeqC[inspectIndex],
                  color: _resolveCapColor('C', isDark),
                  isHighlighted: false,
                ),
              if (_liveCapLAeq)
                _buildCursorRow(
                  label: 'Band LAeq (Cap)',
                  val: shortLeqA[inspectIndex],
                  color: _resolveCapColor('A', isDark),
                  isHighlighted: false,
                ),
              if (_liveCapLZF)
                _buildCursorRow(
                  label: 'Band LZ$_timeSuffix (Cap)',
                  val: instZ[inspectIndex],
                  color: _resolveCapColor('Z', isDark),
                  isHighlighted: false,
                ),
              if (_liveCapLCF)
                _buildCursorRow(
                  label: 'Band LC$_timeSuffix (Cap)',
                  val: instC[inspectIndex],
                  color: _resolveCapColor('C', isDark),
                  isHighlighted: false,
                ),
              if (_liveCapLAF)
                _buildCursorRow(
                  label: 'Band LA$_timeSuffix (Cap)',
                  val: instA[inspectIndex],
                  color: _resolveCapColor('A', isDark),
                  isHighlighted: false,
                ),
            ] else ...[
              if (_barStyle == OctaveBarStyle.grouped) ...[
                _buildCursorRow(
                  label: 'Band LZeq',
                  val: cumulLeqZ[inspectIndex],
                  color: _resolveColor('Z'),
                  isHighlighted: _hoveredSubBand == 'Z',
                ),
                _buildCursorRow(
                  label: 'Band LCeq',
                  val: cumulLeqC[inspectIndex],
                  color: _resolveColor('C'),
                  isHighlighted: _hoveredSubBand == 'C',
                  statusText: (cumulLeqC[inspectIndex] <= 0 && activeMode == OctavePlotMode.savedTriple) ? '--- (Disabled)' : null,
                ),
                _buildCursorRow(
                  label: 'Band LAeq',
                  val: cumulLeqA[inspectIndex],
                  color: _resolveColor('A'),
                  isHighlighted: _hoveredSubBand == 'A',
                ),
              ] else ...[
                if (_weightZ)
                  _buildCursorRow(
                    label: 'Band LZeq',
                    val: cumulLeqZ[inspectIndex],
                    color: _resolveColor('Z'),
                    isHighlighted: _hoveredSubBand == 'Z',
                  ),
                if (_weightC)
                  _buildCursorRow(
                    label: 'Band LCeq',
                    val: cumulLeqC[inspectIndex],
                    color: _resolveColor('C'),
                    isHighlighted: _hoveredSubBand == 'C',
                    statusText: (cumulLeqC[inspectIndex] <= 0 && activeMode == OctavePlotMode.savedTriple) ? '--- (Disabled)' : null,
                  ),
                if (_weightA)
                  _buildCursorRow(
                    label: 'Band LAeq',
                    val: cumulLeqA[inspectIndex],
                    color: _resolveColor('A'),
                    isHighlighted: _hoveredSubBand == 'A',
                  ),
              ],
            ],
            if (activeMode != OctavePlotMode.liveSingle && _measShowL10)
              _buildCursorRow(label: 'Band L${_percentileWeighting}10', val: spectrumL10[inspectIndex], color: _resolveColor('L10'), isHighlighted: false),
            if (activeMode != OctavePlotMode.liveSingle && _measShowL50)
              _buildCursorRow(label: 'Band L${_percentileWeighting}50', val: spectrumL50[inspectIndex], color: _resolveColor('L50'), isHighlighted: false),
            if (activeMode != OctavePlotMode.liveSingle && _measShowL90)
              _buildCursorRow(label: 'Band L${_percentileWeighting}90', val: spectrumL90[inspectIndex], color: _resolveColor('L90'), isHighlighted: false),
            if (activeMode != OctavePlotMode.liveSingle) ...[
              if (_liveCapLZeq)
                _buildCursorRow(
                  label: 'Band LZeq (Cap)',
                  val: shortLeqZ[inspectIndex],
                  color: _resolveCapColor('Z', isDark),
                  isHighlighted: false,
                ),
              if (_liveCapLCeq)
                _buildCursorRow(
                  label: 'Band LCeq (Cap)',
                  val: shortLeqC[inspectIndex],
                  color: _resolveCapColor('C', isDark),
                  isHighlighted: false,
                ),
              if (_liveCapLAeq)
                _buildCursorRow(
                  label: 'Band LAeq (Cap)',
                  val: shortLeqA[inspectIndex],
                  color: _resolveCapColor('A', isDark),
                  isHighlighted: false,
                ),
              if (_liveCapLZF)
                _buildCursorRow(
                  label: 'Band LZ$_timeSuffix (Cap)',
                  val: instZ[inspectIndex],
                  color: _resolveCapColor('Z', isDark),
                  isHighlighted: false,
                ),
              if (_liveCapLCF)
                _buildCursorRow(
                  label: 'Band LC$_timeSuffix (Cap)',
                  val: instC[inspectIndex],
                  color: _resolveCapColor('C', isDark),
                  isHighlighted: false,
                ),
              if (_liveCapLAF)
                _buildCursorRow(
                  label: 'Band LA$_timeSuffix (Cap)',
                  val: instA[inspectIndex],
                  color: _resolveCapColor('A', isDark),
                  isHighlighted: false,
                ),
            ],
          ],

          // Tone details box
          if (appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection) ...[
            Builder(
              builder: (context) {
                if (inspectIndex == null || inspectIndex < 0 || inspectIndex >= frequencies.length) {
                  return const SizedBox.shrink();
                }
                final tonalRes = tonalResult ?? appState.currentTonalResult;
                final inspectedHz = TonalFrequencies.parseLabelToHz(frequencies[inspectIndex]);
                final matchedTone = tonalRes?.detections.cast<TonalDetectionFeature?>().firstWhere(
                  (d) => d?.primaryHz == inspectedHz,
                  orElse: () => null,
                );
                if (matchedTone != null) {
                  final lGap = matchedTone.leftGapDb;
                  final rGap = matchedTone.rightGapDb;
                  return Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.purpleAccent, width: 0.8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.music_note, size: 10, color: Colors.purpleAccent),
                            const SizedBox(width: 3),
                            Text(
                              'Tone: ${matchedTone.primaryLevelDb.toStringAsFixed(1)} dB',
                              style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.purpleAccent),
                            ),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Gap L: ${lGap != null ? "+${lGap.toStringAsFixed(1)}" : "---"} dB | R: ${rGap != null ? "+${rGap.toStringAsFixed(1)}" : "---"} dB',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : const Color(0xFF334155)),
                        ),
                      ],
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGridLine(String label, bool isDark) {
    return Row(
      children: [
        SizedBox(
          width: 24,
          child: Text(
            label,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white38 : const Color(0xFF64748B),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Container(
            height: 0.8,
            color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
          ),
        ),
      ],
    );
  }

  Widget _buildCursorRow({
    required String label,
    required double val,
    required Color color,
    required bool isHighlighted,
    String? statusText,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: isHighlighted ? color.withValues(alpha: 0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(3),
        border: isHighlighted ? Border.all(color: color, width: 1) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isHighlighted ? '▶ $label ıllı ' : '  $label ıllı ',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
              color: color,
              fontFamily: 'monospace',
            ),
          ),
          Text(
            statusText ?? (val > 0 ? '${val.toStringAsFixed(1)} dB' : '--- dB'),
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
              color: color,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleCheckbox({
    required String label,
    required bool value,
    required Color color,
    required ValueChanged<bool?> onChanged,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: Checkbox(
                value: value,
                onChanged: onChanged,
                activeColor: color,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: value ? HbkgColors.adaptiveTextPrimary(context) : HbkgColors.adaptiveTextSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeriesCheckbox({
    required String label,
    required Color color,
    required bool value,
    required ValueChanged<bool?> onChanged,
    bool isCap = false,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: Checkbox(
                value: value,
                onChanged: onChanged,
                activeColor: color,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 5),
            Container(
              width: isCap ? 12 : 9,
              height: isCap ? 3.5 : 9,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(isCap ? 1.5 : 2),
                border: Border.all(color: Colors.black26, width: 0.5),
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: value ? HbkgColors.adaptiveTextPrimary(context) : HbkgColors.adaptiveTextSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLayerGroup({
    required BuildContext context,
    required String title,
    required Widget child,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
          width: 1.0,
        ),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: HbkgColors.adaptiveTextSecondary(context),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildWeightingSegmented({
    required String selected,
    required ValueChanged<String> onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 22,
      decoration: BoxDecoration(
        color: isDark ? Colors.black26 : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFCBD5E1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: ['Z', 'C', 'A'].map((w) {
          final isSel = selected == w;
          final color = _resolveColor(w);
          return InkWell(
            onTap: () => onChanged(w),
            borderRadius: BorderRadius.circular(3),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSel ? color.withValues(alpha: 0.25) : Colors.transparent,
                borderRadius: BorderRadius.circular(3),
                border: isSel ? Border.all(color: color, width: 1.0) : null,
              ),
              child: Text(
                w,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSel ? FontWeight.bold : FontWeight.w600,
                  color: isSel ? color : (isDark ? Colors.white60 : const Color(0xFF64748B)),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TONAL DETECTION SETTINGS BAR & DETAILS CARD
  // ---------------------------------------------------------------------------
  Widget _buildTonalDetectionSettingsBar(BuildContext context, AppState appState, bool isDark) {
    final config = appState.tonalConfig;
    final tonalResult = appState.currentTonalResult;

    final List<TonalProfileId> availableProfiles;
    switch (config.methodId) {
      case TonalMethodId.ceaExtendedIso:
        availableProfiles = [
          TonalProfileId.ceaBalancedLf,
          TonalProfileId.ceaCirrusBenchmarkedLf,
          TonalProfileId.ceaSensitiveLf,
          TonalProfileId.ceaHighSelectivityLf,
          TonalProfileId.ceaCustom,
        ];
        break;
      case TonalMethodId.isoAnnexK:
      case TonalMethodId.enhancedIsoCirrus:
      case TonalMethodId.bs4142AnnexC:
      case TonalMethodId.frenchMarkedTonality:
        availableProfiles = [
          TonalProfileId.referencePreset,
          TonalProfileId.customRules,
        ];
        break;
    }

    final availableSources = <String>[];
    if (config.allowWeightZ) {
      availableSources.addAll(['LZeq (1s)', 'LZF (250ms)', 'LZeq (Total)']);
    }
    if (config.allowWeightC) {
      availableSources.addAll(['LCeq (1s)', 'LCF (250ms)', 'LCeq (Total)']);
    }
    if (config.allowWeightA) {
      availableSources.addAll(['LAeq (1s)', 'LAF (250ms)', 'LAeq (Total)']);
    }
    if (availableSources.isEmpty) {
      availableSources.addAll(['LZeq (1s)', 'LZF (250ms)', 'LZeq (Total)']);
    }
    final defaultSource = (appState.activeSavedMeasurement != null || _manualPlotMode == OctavePlotMode.savedTriple)
        ? 'LZeq (Total)'
        : 'LZeq (1s)';
    final currentSource = availableSources.contains(appState.tonalSpectrumSource)
        ? appState.tonalSpectrumSource
        : defaultSource;

    final hasDetections = tonalResult != null && tonalResult.hasDetections;
    final detCount = tonalResult?.detections.length ?? 0;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1B4B).withValues(alpha: 0.35) : const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark ? const Color(0xFF6366F1).withValues(alpha: 0.3) : const Color(0xFFC7D2FE),
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.graphic_eq, size: 16, color: isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5)),
                  const SizedBox(width: 6),
                  Text(
                    'Method:',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextPrimary(context)),
                  ),
                  const SizedBox(width: 6),
                  DropdownButton<TonalMethodId>(
                    value: config.methodId,
                    isDense: true,
                    underline: const SizedBox(),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: HbkgColors.adaptiveTextPrimary(context)),
                    items: TonalMethodId.values.map((m) {
                      return DropdownMenuItem(
                        value: m,
                        child: Text(m.displayName, style: const TextStyle(fontSize: 11)),
                      );
                    }).toList(),
                    onChanged: (m) {
                      if (m != null) {
                        appState.setTonalMethod(m);
                      }
                    },
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Profile:',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextPrimary(context)),
                  ),
                  const SizedBox(width: 6),
                  DropdownButton<TonalProfileId>(
                    value: availableProfiles.contains(config.profileId) ? config.profileId : availableProfiles.first,
                    isDense: true,
                    underline: const SizedBox(),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: HbkgColors.adaptiveTextPrimary(context)),
                    items: availableProfiles.map((p) {
                      return DropdownMenuItem(
                        value: p,
                        child: Text(p.displayName, style: const TextStyle(fontSize: 11)),
                      );
                    }).toList(),
                    onChanged: (p) {
                      if (p != null) {
                        appState.setTonalProfile(p);
                      }
                    },
                  ),
                ],
              ),
              // Option buttons for Tone Detection Input Spectrum Source
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Input Spectrum:',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextPrimary(context)),
                  ),
                  const SizedBox(width: 6),
                  Wrap(
                    spacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: availableSources.map((src) {
                      final isSelected = currentSource == src;
                      return InkWell(
                        onTap: () => appState.setTonalSpectrumSource(src),
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? (isDark ? const Color(0xFF6366F1).withValues(alpha: 0.35) : const Color(0xFF4F46E5).withValues(alpha: 0.15))
                                : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04)),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: isSelected ? const Color(0xFF6366F1) : (isDark ? Colors.white24 : Colors.black12),
                              width: isSelected ? 1.2 : 0.8,
                            ),
                          ),
                          child: Text(
                            src,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected
                                  ? (isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5))
                                  : (isDark ? Colors.white70 : Colors.black87),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasDetections) ...[
                for (int i = 0; i < tonalResult.detections.length; i++) ...[
                  Builder(
                    builder: (context) {
                      final det = tonalResult.detections[i];
                      final isSelected = det.primaryHz == tonalResult.primaryDetection?.primaryHz ||
                          appState.pinnedTonalBandHz == det.primaryHz;
                      final lGap = det.leftGapDb;
                      final rGap = det.rightGapDb;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InkWell(
                          onTap: () => appState.setPinnedTonalBandHz(det.primaryHz),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? (isDark ? const Color(0xFF4338CA).withValues(alpha: 0.5) : const Color(0xFFE0E7FF))
                                  : (isDark ? const Color(0xFF065F46).withValues(alpha: 0.35) : const Color(0xFFD1FAE5)),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF818CF8)
                                    : (isDark ? const Color(0xFF10B981) : const Color(0xFF059669)),
                                width: isSelected ? 1.4 : 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.music_note,
                                  size: 13,
                                  color: isSelected
                                      ? (isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5))
                                      : (isDark ? const Color(0xFF34D399) : const Color(0xFF047857)),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Tone ${i + 1}: ${TonalFrequencies.formatHz(det.primaryHz)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.black38 : Colors.white70,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Text(
                                    '${det.primaryLevelDb.toStringAsFixed(1)} dB',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'L: ${lGap != null ? "+${lGap.toStringAsFixed(1)}" : "---"} dB',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white70 : const Color(0xFF334155),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '|',
                                  style: TextStyle(fontSize: 9, color: isDark ? Colors.white24 : Colors.black26),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'R: ${rGap != null ? "+${rGap.toStringAsFixed(1)}" : "---"} dB',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white70 : const Color(0xFF334155),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ] else ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? Colors.white24 : Colors.black12,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 13,
                        color: isDark ? Colors.white54 : Colors.black45,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'No Tones',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(width: 8),
              if (detCount > 1) ...[
                IconButton(
                  icon: const Icon(Icons.skip_previous, size: 16),
                  tooltip: 'Previous Tone',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  onPressed: () {
                    final dets = tonalResult!.detections;
                    final curHz = tonalResult.primaryDetection?.primaryHz;
                    int idx = dets.indexWhere((d) => d.primaryHz == curHz);
                    idx = (idx <= 0) ? dets.length - 1 : idx - 1;
                    appState.setPinnedTonalBandHz(dets[idx].primaryHz);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.skip_next, size: 16),
                  tooltip: 'Next Tone',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  onPressed: () {
                    final dets = tonalResult!.detections;
                    final curHz = tonalResult.primaryDetection?.primaryHz;
                    int idx = dets.indexWhere((d) => d.primaryHz == curHz);
                    idx = (idx >= dets.length - 1) ? 0 : idx + 1;
                    appState.setPinnedTonalBandHz(dets[idx].primaryHz);
                  },
                ),
                if (appState.pinnedTonalBandHz != null)
                  IconButton(
                    icon: const Icon(Icons.push_pin, size: 14, color: Colors.amberAccent),
                    tooltip: 'Unpin Focus',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                    onPressed: () => appState.setPinnedTonalBandHz(null),
                  ),
                const SizedBox(width: 4),
              ],
              OutlinedButton.icon(
                icon: const Icon(Icons.tune, size: 13),
                label: Text(
                  config.isCustomized ? 'Rules (Modified)' : 'Rules',
                  style: const TextStyle(fontSize: 10.5),
                ),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
                onPressed: () => displayCustomRulesDialog(context, appState),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTonalDetectionDetailsCard({
    required BuildContext context,
    required TonalAnalysisResult tonalResult,
    required AppState appState,
    required bool isDark,
    required Color accent,
  }) {
    final det = tonalResult.primaryDetection;
    final detections = tonalResult.detections;
    final hasDetections = tonalResult.hasDetections;

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.graphic_eq,
                      size: 18,
                      color: isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Tonal Detection Analysis',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: HbkgColors.adaptiveTextPrimary(context),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: hasDetections
                        ? (isDark ? const Color(0xFF065F46) : const Color(0xFFD1FAE5))
                        : (isDark ? Colors.white10 : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: hasDetections
                          ? (isDark ? const Color(0xFF10B981) : const Color(0xFF059669))
                          : (isDark ? Colors.white24 : Colors.black12),
                    ),
                  ),
                  child: Text(
                    hasDetections ? 'DETECTED (${detections.length} Tone${detections.length > 1 ? "s" : ""})' : 'NO TONE DETECTED',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: hasDetections
                          ? (isDark ? const Color(0xFF34D399) : const Color(0xFF047857))
                          : (isDark ? Colors.white70 : Colors.black54),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${tonalResult.methodId.displayName} • ${tonalResult.profileLabel} • LIVE · preliminary (Z-weighted 1/3-octave)',
              style: TextStyle(
                fontSize: 10.5,
                color: HbkgColors.adaptiveTextSecondary(context),
              ),
            ),
            const SizedBox(height: 10),
            if (hasDetections && det != null) ...[
              if (detections.length > 1) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: detections.map((d) {
                    final isSelected = d.primaryHz == det.primaryHz;
                    return InkWell(
                      onTap: () => appState.setPinnedTonalBandHz(d.primaryHz),
                      borderRadius: BorderRadius.circular(4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? (isDark ? const Color(0xFF4338CA) : const Color(0xFFE0E7FF))
                              : (isDark ? Colors.white10 : const Color(0xFFF1F5F9)),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF6366F1) : Colors.transparent,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          '${TonalFrequencies.formatHz(d.primaryHz)} (+${d.marginDb.toStringAsFixed(1)} dB)',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected
                                ? (isDark ? Colors.white : const Color(0xFF3730A3))
                                : HbkgColors.adaptiveTextPrimary(context),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
              ],
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black26 : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildTonalMetricCell(
                          label: 'Primary Centre Freq',
                          value: TonalFrequencies.formatHz(det.primaryHz),
                          sub: det.isPairedPeak ? 'Paired with ${TonalFrequencies.formatHz(det.supportingHz!)}' : 'Single band peak',
                          context: context,
                        ),
                        _buildTonalMetricCell(
                          label: 'Band Level',
                          value: '${det.primaryLevelDb.toStringAsFixed(1)} dB',
                          sub: det.isPairedPeak && det.supportingLevelDb != null
                              ? 'Pair: ${det.supportingLevelDb!.toStringAsFixed(1)} dB'
                              : 'Measured Z-weighted',
                          context: context,
                        ),
                        _buildTonalMetricCell(
                          label: 'Applicable Threshold',
                          value: '${det.thresholdDb.toStringAsFixed(1)} dB',
                          sub: 'Required gap',
                          context: context,
                        ),
                        _buildTonalMetricCell(
                          label: 'Limiting Margin',
                          value: '+${det.marginDb.toStringAsFixed(1)} dB',
                          sub: 'Min gap: ${det.minGapDb.toStringAsFixed(1)} dB',
                          valueColor: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
                          context: context,
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Lower Neighbour(s): ${det.lowerNeighborHz.map((h) => TonalFrequencies.formatHz(h)).join(", ")} (${det.lowerNeighborLevels.map((l) => l.toStringAsFixed(1) + " dB").join(", ")})',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'Upper Neighbour(s): ${det.upperNeighborHz.map((h) => TonalFrequencies.formatHz(h)).join(", ")} (${det.upperNeighborLevels.map((l) => l.toStringAsFixed(1) + " dB").join(", ")})',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'dB Gaps vs Neighbours: ${det.gapsDb.map((g) => "+" + g.toStringAsFixed(1) + " dB").join("  |  ")} ${det.specialRule != null ? "• " + det.specialRule! : ""}',
                        style: TextStyle(fontSize: 10.5, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.02) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  'No tonal peaks detected across ${tonalResult.assessedCount} assessable 1/3-octave bands. Levels do not exceed ${tonalResult.profileLabel} thresholds.',
                  style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                ),
              ),
            ],
            if (tonalResult.warnings.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...tonalResult.warnings.map((w) {
                return Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 14, color: Colors.amber),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          w,
                          style: const TextStyle(fontSize: 10.5, color: Colors.amber),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTonalMetricCell({
    required String label,
    required String value,
    required String sub,
    required BuildContext context,
    Color? valueColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10, color: HbkgColors.adaptiveTextSecondary(context)),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: valueColor ?? HbkgColors.adaptiveTextPrimary(context),
          ),
        ),
        Text(
          sub,
          style: TextStyle(fontSize: 9.5, color: HbkgColors.adaptiveTextSecondary(context)),
        ),
      ],
    );
  }

  static void displayCustomRulesDialog(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final config = appState.tonalConfig;
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            final screenWidth = MediaQuery.of(ctx).size.width;
            final isSmallScreen = screenWidth < 680;
            final dialogContentWidth = isSmallScreen ? (screenWidth - 32) : 560.0;

            return AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.tune, color: Color(0xFF6366F1), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tonal Detection Rules (${config.methodId.shortName})',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: dialogContentWidth,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Method & Profile selection row
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          const Text('Method:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                          DropdownButton<TonalMethodId>(
                            isDense: true,
                            value: config.methodId,
                            underline: const SizedBox.shrink(),
                            items: [
                              for (final m in TonalMethodId.values)
                                DropdownMenuItem(
                                  value: m,
                                  child: Text(m.shortName, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                                ),
                            ],
                            onChanged: (m) {
                              if (m != null) {
                                appState.setTonalMethod(m);
                                setDialogState(() {});
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          const Text('Profile:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                          DropdownButton<TonalProfileId>(
                            isDense: true,
                            value: config.profileId,
                            underline: const SizedBox.shrink(),
                            items: [
                              if (config.methodId == TonalMethodId.ceaExtendedIso) ...[
                                for (final p in [
                                  TonalProfileId.ceaBalancedLf,
                                  TonalProfileId.ceaCirrusBenchmarkedLf,
                                  TonalProfileId.ceaSensitiveLf,
                                  TonalProfileId.ceaHighSelectivityLf,
                                  TonalProfileId.ceaCustom,
                                ])
                                  DropdownMenuItem(
                                    value: p,
                                    child: Text(p.displayName, style: const TextStyle(fontSize: 11)),
                                  ),
                              ] else ...[
                                for (final p in [
                                  TonalProfileId.referencePreset,
                                  TonalProfileId.customRules,
                                ])
                                  DropdownMenuItem(
                                    value: p,
                                    child: Text(p.displayName, style: const TextStyle(fontSize: 11)),
                                  ),
                              ],
                            ],
                            onChanged: (p) {
                              if (p != null) {
                                appState.setTonalProfile(p);
                                setDialogState(() {});
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Weighting Selection for Tone Detection
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.tune, size: 14, color: Color(0xFF6366F1)),
                                const SizedBox(width: 6),
                                Text(
                                  'Weightings for Tone Detection Analysis:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                    color: HbkgColors.adaptiveTextPrimary(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Checkbox(
                                      value: config.allowWeightZ,
                                      visualDensity: VisualDensity.compact,
                                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      onChanged: (val) {
                                        if (val == false && !config.allowWeightC && !config.allowWeightA) return;
                                        appState.updateTonalConfig(config.copyWith(allowWeightZ: val ?? true));
                                        setDialogState(() {});
                                      },
                                    ),
                                    const Text('Z (Flat / Unweighted)', style: TextStyle(fontSize: 11)),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Checkbox(
                                      value: config.allowWeightC,
                                      visualDensity: VisualDensity.compact,
                                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      onChanged: (val) {
                                        if (val == false && !config.allowWeightZ && !config.allowWeightA) return;
                                        appState.updateTonalConfig(config.copyWith(allowWeightC: val ?? false));
                                        setDialogState(() {});
                                      },
                                    ),
                                    const Text('C-Weighting', style: TextStyle(fontSize: 11)),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Checkbox(
                                      value: config.allowWeightA,
                                      visualDensity: VisualDensity.compact,
                                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      onChanged: (val) {
                                        if (val == false && !config.allowWeightZ && !config.allowWeightC) return;
                                        appState.updateTonalConfig(config.copyWith(allowWeightA: val ?? false));
                                        setDialogState(() {});
                                      },
                                    ),
                                    const Text('A-Weighting', style: TextStyle(fontSize: 11)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Frequency Ranges Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              config.isCustomized
                                  ? 'Custom Frequency Ranges (${config.thresholdGroups.length} Groups):'
                                  : 'Preset Frequency Ranges (${config.thresholdGroups.length} Groups):',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                          if (config.isCustomized) ...[
                            TextButton.icon(
                              icon: const Icon(Icons.add_circle_outline, size: 14),
                              label: const Text('Add Frequency Group', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2)),
                              onPressed: config.thresholdGroups.length < config.availableBandsForMethod.length
                                  ? () {
                                      appState.updateTonalConfig(config.withAddedGroup());
                                      setDialogState(() {});
                                    }
                                  : null,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),

                      // List of Frequency Ranges (Cards with continuity guaranteed)
                      for (int idx = 0; idx < config.thresholdGroups.length; idx++) ...[
                        _buildCustomRangeGroupCard(
                          context: ctx,
                          config: config,
                          idx: idx,
                          group: config.thresholdGroups[idx],
                          isLastGroup: idx == config.thresholdGroups.length - 1,
                          isDark: isDark,
                          appState: appState,
                          setDialogState: setDialogState,
                        ),
                        const SizedBox(height: 6),
                      ],

                      const SizedBox(height: 6),

                      // Advanced switches
                      if (config.methodId == TonalMethodId.ceaExtendedIso ||
                          config.methodId == TonalMethodId.enhancedIsoCirrus) ...[
                        SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Endpoint Single-Neighbour Rule', style: TextStyle(fontSize: 11.5)),
                          subtitle: const Text(
                            'Allow physical first/last measured spectrum bands to be screened against one neighbour',
                            style: TextStyle(fontSize: 10),
                          ),
                          value: config.allowEndpointSingleNeighbor,
                          onChanged: config.isCustomized
                              ? (val) {
                                  appState.updateTonalConfig(config.copyWith(allowEndpointSingleNeighbor: val));
                                  setDialogState(() {});
                                }
                              : null,
                        ),
                      ],
                      if (config.methodId == TonalMethodId.ceaExtendedIso) ...[
                        SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Include Infrasound 0.8 Hz Band', style: TextStyle(fontSize: 11.5)),
                          subtitle: const Text(
                            'Screen the optional 0.8 Hz sub-audible infrasound band',
                            style: TextStyle(fontSize: 10),
                          ),
                          value: config.includeInfrasound0p8,
                          onChanged: config.isCustomized
                              ? (val) {
                                  appState.updateTonalConfig(config.copyWith(includeInfrasound0p8: val));
                                  setDialogState(() {});
                                }
                              : null,
                        ),
                      ],
                      if (config.methodId == TonalMethodId.enhancedIsoCirrus) ...[
                        SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Enable Path B: Paired-Peak Detection', style: TextStyle(fontSize: 11.5)),
                          subtitle: const Text(
                            'Detect paired tones in adjacent 1/3-octave bands (within 3 dB)',
                            style: TextStyle(fontSize: 10),
                          ),
                          value: config.enablePathB,
                          onChanged: config.isCustomized
                              ? (val) {
                                  appState.updateTonalConfig(config.copyWith(enablePathB: val));
                                  setDialogState(() {});
                                }
                              : null,
                        ),
                      ],

                      const SizedBox(height: 8),

                      if (!config.isCustomized) ...[
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.lock_outline, size: 14, color: Colors.blueAccent),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Built-in presets are immutable standard baselines. Duplicate to Custom Rules to customize ranges and thresholds.',
                                  style: TextStyle(fontSize: 10.5),
                                ),
                              ),
                              const SizedBox(width: 4),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  textStyle: const TextStyle(fontSize: 11),
                                ),
                                child: const Text('Duplicate as Custom'),
                                onPressed: () {
                                  final customProfile = config.methodId == TonalMethodId.ceaExtendedIso
                                      ? TonalProfileId.ceaCustom
                                      : TonalProfileId.customRules;
                                  appState.setTonalProfile(customProfile);
                                  setDialogState(() {});
                                },
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              icon: const Icon(Icons.restart_alt, size: 14),
                              label: const Text('Reset to Preset Defaults', style: TextStyle(fontSize: 11)),
                              onPressed: () {
                                final defaultProfile = config.methodId == TonalMethodId.ceaExtendedIso
                                    ? TonalProfileId.ceaBalancedLf
                                    : TonalProfileId.referencePreset;
                                appState.setTonalProfile(defaultProfile);
                                setDialogState(() {});
                              },
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  static Widget _buildCustomRangeGroupCard({
    required BuildContext context,
    required TonalMethodConfig config,
    required int idx,
    required TonalBandGroup group,
    required bool isLastGroup,
    required bool isDark,
    required AppState appState,
    required void Function(void Function()) setDialogState,
  }) {
    final availableBands = config.availableBandsForMethod;
    final startIdx = availableBands.indexWhere((f) => (f - group.startHz).abs() < 0.01);
    final effectiveStartIdx = startIdx != -1 ? startIdx : 0;
    final maxEndIdx = availableBands.length - 1 - (config.thresholdGroups.length - 1 - idx);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
          width: 1.0,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Range Title + Span + Remove Button
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.indigo.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Range ${idx + 1}',
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Colors.indigoAccent),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${TonalFrequencies.formatHz(group.startHz)} – ${TonalFrequencies.formatHz(group.endHz)} (${group.nominalBandsHz.length} ${group.nominalBandsHz.length == 1 ? "band" : "bands"})',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: HbkgColors.adaptiveTextPrimary(context),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (config.isCustomized && config.thresholdGroups.length > 1) ...[
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 16, color: Colors.redAccent),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  tooltip: 'Remove group (merge bands with adjacent range)',
                  onPressed: () {
                    appState.updateTonalConfig(config.withRemovedGroup(idx));
                    setDialogState(() {});
                  },
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),

          // Row 1: Start and End Frequency Bands (Continuous)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              Text(
                'Start:',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: HbkgColors.adaptiveTextSecondary(context)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  TonalFrequencies.formatHz(group.startHz),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              if (idx > 0)
                Text(
                  '(After Range $idx)',
                  style: TextStyle(fontSize: 9.5, color: HbkgColors.adaptiveTextSecondary(context)),
                ),
              const Icon(Icons.arrow_forward, size: 12, color: Colors.grey),
              Text(
                'End:',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: HbkgColors.adaptiveTextSecondary(context)),
              ),
              if (isLastGroup) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${TonalFrequencies.formatHz(group.endHz)} (End)',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ] else if (!config.isCustomized) ...[
                Text(
                  TonalFrequencies.formatHz(group.endHz),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ] else ...[
                DropdownButton<double>(
                  isDense: true,
                  value: group.endHz,
                  underline: const SizedBox.shrink(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: HbkgColors.adaptiveTextPrimary(context),
                  ),
                  items: [
                    for (int bIdx = effectiveStartIdx; bIdx <= maxEndIdx; bIdx++)
                      DropdownMenuItem<double>(
                        value: availableBands[bIdx],
                        child: Text(
                          TonalFrequencies.formatHz(availableBands[bIdx]),
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                  onChanged: (newEnd) {
                    if (newEnd != null) {
                      appState.updateTonalConfig(config.withUpdatedGroupEnd(idx, newEnd));
                      setDialogState(() {});
                    }
                  },
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),

          // Row 2: Detection Threshold (dB)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              Text(
                'Threshold: ',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: HbkgColors.adaptiveTextSecondary(context)),
              ),
              if (config.isCustomized) ...[
                IconButton(
                  icon: const Icon(Icons.remove, size: 14),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  onPressed: () {
                    appState.updateTonalConfig(config.withUpdatedGroupThreshold(idx, group.thresholdDb - 0.5));
                    setDialogState(() {});
                  },
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black26 : Colors.white,
                    border: Border.all(color: Colors.indigoAccent.withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${group.thresholdDb.toStringAsFixed(1)} dB',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.indigoAccent),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add, size: 14),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  onPressed: () {
                    appState.updateTonalConfig(config.withUpdatedGroupThreshold(idx, group.thresholdDb + 0.5));
                    setDialogState(() {});
                  },
                ),
                const SizedBox(width: 4),
                for (final quickVal in [5.0, 8.0, 10.0, 15.0, 20.0])
                  InkWell(
                    onTap: () {
                      appState.updateTonalConfig(config.withUpdatedGroupThreshold(idx, quickVal));
                      setDialogState(() {});
                    },
                    borderRadius: BorderRadius.circular(3),
                    child: Container(
                      margin: const EdgeInsets.only(right: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: (group.thresholdDb - quickVal).abs() < 0.1
                            ? Colors.indigoAccent
                            : (isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.06)),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        '${quickVal.toInt()}dB',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: (group.thresholdDb - quickVal).abs() < 0.1
                              ? Colors.white
                              : HbkgColors.adaptiveTextPrimary(context),
                        ),
                      ),
                    ),
                  ),
              ] else ...[
                Text(
                  '${group.thresholdDb.toStringAsFixed(1)} dB',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // REQUIREMENT 1 & 10: PROVENANCE & WEIGHTING DERIVATION BANNER
  // ---------------------------------------------------------------------------
  Widget _buildProvenanceInfoBanner(
    BuildContext context,
    AppState appState,
    bool isDark,
    OctavePlotMode activeMode,
  ) {
    final bool isDerived = widget.data.isCWeightingSynthesized || widget.data.isAWeightingSynthesized;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161922) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDerived ? const Color(0xFFF59E0B).withValues(alpha: 0.5) : const Color(0xFF10B981).withValues(alpha: 0.5),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isDerived ? Icons.info_outline : Icons.check_circle_outline,
                size: 16,
                color: isDerived ? const Color(0xFFF59E0B) : const Color(0xFF10B981),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isDerived
                      ? 'SLM Hardware Telemetry Notice: Z-spectrum received directly from HBK 2255. C & A spectra are synthesized via IEC 61672:2013 Class 1 weighting curves.'
                      : 'SLM Hardware Telemetry: Z, C, and A frequency spectra are read directly from physical instrument hardware streams.',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isDerived ? (isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309)) : (isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const SizedBox(width: 24),
              Expanded(
                child: Text(
                  'Short-Term Leq Interval: t = 250 ms (HBK 2255 Web-XI continuous streaming) | Drawing order: Z (Back) → C (Middle) → A (Front) | Inverted bands (A > Z/C at 2–4 kHz) rendered with golden contrast border.',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: HbkgColors.adaptiveTextSecondary(context),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // NOISE RATING (NR) INDICATOR CARD
  // ---------------------------------------------------------------------------
  Widget _buildNrIndicatorCard({
    required BuildContext context,
    required int nrValue,
    required String decisiveBand,
    required bool isDark,
    required Color accent,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 620;
            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.analytics_outlined, color: accent, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Text(
                                  'ISO Noise Rating (NR): ',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                Text(
                                  'NR $nrValue dB',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: nrValue > 60 ? HbkgColors.redOverload : HbkgColors.greenDark,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Decisive Band: $decisiveBand (Highest excursion per ISO 1996)',
                              style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  const AcousticMarkersCard(compact: true, ultraCompact: true),
                ],
              );
            }
            return Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.analytics_outlined, color: accent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'ISO Noise Rating (NR): ',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          Text(
                            'NR $nrValue dB',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: nrValue > 60 ? HbkgColors.redOverload : HbkgColors.greenDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Decisive Octave Band: $decisiveBand (Highest curve excursion per ISO 1996 / ISO 1999)',
                        style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Separator between ISO NR and Acoustic Event Markings
                Container(
                  height: 36,
                  width: 1.2,
                  color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                ),
                const SizedBox(width: 12),
                // Ultra-compact Acoustic Event Markings
                const AcousticMarkersCard(compact: true, ultraCompact: true),
              ],
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SPECTRUM DATA TABLE (1/3 OCTAVE)
  // ---------------------------------------------------------------------------
  Widget _buildSpectrumDataTable({
    required BuildContext context,
    required List<String> frequencies,
    required List<double> liveLzf,
    required List<double> liveLcf,
    required List<double> liveLaf,
    required List<double> shortLeqZ,
    required List<double> shortLeqC,
    required List<double> shortLeqA,
    required List<double> cumulLeqZ,
    required List<double> cumulLeqC,
    required List<double> cumulLeqA,
    required List<double> spectrumL10,
    required List<double> spectrumL50,
    required List<double> spectrumL90,
    required double lafTotal,
    required double lcfTotal,
    required double lzfTotal,
    required double laeqTotal,
    required double lceqTotal,
    required double lzeqTotal,
    required bool isDark,
    required Color accent,
    required OctavePlotMode activeMode,
  }) {
    final showZ = activeMode == OctavePlotMode.liveSingle ? (_weightZ || _liveCapLZeq || _liveCapLZF) : _weightZ;
    final showC = activeMode == OctavePlotMode.liveSingle ? (_weightC || _liveCapLCeq || _liveCapLCF) : _weightC;
    final showA = activeMode == OctavePlotMode.liveSingle ? (_weightA || _liveCapLAeq || _liveCapLAF) : _weightA;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  '1/3-OCTAVE SPECTRUM DATA TABLE',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.8),
                ),
                Text(
                  activeMode == OctavePlotMode.liveSingle
                      ? 'Live Telemetry (t=250ms)'
                      : 'Integrated Measurement Levels',
                  style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Table Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  const Expanded(
                    flex: 3,
                    child: Text('Frequency', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  if (showZ)
                    Expanded(
                      flex: 2,
                      child: Text(
                        activeMode == OctavePlotMode.liveSingle ? 'LZ$_timeSuffix [dB]' : 'LZeq [dB]',
                        textAlign: TextAlign.end,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: _resolveColor('Z')),
                      ),
                    ),
                  if (showC)
                    Expanded(
                      flex: 2,
                      child: Text(
                        activeMode == OctavePlotMode.liveSingle ? 'LC$_timeSuffix [dB]' : 'LCeq [dB]',
                        textAlign: TextAlign.end,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: _resolveColor('C')),
                      ),
                    ),
                  if (showA)
                    Expanded(
                      flex: 2,
                      child: Text(
                        activeMode == OctavePlotMode.liveSingle ? 'LA$_timeSuffix [dB]' : 'LAeq [dB]',
                        textAlign: TextAlign.end,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: _resolveColor('A')),
                      ),
                    ),
                  if (activeMode != OctavePlotMode.liveSingle && _measShowL10)
                    Expanded(
                      flex: 2,
                      child: Text('L10 [dB]', textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: _resolveColor('L10'))),
                    ),
                  if (activeMode != OctavePlotMode.liveSingle && _measShowL50)
                    Expanded(
                      flex: 2,
                      child: Text('L50 [dB]', textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: _resolveColor('L50'))),
                    ),
                  if (activeMode != OctavePlotMode.liveSingle && _measShowL90)
                    Expanded(
                      flex: 2,
                      child: Text('L90 [dB]', textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: _resolveColor('L90'))),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: frequencies.length,
              separatorBuilder: (ctx, idx) => Divider(height: 1, color: isDark ? Colors.white10 : const Color(0xFFF1F5F9)),
              itemBuilder: (ctx, idx) {
                final freq = frequencies[idx];
                final zVal = activeMode == OctavePlotMode.liveSingle ? liveLzf[idx] : cumulLeqZ[idx];
                final cVal = activeMode == OctavePlotMode.liveSingle ? liveLcf[idx] : cumulLeqC[idx];
                final aVal = activeMode == OctavePlotMode.liveSingle ? liveLaf[idx] : cumulLeqA[idx];
                final l10 = spectrumL10[idx];
                final l50 = spectrumL50[idx];
                final l90 = spectrumL90[idx];
                final isHovered = _hoveredIndex == idx;

                return InkWell(
                  onTap: () => setState(() => _hoveredIndex = idx),
                  child: Container(
                    color: isHovered ? const Color(0xFFF59E0B).withValues(alpha: 0.15) : null,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            '$freq Hz',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: isHovered ? FontWeight.bold : FontWeight.w500,
                              fontSize: 12,
                              color: isHovered ? const Color(0xFFF59E0B) : null,
                            ),
                          ),
                        ),
                        if (showZ)
                          Expanded(
                            flex: 2,
                            child: Text(
                              zVal > 0 ? zVal.toStringAsFixed(1) : '---',
                              textAlign: TextAlign.end,
                              style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                        if (showC)
                          Expanded(
                            flex: 2,
                            child: Text(
                              cVal > 0 ? cVal.toStringAsFixed(1) : '---',
                              textAlign: TextAlign.end,
                              style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                        if (showA)
                          Expanded(
                            flex: 2,
                            child: Text(
                              aVal > 0 ? aVal.toStringAsFixed(1) : '---',
                              textAlign: TextAlign.end,
                              style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                        if (activeMode != OctavePlotMode.liveSingle && _measShowL10)
                          Expanded(
                            flex: 2,
                            child: Text(
                              l10 > 0 ? l10.toStringAsFixed(1) : '---',
                              textAlign: TextAlign.end,
                              style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: _resolveColor('L10')),
                            ),
                          ),
                        if (activeMode != OctavePlotMode.liveSingle && _measShowL50)
                          Expanded(
                            flex: 2,
                            child: Text(
                              l50 > 0 ? l50.toStringAsFixed(1) : '---',
                              textAlign: TextAlign.end,
                              style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: _resolveColor('L50')),
                            ),
                          ),
                        if (activeMode != OctavePlotMode.liveSingle && _measShowL90)
                          Expanded(
                            flex: 2,
                            child: Text(
                              l90 > 0 ? l90.toStringAsFixed(1) : '---',
                              textAlign: TextAlign.end,
                              style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: _resolveColor('L90')),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const Divider(height: 16),

            // Broadband Summary Rows
            _buildBroadbandTableRow(
              context: context,
              label: 'Total Z-Weighted',
              val: activeMode == OctavePlotMode.liveSingle ? lzfTotal : lzeqTotal,
              isDark: isDark,
              accentColor: _resolveColor('Z'),
            ),
            const SizedBox(height: 2),
            _buildBroadbandTableRow(
              context: context,
              label: 'Total C-Weighted',
              val: activeMode == OctavePlotMode.liveSingle ? lcfTotal : lceqTotal,
              isDark: isDark,
              accentColor: _resolveColor('C'),
            ),
            const SizedBox(height: 2),
            _buildBroadbandTableRow(
              context: context,
              label: 'Total A-Weighted',
              val: activeMode == OctavePlotMode.liveSingle ? lafTotal : laeqTotal,
              isDark: isDark,
              accentColor: _resolveColor('A'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBroadbandTableRow({
    required BuildContext context,
    required String label,
    required double val,
    required bool isDark,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: accentColor)),
          Text(
            val > 0 ? '${val.toStringAsFixed(1)} dB' : '--- dB',
            style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // REQUIREMENT 9: COLOR CUSTOMIZATION DIALOG (COLORFUL VS GRADIENT + TYPABLE HEX)
  // ---------------------------------------------------------------------------
  void _showColorCustomizationDialog(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final isDark = Theme.of(dialogCtx).brightness == Brightness.dark;

            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.palette_outlined, color: HbkgColors.blueSecondary),
                  SizedBox(width: 8),
                  Text('Customize Plot Colors & Palette', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Readout Layout toggle: 2 Columns vs 2 Rows (Prevents Chart Height Jumping)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Info Readout Layout:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                            SegmentedButton<FrequencyTonalCardLayout>(
                              style: const ButtonStyle(visualDensity: VisualDensity.compact),
                              segments: const [
                                ButtonSegment(
                                  value: FrequencyTonalCardLayout.twoColumn,
                                  label: Text('2 Columns'),
                                  icon: Icon(Icons.view_column_outlined, size: 14),
                                ),
                                ButtonSegment(
                                  value: FrequencyTonalCardLayout.twoRow,
                                  label: Text('2 Rows'),
                                  icon: Icon(Icons.view_agenda_outlined, size: 14),
                                ),
                              ],
                              selected: {appState.frequencyTonalCardLayout},
                              onSelectionChanged: (set) {
                                if (set.isNotEmpty) {
                                  appState.setFrequencyTonalCardLayout(set.first);
                                  setDialogState(() {});
                                  setState(() {});
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Palette mode toggle: Colorful vs Gradient
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Color Scheme Mode:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                            SegmentedButton<OctaveColorMode>(
                              style: const ButtonStyle(visualDensity: VisualDensity.compact),
                              segments: const [
                                ButtonSegment(value: OctaveColorMode.colorful, label: Text('Colorful')),
                                ButtonSegment(value: OctaveColorMode.gradient, label: Text('Gradient')),
                              ],
                              selected: {_colorMode},
                              onSelectionChanged: (set) {
                                if (set.isNotEmpty) {
                                  setDialogState(() => _colorMode = set.first);
                                  setState(() => _colorMode = set.first);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      if (_colorMode == OctaveColorMode.colorful) ...[
                        _buildColorSection(
                          title: 'Z-Weighting (LZF / LZeq)',
                          currentColor: _colorZ,
                          onColorChanged: (c) {
                            setDialogState(() => _colorZ = c);
                            setState(() => _colorZ = c);
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildColorSection(
                          title: 'C-Weighting (LCF / LCeq)',
                          currentColor: _colorC,
                          onColorChanged: (c) {
                            setDialogState(() => _colorC = c);
                            setState(() => _colorC = c);
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildColorSection(
                          title: 'A-Weighting (LAF / LAeq)',
                          currentColor: _colorA,
                          onColorChanged: (c) {
                            setDialogState(() => _colorA = c);
                            setState(() => _colorA = c);
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildColorSection(
                          title: 'Cap Line / Marker',
                          currentColor: _colorCap,
                          onColorChanged: (c) {
                            setDialogState(() => _colorCap = c);
                            setState(() => _colorCap = c);
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildColorSection(
                          title: 'L10 Percentile',
                          currentColor: _colorL10,
                          onColorChanged: (c) {
                            setDialogState(() => _colorL10 = c);
                            setState(() => _colorL10 = c);
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildColorSection(
                          title: 'L50 Percentile',
                          currentColor: _colorL50,
                          onColorChanged: (c) {
                            setDialogState(() => _colorL50 = c);
                            setState(() => _colorL50 = c);
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildColorSection(
                          title: 'L90 Percentile',
                          currentColor: _colorL90,
                          onColorChanged: (c) {
                            setDialogState(() => _colorL90 = c);
                            setState(() => _colorL90 = c);
                          },
                        ),
                      ] else ...[
                        _buildColorSection(
                          title: 'Primary Monochromatic Gradient Base Hue',
                          currentColor: _colorZ,
                          onColorChanged: (c) {
                            setDialogState(() => _colorZ = c);
                            setState(() => _colorZ = c);
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'In Gradient mode, Z, C, A, and percentiles automatically scale their lightness and saturation while maintaining monochromatic harmony.',
                          style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    setDialogState(() {
                      _colorZ = const Color(0xFF2563EB);
                      _colorC = const Color(0xFF16A34A);
                      _colorA = const Color(0xFFDC2626);
                      _colorCap = const Color(0xFFCBD5E1);
                      _colorL10 = const Color(0xFFF59E0B);
                      _colorL50 = const Color(0xFFA855F7);
                      _colorL90 = const Color(0xFF06B6D4);
                      _colorMode = OctaveColorMode.colorful;
                    });
                    setState(() {
                      _colorZ = const Color(0xFF2563EB);
                      _colorC = const Color(0xFF16A34A);
                      _colorA = const Color(0xFFDC2626);
                      _colorCap = const Color(0xFFCBD5E1);
                      _colorL10 = const Color(0xFFF59E0B);
                      _colorL50 = const Color(0xFFA855F7);
                      _colorL90 = const Color(0xFF06B6D4);
                      _colorMode = OctaveColorMode.colorful;
                    });
                  },
                  child: const Text('Reset to Standard'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildColorSection({
    required String title,
    required Color currentColor,
    required ValueChanged<Color> onColorChanged,
  }) {
    final hexController = TextEditingController(text: '#${currentColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}');

    final presetSwatches = [
      const Color(0xFF2563EB), // Blue
      const Color(0xFF0284C7), // Sky Blue
      const Color(0xFF06B6D4), // Cyan
      const Color(0xFF16A34A), // Emerald Green
      const Color(0xFF10B981), // Mint
      const Color(0xFFEAB308), // Yellow
      const Color(0xFFF59E0B), // Amber
      const Color(0xFFEA580C), // Orange
      const Color(0xFFDC2626), // Red
      const Color(0xFFE11D48), // Rose
      const Color(0xFFA855F7), // Purple
      const Color(0xFF4F46E5), // Indigo
      const Color(0xFFCBD5E1), // Slate
      const Color(0xFFFFFFFF), // White
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Row(
          children: [
            // Preview Circle
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: currentColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black26, width: 1.5),
                boxShadow: [BoxShadow(color: currentColor.withValues(alpha: 0.4), blurRadius: 4)],
              ),
            ),
            const SizedBox(width: 10),

            // Typable Hex Field
            SizedBox(
              width: 90,
              height: 32,
              child: TextField(
                controller: hexController,
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace', fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (val) {
                  final clean = val.replaceAll('#', '').trim();
                  if (clean.length == 6) {
                    final intVal = int.tryParse('FF$clean', radix: 16);
                    if (intVal != null) onColorChanged(Color(intVal));
                  }
                },
              ),
            ),
            const SizedBox(width: 10),

            // Swatches List
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: presetSwatches.map((col) {
                    final isSel = currentColor.toARGB32() == col.toARGB32();
                    return GestureDetector(
                      onTap: () => onColorChanged(col),
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: col,
                          shape: BoxShape.circle,
                          border: Border.all(color: isSel ? Colors.white : Colors.black26, width: isSel ? 2 : 1),
                          boxShadow: isSel ? [BoxShadow(color: col.withValues(alpha: 0.8), blurRadius: 4)] : null,
                        ),
                        child: isSel ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // EMPTY STATE CARDS
  // ---------------------------------------------------------------------------
  Widget _buildEmptySavedFileCard(BuildContext context, AppState appState, bool isDark) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48.0, horizontal: 24.0),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.folder_open_outlined, size: 56, color: HbkgColors.adaptiveTextSecondary(context)),
              const SizedBox(height: 14),
              Text(
                'No Saved Measurement Loaded',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextPrimary(context)),
              ),
              const SizedBox(height: 6),
              Text(
                'Open a saved sound measurement file (.bkc, .bkz, .json, .csv) or load directly from your connected SLM memory.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: HbkgColors.adaptiveTextSecondary(context)),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    icon: const Icon(Icons.file_open, size: 18),
                    label: const Text('Open Measurement File...'),
                    onPressed: () => _pickAndLoadSavedFile(context, appState),
                  ),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.sd_storage_outlined, size: 18),
                    label: const Text('Open from Connected SLM...'),
                    onPressed: () => _showSlmFilePicker(context, appState),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyMeasuringCard(BuildContext context, AppState appState, bool isDark) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48.0, horizontal: 24.0),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.play_circle_outline, size: 56, color: HbkgColors.adaptiveTextSecondary(context)),
              const SizedBox(height: 14),
              Text(
                'No Active Measurement Running',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: HbkgColors.adaptiveTextPrimary(context)),
              ),
              const SizedBox(height: 6),
              Text(
                'Start a measurement on your sound level meter or activate Demo mode to view real-time cumulative Leq and percentiles.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: HbkgColors.adaptiveTextSecondary(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MULTI-FORMAT REPORT EXPORT DIALOG
  // ---------------------------------------------------------------------------
  void _showExportDialog(BuildContext context, List<String> frequencies) {
    final appState = context.read<AppState>();
    String selectedFormat = 'HTML';
    bool includeReportInfo = true;
    bool includePlot = true;
    bool includeDataTable = true;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.picture_as_pdf, color: HbkgColors.greenLive),
                  SizedBox(width: 8),
                  Text('Export Frequency Report'),
                ],
              ),
              content: SizedBox(
                width: 480,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Select Export Format:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: ['HTML', 'JSON', 'XLSX', 'PDF', 'DOCX', 'PNG'].map((fmt) {
                        return ChoiceChip(
                          label: Text(fmt),
                          selected: selectedFormat == fmt,
                          onSelected: (sel) {
                            if (sel) setDialogState(() => selectedFormat = fmt);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    const Text('Include Sections:', style: TextStyle(fontWeight: FontWeight.bold)),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Report Info & Metadata (Project, Instrument, GPS, NR)'),
                      value: includeReportInfo,
                      onChanged: (val) => setDialogState(() => includeReportInfo = val ?? true),
                    ),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Octave Plot (Visual Spectrum Chart)'),
                      value: includePlot,
                      onChanged: (val) => setDialogState(() => includePlot = val ?? true),
                    ),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Data Table (All 1/3-Octave Frequencies + A/C/Z Levels)'),
                      value: includeDataTable,
                      onChanged: (val) => setDialogState(() => includeDataTable = val ?? true),
                    ),

                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withValues(alpha: 0.04)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.folder, size: 16, color: HbkgColors.blueSecondary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Target: ${appState.defaultWorkingFolder.isNotEmpty ? appState.defaultWorkingFolder : "Documents\\HBKG"}\\FrequencyReports',
                              style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  icon: const Icon(Icons.save_alt, size: 16),
                  label: const Text('Export Now'),
                  onPressed: () async {
                    Navigator.of(dialogCtx).pop();
                    await _executeExport(
                      context: context,
                      appState: appState,
                      format: selectedFormat,
                      frequencies: frequencies,
                      includeInfo: includeReportInfo,
                      includePlot: includePlot,
                      includeTable: includeDataTable,
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _executeExport({
    required BuildContext context,
    required AppState appState,
    required String format,
    required List<String> frequencies,
    required bool includeInfo,
    required bool includePlot,
    required bool includeTable,
  }) async {
    final now = DateTime.now();
    final ext = format.toLowerCase();
    final String exportProject = _loadedSavedMeasurement != null
        ? _loadedSavedMeasurement!.projectName
        : (widget.projectName.isNotEmpty
            ? widget.projectName
            : (appState.metadata.project.isNotEmpty ? appState.metadata.project : 'Survey'));

    final fileName = FileNamingService.generateFileName(
      prefix: appState.fileNamePrefix,
      type: 'OctaveReport',
      project: exportProject,
      location: appState.metadata.location.isNotEmpty ? appState.metadata.location : 'Site',
      extension: ext,
      timestamp: now,
    );

    final List<String> exportFrequencies = _loadedSavedMeasurement != null
        ? _loadedSavedMeasurement!.frequencies
        : frequencies;
    final List<double> spectrum;
    final double laeq;
    final double lceq;
    final double lzeq;

    if (_loadedSavedMeasurement != null) {
      spectrum = _loadedSavedMeasurement!.spectrumEq;
      laeq = _loadedSavedMeasurement!.laeq;
      lceq = _loadedSavedMeasurement!.lceq;
      lzeq = _loadedSavedMeasurement!.effectiveLzeq;
    } else {
      spectrum = widget.data.spectrum13OctaveLzf;
      laeq = widget.data.laeq > 0 ? widget.data.laeq : OctaveAnalysisReportWidget.synthesizeLaeq(exportFrequencies, spectrum);
      lceq = widget.data.effectiveLceq > 0 ? widget.data.effectiveLceq : OctaveAnalysisReportWidget.synthesizeLceq(exportFrequencies, spectrum);
      lzeq = widget.data.lzeq > 0 ? widget.data.lzeq : OctaveAnalysisReportWidget.synthesizeLzeq(exportFrequencies, spectrum);
    }

    final (nrVal, nrBand) = _calculateNoiseRating(exportFrequencies, spectrum, widget.isOffline);

    List<int> fileBytes;

    if (format == 'JSON') {
      final jsonMap = <String, dynamic>{};
      if (includeInfo) {
        jsonMap['report_info'] = {
          'title': exportProject,
          'timestamp': now.toIso8601String(),
          'device': appState.deviceInfo.model,
          'serial': appState.deviceInfo.serialNumber,
          'gps_lat': appState.metadata.latitude,
          'gps_lon': appState.metadata.longitude,
          'noise_rating_nr': nrVal,
          'decisive_band': nrBand,
        };
      }
      if (includePlot) {
        jsonMap['spectrum_plot'] = {
          for (int i = 0; i < exportFrequencies.length; i++) exportFrequencies[i]: (i < spectrum.length ? spectrum[i] : 0.0),
        };
      }
      if (includeTable) {
        jsonMap['data_table'] = [
          for (int i = 0; i < exportFrequencies.length; i++)
            {
              'frequency_hz': exportFrequencies[i],
              'level_lzeq_db': i < spectrum.length ? spectrum[i] : 0.0,
            },
          {'broadband': 'LAeq', 'level_db': laeq},
          {'broadband': 'LCeq', 'level_db': lceq},
          {'broadband': 'LZeq', 'level_db': lzeq},
        ];
      }
      fileBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(jsonMap));
    } else if (format == 'HTML') {
      final html = StringBuffer();
      html.writeln('<!DOCTYPE html><html><head><meta charset="utf-8">');
      html.writeln('<title>$exportProject - Frequency Analysis Report</title>');
      html.writeln('<style>');
      html.writeln('body { font-family: -apple-system, BlinkMacSystemFont, Segoe UI, Roboto, sans-serif; padding: 24px; color: #1e293b; background: #f8fafc; }');
      html.writeln('h1 { color: #0f172a; margin-bottom: 4px; }');
      html.writeln('.card { background: #ffffff; border-radius: 8px; border: 1px solid #e2e8f0; padding: 18px; margin-bottom: 20px; }');
      html.writeln('table { width: 100%; border-collapse: collapse; margin-top: 10px; font-family: monospace; font-size: 13px; }');
      html.writeln('th, td { border: 1px solid #cbd5e1; padding: 6px 10px; text-align: right; }');
      html.writeln('th { background: #f1f5f9; text-align: left; }');
      html.writeln('</style></head><body>');

      html.writeln('<h1>$exportProject</h1>');
      html.writeln('<p style="color: #64748b;">Generated: ${now.toIso8601String()} | Provenance: ${widget.dataProvenance}</p>');

      if (includeInfo) {
        html.writeln('<div class="card"><h3>Report Information</h3>');
        html.writeln('<p><b>Instrument:</b> ${appState.deviceInfo.model} (${appState.deviceInfo.serialNumber})</p>');
        if (appState.metadata.latitude != null) {
          html.writeln('<p><b>GPS Coordinates:</b> ${appState.metadata.latitude}°, ${appState.metadata.longitude}°</p>');
        }
        html.writeln('<p><b>ISO Noise Rating (NR):</b> <b>$nrVal dB</b> | <b>Decisive Band:</b> $nrBand</p>');
        html.writeln('</div>');
      }

      if (includePlot) {
        html.writeln('<div class="card"><h3>1/3-Octave Spectrum</h3>');
        html.writeln('<svg width="100%" height="200" viewBox="0 0 ${exportFrequencies.length * 20} 200" style="background:#0f172a;border-radius:6px;">');
        for (int i = 0; i < exportFrequencies.length; i++) {
          final level = i < spectrum.length ? spectrum[i] : 0.0;
          final h = ((level - 20) / 80 * 180).clamp(4, 180);
          final x = i * 20 + 2;
          final y = 190 - h;
          html.writeln('<rect x="$x" y="$y" width="16" height="$h" fill="#0284c7" />');
        }
        html.writeln('</svg></div>');
      }

      if (includeTable) {
        html.writeln('<div class="card"><h3>Octave Band Data Table</h3>');
        html.writeln('<table><tr><th>Frequency [Hz]</th><th>LZeq [dB]</th></tr>');
        for (int i = 0; i < exportFrequencies.length; i++) {
          final eqStr = (i < spectrum.length && spectrum[i] > 0) ? spectrum[i].toStringAsFixed(1) : '---';
          html.writeln('<tr><td style="text-align:left">${exportFrequencies[i]} Hz</td><td>$eqStr</td></tr>');
        }
        html.writeln('<tr style="font-weight:bold;background:#f8fafc;"><td style="text-align:left">A-Weighted (LAeq)</td><td>${laeq.toStringAsFixed(1)}</td></tr>');
        html.writeln('<tr style="font-weight:bold;background:#f8fafc;"><td style="text-align:left">C-Weighted (LCeq)</td><td>${lceq.toStringAsFixed(1)}</td></tr>');
        html.writeln('<tr style="font-weight:bold;background:#f8fafc;"><td style="text-align:left">Z-Weighted (LZeq)</td><td>${lzeq.toStringAsFixed(1)}</td></tr>');
        html.writeln('</table></div>');
      }

      html.writeln('</body></html>');
      fileBytes = utf8.encode(html.toString());
    } else {
      final sb = StringBuffer();
      if (includeInfo) {
        sb.writeln('Project,$exportProject');
        sb.writeln('Timestamp,${now.toIso8601String()}');
        sb.writeln('Instrument,${appState.deviceInfo.model}');
        sb.writeln('Serial,${appState.deviceInfo.serialNumber}');
        sb.writeln('NR Value,$nrVal dB');
        sb.writeln('NR Decisive Band,$nrBand');
        sb.writeln('');
      }
      if (includeTable) {
        sb.writeln('Frequency,LZeq [dB]');
        for (int i = 0; i < exportFrequencies.length; i++) {
          final eqStr = (i < spectrum.length && spectrum[i] > 0) ? spectrum[i].toStringAsFixed(1) : '';
          sb.writeln('${exportFrequencies[i]} Hz,$eqStr');
        }
        sb.writeln('LAeq,${laeq > 0 ? laeq.toStringAsFixed(1) : ""}');
        sb.writeln('LCeq,${lceq > 0 ? lceq.toStringAsFixed(1) : ""}');
        sb.writeln('LZeq,${lzeq > 0 ? lzeq.toStringAsFixed(1) : ""}');
      }
      fileBytes = utf8.encode(sb.toString());
    }

    if (context.mounted) {
      await StorageService.saveFile(
        context: context,
        appState: appState,
        fileName: fileName,
        bytes: fileBytes,
        subFolder: 'FrequencyReports',
      );
    }
  }

  Widget _buildLineChart({
    required List<String> frequencies,
    required List<_LineSeries> seriesList,
    required double minDb,
    required double maxDb,
    required bool isSmoothed,
    required bool isDark,
    required Color accent,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final int count = frequencies.length;
        final double stepX = count > 0 ? width / count : 1.0;

        return MouseRegion(
          onHover: (event) {
            final int idx = (event.localPosition.dx / stepX).floor().clamp(0, count - 1);
            if (_hoveredIndex != idx) {
              setState(() => _hoveredIndex = idx);
            }
          },
          child: GestureDetector(
            onTapUp: (details) {
              final int idx = (details.localPosition.dx / stepX).floor().clamp(0, count - 1);
              setState(() => _hoveredIndex = _hoveredIndex == idx ? null : idx);
            },
            child: CustomPaint(
              size: Size(width, constraints.maxHeight),
              painter: _OctaveLineChartPainter(
                frequencies: frequencies,
                seriesList: seriesList,
                minDb: minDb,
                maxDb: maxDb,
                isSmoothed: isSmoothed,
                hoveredIndex: _hoveredIndex,
                cursorColor: const Color(0xFFF59E0B),
                isDark: isDark,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LineSeries {
  final String label;
  final Color color;
  final List<double> values;
  final bool isDashed;
  final double strokeWidth = 2.2;

  const _LineSeries({
    required this.label,
    required this.color,
    required this.values,
    this.isDashed = false,
  });
}

class _OctaveLineChartPainter extends CustomPainter {
  final List<String> frequencies;
  final List<_LineSeries> seriesList;
  final double minDb;
  final double maxDb;
  final bool isSmoothed;
  final int? hoveredIndex;
  final Color cursorColor;
  final bool isDark;

  _OctaveLineChartPainter({
    required this.frequencies,
    required this.seriesList,
    required this.minDb,
    required this.maxDb,
    required this.isSmoothed,
    required this.hoveredIndex,
    required this.cursorColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (frequencies.isEmpty || seriesList.isEmpty) return;

    final double rangeDb = maxDb - minDb;
    final int count = frequencies.length;
    final double stepX = size.width / count;

    double getX(int i) => (i + 0.5) * stepX;
    double getY(double db) {
      final double fraction = ((db - minDb) / rangeDb).clamp(0.0, 1.0);
      return size.height - (fraction * size.height);
    }

    // 1. Draw hovered vertical cursor bar if hovered
    if (hoveredIndex != null && hoveredIndex! >= 0 && hoveredIndex! < count) {
      final double cx = getX(hoveredIndex!);
      final cursorPaint = Paint()
        ..color = cursorColor.withValues(alpha: 0.15)
        ..style = PaintingStyle.fill;
      canvas.drawRect(Rect.fromLTWH(cx - (stepX / 2), 0, stepX, size.height), cursorPaint);

      final linePaint = Paint()
        ..color = cursorColor.withValues(alpha: 0.6)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), linePaint);
    }

    // 2. Draw each series line
    for (final s in seriesList) {
      final List<Offset> points = [];
      for (int i = 0; i < count; i++) {
        if (i < s.values.length) {
          final val = s.values[i];
          if (val > minDb) {
            points.add(Offset(getX(i), getY(val)));
          }
        }
      }

      if (points.isEmpty) continue;

      final paint = Paint()
        ..color = s.color
        ..strokeWidth = s.strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      if (points.length == 1) {
        canvas.drawCircle(points.first, 3.5, paint..style = PaintingStyle.fill);
        continue;
      }

      final path = Path();
      path.moveTo(points.first.dx, points.first.dy);

      if (isSmoothed && points.length > 2) {
        for (int i = 0; i < points.length - 1; i++) {
          final p0 = i > 0 ? points[i - 1] : points[i];
          final p1 = points[i];
          final p2 = points[i + 1];
          final p3 = i < points.length - 2 ? points[i + 2] : p2;

          // Gentle peak crest overshoot (lower Y is higher dB in canvas coordinates)
          // Preserves the acoustic energy envelope under the curve
          double crest1 = 0.0;
          if (p1.dy < p0.dy && p1.dy < p2.dy) {
            crest1 = -1.5; // Crest slightly higher at peaks
          }
          double crest2 = 0.0;
          if (p2.dy < p1.dy && p2.dy < p3.dy) {
            crest2 = -1.5;
          }

          final cp1x = p1.dx + (p2.dx - p0.dx) / 6.0;
          final cp1y = p1.dy + (p2.dy - p0.dy) / 6.0 + crest1;
          final cp2x = p2.dx - (p3.dx - p1.dx) / 6.0;
          final cp2y = p2.dy - (p3.dy - p1.dy) / 6.0 + crest2;

          path.cubicTo(cp1x, cp1y, cp2x, cp2y, p2.dx, p2.dy);
        }
      } else {
        for (int i = 1; i < points.length; i++) {
          path.lineTo(points[i].dx, points[i].dy);
        }
      }

      if (s.isDashed) {
        _drawDashedPath(canvas, path, paint);
      } else {
        canvas.drawPath(path, paint);
      }

      // Draw point markers: only on the hovered band to keep Caps (Smooth) spline clean
      if (hoveredIndex != null && hoveredIndex! >= 0 && hoveredIndex! < count) {
        for (final pt in points) {
          if ((getX(hoveredIndex!) - pt.dx).abs() < (stepX / 2)) {
            final dotFill = Paint()..color = s.color..style = PaintingStyle.fill;
            final dotRing = Paint()
              ..color = isDark ? const Color(0xFF1E222B) : Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5;
            canvas.drawCircle(pt, 4.2, dotFill);
            canvas.drawCircle(pt, 4.2, dotRing);

            final highlightRing = Paint()
              ..color = const Color(0xFFF59E0B).withValues(alpha: 0.6)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0;
            canvas.drawCircle(pt, 6.5, highlightRing);
            break;
          }
        }
      }
    }
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint) {
    const double dashWidth = 5.0;
    const double dashSpace = 3.5;
    double distance = 0.0;
    for (final metric in path.computeMetrics()) {
      while (distance < metric.length) {
        final double nextDistance = min(distance + dashWidth, metric.length);
        final extractPath = metric.extractPath(distance, nextDistance);
        canvas.drawPath(extractPath, paint);
        distance += dashWidth + dashSpace;
      }
      distance = 0.0;
    }
  }

  @override
  bool shouldRepaint(covariant _OctaveLineChartPainter oldDelegate) {
    return oldDelegate.frequencies != frequencies ||
        oldDelegate.seriesList != seriesList ||
        oldDelegate.minDb != minDb ||
        oldDelegate.maxDb != maxDb ||
        oldDelegate.isSmoothed != isSmoothed ||
        oldDelegate.hoveredIndex != hoveredIndex ||
        oldDelegate.isDark != isDark;
  }
}
