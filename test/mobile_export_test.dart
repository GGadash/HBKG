import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/models/slm_state.dart';
import 'package:hbkg/features/export/export_screen.dart';
import 'package:hbkg/features/export/widgets/mobile_export_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

class FakeSharePlatform extends SharePlatform {
  ShareParams? lastParams;

  @override
  Future<ShareResult> share(ShareParams params) async {
    lastParams = params;
    return const ShareResult('success', ShareResultStatus.success);
  }
}

void main() {
  late FakeSharePlatform fakeShare;

  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
    fakeShare = FakeSharePlatform();
    SharePlatform.instance = fakeShare;
  });

  group('Milestone 9: Mobile Export & Native Android Share Center Tests', () {
    testWidgets(
        'Mobile Portrait Viewport (< 600 dp) renders MobileExportView with Hero Card, Format Cards, and Action Buttons',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      // 1. MobileExportView must be active, desktop master card must NOT be present
      expect(find.byType(MobileExportView), findsOneWidget);
      expect(find.byType(ExportScreen), findsOneWidget);
      expect(find.text('EXPORT CENTER'), findsNothing);

      // 2. Hero Header Card
      expect(find.text('Export & Share Center'), findsOneWidget);
      expect(find.text('Generate & Share Standard Acoustic Reports'), findsOneWidget);
      expect(find.text('Edit Project Tags & GPS'), findsOneWidget);

      // 3. Format Options Cards
      expect(find.text('CSV Spreadsheet'), findsOneWidget);
      expect(find.text('Excel Workbook'), findsOneWidget);
      expect(find.text('JSON Data Stream'), findsOneWidget);
      expect(find.text('PDF Report Document'), findsOneWidget);
      expect(find.text('HBK BKC Container'), findsOneWidget);

      // 4. Switches
      expect(find.text('Include 1/3-Octave Bands (31 columns)'), findsOneWidget);
      expect(find.text('Embed Metadata Headers & Geolocation'), findsOneWidget);

      // 5. Action Buttons
      expect(find.text('Save File'), findsOneWidget);
      expect(find.text('Export & Share'), findsOneWidget);
    });

    testWidgets('Format selection card tap updates selected format',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      // Tap Excel Workbook
      final xlsxCard = find.text('Excel Workbook');
      await tester.ensureVisible(xlsxCard);
      await tester.tap(xlsxCard);
      await tester.pumpAndSettle();
      expect(find.textContaining('.xlsx'), findsWidgets);

      // Tap JSON Data Stream
      final jsonCard = find.text('JSON Data Stream');
      await tester.ensureVisible(jsonCard);
      await tester.tap(jsonCard);
      await tester.pumpAndSettle();
      expect(find.textContaining('.json'), findsWidgets);

      // Tap PDF Report Document
      final pdfCard = find.text('PDF Report Document');
      await tester.ensureVisible(pdfCard);
      await tester.tap(pdfCard);
      await tester.pumpAndSettle();
      expect(find.textContaining('.pdf'), findsWidgets);

      // Tap HBK BKC Container
      final bkcCard = find.text('HBK BKC Container');
      await tester.ensureVisible(bkcCard);
      await tester.tap(bkcCard);
      await tester.pumpAndSettle();
      expect(find.textContaining('.total.bkc'), findsWidgets);
    });

    testWidgets('Switches toggle spectrum bands and metadata headers correctly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      // Toggle Spectrum Bands switch
      final spectrumSwitch = find.widgetWithText(SwitchListTile, 'Include 1/3-Octave Bands (31 columns)');
      expect(spectrumSwitch, findsOneWidget);
      await tester.ensureVisible(spectrumSwitch);
      await tester.tap(spectrumSwitch);
      await tester.pumpAndSettle();

      // Toggle Metadata Headers switch
      final metadataSwitch = find.widgetWithText(SwitchListTile, 'Embed Metadata Headers & Geolocation');
      expect(metadataSwitch, findsOneWidget);
      await tester.ensureVisible(metadataSwitch);
      await tester.tap(metadataSwitch);
      await tester.pumpAndSettle();
    });

    testWidgets('Informative filename preview updates dynamically when changing format',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      // Initial format is CSV -> filename preview ends with .csv
      expect(find.textContaining('.csv'), findsWidgets);

      // Switch to XLSX -> filename preview ends with .xlsx
      final xlsxCard = find.text('Excel Workbook');
      await tester.ensureVisible(xlsxCard);
      await tester.tap(xlsxCard);
      await tester.pumpAndSettle();
      expect(find.textContaining('.xlsx'), findsWidgets);

      // Switch to JSON -> filename preview ends with .json
      final jsonCard = find.text('JSON Data Stream');
      await tester.ensureVisible(jsonCard);
      await tester.tap(jsonCard);
      await tester.pumpAndSettle();
      expect(find.textContaining('.json'), findsWidgets);

      // Switch to PDF -> filename preview ends with .pdf
      final pdfCard = find.text('PDF Report Document');
      await tester.ensureVisible(pdfCard);
      await tester.tap(pdfCard);
      await tester.pumpAndSettle();
      expect(find.textContaining('.pdf'), findsWidgets);

      // Switch to BKC -> filename preview ends with .total.bkc
      final bkcCard = find.text('HBK BKC Container');
      await tester.ensureVisible(bkcCard);
      await tester.tap(bkcCard);
      await tester.pumpAndSettle();
      expect(find.textContaining('.total.bkc'), findsWidgets);
    });

    testWidgets('Save File button executes export and displays success banner',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(ExportScreen));
      final appState = Provider.of<AppState>(context, listen: false);
      appState.setConnectionStatus(ConnectionStatus.demo);
      await tester.pumpAndSettle();

      // Tap Save File
      final saveButton = find.widgetWithText(OutlinedButton, 'Save File');
      expect(saveButton, findsOneWidget);
      await tester.ensureVisible(saveButton);

      await tester.runAsync(() async {
        await tester.tap(saveButton);
        await Future.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();

      // Verify success card is rendered with file path
      expect(find.text('Export Saved Successfully!'), findsOneWidget);
      expect(find.textContaining('Path:'), findsWidgets);
    });

    testWidgets('Export & Share button executes export and triggers native share',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(ExportScreen));
      final appState = Provider.of<AppState>(context, listen: false);
      appState.setConnectionStatus(ConnectionStatus.demo);
      await tester.pumpAndSettle();

      // Tap Export & Share
      final shareButton = find.widgetWithText(FilledButton, 'Export & Share');
      expect(shareButton, findsOneWidget);
      await tester.ensureVisible(shareButton);

      await tester.runAsync(() async {
        await tester.tap(shareButton);
        await Future.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();

      // Verify FakeSharePlatform was invoked with the exported file
      expect(fakeShare.lastParams, isNotNull);
      expect(fakeShare.lastParams!.files, isNotNull);
      expect(fakeShare.lastParams!.files!.isNotEmpty, isTrue);
      expect(fakeShare.lastParams!.subject, contains('HBKG'));
      expect(find.text('Export Saved Successfully!'), findsOneWidget);
    });

    testWidgets('Phone Landscape Viewport (892 x 412) renders without layout overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(892, 412);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      // Verify MobileExportView is rendered cleanly in phone landscape
      expect(find.byType(MobileExportView), findsOneWidget);
      expect(find.text('Export & Share Center'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Desktop Viewport (>= 840 dp) preserves workstation ExportScreen layout',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp(initialIndex: 5));
      await tester.pumpAndSettle();

      // Desktop layout must NOT have MobileExportView
      expect(find.byType(MobileExportView), findsNothing);
      expect(find.byType(ExportScreen), findsOneWidget);

      // Desktop layout must have EXPORT CENTER header
      expect(find.text('EXPORT CENTER'), findsOneWidget);
      expect(find.textContaining('Export active session measurements into standardized acoustic data formats'), findsOneWidget);
    });
  });
}
