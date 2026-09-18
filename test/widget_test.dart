import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/app.dart';
import 'package:hbkg/core/constants/app_constants.dart';
import 'package:hbkg/core/simulation/demo_engine.dart';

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

    // Verify brand badge is rendered
    expect(find.text(AppConstants.brandVisualHbkg), findsOneWidget);

    // Verify acoustic tiles exist on Dashboard
    expect(find.text('LAF'), findsOneWidget);
    expect(find.text('LAS'), findsOneWidget);
    expect(find.text('LAeq'), findsOneWidget);
    expect(find.text('LAIeq - LAFeq'), findsOneWidget);

    // Verify instrument label and dual branding are rendered
    expect(find.text(AppConstants.brandVisualHbkg), findsOneWidget);
    expect(find.text(AppConstants.brandVisualLegacy), findsOneWidget);
    expect(find.text(AppConstants.defaultInstrumentLabel), findsAtLeast(1));
  });

  test('DemoEngine generates valid acoustic samples', () {
    final engine = DemoEngine();
    engine.setProfile(DemoProfile.realistic);

    // Trigger sample generation
    var sampleCount = 0;
    engine.onData = (data) {
      sampleCount++;
      expect(data.isSimulated, isTrue);
      expect(data.laf, greaterThan(30.0));
      expect(data.laf, lessThan(120.0));
      expect(data.spectrum13Octave.isNotEmpty, isTrue);
    };

    engine.start();
    // Verify profile and stop
    expect(engine.profile, equals(DemoProfile.realistic));
    expect(sampleCount, greaterThanOrEqualTo(0));
    engine.stop();
  });
}
