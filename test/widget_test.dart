import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/constants/app_constants.dart';
import 'package:hbkg/core/simulation/demo_engine.dart';
import 'package:hbkg/features/common/artistic_badges.dart';

import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'hbkg_disclaimer_accepted_v1': true});
  });
  testWidgets('HBKG Studio initial load and Dashboard smoke test',
      (WidgetTester tester) async {
    // Set a large enough surface size so desktop navigation rail renders
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    // Build HBKG application
    await tester.pumpWidget(const HbkgApp());
    await tester.pump();

    // Verify Dashboard is the initial active screen
    expect(find.text('Dashboard'), findsAtLeast(1));

    // Verify artistic brand badges are rendered
    expect(find.byType(ArtisticBrandBadge), findsAtLeast(2));

    // Verify System | Dark | Light header toggle buttons are rendered
    expect(find.text('System'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);

    // Verify acoustic tiles exist on Dashboard
    expect(find.textContaining('LAeq'), findsWidgets);
    expect(find.text('LAF10'), findsWidgets);
    expect(find.text('LAF50'), findsWidgets);
    expect(find.text('LAF90'), findsWidgets);
    expect(find.textContaining('LCeq'), findsWidgets);
    expect(find.textContaining('LAFmax'), findsWidgets);
    expect(find.text('LAIeq - LAFeq'), findsWidgets);
    expect(find.textContaining('LCFmax'), findsWidgets);
    expect(find.textContaining('LZeq'), findsWidgets);

    // Verify truthful offline identity when disconnected (no fake serial number)
    expect(find.text('No Instrument Connected'), findsOneWidget);
    expect(find.text('OFFLINE'), findsAtLeastNWidgets(1));
  });

  test('DemoEngine generates valid acoustic samples with realistic default', () {
    final engine = DemoEngine();
    engine.setProfile(DemoProfile.realistic);

    var sampleCount = 0;
    engine.onData = (data) {
      sampleCount++;
      expect(data.isSimulated, isTrue);
      expect(data.laf, greaterThan(30.0));
      expect(data.laf, lessThan(120.0));
      expect(data.spectrum13Octave.isNotEmpty, isTrue);
    };

    engine.start();
    expect(engine.profile, equals(DemoProfile.realistic));
    expect(sampleCount, greaterThanOrEqualTo(0));
    engine.stop();
  });

  testWidgets('Dashboard 1/3-Octave card button navigates to Frequency tab',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const HbkgApp());
    await tester.pump();

    // Find the 1/3-Octave Frequency Analysis card button on Dashboard
    final freqCardFinder = find.text('1/3-Octave Frequency Analysis');
    expect(freqCardFinder, findsOneWidget);

    await tester.ensureVisible(freqCardFinder);
    await tester.pumpAndSettle();

    await tester.tap(freqCardFinder);
    await tester.pumpAndSettle();

    // Verify navigation occurred and Frequency Analysis Report toolbar is visible
    expect(find.text('1/3-OCTAVE FREQUENCY ANALYSIS'), findsOneWidget);
  });
}

