import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/features/common/disclaimer_dialog.dart';
import 'package:hbkg/features/common/permissions_guidance_dialog.dart';
import 'package:hbkg/features/common/welcome_help_dialog.dart';
import 'package:hbkg/features/shell/main_navigation_shell.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Disclaimer, Preview Mode & Onboarding Tests', () {
    test('AppState: Preview Mode blocks keypad arming and measurement start', () async {
      final sessionMgr = SessionManager();
      final appState = AppState(sessionManager: sessionMgr);
      expect(appState.isPreviewOnly, isFalse);

      // Normal state allows arming
      appState.armKeypad();
      expect(appState.isKeypadArmed, isTrue);

      // Switching to Preview Mode disarms keypad and blocks arming
      appState.setPreviewOnly(true);
      expect(appState.isPreviewOnly, isTrue);
      expect(appState.isKeypadArmed, isFalse);

      appState.armKeypad();
      expect(appState.isKeypadArmed, isFalse);

      // Switching back to full mode allows arming
      appState.setPreviewOnly(false);
      expect(appState.isPreviewOnly, isFalse);
      appState.armKeypad();
      expect(appState.isKeypadArmed, isTrue);
    });

    testWidgets('Disclaimer dialog renders accept and preview only options', (WidgetTester tester) async {
      final sessionMgr = SessionManager();
      final appState = AppState(sessionManager: sessionMgr);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () => showDisclaimerDialog(context, isFirstRun: true),
                    child: const Text('Launch Disclaimer'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      // Launch disclaimer
      await tester.tap(find.text('Launch Disclaimer'));
      await tester.pumpAndSettle();

      expect(find.text('Important Disclaimer & Safety Notice'), findsOneWidget);
      expect(find.text('USE CAREFULLY, CAUTIOUSLY AND STRICTLY AT YOUR OWN RISK'), findsOneWidget);
      expect(find.text('I Understand & Accept'), findsOneWidget);
      expect(find.text('Disagree (Preview Mode Only)'), findsOneWidget);

      // Tap Disagree (Preview Mode Only)
      await tester.tap(find.text('Disagree (Preview Mode Only)'));
      await tester.pumpAndSettle();

      expect(appState.isPreviewOnly, isTrue);
    });

    testWidgets('Permissions guidance dialog renders permission cards', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PermissionsGuidanceDialog(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('App Permissions Guidance'), findsOneWidget);
      expect(find.text('1. GPS Location Access'), findsOneWidget);
      expect(find.text('2. Storage & File Access'), findsOneWidget);
      expect(find.text('3. Bluetooth (BLE) & Local Network'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('Welcome & help dialog renders quick guide and links', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: WelcomeHelpDialog(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Welcome to HBKG Studio'), findsOneWidget);
      expect(find.textContaining('HBKG Sound Level Meter Studio'), findsOneWidget);
      expect(find.text('Developer GitHub Profile & Wiki'), findsOneWidget);
      expect(find.text('HBK 2255 / B&K 2245 Product Documentation'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
    });

    testWidgets('Main shell displays warning banner when isPreviewOnly is true', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(MainNavigationShell));
      final appState = Provider.of<AppState>(context, listen: false);

      // Trigger preview mode
      appState.setPreviewOnly(true);
      await tester.pumpAndSettle();

      expect(find.textContaining('PREVIEW MODE (Agreement Declined)'), findsOneWidget);
      expect(find.text('Review & Accept Agreement'), findsOneWidget);
    });
  });
}
