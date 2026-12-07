import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/features/files/device_files_screen.dart';
import 'package:hbkg/features/files/widgets/mobile_device_files_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  Future<void> expandAllDateGroups(WidgetTester tester) async {
    final dateHeader1 = find.text('2026-10-18');
    if (dateHeader1.evaluate().isNotEmpty) {
      await tester.tap(dateHeader1);
      await tester.pumpAndSettle();
    }
    final dateHeader2 = find.text('2026-10-17');
    if (dateHeader2.evaluate().isNotEmpty) {
      final scrollable = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(dateHeader2, 100, scrollable: scrollable);
      await tester.tap(dateHeader2);
      await tester.pumpAndSettle();
    }
  }

  group('Milestone 7: Mobile Device Files & SD Card Browser Tests', () {
    testWidgets(
        'Mobile Portrait Viewport (< 600 dp) renders MobileDeviceFilesView with Storage Card, Search, Filter Chips, and Date Groups',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      // Enable Demo mode to populate simulated SLM storage records
      final BuildContext context = tester.element(find.byType(DeviceFilesScreen));
      final appState = Provider.of<AppState>(context, listen: false);
      appState.activateDemoMode();
      await tester.pumpAndSettle();

      // 1. MobileDeviceFilesView must be active, desktop table should NOT be present
      expect(find.byType(MobileDeviceFilesView), findsOneWidget);
      expect(find.byType(DeviceFilesScreen), findsOneWidget);

      // 2. Storage Hero Card
      expect(find.textContaining('Virtual SLM Flash Memory'), findsOneWidget);
      expect(find.textContaining('Storage Free'), findsOneWidget);
      expect(find.byIcon(Icons.sd_storage_outlined), findsOneWidget);

      // 3. Search and Filter Ribbon
      expect(find.byType(TextField), findsOneWidget);
      expect(find.textContaining('All ('), findsOneWidget);
      expect(find.textContaining('Acoustic ('), findsOneWidget);
      expect(find.textContaining('Audio ('), findsOneWidget);

      // 4. Date Groups & Accordions (collapsed by default per user spec; tap to expand)
      expect(find.byType(ExpansionTile), findsWidgets);
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('LOG_0001_TrafficStudy.total.bkc'), findsOneWidget);
      expect(find.textContaining('AUDIO_0001_TrafficStudy.wav'), findsOneWidget);
    });

    testWidgets('Search input filters files by name and keyword',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(DeviceFilesScreen));
      final appState = Provider.of<AppState>(context, listen: false);
      appState.activateDemoMode();
      await tester.pumpAndSettle();

      // Expand all date groups (collapsed by default per user spec)
      await expandAllDateGroups(tester);

      // Verify multiple files are initially visible
      expect(find.textContaining('LOG_0001_TrafficStudy.total.bkc'), findsOneWidget);
      expect(find.textContaining('AUDIO_0001_TrafficStudy.wav'), findsOneWidget);
      expect(find.textContaining('LOG_0003_MachineVibration.bkc'), findsOneWidget);

      // Search for 'Machine'
      final searchInput = find.byType(TextField);
      await tester.enterText(searchInput, 'Machine');
      await tester.pumpAndSettle();

      // Only Machine Vibration should remain
      expect(find.textContaining('LOG_0003_MachineVibration.bkc'), findsOneWidget);
      expect(find.textContaining('LOG_0001_TrafficStudy.total.bkc'), findsNothing);
      expect(find.textContaining('AUDIO_0001_TrafficStudy.wav'), findsNothing);

      // Clear search
      final clearButton = find.byIcon(Icons.clear);
      expect(clearButton, findsOneWidget);
      await tester.tap(clearButton);
      await tester.pumpAndSettle();

      // Expand date groups to verify files return
      await expandAllDateGroups(tester);

      // All files return
      expect(find.textContaining('LOG_0001_TrafficStudy.total.bkc'), findsOneWidget);
      expect(find.textContaining('LOG_0003_MachineVibration.bkc'), findsOneWidget);
    });

    testWidgets('Filter chips segregate Acoustic and Audio files correctly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(DeviceFilesScreen));
      final appState = Provider.of<AppState>(context, listen: false);
      appState.activateDemoMode();
      await tester.pumpAndSettle();

      // Expand all date groups (collapsed by default per user spec)
      await expandAllDateGroups(tester);

      // Tap 'Audio' filter chip (ensure visible in horizontal scroll)
      final audioChip = find.textContaining('Audio (');
      await tester.ensureVisible(audioChip);
      await tester.tap(audioChip);
      await tester.pumpAndSettle();

      // Only .wav should appear
      expect(find.textContaining('.wav'), findsWidgets);
      expect(find.textContaining('LOG_0001_TrafficStudy.total.bkc'), findsNothing);
      expect(find.textContaining('LOG_0003_MachineVibration.bkc'), findsNothing);

      // Tap 'Acoustic' filter chip
      final acousticChip = find.textContaining('Acoustic (');
      await tester.ensureVisible(acousticChip);
      await tester.tap(acousticChip);
      await tester.pumpAndSettle();

      final dateHeader2 = find.text('2026-10-17');
      if (dateHeader2.evaluate().isNotEmpty) {
        await tester.ensureVisible(dateHeader2);
        await tester.tap(dateHeader2);
        await tester.pumpAndSettle();
      }

      // Acoustic files appear, wav does not
      expect(find.textContaining('.wav'), findsNothing);
      expect(find.textContaining('LOG_0001_TrafficStudy.total.bkc'), findsAtLeastNWidgets(1));
      expect(find.textContaining('LOG_0003_MachineVibration.bkc'), findsAtLeastNWidgets(1));

      // Tap 'All' filter chip
      final allChip = find.textContaining('All (');
      await tester.ensureVisible(allChip);
      await tester.tap(allChip);
      await tester.pumpAndSettle();

      expect(find.textContaining('.wav'), findsWidgets);
      expect(find.textContaining('LOG_0001_TrafficStudy.total.bkc'), findsAtLeastNWidgets(1));
    });

    testWidgets('Tapping file card opens File Details Modal Sheet with complete metadata & actions',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(DeviceFilesScreen));
      final appState = Provider.of<AppState>(context, listen: false);
      appState.activateDemoMode();
      await tester.pumpAndSettle();

      // Expand first date group
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();

      // Tap on file tile
      final fileTile = find.textContaining('LOG_0001_TrafficStudy.total.bkc');
      expect(fileTile, findsOneWidget);
      await tester.ensureVisible(fileTile);
      await tester.tap(fileTile);
      await tester.pumpAndSettle();

      // Modal bottom sheet should appear
      expect(find.byIcon(Icons.description_outlined), findsWidgets);
      expect(find.textContaining('Path'), findsWidgets);
      expect(find.text('Analyze in Frequency Screen'), findsOneWidget);
      expect(find.text('Download to Device Storage'), findsOneWidget);
      expect(find.text('Delete from SLM (Level 3)'), findsOneWidget);

      // Close modal
      final closeButton = find.byIcon(Icons.close);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      expect(find.text('Analyze in Frequency Screen'), findsNothing);
    });

    testWidgets('Analyze in Frequency Screen loads demo measurement into Frequency Analysis',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(DeviceFilesScreen));
      final appState = Provider.of<AppState>(context, listen: false);
      appState.activateDemoMode();
      await tester.pumpAndSettle();

      // Expand first date group
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();

      // Tap on total.bkc file tile
      final fileTile = find.textContaining('LOG_0001_TrafficStudy.total.bkc');
      await tester.ensureVisible(fileTile);
      await tester.tap(fileTile);
      await tester.pumpAndSettle();

      // Tap "Analyze in Frequency Screen"
      final analyzeButton = find.text('Analyze in Frequency Screen');
      expect(analyzeButton, findsOneWidget);
      await tester.tap(analyzeButton);
      await tester.pumpAndSettle();

      // activeSavedMeasurement must be populated and we navigated to Frequency Analysis (index 2)
      expect(appState.activeSavedMeasurement, isNotNull);
      expect(appState.activeSavedMeasurement!.fileName, contains('LOG_0001_TrafficStudy.total.bkc'));
      expect(find.textContaining('Frequency Analysis'), findsWidgets);
    });

    testWidgets('Multi-selection checkboxes reveal floating bottom action bar and allow clearing',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(DeviceFilesScreen));
      final appState = Provider.of<AppState>(context, listen: false);
      appState.activateDemoMode();
      await tester.pumpAndSettle();

      // Expand first date group
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();

      // Initially no bottom bar
      expect(find.textContaining('Selected'), findsNothing);
      expect(find.text('Download'), findsNothing);
      expect(find.text('Export .ZIP'), findsNothing);

      // Find checkboxes on the file items
      final checkboxes = find.byType(Checkbox);
      expect(checkboxes, findsWidgets);

      // Select the second checkbox (first file item in the group)
      await tester.ensureVisible(checkboxes.at(1));
      await tester.tap(checkboxes.at(1));
      await tester.pumpAndSettle();

      // Floating bottom sheet should now be visible
      expect(find.text('1 Selected'), findsOneWidget);
      expect(find.text('Clear Selection'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      expect(find.text('Export .ZIP'), findsOneWidget);

      // Tap "Clear Selection"
      final clearSelectionButton = find.text('Clear Selection');
      await tester.tap(clearSelectionButton);
      await tester.pumpAndSettle();

      // Floating bottom sheet should hide
      expect(find.text('1 Selected'), findsNothing);
      expect(find.text('Export .ZIP'), findsNothing);
    });

    testWidgets('Phone Landscape Viewport (892 x 412) renders MobileDeviceFilesView without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(892, 412);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(DeviceFilesScreen));
      final appState = Provider.of<AppState>(context, listen: false);
      appState.activateDemoMode();
      await tester.pumpAndSettle();

      // In phone landscape, MobileDeviceFilesView should still be active
      expect(find.byType(MobileDeviceFilesView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Desktop Viewport (>= 840 dp) preserves workstation DeviceFilesScreen layout',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(DeviceFilesScreen));
      final appState = Provider.of<AppState>(context, listen: false);
      appState.activateDemoMode();
      await tester.pumpAndSettle();

      // Desktop layout: MobileDeviceFilesView is NOT rendered
      expect(find.byType(MobileDeviceFilesView), findsNothing);
      expect(find.textContaining('Internal Memory'), findsWidgets);
    });
  });
}
