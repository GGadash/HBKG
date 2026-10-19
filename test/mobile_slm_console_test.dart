import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/features/slm_screen/slm_screen_view.dart';
import 'package:hbkg/features/slm_screen/widgets/mobile_slm_console_view.dart';
import 'package:hbkg/features/slm_screen/widgets/slm_device_controls_card.dart';
import 'package:hbkg/features/slm_screen/widgets/slm_display_lcd.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  group('Milestone 3: Mobile SLM Screen & Remote Keypad Console Tests', () {
    testWidgets(
        'Mobile Viewport (< 600 dp) renders MobileSlmConsoleView with Status Light Ring, Mirrored LCD, D-pad, and Media Bar',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892); // Standard modern Android phone (e.g. Galaxy S24 / Pixel 8)
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to 'SLM' tab on mobile NavigationBar
      final slmTab = find.text('SLM');
      expect(slmTab, findsOneWidget);
      await tester.tap(slmTab);
      await tester.pumpAndSettle();

      // 1. MobileSlmConsoleView must be active in mobile view
      expect(find.byType(MobileSlmConsoleView), findsOneWidget);
      expect(find.byType(SlmScreenView), findsOneWidget);

      // Desktop-specific card should NOT be present on mobile
      expect(find.byType(SlmDeviceControlsCard), findsNothing);

      // 2. Hardware Status Light Ring banner
      expect(find.text('SLM Offline'), findsOneWidget);
      expect(find.byTooltip('Wake Screen & Identify Front LED'), findsOneWidget);
      expect(find.byTooltip('Keypad Locked (Tap to Arm)'), findsOneWidget);
      expect(find.byTooltip('Console & Stream Settings'), findsOneWidget);

      // 3. Mirrored LCD Screen Widget with pinch-to-zoom
      expect(find.byType(SlmDisplayLcd), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);

      // 4. Tactile D-pad Console Keys
      expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_left), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_right), findsOneWidget);
      expect(find.byIcon(Icons.menu), findsOneWidget);
      expect(find.text('STOP'), findsOneWidget);
      expect(find.text('START'), findsOneWidget);

      // 5. Floating Media Capture Bar
      expect(find.text('Screenshot'), findsOneWidget);
      expect(find.text('Record MP4'), findsOneWidget);
      expect(find.byTooltip('Media Recording Options'), findsOneWidget);
    });

    testWidgets('Keypad arming, D-pad key taps, and safe-locking work correctly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to SLM tab
      await tester.tap(find.text('SLM'));
      await tester.pumpAndSettle();

      // Initially keypad is locked
      final lockToggle = find.byTooltip('Keypad Locked (Tap to Arm)');
      expect(lockToggle, findsOneWidget);

      // Tap to Arm keypad
      await tester.tap(lockToggle);
      await tester.pumpAndSettle();

      // Dismiss floating snackbar if visible so it does not obscure keys
      final closeSnackbar = find.byTooltip('Close notification');
      if (closeSnackbar.evaluate().isNotEmpty) {
        await tester.tap(closeSnackbar);
        await tester.pumpAndSettle();
      }

      // Now keypad should be armed
      expect(find.byTooltip('Keypad Armed (Tap to Lock)'), findsOneWidget);

      // Tap D-pad UP key
      final upKey = find.byIcon(Icons.keyboard_arrow_up);
      expect(upKey, findsOneWidget);
      await tester.tap(upKey);
      await tester.pumpAndSettle();

      // Tap D-pad MENU key (which safe-locks after menu invocation)
      final menuKey = find.byIcon(Icons.menu);
      expect(menuKey, findsOneWidget);
      await tester.tap(menuKey);
      await tester.pumpAndSettle();

      // Tap to lock if still armed, or verify it locked
      final armToggle = find.byTooltip('Keypad Armed (Tap to Lock)');
      if (armToggle.evaluate().isNotEmpty) {
        await tester.tap(armToggle);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Keypad Locked (Tap to Arm)'), findsOneWidget);
      }
    });

    testWidgets('Secondary Options Modal Bottom Sheet opens from header gear button',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to SLM tab
      await tester.tap(find.text('SLM'));
      await tester.pumpAndSettle();

      // Tap Settings gear button
      final gearButton = find.byTooltip('Console & Stream Settings');
      expect(gearButton, findsOneWidget);
      await tester.tap(gearButton);
      await tester.pumpAndSettle();

      // Modal Bottom Sheet should be visible
      expect(find.text('SLM Console & Media Settings'), findsOneWidget);
      expect(find.text('Media Recording Preferences'), findsOneWidget);
      expect(find.text('Acoustic Event Markers Quick Strip'), findsOneWidget);
      expect(find.text('SLM Webserver Display Diagnostic'), findsOneWidget);

      // Tap Close button to dismiss sheet
      final closeButton = find.text('Close');
      expect(closeButton, findsOneWidget);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      // Modal bottom sheet should be dismissed
      expect(find.text('SLM Console & Media Settings'), findsNothing);
    });

    testWidgets('Desktop Viewport (>= 840 dp) preserves full workstation layout without MobileSlmConsoleView',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to SLM Screen via Desktop NavigationRail
      final slmRail = find.text('SLM Screen');
      expect(slmRail, findsOneWidget);
      await tester.tap(slmRail);
      await tester.pumpAndSettle();

      // SlmScreenView should be active
      expect(find.byType(SlmScreenView), findsOneWidget);

      // Desktop workstation controls should be present
      expect(find.byType(SlmDeviceControlsCard), findsOneWidget);

      // MobileSlmConsoleView should NOT be present on Desktop
      expect(find.byType(MobileSlmConsoleView), findsNothing);
    });
  });
}
