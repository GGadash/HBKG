import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/acoustic_data.dart';
import '../../../core/models/saved_octave_measurement.dart';
import '../../../core/models/slm_about_data.dart';
import '../../../core/models/slm_state.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import '../../dashboard/widgets/slm_hardware_gps_card.dart';
import 'octave_analysis_report.dart';
import '../../../core/models/tonal_detection_models.dart';
import '../../../core/services/tonal_detection_engine.dart';

/// Mobile 1/3-Octave Frequency Analysis View.
///
/// Tailored for Android 10+ mobile devices in field acoustic testing.
/// Supports:
/// 1. Portrait Compact View with interactive touch scrubber & dynamic HUD.
/// 2. Landscape Full-Width Precision Scrubber with maximized acoustic spectrum.
/// 3. Strict IEC 61672:2013 and acoustic norms (Z >= C, no arbitrary offsets).
/// 4. Live Mode (Leq,t and/or L instantaneous) vs Measuring/Saved Mode (Cumulative Leq & percentiles).
/// 5. Overlapping bars (Z behind, C middle, A top) with inversion handling at 2-4 kHz.
/// 6. Progressive disclosure: Tabular Data sheet and Advanced Settings bottom sheet.
class MobileFrequencyView extends StatefulWidget {
  final AcousticData? customData;
  final bool isDemoStudio;
  final bool isEmbedded;

  const MobileFrequencyView({
    super.key,
    this.customData,
    this.isDemoStudio = false,
    this.isEmbedded = false,
  });

  @override
  State<MobileFrequencyView> createState() => _MobileFrequencyViewState();
}

class _MobileFrequencyViewState extends State<MobileFrequencyView> {
  // Plot mode: Live, Measuring, Saved
  OctavePlotMode _activeMode = OctavePlotMode.liveSingle;
  SavedOctaveMeasurement? _loadedSavedMeasurement;
  bool _wasMeasuring = false;

  // Frequency weightings
  bool _weightZ = true; // Z default
  bool _weightC = true;
  bool _weightA = true;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    _weightZ = appState.defaultWeightZ;
    _weightC = appState.defaultWeightC;
    _weightA = appState.defaultWeightA;
  }

  // Metric toggles: Leq vs L
  bool _showLeq = true; // Default: Leq (short-term in live, cumulative in measuring)
  bool _showL = false;

  // Time weighting selection
  OctaveTimeSelection _timeSelection = OctaveTimeSelection.fast;

  // Bar presentation
  OctaveBarStyle _barStyle = OctaveBarStyle.overlapping; // Overlapping default
  bool _extendRange = false; // false = 10-90 dB, true = -40 to 140 dB
  OctaveColorMode _colorMode = OctaveColorMode.colorful; // Colorful default

  // Percentiles for Measuring / Saved modes
  bool _showL10 = false;
  bool _showL50 = false;
  bool _showL90 = false;

  // Touch scrubber cursor: null = none; 0..32 = band index; -1 = Total A; -2 = Total C; -3 = Total Z
  int? _scrubbedIndex;

  // Cap colors matching desktop octave_analysis_report
  Color _resolveCapColor(String weighting, bool isDark) {
    if (isDark) {
      switch (weighting.toUpperCase()) {
        case 'Z':
          return const Color(0xFFFFFFFF); // White
        case 'C':
          return const Color(0xFFD1D5DB); // Light Grey
        case 'A':
          return const Color(0xFF9CA3AF); // Little Darker Gray
        default:
          return const Color(0xFFCBD5E1);
      }
    } else {
      switch (weighting.toUpperCase()) {
        case 'Z':
          return const Color(0xFF0F172A); // Slate-900 / Near Black
        case 'C':
          return const Color(0xFF475569); // Slate-600 / Medium Grey
        case 'A':
          return const Color(0xFF64748B); // Slate-500 / Slate Grey
        default:
          return const Color(0xFF334155);
      }
    }
  }

  // Calculate highest band index according to dominant weighting rule:
  // If all 3 selected: max determined using Z. If no Z selected: using C. If only A selected: using A.
  int? _resolveHighestBandIndex({
    required List<double> valsZ,
    required List<double> valsC,
    required List<double> valsA,
    required bool weightZ,
    required bool weightC,
    required bool weightA,
  }) {
    List<double>? targetVals;
    if (weightZ) {
      targetVals = valsZ;
    } else if (weightC) {
      targetVals = valsC;
    } else if (weightA) {
      targetVals = valsA;
    }
    if (targetVals == null || targetVals.isEmpty) return null;
    int maxIdx = -1;
    double maxVal = -double.infinity;
    for (int i = 0; i < targetVals.length; i++) {
      if (targetVals[i] > maxVal && targetVals[i] > 0) {
        maxVal = targetVals[i];
        maxIdx = i;
      }
    }
    return maxIdx != -1 ? maxIdx : null;
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = HbkgColors.blueSecondary;
    final size = MediaQuery.of(context).size;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape || size.height < 500;

    final bool isMeasuring = appState.slmState.isMeasuring ||
        appState.isMeasuring ||
        appState.slmState == SlmMeasurementState.running;
    final bool isPaused = appState.slmState.isPaused ||
        appState.isPaused ||
        appState.slmState == SlmMeasurementState.paused;
    final effectiveData = widget.customData ?? (widget.isDemoStudio ? appState.demoData : appState.latestData);
    final bool hasMeasData = effectiveData.hasLaeqMeas || appState.isResultMeasured;

    // Automatically transition to Measuring mode when active measurement transitions from inactive to started
    if (isMeasuring && !_wasMeasuring) {
      _loadedSavedMeasurement = null;
      if (appState.activeSavedMeasurement != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) appState.clearActiveSavedMeasurement();
        });
      }
      _activeMode = OctavePlotMode.measuringDual;
    } else if (!isMeasuring && !isPaused && !hasMeasData && _activeMode == OctavePlotMode.measuringDual) {
      // Revert to Live mode once stopped and cumulative data is reset
      _activeMode = OctavePlotMode.liveSingle;
    }
    _wasMeasuring = isMeasuring;

    // Sync externally loaded measurement from AppState (only when not actively measuring)
    if (appState.activeSavedMeasurement != null &&
        _loadedSavedMeasurement != appState.activeSavedMeasurement &&
        !isMeasuring &&
        !isPaused) {
      _loadedSavedMeasurement = appState.activeSavedMeasurement;
      _activeMode = OctavePlotMode.savedTriple;
      if (!appState.tonalSpectrumSource.contains('Total')) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) appState.setTonalSpectrumSource('LZeq (Total)');
        });
      }
    } else if (_loadedSavedMeasurement != null && appState.activeSavedMeasurement == null) {
      _loadedSavedMeasurement = null;
      if (_activeMode == OctavePlotMode.savedTriple) {
        _activeMode = OctavePlotMode.liveSingle;
        if (appState.tonalSpectrumSource.contains('Total')) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) appState.setTonalSpectrumSource('LZeq (1s)');
          });
        }
      }
    }

    // Resolve frequencies according to appState mode
    final List<String> frequencies = _resolveFrequencies(appState);

    // Extract data vectors
    final (
      List<double> liveZ,
      List<double> liveC,
      List<double> liveA,
      List<double> cumulZ,
      List<double> cumulC,
      List<double> cumulA,
      List<double> pL10,
      List<double> pL50,
      List<double> pL90,
      double totalZ,
      double totalC,
      double totalA,
      double capTotalZ,
      double capTotalC,
      double capTotalA,
    ) = _extractSpectrumData(appState, frequencies);

    final isCumulativeMode = _activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple;
    final int? autoPeakIndex = _resolveHighestBandIndex(
      valsZ: isCumulativeMode ? cumulZ : liveZ,
      valsC: isCumulativeMode ? cumulC : liveC,
      valsA: isCumulativeMode ? cumulA : liveA,
      weightZ: _weightZ,
      weightC: _weightC,
      weightA: _weightA,
    );

    final List<double> targetTonalLevels;
    if (_weightZ) {
      targetTonalLevels = isCumulativeMode ? cumulZ : liveZ;
    } else if (_weightC) {
      targetTonalLevels = isCumulativeMode ? cumulC : liveC;
    } else {
      targetTonalLevels = isCumulativeMode ? cumulA : liveA;
    }

    final tonalResult = TonalDetectionEngine.analyze(
      frequencyLabels: frequencies,
      levels: targetTonalLevels,
      config: appState.tonalConfig,
      isStale: appState.isConnected && (appState.connectionStatus != ConnectionStatus.connected),
      isOverload: effectiveData.isOverload,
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

    final detectedToneIndices = <int>{};
    for (final det in tonalResult.detections) {
      for (final bandHz in det.allInvolvedBandsHz) {
        for (int i = 0; i < frequencies.length; i++) {
          final fHz = TonalFrequencies.parseLabelToHz(frequencies[i]) ?? -1.0;
          if (fHz == bandHz) {
            detectedToneIndices.add(i);
          }
        }
      }
    }

    if (widget.isEmbedded) {
      return Card(
        color: isDark ? const Color(0xFF131822) : const Color(0xFFF8FAFC),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
        ),
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: SizedBox(
          height: 480,
          child: Column(
            children: [
              // 1. Top HUD & Scrubber Banner
              _buildTopHudBanner(
                context: context,
                appState: appState,
                frequencies: frequencies,
                liveZ: liveZ,
                liveC: liveC,
                liveA: liveA,
                cumulZ: cumulZ,
                cumulC: cumulC,
                cumulA: cumulA,
                totalZ: totalZ,
                totalC: totalC,
                totalA: totalA,
                autoPeakIndex: autoPeakIndex,
                tonalResult: tonalResult,
                tonalPrimaryIndex: tonalPrimaryIndex,
                isDark: isDark,
                accent: accent,
              ),

              // Tonal Detection Compact Bar (shown when Tone Detection mode is active)
              if (appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection)
                _buildMobileTonalControlBar(context, appState, tonalResult, isDark, accent),

              // 2. Main Spectrum Chart with Touch Scrubber
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: _buildSpectrumCard(
                    context: context,
                    frequencies: frequencies,
                    liveZ: liveZ,
                    liveC: liveC,
                    liveA: liveA,
                    cumulZ: cumulZ,
                    cumulC: cumulC,
                    cumulA: cumulA,
                    pL10: pL10,
                    pL50: pL50,
                    pL90: pL90,
                    totalZ: totalZ,
                    totalC: totalC,
                    totalA: totalA,
                    capTotalZ: capTotalZ,
                    capTotalC: capTotalC,
                    capTotalA: capTotalA,
                    autoPeakIndex: autoPeakIndex,
                    tonalResult: tonalResult,
                    tonalPrimaryIndex: tonalPrimaryIndex,
                    detectedToneIndices: detectedToneIndices,
                    isDark: isDark,
                    accent: accent,
                    isLandscape: false,
                  ),
                ),
              ),

              // 3. Compact Mobile Control Panel & Ribbon
              _buildMobileControlRibbon(context, appState, isDark, accent),
            ],
          ),
        ),
      );
    }

    if (isLandscape) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        body: SafeArea(
          child: _buildLandscapeView(
            context: context,
            appState: appState,
            frequencies: frequencies,
            liveZ: liveZ,
            liveC: liveC,
            liveA: liveA,
            cumulZ: cumulZ,
            cumulC: cumulC,
            cumulA: cumulA,
            pL10: pL10,
            pL50: pL50,
            pL90: pL90,
            totalZ: totalZ,
            totalC: totalC,
            totalA: totalA,
            capTotalZ: capTotalZ,
            capTotalC: capTotalC,
            capTotalA: capTotalA,
            autoPeakIndex: autoPeakIndex,
            tonalResult: tonalResult,
            tonalPrimaryIndex: tonalPrimaryIndex,
            detectedToneIndices: detectedToneIndices,
            isDark: isDark,
            accent: accent,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B111E) : const Color(0xFFF1F5F9),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Top HUD & Scrubber Banner
            _buildTopHudBanner(
              context: context,
              appState: appState,
              frequencies: frequencies,
              liveZ: liveZ,
              liveC: liveC,
              liveA: liveA,
              cumulZ: cumulZ,
              cumulC: cumulC,
              cumulA: cumulA,
              totalZ: totalZ,
              totalC: totalC,
              totalA: totalA,
              autoPeakIndex: autoPeakIndex,
              tonalResult: tonalResult,
              tonalPrimaryIndex: tonalPrimaryIndex,
              isDark: isDark,
              accent: accent,
            ),

            // Tonal Detection Compact Bar (shown when Tone Detection mode is active)
            if (appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection)
              _buildMobileTonalControlBar(context, appState, tonalResult, isDark, accent),

            // 2. Main Spectrum Chart with Touch Scrubber
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: _buildSpectrumCard(
                  context: context,
                  frequencies: frequencies,
                  liveZ: liveZ,
                  liveC: liveC,
                  liveA: liveA,
                  cumulZ: cumulZ,
                  cumulC: cumulC,
                  cumulA: cumulA,
                  pL10: pL10,
                  pL50: pL50,
                  pL90: pL90,
                  totalZ: totalZ,
                  totalC: totalC,
                  totalA: totalA,
                  capTotalZ: capTotalZ,
                  capTotalC: capTotalC,
                  capTotalA: capTotalA,
                  autoPeakIndex: autoPeakIndex,
                  tonalResult: tonalResult,
                  tonalPrimaryIndex: tonalPrimaryIndex,
                  detectedToneIndices: detectedToneIndices,
                  isDark: isDark,
                  accent: accent,
                  isLandscape: false,
                ),
              ),
            ),

            // 3. Compact Mobile Control Panel & Ribbon
            _buildMobileControlRibbon(context, appState, isDark, accent),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // DATA EXTRACTION & MAPPING
  // ===========================================================================

  List<String> _resolveFrequencies(AppState appState) {
    switch (appState.frequencyMode) {
      case FrequencyMode.normal:
        return AcousticData.normalFrequencies;
      case FrequencyMode.extended:
        return AcousticData.extendedFrequencies;
      case FrequencyMode.infraSound:
        return AcousticData.infraSoundFrequencies;
    }
  }

  (
    List<double> liveZ,
    List<double> liveC,
    List<double> liveA,
    List<double> cumulZ,
    List<double> cumulC,
    List<double> cumulA,
    List<double> pL10,
    List<double> pL50,
    List<double> pL90,
    double totalZ,
    double totalC,
    double totalA,
    double capTotalZ,
    double capTotalC,
    double capTotalA,
  ) _extractSpectrumData(AppState appState, List<String> frequencies) {
    final data = widget.customData ?? (widget.isDemoStudio ? appState.demoData : appState.latestData);
    final saved = _loadedSavedMeasurement ?? appState.activeSavedMeasurement;
    final int count = frequencies.length;

    List<double> liveZ = List.filled(count, 0.0);
    List<double> liveC = List.filled(count, 0.0);
    List<double> liveA = List.filled(count, 0.0);
    List<double> cumulZ = List.filled(count, 0.0);
    List<double> cumulC = List.filled(count, 0.0);
    List<double> cumulA = List.filled(count, 0.0);
    List<double> pL10 = List.filled(count, 0.0);
    List<double> pL50 = List.filled(count, 0.0);
    List<double> pL90 = List.filled(count, 0.0);

    double totalZ = 0.0;
    double totalC = 0.0;
    double totalA = 0.0;
    double capTotalZ = 0.0;
    double capTotalC = 0.0;
    double capTotalA = 0.0;

    if (_activeMode == OctavePlotMode.savedTriple && saved != null) {
      // Saved measurement mode: only extract when explicitly in Saved mode
      for (int i = 0; i < count; i++) {
        final freq = frequencies[i];
        cumulZ[i] = _findLevelInSaved(saved.spectrumLzeq ?? saved.spectrumEq, saved.frequencies, freq, i);
        final directC = _findLevelInSaved(saved.spectrumLceq ?? const [], saved.frequencies, freq, i);
        if (directC > -100 && directC != 0 && directC != -32768) {
          cumulC[i] = directC;
        } else {
          final z = cumulZ[i];
          cumulC[i] = (z > -100 && z != 0 && z != -32768) ? (z + (OctaveAnalysisReportWidget.iecCWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0;
        }

        final directA = _findLevelInSaved(saved.spectrumLaeq ?? const [], saved.frequencies, freq, i);
        if (directA > -100 && directA != 0 && directA != -32768) {
          cumulA[i] = directA;
        } else {
          final z = cumulZ[i];
          cumulA[i] = (z > -100 && z != 0 && z != -32768) ? (z + (OctaveAnalysisReportWidget.iecAWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0;
        }

        if (saved.spectrumL10 != null) pL10[i] = _findLevelInSaved(saved.spectrumL10!, saved.frequencies, freq, i);
        if (saved.spectrumL50 != null) pL50[i] = _findLevelInSaved(saved.spectrumL50!, saved.frequencies, freq, i);
        if (saved.spectrumL90 != null) pL90[i] = _findLevelInSaved(saved.spectrumL90!, saved.frequencies, freq, i);

        // Populate live vectors for instantaneous caps
        liveZ[i] = cumulZ[i];
        liveC[i] = cumulC[i];
        liveA[i] = cumulA[i];
      }
      totalZ = saved.effectiveLzeq;
      totalC = saved.lceq > 0 ? saved.lceq : OctaveAnalysisReportWidget.synthesizeLceq(frequencies, cumulC);
      totalA = saved.laeq > 0 ? saved.laeq : OctaveAnalysisReportWidget.synthesizeLaeq(frequencies, cumulA);
      capTotalZ = totalZ;
      capTotalC = totalC;
      capTotalA = totalA;
    } else {
      // Live or Measuring mode
      for (int i = 0; i < count; i++) {
        final freq = frequencies[i];
        if (_showLeq) {
          liveZ[i] = i < data.spectrum13OctaveLzeqShort.length ? data.spectrum13OctaveLzeqShort[i] : (i < data.spectrum13OctaveLzf.length ? data.spectrum13OctaveLzf[i] : 0.0);
          final directC = i < data.spectrum13OctaveLceqShort.length ? data.spectrum13OctaveLceqShort[i] : 0.0;
          liveC[i] = (directC > -100 && directC != 0 && directC != -32768) ? directC : ((liveZ[i] > -100 && liveZ[i] != 0 && liveZ[i] != -32768) ? (liveZ[i] + (OctaveAnalysisReportWidget.iecCWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0);
          final directA = i < data.spectrum13OctaveLaeqShort.length ? data.spectrum13OctaveLaeqShort[i] : 0.0;
          liveA[i] = (directA > -100 && directA != 0 && directA != -32768) ? directA : ((liveZ[i] > -100 && liveZ[i] != 0 && liveZ[i] != -32768) ? (liveZ[i] + (OctaveAnalysisReportWidget.iecAWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0);
        } else {
          switch (_timeSelection) {
            case OctaveTimeSelection.fast:
              liveZ[i] = i < data.spectrum13OctaveLzf.length ? data.spectrum13OctaveLzf[i] : 0.0;
              final directC = i < data.spectrum13OctaveLcf.length ? data.spectrum13OctaveLcf[i] : 0.0;
              liveC[i] = (directC > -100 && directC != 0 && directC != -32768) ? directC : ((liveZ[i] > -100 && liveZ[i] != 0 && liveZ[i] != -32768) ? (liveZ[i] + (OctaveAnalysisReportWidget.iecCWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0);
              final directA = i < data.spectrum13OctaveLaf.length ? data.spectrum13OctaveLaf[i] : 0.0;
              liveA[i] = (directA > -100 && directA != 0 && directA != -32768) ? directA : ((liveZ[i] > -100 && liveZ[i] != 0 && liveZ[i] != -32768) ? (liveZ[i] + (OctaveAnalysisReportWidget.iecAWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0);
              break;
            case OctaveTimeSelection.slow:
              liveZ[i] = i < data.spectrum13OctaveLzs.length ? data.spectrum13OctaveLzs[i] : (i < data.spectrum13OctaveLzf.length && data.spectrum13OctaveLzf[i] > -100 && data.spectrum13OctaveLzf[i] != 0 ? (data.spectrum13OctaveLzf[i] - 0.3).clamp(-40.0, 140.0) : 0.0);
              liveC[i] = i < data.spectrum13OctaveLcs.length ? data.spectrum13OctaveLcs[i] : ((liveZ[i] > -100 && liveZ[i] != 0 && liveZ[i] != -32768) ? (liveZ[i] + (OctaveAnalysisReportWidget.iecCWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0);
              liveA[i] = i < data.spectrum13OctaveLas.length ? data.spectrum13OctaveLas[i] : ((liveZ[i] > -100 && liveZ[i] != 0 && liveZ[i] != -32768) ? (liveZ[i] + (OctaveAnalysisReportWidget.iecAWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0);
              break;
            case OctaveTimeSelection.impulse:
              liveZ[i] = i < data.spectrum13OctaveLzi.length ? data.spectrum13OctaveLzi[i] : (i < data.spectrum13OctaveLzf.length && data.spectrum13OctaveLzf[i] > -100 && data.spectrum13OctaveLzf[i] != 0 ? (data.spectrum13OctaveLzf[i] + 1.8).clamp(-40.0, 140.0) : 0.0);
              liveC[i] = i < data.spectrum13OctaveLci.length ? data.spectrum13OctaveLci[i] : ((liveZ[i] > -100 && liveZ[i] != 0 && liveZ[i] != -32768) ? (liveZ[i] + (OctaveAnalysisReportWidget.iecCWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0);
              liveA[i] = i < data.spectrum13OctaveLai.length ? data.spectrum13OctaveLai[i] : ((liveZ[i] > -100 && liveZ[i] != 0 && liveZ[i] != -32768) ? (liveZ[i] + (OctaveAnalysisReportWidget.iecAWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0);
              break;
          }
        }

        // Cumulative integrating Leq
        cumulZ[i] = i < data.spectrum13OctaveLzeqCumulative.length ? data.spectrum13OctaveLzeqCumulative[i] : 0.0;
        final directCumulC = i < data.spectrum13OctaveLceqCumulative.length ? data.spectrum13OctaveLceqCumulative[i] : 0.0;
        cumulC[i] = (directCumulC > -100 && directCumulC != 0 && directCumulC != -32768) ? directCumulC : ((cumulZ[i] > -100 && cumulZ[i] != 0 && cumulZ[i] != -32768) ? (cumulZ[i] + (OctaveAnalysisReportWidget.iecCWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0);
        final directCumulA = i < data.spectrum13OctaveLaeqCumulative.length ? data.spectrum13OctaveLaeqCumulative[i] : 0.0;
        cumulA[i] = (directCumulA > -100 && directCumulA != 0 && directCumulA != -32768) ? directCumulA : ((cumulZ[i] > -100 && cumulZ[i] != 0 && cumulZ[i] != -32768) ? (cumulZ[i] + (OctaveAnalysisReportWidget.iecAWeighting[freq] ?? 0.0)).clamp(-40.0, 140.0) : 0.0);

        // Percentiles
        pL10[i] = i < data.spectrum13OctaveL10.length ? data.spectrum13OctaveL10[i] : 0.0;
        pL50[i] = i < data.spectrum13OctaveL50.length ? data.spectrum13OctaveL50[i] : 0.0;
        pL90[i] = i < data.spectrum13OctaveL90.length ? data.spectrum13OctaveL90[i] : 0.0;
      }

      // Totals
      if (_activeMode == OctavePlotMode.measuringDual && (appState.slmState.isMeasuring || data.hasLaeqMeas)) {
        totalZ = data.lzeq > 0 ? data.lzeq : OctaveAnalysisReportWidget.synthesizeLzeq(frequencies, cumulZ);
        totalC = data.effectiveLceq > 0 ? data.effectiveLceq : OctaveAnalysisReportWidget.synthesizeLceq(frequencies, cumulC);
        totalA = data.laeqMeas > 0 ? data.laeqMeas : (data.laeq > 0 ? data.laeq : OctaveAnalysisReportWidget.synthesizeLaeq(frequencies, cumulA));
        // In measuring mode, caps represent current short-term/instantaneous levels
        capTotalZ = data.lzf > 0 ? data.lzf : totalZ;
        capTotalC = data.lcf > 0 ? data.lcf : totalC;
        capTotalA = data.laf > 0 ? data.laf : totalA;
      } else {
        if (_showLeq) {
          totalZ = data.lzeq > 0 ? data.lzeq : (data.lzf > 0 ? data.lzf : OctaveAnalysisReportWidget.synthesizeLzeq(frequencies, liveZ));
          totalC = data.effectiveLceq > 0 ? data.effectiveLceq : (data.lcf > 0 ? data.lcf : OctaveAnalysisReportWidget.synthesizeLceq(frequencies, liveC));
          totalA = data.laeqShort > 0 ? data.laeqShort : (data.laeq > 0 ? data.laeq : (data.laf > 0 ? data.laf : OctaveAnalysisReportWidget.synthesizeLaeq(frequencies, liveA)));
        } else {
          switch (_timeSelection) {
            case OctaveTimeSelection.fast:
              totalZ = data.lzf > 0 ? data.lzf : OctaveAnalysisReportWidget.synthesizeLzeq(frequencies, liveZ);
              totalC = data.lcf > 0 ? data.lcf : OctaveAnalysisReportWidget.synthesizeLceq(frequencies, liveC);
              totalA = data.laf > 0 ? data.laf : OctaveAnalysisReportWidget.synthesizeLaeq(frequencies, liveA);
              break;
            case OctaveTimeSelection.slow:
              totalZ = data.lzs > 0 ? data.lzs : OctaveAnalysisReportWidget.synthesizeLzeq(frequencies, liveZ);
              totalC = data.lcs > 0 ? data.lcs : OctaveAnalysisReportWidget.synthesizeLceq(frequencies, liveC);
              totalA = data.las > 0 ? data.las : OctaveAnalysisReportWidget.synthesizeLaeq(frequencies, liveA);
              break;
            case OctaveTimeSelection.impulse:
              totalZ = data.lzi > 0 ? data.lzi : OctaveAnalysisReportWidget.synthesizeLzeq(frequencies, liveZ);
              totalC = data.lci > 0 ? data.lci : OctaveAnalysisReportWidget.synthesizeLceq(frequencies, liveC);
              totalA = data.lai > 0 ? data.lai : OctaveAnalysisReportWidget.synthesizeLaeq(frequencies, liveA);
              break;
          }
        }
        capTotalZ = totalZ;
        capTotalC = totalC;
        capTotalA = totalA;
      }
    }

    return (liveZ, liveC, liveA, cumulZ, cumulC, cumulA, pL10, pL50, pL90, totalZ, totalC, totalA, capTotalZ, capTotalC, capTotalA);
  }

  double _findLevelInSaved(List<double> levels, List<String> savedFreqs, String targetFreq, int fallbackIdx) {
    final idx = savedFreqs.indexOf(targetFreq);
    if (idx != -1 && idx < levels.length) return levels[idx];
    if (fallbackIdx < levels.length) return levels[fallbackIdx];
    return 0.0;
  }

  // ===========================================================================
  // 1. TOP HUD BANNER (CURSOR INSPECTION & TOTAL BROADBAND)
  // ===========================================================================

  Widget _buildTopHudBanner({
    required BuildContext context,
    required AppState appState,
    required List<String> frequencies,
    required List<double> liveZ,
    required List<double> liveC,
    required List<double> liveA,
    required List<double> cumulZ,
    required List<double> cumulC,
    required List<double> cumulA,
    required double totalZ,
    required double totalC,
    required double totalA,
    int? autoPeakIndex,
    TonalAnalysisResult? tonalResult,
    int? tonalPrimaryIndex,
    required bool isDark,
    required Color accent,
  }) {
    final hasCursor = _scrubbedIndex != null;
    String headerTitle = 'Total Broadband (A / C / Z)';
    double valZ = totalZ;
    double valC = totalC;
    double valA = totalA;
    String metricLabel = _activeMode == OctavePlotMode.liveSingle
        ? (_showLeq ? 'Leq,t (250ms)' : 'L${_timeSelectionSuffix()}')
        : 'Cumulative Leq';

    if (hasCursor) {
      if (_scrubbedIndex == -1) {
        headerTitle = 'Total A-Weighted';
        valZ = 0.0;
        valC = 0.0;
        valA = totalA;
      } else if (_scrubbedIndex == -2) {
        headerTitle = 'Total C-Weighted';
        valZ = 0.0;
        valC = totalC;
        valA = 0.0;
      } else if (_scrubbedIndex == -3) {
        headerTitle = 'Total Z-Weighted';
        valZ = totalZ;
        valC = 0.0;
        valA = 0.0;
      } else if (_scrubbedIndex! >= 0 && _scrubbedIndex! < frequencies.length) {
        final idx = _scrubbedIndex!;
        final inspectHz = TonalFrequencies.parseLabelToHz(frequencies[idx]);
        final matchedTone = tonalResult?.detections.cast<TonalDetectionFeature?>().firstWhere(
          (d) => d?.primaryHz == inspectHz,
          orElse: () => null,
        );
        if (matchedTone != null) {
          final lGap = matchedTone.leftGapDb;
          final rGap = matchedTone.rightGapDb;
          headerTitle = '${frequencies[idx]} Hz (Tone ${matchedTone.primaryLevelDb.toStringAsFixed(1)} dB • L: ${lGap != null ? "+${lGap.toStringAsFixed(1)}" : "---"} | R: ${rGap != null ? "+${rGap.toStringAsFixed(1)}" : "---"} dB)';
        } else {
          headerTitle = '${frequencies[idx]} Hz';
        }
        if (_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) {
          valZ = cumulZ[idx];
          valC = cumulC[idx];
          valA = cumulA[idx];
        } else {
          valZ = liveZ[idx];
          valC = liveC[idx];
          valA = liveA[idx];
        }
      }
    } else if (appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection) {
      if (tonalResult != null && tonalResult.primaryDetection != null && tonalPrimaryIndex != null && tonalPrimaryIndex >= 0 && tonalPrimaryIndex < frequencies.length) {
        final idx = tonalPrimaryIndex;
        final p = tonalResult.primaryDetection!;
        final lGap = p.leftGapDb;
        final rGap = p.rightGapDb;
        headerTitle = '${frequencies[idx]} Hz (Tone ${p.primaryLevelDb.toStringAsFixed(1)} dB • L: ${lGap != null ? "+${lGap.toStringAsFixed(1)}" : "---"} | R: ${rGap != null ? "+${rGap.toStringAsFixed(1)}" : "---"} dB)';
        if (_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) {
          valZ = cumulZ[idx];
          valC = cumulC[idx];
          valA = cumulA[idx];
        } else {
          valZ = liveZ[idx];
          valC = liveC[idx];
          valA = liveA[idx];
        }
      } else {
        headerTitle = 'Total Broadband (A / C / Z)';
        valZ = totalZ;
        valC = totalC;
        valA = totalA;
      }
    } else if (appState.bandSelectionMode == FrequencyBandSelectionMode.dominant && autoPeakIndex != null && autoPeakIndex >= 0 && autoPeakIndex < frequencies.length) {
      final idx = autoPeakIndex;
      headerTitle = '${frequencies[idx]} Hz (Dominant Peak)';
      if (_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) {
        valZ = cumulZ[idx];
        valC = cumulC[idx];
        valA = cumulA[idx];
      } else {
        valZ = liveZ[idx];
        valC = liveC[idx];
        valA = liveA[idx];
      }
    }

    final double lcMinusLa = (valC > 0 && valA > 0) ? (valC - valA) : 0.0;
    final peakColor = isDark ? HbkgColors.peakBorderDark : HbkgColors.peakBorderLight;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 6, 10, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131B2A) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasCursor ? Colors.amberAccent.withValues(alpha: 0.6) : (isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
          width: hasCursor ? 1.5 : 1.0,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: Mode Badge, Title / Frequency Tag, and Clear Cursor Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (appState.isDemo)
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEA580C).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFEA580C), width: 0.8),
                  ),
                  child: const Text(
                    'DEMO SIM',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFEA580C),
                    ),
                  ),
                ),

              // Active Mode Indicator
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _resolveModeBadgeColor(_activeMode).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: _resolveModeBadgeColor(_activeMode), width: 0.8),
                ),
                child: Text(
                  _resolveModeName(_activeMode).toUpperCase(),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: _resolveModeBadgeColor(_activeMode),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Frequency Band Tag or Total
              Expanded(
                child: Row(
                  children: [
                    if (hasCursor)
                      const Icon(Icons.touch_app, size: 14, color: Colors.amberAccent)
                    else if (appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection && tonalResult?.primaryDetection != null)
                      const Icon(Icons.music_note, size: 14, color: Colors.purpleAccent)
                    else if (appState.bandSelectionMode == FrequencyBandSelectionMode.dominant && autoPeakIndex != null)
                      Icon(Icons.auto_awesome, size: 14, color: peakColor),
                    if (hasCursor ||
                        (appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection && tonalResult?.primaryDetection != null) ||
                        (appState.bandSelectionMode == FrequencyBandSelectionMode.dominant && autoPeakIndex != null))
                      const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        headerTitle,
                        style: TextStyle(
                          fontSize: hasCursor ? 12 : 11,
                          fontWeight: FontWeight.bold,
                          color: hasCursor
                              ? Colors.amberAccent
                              : (appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection && tonalResult?.primaryDetection != null
                                  ? Colors.purpleAccent
                                  : (appState.bandSelectionMode == FrequencyBandSelectionMode.dominant && autoPeakIndex != null
                                      ? peakColor
                                      : HbkgColors.adaptiveTextPrimary(context))),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '• $metricLabel',
                      style: TextStyle(fontSize: 9.5, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                  ],
                ),
              ),

              if (hasCursor)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() => _scrubbedIndex = null);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.close, size: 12, color: Colors.grey),
                        SizedBox(width: 2),
                        Text('Reset', style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 5),

          // Band Selection Segment: Tone Detection (1st, default) | Dominant | Manual
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Band Selection:',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: HbkgColors.adaptiveTextSecondary(context),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                height: 22,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildBandModePill('Tone', appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection, () {
                      HapticFeedback.selectionClick();
                      appState.setBandSelectionMode(FrequencyBandSelectionMode.toneDetection);
                    }, isDark),
                    _buildBandModePill('Dominant', appState.bandSelectionMode == FrequencyBandSelectionMode.dominant, () {
                      HapticFeedback.selectionClick();
                      appState.setBandSelectionMode(FrequencyBandSelectionMode.dominant);
                    }, isDark),
                    _buildBandModePill('Manual', appState.bandSelectionMode == FrequencyBandSelectionMode.manual, () {
                      HapticFeedback.selectionClick();
                      setState(() => _scrubbedIndex = null);
                      appState.setBandSelectionMode(FrequencyBandSelectionMode.manual);
                    }, isDark),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Row 2: Z, C, A Numeric Readouts + LC-LA Balance
          Row(
            children: [
              // Z Level (Vivid Blue)
              if (_weightZ) ...[
                Expanded(
                  child: _buildWeightingMetricPill(
                    label: _activeMode == OctavePlotMode.liveSingle ? (_showLeq ? 'LZeq,t' : 'LZ${_timeSelectionSuffix()}') : 'LZeq',
                    value: valZ,
                    color: _resolveColor('Z'),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 4),
              ],

              // C Level (Vivid Green)
              if (_weightC) ...[
                Expanded(
                  child: _buildWeightingMetricPill(
                    label: _activeMode == OctavePlotMode.liveSingle ? (_showLeq ? 'LCeq,t' : 'LC${_timeSelectionSuffix()}') : 'LCeq',
                    value: valC,
                    color: _resolveColor('C'),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 4),
              ],

              // A Level (Vivid Red)
              if (_weightA) ...[
                Expanded(
                  child: _buildWeightingMetricPill(
                    label: _activeMode == OctavePlotMode.liveSingle ? (_showLeq ? 'LAeq,t' : 'LA${_timeSelectionSuffix()}') : 'LAeq',
                    value: valA,
                    color: _resolveColor('A'),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 4),
              ],

              // LC - LA Balance Pill
              if (_weightC && _weightA && valC > 0 && valA > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: lcMinusLa > 15
                        ? Colors.purple.withValues(alpha: 0.15)
                        : (isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: lcMinusLa > 15 ? Colors.purpleAccent : (isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                    ),
                  ),
                  child: Text(
                    'LC-LA: ${lcMinusLa >= 0 ? "+" : ""}${lcMinusLa.toStringAsFixed(1)}',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: lcMinusLa > 15 ? Colors.purpleAccent : HbkgColors.adaptiveTextPrimary(context),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeightingMetricPill({
    required String label,
    required double value,
    required Color color,
    required bool isDark,
  }) {
    final hasVal = value > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: color),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 1),
          Text(
            hasVal ? '${value.toStringAsFixed(1)} dB' : '---',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBandModePill(String label, bool isSelected, VoidCallback onTap, bool isDark) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: isSelected ? (label == 'Tone' ? Colors.purpleAccent : HbkgColors.blueSecondary) : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9.0,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF475569)),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileTonalControlBar(
    BuildContext context,
    AppState appState,
    TonalAnalysisResult tonalResult,
    bool isDark,
    Color accent,
  ) {
    final config = appState.tonalConfig;

    List<TonalProfileId> availableProfiles;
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
    final defaultSource = (appState.activeSavedMeasurement != null || _activeMode == OctavePlotMode.savedTriple)
        ? 'LZeq (Total)'
        : 'LZeq (1s)';
    final currentSource = availableSources.contains(appState.tonalSpectrumSource)
        ? appState.tonalSpectrumSource
        : defaultSource;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131B2A) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? Colors.purpleAccent.withValues(alpha: 0.3) : Colors.purple.withValues(alpha: 0.2),
          width: 1.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const Icon(Icons.graphic_eq, size: 14, color: Colors.purpleAccent),
                const SizedBox(width: 6),
                // Method Popup
                PopupMenuButton<TonalMethodId>(
                  tooltip: 'Select Tonal Detection Standard Method',
                  initialValue: config.methodId,
                  onSelected: (m) => appState.setTonalMethod(m),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.4), width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          config.methodId.shortName,
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.purpleAccent),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.arrow_drop_down, size: 14, color: Colors.purpleAccent),
                      ],
                    ),
                  ),
                  itemBuilder: (ctx) => [
                    for (final method in TonalMethodId.values)
                      PopupMenuItem(
                        value: method,
                        child: Text(
                          '${method.shortName} — ${method.displayName}',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 6),
                // Profile Popup (All methods)
                PopupMenuButton<TonalProfileId>(
                  tooltip: 'Select Profile / Rules Mode',
                  initialValue: availableProfiles.contains(config.profileId) ? config.profileId : availableProfiles.first,
                  onSelected: (p) => appState.setTonalProfile(p),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1), width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          config.profileLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: HbkgColors.adaptiveTextPrimary(context),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(Icons.arrow_drop_down, size: 14, color: HbkgColors.adaptiveTextSecondary(context)),
                      ],
                    ),
                  ),
                  itemBuilder: (ctx) => [
                    for (final profile in availableProfiles)
                      PopupMenuItem(
                        value: profile,
                        child: Text(profile.displayName, style: const TextStyle(fontSize: 11)),
                      ),
                  ],
                ),
                const SizedBox(width: 6),
                // Custom Rules Dialog Trigger
                IconButton(
                  icon: const Icon(Icons.tune, size: 15, color: Colors.purpleAccent),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  tooltip: 'Configure Tonal Rules & Thresholds',
                  onPressed: () => OctaveAnalysisReportWidget.showTonalCustomRulesDialog(context, appState),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          // Option buttons for Tone Detection Spectrum Source
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Text(
                  'Source:',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: HbkgColors.adaptiveTextSecondary(context),
                  ),
                ),
                const SizedBox(width: 5),
                for (final src in availableSources) ...[
                  Builder(
                    builder: (context) {
                      final isSelected = currentSource == src;
                      return Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: InkWell(
                          onTap: () => appState.setTonalSpectrumSource(src),
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 2),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? (isDark ? const Color(0xFF7C3AED) : const Color(0xFF6D28D9))
                                  : (isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.05)),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: isSelected
                                    ? Colors.purpleAccent
                                    : (isDark ? Colors.white12 : Colors.black12),
                                width: isSelected ? 1.0 : 0.6,
                              ),
                            ),
                            child: Text(
                              src,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : HbkgColors.adaptiveTextPrimary(context),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 4),
          // Row 2: Detected Tones Detailed Cards or Status Banner
          if (tonalResult.hasDetections)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (int i = 0; i < tonalResult.detections.length; i++) ...[
                    Builder(
                      builder: (context) {
                        final det = tonalResult.detections[i];
                        final isPrimary = tonalResult.primaryDetection == det || appState.pinnedTonalBandHz == det.primaryHz;
                        final lGap = det.leftGapDb;
                        final rGap = det.rightGapDb;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              appState.setPinnedTonalBandHz(det.primaryHz);
                              final idx = _resolveFrequencies(appState).indexWhere((f) => (TonalFrequencies.parseLabelToHz(f) ?? -1.0) == det.primaryHz);
                              if (idx != -1) {
                                setState(() => _scrubbedIndex = idx);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: isPrimary ? Colors.purpleAccent.withValues(alpha: 0.22) : (isDark ? Colors.white10 : const Color(0xFFF1F5F9)),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: isPrimary ? Colors.purpleAccent : (isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                                  width: isPrimary ? 1.4 : 0.8,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.music_note, size: 10, color: isPrimary ? Colors.purpleAccent : Colors.purple),
                                      const SizedBox(width: 3),
                                      Text(
                                        'Tone ${i + 1}: ${TonalFrequencies.formatHz(det.primaryHz)}',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                          color: isPrimary ? Colors.purpleAccent : (isDark ? Colors.white : const Color(0xFF0F172A)),
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: isDark ? Colors.black38 : Colors.white70,
                                          borderRadius: BorderRadius.circular(3),
                                        ),
                                        child: Text(
                                          '${det.primaryLevelDb.toStringAsFixed(1)} dB',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 1.5),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'L: ${lGap != null ? "+${lGap.toStringAsFixed(1)}" : "---"} dB',
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? Colors.white70 : const Color(0xFF334155),
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Text('|', style: TextStyle(fontSize: 8, color: isDark ? Colors.white24 : Colors.black26)),
                                      const SizedBox(width: 3),
                                      Text(
                                        'R: ${rGap != null ? "+${rGap.toStringAsFixed(1)}" : "---"} dB',
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? Colors.white70 : const Color(0xFF334155),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.info_outline, size: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                    const SizedBox(width: 4),
                    Text(
                      'No tones detected (${config.methodId.shortName})',
                      style: TextStyle(fontSize: 9, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. MAIN 1/3-OCTAVE SPECTRUM CARD WITH TOUCH SCRUBBER
  // ===========================================================================

  Widget _buildSpectrumCard({
    required BuildContext context,
    required List<String> frequencies,
    required List<double> liveZ,
    required List<double> liveC,
    required List<double> liveA,
    required List<double> cumulZ,
    required List<double> cumulC,
    required List<double> cumulA,
    required List<double> pL10,
    required List<double> pL50,
    required List<double> pL90,
    required double totalZ,
    required double totalC,
    required double totalA,
    required double capTotalZ,
    required double capTotalC,
    required double capTotalA,
    int? autoPeakIndex,
    TonalAnalysisResult? tonalResult,
    int? tonalPrimaryIndex,
    Set<int>? detectedToneIndices,
    required bool isDark,
    required Color accent,
    required bool isLandscape,
  }) {
    final appState = context.read<AppState>();
    if (_activeMode == OctavePlotMode.savedTriple &&
        _loadedSavedMeasurement == null &&
        appState.activeSavedMeasurement == null) {
      return _buildEmptySavedCard(context, appState, isDark);
    }
    if (_activeMode == OctavePlotMode.measuringDual &&
        !appState.slmState.isMeasuring &&
        !appState.slmState.isPaused &&
        !(widget.customData?.hasLaeqMeas ?? appState.latestData.hasLaeqMeas)) {
      return _buildEmptyMeasuringCard(context, appState, isDark);
    }

    final double minDb = _extendRange ? -40.0 : 10.0;
    final double maxDb = _extendRange ? 140.0 : 90.0;
    final double rangeDb = maxDb - minDb;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Chart Body: Y-Axis Grid + Bars + Scrubber
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final totalWidth = constraints.maxWidth;
                  final chartHeight = constraints.maxHeight - 22; // Reserve for X-axis labels
                  const double yAxisWidth = 28.0;
                  final double totalColWidth = _barStyle == OctaveBarStyle.grouped ? 52.0 : 40.0;
                  final double spectrumWidth = totalWidth - yAxisWidth - totalColWidth - 8.0;
                  final int bandCount = frequencies.length;
                  final double bandWidth = spectrumWidth / bandCount;

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragDown: (details) => _handleScrubGesture(details.localPosition.dx, yAxisWidth, bandWidth, bandCount),
                    onHorizontalDragUpdate: (details) => _handleScrubGesture(details.localPosition.dx, yAxisWidth, bandWidth, bandCount),
                    onTapDown: (details) => _handleScrubGesture(details.localPosition.dx, yAxisWidth, bandWidth, bandCount),
                    child: Stack(
                      children: [
                        // Layer 1: Background Grid Lines (10-90 dB or -40 to 140 dB)
                        Positioned.fill(
                          bottom: 22,
                          child: _buildGridLines(minDb, maxDb, isDark),
                        ),

                        // Layer 2: Y-Axis dB Labels on Left
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 22,
                          width: yAxisWidth,
                          child: _buildYAxisLabels(minDb, maxDb, isDark),
                        ),

                        // Layer 3: 1/3-Octave Frequency Bars
                        Positioned(
                          left: yAxisWidth,
                          top: 0,
                          width: spectrumWidth,
                          height: chartHeight,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: List.generate(bandCount, (idx) {
                              final isMeasuring = _activeMode == OctavePlotMode.measuringDual;
                              final double valZ = (isMeasuring || _activeMode == OctavePlotMode.savedTriple) ? cumulZ[idx] : liveZ[idx];
                              final double valC = (isMeasuring || _activeMode == OctavePlotMode.savedTriple) ? cumulC[idx] : liveC[idx];
                              final double valA = (isMeasuring || _activeMode == OctavePlotMode.savedTriple) ? cumulA[idx] : liveA[idx];

                              final isHovered = _scrubbedIndex == idx;

                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: bandWidth > 14 ? 1.5 : 0.6),
                                  child: _buildContextAwareBar(
                                    freq: frequencies[idx],
                                    valZ: _weightZ ? valZ : 0.0,
                                    valC: _weightC ? valC : 0.0,
                                    valA: _weightA ? valA : 0.0,
                                    capZ: _weightZ ? liveZ[idx] : 0.0,
                                    capC: _weightC ? liveC[idx] : 0.0,
                                    capA: _weightA ? liveA[idx] : 0.0,
                                    valL10: _showL10 ? pL10[idx] : 0.0,
                                    valL50: _showL50 ? pL50[idx] : 0.0,
                                    valL90: _showL90 ? pL90[idx] : 0.0,
                                    minDb: minDb,
                                    rangeDb: rangeDb,
                                    isHovered: isHovered,
                                    isHighestPeak: appState.bandSelectionMode == FrequencyBandSelectionMode.dominant && autoPeakIndex == idx,
                                    isToneDetected: appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection && (detectedToneIndices?.contains(idx) ?? false),
                                    isDark: isDark,
                                    showCaps: isMeasuring,
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),

                        // Layer 4: Vertical Cursor Scrubber Highlight Line
                        if (_scrubbedIndex != null && _scrubbedIndex! >= 0 && _scrubbedIndex! < bandCount)
                          Positioned(
                            left: yAxisWidth + (_scrubbedIndex! * bandWidth),
                            top: 0,
                            bottom: 22,
                            width: max(bandWidth, 2.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.amberAccent.withValues(alpha: 0.22),
                                border: Border.all(color: Colors.amberAccent, width: 1.2),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        if (appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection &&
                            tonalPrimaryIndex != null &&
                            tonalPrimaryIndex >= 0 &&
                            tonalPrimaryIndex < bandCount &&
                            tonalPrimaryIndex != _scrubbedIndex)
                          Positioned(
                            left: yAxisWidth + (tonalPrimaryIndex * bandWidth),
                            top: 0,
                            bottom: 22,
                            width: max(bandWidth, 2.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.purpleAccent.withValues(alpha: 0.18),
                                border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.8), width: 1.2),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),

                        // Layer 5: Vertical Divider before Total
                        Positioned(
                          left: yAxisWidth + spectrumWidth + 3,
                          top: 0,
                          bottom: 22,
                          width: 1.5,
                          child: Container(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                        ),

                        // Layer 6: Total Broadband Column on Right
                        Positioned(
                          right: 0,
                          top: 0,
                          width: totalColWidth,
                          height: chartHeight,
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _scrubbedIndex = _scrubbedIndex == -1 ? null : -1);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: _buildTotalBroadbandColumn(
                                totalZ: _weightZ ? totalZ : 0.0,
                                totalC: _weightC ? totalC : 0.0,
                                totalA: _weightA ? totalA : 0.0,
                                capTotalZ: _weightZ ? capTotalZ : 0.0,
                                capTotalC: _weightC ? capTotalC : 0.0,
                                capTotalA: _weightA ? capTotalA : 0.0,
                                minDb: minDb,
                                rangeDb: rangeDb,
                                isHovered: _scrubbedIndex != null && _scrubbedIndex! < 0,
                                isDark: isDark,
                                showCaps: _activeMode == OctavePlotMode.measuringDual,
                              ),
                            ),
                          ),
                        ),

                        // Layer 7: X-Axis Frequency Labels
                        Positioned(
                          left: yAxisWidth,
                          right: totalColWidth + 6,
                          bottom: 0,
                          height: 20,
                          child: _buildXAxisLabels(frequencies, bandCount, isLandscape, isDark),
                        ),

                        // Total Label
                        Positioned(
                          right: 0,
                          bottom: 0,
                          width: totalColWidth,
                          height: 20,
                          child: Center(
                            child: Text(
                              'Total',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                color: _scrubbedIndex != null && _scrubbedIndex! < 0
                                    ? Colors.amberAccent
                                    : HbkgColors.adaptiveTextSecondary(context),
                              ),
                            ),
                          ),
                        ),

                        // Layer 8: Floating Cursor & Tonal Details Box (Portrait / Embedded)
                        if (!isLandscape) ...[
                          Builder(
                            builder: (context) {
                              final int? manualIdx = _scrubbedIndex;
                              final bool isToneMode = appState.bandSelectionMode == FrequencyBandSelectionMode.toneDetection;
                              final bool isDominantMode = appState.bandSelectionMode == FrequencyBandSelectionMode.dominant;
                              final int? autoIdx = isToneMode
                                  ? tonalPrimaryIndex
                                  : (isDominantMode ? autoPeakIndex : null);

                              if (manualIdx == null && autoIdx == null && !isToneMode) return const SizedBox.shrink();

                              final bool hasDistinctManualSelection =
                                  manualIdx != null && (isToneMode || (autoIdx != null && manualIdx != autoIdx));

                              // Dodging Logic:
                              // Priority 1: Dodge manual selection cursor first
                              // Priority 2: Dodge auto tone/peak second (when manual cursor is absent)
                              // Both if possible (when both are on the same half, both are dodged simultaneously!)
                              final bool flipToLeft;
                              if (manualIdx != null) {
                                if (manualIdx < 0) {
                                  // Broadband total column is on the far right, so flip to left
                                  flipToLeft = true;
                                } else {
                                  flipToLeft = manualIdx > (bandCount * 0.5);
                                }
                              } else if (autoIdx != null) {
                                flipToLeft = autoIdx > (bandCount * 0.5);
                              } else {
                                flipToLeft = false;
                              }

                              final isMeasuring = _activeMode == OctavePlotMode.measuringDual;
                              final isCumulative = isMeasuring || _activeMode == OctavePlotMode.savedTriple;
                              final String metricSuffix = _activeMode == OctavePlotMode.liveSingle
                                  ? (_showLeq ? 'eq,t' : _timeSelectionSuffix())
                                  : 'eq';

                              final double maxCardWidth = hasDistinctManualSelection
                                  ? ((spectrumWidth - 4.0) / 2).clamp(95.0, 140.0)
                                  : 165.0;

                              Widget? manualCard;
                              if (manualIdx != null) {
                                final bool isTotal = manualIdx < 0;
                                final String title = isTotal
                                    ? (manualIdx == -1
                                        ? 'Total A-Weighted'
                                        : (manualIdx == -2
                                            ? 'Total C-Weighted'
                                            : (manualIdx == -3 ? 'Total Z-Weighted' : 'Total Broadband')))
                                    : 'Cursor: ${frequencies[manualIdx]} Hz';
                                final double vZ = isTotal ? totalZ : (isCumulative ? cumulZ[manualIdx] : liveZ[manualIdx]);
                                final double vC = isTotal ? totalC : (isCumulative ? cumulC[manualIdx] : liveC[manualIdx]);
                                final double vA = isTotal ? totalA : (isCumulative ? cumulA[manualIdx] : liveA[manualIdx]);

                                manualCard = _buildMobileFloatingInfoCard(
                                  context: context,
                                  title: title,
                                  accentColor: const Color(0xFFF59E0B),
                                  isDark: isDark,
                                  maxWidth: maxCardWidth,
                                  valZ: vZ,
                                  valC: vC,
                                  valA: vA,
                                  metricSuffix: metricSuffix,
                                  isBroadband: isTotal,
                                  showClose: true,
                                  onClose: () {
                                    HapticFeedback.lightImpact();
                                    setState(() => _scrubbedIndex = null);
                                  },
                                );
                              }

                              Widget? autoCard;
                              if (autoIdx != null && autoIdx >= 0 && autoIdx < bandCount) {
                                final inspectHz = TonalFrequencies.parseLabelToHz(frequencies[autoIdx]);
                                final matchedTone = tonalResult?.detections.cast<TonalDetectionFeature?>().firstWhere(
                                  (d) => d?.primaryHz == inspectHz,
                                  orElse: () => null,
                                );
                                final String title = isToneMode
                                    ? 'Tone: ${frequencies[autoIdx]} Hz'
                                    : 'Peak: ${frequencies[autoIdx]} Hz';
                                final Color accentColor = isToneMode ? Colors.purpleAccent : const Color(0xFF38BDF8);
                                final double vZ = isCumulative ? cumulZ[autoIdx] : liveZ[autoIdx];
                                final double vC = isCumulative ? cumulC[autoIdx] : liveC[autoIdx];
                                final double vA = isCumulative ? cumulA[autoIdx] : liveA[autoIdx];

                                final bool canClose = manualIdx != null && manualIdx == autoIdx;

                                autoCard = _buildMobileFloatingInfoCard(
                                  context: context,
                                  title: title,
                                  accentColor: accentColor,
                                  isDark: isDark,
                                  maxWidth: maxCardWidth,
                                  valZ: vZ,
                                  valC: vC,
                                  valA: vA,
                                  metricSuffix: metricSuffix,
                                  isBroadband: false,
                                  isTone: isToneMode,
                                  isAutoPeak: isDominantMode,
                                  matchedTone: matchedTone,
                                  showClose: canClose,
                                  onClose: canClose
                                      ? () {
                                          HapticFeedback.lightImpact();
                                          setState(() => _scrubbedIndex = null);
                                        }
                                      : null,
                                );
                              } else if (isToneMode) {
                                autoCard = _buildMobileFloatingInfoCard(
                                  context: context,
                                  title: 'Tone Detection',
                                  statusSubtitle: 'No tone detected',
                                  accentColor: Colors.purpleAccent,
                                  isDark: isDark,
                                  maxWidth: maxCardWidth,
                                  valZ: totalZ,
                                  valC: totalC,
                                  valA: totalA,
                                  metricSuffix: metricSuffix,
                                  isBroadband: true,
                                  isTone: true,
                                  showClose: false,
                                );
                              }

                              Widget content;
                              if (hasDistinctManualSelection) {
                                if (appState.frequencyTonalCardLayout == FrequencyTonalCardLayout.twoRow) {
                                  content = Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      ?manualCard,
                                      const SizedBox(height: 3.0),
                                      ?autoCard,
                                    ],
                                  );
                                } else {
                                  content = Row(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      ?manualCard,
                                      const SizedBox(width: 4.0),
                                      ?autoCard,
                                    ],
                                  );
                                }
                              } else {
                                content = manualCard ?? autoCard ?? const SizedBox.shrink();
                              }

                              return Positioned(
                                top: 6.0,
                                left: flipToLeft ? (yAxisWidth + 4.0) : null,
                                right: flipToLeft ? null : (totalColWidth + 6.0),
                                child: IgnorePointer(
                                  ignoring: false,
                                  child: content,
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileFloatingInfoCard({
    required BuildContext context,
    required String title,
    required Color accentColor,
    required bool isDark,
    required double maxWidth,
    required double valZ,
    required double valC,
    required double valA,
    required String metricSuffix,
    bool isBroadband = false,
    String? statusSubtitle,
    bool isTone = false,
    bool isAutoPeak = false,
    TonalDetectionFeature? matchedTone,
    bool showClose = false,
    VoidCallback? onClose,
  }) {
    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4.5),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xF2111827) : const Color(0xF8FFFFFF),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.9),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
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
                width: 5.5,
                height: 5.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 3.5),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 9.0,
                    fontWeight: FontWeight.bold,
                    color: isTone
                        ? Colors.purpleAccent
                        : (isAutoPeak ? const Color(0xFF38BDF8) : HbkgColors.adaptiveTextPrimary(context)),
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              if (showClose && onClose != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onClose,
                  child: const Padding(
                    padding: EdgeInsets.only(left: 2),
                    child: Icon(Icons.close, size: 11, color: Colors.grey),
                  ),
                ),
            ],
          ),
          if (statusSubtitle != null) ...[
            Padding(
              padding: const EdgeInsets.only(top: 1.0, bottom: 1.0),
              child: Text(
                statusSubtitle,
                style: TextStyle(
                  fontSize: 7.5,
                  fontStyle: FontStyle.italic,
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          // Indicator Badge distinguishing Total Broadband vs 1/3-Octave Single Band
          Container(
            margin: const EdgeInsets.only(top: 1.5, bottom: 2.5),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              isBroadband ? 'TOTAL BROADBAND' : '1/3-OCTAVE BAND',
              style: TextStyle(
                fontSize: 7.5,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3,
                color: isDark ? Colors.white70 : const Color(0xFF475569),
              ),
            ),
          ),
          const SizedBox(height: 1),
          if (_weightZ)
            _buildMobileCursorMetricRow('${isBroadband ? "Total " : "Band "}LZ$metricSuffix', valZ, _resolveColor('Z'), isDark),
          if (_weightC)
            _buildMobileCursorMetricRow(
              '${isBroadband ? "Total " : "Band "}LC$metricSuffix',
              valC,
              _resolveColor('C'),
              isDark,
              statusText: (valC <= 0 && _activeMode == OctavePlotMode.savedTriple) ? '--- (Disabled)' : null,
            ),
          if (_weightA)
            _buildMobileCursorMetricRow('${isBroadband ? "Total " : "Band "}LA$metricSuffix', valA, _resolveColor('A'), isDark),
          if (isTone && matchedTone != null) ...[
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: Colors.purpleAccent, width: 0.6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Tone: ${matchedTone.primaryLevelDb.toStringAsFixed(1)} dB',
                    style: const TextStyle(
                      fontSize: 8.0,
                      fontWeight: FontWeight.bold,
                      color: Colors.purpleAccent,
                    ),
                  ),
                  Text(
                    'L: ${matchedTone.leftGapDb != null ? "+${matchedTone.leftGapDb!.toStringAsFixed(1)}" : "---"} | R: ${matchedTone.rightGapDb != null ? "+${matchedTone.rightGapDb!.toStringAsFixed(1)}" : "---"} dB',
                    style: TextStyle(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : const Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMobileCursorMetricRow(String label, double val, Color color, bool isDark, {String? statusText}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 0.5),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 4.5,
              height: 4.5,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            ),
            const SizedBox(width: 3),
            Text(
              '$label: ',
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            Text(
              statusText ?? (val > 0 ? '${val.toStringAsFixed(1)} dB' : '--- dB'),
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleScrubGesture(double localX, double yAxisWidth, double bandWidth, int totalBands) {
    if (bandWidth <= 0) return;
    final relativeX = localX - yAxisWidth;
    if (relativeX < 0) return;

    final index = (relativeX / bandWidth).floor();
    if (index >= 0 && index < totalBands) {
      if (_scrubbedIndex != index) {
        HapticFeedback.selectionClick();
        setState(() => _scrubbedIndex = index);
      }
    } else if (relativeX >= totalBands * bandWidth) {
      // Scrubbed into total column
      if (_scrubbedIndex != -1) {
        HapticFeedback.selectionClick();
        setState(() => _scrubbedIndex = -1);
      }
    }
  }

  // ===========================================================================
  // BAR DRAWING ENGINE (OVERLAPPING VS GROUPED + INVERSION HANDLING + CAPS)
  // ===========================================================================

  Widget _buildContextAwareBar({
    required String freq,
    required double valZ,
    required double valC,
    required double valA,
    required double capZ,
    required double capC,
    required double capA,
    required double valL10,
    required double valL50,
    required double valL90,
    required double minDb,
    required double rangeDb,
    required bool isHovered,
    bool isHighestPeak = false,
    bool isToneDetected = false,
    required bool isDark,
    bool showCaps = false,
  }) {
    final List<(double val, Color col, String label)> activeBars = [];
    if (_weightZ && valZ > minDb) activeBars.add((valZ, _resolveColor('Z'), 'Z'));
    if (_weightC && valC > minDb) activeBars.add((valC, _resolveColor('C'), 'C'));
    if (_weightA && valA > minDb) activeBars.add((valA, _resolveColor('A'), 'A'));

    if (_showL10 && valL10 > minDb) activeBars.add((valL10, Colors.purpleAccent, 'L10'));
    if (_showL50 && valL50 > minDb) activeBars.add((valL50, Colors.tealAccent, 'L50'));
    if (_showL90 && valL90 > minDb) activeBars.add((valL90, Colors.amberAccent, 'L90'));

    final List<(double val, Color col, String label)> activeCaps = [];
    if (showCaps) {
      if (_weightZ && capZ > minDb) activeCaps.add((capZ, _resolveCapColor('Z', isDark), 'Z_cap'));
      if (_weightC && capC > minDb) activeCaps.add((capC, _resolveCapColor('C', isDark), 'C_cap'));
      if (_weightA && capA > minDb) activeCaps.add((capA, _resolveCapColor('A', isDark), 'A_cap'));
    }

    if (activeBars.isEmpty && activeCaps.isEmpty) {
      return const SizedBox();
    }

    Widget barsWidget;

    if (_barStyle == OctaveBarStyle.overlapping) {
      // Overlapping order: Z behind (1), C middle (2), A on top (3)
      int orderPriority(String lbl) {
        if (lbl == 'Z') return 1;
        if (lbl == 'L10') return 2;
        if (lbl == 'C') return 3;
        if (lbl == 'L50') return 4;
        if (lbl == 'L90') return 5;
        if (lbl == 'A') return 6;
        return 7;
      }

      final sorted = List.of(activeBars)..sort((a, b) => orderPriority(a.$3).compareTo(orderPriority(b.$3)));
      final layers = <Widget>[];

      // Acoustic inversion: A-weighting higher than an active/selected Z or C bar hiding behind it
      final appState = context.read<AppState>();
      final hasHiddenWeighting = _weightA && (_weightZ || _weightC);
      final isInverted = appState.showInversionBorder &&
          hasHiddenWeighting &&
          valA > 0 &&
          ((_weightZ && valZ > 0 && valA > valZ) || (_weightC && valC > 0 && valA > valC));

      for (final bar in sorted) {
        final fraction = ((bar.$1 - minDb) / rangeDb).clamp(0.01, 1.0);
        final isFrontLayer = bar.$3 == 'A';

        layers.add(
          FractionallySizedBox(
            heightFactor: fraction,
            widthFactor: 1.0,
            alignment: Alignment.bottomCenter,
            child: Container(
              decoration: BoxDecoration(
                color: bar.$2,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                border: Border.all(
                  color: (isFrontLayer && isInverted)
                      ? Colors.yellowAccent // Contrasting highlight for inverted peak
                      : (isHovered ? Colors.white : Colors.black26),
                  width: (isFrontLayer && isInverted) ? 1.0 : (isHovered ? 1.0 : 0.5),
                ),
              ),
            ),
          ),
        );
      }

      barsWidget = Stack(
        alignment: Alignment.bottomCenter,
        children: layers,
      );
    } else {
      // Grouped bars: Side-by-side
      barsWidget = Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: activeBars.map((bar) {
          final fraction = ((bar.$1 - minDb) / rangeDb).clamp(0.01, 1.0);
          return Expanded(
            child: FractionallySizedBox(
              heightFactor: fraction,
              alignment: Alignment.bottomCenter,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 0.5),
                decoration: BoxDecoration(
                  color: bar.$2,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                  border: isHovered ? Border.all(color: Colors.white, width: 1.0) : null,
                ),
              ),
            ),
          );
        }).toList(),
      );
    }

    if (isToneDetected) {
      final toneBorderColor = isDark ? Colors.white : Colors.black;
      barsWidget = Container(
        decoration: BoxDecoration(
          border: Border.all(color: toneBorderColor, width: 3.0),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
        ),
        child: barsWidget,
      );
    } else if (isHighestPeak) {
      final peakColor = isDark ? HbkgColors.peakBorderDark : HbkgColors.peakBorderLight;
      barsWidget = Container(
        decoration: BoxDecoration(
          border: Border.all(color: peakColor, width: 2.0),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
        ),
        child: barsWidget,
      );
    }

    if (activeCaps.isNotEmpty) {
      final capWidgets = <Widget>[];
      for (final cap in activeCaps) {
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
      return Stack(
        alignment: Alignment.bottomCenter,
        children: [
          barsWidget,
          ...capWidgets,
        ],
      );
    }

    return barsWidget;
  }

  Widget _buildTotalBroadbandColumn({
    required double totalZ,
    required double totalC,
    required double totalA,
    required double capTotalZ,
    required double capTotalC,
    required double capTotalA,
    required double minDb,
    required double rangeDb,
    required bool isHovered,
    required bool isDark,
    bool showCaps = false,
  }) {
    final List<(double val, Color col, String lbl)> items = [];
    if (_weightZ && totalZ > minDb) items.add((totalZ, _resolveColor('Z'), 'Z'));
    if (_weightC && totalC > minDb) items.add((totalC, _resolveColor('C'), 'C'));
    if (_weightA && totalA > minDb) items.add((totalA, _resolveColor('A'), 'A'));

    final List<(double val, Color col, String lbl)> caps = [];
    if (showCaps) {
      if (_weightZ && capTotalZ > minDb) caps.add((capTotalZ, _resolveCapColor('Z', isDark), 'Z_cap'));
      if (_weightC && capTotalC > minDb) caps.add((capTotalC, _resolveCapColor('C', isDark), 'C_cap'));
      if (_weightA && capTotalA > minDb) caps.add((capTotalA, _resolveCapColor('A', isDark), 'A_cap'));
    }

    if (items.isEmpty && caps.isEmpty) return const SizedBox();

    Widget barsWidget;

    if (_barStyle == OctaveBarStyle.grouped) {
      // Grouped style: separate columns for A, C, Z totals within the identical Total width, no gap between them
      int groupedOrder(String lbl) {
        if (lbl == 'Z') return 1;
        if (lbl == 'C') return 2;
        return 3;
      }
      final groupedItems = List.of(items)..sort((a, b) => groupedOrder(a.$3).compareTo(groupedOrder(b.$3)));

      barsWidget = Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: groupedItems.map((item) {
          final fraction = ((item.$1 - minDb) / rangeDb).clamp(0.01, 1.0);
          return Expanded(
            child: FractionallySizedBox(
              heightFactor: fraction,
              alignment: Alignment.bottomCenter,
              child: Container(
                decoration: BoxDecoration(
                  color: item.$2,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                  border: Border.all(
                    color: isHovered ? Colors.amberAccent : Colors.black26,
                    width: isHovered ? 1.0 : 0.5,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      );
    } else {
      // Overlapping broadband total (default: Z behind, C middle, A on top)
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
          totalA > 0 &&
          ((_weightZ && totalZ > 0 && totalA > totalZ) || (_weightC && totalC > 0 && totalA > totalC));

      barsWidget = Stack(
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
    }

    if (caps.isNotEmpty) {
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
      return Stack(
        alignment: Alignment.bottomCenter,
        children: [
          barsWidget,
          ...capWidgets,
        ],
      );
    }

    return barsWidget;
  }

  // ===========================================================================
  // GRID LINES & AXIS LABELS
  // ===========================================================================

  Widget _buildGridLines(double minDb, double maxDb, bool isDark) {
    final steps = _extendRange ? [140, 120, 100, 80, 60, 40, 20, 0, -20, -40] : [90, 80, 70, 60, 50, 40, 30, 20, 10];
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: steps.map((_) {
        return Container(
          height: 1,
          color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
        );
      }).toList(),
    );
  }

  Widget _buildYAxisLabels(double minDb, double maxDb, bool isDark) {
    final steps = _extendRange ? [140, 120, 100, 80, 60, 40, 20, 0, -20, -40] : [90, 80, 70, 60, 50, 40, 30, 20, 10];
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: steps.map((db) {
        return Text(
          '$db',
          style: TextStyle(
            fontSize: 9,
            color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
            fontWeight: FontWeight.w500,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildXAxisLabels(List<String> frequencies, int count, bool isLandscape, bool isDark) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          children: List.generate(count, (idx) {
            final freq = frequencies[idx];
            bool shouldShow = false;
            if (isLandscape) {
              shouldShow = idx % 2 == 0 || idx == count - 1;
            } else {
              shouldShow = freq == '12.5' || freq == '63' || freq == '250' || freq == '1k' || freq == '4k' || freq == '16k';
            }

            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _scrubbedIndex = idx);
                },
                child: shouldShow
                    ? Center(
                        child: Text(
                          freq,
                          style: TextStyle(
                            fontSize: isLandscape ? 8.5 : 7.5,
                            fontWeight: _scrubbedIndex == idx ? FontWeight.bold : FontWeight.w600,
                            color: _scrubbedIndex == idx
                                ? Colors.amberAccent
                                : (isDark ? Colors.white54 : const Color(0xFF64748B)),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.visible,
                        ),
                      )
                    : const SizedBox(),
              ),
            );
          }),
        );
      },
    );
  }

  // ===========================================================================
  // 3. COMPACT MOBILE CONTROL PANEL & RIBBON
  // ===========================================================================

  Widget _buildMobileControlRibbon(
    BuildContext context,
    AppState appState,
    bool isDark,
    Color accent,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131B2A) : Colors.white,
        border: Border(
          top: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: Mode Segmented Switch + Data Table Quick Button + Settings Gear
          Row(
            children: [
              // Mode Selector: Live | Measuring | Saved
              Expanded(
                child: Container(
                  height: 32,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      _buildModeSegment(OctavePlotMode.liveSingle, 'Live', isDark, appState),
                      _buildModeSegment(OctavePlotMode.measuringDual, 'Measuring', isDark, appState),
                      _buildModeSegment(OctavePlotMode.savedTriple, 'Saved', isDark, appState),
                    ],
                  ),
                ),
              ),

              if (_activeMode == OctavePlotMode.measuringDual) ...[
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  icon: const Icon(Icons.folder_open, size: 18),
                  tooltip: 'Open Saved Measurement',
                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  padding: EdgeInsets.zero,
                  onPressed: () => _showSavedPickerOptions(context, appState),
                ),
              ],

              const SizedBox(width: 8),

              // Tabular Data Sheet Quick Button
              IconButton.filledTonal(
                icon: const Icon(Icons.table_chart_outlined, size: 18),
                tooltip: '1/3-Octave Data Table',
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
                onPressed: () => _openTabularDataSheet(context, appState, _resolveFrequencies(appState)),
              ),

              const SizedBox(width: 6),

              // Settings Gear Button
              IconButton.filledTonal(
                icon: const Icon(Icons.tune, size: 18),
                tooltip: 'Frequency & Plot Settings',
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
                onPressed: () => _openFrequencySettingsSheet(context, appState),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Row 2: Weighting Chips (Z, C, A) + Mini Transport (Lock, Stop, Start/Pause) + Metric Switch (Leq vs L)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Weighting Chips: Z (default), C, A
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildWeightingCheckboxChip('Z', _weightZ, (v) => setState(() => _weightZ = v), _resolveColor('Z')),
                    const SizedBox(width: 4),
                    _buildWeightingCheckboxChip('C', _weightC, (v) => setState(() => _weightC = v), _resolveColor('C')),
                    const SizedBox(width: 4),
                    _buildWeightingCheckboxChip('A', _weightA, (v) => setState(() => _weightA = v), _resolveColor('A')),
                  ],
                ),
                const SizedBox(width: 6),

                // Center: Small Buttons to Lock/Unlock (Arm), Stop, Start/Pause
                _buildMiniTransportButtons(context, appState),
                const SizedBox(width: 6),

                // Metric Switch: Leq vs L
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 28,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildMetricToggleChip('Leq', _showLeq, () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _showLeq = true;
                              _showL = false;
                            });
                          }),
                          _buildMetricToggleChip('L', _showL, () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _showL = true;
                              _showLeq = false;
                            });
                          }),
                        ],
                      ),
                    ),

                    // Time Selection (Fast / Slow / Impulse)
                    if (_showL) ...[
                      const SizedBox(width: 4),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<OctaveTimeSelection>(
                          value: _timeSelection,
                          isDense: true,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                          items: const [
                            DropdownMenuItem(value: OctaveTimeSelection.fast, child: Text('F')),
                            DropdownMenuItem(value: OctaveTimeSelection.slow, child: Text('S')),
                            DropdownMenuItem(value: OctaveTimeSelection.impulse, child: Text('I')),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _timeSelection = val);
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          // Bottom Section: Location & SLM Hardware GNSS with Precision
          _buildMobileGpsBar(context, appState, isDark),
        ],
      ),
    );
  }

  bool _showMobileGpsDetails = false;

  Widget _buildMobileGpsBar(BuildContext context, AppState appState, bool isDark) {
    final about = appState.slmAboutData ?? SlmAboutData.empty;
    final gpsState = appState.gpsIntegrationState;
    final hasFix = gpsState.hasValidCoordinates;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _showMobileGpsDetails = !_showMobileGpsDetails),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
            ),
            child: Row(
              children: [
                Icon(
                  hasFix ? Icons.gps_fixed : Icons.gps_not_fixed,
                  size: 13,
                  color: hasFix ? Colors.green[400] : Colors.amber,
                ),
                const SizedBox(width: 5),
                Text(
                  hasFix
                      ? '${about.formattedLatitude}, ${about.formattedLongitude}'
                      : 'GNSS: Awaiting Fix',
                  style: TextStyle(
                    fontSize: 10,
                    fontFamily: hasFix ? 'monospace' : null,
                    fontWeight: FontWeight.bold,
                    color: hasFix ? (isDark ? Colors.green[300] : Colors.green[800]) : Colors.amber,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: (hasFix ? Colors.green : Colors.amber).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    about.formattedPrecision,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: hasFix ? Colors.green[400] : Colors.amber,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  _showMobileGpsDetails ? 'Hide' : 'Details',
                  style: TextStyle(fontSize: 9.5, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                ),
                Icon(
                  _showMobileGpsDetails ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                  size: 14,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ),
        if (_showMobileGpsDetails) ...[
          const SizedBox(height: 6),
          const SlmHardwareGpsCard(
            isCompact: true,
            showAllAboutData: false,
            title: 'FREQUENCY LOCATION & GPS',
          ),
        ],
      ],
    );
  }

  Widget _buildMiniTransportButtons(BuildContext context, AppState appState) {
    final isArmed = appState.isKeypadArmed;
    final isMeasuring = appState.slmState.isMeasuring || appState.slmState == SlmMeasurementState.running;
    final isPaused = appState.slmState.isPaused;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Lock / Arm
          InkWell(
            onTap: () {
              if (appState.isKeypadArmed) {
                appState.disarmKeypad();
                StorageService.showNotification(context, 'Keypad locked');
              } else {
                appState.armKeypad();
                StorageService.showNotification(context, 'Keypad armed', color: Colors.greenAccent);
              }
            },
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Icon(
                isArmed ? Icons.lock_open : Icons.lock,
                size: 15,
                color: isArmed ? Colors.greenAccent : Colors.amberAccent,
              ),
            ),
          ),
          const SizedBox(width: 4),

          // 2. Stop (always clickable when armed)
          InkWell(
            onTap: () async {
              if (!isArmed) {
                StorageService.showNotification(context, 'Keypad locked. Tap lock icon to arm.');
                return;
              }
              if (isMeasuring || isPaused) {
                await appState.stopMeasurement();
                if (context.mounted) {
                  StorageService.showNotification(context, 'Measurement Stopped', color: Colors.greenAccent);
                }
              } else {
                await appState.stopMeasurement();
                appState.clearActiveSavedMeasurement();
                setState(() {
                  _loadedSavedMeasurement = null;
                  _activeMode = OctavePlotMode.liveSingle;
                });
                if (context.mounted) {
                  StorageService.showNotification(context, 'Measurement Reset', color: Colors.blueAccent);
                }
              }
            },
            borderRadius: BorderRadius.circular(4),
            child: const Padding(
              padding: EdgeInsets.all(4.0),
              child: Icon(
                Icons.stop,
                size: 16,
                color: Colors.redAccent,
              ),
            ),
          ),
          const SizedBox(width: 4),

          // 3. Start / Pause (dynamic 2 modes)
          InkWell(
            onTap: () async {
              if (!isArmed) {
                StorageService.showNotification(context, 'Keypad locked. Tap lock icon to arm.');
                return;
              }
              await appState.startPauseMeasurement();
            },
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Icon(
                isMeasuring ? Icons.pause : Icons.play_arrow,
                size: 16,
                color: isMeasuring ? Colors.amberAccent : Colors.greenAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSegment(OctavePlotMode mode, String label, bool isDark, AppState appState) {
    final isSelected = _activeMode == mode;
    final isMeasuringOrHasData = appState.slmState.isMeasuring ||
        appState.slmState == SlmMeasurementState.running ||
        appState.slmState == SlmMeasurementState.paused ||
        (widget.customData?.hasLaeqMeas ?? appState.latestData.hasLaeqMeas);

    final isMeasuringDisabled = mode == OctavePlotMode.measuringDual && !isMeasuringOrHasData;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          if (isMeasuringDisabled) {
            StorageService.showNotification(
              context,
              'No active measurement. Start a measurement to view cumulative spectrum.',
              icon: Icons.info_outline,
              color: Colors.amberAccent,
            );
            return;
          }
          setState(() {
            _activeMode = mode;
            _scrubbedIndex = null;
            if (mode == OctavePlotMode.savedTriple) {
              if (!appState.tonalSpectrumSource.contains('Total')) {
                appState.setTonalSpectrumSource('LZeq (Total)');
              }
            } else if (appState.tonalSpectrumSource.contains('Total')) {
              appState.setTonalSpectrumSource('LZeq (1s)');
            }
          });
          if (mode == OctavePlotMode.savedTriple && _loadedSavedMeasurement == null && appState.activeSavedMeasurement == null) {
            _showSavedPickerOptions(context, appState);
          }
        },
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? _resolveModeBadgeColor(mode) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isMeasuringDisabled
                    ? (isDark ? Colors.white24 : Colors.black26)
                    : (isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF64748B))),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptySavedCard(BuildContext context, AppState appState, bool isDark) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.folder_open_outlined, size: 48, color: HbkgColors.blueSecondary),
              const SizedBox(height: 12),
              const Text(
                'No Saved Measurement Loaded',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Select a measurement file from phone storage or download from connected SLM internal memory.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: HbkgColors.blueSecondary,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.sd_storage_outlined, size: 16),
                    label: const Text('Open from SLM', style: TextStyle(fontSize: 12)),
                    onPressed: appState.isConnected
                        ? () => _showSlmFilePicker(context, appState)
                        : null,
                  ),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.phone_android, size: 16),
                    label: const Text('Open from Phone', style: TextStyle(fontSize: 12)),
                    onPressed: () => _pickAndLoadLocalFile(context, appState),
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
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.play_circle_outline, size: 48, color: HbkgColors.blueSecondary),
              const SizedBox(height: 12),
              const Text(
                'No Active Measurement Running',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Start a measurement on your sound level meter or remote controls to view cumulative Leq and percentiles.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.play_arrow, size: 16),
                    label: const Text('Start Measurement', style: TextStyle(fontSize: 12)),
                    onPressed: appState.isKeypadArmed
                        ? () async {
                            await appState.startPauseMeasurement();
                          }
                        : () {
                            appState.armKeypad();
                            StorageService.showNotification(context, 'Keypad armed. Tap again to start.', color: Colors.greenAccent);
                          },
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.folder_open, size: 16),
                    label: const Text('Open Saved Measurement', style: TextStyle(fontSize: 12)),
                    onPressed: () => _showSavedPickerOptions(context, appState),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showSavedPickerOptions(BuildContext context, AppState appState) async {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.folder_open, color: HbkgColors.blueSecondary),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text('Load Saved Measurement', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                    child: const Icon(Icons.sd_storage_outlined, color: HbkgColors.blueSecondary),
                  ),
                  title: const Text('Open from Connected SLM', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    appState.isConnected ? 'Browse internal memory on ${appState.deviceInfo.model}' : 'Offline - Connect to SLM first',
                    style: const TextStyle(fontSize: 11),
                  ),
                  enabled: appState.isConnected,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _showSlmFilePicker(context, appState);
                  },
                ),
                const Divider(),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green.withValues(alpha: 0.15),
                    child: const Icon(Icons.phone_android, color: Colors.green),
                  ),
                  title: const Text('Open from Phone / Storage', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Browse device files (.bkc, .bkz, .json, .csv)', style: TextStyle(fontSize: 11)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickAndLoadLocalFile(context, appState);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndLoadLocalFile(BuildContext context, AppState appState) async {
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
        _activeMode = OctavePlotMode.measuringDual;
      });

      if (context.mounted) {
        StorageService.showNotification(
          context,
          'Loaded $fileName (${measurement.frequencies.length} bands, LAeq: ${measurement.laeq.toStringAsFixed(1)} dB)',
          icon: Icons.check_circle_outline,
          color: Colors.greenAccent,
        );
      }
    } catch (e) {
      if (context.mounted) {
        StorageService.showNotification(
          context,
          'Error opening file: $e',
          icon: Icons.error_outline,
          color: Colors.redAccent,
        );
      }
    }
  }

  Future<void> _showSlmFilePicker(BuildContext context, AppState appState) async {
    if (!appState.isConnected) {
      StorageService.showNotification(
        context,
        'Instrument is offline. Connect via Connection tab to browse SLM internal memory.',
        color: Colors.redAccent,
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
            width: 400,
            height: 320,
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
                          '${item.durationString != null ? "Dur: ${item.durationString} • " : ""}${item.formattedSize}',
                          style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 13),
                        onTap: () async {
                          Navigator.of(ctx).pop();
                          final ok = await appState.loadSlmFileIntoFrequencyAnalysis(context, item);
                          if (ok) {
                            setState(() {
                              _loadedSavedMeasurement = appState.activeSavedMeasurement;
                              _activeMode = OctavePlotMode.measuringDual;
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

  Widget _buildWeightingCheckboxChip(String label, bool value, ValueChanged<bool> onChanged, Color color) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: value ? color.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: value ? color : Colors.grey.withValues(alpha: 0.4),
            width: value ? 1.5 : 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? color : Colors.transparent,
                border: Border.all(color: color, width: 1.0),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: value ? color : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricToggleChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected ? HbkgColors.blueSecondary : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : Colors.grey,
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 4. LANDSCAPE FULL-WIDTH PRECISION SCRUBBER
  // ===========================================================================

  Widget _buildLandscapeView({
    required BuildContext context,
    required AppState appState,
    required List<String> frequencies,
    required List<double> liveZ,
    required List<double> liveC,
    required List<double> liveA,
    required List<double> cumulZ,
    required List<double> cumulC,
    required List<double> cumulA,
    required List<double> pL10,
    required List<double> pL50,
    required List<double> pL90,
    required double totalZ,
    required double totalC,
    required double totalA,
    required double capTotalZ,
    required double capTotalC,
    required double capTotalA,
    int? autoPeakIndex,
    TonalAnalysisResult? tonalResult,
    int? tonalPrimaryIndex,
    Set<int>? detectedToneIndices,
    required bool isDark,
    required Color accent,
  }) {
    return Stack(
      children: [
        // Full-screen Spectrum Chart
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
            child: _buildSpectrumCard(
              context: context,
              frequencies: frequencies,
              liveZ: liveZ,
              liveC: liveC,
              liveA: liveA,
              cumulZ: cumulZ,
              cumulC: cumulC,
              cumulA: cumulA,
              pL10: pL10,
              pL50: pL50,
              pL90: pL90,
              totalZ: totalZ,
              totalC: totalC,
              totalA: totalA,
              capTotalZ: capTotalZ,
              capTotalC: capTotalC,
              capTotalA: capTotalA,
              autoPeakIndex: autoPeakIndex,
              tonalResult: tonalResult,
              tonalPrimaryIndex: tonalPrimaryIndex,
              detectedToneIndices: detectedToneIndices,
              isDark: isDark,
              accent: accent,
              isLandscape: true,
            ),
          ),
        ),

        // Translucent Floating Top HUD (Top Right)
        Positioned(
          top: 12,
          right: 60,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.6)),
              boxShadow: const [
                BoxShadow(color: Colors.black45, blurRadius: 6, offset: Offset(0, 2)),
              ],
            ),
            child: _buildLandscapeHudRow(
              frequencies: frequencies,
              liveZ: liveZ,
              liveC: liveC,
              liveA: liveA,
              cumulZ: cumulZ,
              cumulC: cumulC,
              cumulA: cumulA,
              totalZ: totalZ,
              totalC: totalC,
              totalA: totalA,
              tonalResult: tonalResult,
            ),
          ),
        ),

        // Top Left: Mode Badge
        Positioned(
          top: 14,
          left: 40,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _resolveModeBadgeColor(_activeMode).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              _resolveModeName(_activeMode).toUpperCase(),
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ),

        // Bottom Right: Floating Controls Quick Button
        Positioned(
          bottom: 24,
          right: 14,
          child: FloatingActionButton.small(
            backgroundColor: HbkgColors.blueSecondary,
            foregroundColor: Colors.white,
            tooltip: 'Frequency & Display Settings',
            onPressed: () => _openFrequencySettingsSheet(context, appState),
            child: const Icon(Icons.tune, size: 20),
          ),
        ),
      ],
    );
  }

  Widget _buildLandscapeHudRow({
    required List<String> frequencies,
    required List<double> liveZ,
    required List<double> liveC,
    required List<double> liveA,
    required List<double> cumulZ,
    required List<double> cumulC,
    required List<double> cumulA,
    required double totalZ,
    required double totalC,
    required double totalA,
    TonalAnalysisResult? tonalResult,
  }) {
    final hasCursor = _scrubbedIndex != null && _scrubbedIndex! >= 0 && _scrubbedIndex! < frequencies.length;
    final title = hasCursor ? '${frequencies[_scrubbedIndex!]} Hz' : 'Total';
    final idx = hasCursor ? _scrubbedIndex! : 0;

    final z = hasCursor
        ? ((_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) ? cumulZ[idx] : liveZ[idx])
        : totalZ;
    final c = hasCursor
        ? ((_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) ? cumulC[idx] : liveC[idx])
        : totalC;
    final a = hasCursor
        ? ((_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) ? cumulA[idx] : liveA[idx])
        : totalA;

    final inspectHz = hasCursor ? TonalFrequencies.parseLabelToHz(frequencies[_scrubbedIndex!]) : null;
    final matchedTone = tonalResult?.detections.cast<TonalDetectionFeature?>().firstWhere(
      (d) => d?.primaryHz == inspectHz,
      orElse: () => null,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.amberAccent),
        ),
        const SizedBox(width: 8),
        if (_weightZ) Text('Z: ${z > 0 ? z.toStringAsFixed(1) : "---"} dB  ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _resolveColor('Z'))),
        if (_weightC) Text('C: ${c > 0 ? c.toStringAsFixed(1) : "---"} dB  ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _resolveColor('C'))),
        if (_weightA) Text('A: ${a > 0 ? a.toStringAsFixed(1) : "---"} dB', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _resolveColor('A'))),
        if (matchedTone != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
            decoration: BoxDecoration(
              color: Colors.purple.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.purpleAccent, width: 0.8),
            ),
            child: Text(
              'Tone: ${matchedTone.primaryLevelDb.toStringAsFixed(1)} dB (L: ${matchedTone.leftGapDb != null ? "+${matchedTone.leftGapDb!.toStringAsFixed(1)}" : "---"} | R: ${matchedTone.rightGapDb != null ? "+${matchedTone.rightGapDb!.toStringAsFixed(1)}" : "---"} dB)',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.purpleAccent),
            ),
          ),
        ],
      ],
    );
  }

  // ===========================================================================
  // 5. PROGRESSIVE DISCLOSURE MODAL BOTTOM SHEETS
  // ===========================================================================

  void _openTabularDataSheet(BuildContext context, AppState appState, List<String> frequencies) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (liveZ, liveC, liveA, cumulZ, cumulC, cumulA, pL10, pL50, pL90, _, _, _, _, _, _) =
        _extractSpectrumData(appState, frequencies);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E242F) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: DraggableScrollableSheet(
            initialChildSize: 0.75,
            minChildSize: 0.4,
            maxChildSize: 0.95,
            expand: false,
            builder: (ctx, scrollController) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  children: [
                    // Handle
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

                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            '1/3-Octave Data Table',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.pop(sheetCtx),
                        ),
                      ],
                    ),
                    const Divider(height: 16),

                    // Table Header
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        children: [
                          Expanded(flex: 2, child: Text('Freq', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                          Expanded(flex: 2, child: Text('LZ [dB]', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF38BDF8)))),
                          Expanded(flex: 2, child: Text('LC [dB]', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF34D399)))),
                          Expanded(flex: 2, child: Text('LA [dB]', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFFF87171)))),
                        ],
                      ),
                    ),

                    const SizedBox(height: 6),

                    // Table Rows
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: frequencies.length,
                        itemBuilder: (ctx, idx) {
                          final freq = frequencies[idx];
                          final z = (_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) ? cumulZ[idx] : liveZ[idx];
                          final c = (_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) ? cumulC[idx] : liveC[idx];
                          final a = (_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) ? cumulA[idx] : liveA[idx];

                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0))),
                            ),
                            child: Row(
                              children: [
                                Expanded(flex: 2, child: Text('$freq Hz', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
                                Expanded(flex: 2, child: Text(z > 0 ? z.toStringAsFixed(1) : '---', style: const TextStyle(fontSize: 11))),
                                Expanded(flex: 2, child: Text(c > 0 ? c.toStringAsFixed(1) : '---', style: const TextStyle(fontSize: 11))),
                                Expanded(flex: 2, child: Text(a > 0 ? a.toStringAsFixed(1) : '---', style: const TextStyle(fontSize: 11))),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _openFrequencySettingsSheet(BuildContext context, AppState appState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E242F) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Handle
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
                            child: Text(
                              'Frequency Analysis Settings',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => Navigator.pop(sheetCtx),
                          ),
                        ],
                      ),
                      const Divider(height: 16),

                      // Setting 1: Extended dB Range Toggle
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Extended dB Range (-40 to 140 dB)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: const Text('Default is 10–90 dB for field ambient monitoring', style: TextStyle(fontSize: 11)),
                        value: _extendRange,
                        onChanged: (val) {
                          setSheetState(() => _extendRange = val);
                          setState(() => _extendRange = val);
                        },
                      ),

                      // Setting 2: Bar Style (Overlapping vs Grouped)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Histogram Style', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: Text(
                          _barStyle == OctaveBarStyle.overlapping
                              ? 'Overlapping Bars (Z behind, C middle, A top)'
                              : 'Grouped Side-by-Side Bars',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: SegmentedButton<OctaveBarStyle>(
                          segments: const [
                            ButtonSegment(value: OctaveBarStyle.overlapping, label: Text('Overlap', style: TextStyle(fontSize: 10.5))),
                            ButtonSegment(value: OctaveBarStyle.grouped, label: Text('Grouped', style: TextStyle(fontSize: 10.5))),
                          ],
                          selected: {_barStyle},
                          onSelectionChanged: (val) {
                            setSheetState(() => _barStyle = val.first);
                            setState(() => _barStyle = val.first);
                          },
                        ),
                      ),

                      // Setting 2b: Overlapping Inversion Border Toggle
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Show Overlapping Border', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: const Text('Highlight inverted peaks with a yellow border when A-weighting exceeds C or Z in overlapping bars', style: TextStyle(fontSize: 11)),
                        value: appState.showInversionBorder,
                        onChanged: (val) {
                          appState.setShowInversionBorder(val);
                          setSheetState(() {});
                        },
                      ),

                      // Setting 2b2: Default Band Selection Mode
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Default Band Selection', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 2),
                            const Text('Initial band inspection mode on startup', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            const SizedBox(height: 8),
                            SegmentedButton<FrequencyBandSelectionMode>(
                              style: const ButtonStyle(visualDensity: VisualDensity.compact),
                              segments: const [
                                ButtonSegment(value: FrequencyBandSelectionMode.toneDetection, label: Text('Tone', style: TextStyle(fontSize: 10.5))),
                                ButtonSegment(value: FrequencyBandSelectionMode.dominant, label: Text('Dominant', style: TextStyle(fontSize: 10.5))),
                                ButtonSegment(value: FrequencyBandSelectionMode.manual, label: Text('Manual', style: TextStyle(fontSize: 10.5))),
                              ],
                              selected: {appState.defaultBandSelectionMode},
                              onSelectionChanged: (val) {
                                if (val.isNotEmpty) {
                                  appState.setDefaultBandSelectionMode(val.first);
                                  setSheetState(() {});
                                }
                              },
                            ),
                          ],
                        ),
                      ),

                      // Setting: Tonal & Cursor Info Card Layout (2 Columns vs 2 Rows)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Info Readout Card Layout', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 2),
                            const Text('Arrangement of tone & cursor cards on the spectrum', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            const SizedBox(height: 8),
                            SegmentedButton<FrequencyTonalCardLayout>(
                              style: const ButtonStyle(visualDensity: VisualDensity.compact),
                              segments: const [
                                ButtonSegment(value: FrequencyTonalCardLayout.twoColumn, label: Text('2 Columns', style: TextStyle(fontSize: 10.5)), icon: Icon(Icons.view_column_outlined, size: 14)),
                                ButtonSegment(value: FrequencyTonalCardLayout.twoRow, label: Text('2 Rows', style: TextStyle(fontSize: 10.5)), icon: Icon(Icons.view_agenda_outlined, size: 14)),
                              ],
                              selected: {appState.frequencyTonalCardLayout},
                              onSelectionChanged: (val) {
                                if (val.isNotEmpty) {
                                  appState.setFrequencyTonalCardLayout(val.first);
                                  setSheetState(() {});
                                  setState(() {});
                                }
                              },
                            ),
                          ],
                        ),
                      ),

                      // Setting 2c: Statistical Percentiles (L10, L50, L90)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            const Text('Percentiles: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            const SizedBox(width: 6),
                            FilterChip(
                              label: const Text('L10', style: TextStyle(fontSize: 10.5)),
                              selected: _showL10,
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              onSelected: (val) {
                                setSheetState(() => _showL10 = val);
                                setState(() => _showL10 = val);
                              },
                            ),
                            const SizedBox(width: 4),
                            FilterChip(
                              label: const Text('L50', style: TextStyle(fontSize: 10.5)),
                              selected: _showL50,
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              onSelected: (val) {
                                setSheetState(() => _showL50 = val);
                                setState(() => _showL50 = val);
                              },
                            ),
                            const SizedBox(width: 4),
                            FilterChip(
                              label: const Text('L90', style: TextStyle(fontSize: 10.5)),
                              selected: _showL90,
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              onSelected: (val) {
                                setSheetState(() => _showL90 = val);
                                setState(() => _showL90 = val);
                              },
                            ),
                          ],
                        ),
                      ),

                      // Setting 3: Color Palette Mode
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Color Palette', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: Text(
                          _colorMode == OctaveColorMode.colorful
                              ? 'Vivid Distinct Colors (Blue, Green, Red)'
                              : 'Monochromatic Gradient (Luminosity)',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: SegmentedButton<OctaveColorMode>(
                          segments: const [
                            ButtonSegment(value: OctaveColorMode.colorful, label: Text('Colorful', style: TextStyle(fontSize: 10.5))),
                            ButtonSegment(value: OctaveColorMode.gradient, label: Text('Gradient', style: TextStyle(fontSize: 10.5))),
                          ],
                          selected: {_colorMode},
                          onSelectionChanged: (val) {
                            setSheetState(() => _colorMode = val.first);
                            setState(() => _colorMode = val.first);
                          },
                        ),
                      ),

                      // Setting 4: Frequency Mode (Normal, Extended, Infra-sound)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Spectrum Range Mode', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 2),
                            Text(
                              '${_formatFrequencyMode(appState.frequencyMode)} (${_resolveFrequencies(appState).length} bands)',
                              style: const TextStyle(fontSize: 11),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: isDark ? Colors.white24 : Colors.black12),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<FrequencyMode>(
                                  value: appState.frequencyMode,
                                  isExpanded: true,
                                  isDense: true,
                                  items: const [
                                    DropdownMenuItem(value: FrequencyMode.normal, child: Text('Normal (12.5Hz–20kHz)')),
                                    DropdownMenuItem(value: FrequencyMode.extended, child: Text('Extended (6.3Hz–20kHz)')),
                                    DropdownMenuItem(value: FrequencyMode.infraSound, child: Text('Infra (1Hz–20kHz)')),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      appState.setFrequencyMode(val);
                                      setSheetState(() {});
                                      setState(() {});
                                    }
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Acoustic Provenance Banner (Strict Acoustic Rule)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (appState.isDemo ? const Color(0xFFEA580C) : Colors.blue).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: (appState.isDemo ? const Color(0xFFEA580C) : Colors.blue).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              appState.isDemo ? Icons.science_outlined : Icons.verified,
                              size: 16,
                              color: appState.isDemo ? const Color(0xFFEA580C) : Colors.blueAccent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                (appState.isDemo || widget.isDemoStudio)
                                    ? 'DEMO SIMULATION ACTIVE: Acoustic spectrum is generated by virtual engine (NOT real SLM data).'
                                    : ((widget.customData ?? appState.latestData).isAWeightingSynthesized
                                        ? 'Acoustic Compliance: Z-spectrum read directly from SLM. C & A spectra synthesized per IEC 61672 Class 1.'
                                        : 'Acoustic Compliance: Z, C, and A values read directly from instrument hardware streams without synthetic offsets.'),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: (appState.isDemo || widget.isDemoStudio) ? FontWeight.bold : FontWeight.normal,
                                  color: (appState.isDemo || widget.isDemoStudio) ? const Color(0xFFEA580C) : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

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
      },
    );
  }

  // ===========================================================================
  // HELPERS & COLORS
  // ===========================================================================

  Color _resolveColor(String weighting) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_colorMode == OctaveColorMode.gradient) {
      switch (weighting) {
        case 'Z':
          return const Color(0xFF1E3A8A); // Deep Blue
        case 'C':
          return const Color(0xFF3B82F6); // Medium Blue
        case 'A':
          return const Color(0xFF93C5FD); // Light Blue
        default:
          return const Color(0xFF60A5FA);
      }
    }

    // Colorful mode (Modern light colors in Light mode, slightly lighter in Dark mode)
    if (isDark) {
      switch (weighting) {
        case 'Z':
          return const Color(0xFF3B82F6); // Vivid Modern Blue (slightly lighter)
        case 'C':
          return const Color(0xFF10B981); // Vivid Modern Green (slightly lighter)
        case 'A':
          return const Color(0xFFEF4444); // Vivid Modern Red (slightly lighter)
        default:
          return Colors.blueAccent;
      }
    } else {
      switch (weighting) {
        case 'Z':
          return const Color(0xFF38BDF8); // Modern Light Sky Blue
        case 'C':
          return const Color(0xFF34D399); // Modern Light Emerald Green
        case 'A':
          return const Color(0xFFF87171); // Modern Light Coral Red
        default:
          return const Color(0xFF0284C7);
      }
    }
  }

  String _timeSelectionSuffix() {
    switch (_timeSelection) {
      case OctaveTimeSelection.fast:
        return 'F';
      case OctaveTimeSelection.slow:
        return 'S';
      case OctaveTimeSelection.impulse:
        return 'I';
    }
  }

  Color _resolveModeBadgeColor(OctavePlotMode mode) {
    switch (mode) {
      case OctavePlotMode.liveSingle:
        return const Color(0xFF10B981); // Green
      case OctavePlotMode.measuringDual:
        return const Color(0xFFF59E0B); // Amber
      case OctavePlotMode.savedTriple:
        return const Color(0xFF6366F1); // Indigo
    }
  }

  String _resolveModeName(OctavePlotMode mode) {
    switch (mode) {
      case OctavePlotMode.liveSingle:
        return 'Live';
      case OctavePlotMode.measuringDual:
        return 'Measuring';
      case OctavePlotMode.savedTriple:
        return 'Saved';
    }
  }

  String _formatFrequencyMode(FrequencyMode mode) {
    switch (mode) {
      case FrequencyMode.normal:
        return 'Normal';
      case FrequencyMode.extended:
        return 'Extended';
      case FrequencyMode.infraSound:
        return 'Infra-sound';
    }
  }
}
