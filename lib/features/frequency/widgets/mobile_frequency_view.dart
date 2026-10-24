import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/acoustic_data.dart';
import '../../../theme/hbkg_style.dart';
import 'octave_analysis_report.dart';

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
  const MobileFrequencyView({super.key});

  @override
  State<MobileFrequencyView> createState() => _MobileFrequencyViewState();
}

class _MobileFrequencyViewState extends State<MobileFrequencyView> {
  // Plot mode: Live, Measuring, Saved
  OctavePlotMode _activeMode = OctavePlotMode.liveSingle;

  // Frequency weightings
  bool _weightZ = true; // Z default
  bool _weightC = true;
  bool _weightA = true;

  // Metric toggles: Leq vs L
  bool _showLeq = true; // Default: Leq (short-term in live, cumulative in measuring)
  bool _showL = false;

  // Time weighting selection
  OctaveTimeSelection _timeSelection = OctaveTimeSelection.fast;

  // Bar presentation
  OctaveBarStyle _barStyle = OctaveBarStyle.overlapping; // Overlapping default
  bool _extendRange = false; // false = 10-90 dB, true = 0-140 dB
  OctaveColorMode _colorMode = OctaveColorMode.colorful; // Colorful default

  // Percentiles for Measuring / Saved modes
  bool _showL10 = false;
  bool _showL50 = false;
  bool _showL90 = false;

  // Touch scrubber cursor: null = none; 0..32 = band index; -1 = Total A; -2 = Total C; -3 = Total Z
  int? _scrubbedIndex;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = HbkgColors.blueSecondary;
    final size = MediaQuery.of(context).size;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape || size.height < 500;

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
    ) = _extractSpectrumData(appState, frequencies);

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
              isDark: isDark,
              accent: accent,
            ),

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
  ) _extractSpectrumData(AppState appState, List<String> frequencies) {
    final data = appState.latestData;
    final saved = appState.activeSavedMeasurement;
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

    if (_activeMode == OctavePlotMode.savedTriple && saved != null) {
      // Saved measurement mode
      for (int i = 0; i < count; i++) {
        final freq = frequencies[i];
        cumulZ[i] = _findLevelInSaved(saved.spectrumLzeq ?? saved.spectrumEq, saved.frequencies, freq, i);
        cumulC[i] = _findLevelInSaved(saved.spectrumLceq ?? const [], saved.frequencies, freq, i);
        cumulA[i] = _findLevelInSaved(saved.spectrumLaeq ?? const [], saved.frequencies, freq, i);
        if (saved.spectrumL10 != null) pL10[i] = _findLevelInSaved(saved.spectrumL10!, saved.frequencies, freq, i);
        if (saved.spectrumL50 != null) pL50[i] = _findLevelInSaved(saved.spectrumL50!, saved.frequencies, freq, i);
        if (saved.spectrumL90 != null) pL90[i] = _findLevelInSaved(saved.spectrumL90!, saved.frequencies, freq, i);
      }
      totalZ = saved.effectiveLzeq;
      totalC = saved.lceq;
      totalA = saved.laeq;
    } else {
      // Live or Measuring mode
      for (int i = 0; i < count; i++) {
        if (_showLeq) {
          liveZ[i] = i < data.spectrum13OctaveLzeqShort.length ? data.spectrum13OctaveLzeqShort[i] : 0.0;
          liveC[i] = i < data.spectrum13OctaveLceqShort.length ? data.spectrum13OctaveLceqShort[i] : 0.0;
          liveA[i] = i < data.spectrum13OctaveLaeqShort.length ? data.spectrum13OctaveLaeqShort[i] : 0.0;
        } else {
          switch (_timeSelection) {
            case OctaveTimeSelection.fast:
              liveZ[i] = i < data.spectrum13OctaveLzf.length ? data.spectrum13OctaveLzf[i] : 0.0;
              liveC[i] = i < data.spectrum13OctaveLcf.length ? data.spectrum13OctaveLcf[i] : 0.0;
              liveA[i] = i < data.spectrum13OctaveLaf.length ? data.spectrum13OctaveLaf[i] : 0.0;
              break;
            case OctaveTimeSelection.slow:
              liveZ[i] = i < data.spectrum13OctaveLzs.length ? data.spectrum13OctaveLzs[i] : 0.0;
              liveC[i] = i < data.spectrum13OctaveLcs.length ? data.spectrum13OctaveLcs[i] : 0.0;
              liveA[i] = i < data.spectrum13OctaveLas.length ? data.spectrum13OctaveLas[i] : 0.0;
              break;
            case OctaveTimeSelection.impulse:
              liveZ[i] = i < data.spectrum13OctaveLzi.length ? data.spectrum13OctaveLzi[i] : 0.0;
              liveC[i] = i < data.spectrum13OctaveLci.length ? data.spectrum13OctaveLci[i] : 0.0;
              liveA[i] = i < data.spectrum13OctaveLai.length ? data.spectrum13OctaveLai[i] : 0.0;
              break;
          }
        }

        // Cumulative integrating Leq
        cumulZ[i] = i < data.spectrum13OctaveLzeqCumulative.length ? data.spectrum13OctaveLzeqCumulative[i] : 0.0;
        cumulC[i] = i < data.spectrum13OctaveLceqCumulative.length ? data.spectrum13OctaveLceqCumulative[i] : 0.0;
        cumulA[i] = i < data.spectrum13OctaveLaeqCumulative.length ? data.spectrum13OctaveLaeqCumulative[i] : 0.0;

        // Percentiles
        pL10[i] = i < data.spectrum13OctaveL10.length ? data.spectrum13OctaveL10[i] : 0.0;
        pL50[i] = i < data.spectrum13OctaveL50.length ? data.spectrum13OctaveL50[i] : 0.0;
        pL90[i] = i < data.spectrum13OctaveL90.length ? data.spectrum13OctaveL90[i] : 0.0;
      }

      // Totals
      if (_activeMode == OctavePlotMode.measuringDual && appState.slmState.isMeasuring) {
        totalZ = data.lzeq;
        totalC = data.lceq;
        totalA = data.laeqMeas > 0 ? data.laeqMeas : data.laeq;
      } else {
        if (_showLeq) {
          totalZ = data.lzeq;
          totalC = data.lceq;
          totalA = data.laeqShort > 0 ? data.laeqShort : data.laeq;
        } else {
          switch (_timeSelection) {
            case OctaveTimeSelection.fast:
              totalZ = data.lzf;
              totalC = data.lcf;
              totalA = data.laf;
              break;
            case OctaveTimeSelection.slow:
              totalZ = data.lzs;
              totalC = data.lcs;
              totalA = data.las;
              break;
            case OctaveTimeSelection.impulse:
              totalZ = data.lzi;
              totalC = data.lci;
              totalA = data.lai;
              break;
          }
        }
      }
    }

    return (liveZ, liveC, liveA, cumulZ, cumulC, cumulA, pL10, pL50, pL90, totalZ, totalC, totalA);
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
        headerTitle = '${frequencies[idx]} Hz';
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
    }

    final double lcMinusLa = (valC > 0 && valA > 0) ? (valC - valA) : 0.0;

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
                      const Icon(Icons.touch_app, size: 14, color: Colors.amberAccent),
                    if (hasCursor) const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        headerTitle,
                        style: TextStyle(
                          fontSize: hasCursor ? 12 : 11,
                          fontWeight: FontWeight.bold,
                          color: hasCursor ? Colors.amberAccent : HbkgColors.adaptiveTextPrimary(context),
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
    required bool isDark,
    required Color accent,
    required bool isLandscape,
  }) {
    final double minDb = _extendRange ? 0.0 : 10.0;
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
                  const double totalColWidth = 44.0;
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
                        // Layer 1: Background Grid Lines (10-90 dB or 0-140 dB)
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
                              final double valZ = (_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) ? cumulZ[idx] : liveZ[idx];
                              final double valC = (_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) ? cumulC[idx] : liveC[idx];
                              final double valA = (_activeMode == OctavePlotMode.measuringDual || _activeMode == OctavePlotMode.savedTriple) ? cumulA[idx] : liveA[idx];

                              final isHovered = _scrubbedIndex == idx;

                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: bandWidth > 14 ? 1.5 : 0.6),
                                  child: _buildContextAwareBar(
                                    freq: frequencies[idx],
                                    valZ: _weightZ ? valZ : 0.0,
                                    valC: _weightC ? valC : 0.0,
                                    valA: _weightA ? valA : 0.0,
                                    valL10: _showL10 ? pL10[idx] : 0.0,
                                    valL50: _showL50 ? pL50[idx] : 0.0,
                                    valL90: _showL90 ? pL90[idx] : 0.0,
                                    minDb: minDb,
                                    rangeDb: rangeDb,
                                    isHovered: isHovered,
                                    isDark: isDark,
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
                                minDb: minDb,
                                rangeDb: rangeDb,
                                isHovered: _scrubbedIndex != null && _scrubbedIndex! < 0,
                                isDark: isDark,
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
  // BAR DRAWING ENGINE (OVERLAPPING VS GROUPED + INVERSION HANDLING)
  // ===========================================================================

  Widget _buildContextAwareBar({
    required String freq,
    required double valZ,
    required double valC,
    required double valA,
    required double valL10,
    required double valL50,
    required double valL90,
    required double minDb,
    required double rangeDb,
    required bool isHovered,
    required bool isDark,
  }) {
    final List<(double val, Color col, String label)> activeBars = [];
    if (_weightZ && valZ > 0) activeBars.add((valZ, _resolveColor('Z'), 'Z'));
    if (_weightC && valC > 0) activeBars.add((valC, _resolveColor('C'), 'C'));
    if (_weightA && valA > 0) activeBars.add((valA, _resolveColor('A'), 'A'));

    if (_showL10 && valL10 > 0) activeBars.add((valL10, Colors.purpleAccent, 'L10'));
    if (_showL50 && valL50 > 0) activeBars.add((valL50, Colors.tealAccent, 'L50'));
    if (_showL90 && valL90 > 0) activeBars.add((valL90, Colors.amberAccent, 'L90'));

    if (activeBars.isEmpty) {
      return const SizedBox();
    }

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

      // Detect inversion: A-weighting higher than Z or C (e.g. 2-4 kHz)
      final isInverted = valA > 0 && ((valZ > 0 && valA > valZ) || (valC > 0 && valA > valC));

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
                  width: (isFrontLayer && isInverted) ? 1.5 : (isHovered ? 1.0 : 0.5),
                ),
              ),
            ),
          ),
        );
      }

      return Stack(
        alignment: Alignment.bottomCenter,
        children: layers,
      );
    } else {
      // Grouped bars: Side-by-side
      return Row(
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
  }

  Widget _buildTotalBroadbandColumn({
    required double totalZ,
    required double totalC,
    required double totalA,
    required double minDb,
    required double rangeDb,
    required bool isHovered,
    required bool isDark,
  }) {
    final List<(double val, Color col, String lbl)> items = [];
    if (_weightZ && totalZ > 0) items.add((totalZ, _resolveColor('Z'), 'Z'));
    if (_weightC && totalC > 0) items.add((totalC, _resolveColor('C'), 'C'));
    if (_weightA && totalA > 0) items.add((totalA, _resolveColor('A'), 'A'));

    if (items.isEmpty) return const SizedBox();

    if (_barStyle == OctaveBarStyle.grouped) {
      // Grouped style: 3 separate columns for A, C, Z totals within the identical Total width, no gap between them
      int groupedOrder(String lbl) {
        if (lbl == 'Z') return 1;
        if (lbl == 'C') return 2;
        return 3;
      }
      final groupedItems = List.of(items)..sort((a, b) => groupedOrder(a.$3).compareTo(groupedOrder(b.$3)));

      return Row(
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
    }

    // Overlapping broadband total (default)
    int orderPriority(String lbl) {
      if (lbl == 'Z') return 1;
      if (lbl == 'C') return 2;
      return 3;
    }

    final sorted = List.of(items)..sort((a, b) => orderPriority(a.$3).compareTo(orderPriority(b.$3)));

    return Stack(
      alignment: Alignment.bottomCenter,
      children: sorted.map((item) {
        final fraction = ((item.$1 - minDb) / rangeDb).clamp(0.01, 1.0);
        return FractionallySizedBox(
          heightFactor: fraction,
          widthFactor: 1.0,
          alignment: Alignment.bottomCenter,
          child: Container(
            decoration: BoxDecoration(
              color: item.$2,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
              border: Border.all(
                color: isHovered ? Colors.amberAccent : Colors.black26,
                width: isHovered ? 1.2 : 0.5,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ===========================================================================
  // GRID LINES & AXIS LABELS
  // ===========================================================================

  Widget _buildGridLines(double minDb, double maxDb, bool isDark) {
    final steps = _extendRange ? [140, 120, 100, 80, 60, 40, 20, 0] : [90, 80, 70, 60, 50, 40, 30, 20, 10];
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
    final steps = _extendRange ? [140, 120, 100, 80, 60, 40, 20, 0] : [90, 80, 70, 60, 50, 40, 30, 20, 10];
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
              child: shouldShow
                  ? Center(
                      child: Text(
                        freq,
                        style: TextStyle(
                          fontSize: isLandscape ? 8.5 : 7.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white54 : const Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.visible,
                      ),
                    )
                  : const SizedBox(),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                      _buildModeSegment(OctavePlotMode.liveSingle, 'Live', isDark),
                      _buildModeSegment(OctavePlotMode.measuringDual, 'Measuring', isDark),
                      _buildModeSegment(OctavePlotMode.savedTriple, 'Saved', isDark),
                    ],
                  ),
                ),
              ),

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

          // Row 2: Weighting Chips (Z, C, A) + Metric Switch (Leq vs L)
          Row(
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

              // Metric Switch: Leq vs L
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
              if (_showL)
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
                      DropdownMenuItem(value: OctaveTimeSelection.fast, child: Text('Fast (F)')),
                      DropdownMenuItem(value: OctaveTimeSelection.slow, child: Text('Slow (S)')),
                      DropdownMenuItem(value: OctaveTimeSelection.impulse, child: Text('Impulse (I)')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _timeSelection = val);
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModeSegment(OctavePlotMode mode, String label, bool isDark) {
    final isSelected = _activeMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() {
            _activeMode = mode;
            _scrubbedIndex = null;
          });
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
                color: isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF64748B)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWeightingCheckboxChip(String label, bool value, ValueChanged<bool> onChanged, Color color) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
      ],
    );
  }

  // ===========================================================================
  // 5. PROGRESSIVE DISCLOSURE MODAL BOTTOM SHEETS
  // ===========================================================================

  void _openTabularDataSheet(BuildContext context, AppState appState, List<String> frequencies) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (liveZ, liveC, liveA, cumulZ, cumulC, cumulA, pL10, pL50, pL90, _, _, _) =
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
                        title: const Text('Extended dB Range (0–140 dB)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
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

                      // Setting 2b: Statistical Percentiles (L10, L50, L90)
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
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.verified, size: 16, color: Colors.blueAccent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                appState.latestData.isAWeightingSynthesized
                                    ? 'Acoustic Compliance: Z-spectrum read directly from SLM. C & A spectra synthesized per IEC 61672 Class 1.'
                                    : 'Acoustic Compliance: Z, C, and A values read directly from instrument hardware streams without synthetic offsets.',
                                style: const TextStyle(fontSize: 10.5),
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

    // Colorful mode (Vivid Blue, Green, Red)
    switch (weighting) {
      case 'Z':
        return const Color(0xFF2563EB); // Vivid Blue
      case 'C':
        return const Color(0xFF10B981); // Vivid Green
      case 'A':
        return const Color(0xFFEF4444); // Vivid Red
      default:
        return Colors.blueAccent;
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
