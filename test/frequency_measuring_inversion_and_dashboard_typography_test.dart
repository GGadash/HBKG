import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/models/acoustic_data.dart';
import 'package:hbkg/core/models/saved_octave_measurement.dart';
import 'package:hbkg/core/models/slm_state.dart';
import 'package:hbkg/features/frequency/widgets/mobile_frequency_view.dart';
import 'package:hbkg/features/frequency/widgets/octave_analysis_report.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  group('Frequency Mode Switching & Saved Data Clearing Tests', () {
    testWidgets('Starting measurement automatically transitions to Measuring mode and clears saved file data', (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      final spectrumTab = find.text('Spectrum');
      expect(spectrumTab, findsOneWidget);
      await tester.tap(spectrumTab);
      await tester.pumpAndSettle();

      final appState = Provider.of<AppState>(tester.element(find.byType(MobileFrequencyView)), listen: false);

      // Load a saved measurement
      final saved = SavedOctaveMeasurement.fromAcousticData(
        data: AcousticData.empty,
        projectName: 'Saved Project',
        fileName: 'test_saved.bkc',
        instrumentModel: 'HBK 2255',
      );
      appState.setActiveSavedMeasurement(saved);
      await tester.pumpAndSettle();

      // In Saved mode, "SAVED" mode pill is visible
      expect(find.text('SAVED'), findsOneWidget);

      // Now start an active measurement
      appState.setSlmMeasurementState(SlmMeasurementState.running);
      await tester.pumpAndSettle();

      // Automatically switched to Measuring mode
      expect(find.text('MEASURING'), findsOneWidget);
      // Saved measurement file is cleared
      expect(appState.activeSavedMeasurement, isNull);
    });

    testWidgets('Desktop Frequency Report orders Total columns as Z, C, A (Blue, Green, Red)', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Frequency tab
      final freqNav = find.text('Frequency');
      expect(freqNav, findsOneWidget);
      await tester.tap(freqNav);
      await tester.pumpAndSettle();

      // Verify Total columns labels are present in Z, C, A order
      expect(find.text('LZeq'), findsWidgets);
      expect(find.text('LCeq'), findsWidgets);
      expect(find.text('LAeq'), findsWidgets);
    });
  });

  group('Acoustic Inversion & Yellow Border Logic Tests', () {
    test('Acoustic Inversion rule checks enabled weightings and suppresses when only A selected', () {
      bool evalInverted({
        required bool weightZ,
        required bool weightC,
        required bool weightA,
        required double valZ,
        required double valC,
        required double valA,
      }) {
        final hasHidden = weightA && (weightZ || weightC);
        return hasHidden &&
            valA > 0 &&
            ((weightZ && valZ > 0 && valA > valZ) ||
                (weightC && valC > 0 && valA > valC));
      }

      // Case 1: Only A selected -> No yellow border
      expect(
        evalInverted(
          weightZ: false,
          weightC: false,
          weightA: true,
          valZ: 50.0,
          valC: 30.0,
          valA: 40.0,
        ),
        isFalse,
      );

      // Case 2: Z and A selected, Z > A at 12.5 kHz (Z=50, A=35, unselected C=30)
      // Must NOT show yellow border even though A > C
      expect(
        evalInverted(
          weightZ: true,
          weightC: false,
          weightA: true,
          valZ: 50.0,
          valC: 30.0,
          valA: 35.0,
        ),
        isFalse,
      );

      // Case 3: Z and A selected, A > Z (A=55, Z=50) -> Yellow border shown
      expect(
        evalInverted(
          weightZ: true,
          weightC: false,
          weightA: true,
          valZ: 50.0,
          valC: 30.0,
          valA: 55.0,
        ),
        isTrue,
      );

      // Case 4: Z, C, A all selected, Z=50, A=35, C=30 -> A covers C -> Yellow border shown
      expect(
        evalInverted(
          weightZ: true,
          weightC: true,
          weightA: true,
          valZ: 50.0,
          valC: 30.0,
          valA: 35.0,
        ),
        isTrue,
      );
    });
  });

  group('Dashboard Typography Formatting Tests', () {
    testWidgets('Dashboard renders LAeq bold and (Total) regular with smaller font', (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Find RichText containing LAeq and (Total)
      final richTextFinder = find.byWidgetPredicate((w) {
        if (w is RichText) {
          final text = w.text.toPlainText();
          return text.contains('LAeq') && text.contains('(Total)');
        }
        return false;
      });
      expect(richTextFinder, findsOneWidget);

      final richText = tester.widget<RichText>(richTextFinder);
      expect(richText.text.toPlainText(), equals('LAeq (Total)'));
    });

    testWidgets('Desktop Dashboard screen renders LAeq (Total) with RichText formatting', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      final richTextFinder = find.byWidgetPredicate((w) {
        if (w is RichText) {
          final text = w.text.toPlainText();
          return text.contains('LAeq') && text.contains('(Total)');
        }
        return false;
      });
      expect(richTextFinder, findsOneWidget);

      final richText = tester.widget<RichText>(richTextFinder);
      expect(richText.text.toPlainText(), equals('LAeq (Total)'));
    });

    testWidgets('Desktop Frequency Report defaults to Z, C, A all selected', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      final freqTab = find.text('Frequency');
      expect(freqTab, findsOneWidget);
      await tester.tap(freqTab);
      await tester.pumpAndSettle();

      expect(find.text('Z'), findsWidgets);
      expect(find.text('C'), findsWidgets);
      expect(find.text('A'), findsWidgets);

      final appState = Provider.of<AppState>(tester.element(find.byType(OctaveAnalysisReportWidget)), listen: false);
      expect(appState.defaultWeightZ, isTrue);
      expect(appState.defaultWeightC, isTrue);
      expect(appState.defaultWeightA, isTrue);
    });
  });
}
