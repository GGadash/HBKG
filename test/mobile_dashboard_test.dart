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
      expect(find.text('LAF'), findsWidgets); // ChoiceChip & Title
      expect(find.text('dB'), findsWidgets);
      expect(find.text('Start'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);
      expect(find.byIcon(Icons.drag_handle), findsOneWidget);

      // Verify Metric Quick Chips
      expect(find.text('Fast A'), findsOneWidget);
      expect(find.text('Leq,t'), findsOneWidget);
      expect(find.text('Slow A'), findsOneWidget);
      expect(find.text('Fast C'), findsOneWidget);
      expect(find.text('Flat Z'), findsOneWidget);

      // Verify Bottom Section Cards
      expect(find.text('1/3-Octave Live Spectrum'), findsOneWidget);
      expect(find.text('Acoustic Event Markers'), findsOneWidget);
      expect(find.text('Integrating Cumulative Leq'), findsOneWidget);
    });

    testWidgets('Tapping metric quick chip switches primary digital display',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Default metric is LAF
      expect(find.text('Fast A-Weighted Live'), findsOneWidget);

      // Tap 'Leq,t' chip
      final leqChipFinder = find.text('Leq,t');
      expect(leqChipFinder, findsOneWidget);
      await tester.tap(leqChipFinder);
      await tester.pumpAndSettle();

      // Verify subtitle switched to Short-Term Leq
      expect(find.text('Short-Term Leq (~125ms)'), findsOneWidget);

      // Tap 'Flat Z' chip (scroll into view first)
      final zChipFinder = find.text('Flat Z');
      expect(zChipFinder, findsOneWidget);
      await tester.ensureVisible(zChipFinder);
      await tester.pumpAndSettle();
      await tester.tap(zChipFinder);
      await tester.pumpAndSettle();

      // Verify subtitle switched to Flat Z-Weighted Live
      expect(find.text('Flat Z-Weighted Live'), findsOneWidget);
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
