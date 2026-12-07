import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/network/webxi_client.dart';
import 'package:hbkg/core/services/slm_display_control_service.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/features/slm_screen/slm_screen_view.dart';
import 'package:hbkg/features/slm_screen/widgets/mobile_slm_console_view.dart';
import 'package:hbkg/features/slm_screen/widgets/slm_display_control_dialog.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });
  group('SlmDisplayControlService Tests', () {
    late WebXiClient webXiClient;
    late SlmDisplayControlService service;

    setUp(() {
      webXiClient = WebXiClient();
      service = SlmDisplayControlService(webXiClient: webXiClient);
    });

    test('Demo mode: Screen On turns virtual display ON and reports confirmed', () async {
      final res = await service.requestScreenOn(
        isConnected: false,
        isDemo: true,
      );

      expect(res.action, equals(DisplayAction.screenOn));
      expect(res.status, equals(DisplayActionStatus.confirmed));
      expect(res.observedState, equals(DisplayPhysicalState.awake));
      expect(res.isSuccess, isTrue);
    });

    test('Demo mode: Screen Off turns virtual display OFF and reports confirmed', () async {
      final res = await service.requestScreenOff(
        isConnected: false,
        isDemo: true,
      );

      expect(res.action, equals(DisplayAction.screenOff));
      expect(res.status, equals(DisplayActionStatus.confirmed));
      expect(res.observedState, equals(DisplayPhysicalState.asleep));
      expect(res.isSuccess, isTrue);
    });

    test('Disconnected mode: returns disconnected status without crashing', () async {
      final resOn = await service.requestScreenOn(
        isConnected: false,
        isDemo: false,
      );
      expect(resOn.status, equals(DisplayActionStatus.disconnected));

      final resOff = await service.requestScreenOff(
        isConnected: false,
        isDemo: false,
      );
      expect(resOff.status, equals(DisplayActionStatus.disconnected));
    });

    test('Capabilities inspection in Demo mode reports virtual simulation', () async {
      final cap = await service.inspectCapabilities(
        isConnected: false,
        isDemo: true,
      );

      expect(cap.canWakeDirectly, isTrue);
      expect(cap.canSleepDirectly, isTrue);
      expect(cap.canConfigurePowerDisplayOff, isTrue);
      expect(cap.method, equals(DisplayControlMethod.virtualSimulation));
      expect(cap.summary, contains('Demo Virtual Twin'));
    });
  });

  group('AppState Physical Display Integration Tests', () {
    test('Initial physical display state is awake by default', () async {
      final appState = AppState(sessionManager: SessionManager());
      await Future.delayed(const Duration(milliseconds: 50));
      expect(appState.physicalDisplayState, equals(DisplayPhysicalState.awake));
      expect(appState.isPhysicalDisplayAsleep, isFalse);
    });

    test('Demo mode: requestPhysicalScreenOff and requestPhysicalScreenOn toggle display state', () async {
      final appState = AppState(sessionManager: SessionManager());
      await Future.delayed(const Duration(milliseconds: 50));
      appState.activateDemoMode();

      // Turn Screen Off
      final resOff = await appState.requestPhysicalScreenOff();
      expect(resOff.status, equals(DisplayActionStatus.confirmed));
      expect(appState.physicalDisplayState, equals(DisplayPhysicalState.asleep));
      expect(appState.isPhysicalDisplayAsleep, isTrue);

      // Turn Screen On
      final resOn = await appState.requestPhysicalScreenOn();
      expect(resOn.status, equals(DisplayActionStatus.confirmed));
      expect(appState.physicalDisplayState, equals(DisplayPhysicalState.awake));
      expect(appState.isPhysicalDisplayAsleep, isFalse);
    });
  });

  group('UI Desktop & Mobile Display Control Widget Tests', () {
    testWidgets('Desktop SLM Screen View renders Screen On and Screen Off buttons in demo mode', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final appState = AppState(sessionManager: SessionManager());
      appState.activateDemoMode();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: Scaffold(
              body: SlmScreenView(),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Verify Screen On, Screen Off, and Wake / Identify buttons are present
      expect(find.byTooltip('Screen On: Turn on SLM Display'), findsOneWidget);
      expect(find.byTooltip('Screen Off: Turn off SLM Display'), findsOneWidget);
      expect(find.byTooltip('Wake Screen & Identify Front LED'), findsOneWidget);

      // Initially virtual LCD is awake
      expect(find.text('DEMO VIRTUAL TWIN — SIMULATED HARDWARE'), findsOneWidget);

      // Tap Screen Off
      await tester.tap(find.byTooltip('Screen Off: Turn off SLM Display'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Virtual LCD is now asleep
      expect(appState.isPhysicalDisplayAsleep, isTrue);
      expect(find.text('SLM PHYSICAL DISPLAY ASLEEP'), findsOneWidget);

      // Tap Screen On
      await tester.tap(find.byTooltip('Screen On: Turn on SLM Display'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Virtual LCD is awake again
      expect(appState.isPhysicalDisplayAsleep, isFalse);
      expect(find.text('DEMO VIRTUAL TWIN — SIMULATED HARDWARE'), findsOneWidget);

      appState.deactivateDemoMode();
      await tester.pump();
    });

    testWidgets('Mobile SLM Console View renders Screen On and Screen Off buttons', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final appState = AppState(sessionManager: SessionManager());
      appState.activateDemoMode();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: Scaffold(
              body: MobileSlmConsoleView(),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Should find the Screen On and Screen Off tooltips (both in banner row and floating bar)
      expect(find.byTooltip('Screen On: Turn on SLM Display'), findsAtLeastNWidgets(1));
      expect(find.byTooltip('Screen Off: Turn off SLM Display'), findsAtLeastNWidgets(1));

      // Existing Find / Identify SLM button remains intact and separate
      expect(find.byTooltip('Wake Screen & Identify Front LED'), findsOneWidget);

      appState.deactivateDemoMode();
      await tester.pump();
    });

    testWidgets('SlmDisplayControlDialog displays proper guidance and does not crash', (tester) async {
      final appState = AppState(sessionManager: SessionManager());
      appState.activateDemoMode();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: Scaffold(
              body: SlmDisplayControlDialog(
                action: DisplayAction.screenOff,
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Screen Off (Physical SLM)'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);

      appState.deactivateDemoMode();
      await tester.pump();
    });

    testWidgets('SlmDisplayControlDialog for Screen On displays experimental wake button', (tester) async {
      final appState = AppState(sessionManager: SessionManager());
      appState.activateDemoMode();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: Scaffold(
              body: SlmDisplayControlDialog(
                action: DisplayAction.screenOn,
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Screen On (Physical SLM)'), findsOneWidget);
      expect(find.text('Try Experimental Remote Key Pulse (keyUp)'), findsOneWidget);

      appState.deactivateDemoMode();
      await tester.pump();
    });
  });
}
