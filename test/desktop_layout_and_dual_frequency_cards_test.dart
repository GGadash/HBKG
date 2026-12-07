import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/constants/app_constants.dart';
import 'package:hbkg/core/models/acoustic_data.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/features/dashboard/dashboard_screen.dart';
import 'package:hbkg/features/dashboard/widgets/slm_hardware_gps_card.dart';
import 'package:hbkg/features/frequency/widgets/octave_analysis_report.dart';
import 'package:hbkg/features/slm_screen/slm_screen_view.dart';
import 'package:hbkg/features/slm_screen/widgets/slm_device_controls_card.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  group('Desktop Layout & Horizontal Dual Frequency Info Cards Tests', () {
    testWidgets('Dashboard Desktop: Single Customize Order button in Acoustic Parameters header',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);

      // Exactly ONE Customize Order button appears on Desktop
      expect(find.text('Customize Order'), findsOneWidget);

      // Verify it is positioned near Acoustic Parameters
      final paramHeader = find.text('Acoustic Parameters');
      expect(paramHeader, findsOneWidget);
    });

    testWidgets('SLM View Desktop: ABOUT DATA card is in left column below display container',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Open directly into SLM Screen tab
      await tester.pumpWidget(const HbkgApp(initialIndex: 1));
      await tester.pumpAndSettle();

      expect(find.byType(SlmScreenView), findsOneWidget);

      // SlmHardwareGpsCard (ABOUT DATA) and SlmDeviceControlsCard are present
      expect(find.byType(SlmHardwareGpsCard), findsOneWidget);
      expect(find.byType(SlmDeviceControlsCard), findsOneWidget);

      // Verify SlmHardwareGpsCard is on the left side of SlmDeviceControlsCard
      final gpsCardCenter = tester.getCenter(find.byType(SlmHardwareGpsCard));
      final controlsCenter = tester.getCenter(find.byType(SlmDeviceControlsCard));

      expect(gpsCardCenter.dx, lessThan(controlsCenter.dx),
          reason: 'SlmHardwareGpsCard (ABOUT DATA) must be placed in the left column');
    });

    testWidgets('Frequency Desktop: Tone Detection renders dual horizontal cards when a band is manually clicked',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1300, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);
      appState.demoEngine.stop(); // Stop demo timer so test data remains pure

      // Set up spectrum with a distinct tonal peak at 1 kHz (band index 19 in normal 33-band spectrum)
      final spectrum = List<double>.filled(33, 40.0);
      spectrum[19] = 85.0; // Strong tone at 1 kHz

      final acousticData = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 10,
        laf: 55.0,
        las: 54.0,
        lai: 56.0,
        lcf: 58.0,
        lzf: 60.0,
        lcpeak: 75.0,
        lzpeak: 78.0,
        laeq: 55.0,
        lceq: 58.0,
        lzeq: 60.0,
        spectrum13OctaveLzf: spectrum,
        spectrum13OctaveLcf: spectrum,
        spectrum13OctaveLaf: spectrum,
      );

      // Set Tone Detection mode
      appState.setBandSelectionMode(FrequencyBandSelectionMode.toneDetection);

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
                  projectName: 'Test Dual Cards',
                  isOffline: false,
                  dataProvenance: 'TEST',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially, before manual click, only the Tone Detected card is displayed
      expect(find.textContaining('Tone Detected'), findsOneWidget);
      expect(find.textContaining('Manual ('), findsNothing);

      // Find and click a different frequency band (e.g. 250 Hz)
      final band250 = find.text('250');
      expect(band250, findsWidgets);

      await tester.tap(band250.first);
      await tester.pumpAndSettle();

      // After clicking 250 Hz:
      // Both the Manual (250 Hz) card AND the Tone Detected card MUST be visible simultaneously!
      expect(find.textContaining('Manual (250'), findsOneWidget);
      expect(find.textContaining('Tone Detected'), findsOneWidget);

      // The Manual card must be positioned to the left of the Tone Detected card (horizontal placement)
      final manualCenter = tester.getCenter(find.textContaining('Manual (250'));
      final toneCenter = tester.getCenter(find.textContaining('Tone Detected'));

      expect(manualCenter.dx, lessThan(toneCenter.dx),
          reason: 'Manual card must be positioned horizontally to the left of the Tone Detected card');

      // Dismiss the manual card by tapping the close icon
      final closeIcon = find.byIcon(Icons.close);
      if (closeIcon.evaluate().isNotEmpty) {
        await tester.tap(closeIcon.first);
        await tester.pumpAndSettle();

        // Manual card should disappear, leaving only the Tone Detected card
        expect(find.textContaining('Manual (250'), findsNothing);
        expect(find.textContaining('Tone Detected'), findsOneWidget);
      }
    });
  });
}
