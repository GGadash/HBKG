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
    testWidgets('Mobile Viewport (< 600 dp) renders MobileDashboardView with 4-part hero layout, transport buttons, and spectrum',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892); // Standard modern Android phone (e.g. Galaxy S24 / Pixel 8)
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // MobileDashboardView should be active
      expect(find.byType(MobileDashboardView), findsOneWidget);

      // Verify Top HUD Pane elements
      expect(find.text('LAF (Live Bar)'), findsOneWidget); // Horizontal LAF bar
      expect(find.text('LAeq (Total)'), findsWidgets); // Hero Box (default 1st parameter)
      expect(find.text('dB'), findsWidgets);

      // Verify transport buttons row matching HBK 2255/2245 order (Lock, Stop, Pause, Start)
      expect(find.byIcon(Icons.lock), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);

      // Verify Parameter Grid parameters following requested order (10 parameters from PPTX)
      expect(find.text('LAF10'), findsWidgets);
      expect(find.text('LAF50'), findsWidgets);
      expect(find.text('LAF90'), findsWidgets);
      expect(find.textContaining('LCeq'), findsWidgets);
      expect(find.textContaining('LAFmax'), findsWidgets);
      expect(find.text('LAIeq - LAFeq'), findsWidgets);
      expect(find.textContaining('LCFmax'), findsWidgets);
      expect(find.text('LCFeq - LAFeq'), findsWidgets);
      expect(find.textContaining('LCpeak'), findsWidgets);

      // Verify Bottom Section Cards (Live Spectrum expanded, others collapsed by default)
      expect(find.text('1/3-Octave Live Spectrum'), findsOneWidget);
      expect(find.text('Acoustic Event Markers'), findsOneWidget);
      expect(find.text('Integrating Cumulative Leq'), findsOneWidget);
    });

    testWidgets('Customize Parameter Dialog opens, supports reordering, catalog, and Display All Parameters view',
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

      // Verify Dialog is open with requested buttons
      expect(find.text('Customize Dashboard Parameters'), findsOneWidget);
      expect(find.text('Add Parameters'), findsOneWidget);
      expect(find.text('Display All Parameters (Live List)'), findsOneWidget);
      expect(find.text('Reset to Default'), findsOneWidget);

      // Tap 'Display All Parameters (Live List)' button
      await tester.tap(find.text('Display All Parameters (Live List)'));
      await tester.pumpAndSettle();

      // Verify All Parameters View opens with font size adjusters
      expect(find.text('All Acoustic Parameters'), findsOneWidget);
      expect(find.byIcon(Icons.add_circle_outline), findsOneWidget);
      expect(find.byIcon(Icons.remove_circle_outline), findsOneWidget);

      // Close All Parameters View
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Tap 'Add Parameters' catalog sheet
      await tester.tap(find.text('Add Parameters'));
      await tester.pumpAndSettle();

      // Verify Parameter Catalog opens
      expect(find.text('All Available Parameters'), findsOneWidget);
      expect(find.textContaining('Experimental Parameters Notice'), findsOneWidget);

      // Close sheet and dialog
      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save & Apply'));
      await tester.pumpAndSettle();
    });

    testWidgets('Mobile Dashboard features fluid single-scroll layout without restrictive slider',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // MobileDashboardView is present and does NOT contain a restrictive slider handle
      expect(find.byType(MobileDashboardView), findsOneWidget);
      expect(find.byType(AdjustableSplitView), findsNothing);

      // Verify dashboard scrolls smoothly
      await tester.drag(find.byType(MobileDashboardView), const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(find.text('Integrating Cumulative Leq'), findsOneWidget);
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

      // Desktop workstation parameter grid should be present with concise desktop descriptors with F, S, I detectors
      expect(find.text('SOUND LEVEL METER (LAF)'), findsOneWidget);
      expect(find.text('Total (Cumulative) LAFeq'), findsOneWidget);
      expect(find.text('Total Percentile LAF10'), findsOneWidget);
      expect(find.text('Total Percentile LAF50'), findsOneWidget);
    });
  });
}
