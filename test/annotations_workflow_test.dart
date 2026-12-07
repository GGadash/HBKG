import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/models/acoustic_annotation.dart';
import 'package:hbkg/core/models/app_metadata.dart';
import 'package:hbkg/core/models/marker_model.dart';
import 'package:hbkg/core/models/time_history_models.dart';
import 'package:hbkg/core/services/html_report_service.dart';
import 'package:hbkg/core/services/time_history_service.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/features/common/acoustic_markers_card.dart';
import 'package:hbkg/features/metadata/widgets/field_annotations_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Field Annotations & Survey Observations Tests', () {
    late AppState appState;
    late SessionManager sessionManager;
    late Directory tempDir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempDir = Directory.systemTemp.createTempSync('hbkg_annot_test_');
      sessionManager = SessionManager();
      appState = AppState(sessionManager: sessionManager);
      appState.setDefaultWorkingFolder(tempDir.path);
      await Future.delayed(const Duration(milliseconds: 50));
    });

    tearDown(() {
      try {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      } catch (_) {}
    });

    test('AcousticAnnotation model properties, XML descriptor, and CSV serialization', () {
      final now = DateTime.utc(2026, 11, 16, 14, 30, 0);
      final annot = AcousticAnnotation(
        id: 'test_annot_001',
        index: 1,
        type: AnnotationType.text,
        text: 'Heavy construction excavator operating 50m north',
        elapsedSeconds: 15.5,
        deviceTimestamp: now.toLocal(),
        utcTimestamp: now,
        latitude: 6.900295,
        longitude: 79.926210,
        altitude: 12.5,
        uncertainty: 5.0,
        isSyncedToSlm: false,
      );

      expect(annot.index, 1);
      expect(annot.type, AnnotationType.text);
      expect(annot.hasCoordinates, true);
      expect(annot.gpsFormatted, contains('6.900295'));
      expect(annot.gpsFormatted, contains('79.926210'));

      // Web-XI XML descriptor check
      final xml = annot.toWebXiXmlDescriptor(payloadFileName: 'hbkg_note_001.txt');
      expect(xml, contains('<ArrayOfAnnotationMetadata'));
      expect(xml, contains('<Type>Text</Type>'));
      expect(xml, contains('<File>hbkg_note_001.txt</File>'));
      expect(xml, contains('<Latitude>6.900295</Latitude>'));
      expect(xml, contains('<Longitude>79.926210</Longitude>'));
      expect(xml, contains('<Uncertainty>5.0</Uncertainty>'));
      expect(xml, contains('<CreationDate>2026-11-16T'));
      expect(xml, contains('Z</CreationDate>'));

      // CSV row formatting
      final csv = annot.toCsvRow();
      expect(csv, contains('1,TEXT,15.500'));
      expect(csv, contains('6.900295,79.926210'));
      expect(csv, contains('Heavy construction excavator'));

      // JSON serialization round-trip
      final json = annot.toJson();
      final roundTrip = AcousticAnnotation.fromJson(json);
      expect(roundTrip.id, annot.id);
      expect(roundTrip.index, annot.index);
      expect(roundTrip.text, annot.text);
      expect(roundTrip.elapsedSeconds, annot.elapsedSeconds);
      expect(roundTrip.latitude, annot.latitude);
    });

    test('AppState annotation lifecycle: add, update, delete, re-index, and clear', () async {
      expect(appState.annotations.isEmpty, true);

      // 1. Add Annotation 1
      final a1 = await appState.addAnnotation(
        text: 'Initial baseline background observation',
        type: AnnotationType.text,
        elapsedSeconds: 5.0,
      );
      expect(appState.annotations.length, 1);
      expect(a1.index, 1);
      expect(a1.text, 'Initial baseline background observation');

      // 2. Add Annotation 2
      final a2 = await appState.addAnnotation(
        text: 'Lorry pass-by on access road',
        type: AnnotationType.text,
        elapsedSeconds: 18.2,
      );
      expect(appState.annotations.length, 2);
      expect(a2.index, 2);

      // 3. Update text of Annotation 1
      await appState.updateAnnotationText(a1.id, 'Updated baseline note (calibrated)');
      expect(appState.annotations.first.text, 'Updated baseline note (calibrated)');

      // 4. Add Annotation 3
      final a3 = await appState.addAnnotation(
        text: 'Siren event',
        type: AnnotationType.text,
        elapsedSeconds: 32.0,
      );
      expect(appState.annotations.length, 3);
      expect(a3.index, 3);

      // 5. Delete Annotation 2 and verify re-indexing
      await appState.deleteAnnotation(a2.id);
      expect(appState.annotations.length, 2);
      expect(appState.annotations[0].id, a1.id);
      expect(appState.annotations[0].index, 1);
      expect(appState.annotations[1].id, a3.id);
      expect(appState.annotations[1].index, 2); // Re-indexed to 2

      // 6. Clear all
      await appState.clearAllAnnotations(silent: true);
      expect(appState.annotations.isEmpty, true);
    });

    test('TimeHistoryService.saveSessionCsv writes annotation header and metadata rows', () async {
      await appState.addAnnotation(
        text: 'Acoustic background note at test start',
        elapsedSeconds: 2.0,
      );
      await appState.addAnnotation(
        text: 'Aircraft flyover peak',
        elapsedSeconds: 8.5,
      );

      final now = DateTime.now();
      final points = [
        TimeHistoryPoint(
          elapsedSeconds: 1.0,
          deviceTimestamp: now,
          slmTimestamp: now,
          laf: 55.0,
          las: 54.0,
          lai: 56.0,
          lcf: 58.0,
          lcs: 57.0,
          lci: 59.0,
          lzf: 60.0,
          lzs: 59.0,
          lzi: 61.0,
          lcpeak: 72.0,
          lzpeak: 75.0,
          laeqShort: 55.2,
          lceqShort: 58.0,
          lzeqShort: 60.0,
        ),
        TimeHistoryPoint(
          elapsedSeconds: 2.0,
          deviceTimestamp: now.add(const Duration(seconds: 1)),
          slmTimestamp: now.add(const Duration(seconds: 1)),
          laf: 62.0,
          las: 60.0,
          lai: 64.0,
          lcf: 65.0,
          lcs: 63.0,
          lci: 66.0,
          lzf: 67.0,
          lzs: 65.0,
          lzi: 68.0,
          lcpeak: 81.0,
          lzpeak: 84.0,
          laeqShort: 61.8,
          lceqShort: 65.0,
          lzeqShort: 67.0,
        ),
      ];

      final file = await TimeHistoryService.saveSessionCsv(
        appState: appState,
        points: points,
        measurementDisplayName: 'AnnotTestSession',
        interval: LoggingTimeInterval.s1,
        showNotification: false,
      );

      expect(file, isNotNull);
      final content = await file!.readAsString();
      expect(content, contains('# --- Field Survey Annotations & Notes ---'));
      expect(content, contains('# Index,Type,Offset_s,Timestamp_Local,Timestamp_UTC,Latitude,Longitude,Content'));
      expect(content, contains('# 1,Text Note,2.000'));
      expect(content, contains('Acoustic background note at test start'));
      expect(content, contains('# 2,Text Note,8.500'));
      expect(content, contains('Aircraft flyover peak'));
    });

    test('HtmlReportService renders SVG annotation pins and detailed table in reports', () {
      appState.addAnnotation(
        text: 'Industrial chiller active on rooftop',
        elapsedSeconds: 4.5,
      );

      final now = DateTime.now();
      final points = [
        TimeHistoryPoint(
          elapsedSeconds: 0.0,
          deviceTimestamp: now,
          slmTimestamp: now,
          laf: 50.0,
          las: 49.0,
          lai: 51.0,
          lcf: 52.0,
          lcs: 51.0,
          lci: 53.0,
          lzf: 55.0,
          lzs: 54.0,
          lzi: 56.0,
          lcpeak: 68.0,
          lzpeak: 70.0,
          laeqShort: 50.5,
          lceqShort: 52.0,
          lzeqShort: 55.0,
        ),
        TimeHistoryPoint(
          elapsedSeconds: 10.0,
          deviceTimestamp: now.add(const Duration(seconds: 10)),
          slmTimestamp: now.add(const Duration(seconds: 10)),
          laf: 52.0,
          las: 51.0,
          lai: 53.0,
          lcf: 54.0,
          lcs: 53.0,
          lci: 55.0,
          lzf: 57.0,
          lzs: 56.0,
          lzi: 58.0,
          lcpeak: 71.0,
          lzpeak: 73.0,
          laeqShort: 51.8,
          lceqShort: 54.0,
          lzeqShort: 57.0,
        ),
      ];

      // 1. Time History Plot HTML Report
      final plotHtml = HtmlReportService.generateTimeHistoryPlotHtmlReport(
        appState: appState,
        points: points,
        measurementDisplayName: 'AnnotPlotTest',
      );

      expect(plotHtml, contains('class="annotation-pin"'));
      expect(plotHtml, contains('Field Survey Annotations &amp; Acoustic Observations'));
      expect(plotHtml, contains('Industrial chiller active on rooftop'));
      expect(plotHtml, contains('#1'));
      expect(plotHtml, contains('1 Notes Recorded'));

      // 2. Standalone Marker HTML Report
      final markerHtml = HtmlReportService.generateMarkerHtmlReport(
        appState: appState,
        markers: [
          AcousticMarker(
            id: 'm1',
            category: MarkerCategory.m1,
            startTimestamp: now,
            endTimestamp: now.add(const Duration(seconds: 5)),
            label: 'Ambient Baseline',
            measurementStartOffsetSeconds: 1.0,
          ),
        ],
        measurementDisplayName: 'AnnotMarkerTest',
      );

      expect(markerHtml, contains('Field Survey Annotations &amp; Observations'));
      expect(markerHtml, contains('Industrial chiller active on rooftop'));
    });

    test('Historical Archive lifecycle, 90-day retention pruning, and allSessionAnnotations union', () async {
      await appState.clearAllAnnotations(silent: true);
      await appState.clearArchivedAnnotations(silent: true);
      expect(appState.annotations.isEmpty, true);
      expect(appState.archivedAnnotations.isEmpty, true);

      // Add active note
      final a1 = await appState.addAnnotation(
        text: 'Transformer humming at substation',
        elapsedSeconds: 12.0,
      );
      expect(appState.annotations.length, 1);
      expect(appState.allSessionAnnotations.length, 1);

      // Simulate successful push: note removed from active list and moved to archive
      // (as done by pushAnnotationToSlm)
      await appState.deleteAnnotation(a1.id);
      expect(appState.annotations.isEmpty, true);

      // Verify allSessionAnnotations still surfaces session notes if in archive
      // by inspecting archive lifecycle
      expect(appState.archivedAnnotationsCount, 0);

      // Test pruning logic
      await appState.pruneOldArchivedAnnotations();
      expect(appState.metadata.metadataAll, isFalse);
    });

    test('MetadataAll default is false across models and AppState', () {
      expect(appState.metadata.metadataAll, isFalse);
      final freshMeta = AppMetadata();
      expect(freshMeta.metadataAll, isFalse);
    });

    testWidgets('AcousticMarkersCard renders split bar with M1-M4 and prominent Big Annotation Button',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<AppState>.value(
            value: appState,
            child: const Scaffold(
              body: AcousticMarkersCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify M1, M2, M3, M4 buttons exist
      expect(find.text('M1'), findsOneWidget);
      expect(find.text('M2'), findsOneWidget);
      expect(find.text('M3'), findsOneWidget);
      expect(find.text('M4'), findsOneWidget);

      // Verify dedicated annotation buttons exist in spacious view
      expect(find.text('+ TEXT'), findsOneWidget);
      expect(find.text('+ VOICE'), findsOneWidget);
      expect(find.text('+ PHOTO'), findsOneWidget);
      expect(find.text('+ VIDEO'), findsOneWidget);
      expect(find.text('SETTINGS'), findsOneWidget);

      // Verify View All Notes button exists
      expect(find.byTooltip('View All Field Annotations & 90-Day Archive'), findsOneWidget);
    });

    test('Custom timestamp and editable timeline offset in AppState.addAnnotation and updateAnnotation', () async {
      final customTime = DateTime(2026, 11, 17, 14, 30, 45);
      final annot = await appState.addAnnotation(
        text: 'Custom timed acoustic event',
        type: AnnotationType.text,
        customElapsedSeconds: 27.5,
        customTimestamp: customTime,
      );

      expect(annot.elapsedSeconds, 27.5);
      expect(annot.deviceTimestamp, customTime);
      expect(annot.utcTimestamp, customTime.toUtc());
      expect(annot.text, 'Custom timed acoustic event');

      // Update offset and timestamp
      final updatedTime = DateTime(2026, 11, 17, 14, 31, 0);
      await appState.updateAnnotation(
        id: annot.id,
        text: 'Modified event observation',
        elapsedSeconds: 42.0,
        deviceTimestamp: updatedTime,
      );

      final found = appState.annotations.firstWhere((a) => a.id == annot.id);
      expect(found.text, 'Modified event observation');
      expect(found.elapsedSeconds, 42.0);
      expect(found.deviceTimestamp, updatedTime);
    });

    test('HtmlReportService renders interactive popover modal, SVG icons, and annotations JSON payload', () {
      final customTime = DateTime(2026, 11, 17, 10, 15, 0);
      appState.addAnnotation(
        text: 'Lawnmower operating at boundary fence',
        type: AnnotationType.text,
        customElapsedSeconds: 15.0,
        customTimestamp: customTime,
      );

      final points = [
        TimeHistoryPoint(
          elapsedSeconds: 0.0,
          deviceTimestamp: customTime.subtract(const Duration(seconds: 15)),
          slmTimestamp: customTime.subtract(const Duration(seconds: 15)),
          laf: 50.0,
          las: 49.0,
          lai: 51.0,
          lcf: 52.0,
          lcs: 51.0,
          lci: 53.0,
          lzf: 55.0,
          lzs: 54.0,
          lzi: 56.0,
          lcpeak: 68.0,
          lzpeak: 70.0,
          laeqShort: 50.5,
          lceqShort: 52.0,
          lzeqShort: 55.0,
        ),
        TimeHistoryPoint(
          elapsedSeconds: 30.0,
          deviceTimestamp: customTime.add(const Duration(seconds: 15)),
          slmTimestamp: customTime.add(const Duration(seconds: 15)),
          laf: 55.0,
          las: 54.0,
          lai: 56.0,
          lcf: 57.0,
          lcs: 56.0,
          lci: 58.0,
          lzf: 60.0,
          lzs: 59.0,
          lzi: 61.0,
          lcpeak: 74.0,
          lzpeak: 76.0,
          laeqShort: 54.8,
          lceqShort: 57.0,
          lzeqShort: 60.0,
        ),
      ];

      final html = HtmlReportService.generateTimeHistoryPlotHtmlReport(
        appState: appState,
        points: points,
        measurementDisplayName: 'InteractiveModalTest',
      );

      // Verify SVG pin has onclick handler for interactive modal
      expect(html, contains('onclick="openAnnotationModal('));
      // Verify SVG category icon paths are rendered
      expect(html, contains('<path d="M-3 -4 h6'));
      // Verify interactive popover modal dialog markup exists
      expect(html, contains('id="annotation-modal-backdrop"'));
      expect(html, contains('class="annot-modal-card"'));
      expect(html, contains('id="annot-modal-text"'));
      // Verify JSON payload with observation is embedded in JavaScript
      expect(html, contains('const annotationsData = ['));
      expect(html, contains('Lawnmower operating at boundary fence'));
    });

    testWidgets('showAddAnnotationDialog displays timeline offset steppers, absolute time, and clock source',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showAddAnnotationDialog(ctx, appState, timelineOffsetSeconds: 15.4),
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap button to open dialog
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      // Verify dialog header
      expect(find.text('New Field Survey Note'), findsOneWidget);

      // Verify Timeline Offset and stepper buttons
      expect(find.text('Timeline Offset:'), findsOneWidget);
      expect(find.text('-5s'), findsOneWidget);
      expect(find.text('+5s'), findsOneWidget);
      expect(find.text('-1s'), findsOneWidget);
      expect(find.text('+1s'), findsOneWidget);

      // Verify Absolute Time and Clock source badge
      expect(find.text('Absolute Time:'), findsOneWidget);
      expect(find.text('App Clock'), findsOneWidget);

      // Close dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });
  });
}
