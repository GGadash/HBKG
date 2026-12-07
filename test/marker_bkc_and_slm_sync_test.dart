import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/models/acoustic_data.dart';
import 'package:hbkg/core/models/marker_model.dart';
import 'package:hbkg/core/models/saved_octave_measurement.dart';
import 'package:hbkg/core/models/slm_state.dart';
import 'package:hbkg/core/services/enp_project_export_service.dart';
import 'package:hbkg/core/services/marker_bkc_service.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MarkerBkcService Binary Container Generation', () {
    test('generates valid 3-part BKC container with header magic and XML metadata', () {
      final startTime = DateTime(2026, 11, 2, 14, 30, 0);
      final markers = [
        AcousticMarker(
          id: 'test_m1',
          category: MarkerCategory.m1,
          startTimestamp: startTime.add(const Duration(seconds: 2)),
          endTimestamp: startTime.add(const Duration(seconds: 8)),
          label: 'M1 Ambient Traffic',
        ),
        AcousticMarker(
          id: 'test_exclude',
          category: MarkerCategory.exclude,
          startTimestamp: startTime.add(const Duration(seconds: 12)),
          endTimestamp: startTime.add(const Duration(seconds: 16)),
          label: 'Dog Bark Exclude',
        ),
      ];

      final bytes = MarkerBkcService.generateMarkersBkc(
        markers: markers,
        measurementStartTime: startTime,
      );

      expect(bytes, isNotNull);
      expect(bytes.length, greaterThan(8000));

      // Part 2 XML Storage metadata
      final xmlPart = utf8.decode(bytes.sublist(90, 90 + 3500), allowMalformed: true);
      expect(xmlPart.contains('<Storage Version="1">'), isTrue);
      expect(xmlPart.contains('<ApplicationName>EnviroNoisePartner</ApplicationName>'), isTrue);
      expect(xmlPart.contains('DataType="BKTimeSpan"'), isTrue);
      expect(xmlPart.contains('DataType="MarkerValueRecordBoolean"'), isTrue);

      // Part 0 Magic Check (0x1A2B3C5E)
      final p0Offset = ByteData.sublistView(bytes).getUint64(26, Endian.little);
      final part0Magic = ByteData.sublistView(bytes).getUint32(p0Offset, Endian.little);
      expect(part0Magic, equals(0x1A2B3C5E));

      // Part 1 Magic Check (0x1A2B3C5E)
      final p1Offset = ByteData.sublistView(bytes).getUint64(56, Endian.little);
      final part1Magic = ByteData.sublistView(bytes).getUint32(p1Offset, Endian.little);
      expect(part1Magic, equals(0x1A2B3C5E));
    });

    test('generates valid fallback BKC container when markers list is empty', () {
      final bytes = MarkerBkcService.generateMarkersBkc(markers: []);
      expect(bytes.length, greaterThan(8000));
      final p0Offset = ByteData.sublistView(bytes).getUint64(26, Endian.little);
      final p1Offset = ByteData.sublistView(bytes).getUint64(56, Endian.little);
      expect(ByteData.sublistView(bytes).getUint32(p0Offset, Endian.little), equals(0x1A2B3C5E));
      expect(ByteData.sublistView(bytes).getUint32(p1Offset, Endian.little), equals(0x1A2B3C5E));
    });
  });

  group('ENP Project Export & README Information Specifications', () {
    test('generateReadmeInfoText strict constraints: contains branding header, NO CUSTOM HBKG EXTENSIONS', () {
      final now = DateTime(2026, 11, 2, 14, 30, 0);
      final entry = EnpMeasurementEntry(
        index: 1,
        name: '2255-100868 01',
        guid: 'c9555256-64e3-4163-8b59-0a41da436860',
        startTime: now,
        serialNumber: '2255-100868',
        bkcBytes: Uint8List(100),
      );

      final readme = EnpProjectExportService.generateReadmeInfoText(
        projectName: 'Noise_Survey_A',
        projectId: 'ddb1d25e-14d5-4f6c-bab1-9f7764094e5b',
        measurements: [entry],
        creationTime: now,
      );

      // 1. Must contain branding header
      expect(readme.contains('HBKG ACOUSTIC STUDIO - ENP PROJECT EXPORT INFORMATION'), isTrue);
      expect(readme.contains('(Exported via HBKG Studio - Custom Acoustical Analysis & Instrument Application)'), isTrue);

      // 2. Strict constraint: must NEVER contain "CUSTOM HBKG EXTENSIONS"
      expect(readme.contains('CUSTOM HBKG EXTENSIONS'), isFalse);

      // 3. Must contain measurement index
      expect(readme.contains('Measurement #01: 2255-100868 01'), isTrue);
      expect(readme.contains('2026_11_02_14_30_00.total.bkc'), isTrue);
    });
  });

  group('AppState Active Measurement & Auto Sync Getters', () {
    late AppState appState;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      appState = AppState(sessionManager: SessionManager());
    });

    test('activeMeasurementDisplayName and activeMeasurementFileName handle Demo and Saved states', () {
      // In demo mode:
      appState.activateDemoMode();
      expect(appState.activeMeasurementDisplayName.contains('Demo') || appState.activeMeasurementDisplayName.contains('HBK 2255'), isTrue);
      expect(appState.activeMeasurementFileName.endsWith('.total.bkc'), isTrue);

      // In saved measurement mode:
      final saved = SavedOctaveMeasurement.fromAcousticData(
        data: AcousticData(
          timestamp: DateTime(2026, 11, 2, 14, 30, 25),
          elapsedSeconds: 60.0,
          laf: 60.0,
          las: 58.0,
          lcpeak: 75.0,
          lzpeak: 78.0,
          laeq: 62.4,
          lceq: 68.1,
          lzeq: 72.3,
        ),
        fileName: '2026_11_02_14_30_25.total.bkc',
        projectName: 'City Acoustic Study',
        instrumentModel: 'HBK 2255',
      );
      appState.setActiveSavedMeasurement(saved);
      expect(appState.activeMeasurementDisplayName, equals('City Acoustic Study (2026-11-02)'));
      expect(appState.activeMeasurementFileName, equals('2026_11_02_14_30_25.total.bkc'));
    });

    test('autoSyncMarkersToSlm defaults to true and updates SharedPreferences', () async {
      expect(appState.autoSyncMarkersToSlm, isTrue);
      await appState.setAutoSyncMarkersToSlm(false);
      expect(appState.autoSyncMarkersToSlm, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('auto_sync_markers_to_slm'), isFalse);
    });

    test('AcousticData extracts active measurement and file names', () {
      final data = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 15.0,
        laf: 60.0,
        las: 58.0,
        lcpeak: 75.0,
        lzpeak: 78.0,
        laeq: 60.0,
        lceq: 65.0,
        lzeq: 70.0,
        measurementCounter: 18,
        measurementStartTime: DateTime(2026, 11, 2, 14, 30, 25),
      );

      expect(data.activeMeasurementName, equals('2255-100868 #18'));
      expect(data.activeFileName, equals('2026_11_02_14_30_25.total.bkc'));
    });

    test('archiveAndClearCurrentMarkers scopes markers to session and writes JSON/CSV to markers-saved/', () async {
      // 1. Setup temp test working directory
      final tempDir = Directory.systemTemp.createTempSync('hbkg_test_markers_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      await appState.setDefaultWorkingFolder(tempDir.path);

      // 2. Add some active markers to memory
      appState.markerEngine.toggleMarker(MarkerCategory.m1);
      appState.markerEngine.toggleMarker(MarkerCategory.exclude);
      expect(appState.markerEngine.markers.length, equals(2));

      // 3. Trigger archiving
      final session = await appState.archiveAndClearCurrentMarkers(reason: 'unit_test', silent: true);
      expect(session, isNotNull);
      expect(session!.totalMarkers, equals(2));
      expect(session.sessionIndex, equals(1));
      expect(appState.markerEngine.markers.isEmpty, isTrue);
      expect(appState.archivedMarkerSessions.length, equals(1));

      // 4. Verify disk files
      final savedDir = Directory('${tempDir.path}${Platform.pathSeparator}markers-saved');
      expect(await savedDir.exists(), isTrue);

      final jsonFiles = savedDir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList();
      final csvFiles = savedDir.listSync().whereType<File>().where((f) => f.path.endsWith('.csv')).toList();
      expect(jsonFiles.length, equals(1));
      expect(csvFiles.length, equals(1));

      // Verify JSON content
      final jsonContent = await jsonFiles.first.readAsString();
      final parsed = jsonDecode(jsonContent) as Map<String, dynamic>;
      expect(parsed['totalMarkers'], equals(2));
      expect(parsed['sessionIndex'], equals(1));

      // 5. Test loadArchivedMarkerSessions
      final loaded = await appState.loadArchivedMarkerSessions();
      expect(loaded.length, equals(1));
      expect(loaded.first.totalMarkers, equals(2));
    });

    test('measurement state transitions automatically scope and archive active markers', () async {
      final tempDir = Directory.systemTemp.createTempSync('hbkg_scoped_test_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      await appState.setDefaultWorkingFolder(tempDir.path);

      // Add active markers during run 1
      appState.markerEngine.toggleMarker(MarkerCategory.m2);
      expect(appState.markerEngine.markers.length, equals(1));

      // Transition to running (new measurement started!)
      appState.setSlmMeasurementState(SlmMeasurementState.running);

      // Old markers must be safely archived and cleared
      expect(appState.markerEngine.markers.isEmpty, isTrue);
      expect(appState.archivedMarkerSessions.length, equals(1));

      // Add a marker in active run
      appState.markerEngine.toggleMarker(MarkerCategory.m3);
      expect(appState.markerEngine.markers.length, equals(1));

      // Stop once -> resultMeasured (markers remain visible for inspection)
      appState.setSlmMeasurementState(SlmMeasurementState.resultMeasured);
      expect(appState.markerEngine.markers.length, equals(1));

      // Double-stop reset -> activated (buffer reset on SLM)
      appState.setSlmMeasurementState(SlmMeasurementState.activated);
      // Must be safely archived and cleared
      expect(appState.markerEngine.markers.isEmpty, isTrue);
      expect(appState.archivedMarkerSessions.length, equals(2));
    });
  });
}
