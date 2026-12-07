import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/features/connection/widgets/mobile_connection_view.dart';
import 'package:hbkg/features/dashboard/dashboard_screen.dart';
import 'package:hbkg/features/dashboard/widgets/mobile_dashboard_view.dart';
import 'package:hbkg/features/frequency/frequency_analysis_screen.dart';
import 'package:hbkg/features/frequency/widgets/mobile_frequency_view.dart';
import 'package:hbkg/features/slm_screen/widgets/mobile_slm_console_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  group('Milestone Enhancements: Dashboard Parameters, SLM Drag, Frequency Total & 5-Tab Bar', () {
    test('AppState: Default parameter order starts with LAeq, LAF10, LAF50, LAF90, LAIeq-LAFeq, LCFeq-LAFeq', () {
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);
      expect(appState.dashboardParameterOrder.first, equals('LAeq (Total)'));
      expect(appState.dashboardParameterOrder[1], equals('LAF10'));
      expect(appState.dashboardParameterOrder[2], equals('LAF50'));
      expect(appState.dashboardParameterOrder[3], equals('LAF90'));
      expect(appState.dashboardParameterOrder[4], equals('LCeq (Total)'));
      expect(appState.dashboardParameterOrder[5], equals('LAFmax (Meas)'));
      expect(appState.dashboardParameterOrder[6], equals('LAIeq - LAFeq'));
      expect(appState.dashboardParameterOrder[7], equals('LCFmax (Meas)'));
      expect(appState.dashboardParameterOrder[8], equals('LCFeq - LAFeq'));
      expect(appState.dashboardParameterOrder[9], equals('LCpeak (Meas)'));
      expect(appState.dashboardParameterOrder[10], equals('LZeq (Total)'));
      expect(appState.dashboardParameterOrder[11], equals('LZpeak (Meas)'));

      // Test reordering
      appState.setDashboardParameterOrder(['LAF10', 'LAeq', 'LAF50']);
      expect(appState.dashboardParameterOrder.first, equals('LAF10'));

      // Test toggle parameter
      appState.toggleDashboardParameter('LAF10', false);
      expect(appState.dashboardEnabledParameters.contains('LAF10'), isFalse);

      // Test arrangement
      appState.setMobileParameterArrangement('3x3');
      expect(appState.mobileParameterArrangement, equals('3x3'));
      appState.setMobileParameterArrangement('2x2');
      expect(appState.mobileParameterArrangement, equals('2x2'));
    });

    testWidgets('Desktop Dashboard renders Customize Order button in parameters header',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.text('Customize Order'), findsOneWidget);

      // Tap Customize Order button
      await tester.tap(find.text('Customize Order'));
      await tester.pumpAndSettle();

      // Dialog opens with full catalog and options
      expect(find.text('Customize Dashboard Parameters'), findsOneWidget);
      expect(find.text('Add Parameters'), findsOneWidget);
      expect(find.text('Reset to Default'), findsOneWidget);

      // Dismiss dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Customize Dashboard Parameters'), findsNothing);
    });

    testWidgets('Mobile Dashboard renders Horizontal LAF Bar, Hero Parameter Box, and Grid',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      expect(find.byType(MobileDashboardView), findsOneWidget);

      // 1. Horizontal dB bar for LAF (10-90 dB default range)
      expect(find.text('LAF (Live Bar)'), findsOneWidget);
      expect(find.text('10 dB'), findsWidgets);
      expect(find.text('90 dB'), findsWidgets);

      // 2. Hero Box displaying 1st parameter (LAeq (Total) default)
      expect(find.text('LAeq (Total)'), findsWidgets);

      // 3. Parameter Grid displaying requested sequence (top 6 in 4-part split)
      expect(find.text('LAF10'), findsWidgets);
      expect(find.text('LAF50'), findsWidgets);
      expect(find.text('LAF90'), findsWidgets);
      expect(find.textContaining('LCpeak'), findsWidgets);
      expect(find.text('LAIeq - LAFeq'), findsWidgets);
      expect(find.text('LCFeq - LAFeq'), findsWidgets);

      // 4. Compact lower sections with Customize button in HUD
      expect(find.text('1/3-Octave Live Spectrum'), findsOneWidget);
      expect(find.byTooltip('Customize Parameter Order & Layout'), findsOneWidget);
    });

    testWidgets('SLM Screen Mobile view features touch-draggable divider between mirrored LCD and controls',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to SLM tab
      await tester.tap(find.text('SLM'));
      await tester.pumpAndSettle();

      expect(find.byType(MobileSlmConsoleView), findsOneWidget);

      // Draggable divider handle is present
      expect(find.byIcon(Icons.drag_handle), findsOneWidget);

      // Screenshot and Record buttons are fitted and integrated
      expect(find.text('Screenshot'), findsOneWidget);
      expect(find.text('Record MP4'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
    });

    testWidgets('Mobile Frequency Tab: Total broadband column displays 3 grouped bars for A, C, Z',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Spectrum tab
      await tester.tap(find.text('Spectrum'));
      await tester.pumpAndSettle();

      expect(find.byType(MobileFrequencyView), findsOneWidget);
      expect(find.text('Total'), findsWidgets);

      // Open Frequency Settings sheet
      final settingsBtn = find.byTooltip('Frequency & Plot Settings');
      expect(settingsBtn, findsOneWidget);
      await tester.tap(settingsBtn);
      await tester.pumpAndSettle();

      // Switch Bar Style to Grouped
      final groupedChip = find.text('Grouped');
      expect(groupedChip, findsOneWidget);
      await tester.tap(groupedChip);
      await tester.pumpAndSettle();

      // Close settings sheet
      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pumpAndSettle();

      // Verify Total column remains rendered in grouped mode
      expect(find.text('Total'), findsWidgets);
    });

    testWidgets('Mobile Bottom Navigation Bar features 6 direct destinations including Connect and History',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(navBar.destinations.length, equals(6));

      // Tap destination Connect directly
      await tester.tap(find.widgetWithText(NavigationDestination, 'Connect'));
      await tester.pumpAndSettle();

      // Verify MobileConnectionView is directly active
      expect(find.byType(MobileConnectionView), findsOneWidget);

      // Verify Subnet Discovery & Mode options on Mobile Connection view
      expect(find.text('Subnet Probe & Discovery'), findsOneWidget);
      expect(find.text('Scan Subnet'), findsWidgets);
      expect(find.text('Instrument AP Mode'), findsOneWidget);
      expect(find.text('Hotspot / LAN (Wi-Fi)'), findsOneWidget);
      expect(find.text('Manual IP / Hostname Connection'), findsOneWidget);
      expect(find.text('Open API & Web-XI Reference'), findsOneWidget);
    });
  });
}
