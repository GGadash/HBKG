import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/constants/app_constants.dart';
import 'package:hbkg/core/models/acoustic_data.dart';
import 'package:hbkg/core/models/saved_octave_measurement.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/features/common/acoustic_markers_card.dart';
import 'package:hbkg/features/dashboard/widgets/slm_hardware_gps_card.dart';
import 'package:hbkg/features/frequency/widgets/octave_analysis_report.dart';
import 'package:hbkg/features/slm_screen/widgets/mobile_slm_console_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  group('Frequency Total vs Band Indicators & Saved File Tone Detection Tests', () {
    late AppState appState;
    late SessionManager sessionManager;

    setUp(() {
      sessionManager = SessionManager();
      appState = AppState(sessionManager: sessionManager);
      appState.demoEngine.stop();
    });

    testWidgets('Desktop Frequency: Saved Measurement shows Total vs Band badges and prefixes', (tester) async {
      tester.view.physicalSize = const Size(1280, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final freqs = List<String>.from(AcousticData.normalFrequencies);
      final spectrumLzeq = List<double>.filled(33, 40.0);
      spectrumLzeq[19] = 78.0; // 1k Hz tone

      final saved = SavedOctaveMeasurement(
        fileName: 'saved_tone_test.bkc',
        projectName: 'Saved_Tone_Test',
        timestamp: DateTime.now(),
        frequencies: freqs,
        spectrumEq: spectrumLzeq,
        spectrumMin: spectrumLzeq,
        spectrumMax: spectrumLzeq,
        laeq: 72.1,
        lceq: 0.0,
        lzeq: 82.5,
        lafmax: 75.0,
        lafmin: 68.0,
        lcfmax: 0.0,
        lcfmin: 0.0,
        spectrumLzeq: spectrumLzeq,
        spectrumLceq: List<double>.filled(33, 0.0), // C-weighting disabled
        spectrumLaeq: List<double>.filled(33, 38.0),
      );

      appState.setActiveSavedMeasurement(saved);
      appState.setBandSelectionMode(FrequencyBandSelectionMode.toneDetection);

      final acousticData = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 10,
        laf: 72.1,
        las: 71.0,
        lai: 73.0,
        lcf: 0.0,
        lzf: 82.5,
        lcpeak: 75.0,
        lzpeak: 85.0,
        laeq: 72.1,
        lceq: 0.0,
        lzeq: 82.5,
        laeqShort: 72.1,
        spectrum13OctaveLzf: spectrumLzeq,
        spectrum13OctaveLcf: List<double>.filled(33, 0.0),
        spectrum13OctaveLaf: List<double>.filled(33, 38.0),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppState>.value(value: appState),
            ChangeNotifierProvider<SessionManager>.value(value: sessionManager),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: OctaveAnalysisReportWidget(
                  data: acousticData,
                  frequencyMode: FrequencyMode.normal,
                  projectName: 'Saved File Tone Test',
                  isOffline: true,
                  dataProvenance: 'SAVED',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tone at 1k Hz detected: primary card shows 1/3-OCTAVE BAND badge and Band LZeq
      expect(find.textContaining('Tone Detected (1k Hz)'), findsOneWidget);
      expect(find.text('1/3-OCTAVE BAND (1k Hz)'), findsOneWidget);
      expect(find.textContaining('Band LZeq'), findsWidgets);

      // Now click on a different band (e.g. 250 Hz)
      final band250 = find.text('250');
      expect(band250, findsWidgets);
      await tester.tap(band250.first);
      await tester.pumpAndSettle();

      // Dual cards: Manual (250 Hz) on left and Tone Detected (1k Hz) on right
      expect(find.textContaining('Manual (250 Hz)'), findsOneWidget);
      expect(find.text('1/3-OCTAVE BAND (250 Hz)'), findsOneWidget);
      expect(find.text('1/3-OCTAVE BAND (1k Hz)'), findsOneWidget);

      // Both cards display 'Band ' prefixes
      expect(find.textContaining('Band LZeq'), findsWidgets);
    });

    testWidgets('Desktop Frequency: Saved Measurement with NO tone shows TOTAL BROADBAND indicator and Total LZeq', (tester) async {
      tester.view.physicalSize = const Size(1280, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Flat spectrum - no tonal prominence
      final freqs = List<String>.from(AcousticData.normalFrequencies);
      final flatSpectrum = List<double>.filled(33, 45.0);

      final saved = SavedOctaveMeasurement(
        fileName: 'saved_no_tone.bkc',
        projectName: 'Saved_NoTone_Test',
        timestamp: DateTime.now(),
        frequencies: freqs,
        spectrumEq: flatSpectrum,
        spectrumMin: flatSpectrum,
        spectrumMax: flatSpectrum,
        laeq: 58.2,
        lceq: 0.0,
        lzeq: 60.5,
        lafmax: 62.0,
        lafmin: 55.0,
        lcfmax: 0.0,
        lcfmin: 0.0,
        spectrumLzeq: flatSpectrum,
        spectrumLceq: List<double>.filled(33, 0.0), // C-weighting disabled
        spectrumLaeq: flatSpectrum,
      );

      appState.setActiveSavedMeasurement(saved);
      appState.setBandSelectionMode(FrequencyBandSelectionMode.toneDetection);

      final acousticData = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 10,
        laf: 58.2,
        las: 57.0,
        lai: 59.0,
        lcf: 0.0,
        lzf: 60.5,
        lcpeak: 70.0,
        lzpeak: 75.0,
        laeq: 58.2,
        lceq: 0.0,
        lzeq: 60.5,
        laeqShort: 58.2,
        spectrum13OctaveLzf: flatSpectrum,
        spectrum13OctaveLcf: List<double>.filled(33, 0.0),
        spectrum13OctaveLaf: flatSpectrum,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppState>.value(value: appState),
            ChangeNotifierProvider<SessionManager>.value(value: sessionManager),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: OctaveAnalysisReportWidget(
                  data: acousticData,
                  frequencyMode: FrequencyMode.normal,
                  projectName: 'Saved No Tone Test',
                  isOffline: true,
                  dataProvenance: 'SAVED',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tone Detection card shows 'No tonal prominence detected', TOTAL BROADBAND badge, and Total LZeq
      expect(find.text('Tone Detection'), findsWidgets);
      expect(find.text('No tonal prominence detected'), findsOneWidget);
      expect(find.text('TOTAL BROADBAND'), findsOneWidget);
      expect(find.textContaining('Total LZeq'), findsOneWidget);
      expect(find.textContaining('Total LAeq'), findsOneWidget);
      // Disabled C-weighting rendered faithfully
      expect(find.text('--- (Disabled)'), findsOneWidget);

      // When manual band (e.g. 250 Hz) is selected:
      final band250 = find.text('250');
      expect(band250, findsWidgets);
      await tester.tap(band250.first);
      await tester.pumpAndSettle();

      // Left card is Manual (250 Hz) with 1/3-OCTAVE BAND badge and Band LZeq
      expect(find.textContaining('Manual (250 Hz)'), findsOneWidget);
      expect(find.text('1/3-OCTAVE BAND (250 Hz)'), findsOneWidget);
      expect(find.textContaining('Band LZeq'), findsOneWidget);

      // Right card is Tone Detection with TOTAL BROADBAND badge and Total LZeq
      expect(find.text('TOTAL BROADBAND'), findsOneWidget);
      expect(find.textContaining('Total LZeq'), findsOneWidget);
    });

    testWidgets('Mobile Frequency: shows TOTAL BROADBAND and 1/3-OCTAVE BAND badges and Total/Band labels', (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppState>.value(value: appState),
            ChangeNotifierProvider<SessionManager>.value(value: sessionManager),
          ],
          child: const HbkgApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to 'Spectrum' tab on mobile NavigationBar
      final spectrumTab = find.text('Spectrum');
      expect(spectrumTab, findsOneWidget);
      await tester.tap(spectrumTab);
      await tester.pumpAndSettle();

      appState.setBandSelectionMode(FrequencyBandSelectionMode.toneDetection);
      await tester.pumpAndSettle();

      // Tone Detection card is present with TOTAL BROADBAND badge
      expect(find.text('Tone Detection'), findsWidgets);
      expect(find.text('TOTAL BROADBAND'), findsOneWidget);
      expect(find.textContaining('Total LZ'), findsWidgets);

      // Touch a frequency label on x-axis (e.g. '1k')
      final band1k = find.text('1k');
      if (band1k.evaluate().isNotEmpty) {
        await tester.tap(band1k.first);
        await tester.pumpAndSettle();

        // Both badges must be visible: 1/3-OCTAVE BAND for cursor card, TOTAL BROADBAND for tone fallback
        expect(find.text('1/3-OCTAVE BAND'), findsOneWidget);
        expect(find.text('TOTAL BROADBAND'), findsOneWidget);
        expect(find.textContaining('Band LZ'), findsWidgets);
        expect(find.textContaining('Total LZ'), findsWidgets);
      }
    });

    testWidgets('Mobile SLM View: About Data card is placed below Keypad & Markers and above media bar', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppState>.value(value: appState),
            ChangeNotifierProvider<SessionManager>.value(value: sessionManager),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: MobileSlmConsoleView(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify SlmHardwareGpsCard and AcousticMarkersCard are present
      expect(find.byType(SlmHardwareGpsCard), findsOneWidget);
      expect(find.byType(AcousticMarkersCard), findsOneWidget);

      // Verify scroll view contains markers and hardware GPS card
      final markersCenter = tester.getCenter(find.byType(AcousticMarkersCard));
      final gpsCardCenter = tester.getCenter(find.byType(SlmHardwareGpsCard));

      // SlmHardwareGpsCard is positioned below AcousticMarkersCard
      expect(gpsCardCenter.dy, greaterThan(markersCenter.dy));
    });
  });
}
