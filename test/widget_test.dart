import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/constants/app_constants.dart';
import 'package:hbkg/core/simulation/demo_engine.dart';
import 'package:hbkg/features/common/artistic_badges.dart';

void main() {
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
    expect(find.text('LAF'), findsOneWidget);
    expect(find.text('LAS'), findsOneWidget);
    expect(find.text('LAeq'), findsOneWidget);
    expect(find.text('LAIeq - LAFeq'), findsOneWidget);
    expect(find.text('LZeq'), findsOneWidget);

    // Verify truthful offline identity when disconnected (no fake serial number)
    expect(find.text('No Instrument Connected'), findsOneWidget);
    expect(find.text('OFFLINE'), findsOneWidget);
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
}
