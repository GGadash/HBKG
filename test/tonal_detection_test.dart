import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/models/tonal_detection_models.dart';
import 'package:hbkg/core/services/tonal_detection_engine.dart';

void main() {
  group('Tonal Detection Test Vectors (T01 - T42)', () {
    test('T01: App fresh install defaults to Method 1 Balanced LF', () {
      final config = TonalMethodConfig.createDefault();
      expect(config.methodId, equals(TonalMethodId.ceaExtendedIso));
      expect(config.profileId, equals(TonalProfileId.ceaBalancedLf));
      expect(config.profileLabel, contains('Balanced Low-Frequency (Recommended)'));
      expect(config.allowEndpointSingleNeighbor, isTrue);

      // Verify default thresholds
      expect(config.getThresholdForBand(1.0), equals(25.0));
      expect(config.getThresholdForBand(5.0), equals(25.0));
      expect(config.getThresholdForBand(6.3), equals(20.0));
      expect(config.getThresholdForBand(20.0), equals(20.0));
      expect(config.getThresholdForBand(25.0), equals(15.0));
      expect(config.getThresholdForBand(125.0), equals(15.0));
      expect(config.getThresholdForBand(160.0), equals(8.0));
      expect(config.getThresholdForBand(400.0), equals(8.0));
      expect(config.getThresholdForBand(1000.0), equals(5.0));
      expect(config.getThresholdForBand(20000.0), equals(5.0));
    });

    test('T02: Method 1 default at 1 Hz endpoint: L(1)=68, L(1.25)=40', () {
      final config = TonalMethodConfig.createDefault();
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['1', '1.25', '1.6', '2'],
        levels: [68.0, 40.0, 38.0, 35.0],
        config: config,
      );

      expect(result.status, equals(TonalAnalysisStatus.detected));
      expect(result.detectedBandsHz, contains(1.0));
      final det = result.detections.firstWhere((d) => d.primaryHz == 1.0);
      expect(det.minGapDb, equals(28.0));
      expect(det.thresholdDb, equals(25.0));
      expect(det.marginDb, equals(3.0));
      expect(det.specialRule, contains('Endpoint'));
      expect(result.warnings.any((w) => w.contains('infrasound')), isTrue);
    });

    test('T03: Method 1 at 20 kHz endpoint: L(20k)=71, L(16k)=65', () {
      final config = TonalMethodConfig.createDefault();
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['10k', '12.5k', '16k', '20k'],
        levels: [50.0, 52.0, 65.0, 71.0],
        config: config,
      );

      expect(result.status, equals(TonalAnalysisStatus.detected));
      expect(result.detectedBandsHz, contains(20000.0));
      final det = result.detections.firstWhere((d) => d.primaryHz == 20000.0);
      expect(det.minGapDb, equals(6.0));
      expect(det.thresholdDb, equals(5.0));
      expect(det.marginDb, equals(1.0));
    });

    test('T04: Method 1 isolated 100 Hz and 1000 Hz peaks both pass simultaneously', () {
      final config = TonalMethodConfig.createDefault();
      final labels = [
        '63', '80', '100', '125', '160',
        '500', '630', '800', '1k', '1.25k', '1.6k'
      ];
      final levels = [
        40.0, 42.0, 60.0, 41.0, 40.0,
        45.0, 46.0, 48.0, 65.0, 49.0, 47.0
      ];

      final result = TonalDetectionEngine.analyze(
        frequencyLabels: labels,
        levels: levels,
        config: config,
      );

      expect(result.status, equals(TonalAnalysisStatus.detected));
      expect(result.detections.length, equals(2));
      expect(result.detectedBandsHz, containsAll([100.0, 1000.0]));
    });

    test('T05: Method 1: only one valid measured band returns INSUFFICIENT_DATA', () {
      final config = TonalMethodConfig.createDefault();
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['1k'],
        levels: [70.0],
        config: config,
      );

      expect(result.status, equals(TonalAnalysisStatus.insufficientData));
      expect(result.detections, isEmpty);
    });

    test('T06: ISO Reference: 800=51, 1000=63, 1250=53 detects 1000 Hz', () {
      final config = TonalMethodConfig.createForMethod(TonalMethodId.isoAnnexK);
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['630', '800', '1k', '1.25k', '1.6k'],
        levels: [50.0, 51.0, 63.0, 53.0, 50.0],
        config: config,
      );

      expect(result.status, equals(TonalAnalysisStatus.detected));
      expect(result.detectedBandsHz, contains(1000.0));
      final cand = result.getResultForBand(1000.0);
      expect(cand, isNotNull);
      expect(cand!.minGapDb, equals(10.0));
      expect(cand.thresholdDb, equals(5.0));
    });

    test('T07: ISO Reference: 25 Hz candidate measured but 20 Hz neighbour missing', () {
      final config = TonalMethodConfig.createForMethod(TonalMethodId.isoAnnexK);
      // Spectrum starts at 25 Hz, so 20 Hz is missing
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['25', '31.5', '40'],
        levels: [60.0, 40.0, 39.0],
        config: config,
      );

      final cand = result.getResultForBand(25.0);
      expect(cand, isNotNull);
      expect(cand!.status, equals(TonalCandidateStatus.notAssessable));
      expect(result.detectedBandsHz, isEmpty);
    });

    test('T08: ISO Reference: candidate at 12.5 kHz is excluded (>10 kHz)', () {
      final config = TonalMethodConfig.createForMethod(TonalMethodId.isoAnnexK);
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['8k', '10k', '12.5k', '16k'],
        levels: [40.0, 42.0, 65.0, 40.0],
        config: config,
      );

      final cand = result.getResultForBand(12500.0);
      expect(cand, isNotNull);
      expect(cand!.status, equals(TonalCandidateStatus.excluded));
      expect(result.detectedBandsHz, isEmpty);
    });

    test('T09: Cirrus-inspired: 800=50, 1000=62, 1250=61, 1600=49 emits one paired peak', () {
      final config = TonalMethodConfig.createForMethod(TonalMethodId.enhancedIsoCirrus);
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['800', '1k', '1.25k', '1.6k'],
        levels: [50.0, 62.0, 61.0, 49.0],
        config: config,
      );

      expect(result.status, equals(TonalAnalysisStatus.detected));
      expect(result.detections.length, equals(1));
      final det = result.detections.first;
      expect(det.isPairedPeak, isTrue);
      expect(det.primaryHz, equals(1000.0));
      expect(det.supportingHz, equals(1250.0));
      expect(det.allInvolvedBandsHz, containsAll([1000.0, 1250.0]));
      expect(result.detectedBandsHz, containsAll([1000.0, 1250.0]));
    });

    test('T10 & T11: Cirrus-inspired pair difference <= 3.0 passes, 3.1 fails pair', () {
      final config = TonalMethodConfig.createForMethod(TonalMethodId.enhancedIsoCirrus);

      // T10: diff = 3.0 dB -> Passes Path B
      final res3p0 = TonalDetectionEngine.analyze(
        frequencyLabels: ['800', '1k', '1.25k', '1.6k'],
        levels: [50.0, 62.0, 59.0, 49.0], // 62 - 59 = 3.0 dB
        config: config,
      );
      expect(res3p0.detections.any((d) => d.isPairedPeak), isTrue);

      // T11: diff = 3.1 dB -> Fails Path B
      final res3p1 = TonalDetectionEngine.analyze(
        frequencyLabels: ['800', '1k', '1.25k', '1.6k'],
        levels: [50.0, 62.0, 58.9, 49.0], // 62 - 58.9 = 3.1 dB
        config: config,
      );
      expect(res3p1.detections.any((d) => d.isPairedPeak), isFalse);
    });

    test('T12: BS 4142 Annex C tone detection adds advisory +6 dB note without altering levels', () {
      final config = TonalMethodConfig.createForMethod(TonalMethodId.bs4142AnnexC);
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['800', '1k', '1.25k'],
        levels: [50.0, 62.0, 50.0],
        config: config,
      );

      expect(result.status, equals(TonalAnalysisStatus.detected));
      expect(result.warnings.any((w) => w.contains('Potential BS 4142 tonal correction: +6 dB')), isTrue);
      final cand = result.getResultForBand(1000.0);
      expect(cand!.levelDb, equals(62.0)); // Exact measured dB preserved!
    });

    test('T13 & T14: French Marked Tonality 4-neighbour check and preliminary status', () {
      final config = TonalMethodConfig.createForMethod(TonalMethodId.frenchMarkedTonality);
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['630', '800', '1k', '1.25k', '1.6k'],
        levels: [49.0, 51.0, 63.0, 53.0, 50.0],
        config: config,
        integrationDuration: const Duration(seconds: 8), // < 10 s
      );

      expect(result.status, equals(TonalAnalysisStatus.detected));
      expect(result.detectedBandsHz, contains(1000.0));
      final cand = result.getResultForBand(1000.0);
      expect(cand!.minGapDb, equals(10.0));
      expect(cand.gapsDb, containsAll([14.0, 12.0, 10.0, 13.0]));
      expect(result.warnings.any((w) => w.contains('preliminary')), isTrue);
    });

    test('T15: French method fails if 2nd neighbour missing', () {
      final config = TonalMethodConfig.createForMethod(TonalMethodId.frenchMarkedTonality);
      // 1k only has 1 lower neighbour (800)
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['800', '1k', '1.25k', '1.6k'],
        levels: [51.0, 63.0, 53.0, 50.0],
        config: config,
      );

      final cand = result.getResultForBand(1000.0);
      expect(cand!.status, equals(TonalCandidateStatus.notAssessable));
    });

    test('T16: Missing middle band does not skip across gaps', () {
      final config = TonalMethodConfig.createDefault();
      // Skip '800 Hz' between 630 and 1k
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['630', '1k', '1.25k'],
        levels: [40.0, 65.0, 40.0],
        config: config,
      );

      final cand = result.getResultForBand(1000.0);
      expect(cand!.status, equals(TonalCandidateStatus.notAssessable));
    });

    test('T17: Level exactly at threshold passes (>=)', () {
      final config = TonalMethodConfig.createDefault(); // 1k threshold = 5.0 dB
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['800', '1k', '1.25k'],
        levels: [55.0, 60.0, 55.0], // gap is exactly 5.0 dB
        config: config,
      );

      expect(result.status, equals(TonalAnalysisStatus.detected));
      expect(result.detectedBandsHz, contains(1000.0));
    });

    test('T31: Balanced default at 3.15 Hz: L(2.5)=46, L(3.15)=74, L(4)=48', () {
      final config = TonalMethodConfig.createDefault();
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['2.5', '3.15', '4'],
        levels: [46.0, 74.0, 48.0],
        config: config,
      );

      expect(result.status, equals(TonalAnalysisStatus.detected));
      final cand = result.getResultForBand(3.15);
      expect(cand!.minGapDb, equals(26.0));
      expect(cand.thresholdDb, equals(25.0));
      expect(cand.marginDb, equals(1.0));
    });

    test('T32: Balanced default at 8 Hz: L(6.3)=49, L(8)=70, L(10)=48', () {
      final config = TonalMethodConfig.createDefault();
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['6.3', '8', '10'],
        levels: [49.0, 70.0, 48.0],
        config: config,
      );

      expect(result.status, equals(TonalAnalysisStatus.detected));
      final cand = result.getResultForBand(8.0);
      expect(cand!.minGapDb, equals(21.0));
      expect(cand.thresholdDb, equals(20.0));
    });

    test('T33: Balanced default at 20 Hz: L(16)=56, L(20)=77, L(25)=60 is NOT detected', () {
      final config = TonalMethodConfig.createDefault();
      // Candidate 20 Hz has threshold 20 dB.
      // Gap to 25 Hz is 77 - 60 = 17 dB < 20 dB.
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['16', '20', '25'],
        levels: [56.0, 77.0, 60.0],
        config: config,
      );

      final cand = result.getResultForBand(20.0);
      expect(cand!.status, equals(TonalCandidateStatus.notDetected));
      expect(cand.minGapDb, equals(17.0));
      expect(cand.thresholdDb, equals(20.0));
    });

    test('T34: Balanced default at 25 Hz: L(20)=56, L(25)=73, L(31.5)=56 is detected', () {
      final config = TonalMethodConfig.createDefault();
      // Candidate 25 Hz has threshold 15 dB.
      // Gaps: 73 - 56 = 17 dB, 17 dB >= 15 dB.
      final result = TonalDetectionEngine.analyze(
        frequencyLabels: ['20', '25', '31.5'],
        levels: [56.0, 73.0, 56.0],
        config: config,
      );

      expect(result.status, equals(TonalAnalysisStatus.detected));
      final cand = result.getResultForBand(25.0);
      expect(cand!.status, equals(TonalCandidateStatus.detected));
      expect(cand.thresholdDb, equals(15.0));
      expect(cand.minGapDb, equals(17.0));
    });

    test('T35: Exactly 15 nominal bands covering 1 to 25 Hz', () {
      expect(TonalFrequencies.nominal1To25Hz.length, equals(15));
      expect(TonalFrequencies.nominal1To25Hz, equals([
        1.0, 1.25, 1.6, 2.0, 2.5, 3.15, 4.0, 5.0,
        6.3, 8.0, 10.0, 12.5, 16.0, 20.0, 25.0
      ]));
    });

    test('T36: Compare all Method 1 locked profiles', () {
      final p1 = TonalMethodConfig.createForMethod(TonalMethodId.ceaExtendedIso, TonalProfileId.ceaBalancedLf);
      final p2 = TonalMethodConfig.createForMethod(TonalMethodId.ceaExtendedIso, TonalProfileId.ceaCirrusBenchmarkedLf);
      final p3 = TonalMethodConfig.createForMethod(TonalMethodId.ceaExtendedIso, TonalProfileId.ceaSensitiveLf);
      final p4 = TonalMethodConfig.createForMethod(TonalMethodId.ceaExtendedIso, TonalProfileId.ceaHighSelectivityLf);

      // 1-5 Hz / 6.3-20 Hz
      expect(p1.getThresholdForBand(3.15), equals(25.0));
      expect(p1.getThresholdForBand(10.0), equals(20.0));

      expect(p2.getThresholdForBand(3.15), equals(25.0));
      expect(p2.getThresholdForBand(10.0), equals(18.0));

      expect(p3.getThresholdForBand(3.15), equals(20.0));
      expect(p3.getThresholdForBand(10.0), equals(18.0));

      expect(p4.getThresholdForBand(3.15), equals(30.0));
      expect(p4.getThresholdForBand(10.0), equals(25.0));

      // Higher groups identical
      for (final p in [p1, p2, p3, p4]) {
        expect(p.getThresholdForBand(50.0), equals(15.0));
        expect(p.getThresholdForBand(200.0), equals(8.0));
        expect(p.getThresholdForBand(1000.0), equals(5.0));
        expect(p.getThresholdForBand(16000.0), equals(5.0));
      }
    });
    test('T18 & T19: Custom Rule Set allows custom thresholds and cloning', () {
      final builtIn = TonalMethodConfig.createDefault();
      expect(builtIn.isCustomized, isFalse);

      // Clone as custom and edit
      final custom = builtIn.copyWith(
        profileId: TonalProfileId.ceaCustom,
        profileLabel: 'Custom Rule Set — Modified',
        isCustomized: true,
        thresholdGroups: [
          // Give 20 Hz its own 12 dB threshold
          const TonalBandGroup(
            id: 'custom_20hz',
            label: 'Custom 20 Hz',
            nominalBandsHz: [20.0],
            thresholdDb: 12.0,
          ),
          ...builtIn.thresholdGroups.where((g) => g.id != 'infra_6p3_20'),
        ],
      );

      expect(custom.getThresholdForBand(20.0), equals(12.0));
      expect(builtIn.getThresholdForBand(20.0), equals(20.0)); // Builtin unchanged!

      // Re-run T33 spectrum with 12 dB threshold for 20 Hz:
      // L(16)=56, L(20)=77, L(25)=60 -> gap is 17 dB >= 12 dB -> DETECTED!
      final resCustom = TonalDetectionEngine.analyze(
        frequencyLabels: ['16', '20', '25'],
        levels: [56.0, 77.0, 60.0],
        config: custom,
      );
      expect(resCustom.status, equals(TonalAnalysisStatus.detected));
      expect(resCustom.detectedBandsHz, contains(20.0));
    });

    test('T43: Full custom mode dynamic frequency ranges with zero overlaps and zero missing bands', () {
      final config = TonalMethodConfig.createForMethod(
        TonalMethodId.ceaExtendedIso,
        TonalProfileId.ceaCustom,
      );

      final availableBands = config.availableBandsForMethod;
      expect(availableBands.first, equals(1.0));
      expect(availableBands.last, equals(20000.0));

      // Initial state has 6 continuous groups
      expect(config.thresholdGroups.length, equals(6));
      expect(config.thresholdGroups.first.startHz, equals(1.0));
      expect(config.thresholdGroups.last.endHz, equals(20000.0));

      // Test withUpdatedGroupEnd: change Range 1 end from 5.0 Hz to 10.0 Hz
      final updatedEnd = config.withUpdatedGroupEnd(0, 10.0);
      expect(updatedEnd.thresholdGroups[0].startHz, equals(1.0));
      expect(updatedEnd.thresholdGroups[0].endHz, equals(10.0));
      // Range 2 start must strictly follow Range 1's end without gap or overlap!
      expect(updatedEnd.thresholdGroups[1].startHz, equals(12.5));
      expect(updatedEnd.isCustomized, isTrue);

      // Verify no gaps and no overlaps across all bands
      for (int i = 0; i < updatedEnd.thresholdGroups.length - 1; i++) {
        final currentEnd = updatedEnd.thresholdGroups[i].endHz;
        final nextStart = updatedEnd.thresholdGroups[i + 1].startHz;
        final endIdx = availableBands.indexOf(currentEnd);
        final startIdx = availableBands.indexOf(nextStart);
        expect(startIdx, equals(endIdx + 1), reason: 'Next group must start immediately after previous group end');
      }

      // Test withAddedGroup: splits largest group into two
      final addedGroup = updatedEnd.withAddedGroup();
      expect(addedGroup.thresholdGroups.length, equals(7));
      for (int i = 0; i < addedGroup.thresholdGroups.length - 1; i++) {
        final currentEnd = addedGroup.thresholdGroups[i].endHz;
        final nextStart = addedGroup.thresholdGroups[i + 1].startHz;
        final endIdx = availableBands.indexOf(currentEnd);
        final startIdx = availableBands.indexOf(nextStart);
        expect(startIdx, equals(endIdx + 1), reason: 'Zero overlaps and zero gaps after adding group');
      }

      // Test withRemovedGroup: removes group and merges bands cleanly
      final removedGroup = addedGroup.withRemovedGroup(1);
      expect(removedGroup.thresholdGroups.length, equals(6));
      expect(removedGroup.thresholdGroups.first.startHz, equals(1.0));
      expect(removedGroup.thresholdGroups.last.endHz, equals(20000.0));

      // Test withUpdatedGroupThreshold: updates dB amount
      final updatedThresh = removedGroup.withUpdatedGroupThreshold(0, 18.5);
      expect(updatedThresh.thresholdGroups[0].thresholdDb, equals(18.5));
      expect(updatedThresh.getThresholdForBand(1.0), equals(18.5));
    });

    test('T44: Neighbor level and gap helpers report accurate left and right gaps', () {
      // 1. Method 1 (CEA) standard tone
      final config = TonalMethodConfig.createDefault();
      final resultCea = TonalDetectionEngine.analyze(
        frequencyLabels: ['800', '1k', '1.25k'],
        levels: [50.0, 65.0, 52.0],
        config: config,
      );
      expect(resultCea.hasDetections, isTrue);
      final detCea = resultCea.primaryDetection!;
      expect(detCea.primaryHz, equals(1000.0));
      expect(detCea.primaryLevelDb, equals(65.0));
      expect(detCea.leftNeighborHz, equals(800.0));
      expect(detCea.leftNeighborLevelDb, equals(50.0));
      expect(detCea.leftGapDb, closeTo(15.0, 0.01));
      expect(detCea.rightNeighborHz, equals(1250.0));
      expect(detCea.rightNeighborLevelDb, equals(52.0));
      expect(detCea.rightGapDb, closeTo(13.0, 0.01));

      // 2. French Method 5: 4-neighbor check where immediate left is b-1 and immediate right is b+1
      final frenchConfig = TonalMethodConfig.createForMethod(TonalMethodId.frenchMarkedTonality);
      final resultFrench = TonalDetectionEngine.analyze(
        frequencyLabels: ['630', '800', '1k', '1.25k', '1.6k'],
        levels: [48.0, 52.0, 68.0, 55.0, 50.0],
        config: frenchConfig,
      );
      expect(resultFrench.hasDetections, isTrue);
      final detFrench = resultFrench.primaryDetection!;
      expect(detFrench.primaryHz, equals(1000.0));
      expect(detFrench.primaryLevelDb, equals(68.0));
      expect(detFrench.leftNeighborHz, equals(800.0), reason: 'Immediate left neighbor is 800 Hz');
      expect(detFrench.leftNeighborLevelDb, equals(52.0));
      expect(detFrench.leftGapDb, closeTo(16.0, 0.01));
      expect(detFrench.rightNeighborHz, equals(1250.0), reason: 'Immediate right neighbor is 1250 Hz');
      expect(detFrench.rightNeighborLevelDb, equals(55.0));
      expect(detFrench.rightGapDb, closeTo(13.0, 0.01));
    });
  });
}
