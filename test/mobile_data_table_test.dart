import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/models/acoustic_data.dart';
import 'package:hbkg/core/models/marker_model.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/features/table/data_table_screen.dart';
import 'package:hbkg/features/table/widgets/mobile_data_table_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

AcousticData _createSampleAcousticData({
  required DateTime timestamp,
  required double elapsedSeconds,
  double laf = 65.4,
  double las = 64.8,
  double lcpeak = 82.1,
  double laeq = 65.0,
  double lceq = 71.2,
  double lzeq = 74.5,
  bool isOverload = false,
  bool isSimulated = false,
}) {
  return AcousticData(
    timestamp: timestamp,
    elapsedSeconds: elapsedSeconds,
    laf: laf,
    las: las,
    lai: laf + 2.0,
    lcpeak: lcpeak,
    lzpeak: lcpeak + 2.0,
    laeq: laeq,
    lafeq: laeq,
    laieq: laeq + 1.5,
    lceq: lceq,
    lzeq: lzeq,
    lcf: laf + 6.0,
    lzf: laf + 9.0,
    lcs: las + 6.0,
    lzs: las + 9.0,
    lci: laf + 8.0,
    lzi: laf + 11.0,
    lcpeakMeas: lcpeak,
    lcpeakCurrent: lcpeak,
    laeqMeas: laeq,
    laeqShort: laeq,
    lafmax: laf + 5.0,
    lafmin: laf - 5.0,
    spectrum13OctaveLzf: List.filled(31, 50.0),
    spectrum13OctaveLcf: List.filled(31, 48.0),
    spectrum13OctaveLaf: List.filled(31, 45.0),
    spectrum13OctaveLzs: List.filled(31, 50.0),
    spectrum13OctaveLcs: List.filled(31, 48.0),
    spectrum13OctaveLas: List.filled(31, 45.0),
    spectrum13OctaveLzi: List.filled(31, 52.0),
    spectrum13OctaveLci: List.filled(31, 50.0),
    spectrum13OctaveLai: List.filled(31, 47.0),
    spectrum13OctaveLzeqShort: List.filled(31, 50.0),
    spectrum13OctaveLceqShort: List.filled(31, 48.0),
    spectrum13OctaveLaeqShort: List.filled(31, 45.0),
    spectrum13OctaveLzeqCumulative: List.filled(31, 50.0),
    spectrum13OctaveLceqCumulative: List.filled(31, 48.0),
    spectrum13OctaveLaeqCumulative: List.filled(31, 45.0),
    spectrum13OctaveL10: List.filled(31, 53.0),
    spectrum13OctaveL50: List.filled(31, 50.0),
    spectrum13OctaveL90: List.filled(31, 47.0),
    spectrum13OctaveLzmax: List.filled(31, 58.0),
    spectrum13OctaveLzmin: List.filled(31, 42.0),
    isOverload: isOverload,
    isSimulated: isSimulated,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  group('Milestone 5: Mobile Data Table & Acoustic Event Markers Tests', () {
    testWidgets(
        'Mobile Portrait Viewport (< 600 dp) renders MobileDataTableView with Ribbon, Search, and Floating Markers Bar',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to 'More' Hub tab on mobile
      final moreTab = find.text('More');
      expect(moreTab, findsOneWidget);
      await tester.tap(moreTab);
      await tester.pumpAndSettle();

      // Tap 'Data Table' in More Hub
      final dataTableItem = find.text('Data Table');
      expect(dataTableItem, findsWidgets);
      await tester.tap(dataTableItem.first);
      await tester.pumpAndSettle();

      // 1. MobileDataTableView must be active
      expect(find.byType(MobileDataTableView), findsOneWidget);
      expect(find.byType(DataTableScreen), findsOneWidget);

      // Desktop DataTable should NOT be active on mobile
      expect(find.byType(DataTable), findsNothing);

      // 2. Top Control Ribbon
      expect(find.text('STANDBY'), findsOneWidget);
      expect(find.text('0 rows'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
      expect(find.byTooltip('Export CSV'), findsOneWidget);

      // 3. Search and Filter Bar
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      expect(find.text('All (0)'), findsOneWidget);
      expect(find.text('Overloads (OVL)'), findsOneWidget);
      expect(find.text('Marked (M1–M4)'), findsOneWidget);

      // 4. Floating Acoustic Event Marker Bar
      expect(find.text('M1'), findsOneWidget);
      expect(find.text('M2'), findsOneWidget);
      expect(find.text('M3'), findsOneWidget);
      expect(find.text('M4'), findsOneWidget);
      expect(find.byTooltip('Record Audio Memo'), findsOneWidget);
      expect(find.byTooltip('Marker Settings & Back-Erase'), findsOneWidget);
    });

    testWidgets('Session logging and Card Stream View displays live acoustic samples',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Data Table
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Data Table').first);
      await tester.pumpAndSettle();

      // Inject sample measurement rows via SessionManager
      final BuildContext context = tester.element(find.byType(MobileDataTableView));
      final sessionManager = context.read<SessionManager>();
      await sessionManager.startLogging(customSessionName: 'TestSession_01', skipDatabase: true);

      final baseTime = DateTime(2026, 10, 18, 14, 30, 0);
      sessionManager.recordData(_createSampleAcousticData(
        timestamp: baseTime,
        elapsedSeconds: 1.0,
        laf: 72.4,
        las: 70.1,
        laeq: 71.0,
        lcpeak: 88.5,
      ));
      sessionManager.recordData(_createSampleAcousticData(
        timestamp: baseTime.add(const Duration(seconds: 1)),
        elapsedSeconds: 2.0,
        laf: 85.0,
        las: 82.0,
        laeq: 84.0,
        lcpeak: 104.2,
        isOverload: true,
      ));

      await tester.pumpAndSettle();

      // Ribbon should now show 2 rows and LOGGING state
      expect(find.text('LOGGING'), findsOneWidget);
      expect(find.text('2 rows'), findsOneWidget);

      // Cards should display acoustic metrics
      expect(find.text('72.4 dB'), findsOneWidget);
      expect(find.text('85.0 dB'), findsOneWidget);
      expect(find.text('OVERLOAD'), findsOneWidget);
    });

    testWidgets('Switching between Card Stream View and Sticky Spreadsheet View works',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Data Table
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Data Table').first);
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(MobileDataTableView));
      final sessionManager = context.read<SessionManager>();
      await sessionManager.startLogging(skipDatabase: true);
      sessionManager.recordData(_createSampleAcousticData(
        timestamp: DateTime(2026, 10, 18, 15, 0, 0),
        elapsedSeconds: 10.0,
        laf: 68.2,
      ));
      await tester.pumpAndSettle();

      // Switch to Spreadsheet View
      final tableModeBtn = find.byKey(const ValueKey('btn_view_mode_spreadsheet'));
      expect(tableModeBtn, findsOneWidget);
      await tester.tap(tableModeBtn);
      await tester.pumpAndSettle();

      // Verify sticky column headers in spreadsheet mode
      expect(find.text('Time / LAF'), findsOneWidget);
      expect(find.text('Elapsed (s)'), findsOneWidget);
      expect(find.text('LCpeak (dB)'), findsOneWidget);

      // Switch back to Card View
      final cardModeBtn = find.byKey(const ValueKey('btn_view_mode_cards'));
      expect(cardModeBtn, findsOneWidget);
      await tester.tap(cardModeBtn);
      await tester.pumpAndSettle();

      expect(find.text('Time / LAF'), findsNothing);
      expect(find.text('68.2 dB'), findsOneWidget);
    });

    testWidgets('Tap-to-inspect opens Acoustic Row Inspector Modal Sheet with Z/C/A matrix',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Data Table
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Data Table').first);
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(MobileDataTableView));
      final sessionManager = context.read<SessionManager>();
      await sessionManager.startLogging(skipDatabase: true);
      sessionManager.recordData(_createSampleAcousticData(
        timestamp: DateTime(2026, 10, 18, 16, 15, 30),
        elapsedSeconds: 45.0,
        laf: 74.1,
        laeq: 72.5,
        lcpeak: 92.0,
      ));
      await tester.pumpAndSettle();

      // Tap the card to open Inspector Sheet
      final card = find.text('74.1 dB');
      expect(card, findsOneWidget);
      await tester.tap(card);
      await tester.pumpAndSettle();

      // Inspector Modal Sheet should be open
      expect(find.text('Acoustic Sample Inspection'), findsOneWidget);
      expect(find.text('Acoustic Weighting Parameters:'), findsOneWidget);
      expect(find.text('A-Weighting'), findsOneWidget);
      expect(find.text('C-Weighting'), findsOneWidget);
      expect(find.text('Z-Weighting'), findsOneWidget);
      expect(find.text('Project Metadata:'), findsOneWidget);

      // Close inspection
      final closeBtn = find.text('Close Inspection');
      expect(closeBtn, findsOneWidget);
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      // Sheet dismissed
      expect(find.text('Acoustic Sample Inspection'), findsNothing);
    });

    testWidgets('Floating Acoustic Event Marker Bar toggles M1–M4 channels',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Data Table
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Data Table').first);
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(MobileDataTableView));
      final appState = context.read<AppState>();
      final engine = appState.markerEngine;

      expect(engine.isCategoryActive(MarkerCategory.m1), isFalse);

      // Tap M1 channel button
      final m1Button = find.text('M1');
      expect(m1Button, findsOneWidget);
      await tester.tap(m1Button);
      await tester.pumpAndSettle();

      // M1 should now be active
      expect(engine.isCategoryActive(MarkerCategory.m1), isTrue);

      // Tap M1 again to turn off
      await tester.tap(m1Button);
      await tester.pumpAndSettle();
      expect(engine.isCategoryActive(MarkerCategory.m1), isFalse);
    });

    testWidgets('Marker Settings Sheet opens and allows pre-delay buffer configuration',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Data Table
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Data Table').first);
      await tester.pumpAndSettle();

      // Tap Settings gear in Floating Marker Bar
      final gearBtn = find.byTooltip('Marker Settings & Back-Erase');
      expect(gearBtn, findsOneWidget);
      await tester.tap(gearBtn);
      await tester.pumpAndSettle();

      // Sheet should be visible
      expect(find.text('Acoustic Event Marker Settings'), findsOneWidget);
      expect(find.text('Back-Erase Buffer (Pre-Delay)'), findsOneWidget);
      expect(find.text('Post-Delay Extension'), findsOneWidget);
      expect(find.text('Auto-Flag Threshold (dB)'), findsOneWidget);

      // Close sheet
      final doneBtn = find.text('Done');
      expect(doneBtn, findsOneWidget);
      await tester.tap(doneBtn);
      await tester.pumpAndSettle();

      expect(find.text('Acoustic Event Marker Settings'), findsNothing);
    });

    testWidgets('Mobile Landscape Viewport (892 x 412) renders MobileDataTableView without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(892, 412);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 9));
      await tester.pumpAndSettle();

      // MobileDataTableView should be active in phone landscape
      expect(find.byType(MobileDataTableView), findsOneWidget);
      expect(find.text('STANDBY'), findsOneWidget);
      expect(find.text('M1'), findsOneWidget);
    });

    testWidgets('Desktop Viewport (>= 840 dp) preserves workstation DataTable layout',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Data Table on Desktop NavigationRail
      final dataTableRail = find.text('Data Table');
      expect(dataTableRail, findsOneWidget);
      await tester.tap(dataTableRail);
      await tester.pumpAndSettle();

      // Desktop table information banner should be present
      expect(find.textContaining('Live data table'), findsOneWidget);
      expect(find.text('Columns & Metadata'), findsOneWidget);

      // MobileDataTableView should NOT be present on desktop
      expect(find.byType(MobileDataTableView), findsNothing);
    });
  });
}
