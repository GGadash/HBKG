import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import '../models/app_metadata.dart';
import 'gps_geotag_service.dart';
import 'marker_bkc_service.dart';

/// Measurement entry descriptor for Enviro Noise Partner and Noise Partner projects
class EnpMeasurementEntry {
  final int index;
  final String name;
  final String guid;
  final DateTime startTime;
  final String serialNumber;
  final Uint8List bkcBytes;
  final Uint8List? metadataXml;
  final Uint8List? setupXml;
  final Uint8List? systemXml;
  final Uint8List? markersBkc;
  final Uint8List? loggingBkc;
  final Uint8List? mp3Bkc;
  final Uint8List? statLoggingBkc;
  final Map<String, Uint8List>? attachedAnnotations;
  final int soundFreqWeight;

  const EnpMeasurementEntry({
    required this.index,
    required this.name,
    required this.guid,
    required this.startTime,
    required this.serialNumber,
    required this.bkcBytes,
    this.metadataXml,
    this.setupXml,
    this.systemXml,
    this.markersBkc,
    this.loggingBkc,
    this.mp3Bkc,
    this.statLoggingBkc,
    this.attachedAnnotations,
    this.soundFreqWeight = 2, // 2 = Z-weighted 1/3-octave spectrum
  });

  String get formattedSerial {
    if (serialNumber.startsWith('2255-') || serialNumber.startsWith('2245-')) {
      return serialNumber;
    }
    return '2255-$serialNumber';
  }

  Map<String, dynamic> toJson() => {
        'Measurement': index,
        'Start': startTime.toIso8601String().split('.').first,
        'Serial': formattedSerial,
        'Name': name,
        'Guid': guid,
        'SoundFreqWeight': soundFreqWeight,
      };
}

/// Service for generating official Enviro Noise Partner (.enp) and
/// Noise Partner (.np) project containers (Schema Version 21 7-Zip archives),
/// as well as NAS-ready multi-file companion bundles.
class EnpProjectExportService {
  /// Standard 32-byte empty 7-Zip archive header
  static const List<int> empty7zArchiveBytes = [
    0x37, 0x7A, 0xBC, 0xAF, 0x27, 0x1C, 0x00, 0x04,
    0x8D, 0x9B, 0xD5, 0x0F, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
  ];

  /// Standard valid empty markers BKC container (conforming to official B&K 100-byte specification)
  static Uint8List get defaultMarkersBkc {
    return MarkerBkcService.generateMarkersBkc(
      markers: const [],
      measurementDuration: const Duration(seconds: 30),
    );
  }

  /// Formats DateTime into strict .NET round-trip DateTime format (yyyy-MM-ddTHH:mm:ss.fffffffzzz)
  static String formatNetDateTime(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    final us = dt.microsecond.toString().padLeft(6, '0');
    final offset = dt.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final offsetH = offset.inHours.abs().toString().padLeft(2, '0');
    final offsetM = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
    return '$y-$m-${d}T$h:$min:$s.${us}0$sign$offsetH:$offsetM';
  }

  /// Generates the official project.dat XML conforming to schema version 21
  static String generateProjectDatXml({
    required String projectName,
    required String projectId,
    required List<EnpMeasurementEntry> measurements,
    DateTime? creationTime,
  }) {
    final now = creationTime ?? DateTime.now();
    final measJsonList = measurements.map((m) => m.toJson()).toList();
    final measJsonString = jsonEncode(measJsonList);

    return '''<?xml version="1.0" encoding="utf-8"?>
<ArrayOfSettingsParameter xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
  <SettingsParameter>
    <Name>Name</Name>
    <Value>$projectName</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>Id</Name>
    <Value>$projectId</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>Version</Name>
    <Value>21</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>CreationTime</Name>
    <Value>${formatNetDateTime(now)}</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>HiddenTableParameters</Name>
    <Value>[]</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>HiddenMapAnnotations</Name>
    <Value>[]</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>ShowMarkerEvolutions</Name>
    <Value>True</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>ShowTotalMinusExcludeEvolutions</Name>
    <Value>False</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>ShowCompressedArea</Name>
    <Value>False</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>IsMultiInstrumentProject</Name>
    <Value>False</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>ResidualSettingsCorrectForResidual</Name>
    <Value>False</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupName0</Name>
    <Value>Marker 1</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupType0</Name>
    <Value>None</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupColor0</Name>
    <Value>218, 165, 32, 255</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupPreTrigger0</Name>
    <Value>0</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupName1</Name>
    <Value>Marker 2</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupType1</Name>
    <Value>None</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupColor1</Name>
    <Value>35, 155, 219, 255</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupPreTrigger1</Name>
    <Value>0</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupName2</Name>
    <Value>Marker 3</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupType2</Name>
    <Value>None</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupColor2</Name>
    <Value>146, 185, 56, 255</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupPreTrigger2</Name>
    <Value>0</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupName3</Name>
    <Value>Exclude</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupType3</Name>
    <Value>Exclude</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupColor3</Name>
    <Value>196, 45, 31, 255</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>MarkerSetupPreTrigger3</Name>
    <Value>0</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>Measurements</Name>
    <Value />
  </SettingsParameter>
  <SettingsParameter>
    <Name>MeasurementNames</Name>
    <Value>$measJsonString</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>IOSMeasurementNames</Name>
    <Value>{"":[]}</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>Assessments</Name>
    <Value>[]</Value>
  </SettingsParameter>
  <SettingsParameter>
    <Name>Calculations</Name>
    <Value>[]</Value>
  </SettingsParameter>
</ArrayOfSettingsParameter>''';
  }

  /// Generates companion README_HBKG_INFO.txt conforming to project export specifications
  static String generateReadmeInfoText({
    required String projectName,
    required String projectId,
    required List<EnpMeasurementEntry> measurements,
    DateTime? creationTime,
  }) {
    final now = creationTime ?? DateTime.now();
    final buffer = StringBuffer();
    buffer.writeln('================================================================================');
    buffer.writeln('HBKG ACOUSTIC STUDIO - ENP PROJECT EXPORT INFORMATION');
    buffer.writeln('(Exported via HBKG Studio - Custom Acoustical Analysis & Instrument Application)');
    buffer.writeln('================================================================================');
    buffer.writeln('Project Name      : $projectName');
    buffer.writeln('Project ID (GUID) : $projectId');
    buffer.writeln('Export Timestamp  : ${now.toIso8601String()}');
    buffer.writeln('Target Format     : Brüel & Kjær Enviro Noise Partner / Noise Partner (.enp/.np)');
    buffer.writeln('Schema Version    : 21');
    buffer.writeln('Total Measurements: ${measurements.length}');
    buffer.writeln();
    buffer.writeln('MEASUREMENT INDEX:');
    for (final m in measurements) {
      final tsStr = _formatTimestamp(m.startTime);
      buffer.writeln('- Measurement #${m.index.toString().padLeft(2, '0')}: ${m.name} | GUID: ${m.guid}');
      buffer.writeln('  Instrument Serial: ${m.formattedSerial} | Start Time: ${m.startTime.toIso8601String()}');
      buffer.writeln('  Source BKC File  : $tsStr.total.bkc');
    }
    buffer.writeln();
    buffer.writeln('METADATA & HARDWARE INFORMATION:');
    buffer.writeln('- Instrument Architecture: HBK 2255 / B&K 2245 Sound Level Meter');
    buffer.writeln('- Frequency Analysis     : 1/3-Octave Z-Weighted Bands (IEC 61672 / IEC 61260)');
    buffer.writeln('- Time & Weighting Marks : Event Markers preserved conforming to B&K BKC specifications');
    buffer.writeln('================================================================================');
    return buffer.toString();
  }

  /// Locates 7z executable on the current host system
  static String? find7zExecutable() {
    if (Platform.isWindows) {
      final candidates = [
        r'C:\Program Files\7-Zip\7z.exe',
        r'C:\Program Files (x86)\7-Zip\7z.exe',
        '7z.exe',
        '7z',
      ];
      for (final c in candidates) {
        if (File(c).existsSync()) return c;
      }
      try {
        final res = Process.runSync('where.exe', ['7z']);
        if (res.exitCode == 0 && res.stdout.toString().trim().isNotEmpty) {
          return res.stdout.toString().trim().split('\r\n').first;
        }
      } catch (_) {}
    } else {
      try {
        final res = Process.runSync('which', ['7z']);
        if (res.exitCode == 0 && res.stdout.toString().trim().isNotEmpty) {
          return res.stdout.toString().trim();
        }
      } catch (_) {}
    }
    return null;
  }

  /// Packages a staging directory into an official .enp or .np 7-Zip container
  static Future<bool> createEnpArchive({
    required Directory stagingDir,
    required File outputFile,
  }) async {
    final sevenZip = find7zExecutable();
    if (sevenZip != null) {
      try {
        if (outputFile.existsSync()) outputFile.deleteSync();
        final result = await Process.run(
          sevenZip,
          ['a', '-t7z', '-mx0', outputFile.absolute.path, '*'],
          workingDirectory: stagingDir.absolute.path,
        );
        return result.exitCode == 0 && outputFile.existsSync();
      } catch (e) {
        debugPrint('7z execution failed: $e');
      }
    }

    // Fallback: Write standard Zip container with .enp extension
    try {
      final archive = Archive();
      for (final entity in stagingDir.listSync(recursive: true)) {
        if (entity is File) {
          final relPath = p.relative(entity.path, from: stagingDir.path).replaceAll('\\', '/');
          final bytes = entity.readAsBytesSync();
          archive.addFile(ArchiveFile(relPath, bytes.length, bytes));
        }
      }
      final zipEncoder = ZipEncoder();
      final zipBytes = zipEncoder.encode(archive);
      if (zipBytes != null) {
        outputFile.writeAsBytesSync(zipBytes);
        return true;
      }
    } catch (e) {
      debugPrint('Zip fallback failed: $e');
    }
    return false;
  }

  /// Exports an active session or downloaded BKC file as a self-contained
  /// Enviro Noise Partner (.enp) or Noise Partner (.np) project container.
  static Future<File?> exportProjectContainer({
    required String projectName,
    required List<EnpMeasurementEntry> measurements,
    required Directory outputDirectory,
    bool isNoisePartner = false, // false = .enp, true = .np
  }) async {
    final extension = isNoisePartner ? '.np' : '.enp';
    final sanitizedProjectName = projectName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final outputFile = File(p.join(outputDirectory.path, '$sanitizedProjectName$extension'));

    final tempDir = await Directory.systemTemp.createTemp('hbkg_enp_staging_');
    try {
      // 1. Root project.dat
      final projectId = _generateGuid();
      final projectDatXml = generateProjectDatXml(
        projectName: projectName,
        projectId: projectId,
        measurements: measurements,
      );
      File(p.join(tempDir.path, 'project.dat')).writeAsStringSync(projectDatXml, encoding: utf8);

      // 2. Root CompressedRecordings.7z
      File(p.join(tempDir.path, 'CompressedRecordings.7z')).writeAsBytesSync(empty7zArchiveBytes);

      // 2b. Root README_HBKG_INFO.txt
      final readmeText = generateReadmeInfoText(
        projectName: projectName,
        projectId: projectId,
        measurements: measurements,
      );
      File(p.join(tempDir.path, 'README_HBKG_INFO.txt')).writeAsStringSync(readmeText, encoding: utf8);

      // 3. Measurements folder structure: Meas\<Guid>\MeasurementFiles\...
      for (final m in measurements) {
        final measFolder = Directory(p.join(tempDir.path, 'Meas', m.guid));
        final filesFolder = Directory(p.join(measFolder.path, 'MeasurementFiles'));
        filesFolder.createSync(recursive: true);

        // Save markers.bkc (ensure valid B&K structure if empty)
        final markers = (m.markersBkc != null && m.markersBkc!.isNotEmpty)
            ? m.markersBkc!
            : MarkerBkcService.generateMarkersBkc(
                markers: const [],
                measurementStartTime: m.startTime,
              );
        File(p.join(measFolder.path, 'markers.bkc')).writeAsBytesSync(markers);

        // Save .total.bkc
        final timestampStr = _formatTimestamp(m.startTime);
        File(p.join(filesFolder.path, '$timestampStr.total.bkc')).writeAsBytesSync(m.bkcBytes);

        // Save optional stream files if available
        if (m.loggingBkc != null && m.loggingBkc!.isNotEmpty) {
          File(p.join(filesFolder.path, '$timestampStr.logging.bkc')).writeAsBytesSync(m.loggingBkc!);
        }
        if (m.mp3Bkc != null && m.mp3Bkc!.isNotEmpty) {
          File(p.join(filesFolder.path, '$timestampStr.mp3.bkc')).writeAsBytesSync(m.mp3Bkc!);
        }
        if (m.statLoggingBkc != null && m.statLoggingBkc!.isNotEmpty) {
          File(p.join(filesFolder.path, '$timestampStr.statloggingbb.bkc')).writeAsBytesSync(m.statLoggingBkc!);
        }

        // Save attached media annotations if present
        if (m.attachedAnnotations != null && m.attachedAnnotations!.isNotEmpty) {
          final annotsFolder = Directory(p.join(measFolder.path, 'Annots'))..createSync(recursive: true);
          for (final entry in m.attachedAnnotations!.entries) {
            File(p.join(annotsFolder.path, entry.key)).writeAsBytesSync(entry.value);
          }
        }

        // Save metadata.xml
        final metaXml = m.metadataXml ??
            utf8.encode(GpsGeotagService.generateMetadataXml(
              latitude: 6.927079,
              longitude: 79.861244,
              metadata: const AppMetadata(),
            ));
        File(p.join(filesFolder.path, 'metadata.xml')).writeAsBytesSync(metaXml);

        // Save setup.xml (ensure valid complete setup XML with logging intervals)
        final setupXml = m.setupXml ?? _buildFallbackSetupXml();
        File(p.join(filesFolder.path, 'setup.xml')).writeAsBytesSync(setupXml);

        // Save system.xml
        final systemXml = m.systemXml ?? _buildFallbackSystemXml(m.formattedSerial);
        File(p.join(filesFolder.path, 'system.xml')).writeAsBytesSync(systemXml);
      }

      // 4. Compress staging directory into .enp / .np
      final ok = await createEnpArchive(stagingDir: tempDir, outputFile: outputFile);
      if (ok) return outputFile;
    } finally {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
    return null;
  }

  /// Bundles a single .total.bkc file along with its matching metadata.xml,
  /// setup.xml, system.xml, and markers.bkc into a self-contained folder or ZIP
  /// ready for direct NAS ingest by Enviro Noise Partner or Noise Partner Desktop.
  static Future<File?> bundleBkcWithCompanions({
    required String baseName,
    required Uint8List bkcBytes,
    required Directory destinationDir,
    bool overwriteSlmGps = false,
    double? hostLatitude,
    double? hostLongitude,
    double? hostAltitude,
    AppMetadata? metadata,
    String serialNumber = '2255-100868',
    Uint8List? markersBkc,
    Uint8List? setupXml,
    Uint8List? systemXml,
    Map<String, Uint8List>? attachedAnnotations,
  }) async {
    Uint8List processedBkc = bkcBytes;
    String finalBkcFileName;

    if (overwriteSlmGps && hostLatitude != null && hostLongitude != null) {
      finalBkcFileName = '$baseName-GPS-HBKG.total.bkc';
      processedBkc = GpsGeotagService.patchBkcGps(
        bkcBytes,
        latitude: hostLatitude,
        longitude: hostLongitude,
        altitude: hostAltitude ?? 0.0,
      );
    } else {
      finalBkcFileName = '$baseName-HBKG.total.bkc';
    }

    final effectiveSerial = serialNumber.startsWith('2255-') || serialNumber.startsWith('2245-')
        ? serialNumber
        : '2255-$serialNumber';

    final effectiveMetaXml = utf8.encode(GpsGeotagService.generateMetadataXml(
      latitude: hostLatitude ?? 6.927079,
      longitude: hostLongitude ?? 79.861244,
      metadata: metadata ?? const AppMetadata(),
    ));

    final effectiveSetupXml = setupXml ?? _buildFallbackSetupXml();
    final effectiveSystemXml = systemXml ?? _buildFallbackSystemXml(effectiveSerial);
    final effectiveMarkersBkc = (markersBkc != null && markersBkc.isNotEmpty)
        ? markersBkc
        : defaultMarkersBkc;

    // Write individual companion files directly to destination directory
    File(p.join(destinationDir.path, finalBkcFileName)).writeAsBytesSync(processedBkc);
    File(p.join(destinationDir.path, 'metadata.xml')).writeAsBytesSync(effectiveMetaXml);
    File(p.join(destinationDir.path, 'setup.xml')).writeAsBytesSync(effectiveSetupXml);
    File(p.join(destinationDir.path, 'system.xml')).writeAsBytesSync(effectiveSystemXml);
    File(p.join(destinationDir.path, 'markers.bkc')).writeAsBytesSync(effectiveMarkersBkc);

    final zipFile = File(p.join(destinationDir.path, '$baseName-NAS-Package.zip'));
    final archive = Archive();
    archive.addFile(ArchiveFile(finalBkcFileName, processedBkc.length, processedBkc));
    archive.addFile(ArchiveFile('metadata.xml', effectiveMetaXml.length, effectiveMetaXml));
    archive.addFile(ArchiveFile('setup.xml', effectiveSetupXml.length, effectiveSetupXml));
    archive.addFile(ArchiveFile('system.xml', effectiveSystemXml.length, effectiveSystemXml));
    archive.addFile(ArchiveFile('markers.bkc', effectiveMarkersBkc.length, effectiveMarkersBkc));

    if (attachedAnnotations != null && attachedAnnotations.isNotEmpty) {
      for (final entry in attachedAnnotations.entries) {
        archive.addFile(ArchiveFile('Annots/${entry.key}', entry.value.length, entry.value));
      }
    }

    final zipEncoder = ZipEncoder();
    final encoded = zipEncoder.encode(archive);
    if (encoded != null) {
      zipFile.writeAsBytesSync(encoded);
      return zipFile;
    }
    return null;
  }

  static Uint8List _buildFallbackSetupXml() {
    final xml = '''<?xml version="1.0" encoding="utf-8"?>
<Setup Version="1">
  <Profile>Total</Profile>
  <Broadband>
    <BBFastLoggingInterval>125</BBFastLoggingInterval>
    <LoggingInterval>1000</LoggingInterval>
  </Broadband>
  <Spectrum>
    <CPBFastLoggingInterval>125</CPBFastLoggingInterval>
    <LoggingInterval>1000</LoggingInterval>
  </Spectrum>
</Setup>''';
    return utf8.encode(xml);
  }

  static Uint8List _buildFallbackSystemXml(String serial) {
    final xml = '''<?xml version="1.0" encoding="utf-8"?>
<System Version="1">
  <Instrument>$serial</Instrument>
  <Model>HBK 2255</Model>
</System>''';
    return utf8.encode(xml);
  }

  static String _formatTimestamp(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '${y}_${m}_${d}_${hh}_${mm}_$ss';
  }

  static String _generateGuid() {
    final rand = DateTime.now().microsecondsSinceEpoch;
    final hex = rand.toRadixString(16).padLeft(12, '0');
    final last12 = hex.length > 12 ? hex.substring(hex.length - 12) : hex;
    return '00000000-0000-4000-8000-$last12';
  }
}
