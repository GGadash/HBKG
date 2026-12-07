import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/models/slm_gps_status.dart';
import 'package:hbkg/core/models/slm_gps_integration_state.dart';
import 'package:hbkg/core/parsers/bkc_parser.dart';
import 'package:hbkg/core/services/gps_geotag_service.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:hbkg/features/common/slm_gps_status_badge.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GPS Geotagging & BKC In-Place Patching Tests', () {
    test('SlmGpsStatus formats coordinates and clock sources accurately', () {
      const lockedStatus = SlmGpsStatus(
        clockSource: 4,
        latitude: 6.900295,
        longitude: 79.926210,
        altitude: 25.4,
        precision: 3.2,
        isLocked: true,
      );

      expect(lockedStatus.isLocked, isTrue);
      expect(lockedStatus.clockSourceName, 'GPS Satellite');
      expect(lockedStatus.coordinatesFormatted, contains('6.90029° N, 79.92621° E'));
      expect(lockedStatus.coordinatesFormatted, contains('25.4m'));

      const indoorNtpStatus = SlmGpsStatus(
        clockSource: 6,
        latitude: null,
        longitude: null,
        isLocked: false,
      );

      expect(indoorNtpStatus.isLocked, isFalse);
      expect(indoorNtpStatus.clockSourceName, 'Internet NTP Server');
      expect(indoorNtpStatus.coordinatesFormatted, contains('No Satellite Fix'));
    });

    test('buildAnnotationMetadataXml produces valid HBK companion schema', () {
      final now = DateTime.utc(2026, 10, 26, 12, 0, 0);
      final xml = GpsGeotagService.buildAnnotationMetadataXml(
        latitude: 6.900295,
        longitude: 79.926210,
        uncertainty: 5.0,
        txtFileName: 'test_annot.txt',
        creationDate: now,
        fileId: 'hbkg_annot_123',
      );

      expect(xml, contains('<Latitude>6.900295</Latitude>'));
      expect(xml, contains('<Longitude>79.92621</Longitude>'));
      expect(xml, contains('<Uncertainty>5.0</Uncertainty>'));
      expect(xml, contains('<File>test_annot.txt</File>'));
      expect(xml, contains('<DestinationOnSxu>UnAttached/hbkg_annot_123</DestinationOnSxu>'));
      expect(xml, contains('<CreationDate>2026-10-26T12:00:00Z</CreationDate>'));
    });

    test('GpsGeotagService reads existing GPS from 2026-10-05 BKC file', () async {
      final file = File('misc/save/2026_10_05_15_05_47.total.bkc');
      if (!file.existsSync()) return;

      final bytes = await file.readAsBytes();
      final hasGps = GpsGeotagService.hasValidGps(bytes);
      expect(hasGps, isTrue);

      final coords = GpsGeotagService.readGpsCoordinates(bytes);
      expect(coords, isNotNull);
      expect(coords!['latitude'], closeTo(7.03, 0.05));
      expect(coords['longitude'], closeTo(79.9262, 0.05));

      final parsed = BkcParser.parse(bytes, fileName: '2026_10_05_15_05_47.total.bkc');
      expect(parsed.hasGps, isTrue);
      expect(parsed.latitude, closeTo(7.03, 0.05));
      expect(parsed.gpsFormatted, contains('7.0297'));
    });

    test('GpsGeotagService in-place patches 48-byte GPS records into unpatched BKC file', () async {
      final file = File('misc/save/2026_10_26_00_21_05.total.bkc');
      if (!file.existsSync()) return;

      final rawBytes = await file.readAsBytes();
      // Initially, unpatched indoor measurement has sentinel -1.797e+308
      expect(GpsGeotagService.hasValidGps(rawBytes), isFalse);

      final patchedBytes = GpsGeotagService.patchBkcGps(
        rawBytes,
        latitude: 6.900295,
        longitude: 79.926210,
        altitude: 28.5,
        precision: 4.5,
      );

      // Byte length must remain bit-for-bit identical
      expect(patchedBytes.length, rawBytes.length);

      // Should now be valid GPS
      expect(GpsGeotagService.hasValidGps(patchedBytes), isTrue);

      final coords = GpsGeotagService.readGpsCoordinates(patchedBytes);
      expect(coords, isNotNull);
      expect(coords!['latitude'], closeTo(6.900295, 0.00001));
      expect(coords['longitude'], closeTo(79.926210, 0.00001));
      expect(coords['altitude'], closeTo(28.5, 0.00001));

      // Must parse perfectly with BkcParser and preserve acoustic spectrum
      final parsed = BkcParser.parse(patchedBytes, fileName: 'patched.total.bkc');
      expect(parsed.hasGps, isTrue);
      expect(parsed.latitude, closeTo(6.900295, 0.00001));
      expect(parsed.longitude, closeTo(79.926210, 0.00001));
      expect(parsed.laeq, greaterThan(30.0));
      expect(parsed.spectrumEq.length, 36);
    });
  });

  group('AppState Geotagging & Default Settings Tests', () {
    test('AppState defaults autoPushGps and autoGeotagDownloadedBkc to true', () async {
      SharedPreferences.setMockInitialValues({});
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);

      expect(appState.autoPushGps, isTrue);
      expect(appState.autoGeotagDownloadedBkc, isTrue);
    });

    test('AppState coordinate getters and host GPS detection', () async {
      SharedPreferences.setMockInitialValues({});
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);

      await appState.clearGpsCoordinates();
      expect(appState.hasHostGps, isFalse);

      await appState.setGpsCoordinates(latitude: 6.900295, longitude: 79.926210, altitude: 25.0);
      expect(appState.hasHostGps, isTrue);
      expect(appState.effectiveGpsLatitude, closeTo(6.900295, 0.0001));
      expect(appState.effectiveGpsLongitude, closeTo(79.926210, 0.0001));

      appState.setAnnotationGpsCoordinates(lat: 6.901000, lon: 79.927000, uncertainty: 3.5);
      expect(appState.annotationLat, closeTo(6.901000, 0.0001));
      expect(appState.annotationGpsUncertainty, 3.5);
    });
  });

  group('SlmGpsStatusBadge Widget Tests', () {
    testWidgets('Renders GPS Inactive when no coordinates available', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);
      await appState.clearGpsCoordinates();

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<AppState>.value(
            value: appState,
            child: const Scaffold(
              body: Center(child: SlmGpsStatusBadge(compact: true)),
            ),
          ),
        ),
      );

      expect(find.text('No GPS'), findsOneWidget);
    });

    testWidgets('Renders Host GPS Ready when host coordinates are set', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);
      await appState.setGpsCoordinates(latitude: 6.900295, longitude: 79.926210);

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<AppState>.value(
            value: appState,
            child: const Scaffold(
              body: Center(child: SlmGpsStatusBadge(compact: true)),
            ),
          ),
        ),
      );

      expect(find.text('Host GPS'), findsOneWidget);

      // Tapping badge opens modal dialog
      await tester.tap(find.byType(SlmGpsStatusBadge));
      await tester.pumpAndSettle();

      expect(find.text('SLM GPS & Geotagging'), findsOneWidget);
      expect(find.text('HOST DEVICE LOCATION'), findsOneWidget);
      expect(find.text('Push Host GPS to SLM'), findsOneWidget);
    });
  });
  group('HBK 2255 GPS Web-XI Integration Specification Tests', () {
    test('Three GPS statuses accurately reflect state and staleness', () {
      final now = DateTime.now();

      // 1. Initial State (Waiting / Not Saved)
      final waitingState = SlmGpsIntegrationState(
        enabledStatus: GpsEnabledStatus.on,
        savedStatus: GpsSavedStatus.notSaved,
      );
      expect(waitingState.enabledStatusText, 'On');
      expect(waitingState.fixStatus, GpsFixStatus.waiting);
      expect(waitingState.fixStatusText, 'Waiting');
      expect(waitingState.savedStatusText, 'Not Saved');

      // 2. Fresh Fix Acquired (<60s)
      final freshState = SlmGpsIntegrationState(
        latitude: 6.927079,
        longitude: 79.861244,
        altitude: 15.0,
        accuracyM: 3.5,
        source: GpsLocationSource.slmInternal,
        appCaptureTime: now.subtract(const Duration(seconds: 15)),
        fixVerified: true,
        enabledStatus: GpsEnabledStatus.on,
        savedStatus: GpsSavedStatus.savedInApp,
      );
      expect(freshState.fixStatus, GpsFixStatus.current);
      expect(freshState.fixStatusText, 'Current');
      expect(freshState.savedStatusText, 'Saved in App');
      expect(freshState.formattedCoordinates, contains('6.927079° N, 79.861244° E'));
      expect(freshState.formattedAge, '15s ago');
      expect(freshState.sourceLabel, 'SLM Internal GPS (Primary)');

      // 3. Stale Fix (>60s)
      final staleState = freshState.copyWith(
        appCaptureTime: now.subtract(const Duration(seconds: 85)),
      );
      expect(staleState.isStale, isTrue);
      expect(staleState.fixStatus, GpsFixStatus.stale);
      expect(staleState.fixStatusText, contains('Stale'));
      expect(staleState.formattedAge, contains('1m 25s ago'));

      // 4. Fallback Sources
      final phoneFallback = freshState.copyWith(source: GpsLocationSource.phoneHostFallback);
      expect(phoneFallback.sourceLabel, 'Phone / Host GPS (Fallback)');

      final manualCoords = freshState.copyWith(source: GpsLocationSource.manualInput);
      expect(manualCoords.sourceLabel, 'Manual Coordinates');
    });

    test('AppState GPS lifecycle methods and fallbacks', () async {
      SharedPreferences.setMockInitialValues({});
      final sessionManager = SessionManager();
      final appState = AppState(sessionManager: sessionManager);

      // Initial state
      expect(appState.gpsIntegrationState.enabledStatus, GpsEnabledStatus.unknown);

      // Set phone GPS fallback
      appState.setPhoneGpsFallback(lat: 6.900295, lon: 79.926210, alt: 22.0);
      expect(appState.gpsIntegrationState.hasValidCoordinates, isTrue);
      expect(appState.gpsIntegrationState.source, GpsLocationSource.phoneHostFallback);
      expect(appState.gpsIntegrationState.savedStatus, GpsSavedStatus.savedInApp);
      expect(appState.metadata.latitude, 6.900295);

      // Set manual coordinates
      appState.setManualGpsCoordinates(lat: 6.910000, lon: 79.930000, alt: 10.0);
      expect(appState.gpsIntegrationState.source, GpsLocationSource.manualInput);
      expect(appState.metadata.latitude, 6.910000);

      // Save GPS Now to current measurement
      final saved = await appState.saveGpsNowToCurrentMeasurement();
      expect(saved, isTrue);
      expect(appState.gpsIntegrationState.savedStatus, GpsSavedStatus.savedInApp);
    });
  });

}
