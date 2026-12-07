import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/models/marker_model.dart';
import 'package:hbkg/core/services/marker_bkc_service.dart';
import 'package:hbkg/core/services/enp_project_export_service.dart';

void main() {
  group('MarkerBkcService Binary Architecture Tests', () {
    test('generateMarkersBkc produces valid 3-part container with 100-byte records', () {
      final now = DateTime(2026, 11, 15, 20, 16, 38);
      final markers = [
        AcousticMarker(
          id: 'test_m1',
          label: 'Marker 1',
          category: MarkerCategory.m1,
          startTimestamp: now.add(const Duration(seconds: 2)),
          endTimestamp: now.add(const Duration(seconds: 10)),
        ),
        AcousticMarker(
          id: 'test_exclude',
          label: 'Exclude',
          category: MarkerCategory.exclude,
          startTimestamp: now.add(const Duration(seconds: 12)),
          endTimestamp: now.add(const Duration(seconds: 18)),
        ),
      ];

      final bkcBytes = MarkerBkcService.generateMarkersBkc(
        markers: markers,
        measurementStartTime: now,
        measurementDuration: const Duration(seconds: 30),
      );

      // Save in system temp for optional B&K library inspection
      final outScratch = File('${Directory.systemTemp.path}${Platform.pathSeparator}dart_generated_marker.bkc');
      outScratch.writeAsBytesSync(bkcBytes);

      final bdata = ByteData.sublistView(bkcBytes);

      // 1. Container Header Check (12 bytes)
      expect(bdata.getUint32(0, Endian.little), equals(0x72E176FB), reason: 'Container magic must match 0x72E176FB');
      expect(bdata.getUint32(4, Endian.little), equals(0), reason: 'Version must be 0');
      expect(bdata.getUint32(8, Endian.little), equals(3), reason: 'PartCount must be 3');

      // 2. Directory Table Check (78 bytes -> offset 12..90)
      // Entry 0: .Part0 (offset 12)
      final p0NameLen = bdata.getUint16(12, Endian.little);
      expect(p0NameLen, equals(6), reason: '.Part0 has 6 characters');
      final p0Offset = bdata.getUint64(26, Endian.little);
      final p0Len = bdata.getUint64(34, Endian.little);
      expect(p0Len, equals(64), reason: 'Part 0 is always 64 bytes');

      // Entry 1: .Part1 (offset 42)
      final p1NameLen = bdata.getUint16(42, Endian.little);
      expect(p1NameLen, equals(6), reason: '.Part1 has 6 characters');
      final p1Offset = bdata.getUint64(56, Endian.little);
      final p1Len = bdata.getUint64(64, Endian.little);

      // Entry 2: "" XML master (offset 72)
      final p2NameLen = bdata.getUint16(72, Endian.little);
      expect(p2NameLen, equals(0), reason: 'Part 2 has empty name');
      final p2Offset = bdata.getUint64(74, Endian.little);
      final p2Len = bdata.getUint64(82, Endian.little);
      expect(p2Offset, equals(90), reason: 'XML Master is placed at offset 90');

      // Verify directory bounds: 12 + 30 + 30 + 18 = 90
      expect(p0Offset, equals(90 + p2Len));
      expect(p1Offset, equals(p0Offset + p0Len));
      expect(bkcBytes.length, equals(p1Offset + p1Len));

      // 3. XML Master Document (Part 2)
      final xmlBytes = bkcBytes.sublist(p2Offset, p2Offset + p2Len);
      final xmlStr = utf8.decode(xmlBytes);
      expect(xmlStr.contains('<Storage Version="1">'), isTrue);
      expect(xmlStr.contains('<ApplicationName>EnviroNoisePartner</ApplicationName>'), isTrue);
      expect(xmlStr.contains('<ClockSource ClockId="'), isTrue);
      expect(xmlStr.contains('<Sequence Name="MarkerTime" DataType="BKTimeSpan" Id="0">'), isTrue);
      expect(xmlStr.contains('<Sequence Name="BKMarkerType.TotalMinusExclude" DataType="MarkerValueRecordBoolean" Id="1">'), isTrue);
      expect(xmlStr.contains('<Sequence Name="BKMarkerType.Total" DataType="MarkerValueRecordBoolean" Id="2">'), isTrue);
      expect(xmlStr.contains('<Sequence Name="Marker 1" DataType="MarkerValueRecordBoolean" Id="3">'), isTrue);
      expect(xmlStr.contains('<Sequence Name="Marker 2" DataType="MarkerValueRecordBoolean" Id="4">'), isTrue);
      expect(xmlStr.contains('<Sequence Name="Marker 3" DataType="MarkerValueRecordBoolean" Id="5">'), isTrue);
      expect(xmlStr.contains('<Sequence Name="Exclude" DataType="MarkerValueRecordBoolean" Id="6">'), isTrue);

      // 4. Part 1 Stream Header (90 bytes)
      final p1HeaderData = ByteData.sublistView(bkcBytes, p1Offset, p1Offset + 90);
      expect(p1HeaderData.getUint32(0, Endian.little), equals(0x1A2B3C5E), reason: 'Part 1 magic must match 0x1A2B3C5E');
      expect(p1HeaderData.getUint32(8, Endian.little), equals(90), reason: 'Header length must be 90 bytes');
      expect(p1HeaderData.getUint32(12, Endian.little), equals(1), reason: 'Segments count must be 1');
      expect(p1HeaderData.getUint64(24, Endian.little), equals(30001), reason: 'DurationMs + 1');
      expect(p1HeaderData.getUint64(32, Endian.little), equals(6), reason: 'Channel count must be 6');

      // 5. Part 1 Records: Must be integer multiple of 100 bytes
      final recordsBytes = bkcBytes.sublist(p1Offset + 90, p1Offset + p1Len);
      expect(recordsBytes.length % 100, equals(0), reason: 'Records stream must be an exact multiple of 100 bytes');
      final recordCount = recordsBytes.length ~/ 100;
      expect(recordCount, greaterThanOrEqualTo(8)); // 6 baseline + 2 end of meas + marker transitions

      // 6. Verify Baseline Records at t=0
      final recData = ByteData.sublistView(recordsBytes);
      // Rec 0: Ch 1 (TotalMinusExclude), state 1
      expect(recData.getInt64(0, Endian.little), equals(0));
      expect(recData.getInt16(8, Endian.little), equals(1));
      expect(recData.getInt16(10, Endian.little), equals(1));

      // Rec 1: Ch 2 (Total), state 1
      expect(recData.getInt64(100, Endian.little), equals(0));
      expect(recData.getInt16(108, Endian.little), equals(2));
      expect(recData.getInt16(110, Endian.little), equals(1));

      // Rec 2: Ch 3 (M1), state 0
      expect(recData.getInt64(200, Endian.little), equals(0));
      expect(recData.getInt16(208, Endian.little), equals(3));
      expect(recData.getInt16(210, Endian.little), equals(0));

      // 7. Verify chronological sorting
      int lastTimestamp = 0;
      for (int i = 0; i < recordCount; i++) {
        final t = recData.getInt64(i * 100, Endian.little);
        expect(t, greaterThanOrEqualTo(lastTimestamp), reason: 'Records must be strictly chronologically sorted');
        lastTimestamp = t;
      }
    });

    test('generateMarkersBkc enforces minimum 100ms clamp for momentary marker taps', () {
      final now = DateTime(2026, 11, 15, 20, 16, 38);
      final markers = [
        AcousticMarker(
          id: 'tap_m1',
          label: 'Tap',
          category: MarkerCategory.m1,
          startTimestamp: now.add(const Duration(seconds: 5)),
          endTimestamp: now.add(const Duration(seconds: 5)), // Zero duration tap
        ),
      ];

      final bkcBytes = MarkerBkcService.generateMarkersBkc(
        markers: markers,
        measurementStartTime: now,
      );

      final p1Offset = ByteData.sublistView(bkcBytes).getUint64(56, Endian.little);
      final p1Len = ByteData.sublistView(bkcBytes).getUint64(64, Endian.little);
      final recordsBytes = bkcBytes.sublist(p1Offset + 90, p1Offset + p1Len);
      final recData = ByteData.sublistView(recordsBytes);

      // Find M1 ON and OFF records
      int onTime = -1;
      int offTime = -1;
      for (int i = 0; i < recordsBytes.length ~/ 100; i++) {
        final t = recData.getInt64(i * 100, Endian.little);
        final ch = recData.getInt16(i * 100 + 8, Endian.little);
        final st = recData.getInt16(i * 100 + 10, Endian.little);
        if (ch == 3 && st == 1) onTime = t;
        if (ch == 3 && st == 0 && t > 0) offTime = t;
      }

      expect(onTime, equals(5000));
      expect(offTime, equals(5100), reason: 'Zero-duration tap must be clamped to minimum 100ms');
    });

    test('defaultMarkersBkc returns valid non-null parseable B&K container', () {
      final defaultBytes = EnpProjectExportService.defaultMarkersBkc;
      expect(defaultBytes.length, greaterThan(1000));
      final bdata = ByteData.sublistView(defaultBytes);
      expect(bdata.getUint32(0, Endian.little), equals(0x72E176FB));
      expect(bdata.getUint32(8, Endian.little), equals(3));
    });
  });

  group('EnpProjectExportService Schema Version 21 Tests', () {
    test('generateProjectDatXml outputs valid Schema Version 21 with MarkerSetup', () {
      final xml = EnpProjectExportService.generateProjectDatXml(
        projectName: 'Test Project',
        projectId: '00000000-0000-4000-8000-000000000001',
        measurements: [
          EnpMeasurementEntry(
            index: 1,
            name: 'Meas 01',
            guid: '00000000-0000-4000-8000-000000000002',
            startTime: DateTime(2026, 11, 15, 20, 16, 38),
            serialNumber: '100868',
            bkcBytes: Uint8List(100),
          ),
        ],
      );

      expect(xml.contains('<Name>Version</Name>\r\n    <Value>21</Value>') ||
             xml.contains('<Name>Version</Name>\n    <Value>21</Value>'), isTrue);
      expect(xml.contains('<Name>MarkerSetupName0</Name>'), isTrue);
      expect(xml.contains('<Name>MarkerSetupColor0</Name>'), isTrue);
      expect(xml.contains('<Name>MarkerSetupType0</Name>'), isTrue);
      expect(xml.contains('<Name>MarkerSetupName3</Name>'), isTrue);
      expect(xml.contains('<Name>MarkerSetupType3</Name>\r\n    <Value>Exclude</Value>') ||
             xml.contains('<Name>MarkerSetupType3</Name>\n    <Value>Exclude</Value>'), isTrue);
      expect(xml.contains('<Name>Assessments</Name>'), isTrue);
      expect(xml.contains('<Name>ResidualSettingsCorrectForResidual</Name>\r\n    <Value>False</Value>') ||
             xml.contains('<Name>ResidualSettingsCorrectForResidual</Name>\n    <Value>False</Value>'), isTrue);
      // Serial should be formatted with 2255- prefix
      expect(xml.contains('"Serial":"2255-100868"'), isTrue);
    });
  });
}
