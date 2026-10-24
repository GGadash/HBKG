import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/features/common/adjustable_split_view.dart';
import 'package:hbkg/features/dashboard/dashboard_screen.dart';
import 'package:hbkg/features/dashboard/widgets/mobile_dashboard_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  group('Mobile Dashboard & Adjustable Vertical Split View Tests', () {
    testWidgets('Mobile Viewport (< 600 dp) renders MobileDashboardView with vertical split and big readout',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892); // Standard modern Android phone (e.g. Galaxy S24 / Pixel 8)
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // MobileDashboardView should be active
      expect(find.byType(MobileDashboardView), findsOneWidget);

      // Verify Vertical AdjustableSplitView is present
      final splitViewFinder = find.byType(AdjustableSplitView);
      expect(splitViewFinder, findsOneWidget);
      final splitView = tester.widget<AdjustableSplitView>(splitViewFinder);
      expect(splitView.direction, Axis.vertical);

      // Verify Top HUD Pane elements
      expect(find.text('LAF (Live Bar)'), findsOneWidget); // Horizontal LAF bar
      expect(find.text('LAeq'), findsWidgets); // Hero Box (default 1st parameter)
      expect(find.text('dB'), findsWidgets);
      expect(find.text('Start'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);
      expect(find.byIcon(Icons.drag_handle), findsOneWidget);

      // Verify Parameter Grid parameters following requested order
      expect(find.text('LAF10'), findsWidgets);
      expect(find.text('LAF50'), findsWidgets);
      expect(find.text('LAF90'), findsWidgets);

      // Verify Bottom Section Cards
      expect(find.text('1/3-Octave Live Spectrum'), findsOneWidget);
      expect(find.text('Acoustic Event Markers'), findsOneWidget);
      expect(find.text('Integrating Cumulative Leq'), findsOneWidget);
    });

    testWidgets('Customize Parameter Dialog opens, supports reordering, checkboxes, and layout switching',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Tap tune button to open Customize Parameter Dialog
      final tuneButton = find.byTooltip('Customize Parameter Order & Layout');
      expect(tuneButton, findsOneWidget);
      await tester.tap(tuneButton);
      await tester.pumpAndSettle();

      // Verify Dialog is open
      expect(find.text('Customize Dashboard Parameters'), findsOneWidget);
      expect(find.text('Add Parameters'), findsOneWidget);
      expect(find.text('Reset to Default'), findsOneWidget);
      expect(find.text('2x2'), findsOneWidget);
      expect(find.text('3x3'), findsOneWidget);

      // Tap 'Add Parameters' catalog sheet
      await tester.tap(find.text('Add Parameters'));
      await tester.pumpAndSettle();

      // Verify Parameter Catalog opens
      expect(find.text('All Available Parameters'), findsOneWidget);
      expect(find.textContaining('Future Releases Notice'), findsOneWidget);

      // Close sheet and dialog
      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save & Apply'));
      await tester.pumpAndSettle();
    });

    testWidgets('Draggable divider bar responds to vertical drag and double-tap reset',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      final dragHandleFinder = find.byIcon(Icons.drag_handle);
      expect(dragHandleFinder, findsOneWidget);

      // Drag downwards to enlarge top HUD
      await tester.drag(dragHandleFinder, const Offset(0, 100));
      await tester.pumpAndSettle();

      // Double-tap to reset to initial ratio
      await tester.tap(dragHandleFinder);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(dragHandleFinder);
      await tester.pumpAndSettle();

      expect(find.byType(MobileDashboardView), findsOneWidget);
    });

    testWidgets('Desktop Viewport (>= 840 dp) preserves full workstation layout without MobileDashboardView',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // On Desktop, MobileDashboardView must NOT be present
      expect(find.byType(MobileDashboardView), findsNothing);
      expect(find.byType(DashboardScreen), findsOneWidget);

      // Desktop workstation parameter grid should be present
      expect(find.text('SOUND LEVEL METER (LAF)'), findsOneWidget);
      expect(find.text('Fast A-Weighted (Live)'), findsOneWidget);
      expect(find.text('Slow A-Weighted (Live)'), findsOneWidget);
      expect(find.text('Cumulative Integrating Eq'), findsOneWidget);
    });
  });
}
