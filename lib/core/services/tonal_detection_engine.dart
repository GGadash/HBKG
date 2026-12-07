import 'dart:math';
import '../models/tonal_detection_models.dart';

/// Pure domain service implementing real-time 1/3-octave tonal screening and detection
/// strictly adhering to SLM_Tonal_Detection_v1_1.md.
class TonalDetectionEngine {
  /// Analyzes a spectrum frame and returns a comprehensive [TonalAnalysisResult].
  static TonalAnalysisResult analyze({
    required List<String> frequencyLabels,
    required List<double> levels,
    required TonalMethodConfig config,
    String weighting = 'Z',
    bool isStale = false,
    bool isOverload = false,
    double? userPinnedHz,
    Duration? integrationDuration,
  }) {
    final now = DateTime.now();

    if (isStale) {
      return TonalAnalysisResult(
        methodId: config.methodId,
        profileId: config.profileId,
        profileLabel: config.profileLabel,
        status: TonalAnalysisStatus.stale,
        detections: const [],
        detectedBandsHz: const {},
        candidateResults: const {},
        warnings: const ['Stream disconnected or data stale.'],
        timestamp: now,
        weighting: weighting,
        assessedCount: 0,
        unassessedCount: 0,
      );
    }

    if (isOverload) {
      return TonalAnalysisResult(
        methodId: config.methodId,
        profileId: config.profileId,
        profileLabel: config.profileLabel,
        status: TonalAnalysisStatus.dataUnreliable,
        detections: const [],
        detectedBandsHz: const {},
        candidateResults: const {},
        warnings: const ['Instrument overload detected — spectral data unreliable for tonal assessment.'],
        timestamp: now,
        weighting: weighting,
        assessedCount: 0,
        unassessedCount: 0,
      );
    }

    if (frequencyLabels.isEmpty || levels.isEmpty || frequencyLabels.length < 2) {
      return TonalAnalysisResult(
        methodId: config.methodId,
        profileId: config.profileId,
        profileLabel: config.profileLabel,
        status: TonalAnalysisStatus.insufficientData,
        detections: const [],
        detectedBandsHz: const {},
        candidateResults: const {},
        warnings: const ['Insufficient spectral data (< 2 bands available).'],
        timestamp: now,
        weighting: weighting,
        assessedCount: 0,
        unassessedCount: 0,
      );
    }

    // 1. Map labels and levels into parsed bands with canonical nominal Hz
    final parsedBands = <_ParsedBand>[];
    for (int i = 0; i < min(frequencyLabels.length, levels.length); i++) {
      final hz = TonalFrequencies.parseLabelToHz(frequencyLabels[i]);
      if (hz == null) continue;
      final lvl = levels[i];
      final isValid = lvl.isFinite && !lvl.isNaN && lvl > 0.0;
      parsedBands.add(_ParsedBand(
        index: i,
        label: frequencyLabels[i],
        nominalHz: hz,
        levelDb: lvl,
        isValid: isValid,
        canonicalIndex: _findCanonicalIndex(hz),
      ));
    }

    if (parsedBands.length < 2) {
      return TonalAnalysisResult(
        methodId: config.methodId,
        profileId: config.profileId,
        profileLabel: config.profileLabel,
        status: TonalAnalysisStatus.insufficientData,
        detections: const [],
        detectedBandsHz: const {},
        candidateResults: const {},
        warnings: const ['Insufficient valid spectral bands.'],
        timestamp: now,
        weighting: weighting,
        assessedCount: 0,
        unassessedCount: parsedBands.length,
      );
    }

    final candidateResults = <double, TonalCandidateResult>{};
    final singleDetections = <TonalDetectionFeature>[];
    final generalWarnings = <String>[];
    int assessedCount = 0;
    int unassessedCount = 0;

    // 2. Evaluate single-band candidate rules
    for (int i = 0; i < parsedBands.length; i++) {
      final band = parsedBands[i];
      if (!_isEligibleCandidate(band.nominalHz, config)) {
        candidateResults[band.nominalHz] = TonalCandidateResult(
          nominalHz: band.nominalHz,
          levelDb: band.levelDb,
          status: TonalCandidateStatus.excluded,
          reason: 'Band frequency outside eligible candidate range for this method',
        );
        unassessedCount++;
        continue;
      }

      if (!band.isValid) {
        candidateResults[band.nominalHz] = TonalCandidateResult(
          nominalHz: band.nominalHz,
          levelDb: band.levelDb,
          status: TonalCandidateStatus.notAssessable,
          reason: 'Band level invalid or below measurable threshold',
        );
        unassessedCount++;
        continue;
      }

      final threshold = config.getThresholdForBand(band.nominalHz);
      if (threshold == null) {
        candidateResults[band.nominalHz] = TonalCandidateResult(
          nominalHz: band.nominalHz,
          levelDb: band.levelDb,
          status: TonalCandidateStatus.excluded,
          reason: 'No threshold assigned in current configuration',
        );
        unassessedCount++;
        continue;
      }

      // Check method-specific neighbor requirements
      if (config.methodId == TonalMethodId.frenchMarkedTonality) {
        // French NF S 31-010: requires 4 neighbours (2 lower, 2 higher)
        _evaluateFrenchCandidate(
          i: i,
          parsedBands: parsedBands,
          band: band,
          threshold: threshold,
          candidateResults: candidateResults,
          singleDetections: singleDetections,
          onAssessed: () => assessedCount++,
          onUnassessed: () => unassessedCount++,
        );
      } else {
        // Methods 1, 2, 3, 4: Standard 2-neighbour (with optional physical endpoint 1-neighbour exception)
        _evaluateStandardCandidate(
          i: i,
          parsedBands: parsedBands,
          band: band,
          threshold: threshold,
          config: config,
          candidateResults: candidateResults,
          singleDetections: singleDetections,
          onAssessed: () => assessedCount++,
          onUnassessed: () => unassessedCount++,
        );
      }
    }

    // 3. Method 3 Cirrus-Inspired Two-Band Peak Detection (Path B)
    List<TonalDetectionFeature> finalDetections = List.of(singleDetections);
    if (config.methodId == TonalMethodId.enhancedIsoCirrus && config.enablePathB) {
      final pairedDetections = _evaluateCirrusPairedPeaks(
        parsedBands: parsedBands,
        config: config,
        singleDetections: singleDetections,
      );
      finalDetections = _mergeAndDeduplicateDetections(
        singleDetections: singleDetections,
        pairedDetections: pairedDetections,
      );
    }

    // 4. Infrasound / Method-specific advisory warnings
    for (final det in finalDetections) {
      if (det.primaryHz < 25.0) {
        generalWarnings.add(
          'Custom infrasound peak screening (not ISO tonal audibility). Check sensor response, wind and vibration. Thresholds 1–20 Hz are application choices.',
        );
        break;
      }
    }

    if (config.methodId == TonalMethodId.bs4142AnnexC && finalDetections.isNotEmpty) {
      generalWarnings.add(
        'Potential BS 4142 tonal correction: +6 dB; apply only within a complete, applicable BS 4142 rating assessment.',
      );
    }

    if (config.methodId == TonalMethodId.frenchMarkedTonality) {
      if (integrationDuration == null || integrationDuration.inSeconds < 10) {
        generalWarnings.add(
          'LIVE · preliminary — French NF S 31-010 reference validation requires ≥10 s valid acquisition.',
        );
      }
    }

    // 5. Build set of all highlighted band nominal frequencies
    final detectedBandsHz = <double>{};
    for (final det in finalDetections) {
      detectedBandsHz.addAll(det.allInvolvedBandsHz);
    }

    // 6. Select primary detection deterministically
    TonalDetectionFeature? primaryDet;
    if (finalDetections.isNotEmpty) {
      if (userPinnedHz != null) {
        for (final det in finalDetections) {
          if (det.allInvolvedBandsHz.any((b) => (b - userPinnedHz).abs() < 0.01)) {
            primaryDet = det;
            break;
          }
        }
      }

      if (primaryDet == null) {
        // Sort by margin (descending), then level (descending), then frequency (ascending)
        final sorted = List<TonalDetectionFeature>.from(finalDetections)
          ..sort((a, b) {
            final marginComp = b.marginDb.compareTo(a.marginDb);
            if (marginComp != 0) return marginComp;
            final lvlComp = b.primaryLevelDb.compareTo(a.primaryLevelDb);
            if (lvlComp != 0) return lvlComp;
            return a.primaryHz.compareTo(b.primaryHz);
          });
        primaryDet = sorted.first;
      }
    }

    final overallStatus = finalDetections.isNotEmpty
        ? TonalAnalysisStatus.detected
        : (assessedCount > 0 ? TonalAnalysisStatus.notDetected : TonalAnalysisStatus.insufficientData);

    return TonalAnalysisResult(
      methodId: config.methodId,
      profileId: config.profileId,
      profileLabel: config.profileLabel,
      status: overallStatus,
      detections: finalDetections,
      detectedBandsHz: detectedBandsHz,
      primaryDetection: primaryDet,
      candidateResults: candidateResults,
      warnings: generalWarnings,
      isPreliminaryLive: true,
      timestamp: now,
      weighting: weighting,
      assessedCount: assessedCount,
      unassessedCount: unassessedCount,
    );
  }

  /// Determines candidate eligibility based on frequency range of the method.
  static bool _isEligibleCandidate(double hz, TonalMethodConfig config) {
    if (config.isCustomized) {
      if (hz == 0.8) return config.includeInfrasound0p8;
      return config.getThresholdForBand(hz) != null;
    }

    switch (config.methodId) {
      case TonalMethodId.ceaExtendedIso:
        if (hz == 0.8) return config.includeInfrasound0p8;
        return hz >= 1.0 && hz <= 20000.0;

      case TonalMethodId.isoAnnexK:
        if (config.profileId == TonalProfileId.referencePreset) {
          return hz >= 25.0 && hz <= 10000.0;
        }
        return hz >= 20.0 && hz <= 20000.0;

      case TonalMethodId.enhancedIsoCirrus:
        return hz >= 6.3 && hz <= 20000.0;

      case TonalMethodId.bs4142AnnexC:
        if (config.profileId == TonalProfileId.referencePreset) {
          return hz >= 25.0 && hz <= 10000.0;
        }
        return hz >= 20.0 && hz <= 20000.0;

      case TonalMethodId.frenchMarkedTonality:
        if (config.profileId == TonalProfileId.referencePreset) {
          return hz >= 50.0 && hz <= 8000.0;
        }
        return hz >= 31.5 && hz <= 10000.0;
    }
  }

  /// Evaluates standard single-band candidates (Methods 1, 2, 3 Path A, 4).
  static void _evaluateStandardCandidate({
    required int i,
    required List<_ParsedBand> parsedBands,
    required _ParsedBand band,
    required double threshold,
    required TonalMethodConfig config,
    required Map<double, TonalCandidateResult> candidateResults,
    required List<TonalDetectionFeature> singleDetections,
    required void Function() onAssessed,
    required void Function() onUnassessed,
  }) {
    final isFirstBand = i == 0;
    final isLastBand = i == parsedBands.length - 1;

    // Check if endpoint one-neighbour comparison applies
    if (isFirstBand || isLastBand) {
      if (!config.allowEndpointSingleNeighbor) {
        candidateResults[band.nominalHz] = TonalCandidateResult(
          nominalHz: band.nominalHz,
          levelDb: band.levelDb,
          status: TonalCandidateStatus.notAssessable,
          reason: 'At measured spectrum boundary; method requires two neighbours',
        );
        onUnassessed();
        return;
      }

      // One-neighbour check at physical spectrum endpoint
      final neighbor = isFirstBand ? parsedBands[1] : parsedBands[i - 1];
      if (!_areCanonicallyAdjacent(band, neighbor) || !neighbor.isValid) {
        candidateResults[band.nominalHz] = TonalCandidateResult(
          nominalHz: band.nominalHz,
          levelDb: band.levelDb,
          status: TonalCandidateStatus.notAssessable,
          reason: 'Adjacent physical neighbour missing or invalid',
        );
        onUnassessed();
        return;
      }

      final gap = band.levelDb - neighbor.levelDb;
      final passed = gap >= threshold;
      final margin = gap - threshold;

      final res = TonalCandidateResult(
        nominalHz: band.nominalHz,
        levelDb: band.levelDb,
        status: passed ? TonalCandidateStatus.detected : TonalCandidateStatus.notDetected,
        thresholdDb: threshold,
        lowerNeighborHz: isLastBand ? [neighbor.nominalHz] : const [],
        lowerNeighborLevels: isLastBand ? [neighbor.levelDb] : const [],
        upperNeighborHz: isFirstBand ? [neighbor.nominalHz] : const [],
        upperNeighborLevels: isFirstBand ? [neighbor.levelDb] : const [],
        gapsDb: [gap],
        minGapDb: gap,
        marginDb: margin,
        specialRule: 'Endpoint — one neighbour (custom)',
      );
      candidateResults[band.nominalHz] = res;
      onAssessed();

      if (passed) {
        singleDetections.add(TonalDetectionFeature(
          featureType: TonalFeatureType.singleBand,
          primaryHz: band.nominalHz,
          primaryLevelDb: band.levelDb,
          allInvolvedBandsHz: [band.nominalHz],
          thresholdDb: threshold,
          minGapDb: gap,
          marginDb: margin,
          lowerNeighborHz: isLastBand ? [neighbor.nominalHz] : const [],
          lowerNeighborLevels: isLastBand ? [neighbor.levelDb] : const [],
          upperNeighborHz: isFirstBand ? [neighbor.nominalHz] : const [],
          upperNeighborLevels: isFirstBand ? [neighbor.levelDb] : const [],
          gapsDb: [gap],
          specialRule: 'Endpoint — one neighbour (custom)',
        ));
      }
      return;
    }

    // Interior candidate: requires both adjacent physical neighbours (i-1 and i+1)
    final lower = parsedBands[i - 1];
    final upper = parsedBands[i + 1];

    if (!_areCanonicallyAdjacent(lower, band) || !_areCanonicallyAdjacent(band, upper)) {
      candidateResults[band.nominalHz] = TonalCandidateResult(
        nominalHz: band.nominalHz,
        levelDb: band.levelDb,
        status: TonalCandidateStatus.notAssessable,
        reason: 'Missing true adjacent 1/3-octave neighbour in measured spectrum (cannot skip gaps)',
      );
      onUnassessed();
      return;
    }

    if (!lower.isValid || !upper.isValid) {
      candidateResults[band.nominalHz] = TonalCandidateResult(
        nominalHz: band.nominalHz,
        levelDb: band.levelDb,
        status: TonalCandidateStatus.notAssessable,
        reason: 'Adjacent neighbour level is invalid or below measurement range',
      );
      onUnassessed();
      return;
    }

    final gapLower = band.levelDb - lower.levelDb;
    final gapUpper = band.levelDb - upper.levelDb;
    final minGap = min(gapLower, gapUpper);
    final passed = gapLower >= threshold && gapUpper >= threshold;
    final margin = minGap - threshold;

    final res = TonalCandidateResult(
      nominalHz: band.nominalHz,
      levelDb: band.levelDb,
      status: passed ? TonalCandidateStatus.detected : TonalCandidateStatus.notDetected,
      thresholdDb: threshold,
      lowerNeighborHz: [lower.nominalHz],
      lowerNeighborLevels: [lower.levelDb],
      upperNeighborHz: [upper.nominalHz],
      upperNeighborLevels: [upper.levelDb],
      gapsDb: [gapLower, gapUpper],
      minGapDb: minGap,
      marginDb: margin,
    );
    candidateResults[band.nominalHz] = res;
    onAssessed();

    if (passed) {
      singleDetections.add(TonalDetectionFeature(
        featureType: TonalFeatureType.singleBand,
        primaryHz: band.nominalHz,
        primaryLevelDb: band.levelDb,
        allInvolvedBandsHz: [band.nominalHz],
        thresholdDb: threshold,
        minGapDb: minGap,
        marginDb: margin,
        lowerNeighborHz: [lower.nominalHz],
        lowerNeighborLevels: [lower.levelDb],
        upperNeighborHz: [upper.nominalHz],
        upperNeighborLevels: [upper.levelDb],
        gapsDb: [gapLower, gapUpper],
      ));
    }
  }

  /// Evaluates French Marked Tonality (NF S 31-010) candidate: requires 4 neighbours (2 lower, 2 higher).
  static void _evaluateFrenchCandidate({
    required int i,
    required List<_ParsedBand> parsedBands,
    required _ParsedBand band,
    required double threshold,
    required Map<double, TonalCandidateResult> candidateResults,
    required List<TonalDetectionFeature> singleDetections,
    required void Function() onAssessed,
    required void Function() onUnassessed,
  }) {
    if (i < 2 || i >= parsedBands.length - 2) {
      candidateResults[band.nominalHz] = TonalCandidateResult(
        nominalHz: band.nominalHz,
        levelDb: band.levelDb,
        status: TonalCandidateStatus.notAssessable,
        reason: 'Requires four neighbours (2 lower and 2 higher); insufficient spectral span',
      );
      onUnassessed();
      return;
    }

    final bMinus2 = parsedBands[i - 2];
    final bMinus1 = parsedBands[i - 1];
    final bPlus1 = parsedBands[i + 1];
    final bPlus2 = parsedBands[i + 2];

    // Verify canonical consecutive adjacency
    if (!_areCanonicallyAdjacent(bMinus2, bMinus1) ||
        !_areCanonicallyAdjacent(bMinus1, band) ||
        !_areCanonicallyAdjacent(band, bPlus1) ||
        !_areCanonicallyAdjacent(bPlus1, bPlus2)) {
      candidateResults[band.nominalHz] = TonalCandidateResult(
        nominalHz: band.nominalHz,
        levelDb: band.levelDb,
        status: TonalCandidateStatus.notAssessable,
        reason: 'Missing required adjacent 1/3-octave neighbour; French rule forbids skipping',
      );
      onUnassessed();
      return;
    }

    if (!bMinus2.isValid || !bMinus1.isValid || !bPlus1.isValid || !bPlus2.isValid) {
      candidateResults[band.nominalHz] = TonalCandidateResult(
        nominalHz: band.nominalHz,
        levelDb: band.levelDb,
        status: TonalCandidateStatus.notAssessable,
        reason: 'One or more of the 4 required neighbours is invalid',
      );
      onUnassessed();
      return;
    }

    final dMinus2 = band.levelDb - bMinus2.levelDb;
    final dMinus1 = band.levelDb - bMinus1.levelDb;
    final dPlus1 = band.levelDb - bPlus1.levelDb;
    final dPlus2 = band.levelDb - bPlus2.levelDb;

    final minGap = min(min(dMinus2, dMinus1), min(dPlus1, dPlus2));
    final passed = minGap >= threshold;
    final margin = minGap - threshold;

    final res = TonalCandidateResult(
      nominalHz: band.nominalHz,
      levelDb: band.levelDb,
      status: passed ? TonalCandidateStatus.detected : TonalCandidateStatus.notDetected,
      thresholdDb: threshold,
      lowerNeighborHz: [bMinus2.nominalHz, bMinus1.nominalHz],
      lowerNeighborLevels: [bMinus2.levelDb, bMinus1.levelDb],
      upperNeighborHz: [bPlus1.nominalHz, bPlus2.nominalHz],
      upperNeighborLevels: [bPlus1.levelDb, bPlus2.levelDb],
      gapsDb: [dMinus2, dMinus1, dPlus1, dPlus2],
      minGapDb: minGap,
      marginDb: margin,
      specialRule: 'French 4-neighbour comparison (NF S 31-010)',
    );
    candidateResults[band.nominalHz] = res;
    onAssessed();

    if (passed) {
      singleDetections.add(TonalDetectionFeature(
        featureType: TonalFeatureType.singleBand,
        primaryHz: band.nominalHz,
        primaryLevelDb: band.levelDb,
        allInvolvedBandsHz: [band.nominalHz],
        thresholdDb: threshold,
        minGapDb: minGap,
        marginDb: margin,
        lowerNeighborHz: [bMinus2.nominalHz, bMinus1.nominalHz],
        lowerNeighborLevels: [bMinus2.levelDb, bMinus1.levelDb],
        upperNeighborHz: [bPlus1.nominalHz, bPlus2.nominalHz],
        upperNeighborLevels: [bPlus1.levelDb, bPlus2.levelDb],
        gapsDb: [dMinus2, dMinus1, dPlus1, dPlus2],
        specialRule: 'French 4-neighbour rule',
      ));
    }
  }

  /// Evaluates Method 3 Cirrus-Inspired Two-Band Shared Peak (Path B).
  static List<TonalDetectionFeature> _evaluateCirrusPairedPeaks({
    required List<_ParsedBand> parsedBands,
    required TonalMethodConfig config,
    required List<TonalDetectionFeature> singleDetections,
  }) {
    final pairedFeatures = <TonalDetectionFeature>[];

    for (int i = 1; i < parsedBands.length - 2; i++) {
      final left = parsedBands[i];
      final right = parsedBands[i + 1];

      if (!_areCanonicallyAdjacent(left, right)) continue;
      if (!left.isValid || !right.isValid) continue;

      // Require level difference <= pairDifferenceMaxDb (default 3.0 dB)
      final pairDiff = (left.levelDb - right.levelDb).abs();
      if (pairDiff > config.pairDifferenceMaxDb) continue;

      // Outer neighbours: i-1 and i+2
      final outerLeft = parsedBands[i - 1];
      final outerRight = parsedBands[i + 2];

      if (!_areCanonicallyAdjacent(outerLeft, left) || !_areCanonicallyAdjacent(right, outerRight)) {
        continue;
      }
      if (!outerLeft.isValid || !outerRight.isValid) continue;

      final tLeft = config.getThresholdForBand(left.nominalHz);
      final tRight = config.getThresholdForBand(right.nominalHz);
      if (tLeft == null || tRight == null) continue;

      final d1 = left.levelDb - outerLeft.levelDb;
      final d2 = right.levelDb - outerRight.levelDb;

      if (d1 >= tLeft && d2 >= tRight) {
        final margin1 = d1 - tLeft;
        final margin2 = d2 - tRight;
        final minMargin = min(margin1, margin2);
        final minGap = min(d1, d2);

        final isLeftPrimary = left.levelDb > right.levelDb ||
            (left.levelDb == right.levelDb && left.nominalHz <= right.nominalHz);
        final primary = isLeftPrimary ? left : right;
        final supporting = isLeftPrimary ? right : left;

        pairedFeatures.add(TonalDetectionFeature(
          featureType: TonalFeatureType.pairedPeak,
          primaryHz: primary.nominalHz,
          primaryLevelDb: primary.levelDb,
          supportingHz: supporting.nominalHz,
          supportingLevelDb: supporting.levelDb,
          allInvolvedBandsHz: [left.nominalHz, right.nominalHz],
          thresholdDb: min(tLeft, tRight),
          minGapDb: minGap,
          marginDb: minMargin,
          lowerNeighborHz: [outerLeft.nominalHz],
          lowerNeighborLevels: [outerLeft.levelDb],
          upperNeighborHz: [outerRight.nominalHz],
          upperNeighborLevels: [outerRight.levelDb],
          gapsDb: [d1, d2],
          specialRule: 'Cirrus-inspired two-band shared peak (diff: ${pairDiff.toStringAsFixed(1)} dB)',
        ));
      }
    }

    return pairedFeatures;
  }

  /// Merges single-band and paired-band detections, deduplicating overlaps.
  static List<TonalDetectionFeature> _mergeAndDeduplicateDetections({
    required List<TonalDetectionFeature> singleDetections,
    required List<TonalDetectionFeature> pairedDetections,
  }) {
    if (pairedDetections.isEmpty) return singleDetections;

    final result = <TonalDetectionFeature>[];
    final pairedBands = <double>{};

    // Sort paired features by margin descending to resolve pair collisions
    final sortedPairs = List<TonalDetectionFeature>.from(pairedDetections)
      ..sort((a, b) => b.marginDb.compareTo(a.marginDb));

    for (final pair in sortedPairs) {
      if (pair.allInvolvedBandsHz.any(pairedBands.contains)) {
        continue; // Skip overlapping pair candidate
      }
      pairedBands.addAll(pair.allInvolvedBandsHz);
      result.add(pair);
    }

    // Keep single detections that do not belong to an already detected pair
    for (final s in singleDetections) {
      if (!pairedBands.contains(s.primaryHz)) {
        result.add(s);
      }
    }

    return result;
  }

  static int _findCanonicalIndex(double hz) {
    for (int i = 0; i < TonalFrequencies.canonicalNominalHz.length; i++) {
      if ((TonalFrequencies.canonicalNominalHz[i] - hz).abs() < 0.01) {
        return i;
      }
    }
    return -1;
  }

  static bool _areCanonicallyAdjacent(_ParsedBand a, _ParsedBand b) {
    if (a.canonicalIndex < 0 || b.canonicalIndex < 0) {
      return (a.index - b.index).abs() == 1;
    }
    return (a.canonicalIndex - b.canonicalIndex).abs() == 1;
  }
}

class _ParsedBand {
  final int index;
  final String label;
  final double nominalHz;
  final double levelDb;
  final bool isValid;
  final int canonicalIndex;

  const _ParsedBand({
    required this.index,
    required this.label,
    required this.nominalHz,
    required this.levelDb,
    required this.isValid,
    required this.canonicalIndex,
  });
}
