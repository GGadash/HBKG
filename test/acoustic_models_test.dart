import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/constants/app_constants.dart';
import 'package:hbkg/core/models/acoustic_data.dart';
import 'package:hbkg/core/simulation/demo_engine.dart';

void main() {
  group('AcousticData & Frequency Modes Tests', () {
    test('Frequency band definitions match specification', () {
      expect(AcousticData.infraSoundFrequencies.length, equals(44));
      expect(AcousticData.infraSoundFrequencies.first, equals('1'));
      expect(AcousticData.infraSoundFrequencies.last, equals('20k'));

      expect(AcousticData.extendedFrequencies.length, equals(36));
      expect(AcousticData.extendedFrequencies.first, equals('6.3'));
      expect(AcousticData.extendedFrequencies.last, equals('20k'));

      expect(AcousticData.normalFrequencies.length, equals(33));
      expect(AcousticData.normalFrequencies.first, equals('12.5'));
      expect(AcousticData.normalFrequencies.last, equals('20k'));
    });

    test('Derived metrics calculate accurately (LCeq - LAeq and LAIeq - LAFeq)', () {
      final data = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 10.0,
        laf: 65.0,
        las: 64.0,
        lcpeak: 80.0,
        lzpeak: 82.0,
        laeq: 62.0,
        lceq: 68.5,
        lzeq: 70.0,
        lafeq: 62.0,
        laieq: 67.2,
        spectrum13Octave: List.filled(36, 45.0),
      );

      expect(data.lceqMinusLaeq, closeTo(6.5, 0.001));
      expect(data.laieqMinusLafeq, closeTo(5.2, 0.001));
    });

    test('DemoEngine respects FrequencyMode band count', () {
      final engine = DemoEngine();

      engine.setFrequencyMode(FrequencyMode.infraSound);
      final infraSample = engine.generateSample();
      expect(infraSample.spectrum13Octave.length, equals(44));

      engine.setFrequencyMode(FrequencyMode.extended);
      final extendedSample = engine.generateSample();
      expect(extendedSample.spectrum13Octave.length, equals(36));

      engine.setFrequencyMode(FrequencyMode.normal);
      final normalSample = engine.generateSample();
      expect(normalSample.spectrum13Octave.length, equals(33));
    });

    test('DemoEngine defaults to eventBased profile and populates all parameters', () {
      final engine = DemoEngine();
      expect(engine.profile, equals(DemoProfile.eventBased));

      final sample = engine.generateSample();
      expect(sample.isSimulated, isTrue);
      expect(sample.hasLaeq, isTrue);
      expect(sample.hasLceq, isTrue);
      expect(sample.hasLzeq, isTrue);
      expect(sample.hasLaeqMeas, isTrue);
      expect(sample.hasLafmax, isTrue);
      expect(sample.hasLafmin, isTrue);
      expect(sample.hasLaf10, isTrue);
      expect(sample.hasLaf50, isTrue);
      expect(sample.hasLaf90, isTrue);
      expect(sample.laeq, greaterThan(0.0));
      expect(sample.lceq, greaterThan(0.0));
      expect(sample.lzeq, greaterThan(0.0));
      expect(sample.laeqMeas, greaterThan(0.0));
      expect(sample.lafmax, greaterThan(0.0));
      expect(sample.lcfmax, greaterThan(0.0));
      expect(sample.lafmin, greaterThan(0.0));
      expect(sample.lcf, greaterThan(0.0));
      expect(sample.lzf, greaterThan(0.0));
      expect(sample.lcs, greaterThan(0.0));
      expect(sample.lzs, greaterThan(0.0));
      expect(sample.lci, greaterThan(0.0));
      expect(sample.lzi, greaterThan(0.0));
    });

    test('All 7 DemoEngine noise profiles generate acoustically valid spectra and non-empty Leq', () {
      final engine = DemoEngine();
      final profiles = [
        DemoProfile.eventBased,
        DemoProfile.realistic,
        DemoProfile.brownNoise,
        DemoProfile.greyNoise,
        DemoProfile.pinkNoise,
        DemoProfile.blueNoise,
        DemoProfile.whiteNoise,
      ];

      for (final profile in profiles) {
        engine.setProfile(profile);
        expect(engine.profile, equals(profile));
        final sample = engine.generateSample();

        expect(sample.laeq, greaterThan(0.0), reason: 'LAeq must not be empty for $profile');
        expect(sample.lceq, greaterThan(0.0), reason: 'LCeq must not be empty for $profile');
        expect(sample.lzeq, greaterThan(0.0), reason: 'LZeq must not be empty for $profile');
        expect(sample.spectrum13Octave.isNotEmpty, isTrue);

        // Acoustic physics checks
        if (profile == DemoProfile.brownNoise) {
          // Brown noise has deep bass rumble: LCeq - LAeq is strongly positive
          expect(sample.lceqMinusLaeq, greaterThan(10.0));
        } else if (profile == DemoProfile.blueNoise) {
          // Blue noise is high-frequency hiss: spectrum at 10 kHz is higher than 100 Hz
          final spec = sample.spectrum13Octave;
          expect(spec.last, greaterThan(spec.first));
        }
      }
    });

    test('DemoEngine natural profiles peak near 1000 Hz and do not peak at low or high ends', () {
      final engine = DemoEngine();
      final naturalProfiles = [
        DemoProfile.eventBased,
        DemoProfile.realistic,
        DemoProfile.audioPlayback,
      ];

      for (final profile in naturalProfiles) {
        engine.setProfile(profile);
        final sample = engine.generateSample();
        final spec = sample.spectrum13Octave;
        expect(spec.length, equals(36));

        double maxLevel = -1.0;
        int peakIdx = -1;
        for (int i = 0; i < spec.length; i++) {
          if (spec[i] > maxLevel) {
            maxLevel = spec[i];
            peakIdx = i;
          }
        }

        // Band 22 is 1000 Hz (1 kHz). Peak must be centered near 1000 Hz
        // and strictly not at the low ends (6.3 - 40 Hz) or high ends (8k - 20k).
        expect(peakIdx, greaterThanOrEqualTo(16), reason: '$profile peak ($peakIdx) should not be at low end');
        expect(peakIdx, lessThanOrEqualTo(28), reason: '$profile peak ($peakIdx) should not be at high end');
        expect((peakIdx - 22).abs(), lessThanOrEqualTo(6), reason: '$profile peak ($peakIdx) should be near 1000 Hz (index 22)');

        // Infrasound bands (6.3 Hz to 20 Hz) should be lower than peak
        expect(spec[0], lessThan(maxLevel - 3.0), reason: '6.3 Hz band should be below peak');
        expect(spec[5], lessThan(maxLevel - 2.0), reason: '20 Hz band should be below peak');

        // Ultra high bands (20 kHz) should be lower than peak
        expect(spec[35], lessThan(maxLevel - 3.0), reason: '20 kHz band should be below peak');
      }
    });
  });
}
