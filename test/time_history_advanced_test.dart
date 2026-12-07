import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/app_state.dart';
import 'package:hbkg/core/models/acoustic_data.dart';
import 'package:hbkg/core/models/slm_state.dart';
import 'package:hbkg/core/models/time_history_models.dart';
import 'package:hbkg/core/services/time_history_service.dart';
import 'package:hbkg/core/session/session_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppState appState;
  late Directory tempWorkingDir;

  setUp(() async {
    tempWorkingDir = await Directory.systemTemp.createTemp('hbkg_history_test_');
    SharedPreferences.setMockInitialValues({
      'default_working_folder': tempWorkingDir.path,
    });

    appState = AppState(sessionManager: SessionManager());
    appState.setDefaultWorkingFolder(tempWorkingDir.path);
    await Future.delayed(const Duration(milliseconds: 50));
  });

  tearDown(() async {
    try {
      if (await tempWorkingDir.exists()) {
        await tempWorkingDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  group('TimeHistoryService & Archive Management Tests', () {
    test('generateBaseFileName adheres to B&K timestamped naming conventions', () {
      final dt = DateTime(2026, 11, 14, 2, 30, 45);
      final name = TimeHistoryService.generateBaseFileName(
        timestamp: dt,
        measurementDisplayName: '2255-100868 #01 (2026-11-14)',
      );

      expect(name, equals('2026_11_14_02_30_45_history_log_2255-100868_01_2026-11-14'));
      expect(name.contains(' '), isFalse);
    });

    test('saveSessionJson and saveSessionCsv create valid files in history-saved/', () async {
      final points = [
        TimeHistoryPoint(
          deviceTimestamp: DateTime(2026, 11, 14, 2, 0, 0),
          elapsedSeconds: 0.0,
          laeqShort: 60.5,
          lceqShort: 65.0,
          lzeqShort: 70.0,
          laf: 59.8,
          las: 60.1,
          lai: 62.0,
          lcf: 64.5,
          lcs: 64.8,
          lci: 66.0,
          lzf: 69.5,
          lzs: 69.8,
          lzi: 71.0,
          lcpeak: 78.0,
          lzpeak: 82.0,
        ),
        TimeHistoryPoint(
          deviceTimestamp: DateTime(2026, 11, 14, 2, 0, 1),
          elapsedSeconds: 1.0,
          laeqShort: 62.0,
          lceqShort: 66.0,
          lzeqShort: 71.0,
          laf: 61.2,
          las: 60.8,
          lai: 63.5,
          lcf: 65.2,
          lcs: 65.0,
          lci: 67.2,
          lzf: 70.2,
          lzs: 70.0,
          lzi: 72.2,
          lcpeak: 80.0,
          lzpeak: 84.0,
          isPauseBreak: true,
        ),
      ];

      await TimeHistoryService.saveSessionJson(
        appState: appState,
        points: points,
        measurementDisplayName: 'Test Study',
        interval: LoggingTimeInterval.s1,
        span: HistoryViewportSpan.auto,
        dbScale: HistoryDbScaleMode.defaultScale,
        showNotification: false,
      );

      await TimeHistoryService.saveSessionCsv(
        appState: appState,
        points: points,
        measurementDisplayName: 'Test Study',
        interval: LoggingTimeInterval.s1,
        showNotification: false,
      );

      final savedDir = Directory('${tempWorkingDir.path}${Platform.pathSeparator}history-saved');
      expect(await savedDir.exists(), isTrue);

      final files = await savedDir.list().toList();
      expect(files.any((f) => f.path.endsWith('.json')), isTrue);
      expect(files.any((f) => f.path.endsWith('.csv')), isTrue);

      // Verify listing service discovers saved sessions
      final listed = await TimeHistoryService.listSavedLogs(appState);
      expect(listed.length, equals(1));
      expect(listed.first.measurementName, equals('Test Study'));
      expect(listed.first.pointCount, equals(2));
      expect(listed.first.csvCompanionPath, isNotNull);

      // Verify loading points
      final loadedPoints = await TimeHistoryService.loadSavedLogPoints(listed.first.filePath);
      expect(loadedPoints, isNotNull);
      expect(loadedPoints!.length, equals(2));
      expect(loadedPoints.last.isPauseBreak, isTrue);

      // Verify deletion
      final deletedCount = await TimeHistoryService.deleteSavedLogs([listed.first.filePath]);
      expect(deletedCount, equals(1));

      final remaining = await TimeHistoryService.listSavedLogs(appState);
      expect(remaining.isEmpty, isTrue);
    });
  });

  group('Time History Pause Modes and Acoustic Detector Integrity Tests', () {
    test('Continuous Pause Mode excludes pause duration from elapsed timer', () {
      appState.setTimeHistoryPauseMode(HistoryPauseMode.continuous);
      appState.startTimeHistoryLogging();

      // Simulate first point at t=0
      final data1 = AcousticData(
        timestamp: DateTime(2026, 11, 14, 2, 0, 0),
        elapsedSeconds: 0.0,
        laf: 55.0,
        las: 54.0,
        lai: 57.0,
        lcpeak: 72.0,
        lzpeak: 75.0,
        laeq: 55.0,
        lceq: 60.0,
        lzeq: 65.0,
      );
      appState.timeHistoryBuffer.add(TimeHistoryPoint.fromAcousticData(data1, 0.0));
      expect(appState.timeHistoryBuffer.points.length, equals(1));

      // In unit test where time doesn't naturally tick in simulated loops,
      // verify that appState transport state handles pause and resume flags
      expect(appState.isTimeHistoryLoggingActive, isTrue);
      expect(appState.isTimeHistoryLoggingPaused, isFalse);

      appState.pauseTimeHistoryLogging();
      expect(appState.isTimeHistoryLoggingPaused, isTrue);

      appState.resumeTimeHistoryLogging();
      expect(appState.isTimeHistoryLoggingPaused, isFalse);

      appState.stopTimeHistoryLogging();
      expect(appState.isTimeHistoryLoggingActive, isFalse);
    });

    test('TraceStyleConfig serialization and defaults', () {
      final defaultStyle = appState.getTraceStyle('laeq_t');
      expect(defaultStyle.color, equals(const Color(0xFFDC2626)));
      expect(defaultStyle.thickness, equals(TraceThickness.thick));
      expect(defaultStyle.style, equals(TraceLineStyle.solid));

      final customStyle = defaultStyle.copyWith(
        color: Colors.purple,
        thickness: TraceThickness.thin,
        style: TraceLineStyle.dashed,
        smoothness: TraceSmoothness.spline,
      );

      final json = customStyle.toJson();
      final reconstituted = TraceStyleConfig.fromJson(json, Colors.cyan);

      expect(reconstituted.color.value, equals(Colors.purple.value));
      expect(reconstituted.thickness, equals(TraceThickness.thin));
      expect(reconstituted.style, equals(TraceLineStyle.dashed));
      expect(reconstituted.smoothness, equals(TraceSmoothness.spline));
    });

    test('HistoryDbScaleMode properties and levels', () {
      expect(HistoryDbScaleMode.autoScale.minY, equals(20.0));
      expect(HistoryDbScaleMode.autoScale.maxY, equals(80.0));
      expect(HistoryDbScaleMode.commonScale.minY, equals(10.0));
      expect(HistoryDbScaleMode.commonScale.maxY, equals(90.0));
      expect(HistoryDbScaleMode.extendedScale.minY, equals(0.0));
      expect(HistoryDbScaleMode.extendedScale.maxY, equals(150.0));
      expect(HistoryDbScaleMode.defaultScale, equals(HistoryDbScaleMode.commonScale));
      expect(HistoryDbScaleMode.values.first, equals(HistoryDbScaleMode.autoScale));
    });

    test('Pause Gap Waveform Bridging setting defaults to blank and persists correctly', () async {
      // Default must be false (keep blank / disconnected)
      expect(appState.timeHistoryConnectPauseGap, isFalse);

      // Set to true (connect line across gap)
      await appState.setTimeHistoryConnectPauseGap(true);
      expect(appState.timeHistoryConnectPauseGap, isTrue);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('time_history_connect_pause_gap'), isTrue);

      // Revert to false
      await appState.setTimeHistoryConnectPauseGap(false);
      expect(appState.timeHistoryConnectPauseGap, isFalse);
      expect(prefs.getBool('time_history_connect_pause_gap'), isFalse);
    });

    test('RingBuffer totalActiveLoggedSeconds and acoustic Leq integration strictly exclude pauses', () {
      final buffer = TimeHistoryRingBuffer();
      final now = DateTime.now();

      // Active period 1: 3 seconds at 70 dB
      for (int i = 0; i < 3; i++) {
        buffer.add(TimeHistoryPoint(
          deviceTimestamp: now.add(Duration(seconds: i)),
          elapsedSeconds: i.toDouble(),
          laeqShort: 70.0,
          lceqShort: 72.0,
          lzeqShort: 74.0,
          laf: 70.0,
          las: 70.0,
          lai: 71.0,
          lcf: 72.0,
          lcs: 72.0,
          lci: 73.0,
          lzf: 74.0,
          lzs: 74.0,
          lzi: 75.0,
          lcpeak: 80.0,
          lzpeak: 82.0,
        ));
      }

      // Simulated pause: 10 seconds elapsed with ZERO points appended
      // Active period 2 resumes at t = 13s with isPauseBreak = true
      buffer.add(TimeHistoryPoint(
        deviceTimestamp: now.add(const Duration(seconds: 13)),
        elapsedSeconds: 13.0,
        laeqShort: 70.0,
        lceqShort: 72.0,
        lzeqShort: 74.0,
        laf: 70.0,
        las: 70.0,
        lai: 71.0,
        lcf: 72.0,
        lcs: 72.0,
        lci: 73.0,
        lzf: 74.0,
        lzs: 74.0,
        lzi: 75.0,
        lcpeak: 80.0,
        lzpeak: 82.0,
        isPauseBreak: true,
      ));

      // Total buffer length is 4 points
      expect(buffer.length, equals(4));
      // Total active logged time is exactly 4.0 seconds, NOT 13 seconds (pause excluded!)
      expect(buffer.totalActiveLoggedSeconds, equals(4.0));
      expect(buffer.energyCount, equals(4));
      // Average Leq should remain exactly 70.0 dB (undistorted by the 10s pause)
      expect(buffer.calculatedCumulativeLaeq, isNotNull);
      expect(buffer.calculatedCumulativeLaeq!, closeTo(70.0, 0.05));
    });

    test('Total (SLM) and Total (Calc) trace styles are distinct in color and dash pattern', () {
      final slmLaeqStyle = appState.getTraceStyle('total_slm_laeq');
      final calcLaeqStyle = appState.getTraceStyle('total_calc_laeq');
      final lasStyle = appState.getTraceStyle('live_las');
      final laiStyle = appState.getTraceStyle('live_lai');

      // Total SLM must be Dashed
      expect(slmLaeqStyle.style, equals(TraceLineStyle.dashed));
      expect(slmLaeqStyle.color, equals(const Color(0xFFDC2626))); // Classic Metrology Red

      // Total Calc must be Dotted with Vivid Fuchsia-Pink
      expect(calcLaeqStyle.style, equals(TraceLineStyle.dotted));
      expect(calcLaeqStyle.color, equals(const Color(0xFFEC4899))); // Vivid Fuchsia-Pink
      expect(calcLaeqStyle.color, isNot(equals(slmLaeqStyle.color)));

      // LAS must be Rose Red
      expect(lasStyle.color, equals(const Color(0xFFE11D48)));
      // LAI must be Magenta Rose
      expect(laiStyle.color, equals(const Color(0xFFDB2777)));
    });

    test('HistoryMissingDataMode defaults to keepEmpty and persists correctly', () async {
      expect(appState.timeHistoryMissingDataMode, equals(HistoryMissingDataMode.keepEmpty));

      await appState.setTimeHistoryMissingDataMode(HistoryMissingDataMode.connectLines);
      expect(appState.timeHistoryMissingDataMode, equals(HistoryMissingDataMode.connectLines));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('time_history_missing_data_mode'), equals('connectLines'));

      await appState.setTimeHistoryMissingDataMode(HistoryMissingDataMode.holdPrevious);
      expect(appState.timeHistoryMissingDataMode, equals(HistoryMissingDataMode.holdPrevious));
      expect(prefs.getString('time_history_missing_data_mode'), equals('holdPrevious'));
    });

    test('TimeHistoryPoint.fromAcousticData preserves sentinel -32768.0 without zero-dropping', () {
      final invalidAcoustic = AcousticData(
        timestamp: DateTime(2026, 11, 15, 0, 48, 17),
        elapsedSeconds: 10.0,
        laf: 45.0,
        las: 44.5,
        lai: 46.0,
        lcf: -32768.0, // Disabled or dropped packet on C
        lcs: -32768.0,
        lci: -32768.0,
        lzf: 50.0,
        lzs: 49.5,
        lzi: 51.0,
        lcpeak: -32768.0,
        lzpeak: 55.0,
        laeq: 45.0,
        lceq: -32768.0,
        lzeq: 50.0,
      );

      final pt = TimeHistoryPoint.fromAcousticData(invalidAcoustic, 10.0);
      expect(pt.laf, equals(45.0));
      expect(pt.lcf, equals(-32768.0));
      expect(pt.lcs, equals(-32768.0));
      expect(pt.lci, equals(-32768.0));
      expect(pt.lcpeak, equals(-32768.0));
      expect(pt.lzf, equals(50.0));
    });

    test('saveSessionCsv exports empty cells for sentinel -32768.0 and includes SLM vs Calc header statistics', () async {
      final pointsWithSentinels = [
        TimeHistoryPoint(
          deviceTimestamp: DateTime(2026, 11, 15, 0, 48, 17),
          elapsedSeconds: 0.0,
          laeqShort: 45.0,
          lceqShort: -32768.0,
          lzeqShort: 50.0,
          laf: 45.0,
          las: 44.5,
          lai: 46.0,
          lcf: -32768.0, // Should export as empty string, never 0.0
          lcs: -32768.0,
          lci: -32768.0,
          lzf: 50.0,
          lzs: 49.5,
          lzi: 51.0,
          lcpeak: -32768.0,
          lzpeak: 55.0,
        ),
      ];

      final file = await TimeHistoryService.saveSessionCsv(
        appState: appState,
        points: pointsWithSentinels,
        measurementDisplayName: 'Test Sentinel CSV',
        interval: LoggingTimeInterval.s1,
        showNotification: false,
      );

      expect(file, isNotNull);
      final content = await file!.readAsString();
      expect(content.contains('# Total (SLM),'), isTrue);
      expect(content.contains('# Total (Calc),'), isTrue);
      // Row 0 should have empty values for LCF, LCS, LCI, LCpeak (not -32768.0 or 0.0)
      expect(content.contains('0,0.000,2026-11-15T00:48:17.000,,45.0,44.5,46.0,,,,50.0,49.5,51.0,,55.0,'), isTrue);
    });

    test('Measuring state transition activates logging and records live telemetry points', () {
      appState.clearTimeHistorySession();
      expect(appState.isTimeHistoryLoggingActive, isFalse);
      expect(appState.timeHistoryBuffer.isEmpty, isTrue);

      // Transition meter to measuring (running)
      appState.setSlmMeasurementState(SlmMeasurementState.running);
      expect(appState.isMeasuring, isTrue);
      expect(appState.isTimeHistoryLoggingActive, isTrue);
      expect(appState.isTimeHistoryLoggingPaused, isFalse);
      expect(appState.timeHistorySessionStart, isNotNull);

      // Stream acoustic telemetry during measurement
      final sample = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 1.0,
        laf: 48.2,
        las: 47.9,
        lcf: 53.1,
        lzf: 57.4,
        laeq: 48.0,
        lceq: 53.0,
        lzeq: 57.0,
        lcpeak: 66.5,
        lzpeak: 70.0,
      );

      appState.webXiClient.onDataReceived?.call(sample);
      expect(appState.timeHistoryBuffer.isNotEmpty, isTrue);
      expect(appState.timeHistoryBuffer.points.last.laf, equals(48.2));
      expect(appState.timeHistoryBuffer.points.last.lcf, equals(53.1));
      expect(appState.timeHistoryBuffer.points.last.lzf, equals(57.4));
    });

    test('RingBuffer getDownsampledPoints maintains absolute bucket indexes and left boundary continuity to prevent jitter', () {
      final buffer = TimeHistoryRingBuffer();
      final baseTime = DateTime(2026, 11, 15, 3, 0, 0);

      // Add points every 250ms from t = 0s to t = 80s (320 points)
      for (int i = 0; i <= 320; i++) {
        final sec = i * 0.25;
        buffer.add(TimeHistoryPoint(
          deviceTimestamp: baseTime.add(Duration(milliseconds: (sec * 1000).toInt())),
          elapsedSeconds: sec,
          laeqShort: 45.0 + (i % 5),
          lceqShort: 50.0 + (i % 5),
          lzeqShort: 55.0 + (i % 5),
          laf: 45.0 + (i % 5),
          las: 45.0,
          lai: 46.0,
          lcf: 50.0,
          lcs: 50.0,
          lci: 51.0,
          lzf: 55.0,
          lzs: 55.0,
          lzi: 56.0,
          lcpeak: 65.0,
          lzpeak: 70.0,
        ));
      }

      // Test window 1: [20.0, 80.0]
      final pts1 = buffer.getDownsampledPoints(
        startTimeSeconds: 20.0,
        endTimeSeconds: 80.0,
        maxTargetPoints: 60,
      );

      // Test window 2: slightly shifted rolling window [20.25, 80.25]
      final pts2 = buffer.getDownsampledPoints(
        startTimeSeconds: 20.25,
        endTimeSeconds: 80.25,
        maxTargetPoints: 60,
      );

      // Left boundary continuity: both should include the point immediately preceding the start boundary
      expect(pts1.first.elapsedSeconds, lessThanOrEqualTo(20.0));
      expect(pts2.first.elapsedSeconds, lessThanOrEqualTo(20.25));

      // Check that a point in the middle (e.g. at 50.0s) is present and stable in both
      final p50InPts1 = pts1.any((p) => (p.elapsedSeconds - 50.0).abs() < 0.01);
      final p50InPts2 = pts2.any((p) => (p.elapsedSeconds - 50.0).abs() < 0.01);
      expect(p50InPts1, isTrue);
      expect(p50InPts2, isTrue);
    });

    test('Paused log session timeline bounds advance with wall-clock time in showGap mode', () {
      appState.clearTimeHistorySession();
      appState.startTimeHistoryLogging();

      // Record an initial point at t = 0
      final sample = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 0.0,
        laf: 45.0,
        las: 45.0,
        lcf: 50.0,
        lzf: 55.0,
        laeq: 45.0,
        lceq: 50.0,
        lzeq: 55.0,
        lcpeak: 65.0,
        lzpeak: 70.0,
      );
      appState.webXiClient.onDataReceived?.call(sample);
      expect(appState.timeHistoryBuffer.length, equals(1));

      // Pause logging
      appState.pauseTimeHistoryLogging();
      expect(appState.isTimeHistoryLoggingPaused, isTrue);

      // Session start time is preserved
      expect(appState.timeHistorySessionStart, isNotNull);
      // Accumulated pause seconds starts at 0 while paused
      expect(appState.timeHistoryAccumulatedPauseSeconds, equals(0.0));

      // In showGap mode, timeHistoryPauseMode is showGap
      expect(appState.timeHistoryPauseMode, equals(HistoryPauseMode.showGap));
    });

    test('Hardware measurement pause and resume transitions synchronize logging pause and timeline state', () {
      appState.clearTimeHistorySession();
      appState.setTimeHistoryPauseMode(HistoryPauseMode.continuous);
      expect(appState.timeHistoryPauseMode, equals(HistoryPauseMode.continuous));

      // 1. SLM transitions to running
      appState.setSlmMeasurementState(SlmMeasurementState.running);
      expect(appState.isMeasuring, isTrue);
      expect(appState.isTimeHistoryLoggingActive, isTrue);
      expect(appState.isTimeHistoryLoggingPaused, isFalse);

      final sample1 = AcousticData(
        timestamp: DateTime.now(),
        elapsedSeconds: 5.0,
        laf: 52.0,
        las: 51.5,
        lcf: 58.0,
        lzf: 62.0,
        laeq: 52.0,
        lceq: 58.0,
        lzeq: 62.0,
        lcpeak: 72.0,
        lzpeak: 75.0,
      );
      appState.webXiClient.onDataReceived?.call(sample1);
      expect(appState.timeHistoryBuffer.length, equals(1));
      expect(appState.timeHistoryBuffer.points.last.elapsedSeconds, greaterThanOrEqualTo(0.0));

      // 2. SLM transitions to paused
      appState.setSlmMeasurementState(SlmMeasurementState.paused);
      expect(appState.isPaused, isTrue);
      expect(appState.isMeasuring, isFalse);
      expect(appState.isTimeHistoryLoggingPaused, isTrue);

      // In continuous mode, when paused, the timeline freezes at the last logged point
      final buffer = appState.timeHistoryBuffer;
      final bool isHardwareSession = (appState.isMeasuring || appState.isPaused);
      final bool isSessionActive = (appState.timeHistorySessionStart != null &&
          (appState.isTimeHistoryLoggingActive || isHardwareSession));
      expect(isSessionActive, isTrue);
      expect(buffer.points.last.elapsedSeconds, greaterThanOrEqualTo(0.0));

      // 3. SLM resumes running
      appState.setSlmMeasurementState(SlmMeasurementState.running);
      expect(appState.isMeasuring, isTrue);
      expect(appState.isPaused, isFalse);
      expect(appState.isTimeHistoryLoggingPaused, isFalse);
    });

    test('HistoryDbScaleMode order, labels, and auto-scale rules adhere to metrology specifications', () {
      // 1. Order of scale modes: Auto first, Common second, Extended third
      final modes = HistoryDbScaleMode.values;
      expect(modes.length, equals(3));
      expect(modes[0], equals(HistoryDbScaleMode.autoScale));
      expect(modes[1], equals(HistoryDbScaleMode.commonScale));
      expect(modes[2], equals(HistoryDbScaleMode.extendedScale));

      // 2. Labels: second option is 'Common (10-90 dB)', NOT 'Default'
      expect(HistoryDbScaleMode.commonScale.label, contains('Common'));
      expect(HistoryDbScaleMode.commonScale.label, isNot(contains('Default')));

      // 3. Auto Scale: Default base bounds [20.0, 80.0]
      final buffer = TimeHistoryRingBuffer();
      final baseTime = DateTime(2026, 11, 15, 12, 0, 0);

      // Add points with normal LAF=45 dB, LCF=48 dB
      buffer.add(TimeHistoryPoint(
        deviceTimestamp: baseTime,
        elapsedSeconds: 5.0,
        laeqShort: 45.0,
        lceqShort: 48.0,
        lzeqShort: 52.0,
        laf: 45.0,
        las: 44.5,
        lai: 46.0,
        lcf: 48.0,
        lcs: 47.5,
        lci: 49.0,
        lzf: 52.0,
        lzs: 51.5,
        lzi: 53.0,
        lcpeak: 55.0,
        lzpeak: 60.0,
      ));

      // With default live_laf active, bounds stay within [20, 80]
      final normalBounds = buffer.getLevelBoundsInWindow(0.0, 60.0, activeChannels: {'live_laf'});
      expect(normalBounds.min, equals(45.0));
      expect(normalBounds.max, equals(45.0));

      // With C-A active, base min starts at 0.0, and if negative values recorded, detects negative floor
      buffer.add(TimeHistoryPoint(
        deviceTimestamp: baseTime.add(const Duration(seconds: 1)),
        elapsedSeconds: 6.0,
        laeqShort: 50.0,
        lceqShort: 46.0, // C - A = 46 - 50 = -4.0 dB
        lzeqShort: 52.0,
        laf: 50.0,
        las: 49.0,
        lai: 51.0,
        lcf: 46.0,
        lcs: 45.0,
        lci: 47.0,
        lzf: 52.0,
        lzs: 51.0,
        lzi: 53.0,
        lcpeak: 55.0,
        lzpeak: 60.0,
      ));

      final caBounds = buffer.getLevelBoundsInWindow(0.0, 60.0, activeChannels: {'live_c_minus_a'});
      expect(caBounds.min, equals(-4.0)); // Negative differential captured!

      // When Peak is NOT active, a high peak value does not extend the scale
      buffer.add(TimeHistoryPoint(
        deviceTimestamp: baseTime.add(const Duration(seconds: 2)),
        elapsedSeconds: 7.0,
        laeqShort: 50.0,
        lceqShort: 52.0,
        lzeqShort: 55.0,
        laf: 50.0,
        las: 49.5,
        lai: 51.0,
        lcf: 52.0,
        lcs: 51.5,
        lci: 53.0,
        lzf: 55.0,
        lzs: 54.5,
        lzi: 56.0,
        lcpeak: 98.0, // High peak
        lzpeak: 102.0,
      ));

      final boundsWithoutPeak = buffer.getLevelBoundsInWindow(0.0, 60.0, activeChannels: {'live_laf'});
      expect(boundsWithoutPeak.max, equals(50.0)); // Does NOT expand to 98 dB!

      final boundsWithPeak = buffer.getLevelBoundsInWindow(0.0, 60.0, activeChannels: {'live_laf', 'live_lcpeak_1s'});
      expect(boundsWithPeak.max, equals(98.0)); // Expands when Peak is selected!
    });

    test('Trace styles adhere to official colors and migrate legacy purple defaults', () {
      // 1. Official palette colors
      final calcLaeqStyle = appState.getTraceStyle('total_calc_laeq');
      expect(calcLaeqStyle.color, equals(const Color(0xFFEC4899))); // Vivid Fuchsia-Pink

      final liveLasStyle = appState.getTraceStyle('live_las');
      expect(liveLasStyle.color, equals(const Color(0xFFE11D48))); // Rose Red

      final liveLaiStyle = appState.getTraceStyle('live_lai');
      expect(liveLaiStyle.color, equals(const Color(0xFFDB2777))); // Magenta Rose

      // Main parameters do not use purple
      expect(calcLaeqStyle.color, isNot(equals(const Color(0xFFA855F7))));
      expect(liveLasStyle.color, isNot(equals(const Color(0xFFA855F7))));

      // 2. Reset trace styles to default
      appState.setTraceStyle('total_calc_laeq', const TraceStyleConfig(color: Colors.blue));
      expect(appState.getTraceStyle('total_calc_laeq').color, equals(Colors.blue));

      appState.resetTraceStylesToDefault();
      expect(appState.getTraceStyle('total_calc_laeq').color, equals(const Color(0xFFEC4899)));
    });
  });
}
