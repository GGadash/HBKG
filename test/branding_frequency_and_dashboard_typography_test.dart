import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/features/dashboard/widgets/dashboard_parameter_dialog.dart';
import 'package:hbkg/core/models/acoustic_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Branding, Frequency Inversion Border & Default Weighting Settings Tests', () {
    test('AppState initializes default frequency weightings to all 3 enabled (Z, C, A)', () {
      final appState = AppState(sessionManager: SessionManager());
      expect(appState.defaultWeightZ, isTrue);
      expect(appState.defaultWeightC, isTrue);
      expect(appState.defaultWeightA, isTrue);
      expect(appState.showInversionBorder, isTrue);
    });

    test('AppState enforces at least one frequency weighting remains selected', () {
      final appState = AppState(sessionManager: SessionManager());

      // Attempt to disable all three
      appState.setDefaultFrequencyWeightings(z: false, c: false, a: false);

      // Should reject disabling all three, keeping previous valid state
      expect(appState.defaultWeightZ || appState.defaultWeightC || appState.defaultWeightA, isTrue);

      // Successfully uncheck Z and C, leaving A
      appState.setDefaultFrequencyWeightings(z: false, c: false, a: true);
      expect(appState.defaultWeightZ, isFalse);
      expect(appState.defaultWeightC, isFalse);
      expect(appState.defaultWeightA, isTrue);

      // Now unchecking A as well should be rejected because at least one is required
      appState.setDefaultFrequencyWeightings(a: false);
      expect(appState.defaultWeightA, isTrue);
    });

    test('AppState toggles and persists showInversionBorder', () {
      final appState = AppState(sessionManager: SessionManager());
      expect(appState.showInversionBorder, isTrue);

      appState.setShowInversionBorder(false);
      expect(appState.showInversionBorder, isFalse);

      appState.setShowInversionBorder(true);
      expect(appState.showInversionBorder, isTrue);
    });
  });

  group('Dashboard LAFmax/LCFmax Measurement-Mode & Strict Acoustic Logic Tests', () {
    test('Catalog entry resolveParamInfo suppresses LAFmax and LCFmax when not measuring', () {
      final data = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 10,
        laf: 55.4,
        las: 54.0,
        lcf: 58.2,
        lzf: 60.1,
        laeq: 54.0,
        lceq: 57.0,
        lzeq: 59.0,
        lcpeak: 75.0,
        lzpeak: 78.0,
        lafmax: 62.0,
        spectrum13Octave: const [30.0, 32.0, 35.0],
      );

      // When NOT measuring and NO saved measurement is loaded
      final lafMaxIdle = resolveParamInfo('LAFmax (Meas)', data, false, Colors.blue, isMeasuringOrLoaded: false);
      final lcfMaxIdle = resolveParamInfo('LCFmax (Meas)', data, false, Colors.blue, isMeasuringOrLoaded: false);

      expect(lafMaxIdle.$3, equals('---'));
      expect(lcfMaxIdle.$3, equals('---'));

      // When measuring or loaded
      final lafMaxMeasuring = resolveParamInfo('LAFmax (Meas)', data, false, Colors.blue, isMeasuringOrLoaded: true);
      final lcfMaxMeasuring = resolveParamInfo('LCFmax (Meas)', data, false, Colors.blue, isMeasuringOrLoaded: true);

      // Must NOT be '---' and must NOT have arbitrary offset hacks (+1.2 dB)
      expect(lafMaxMeasuring.$3, isNot(equals('---')));
      expect(lcfMaxMeasuring.$3, isNot(equals('---')));
      // Strict acoustic check: LCF should reflect the actual reading, not arbitrary +1.2 dB
      expect(lcfMaxMeasuring.$3, equals('58.2'));
    });

    test('Dashboard default parameters list has 12 entries starting with mobile top 10', () {
      final appState = AppState(sessionManager: SessionManager());
      final expectedTop12 = [
        'LAeq (Total)',
        'LAF10',
        'LAF50',
        'LAF90',
        'LCeq (Total)',
        'LAFmax (Meas)',
        'LAIeq - LAFeq',
        'LCFmax (Meas)',
        'LCFeq - LAFeq',
        'LCpeak (Meas)',
        'LZeq (Total)',
        'LZpeak (Meas)',
      ];

      for (int i = 0; i < expectedTop12.length; i++) {
        expect(appState.dashboardParameterOrder[i], equals(expectedTop12[i]));
      }

      // All 12 should be enabled by default
      for (final param in expectedTop12) {
        expect(appState.dashboardEnabledParameters.contains(param), isTrue);
      }
    });
  });
}
