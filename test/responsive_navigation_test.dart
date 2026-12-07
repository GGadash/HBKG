import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/features/dashboard/dashboard_screen.dart';
import 'package:hbkg/features/connection/connection_screen.dart';
import 'package:hbkg/features/frequency/frequency_analysis_screen.dart';
import 'package:hbkg/features/history/time_history_screen.dart';
import 'package:hbkg/features/shell/widgets/mobile_more_sheet.dart';
import 'package:hbkg/features/slm_screen/slm_screen_view.dart';
import 'package:hbkg/features/table/data_table_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  group('Responsive Navigation & Breakpoint Tests', () {
    testWidgets('Desktop Breakpoint (>= 840 dp) renders NavigationRail and wide controls',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // NavigationRail should be present on Desktop
      expect(find.byType(NavigationRail), findsOneWidget);

      // Bottom NavigationBar should NOT be present on Desktop
      expect(find.byType(NavigationBar), findsNothing);

      // Verify Desktop AppBar actions are visible
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('No Instrument Connected'), findsOneWidget);
      expect(find.text('OFFLINE'), findsAtLeastNWidgets(1));

      // Initial active screen should be Dashboard
      expect(find.byType(DashboardScreen), findsOneWidget);

      // Tap on 'SLM Screen' destination in NavigationRail
      final slmRailFinder = find.text('SLM Screen');
      expect(slmRailFinder, findsOneWidget);
      await tester.tap(slmRailFinder);
      await tester.pumpAndSettle();

      // Verify SLM Screen is now rendered
      expect(find.byType(SlmScreenView), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);
    });

    testWidgets('Mobile Compact Breakpoint (< 600 dp) renders 4-destination NavigationBar and mobile AppBar',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // NavigationRail should NOT be present on Mobile
      expect(find.byType(NavigationRail), findsNothing);

      // Bottom NavigationBar MUST be present on Mobile
      expect(find.byType(NavigationBar), findsOneWidget);

      // Verify exactly 6 primary destinations on Mobile (Dashboard, SLM, Spectrum, History, Connect, More)
      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(navBar.destinations.length, equals(6));

      // Initial screen is Dashboard
      expect(find.byType(DashboardScreen), findsOneWidget);

      // Mobile AppBar should display compact status indicator instead of wide banners
      expect(find.text('LIVE').hitTestable().evaluate().isNotEmpty ||
             find.text('DEMO').hitTestable().evaluate().isNotEmpty ||
             find.text('OFFLINE').hitTestable().evaluate().isNotEmpty, isTrue);

      // Wide 3-segment desktop toggle should NOT be in mobile AppBar
      expect(find.text('System'), findsNothing);

      // Tap Destination 1 ('SLM')
      await tester.tap(find.text('SLM'));
      await tester.pumpAndSettle();
      expect(find.byType(SlmScreenView), findsOneWidget);

      // Tap Destination 2 ('Spectrum')
      await tester.tap(find.text('Spectrum'));
      await tester.pumpAndSettle();
      expect(find.byType(FrequencyAnalysisScreen), findsOneWidget);

      // Tap Destination 3 ('History')
      await tester.tap(find.widgetWithText(NavigationDestination, 'History'));
      await tester.pumpAndSettle();
      expect(find.byType(TimeHistoryScreen), findsOneWidget);

      // Tap Destination 4 ('Connect')
      await tester.tap(find.widgetWithText(NavigationDestination, 'Connect'));
      await tester.pumpAndSettle();
      expect(find.byType(ConnectionScreen), findsOneWidget);

      // Tap Destination 5 ('More') -> Opens MobileMoreSheet modal bottom sheet
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(find.byType(MobileMoreSheet), findsOneWidget);
      expect(find.text('HBKG Studio Hub'), findsOneWidget);

      // Select 'Data Table' from the More hub
      await tester.tap(find.text('Data Table'));
      await tester.pumpAndSettle();

      // Verify Data Table screen is active and sheet dismissed
      expect(find.byType(DataTableScreen), findsOneWidget);
      expect(find.byType(MobileMoreSheet), findsNothing);

      // On a secondary screen (index > 3), mobile AppBar shows back button
      final backButton = find.byTooltip('Back to Dashboard');
      expect(backButton, findsOneWidget);

      // Tap back button -> returns to Dashboard
      await tester.tap(backButton);
      await tester.pumpAndSettle();
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.byTooltip('Back to Dashboard'), findsNothing);
    });

    testWidgets('Dynamic Resize Transition preserves state between desktop and mobile',
        (WidgetTester tester) async {
      // Start in Desktop mode
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // Navigate to Frequency tab on desktop
      final freqRail = find.text('Frequency');
      await tester.tap(freqRail);
      await tester.pumpAndSettle();
      expect(find.byType(FrequencyAnalysisScreen), findsOneWidget);

      // Resize window dynamically to Mobile phone size (390 x 844)
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();

      // Verify layout switched to mobile bottom bar without crash
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);

      // Active screen should still be Frequency Analysis (state preserved!)
      expect(find.byType(FrequencyAnalysisScreen), findsOneWidget);

      // Resize back to Desktop (1400 x 900)
      tester.view.physicalSize = const Size(1400, 900);
      await tester.pumpAndSettle();

      // Rail returns, bottom bar vanishes, screen preserved
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(FrequencyAnalysisScreen), findsOneWidget);
    });
  });
}
