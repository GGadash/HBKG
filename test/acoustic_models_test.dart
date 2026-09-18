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
  });
}
