import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/services/enp_project_export_service.dart';
import 'package:hbkg/core/services/gps_geotag_service.dart';

void main() {
  test('EnpProjectExportService generates valid schema v19 project.dat XML', () {
    final entry = EnpMeasurementEntry(
      index: 1,
      name: '2255-100868 01',
      guid: 'c9555256-64e3-4163-8b59-0a41da436860',
      startTime: DateTime(2026, 10, 5, 14, 51, 30),
      serialNumber: '2255-100868',
      bkcBytes: Uint8List(100),
      soundFreqWeight: 2,
    );

    final xml = EnpProjectExportService.generateProjectDatXml(
      projectName: 'Test Project Ace',
      projectId: 'ddb1d25e-14d5-4f6c-bab1-9f7764094e5b',
      measurements: [entry],
      creationTime: DateTime(2026, 10, 11, 23, 54, 23),
    );

    expect(xml.contains('<Value>Test Project Ace</Value>'), isTrue);
    expect(xml.contains('<Value>21</Value>'), isTrue);
    expect(xml.contains('c9555256-64e3-4163-8b59-0a41da436860'), isTrue);
    expect(xml.contains('"SoundFreqWeight":2'), isTrue);
  });

  test('EnpProjectExportService bundles BKC with companions and preserves SLM GPS by default', () async {
    final tempDir = await Directory.systemTemp.createTemp('hbkg_bundle_test_');
    try {
      final sampleBkc = File('misc/save/2026_10_26_00_17_44.total.bkc');
      if (sampleBkc.existsSync()) {
        final rawBytes = sampleBkc.readAsBytesSync();

        // 1. Default export: Preserves native SLM GPS, appends -HBKG
        final bundle = await EnpProjectExportService.bundleBkcWithCompanions(
          baseName: '2026_10_26_00_17_44',
          bkcBytes: rawBytes,
          destinationDir: tempDir,
          overwriteSlmGps: false,
        );

        expect(bundle, isNotNull);
        final defaultBkcFile = File('${tempDir.path}/2026_10_26_00_17_44-HBKG.total.bkc');
        expect(defaultBkcFile.existsSync(), isTrue);
        expect(File('${tempDir.path}/metadata.xml').existsSync(), isTrue);
        expect(File('${tempDir.path}/setup.xml').existsSync(), isTrue);
        expect(File('${tempDir.path}/system.xml').existsSync(), isTrue);
        expect(File('${tempDir.path}/markers.bkc').existsSync(), isTrue);

        // Native GPS should not be patched when overwriteSlmGps is false
        final defaultBytes = defaultBkcFile.readAsBytesSync();
        expect(GpsGeotagService.hasValidGps(defaultBytes), isFalse);

        // 2. Overwrite export: Patches GPS, appends -GPS-HBKG
        final gpsBundle = await EnpProjectExportService.bundleBkcWithCompanions(
          baseName: '2026_10_26_00_17_44',
          bkcBytes: rawBytes,
          destinationDir: tempDir,
          overwriteSlmGps: true,
          hostLatitude: 6.927079,
          hostLongitude: 79.861244,
          hostAltitude: 12.0,
        );

        expect(gpsBundle, isNotNull);
        final gpsBkcFile = File('${tempDir.path}/2026_10_26_00_17_44-GPS-HBKG.total.bkc');
        expect(gpsBkcFile.existsSync(), isTrue);

        final patchedBytes = gpsBkcFile.readAsBytesSync();
        expect(GpsGeotagService.hasValidGps(patchedBytes), isTrue);
        final coords = GpsGeotagService.readGpsCoordinates(patchedBytes);
        expect(coords!['latitude']!, closeTo(6.927079, 0.0001));
        expect(coords['longitude']!, closeTo(79.861244, 0.0001));
      }
    } finally {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('EnpProjectExportService creates working .enp and .np project archives', () async {
    final tempDir = await Directory.systemTemp.createTemp('hbkg_enp_test_');
    try {
      final sampleBkc = File('misc/save/2026_10_26_00_17_44.total.bkc');
      final bkcBytes = sampleBkc.existsSync() ? sampleBkc.readAsBytesSync() : Uint8List(500);

      final entry = EnpMeasurementEntry(
        index: 1,
        name: 'Field Survey 01',
        guid: 'a1b2c3d4-e5f6-4789-abcd-1234567890ab',
        startTime: DateTime.now(),
        serialNumber: '2255-100868',
        bkcBytes: bkcBytes,
      );

      final enpFile = await EnpProjectExportService.exportProjectContainer(
        projectName: 'ENP_UnitTest_Project',
        measurements: [entry],
        outputDirectory: tempDir,
        isNoisePartner: false,
      );

      expect(enpFile, isNotNull);
      expect(enpFile!.existsSync(), isTrue);
      expect(enpFile.path.endsWith('.enp'), isTrue);
      expect(enpFile.lengthSync() > 100, isTrue);

      final npFile = await EnpProjectExportService.exportProjectContainer(
        projectName: 'NP_UnitTest_Project',
        measurements: [entry],
        outputDirectory: tempDir,
        isNoisePartner: true,
      );

      expect(npFile, isNotNull);
      expect(npFile!.existsSync(), isTrue);
      expect(npFile.path.endsWith('.np'), isTrue);
      expect(npFile.lengthSync() > 100, isTrue);
    } finally {
      tempDir.deleteSync(recursive: true);
    }
  });
}
