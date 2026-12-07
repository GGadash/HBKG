import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/models/acoustic_annotation.dart';
import 'package:hbkg/core/models/time_history_models.dart';
import 'package:hbkg/core/services/time_history_service.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/features/common/acoustic_annotations_toolbar.dart';
import 'package:hbkg/features/metadata/widgets/annotation_quickparts_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Multimedia Field Survey Annotations & Quickparts Test Suite', () {
    late AppState appState;
    late SessionManager sessionManager;
    late Directory tempDir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      sessionManager = SessionManager();
      appState = AppState(sessionManager: sessionManager);
      tempDir = Directory.systemTemp.createTempSync('hbkg_multimedia_test_');
      appState.setDefaultWorkingFolder(tempDir.path);
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    test('2-Digit sequential media file naming schema conforms to specification', () {
      expect(
        generateDefaultMediaFileName(1, AnnotationMediaSource.deviceMic),
        equals('voice_mic_01.m4a'),
      );
      expect(
        generateDefaultMediaFileName(2, AnnotationMediaSource.slmMic),
        equals('voice_slm_02.m4a'),
      );
      expect(
        generateDefaultMediaFileName(5, AnnotationMediaSource.cameraPhoto),
        equals('photo_cam_05.jpg'),
      );
      expect(
        generateDefaultMediaFileName(8, AnnotationMediaSource.screenshot),
        equals('photo_screen_08.jpg'),
      );
      expect(
        generateDefaultMediaFileName(12, AnnotationMediaSource.cameraVideo),
        equals('video_cam_12.mp4'),
      );
      expect(
        generateDefaultMediaFileName(15, AnnotationMediaSource.screenRecording),
        equals('video_screen_15.mp4'),
      );
      expect(
        generateDefaultMediaFileName(3, AnnotationMediaSource.fileAttachment, customExt: 'wav'),
        equals('attach_03.wav'),
      );
    });

    test('AcousticAnnotation model supports multimedia properties, JSON & CSV serialization', () async {
      final now = DateTime(2026, 11, 18, 10, 15, 30);
      final annot = AcousticAnnotation(
        id: 'test-multimedia-guid-1',
        index: 1,
        type: AnnotationType.photo,
        text: 'Tripod microphone setup at north perimeter',
        elapsedSeconds: 14.5,
        deviceTimestamp: now,
        utcTimestamp: now.toUtc(),
        mediaFilePath: 'HBKG_Photos/photo_cam_01.jpg',
        mediaSource: AnnotationMediaSource.cameraPhoto,
        mediaMimeType: 'image/jpeg',
        mediaFileSizeBytes: 524288, // 512 KB
        imageWidth: 1280,
        imageHeight: 720,
      );

      // Verify formatting helpers
      expect(annot.formattedFileSize, equals('512.0 KB'));
      expect(annot.formattedOffset, contains('+00:00:14.5 (14.5s)'));

      // Verify JSON serialization round-trip
      final json = annot.toJson();
      final restored = AcousticAnnotation.fromJson(json);
      expect(restored.id, equals(annot.id));
      expect(restored.type, equals(AnnotationType.photo));
      expect(restored.mediaSource, equals(AnnotationMediaSource.cameraPhoto));
      expect(restored.mediaFilePath, equals('HBKG_Photos/photo_cam_01.jpg'));
      expect(restored.imageWidth, equals(1280));
      expect(restored.imageHeight, equals(720));

      // Verify CSV row contains multimedia columns
      final csv = annot.toCsvRow();
      expect(csv, contains('PHOTO'));
      expect(csv, contains('HBKG_Photos/photo_cam_01.jpg'));
      expect(csv, contains('cameraPhoto'));

      // Verify Web-XI XML descriptor conforms to B&K schema
      final xml = annot.toWebXiXmlDescriptor(payloadFileName: 'photo_cam_01.jpg');
      expect(xml, contains('<Type>Image</Type>'));
      expect(xml, contains('<File>photo_cam_01.jpg</File>'));
    });

    test('10 exact acoustic presets are available in AnnotationQuickpartsBar', () {
      expect(AnnotationQuickpartsBar.acousticPresets.length, equals(10));
      expect(AnnotationQuickpartsBar.acousticPresets, containsAll([
        'Traffic / Road Noise',
        'Nocturnal Creature Noise',
        'Bird Noise',
        'Dog Barking Noise',
        'Wind Noise',
        'Noise from other industry(s)',
        'Construction Noise',
        'Household Noises',
        'Animal Noise',
        'Calibration Check Measurement',
      ]));
    });

    test('HTML Report generates .history_report.html and bundles media files', () async {
      // 1. Add sample multimedia annotations
      final dummyAudioFile = File('${tempDir.path}/voice_mic_01.m4a');
      dummyAudioFile.writeAsStringSync('dummy audio byte stream');

      final dummyPhotoFile = File('${tempDir.path}/photo_cam_01.jpg');
      dummyPhotoFile.writeAsStringSync('dummy photo byte stream');

      await appState.addAnnotation(
        text: 'Voice Memo: Loud truck passby',
        type: AnnotationType.voice,
        elapsedSeconds: 5.0,
        mediaFilePath: dummyAudioFile.path,
        mediaSource: AnnotationMediaSource.deviceMic,
        mediaFileSizeBytes: dummyAudioFile.lengthSync(),
      );

      await appState.addAnnotation(
        text: 'Photo: Sound level meter station',
        type: AnnotationType.photo,
        elapsedSeconds: 12.0,
        mediaFilePath: dummyPhotoFile.path,
        mediaSource: AnnotationMediaSource.cameraPhoto,
        mediaFileSizeBytes: dummyPhotoFile.lengthSync(),
        imageWidth: 1280,
        imageHeight: 720,
      );

      // 2. Generate and save HTML session report
      final points = [
        TimeHistoryPoint(
          deviceTimestamp: DateTime.now(),
          elapsedSeconds: 0.0,
          laeqShort: 55.0,
          lceqShort: 60.0,
          lzeqShort: 62.0,
          laf: 54.0,
          las: 54.0,
          lai: 54.0,
          lcf: 59.0,
          lcs: 59.0,
          lci: 59.0,
          lzf: 61.0,
          lzs: 61.0,
          lzi: 61.0,
          lcpeak: 75.0,
          lzpeak: 80.0,
        ),
        TimeHistoryPoint(
          deviceTimestamp: DateTime.now().add(const Duration(seconds: 20)),
          elapsedSeconds: 20.0,
          laeqShort: 58.0,
          lceqShort: 64.0,
          lzeqShort: 66.0,
          laf: 57.0,
          las: 57.0,
          lai: 57.0,
          lcf: 63.0,
          lcs: 63.0,
          lci: 63.0,
          lzf: 65.0,
          lzs: 65.0,
          lzi: 65.0,
          lcpeak: 78.0,
          lzpeak: 82.0,
        ),
      ];

      final file = await TimeHistoryService.saveSessionHtml(
        appState: appState,
        points: points,
        measurementDisplayName: 'Multimedia_Report_Test',
        interval: LoggingTimeInterval.s1,
        exportMediaFiles: true,
        showNotification: false,
      );

      expect(file, isNotNull);
      expect(file!.existsSync(), isTrue);
      // Verify extension is .history_report.html as requested
      expect(file.path.endsWith('.history_report.html'), isTrue);

      // Verify media directory bundle was created and files copied
      final mediaDirName = file.path.replaceAll('.history_report.html', '_media');
      final mediaDir = Directory(mediaDirName);
      expect(mediaDir.existsSync(), isTrue);
      expect(File('${mediaDir.path}/voice_mic_01.m4a').existsSync(), isTrue);
      expect(File('${mediaDir.path}/photo_cam_01.jpg').existsSync(), isTrue);

      // Verify HTML content contains media playback elements & lightbox handler
      final html = await file.readAsString();
      expect(html, contains('annot-modal-media'));
      expect(html, contains('lightbox-modal'));
      expect(html, contains('openLightbox'));
    });

    testWidgets('AcousticAnnotationsToolbar renders 5 buttons in spacious mode and 1 in compact mode', (tester) async {
      // 1. Test Spacious Mode (Metadata and History tabs)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AcousticAnnotationsToolbar(
              appState: appState,
              isCompact: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('+ TEXT'), findsOneWidget);
      expect(find.text('+ VOICE'), findsOneWidget);
      expect(find.text('+ PHOTO'), findsOneWidget);
      expect(find.text('+ VIDEO'), findsOneWidget);
      expect(find.text('SETTINGS'), findsOneWidget);
      expect(find.text('CLEAR'), findsOneWidget);

      // 2. Test Compact Mode (Dashboard and SLM screen)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AcousticAnnotationsToolbar(
              appState: appState,
              isCompact: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('+ ANNOTATION'), findsOneWidget);
      expect(find.text('+ TEXT'), findsNothing);
    });

    testWidgets('AnnotationQuickpartsBar inserts DD coordinates and formatted timestamps', (tester) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();

      // Configure appState with mock GPS coordinates
      await appState.setGpsCoordinates(latitude: 6.927079, longitude: 79.861244, altitude: 12.5);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AnnotationQuickpartsBar(
              controller: controller,
              focusNode: focusNode,
              appState: appState,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap GPS Quickpart
      await tester.tap(find.text('GPS Coordinates'));
      await tester.pumpAndSettle();

      expect(controller.text, contains('GPS Coordinates: 6.927079, 79.861244'));

      // Tap Timestamp Quickpart
      await tester.tap(find.text('Date & Time'));
      await tester.pumpAndSettle();

      expect(controller.text, contains('Timestamp:'));

      // Tap Operator Quickpart
      await tester.tap(find.text('Operator'));
      await tester.pumpAndSettle();

      expect(controller.text, contains('SLM Operator / Sampler: '));
    });
  });
}
