import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/features/frequency/frequency_analysis_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });

  group('Milestone 4: Mobile Frequency Analysis Tests', () {
    testWidgets(
        'Mobile Portrait Viewport (< 600 dp) renders MobileFrequencyView with HUD, Spectrum, and Ribbon',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892); // Standard modern Android phone (e.g. Galaxy S24 / Pixel 8)
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to 'Spectrum' tab on mobile NavigationBar
      final spectrumTab = find.text('Spectrum');
      expect(spectrumTab, findsOneWidget);
      await tester.tap(spectrumTab);
      await tester.pumpAndSettle();

      // 1. MobileFrequencyView must be active
      expect(find.byType(MobileFrequencyView), findsOneWidget);
      expect(find.byType(FrequencyAnalysisScreen), findsOneWidget);

      // Desktop-specific report should NOT be present on mobile
      expect(find.byType(OctaveAnalysisReportWidget), findsNothing);

      // 2. Top HUD Banner
      expect(find.text('Total Broadband (A / C / Z)'), findsOneWidget);
      expect(find.text('LIVE'), findsOneWidget);
      expect(find.text('Total'), findsWidgets);

      // Weighting metric pills
      expect(find.text('LZeq,t'), findsOneWidget);
      expect(find.text('LCeq,t'), findsOneWidget);
      expect(find.text('LAeq,t'), findsOneWidget);

      // 3. Mode selector strip & buttons in ribbon
      expect(find.text('Live'), findsOneWidget);
      expect(find.text('Measuring'), findsOneWidget);
      expect(find.text('Saved'), findsOneWidget);

      // Metric toggle chips
      expect(find.text('Leq'), findsOneWidget);
      expect(find.text('L'), findsOneWidget);

      // Action buttons
      expect(find.byTooltip('1/3-Octave Data Table'), findsOneWidget);
      expect(find.byTooltip('Frequency & Plot Settings'), findsOneWidget);
    });

    testWidgets('Touch Scrubber gesture highlights frequency band and updates HUD',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Spectrum tab
      await tester.tap(find.text('Spectrum'));
      await tester.pumpAndSettle();

      // Initial state: Total broadband
      expect(find.text('Total Broadband (A / C / Z)'), findsOneWidget);

      // Tap near the center of the spectrum to scrub to a frequency band
      final cardFinder = find.byType(Card);
      expect(cardFinder, findsOneWidget);

      // Tap into the chart area
      await tester.tapAt(tester.getCenter(cardFinder));
      await tester.pumpAndSettle();

      // Cursor should now be active, showing a frequency band tag (Hz)
      expect(find.byIcon(Icons.touch_app), findsOneWidget);
      expect(find.textContaining('Hz'), findsWidgets);

      // Tap 'Reset' button in HUD to clear cursor
      final totalReset = find.text('Reset');
      expect(totalReset, findsOneWidget);
      await tester.tap(totalReset);
      await tester.pumpAndSettle();

      // Should return to Total Broadband view
      expect(find.text('Total Broadband (A / C / Z)'), findsOneWidget);
    });

    testWidgets('Mode switching and Metric toggles work correctly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Spectrum tab
      await tester.tap(find.text('Spectrum'));
      await tester.pumpAndSettle();

      // Switch to 'Measuring' mode
      await tester.tap(find.text('Measuring'));
      await tester.pumpAndSettle();
      expect(find.text('MEASURING'), findsOneWidget);

      // Switch to 'Saved' mode
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(find.text('SAVED'), findsOneWidget);

      // Switch back to 'Live' mode
      await tester.tap(find.text('Live'));
      await tester.pumpAndSettle();
      expect(find.text('LIVE'), findsOneWidget);

      // Switch metric from Leq to L
      await tester.tap(find.text('L'));
      await tester.pumpAndSettle();

      // HUD should now display LZF, LCF, LAF instantaneous labels
      expect(find.text('LZF'), findsOneWidget);
      expect(find.text('LCF'), findsOneWidget);
      expect(find.text('LAF'), findsOneWidget);
    });

    testWidgets('1/3-Octave Tabular Data Sheet opens and displays values',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Spectrum tab
      await tester.tap(find.text('Spectrum'));
      await tester.pumpAndSettle();

      // Tap Data Table button in ribbon
      final tableButton = find.byTooltip('1/3-Octave Data Table');
      expect(tableButton, findsOneWidget);
      await tester.tap(tableButton);
      await tester.pumpAndSettle();

      // Sheet should be visible
      expect(find.text('1/3-Octave Data Table'), findsOneWidget);
      expect(find.text('LZ [dB]'), findsOneWidget);
      expect(find.text('LC [dB]'), findsOneWidget);
      expect(find.text('LA [dB]'), findsOneWidget);

      // Close sheet
      final closeButton = find.byIcon(Icons.close);
      expect(closeButton, findsOneWidget);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      // Sheet dismissed
      expect(find.text('1/3-Octave Data Table'), findsNothing);
    });

    testWidgets('Frequency Settings Sheet opens and allows configuration',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Spectrum tab
      await tester.tap(find.text('Spectrum'));
      await tester.pumpAndSettle();

      // Tap Settings gear in ribbon
      final gearButton = find.byTooltip('Frequency & Plot Settings');
      expect(gearButton, findsOneWidget);
      await tester.tap(gearButton);
      await tester.pumpAndSettle();

      // Sheet should be visible
      expect(find.text('Frequency Analysis Settings'), findsOneWidget);
      expect(find.text('Extended dB Range (0–140 dB)'), findsOneWidget);
      expect(find.text('Histogram Style'), findsOneWidget);
      expect(find.text('Color Palette'), findsOneWidget);
      expect(find.text('Spectrum Range Mode'), findsOneWidget);
      expect(find.textContaining('Acoustic Compliance:'), findsOneWidget);

      // Close sheet
      final closeButton = find.text('Close');
      expect(closeButton, findsOneWidget);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      // Sheet dismissed
      expect(find.text('Frequency Analysis Settings'), findsNothing);
    });

    testWidgets('Mobile Landscape Viewport (892 x 412) renders full-width precision scrubber',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(892, 412); // Phone in Landscape mode
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // In landscape phone, bottom nav bar is present
      final spectrumTab = find.text('Spectrum');
      expect(spectrumTab, findsOneWidget);
      await tester.tap(spectrumTab);
      await tester.pumpAndSettle();

      // MobileFrequencyView should be active
      expect(find.byType(MobileFrequencyView), findsOneWidget);

      // Floating action button for settings in landscape
      expect(find.byType(FloatingActionButton), findsOneWidget);

      // Mode badge in top left
      expect(find.text('LIVE'), findsOneWidget);
    });

    testWidgets('Desktop Viewport (>= 840 dp) preserves full workstation layout without MobileFrequencyView',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const HbkgApp());
      await tester.pumpAndSettle();

      // Navigate to Spectrum tab via NavigationRail
      final spectrumRail = find.text('Frequency');
      expect(spectrumRail, findsOneWidget);
      await tester.tap(spectrumRail);
      await tester.pumpAndSettle();

      // Desktop OctaveAnalysisReportWidget should be present
      expect(find.byType(OctaveAnalysisReportWidget), findsOneWidget);

      // MobileFrequencyView should NOT be present on Desktop
      expect(find.byType(MobileFrequencyView), findsNothing);
    });
  });
}
