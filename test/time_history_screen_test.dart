import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/models/marker_model.dart';
import 'package:hbkg/core/models/time_history_models.dart';
import 'package:hbkg/features/history/time_history_screen.dart';
import 'package:hbkg/features/history/widgets/history_settings_dialog.dart';
import 'package:hbkg/features/history/widgets/saved_logs_manager_dialog.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'hbkg_disclaimer_accepted_v1': true,
    });
  });

  group('TimeHistoryRingBuffer Unit Tests', () {
    test('Capacity bound and oldest eviction behavior', () {
      final buffer = TimeHistoryRingBuffer(maxCapacity: 5);
      expect(buffer.isEmpty, isTrue);

      final now = DateTime.now();
      for (int i = 0; i < 10; i++) {
        buffer.add(TimeHistoryPoint(
          deviceTimestamp: now.add(Duration(seconds: i)),
          elapsedSeconds: i.toDouble(),
          laeqShort: 50.0 + i,
          lceqShort: 52.0 + i,
          lzeqShort: 55.0 + i,
          laf: 48.0 + i,
          las: 49.0 + i,
          lai: 51.0 + i,
          lcf: 53.0 + i,
          lcs: 54.0 + i,
          lci: 55.0 + i,
          lzf: 56.0 + i,
          lzs: 57.0 + i,
          lzi: 58.0 + i,
          lcpeak: 70.0 + i,
          lzpeak: 75.0 + i,
        ));
      }

      // Must be capped at maxCapacity 5
      expect(buffer.length, equals(5));
      // Oldest points 0..4 should have been evicted; remaining are 5..9
      expect(buffer.points.first.elapsedSeconds, equals(5.0));
      expect(buffer.points.last.elapsedSeconds, equals(9.0));
    });

    test('Internal acoustic linear energy averaging and watermark tracking', () {
      final buffer = TimeHistoryRingBuffer(maxCapacity: 100);
      final now = DateTime.now();

      // Add 2 points: 80 dB and 80 dB
      // In acoustic energy: 10*log10((10^8 + 10^8)/2) = 80 dB
      buffer.add(TimeHistoryPoint(
        deviceTimestamp: now,
        elapsedSeconds: 1.0,
        laeqShort: 80.0,
        lceqShort: 83.0,
        lzeqShort: 85.0,
        laf: 79.5,
        las: 80.0,
        lai: 81.0,
        lcf: 82.5,
        lcs: 83.0,
        lci: 84.0,
        lzf: 84.5,
        lzs: 85.0,
        lzi: 86.0,
        lcpeak: 92.0,
        lzpeak: 95.0,
      ));
      buffer.add(TimeHistoryPoint(
        deviceTimestamp: now.add(const Duration(seconds: 1)),
        elapsedSeconds: 2.0,
        laeqShort: 80.0,
        lceqShort: 83.0,
        lzeqShort: 85.0,
        laf: 80.5,
        las: 80.0,
        lai: 81.5,
        lcf: 83.5,
        lcs: 83.0,
        lci: 84.5,
        lzf: 85.5,
        lzs: 85.0,
        lzi: 86.5,
        lcpeak: 94.0,
        lzpeak: 97.0,
      ));

      expect(buffer.calculatedCumulativeLaeq, isNotNull);
      expect(buffer.calculatedCumulativeLaeq!, closeTo(80.0, 0.05));
      expect(buffer.calculatedLafMax, equals(80.5));
      expect(buffer.calculatedLafMin, equals(79.5));
      expect(buffer.calculatedLcpeak, equals(94.0));
    });
  });

  group('TimeHistoryScreen Widget Tests', () {
    testWidgets('Renders Time History header, transport controls, chart and summary metrics',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Time History tab via NavigationRail
      final historyFinder = find.text('History');
      expect(historyFinder, findsOneWidget);
      await tester.tap(historyFinder);
      await tester.pumpAndSettle();

      // Time History Screen should be visible
      expect(find.byType(TimeHistoryScreen), findsOneWidget);

      // Verify header and mode switcher (found in AppBar and Screen Header)
      expect(find.text('Time History / Log'), findsNWidgets(2));
      expect(find.text('SLM Log'), findsOneWidget);
      expect(find.text('App Log'), findsOneWidget);

      // Verify Transport & Action Buttons
      expect(find.text('Start Logging'), findsNWidgets(2)); // in header + idle standby card
      expect(find.text('Saved Logs'), findsOneWidget);

      // Verify parameter selection chips & ribbons
      expect(find.text('Total (SLM): '), findsOneWidget);
      expect(find.text('Total (Calc): '), findsOneWidget);
      expect(find.text('Live: '), findsOneWidget);
      expect(find.text('LAF'), findsOneWidget); // in Live parameter chips
      expect(find.text('LAF (Live)'), findsOneWidget); // in Summary statistics bar
      expect(find.text('LCpeak'), findsNWidgets(2)); // in Total (SLM) + Total (Calc) chips
      expect(find.text('LCpeak,1s'), findsNWidgets(2)); // in Live parameter chip + Summary statistics bar
      expect(find.text('LCpeak (Total)'), findsOneWidget); // in Summary statistics bar

      // Verify viewport span dropdown default ("Auto") and dB Scale Auto segment
      expect(find.text('Span: '), findsOneWidget);
      expect(find.text('Auto'), findsNWidgets(2));

      // Verify dB Scale Selector buttons
      expect(find.text('Common'), findsOneWidget);
      expect(find.text('Extended'), findsOneWidget);

      // Verify Acoustic Summary Panel metrics (Noise value bar above controls)
      expect(find.text('LAeq (Total)'), findsOneWidget);
      expect(find.text('LAFmax (Total)'), findsOneWidget);
      expect(find.text('LAFmin (Total)'), findsOneWidget);

      // Verify Save Plot button
      expect(find.text('Save Plot'), findsOneWidget);

      // Verify Acoustic Event Markers section
      expect(find.text('Acoustic Event Markers'), findsOneWidget);
    });

    testWidgets('Tapping controls updates state and toggles without layout errors',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      // Tap 'Start Logging' in header
      final startBtn = find.text('Start Logging').first;
      await tester.tap(startBtn);
      await tester.pumpAndSettle();

      // Should now display 'Pause' and 'Stop' buttons
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);

      // Tap 'Pause'
      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);

      // Tap 'Resume'
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      expect(find.text('Pause'), findsOneWidget);

      // Tap 'Stop'
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();
      if (find.text('Stop Logging Session').evaluate().isNotEmpty) {
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Start Logging'), findsNWidgets(2));

      // Open Settings Dialog via gear icon
      final settingsBtn = find.byTooltip('History Settings (Defaults, Pause & Appearance)');
      expect(settingsBtn, findsOneWidget);
      await tester.tap(settingsBtn);
      await tester.pumpAndSettle();

      // Verify dialog is open
      expect(find.byType(HistorySettingsDialog), findsOneWidget);
      expect(find.text('Pause & Display'), findsOneWidget);
      expect(find.text('Trace Styles'), findsOneWidget);
      expect(find.text('Parameters & Info'), findsOneWidget);
      expect(find.text('Defaults & Storage'), findsOneWidget);

      // Close Settings Dialog
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(HistorySettingsDialog), findsNothing);

      // Open Saved Logs Dialog
      await tester.tap(find.text('Saved Logs'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(SavedLogsManagerDialog), findsOneWidget);

      // Close Saved Logs Dialog
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(SavedLogsManagerDialog), findsNothing);
    });

    testWidgets('Mobile Compact Viewport (400 x 800) renders TimeHistoryScreen with collapsible parameters ribbon',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(NavigationDestination, 'History'));
      await tester.pumpAndSettle();

      expect(find.byType(TimeHistoryScreen), findsOneWidget);

      // In mobile view (<750px), parameter ribbon should be collapsed by default
      expect(find.textContaining('Edit'), findsOneWidget);

      // Tapping the collapsed bar or Edit button expands the full parameters ribbon
      await tester.tap(find.textContaining('Edit'));
      await tester.pumpAndSettle();

      // Expanded ribbon shows full controls and the collapse button
      expect(find.text('▲ Collapse'), findsOneWidget);
      expect(find.text('Total (SLM): '), findsOneWidget);
      expect(find.text('Total (Calc): '), findsOneWidget);

      // Tapping '▲ Collapse' collapses it back
      await tester.ensureVisible(find.text('▲ Collapse'));
      await tester.tap(find.text('▲ Collapse'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.textContaining('Edit'), findsOneWidget);
    });

    testWidgets('Stop and Clear dialogs present accurate metrological labels and actions',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      final state = tester.state<NavigatorState>(find.byType(Navigator).first);
      final appState = state.context.read<AppState>();

      // Add a simulated point so buffer is non-empty
      appState.timeHistoryBuffer.add(TimeHistoryPoint(
        deviceTimestamp: DateTime.now(),
        elapsedSeconds: 1.0,
        laeqShort: 65.0,
        lceqShort: 68.0,
        lzeqShort: 72.0,
        laf: 64.0,
        las: 63.5,
        lai: 66.0,
        lcf: 67.0,
        lcs: 66.5,
        lci: 68.5,
        lzf: 71.0,
        lzs: 70.5,
        lzi: 72.5,
        lcpeak: 79.0,
        lzpeak: 84.0,
      ));
      appState.startTimeHistoryLogging();
      await tester.pumpAndSettle();

      // Tap 'Stop' to test the Stop confirmation dialog
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();

      expect(find.text('Stop Logging Session'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Discard & Do Not Save'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      // Tap 'Cancel' and ensure session remains active
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Stop'), findsOneWidget);

      // Tap Clear icon button to test the Clear dialog
      await tester.tap(find.byTooltip('Clear Plot & Log Session'));
      await tester.pumpAndSettle();

      expect(find.text('Clear Session & Plot'), findsOneWidget);
      expect(find.text('Discard & Clear'), findsOneWidget);
      expect(find.text('Save & Clear'), findsOneWidget);

      // Tap 'Discard & Clear'
      await tester.tap(find.text('Discard & Clear'));
      await tester.pumpAndSettle();
      expect(appState.timeHistoryBuffer.isEmpty, isTrue);
    });

    testWidgets('SLM Log button is grayed out and tapping it shows educational info dialog',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      // Find SLM Log button
      final slmLogBtn = find.text('SLM Log');
      expect(slmLogBtn, findsOneWidget);

      // Tap SLM Log button
      await tester.tap(slmLogBtn);
      await tester.pumpAndSettle();

      // Educational dialog must appear
      expect(find.text('SLM Hardware Log Direct Import'), findsOneWidget);
      expect(find.text('Feature Planned for Future Release'), findsOneWidget);
      expect(find.text('Got it'), findsOneWidget);

      // Dismiss dialog
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.text('SLM Hardware Log Direct Import'), findsNothing);
    });

    testWidgets('Idle plot renders LineChart in background and floating prompt card on top',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      // LineChart must be rendered in background
      expect(find.byType(LineChart), findsOneWidget);

      // Floating card must be rendered in overlay
      expect(find.text('Time History Logging Idle'), findsOneWidget);
      expect(find.text('Start Logging'), findsNWidgets(2)); // One in header, one in floating card
    });

    testWidgets('AcousticMarkersCard Clear button prompts confirmation with Save & Clear and Discard & Clear',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      final appState = tester.element(find.byType(TimeHistoryScreen)).read<AppState>();

      // Add a marker to memory
      appState.markerEngine.toggleMarker(MarkerCategory.m1);
      await tester.pumpAndSettle();

      // Find the Clear button on AcousticMarkersCard
      final clearBtn = find.widgetWithText(OutlinedButton, 'Clear');
      expect(clearBtn, findsOneWidget);

      await tester.tap(clearBtn);
      await tester.pumpAndSettle();

      expect(find.text('Clear Acoustic Markers'), findsOneWidget);
      expect(find.text('Discard & Clear'), findsOneWidget);
      expect(find.text('Save & Clear'), findsOneWidget);

      // Tap 'Cancel'
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(appState.markerEngine.markers.isNotEmpty, isTrue);

      // Tap Clear again and choose 'Save & Clear'
      await tester.tap(clearBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save & Clear'));
      await tester.pumpAndSettle();

      // Must be cleared from active memory and added to archive
      expect(appState.markerEngine.markers.isEmpty, isTrue);
      expect(appState.archivedMarkerSessions.length, equals(1));
    });
  });
}
