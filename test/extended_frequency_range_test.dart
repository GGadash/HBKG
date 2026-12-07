import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/constants/app_constants.dart';
import 'package:hbkg/core/models/acoustic_data.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/features/frequency/widgets/octave_analysis_report.dart';
import 'package:hbkg/features/frequency/widgets/mobile_frequency_view.dart';
import 'package:hbkg/features/dashboard/dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  group('1/3-Octave Histogram Extended Range (-40 to 140 dB)', () {
    late SessionManager sessionManager;
    late AppState appState;

    setUp(() {
      sessionManager = SessionManager();
      appState = AppState(sessionManager: sessionManager);
    });

    testWidgets('Desktop OctaveAnalysisReportWidget displays -40 to 140 dB when extended', (tester) async {
      tester.view.physicalSize = const Size(1400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Create acoustic data with a negative A-weighted band level (e.g. at 20 Hz, -32 dB(A))
      final lowFreqData = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 15,
        laf: 45.0,
        las: 44.5,
        lai: 46.0,
        lcf: 50.0,
        lcs: 49.5,
        lci: 51.0,
        lzf: 55.0,
        lzs: 54.5,
        lzi: 56.0,
        laeq: 45.0,
        lceq: 50.0,
        lzeq: 55.0,
        lcpeak: 70.0,
        lzpeak: 75.0,
        laeqShort: 45.0,
        spectrum13OctaveLzf: List.generate(36, (i) => i == 5 ? 18.0 : 40.0), // 20 Hz = 18 dB SPL (Z)
        spectrum13OctaveLcf: List.generate(36, (i) => i == 5 ? 12.0 : 40.0),
        spectrum13OctaveLaf: List.generate(36, (i) => i == 5 ? -32.5 : 40.0), // Negative level!
      );

      final extendNotifier = ValueNotifier<bool>(true);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: OctaveAnalysisReportWidget(
                  data: lowFreqData,
                  frequencyMode: FrequencyMode.extended,
                  onFrequencyModeChanged: (_) {},
                  projectName: 'Test Project',
                  isOffline: true,
                  dataProvenance: '[TEST]',
                  extendRangeNotifier: extendNotifier,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Verify Extended checkbox label has -40 to 140 dB
      expect(find.text('Extended (-40 to 140 dB)'), findsOneWidget);

      // 2. Verify Scale subtitle shows -40 to 140 dB
      expect(find.text('Scale: -40 to 140 dB'), findsOneWidget);

      // 3. Verify grid lines include 140 down to -40
      expect(find.text('140'), findsOneWidget);
      expect(find.text('120'), findsOneWidget);
      expect(find.text('100'), findsOneWidget);
      expect(find.text('80'), findsOneWidget);
      expect(find.text('60'), findsOneWidget);
      expect(find.text('40'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('-20'), findsOneWidget);
      expect(find.text('-40'), findsOneWidget);
    });

    testWidgets('Mobile MobileFrequencyView displays -40 to 140 dB when extended', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: Scaffold(
              body: MobileFrequencyView(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open settings bottom sheet
      final gearButton = find.byTooltip('Frequency & Plot Settings');
      expect(gearButton, findsOneWidget);
      await tester.tap(gearButton);
      await tester.pumpAndSettle();

      // Verify bottom sheet title contains -40 to 140 dB
      expect(find.text('Extended dB Range (-40 to 140 dB)'), findsOneWidget);

      // Toggle extended range switch
      final switchTile = find.widgetWithText(SwitchListTile, 'Extended dB Range (-40 to 140 dB)');
      expect(switchTile, findsOneWidget);
      await tester.tap(switchTile);
      await tester.pumpAndSettle();

      // Close bottom sheet
      final closeButton = find.text('Close');
      await tester.ensureVisible(closeButton);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      // Verify Y-axis steps on mobile include -40 and -20
      expect(find.text('-20'), findsOneWidget);
      expect(find.text('-40'), findsOneWidget);
      expect(find.text('140'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('Dashboard Level Meter remains 0–140 dB (not -40)', (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SessionManager>.value(value: sessionManager),
            ChangeNotifierProvider<AppState>.value(value: appState),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: DashboardScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Dashboard meter label is 0–140 dB
      expect(find.text('0–140 dB'), findsOneWidget);
    });
  });
}
