import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/models/app_metadata.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/core/utils/file_naming.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FileNamingService & Timestamp Format Tests', () {
    test('Timestamp formats strictly as yyyy-MM-dd_HHhMMsSS', () {
      final testDate = DateTime(2026, 9, 20, 1, 7, 54);
      final formatted = FileNamingService.formatTimestamp(testDate);

      // Verify exact expected output from user prompt: 2026-09-20_01h07s54
      expect(formatted, equals('2026-09-20_01h07s54'));

      // Verify regex pattern matching 4-digit year, 2-digit month/day, HH hours, MM mins, SS secs
      final regex = RegExp(r'^\d{4}-\d{2}-\d{2}_\d{2}h\d{2}s\d{2}$');
      expect(regex.hasMatch(formatted), isTrue);
    });

    test('Timestamp formats leading zeroes correctly', () {
      final testDate = DateTime(2026, 1, 5, 9, 3, 7);
      final formatted = FileNamingService.formatTimestamp(testDate);
      expect(formatted, equals('2026-01-05_09h03s07'));
    });

    test('Sanitization cleans spaces and illegal filesystem characters', () {
      final dirty = '  Project: *Highway* / Noise #1? "Special" <Tag> | Test  ';
      final clean = FileNamingService.sanitize(dirty);
      expect(clean.contains(' '), isFalse);
      expect(clean.contains('*'), isFalse);
      expect(clean.contains('/'), isFalse);
      expect(clean.contains('?'), isFalse);
      expect(clean.contains('"'), isFalse);
      expect(clean.contains('<'), isFalse);
      expect(clean.contains('>'), isFalse);
      expect(clean.contains('|'), isFalse);
      expect(clean.contains(':'), isFalse);
      expect(clean, equals('Project_Highway_Noise_#1_Special_Tag_Test'));
    });

    test('generateFileName generates informative filename with tokens and timestamp', () {
      final testDate = DateTime(2026, 9, 20, 1, 7, 54);
      final fileName = FileNamingService.generateFileName(
        prefix: 'HBKG',
        type: 'Session',
        project: 'City Noise Survey 2026',
        location: 'North Gate Site 1',
        extension: 'csv',
        timestamp: testDate,
      );

      expect(
        fileName,
        equals('HBKG_Session_City_Noise_Survey_2026_North_Gate_Site_1_2026-09-20_01h07s54.csv'),
      );
    });

    test('generateFileName supports display screenshot PNG and MP4 video types', () {
      final testDate = DateTime(2026, 9, 20, 1, 7, 54);
      final pngName = FileNamingService.generateFileName(
        prefix: 'HBKG',
        type: 'Display',
        project: 'UrbanAcoustics',
        location: 'SiteB',
        extension: 'png',
        timestamp: testDate,
      );
      expect(pngName, equals('HBKG_Display_UrbanAcoustics_SiteB_2026-09-20_01h07s54.png'));

      final mp4Name = FileNamingService.generateFileName(
        prefix: 'HBKG',
        type: 'Video',
        project: 'UrbanAcoustics',
        location: 'SiteB',
        extension: 'mp4',
        timestamp: testDate,
      );
      expect(mp4Name, equals('HBKG_Video_UrbanAcoustics_SiteB_2026-09-20_01h07s54.mp4'));
    });
  });

  group('AppMetadata & Web-XI Specification Tests', () {
    test('Default metadata initializes with standard acoustic project values', () {
      const meta = AppMetadata();
      expect(meta.point, equals('Point'));
      expect(meta.location, equals('Industry Name'));
      expect(meta.project, equals('Industry Name / Date'));
      expect(meta.operator, equals('CEA'));
      expect(meta.client, equals('Industry'));
      expect(meta.metadataAll, isFalse);
      expect(meta.selectedFields.contains(MetadataField.gps), isTrue);
      expect(meta.selectedFields.contains(MetadataField.point), isTrue);
      expect(meta.selectedFields.contains(MetadataField.location), isTrue);
      expect(meta.selectedFields.contains(MetadataField.project), isTrue);
      expect(meta.selectedFields.contains(MetadataField.operator), isTrue);
      expect(meta.selectedFields.contains(MetadataField.client), isTrue);
    });

    test('toWebXiPayload generates authoritative Web-XI slots 1 to 9 and MetadataAll', () {
      final meta = const AppMetadata().copyWith(
        metadataAll: true,
        point: 'P1-North',
        location: 'East Quay Facility',
        project: 'Port City Sound Assessment',
        operator: 'Akila DJ',
        client: 'Port Authority',
        notes: 'Vessel noise survey',
        weather: 'Sunny 28C, 2m/s',
        jobId: 'JOB-999',
        latitude: 6.927083,
        longitude: 79.861244,
      );

      final payload = meta.toWebXiPayload();

      expect(payload['MetadataAll'], equals(1));
      expect(payload['Metadata1Name'], equals('GPS Location'));
      expect(payload['Metadata1Text'], contains('6.927083, 79.861244'));
      expect(payload['Metadata2Name'], equals('Point'));
      expect(payload['Metadata2Text'], equals('P1-North'));
      expect(payload['Metadata3Name'], equals('Site/Location'));
      expect(payload['Metadata3Text'], equals('East Quay Facility'));
      expect(payload['Metadata4Name'], equals('Project'));
      expect(payload['Metadata4Text'], equals('Port City Sound Assessment'));
      expect(payload['Metadata5Name'], equals('Operator'));
      expect(payload['Metadata5Text'], equals('Akila DJ'));
      expect(payload['Metadata6Name'], equals('Client'));
      expect(payload['Metadata6Text'], equals('Port Authority'));
      expect(payload['Metadata7Name'], isNull); // Disabled slots omit Name and Text
    });

    test('fromWebXiSetup correctly parses SLM setup dictionary', () {
      final webXiSetup = {
        'MetadataAll': 1,
        'Metadata1Name': 'GPS Location',
        'Metadata1Text': '7.180000, 79.880000',
        'Metadata2Name': 'Point',
        'Metadata2Text': 'P4-Runway',
        'Metadata3Name': 'Site/Location',
        'Metadata3Text': 'Runway 04 Threshold',
        'Metadata4Name': 'Project',
        'Metadata4Text': 'Airport Contour 2026',
        'Metadata5Name': 'Operator',
        'Metadata5Text': 'Senior Acoustician',
        'Metadata6Name': 'Client',
        'Metadata6Text': 'Civil Aviation Authority',
      };

      final parsed = AppMetadata.fromWebXiSetup(webXiSetup);
      expect(parsed.point, equals('P4-Runway'));
      expect(parsed.location, equals('Runway 04 Threshold'));
      expect(parsed.project, equals('Airport Contour 2026'));
      expect(parsed.operator, equals('Senior Acoustician'));
      expect(parsed.client, equals('Civil Aviation Authority'));
      expect(parsed.latitude, closeTo(7.18, 0.001));
      expect(parsed.longitude, closeTo(79.88, 0.001));
      expect(parsed.metadataAll, isTrue);
    });

    test('GPS coordinates format properly and generate valid OpenStreetMap links', () {
      final meta = const AppMetadata().copyWith(
        latitude: 6.927083,
        longitude: 79.861244,
        altitude: 12.5,
      );

      expect(meta.gpsFormatted, equals('6.927083° N, 79.861244° E (12.5m)'));
      expect(meta.gpsShort, equals('6.9271° N, 79.8612° E'));
      expect(meta.openStreetMapUrl, contains('mlat=6.927083'));
      expect(meta.openStreetMapUrl, contains('mlon=79.861244'));
      expect(meta.googleMapsUrl, contains('query=6.927083,79.861244'));
    });

    test('JSON serialization round-trip preserves all fields and field selection', () {
      final original = const AppMetadata().copyWith(
        project: 'Roundtrip Test',
        operator: 'QA Team',
        latitude: 51.5074,
        longitude: -0.1278,
        selectedFields: {
          MetadataField.project,
          MetadataField.gps,
          MetadataField.weather,
        },
      );

      final jsonStr = original.toJsonString();
      final restored = AppMetadata.fromJsonString(jsonStr);

      expect(restored.project, equals('Roundtrip Test'));
      expect(restored.operator, equals('QA Team'));
      expect(restored.latitude, closeTo(51.5074, 0.001));
      expect(restored.longitude, closeTo(-0.1278, 0.001));
      expect(restored.selectedFields.contains(MetadataField.project), isTrue);
      expect(restored.selectedFields.contains(MetadataField.gps), isTrue);
      expect(restored.selectedFields.contains(MetadataField.weather), isTrue);
      expect(restored.selectedFields.contains(MetadataField.operator), isFalse);
    });
  });

  group('AppState Metadata & Persistence Integration Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('AppState updates metadata, toggles fields, and persists to SharedPreferences', () async {
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);

      expect(appState.metadata.project, equals('Industry Name / Date'));
      expect(appState.metadata.point, equals('Point'));
      expect(appState.metadata.operator, equals('CEA'));
      expect(appState.metadata.client, equals('Industry'));

      // Update metadata
      await appState.updateMetadata(appState.metadata.copyWith(
        project: 'Custom Highway Project',
        location: 'Mile Marker 42',
      ));

      expect(appState.metadata.project, equals('Custom Highway Project'));
      expect(appState.metadata.location, equals('Mile Marker 42'));

      // Toggle a metadata field
      expect(appState.metadata.selectedFields.contains(MetadataField.weather), isFalse);
      await appState.toggleMetadataField(MetadataField.weather);
      expect(appState.metadata.selectedFields.contains(MetadataField.weather), isTrue);

      await appState.toggleMetadataField(MetadataField.weather);
      expect(appState.metadata.selectedFields.contains(MetadataField.weather), isFalse);

      // Verify SharedPreferences persistence
      final prefs = await SharedPreferences.getInstance();
      final savedStr = prefs.getString('app_metadata');
      expect(savedStr, isNotNull);
      expect(savedStr!.contains('Custom Highway Project'), isTrue);

      // Set manual GPS coordinates
      await appState.setGpsCoordinates(latitude: 6.9271, longitude: 79.8612, altitude: 10.0);
      expect(appState.metadata.latitude, equals(6.9271));
      expect(appState.metadata.longitude, equals(79.8612));
      expect(appState.metadata.altitude, equals(10.0));

      // Clear GPS coordinates
      await appState.clearGpsCoordinates();
      expect(appState.metadata.latitude, isNull);
      expect(appState.metadata.longitude, isNull);

      // Update file prefix
      await appState.setFileNamePrefix('SLM_TEST');
      expect(appState.fileNamePrefix, equals('SLM_TEST'));
      expect(prefs.getString('file_name_prefix'), equals('SLM_TEST'));
    });
  });
}
