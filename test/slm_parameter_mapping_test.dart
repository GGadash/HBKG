import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/models/acoustic_data.dart';
import 'package:hbkg/features/dashboard/widgets/dashboard_parameter_dialog.dart';
import 'package:hbkg/features/dashboard/widgets/slm_parameter_reference_dialog.dart';

void main() {
  group('HBK 2255 Parameter Specification & Mapping Tests', () {
    test('Master parameter catalog contains comprehensive parameter specs', () {
      expect(kMasterSlmParameterSpecs.isNotEmpty, isTrue);
      expect(kMasterSlmParameterSpecs.length, greaterThanOrEqualTo(25));

      final keys = kMasterSlmParameterSpecs.map((s) => s.key).toSet();
      expect(keys.contains('LAF (250ms)'), isTrue);
      expect(keys.contains('LAS (250ms)'), isTrue);
      expect(keys.contains('LAI (250ms)'), isTrue);
      expect(keys.contains('LCF (250ms)'), isTrue);
      expect(keys.contains('LZF (250ms)'), isTrue);
      expect(keys.contains('LAeq (1s)'), isTrue);
      expect(keys.contains('LCeq (1s)'), isTrue);
      expect(keys.contains('LZeq (1s)'), isTrue);
      expect(keys.contains('LAeq (Total)'), isTrue);
      expect(keys.contains('LCeq (Total)'), isTrue);
      expect(keys.contains('LZeq (Total)'), isTrue);
      expect(keys.contains('LAIeq (Total)'), isTrue);
      expect(keys.contains('LCpeak (1s)'), isTrue);
      expect(keys.contains('LCpeak (Meas)'), isTrue);
      expect(keys.contains('LZpeak (1s)'), isTrue);
      expect(keys.contains('LZpeak (Meas)'), isTrue);
      expect(keys.contains('LAFmax (Meas)'), isTrue);
      expect(keys.contains('LCFmax (Meas)'), isTrue);
      expect(keys.contains('LZFmax (Meas)'), isTrue);
      expect(keys.contains('LAFmin (Meas)'), isTrue);
      expect(keys.contains('LASmax (Meas)'), isTrue);
      expect(keys.contains('LASmin (Meas)'), isTrue);
      expect(keys.contains('LAImax (Meas)'), isTrue);
      expect(keys.contains('LAF10'), isTrue);
      expect(keys.contains('LAF50'), isTrue);
      expect(keys.contains('LAF90'), isTrue);
      expect(keys.contains('LAIeq - LAFeq'), isTrue);
      expect(keys.contains('LCFeq - LAFeq'), isTrue);
    });

    test('Desktop labels provide full complete descriptors while mobile labels provide short terms', () {
      for (final spec in kMasterSlmParameterSpecs) {
        expect(spec.desktopLabel.length, greaterThan(spec.mobileLabel.length),
            reason: 'Desktop descriptor for ${spec.key} must be full and longer than mobile short term');
        // Impulse cadence check: 35ms must not be presented as network cadence
        expect(spec.key.contains('(35ms)'), isFalse);
        expect(spec.desktopLabel.contains('(35ms cadence)'), isFalse);
      }
    });

    test('resolveParamInfo returns full descriptors for Desktop and short terms for Mobile', () {
      final sampleData = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 10,
        laeq: 65.4,
        laeqShort: 64.8,
        laeqMeas: 66.2,
        laf: 63.5,
        las: 62.1,
        lai: 68.9,
        lcf: 71.0,
        lzf: 74.2,
        lcs: 69.5,
        lzs: 73.0,
        lci: 75.1,
        lzi: 78.4,
        lceq: 72.1,
        lzeq: 75.8,
        lcpeak: 88.5,
        lzpeak: 90.0,
        lcpeakCurrent: 85.2,
        lcpeakMeas: 91.4,
        lzpeakCurrent: 89.0,
        lzpeakMeas: 94.6,
        lafmax: 76.5,
        lcfmax: 79.8,
        lzfmax: 82.3,
        lafmin: 44.1,
        lasmax: 72.4,
        lasmin: 47.8,
        laimax: 81.2,
        laieq: 67.5,
        laf10: 68.0,
        laf50: 62.0,
        laf90: 51.0,
      );

      // Desktop checks (isMobile: false - balanced concise descriptors under 30 chars with explicit F, S, I detectors)
      final dTotal = resolveParamInfo('LAeq (Total)', sampleData, false, Colors.blue, isMeasuringOrLoaded: true, isMobile: false);
      expect(dTotal.$2, 'Total (Cumulative) LAFeq');
      expect(dTotal.$3, '66.2');

      final dShort = resolveParamInfo('LAeq (1s)', sampleData, false, Colors.blue, isMobile: false);
      expect(dShort.$2, '1-Second Live LAFeq');
      expect(dShort.$3, '64.8');

      final dFast = resolveParamInfo('LAF (250ms)', sampleData, false, Colors.blue, isMobile: false);
      expect(dFast.$2, 'Fast LAF Level (250ms)');
      expect(dFast.$3, '63.5');

      final dSlow = resolveParamInfo('LAS (250ms)', sampleData, false, Colors.blue, isMobile: false);
      expect(dSlow.$2, 'Slow LAS Level (250ms)');
      expect(dSlow.$3, '62.1');

      final dImpulse = resolveParamInfo('LAI (250ms)', sampleData, false, Colors.blue, isMobile: false);
      expect(dImpulse.$2, 'Impulse LAI Level (250ms)');
      expect(dImpulse.$3, '68.9');

      final dPeak = resolveParamInfo('LCpeak (Meas)', sampleData, false, Colors.blue, isMeasuringOrLoaded: true, isMobile: false);
      expect(dPeak.$2, 'Total (Cumulative) LCpeak');
      expect(dPeak.$3, '91.4');

      final dMaxLas = resolveParamInfo('LASmax (Meas)', sampleData, false, Colors.blue, isMeasuringOrLoaded: true, isMobile: false);
      expect(dMaxLas.$2, 'Total (Cumulative) LASmax');
      expect(dMaxLas.$3, '72.4');

      final dMaxLai = resolveParamInfo('LAImax (Meas)', sampleData, false, Colors.blue, isMeasuringOrLoaded: true, isMobile: false);
      expect(dMaxLai.$2, 'Total (Cumulative) LAImax');
      expect(dMaxLai.$3, '81.2');

      // Mobile checks (isMobile: true)
      final mTotal = resolveParamInfo('LAeq (Total)', sampleData, false, Colors.blue, isMeasuringOrLoaded: true, isMobile: true);
      expect(mTotal.$2, 'Total LAFeq');
      expect(mTotal.$3, '66.2');

      final mShort = resolveParamInfo('LAeq (1s)', sampleData, false, Colors.blue, isMobile: true);
      expect(mShort.$2, '1s LAFeq');
      expect(mShort.$3, '64.8');

      final mFast = resolveParamInfo('LAF (250ms)', sampleData, false, Colors.blue, isMobile: true);
      expect(mFast.$2, 'Fast LAF (250ms)');

      final mSlow = resolveParamInfo('LAS (250ms)', sampleData, false, Colors.blue, isMobile: true);
      expect(mSlow.$2, 'Slow LAS (250ms)');

      final mImpulse = resolveParamInfo('LAI (250ms)', sampleData, false, Colors.blue, isMobile: true);
      expect(mImpulse.$2, 'Impulse LAI (250ms)');

      final mPeak = resolveParamInfo('LCpeak (Meas)', sampleData, false, Colors.blue, isMeasuringOrLoaded: true, isMobile: true);
      expect(mPeak.$2, 'Total LCpeak');

      final mMaxLas = resolveParamInfo('LASmax (Meas)', sampleData, false, Colors.blue, isMeasuringOrLoaded: true, isMobile: true);
      expect(mMaxLas.$2, 'Total LASmax');

      final mMaxLai = resolveParamInfo('LAImax (Meas)', sampleData, false, Colors.blue, isMeasuringOrLoaded: true, isMobile: true);
      expect(mMaxLai.$2, 'Total LAImax');
    });

    test('Idle / stopped state faithfully returns --- for cumulative metrics without synthetic hacks', () {
      final sampleData = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 10,
        laeq: 65.4,
        laeqShort: 64.8,
        laeqMeas: -32768.0,
        laf: 63.5,
        las: 62.1,
        lai: 68.9,
        lcf: 71.0,
        lzf: 74.2,
        lceq: -32768.0,
        lzeq: -32768.0,
        lcpeak: -32768.0,
        lzpeak: -32768.0,
        lcpeakCurrent: 85.2,
        lcpeakMeas: -32768.0,
        lzpeakCurrent: 89.0,
        lzpeakMeas: -32768.0,
        lafmax: -32768.0,
        lcfmax: -32768.0,
        lzfmax: -32768.0,
        lafmin: -32768.0,
        lasmax: -32768.0,
        lasmin: -32768.0,
        laimax: -32768.0,
        laieq: -32768.0,
      );

      // Not measuring and not loaded
      final totalA = resolveParamInfo('LAeq (Total)', sampleData, false, Colors.blue, isMeasuringOrLoaded: false);
      expect(totalA.$3, '---');

      final totalC = resolveParamInfo('LCeq (Total)', sampleData, false, Colors.blue, isMeasuringOrLoaded: false);
      expect(totalC.$3, '---');

      final totalZ = resolveParamInfo('LZeq (Total)', sampleData, false, Colors.blue, isMeasuringOrLoaded: false);
      expect(totalZ.$3, '---');

      final maxPeakC = resolveParamInfo('LCpeak (Meas)', sampleData, false, Colors.blue, isMeasuringOrLoaded: false);
      expect(maxPeakC.$3, '---');

      final maxLaf = resolveParamInfo('LAFmax (Meas)', sampleData, false, Colors.blue, isMeasuringOrLoaded: false);
      expect(maxLaf.$3, '---');

      final maxLas = resolveParamInfo('LASmax (Meas)', sampleData, false, Colors.blue, isMeasuringOrLoaded: false);
      expect(maxLas.$3, '---');

      final maxLai = resolveParamInfo('LAImax (Meas)', sampleData, false, Colors.blue, isMeasuringOrLoaded: false);
      expect(maxLai.$3, '---');
    });
  });
}
