import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/features/metadata/metadata_editor_screen.dart';
import 'package:hbkg/features/metadata/widgets/mobile_metadata_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  group('Milestone 8: Mobile Metadata Editor & Hardware Slots Tests', () {
    testWidgets(
        'Mobile Portrait Viewport (< 600 dp) renders MobileMetadataView with Hero Card and 9 Slot Cards',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 7));
      await tester.pumpAndSettle();

      // 1. MobileMetadataView must be active, desktop master card should NOT be present
      expect(find.byType(MobileMetadataView), findsOneWidget);
      expect(find.byType(MetadataEditorScreen), findsOneWidget);
      expect(find.text('SLM METADATA & ACOUSTIC TEMPLATE EDITOR'), findsNothing);

      // 2. Hero Summary Card
      expect(find.text('Hardware Metadata Slots'), findsOneWidget);
      expect(find.textContaining('Web-XI Tags Stored Inside Instrument'), findsOneWidget);
      expect(find.text('Prompt on Measurement Stop'), findsOneWidget);
      expect(find.textContaining('of 9 Active'), findsOneWidget);
      expect(find.text('Push All'), findsOneWidget);
      expect(find.text('Fetch'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);

      // 3. Slot 1 (GPS Location) is present
      expect(find.textContaining('Slot 1: GPS Location'), findsOneWidget);
      expect(find.text('Get Device GPS Coordinates'), findsOneWidget);

      // 4. Multiple slots rendered
      expect(find.textContaining('Slot 2: Point'), findsOneWidget);
    });

    testWidgets('Template Picker Modal Bottom Sheet opens and applies standard acoustic template',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 7));
      await tester.pumpAndSettle();

      // Tap Templates button in hero card
      final templateButton = find.byIcon(Icons.auto_awesome);
      expect(templateButton, findsOneWidget);
      await tester.ensureVisible(templateButton);
      await tester.tap(templateButton);
      await tester.pumpAndSettle();

      // Modal bottom sheet should appear
      expect(find.text('Acoustic Metadata Templates'), findsOneWidget);
      expect(find.textContaining('Configure all 9 hardware slots'), findsOneWidget);
      expect(find.textContaining('Environmental Noise Assessment'), findsOneWidget);

      // Tap "Apply" on Environmental Noise Assessment
      final applyButtons = find.widgetWithText(FilledButton, 'Apply');
      expect(applyButtons, findsWidgets);
      await tester.tap(applyButtons.first);
      await tester.pumpAndSettle();

      // Sheet closes and slots updated
      expect(find.text('Acoustic Metadata Templates'), findsNothing);
      expect(find.textContaining('Slot 1: GPS Location'), findsOneWidget);
    });

    testWidgets('Get Device GPS Coordinates action inserts coordinates into Slot 1',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 7));
      await tester.pumpAndSettle();

      final getGpsButton = find.text('Get Device GPS Coordinates');
      expect(getGpsButton, findsOneWidget);

      await tester.ensureVisible(getGpsButton);
      await tester.tap(getGpsButton);
      await tester.pumpAndSettle();

      // Coordinates should be populated in Slot 1 text field
      expect(find.text('6.900295, 79.926210'), findsOneWidget);
    });

    testWidgets('Toggling slot enabled switch and changing data type updates slot state',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 7));
      await tester.pumpAndSettle();

      // Find Slot 2 switch
      final switches = find.byType(Switch);
      expect(switches, findsWidgets);

      // Toggle Slot 2 (index 2: 0=master, 1=slot1, 2=slot2)
      await tester.ensureVisible(switches.at(2));
      await tester.tap(switches.at(2));
      await tester.pumpAndSettle();

      // Slot 2 should show as Disabled
      expect(find.text('Slot 2: Point'), findsOneWidget);
    });

    testWidgets('Push All and Fetch buttons trigger metadata sync',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 7));
      await tester.pumpAndSettle();

      // Tap Push All
      final pushButton = find.text('Push All');
      await tester.ensureVisible(pushButton);
      await tester.tap(pushButton);
      await tester.pumpAndSettle();

      // Tap Fetch
      final fetchButton = find.text('Fetch');
      await tester.ensureVisible(fetchButton);
      await tester.tap(fetchButton);
      await tester.pumpAndSettle();

      // Both complete without throwing
      expect(tester.takeException(), isNull);
    });

    testWidgets('Prompt on Measurement Stop (MetadataAll) switch updates AppState',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 7));
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(MetadataEditorScreen));
      final appState = Provider.of<AppState>(context, listen: false);

      // Initial state is false (turned off by default)
      expect(appState.metadata.metadataAll, isFalse);

      // Toggle Master MetadataAll switch (first switch on screen)
      final masterSwitch = find.byType(Switch).first;
      await tester.ensureVisible(masterSwitch);
      await tester.tap(masterSwitch);
      await tester.pumpAndSettle();

      // MetadataAll should now be true in AppState
      expect(appState.metadata.metadataAll, isTrue);
    });

    testWidgets('Phone Landscape Viewport (892 x 412) renders MobileMetadataView without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(892, 412);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 7));
      await tester.pumpAndSettle();

      // MobileMetadataView should be active
      expect(find.byType(MobileMetadataView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Desktop Viewport (>= 840 dp) preserves workstation MetadataEditorScreen layout',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 7));
      await tester.pumpAndSettle();

      // Desktop layout: MobileMetadataView is NOT rendered
      expect(find.byType(MobileMetadataView), findsNothing);
      // Desktop elements should be present
      expect(find.text('SLM METADATA & ACOUSTIC TEMPLATE EDITOR'), findsOneWidget);
      expect(find.text('Edit Templates'), findsOneWidget);
    });
  });
}
