import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/features/connection/connection_screen.dart';
import 'package:hbkg/features/connection/widgets/mobile_connection_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'hbkg_disclaimer_accepted_v1': true,
      'recent_ips': ['192.168.1.1', '192.168.137.214'],
    });
  });

  group('Milestone 6: Mobile Connectivity & Access Point Discovery Tests', () {
    testWidgets(
        'Mobile Portrait Viewport (< 600 dp) renders MobileConnectionView with Hero, AP Guidance, and Presets',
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

      // Tap 'Connection' in More Hub
      final connectionItem = find.text('Connection');
      expect(connectionItem, findsWidgets);
      await tester.tap(connectionItem.first);
      await tester.pumpAndSettle();

      // 1. MobileConnectionView must be active
      expect(find.byType(MobileConnectionView), findsOneWidget);
      expect(find.byType(ConnectionScreen), findsOneWidget);

      // Desktop manual connect header should NOT be directly active
      expect(find.text('Manual Web-XI Connection'), findsNothing);

      // 2. Hero Status Card
      expect(find.textContaining('Offline'), findsWidgets);
      expect(find.descendant(of: find.byType(MobileConnectionView), matching: find.text('OFFLINE')), findsOneWidget);
      expect(find.text('Launch Simulated Demo Studio'), findsOneWidget);

      // 3. Segmented Button for connection modes
      expect(find.text('Instrument AP Mode'), findsOneWidget);
      expect(find.text('Hotspot / Field LAN'), findsOneWidget);

      // 4. AP Mode Guidance Card
      expect(find.text('Direct Instrument Wi-Fi Access Point'), findsOneWidget);
      expect(find.text('192.168.1.1'), findsWidgets);
      expect(find.text('Connect to AP (192.168.1.1)'), findsOneWidget);

      // 5. Manual IP Input & Presets
      expect(find.text('Manual IP / Hostname Connection'), findsOneWidget);
      expect(find.text('192.168.1.1 (AP)'), findsOneWidget);
      expect(find.text('192.168.137.214 (LAN)'), findsOneWidget);
      expect(find.text('192.168.137.178 (USB)'), findsOneWidget);
      expect(find.text('Connect to SLM'), findsOneWidget);

      // 6. Clock Sync Card
      expect(find.text('Hardware RTC Clock & Time Sync'), findsOneWidget);
      expect(find.text('Auto Time Sync on Connect'), findsOneWidget);
    });

    testWidgets('Mode selector toggles between Instrument AP and Hotspot / Field LAN guidance',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Connection screen
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Connection').first);
      await tester.pumpAndSettle();

      // Initial state: AP Mode
      expect(find.text('Direct Instrument Wi-Fi Access Point'), findsOneWidget);
      expect(find.text('Connect to AP (192.168.1.1)'), findsOneWidget);

      // Switch to Hotspot / Field LAN
      await tester.tap(find.text('Hotspot / Field LAN'));
      await tester.pumpAndSettle();

      // Verify Hotspot / LAN card is active
      expect(find.text('Mobile Hotspot & Local Subnet LAN'), findsOneWidget);
      expect(find.text('Scan Subnet'), findsOneWidget);
      expect(find.text('192.168.137.214 (LAN)'), findsWidgets);

      // Switch back to Instrument AP Mode
      await tester.tap(find.text('Instrument AP Mode'));
      await tester.pumpAndSettle();
      expect(find.text('Direct Instrument Wi-Fi Access Point'), findsOneWidget);
      expect(find.text('Connect to AP (192.168.1.1)'), findsOneWidget);
    });

    testWidgets('Demo Mode activation updates Hero card, shows DEMO badge, latency chip, and exit option',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Connection screen
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Connection').first);
      await tester.pumpAndSettle();

      // Tap 'Launch Simulated Demo Studio'
      final demoBtn = find.text('Launch Simulated Demo Studio');
      expect(demoBtn, findsOneWidget);
      await tester.tap(demoBtn);
      await tester.pumpAndSettle();

      // Verify updated Hero card
      expect(find.text('Simulated Demo Mode Active'), findsOneWidget);
      expect(find.descendant(of: find.byType(MobileConnectionView), matching: find.text('DEMO')), findsOneWidget);
      expect(find.textContaining('18ms Latency'), findsOneWidget);
      expect(find.text('Exit Demo'), findsOneWidget);
      expect(find.text('Diagnostics'), findsOneWidget);

      // Tap 'Exit Demo'
      await tester.tap(find.text('Exit Demo'));
      await tester.pumpAndSettle();

      // Verify return to Offline
      expect(find.text('Offline (No Instrument Connected)'), findsOneWidget);
      expect(find.descendant(of: find.byType(MobileConnectionView), matching: find.text('OFFLINE')), findsOneWidget);
    });

    testWidgets('Connection Diagnostics Bottom Sheet opens and displays telemetry endpoints',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Connection screen and activate demo
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Connection').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Launch Simulated Demo Studio'));
      await tester.pumpAndSettle();

      // Tap Diagnostics button in Hero card
      final diagBtn = find.text('Diagnostics');
      expect(diagBtn, findsOneWidget);
      await tester.tap(diagBtn);
      await tester.pumpAndSettle();

      // Verify Diagnostics Modal Sheet is visible
      expect(find.text('Connection Telemetry & Diagnostics'), findsOneWidget);
      expect(find.textContaining('Latency'), findsWidgets);
      expect(find.text('Ping Test'), findsOneWidget);
      expect(find.text('Web-XI Protocol Endpoints Status'), findsOneWidget);

      // Drag up ListView inside bottom sheet to expand and scroll to hardware specs
      final sheetList = find.descendant(of: find.byType(DraggableScrollableSheet), matching: find.byType(ListView));
      await tester.drag(sheetList, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.drag(sheetList, const Offset(0, -400));
      await tester.pumpAndSettle();

      expect(find.text('Hardware Specifications & Battery'), findsOneWidget);
      expect(find.text('SIM-2255-DEMO'), findsOneWidget);

      // Scroll back up and tap close button
      await tester.drag(sheetList, const Offset(0, 600));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pumpAndSettle();

      // Bottom sheet dismissed
      expect(find.text('Connection Telemetry & Diagnostics'), findsNothing);
    });

    testWidgets('Quick Preset ActionChip selection updates IP field and connects',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Connection').first);
      await tester.pumpAndSettle();

      // Ensure 192.168.137.214 (LAN) chip is visible
      final lanChip = find.text('192.168.137.214 (LAN)');
      await tester.ensureVisible(lanChip);
      await tester.pumpAndSettle();
      expect(lanChip, findsOneWidget);

      await tester.tap(lanChip);
      await tester.pumpAndSettle();

      // Verify text field updated
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.controller?.text, equals('192.168.137.214'));
    });

    testWidgets('Auto Time Sync switch toggles in AppState', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Connection').first);
      await tester.pumpAndSettle();

      // Ensure switch is visible
      final switchFinder = find.byType(Switch);
      await tester.ensureVisible(switchFinder);
      await tester.pumpAndSettle();

      expect(switchFinder, findsOneWidget);
      final initialSwitch = tester.widget<Switch>(switchFinder);
      expect(initialSwitch.value, isFalse);

      // Toggle switch
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      final updatedSwitch = tester.widget<Switch>(switchFinder);
      expect(updatedSwitch.value, isTrue);
    });

    testWidgets('Phone Landscape Viewport (892 x 412) renders without layout overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(892, 412);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // In landscape phone, navigate to Connection
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Connection').first);
      await tester.pumpAndSettle();

      // Must render MobileConnectionView cleanly
      expect(find.byType(MobileConnectionView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Desktop Viewport (>= 840 dp) preserves workstation ConnectionScreen cards',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // On desktop, find NavigationRail destination 'Connection'
      final connectionNav = find.text('Connection');
      expect(connectionNav, findsOneWidget);
      await tester.tap(connectionNav);
      await tester.pumpAndSettle();

      // Must render desktop workstation layout, NOT MobileConnectionView
      expect(find.byType(MobileConnectionView), findsNothing);
      expect(find.byType(ConnectionScreen), findsOneWidget);

      // Desktop specific cards must be present
      expect(find.text('Manual Web-XI Connection'), findsOneWidget);
      expect(find.text('Instrument Clock & Real-Time Synchronization'), findsOneWidget);
      expect(find.text('Subnet Probe & Discovery'), findsOneWidget);
      expect(find.text('Open API & Web-XI Connection Reference'), findsOneWidget);
      expect(find.text('Recent Addresses'), findsOneWidget);
    });
  });
}
