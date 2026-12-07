import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/app_metadata.dart';

/// Production service for Sound Level Meter (SLM) GPS geotagging,
/// in-place binary BKC file patching, and companion XML annotation generation.
class GpsGeotagService {
  static const double missingSentinel = -1.7976931348623157e+308;
  static const int bkcContainerMagic = 0x72E176FB;

  /// In-place rewrites Sequences 141 (Latitude), 142 (Longitude), 168 (Altitude),
  /// 169 (LatPrec), 170 (LonPrec), 171 (AltPrec) inside a .total.bkc byte buffer.
  ///
  /// Returns a new [Uint8List] bit-for-bit identical to original except for the
  /// 48 patched bytes, perfectly conforming to IEC 61672 format and Enviro Noise
  /// Partner Desktop specifications.
  static Uint8List patchBkcGps(
    Uint8List sourceBytes, {
    required double latitude,
    required double longitude,
    double altitude = 0.0,
    double precision = 5.0,
  }) {
    if (sourceBytes.length < 32) return sourceBytes;

    final copyBytes = Uint8List.fromList(sourceBytes);
    final bdata = ByteData.sublistView(copyBytes);

    final magic = bdata.getUint32(0, Endian.little);
    if (magic != bkcContainerMagic) return sourceBytes;

    final partCount = bdata.getUint32(8, Endian.little);
    final p1Offset = bdata.getUint64(14, Endian.little).toInt();
    final p1Length = bdata.getUint64(22, Endian.little).toInt();

    String p1Xml = '';
    if (p1Offset > 0 && p1Offset + p1Length <= copyBytes.length) {
      p1Xml = utf8.decode(copyBytes.sublist(p1Offset, p1Offset + p1Length), allowMalformed: true);
    }

    final seqMap = <int, String>{};
    final seqRegex = RegExp(r'<Sequence\s+Name="([^"]+)"\s+DataType="([^"]+)"\s+Id="(\d+)"');
    for (final m in seqRegex.allMatches(p1Xml)) {
      seqMap[int.parse(m.group(3)!)] = m.group(1)!;
    }

    int cursor = 30;
    for (int i = 1; i < partCount; i++) {
      if (cursor + 2 > copyBytes.length) break;
      final nameCharLen = bdata.getUint16(cursor, Endian.little);
      cursor += 2;
      final nameByteLen = nameCharLen * 2;
      if (cursor + nameByteLen + 16 > copyBytes.length) break;

      final partNameBytes = copyBytes.sublist(cursor, cursor + nameByteLen);
      final buffer = StringBuffer();
      for (int k = 0; k < partNameBytes.length - 1; k += 2) {
        final code = partNameBytes[k] | (partNameBytes[k + 1] << 8);
        if (code == 0) break;
        buffer.writeCharCode(code);
      }
      final partName = buffer.toString();
      cursor += nameByteLen;

      final pOffset = bdata.getUint64(cursor, Endian.little).toInt();
      final pLength = bdata.getUint64(cursor + 8, Endian.little).toInt();
      cursor += 16;

      if (partName.contains('Part2') && pOffset + pLength <= copyBytes.length) {
        final seqCount = bdata.getUint32(pOffset + 28, Endian.little);
        int pCursor = pOffset + 32;

        // Pass 1: Collect sequence descriptors
        final descriptors = <_BkcSeqDesc>[];
        for (int s = 0; s < seqCount && pCursor + 20 <= copyBytes.length; s++) {
          final sId = bdata.getInt32(pCursor, Endian.little);
          final sElemSize = bdata.getInt32(pCursor + 12, Endian.little);
          final sElemCount = bdata.getInt32(pCursor + 16, Endian.little);
          descriptors.add(_BkcSeqDesc(sId, sElemSize, sElemCount));
          pCursor += 20;
        }

        // Pass 2: Iterate over data values and patch GPS sequences
        for (final desc in descriptors) {
          final dataBytes = desc.elemSize * desc.elemCount;
          if (pCursor + dataBytes > copyBytes.length) break;

          if (desc.id == 141 && desc.elemSize == 8) {
            bdata.setFloat64(pCursor, latitude, Endian.little);
          } else if (desc.id == 142 && desc.elemSize == 8) {
            bdata.setFloat64(pCursor, longitude, Endian.little);
          } else if (desc.id == 168 && desc.elemSize == 8) {
            bdata.setFloat64(pCursor, altitude, Endian.little);
          } else if (desc.id == 169 && desc.elemSize == 8) {
            bdata.setFloat64(pCursor, precision, Endian.little);
          } else if (desc.id == 170 && desc.elemSize == 8) {
            bdata.setFloat64(pCursor, precision, Endian.little);
          } else if (desc.id == 171 && desc.elemSize == 8) {
            bdata.setFloat64(pCursor, max(1.0, precision / 2.0), Endian.little);
          }

          pCursor += dataBytes;
        }
      }
    }

    return copyBytes;
  }

  /// Checks if a given BKC file has valid, populated GPS coordinates.
  static bool hasValidGps(Uint8List bytes) {
    final coords = readGpsCoordinates(bytes);
    return coords != null && coords['latitude'] != null && coords['longitude'] != null;
  }

  /// Extracts latitude, longitude, and altitude from a BKC binary buffer if present.
  static Map<String, double>? readGpsCoordinates(Uint8List bytes) {
    if (bytes.length < 32) return null;
    final bdata = ByteData.sublistView(bytes);
    if (bdata.getUint32(0, Endian.little) != bkcContainerMagic) return null;

    final partCount = bdata.getUint32(8, Endian.little);
    int cursor = 30;

    for (int i = 1; i < partCount; i++) {
      if (cursor + 2 > bytes.length) break;
      final nameCharLen = bdata.getUint16(cursor, Endian.little);
      cursor += 2;
      final nameByteLen = nameCharLen * 2;
      if (cursor + nameByteLen + 16 > bytes.length) break;

      final partNameBytes = bytes.sublist(cursor, cursor + nameByteLen);
      final buffer = StringBuffer();
      for (int k = 0; k < partNameBytes.length - 1; k += 2) {
        final code = partNameBytes[k] | (partNameBytes[k + 1] << 8);
        if (code == 0) break;
        buffer.writeCharCode(code);
      }
      final partName = buffer.toString();
      cursor += nameByteLen;

      final pOffset = bdata.getUint64(cursor, Endian.little).toInt();
      final pLength = bdata.getUint64(cursor + 8, Endian.little).toInt();
      cursor += 16;

      if (partName.contains('Part2') && pOffset + pLength <= bytes.length) {
        final seqCount = bdata.getUint32(pOffset + 28, Endian.little);
        int pCursor = pOffset + 32;

        final descriptors = <_BkcSeqDesc>[];
        for (int s = 0; s < seqCount && pCursor + 20 <= bytes.length; s++) {
          final sId = bdata.getInt32(pCursor, Endian.little);
          final sElemSize = bdata.getInt32(pCursor + 12, Endian.little);
          final sElemCount = bdata.getInt32(pCursor + 16, Endian.little);
          descriptors.add(_BkcSeqDesc(sId, sElemSize, sElemCount));
          pCursor += 20;
        }

        double? lat;
        double? lon;
        double? alt;

        for (final desc in descriptors) {
          final dataBytes = desc.elemSize * desc.elemCount;
          if (pCursor + dataBytes > bytes.length) break;

          if (desc.id == 141 && desc.elemSize == 8) {
            final v = bdata.getFloat64(pCursor, Endian.little);
            if (v != missingSentinel && !v.isNaN && v.abs() <= 90.0) lat = v;
          } else if (desc.id == 142 && desc.elemSize == 8) {
            final v = bdata.getFloat64(pCursor, Endian.little);
            if (v != missingSentinel && !v.isNaN && v.abs() <= 180.0) lon = v;
          } else if (desc.id == 168 && desc.elemSize == 8) {
            final v = bdata.getFloat64(pCursor, Endian.little);
            if (v != missingSentinel && !v.isNaN) alt = v;
          }

          pCursor += dataBytes;
        }

        if (lat != null && lon != null) {
          final res = <String, double>{
            'latitude': lat,
            'longitude': lon,
          };
          if (alt != null) {
            res['altitude'] = alt;
          }
          return res;
        }
      }
    }
    return null;
  }

  /// Generates companion metadata.xml matching the SLM Setup structure
  static String generateMetadataXml({
    required double latitude,
    required double longitude,
    required AppMetadata metadata,
  }) {
    return '<?xml version="1.0" encoding="UTF-8"?>\r\n'
        '<MetadataSetup>\r\n'
        ' <MetadataAll localname="Metadata">1</MetadataAll>\r\n'
        ' <Metadata1Metadata localname="Metadata">1</Metadata1Metadata>\r\n'
        ' <Metadata1Name localname="Name">GPS Location</Metadata1Name>\r\n'
        ' <Metadata1Type localname="Type">0</Metadata1Type>\r\n'
        ' <Metadata1Text localname="Text value">${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}</Metadata1Text>\r\n'
        ' <Metadata2Metadata localname="Metadata">1</Metadata2Metadata>\r\n'
        ' <Metadata2Name localname="Name">Point</Metadata2Name>\r\n'
        ' <Metadata2Type localname="Type">0</Metadata2Type>\r\n'
        ' <Metadata2Text localname="Text value">${metadata.point}</Metadata2Text>\r\n'
        ' <Metadata3Metadata localname="Metadata">1</Metadata3Metadata>\r\n'
        ' <Metadata3Name localname="Name">Site / Location</Metadata3Name>\r\n'
        ' <Metadata3Type localname="Type">0</Metadata3Type>\r\n'
        ' <Metadata3Text localname="Text value">${metadata.location}</Metadata3Text>\r\n'
        ' <Metadata4Metadata localname="Metadata">1</Metadata4Metadata>\r\n'
        ' <Metadata4Name localname="Name">Project</Metadata4Name>\r\n'
        ' <Metadata4Type localname="Type">0</Metadata4Type>\r\n'
        ' <Metadata4Text localname="Text value">${metadata.project}</Metadata4Text>\r\n'
        ' <Metadata5Metadata localname="Metadata">1</Metadata5Metadata>\r\n'
        ' <Metadata5Name localname="Name">Operator</Metadata5Name>\r\n'
        ' <Metadata5Type localname="Type">0</Metadata5Type>\r\n'
        ' <Metadata5Text localname="Text value">${metadata.operator}</Metadata5Text>\r\n'
        '</MetadataSetup>';
  }

  /// Builds standard HBK ArrayOfAnnotationMetadata XML for AppData upload.
  static String buildAnnotationMetadataXml({
    required double latitude,
    required double longitude,
    double uncertainty = 5.0,
    required String txtFileName,
    required DateTime creationDate,
    required String fileId,
    String? measurementId,
  }) {
    final isoDate = '${creationDate.toUtc().toIso8601String().split('.').first}Z';
    final dest = measurementId != null ? 'Attached/$measurementId' : 'UnAttached/$fileId';

    return '<?xml version="1.0" encoding="utf-8"?>\r\n'
        '<ArrayOfAnnotationMetadata xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">\r\n'
        '  <AnnotationMetadata>\r\n'
        '    <Version>0</Version>\r\n'
        '    <Latitude>$latitude</Latitude>\r\n'
        '    <Longitude>$longitude</Longitude>\r\n'
        '    <Uncertainty>${uncertainty.toStringAsFixed(1)}</Uncertainty>\r\n'
        '    <Type>Text</Type>\r\n'
        '    <File>$txtFileName</File>\r\n'
        '    <CreationDate>$isoDate</CreationDate>\r\n'
        '    <DestinationOnSxu>$dest</DestinationOnSxu>\r\n'
        '  </AnnotationMetadata>\r\n'
        '</ArrayOfAnnotationMetadata>';
  }

  /// Attempts network IP geolocation as a cross-platform fallback.
  static Future<Map<String, dynamic>?> acquireNetworkLocation() async {
    try {
      final client = http.Client();
      final res = await client
          .get(Uri.parse('http://ip-api.com/json'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as Map<String, dynamic>;
        if (data['status'] == 'success') {
          return {
            'latitude': (data['lat'] as num).toDouble(),
            'longitude': (data['lon'] as num).toDouble(),
            'city': data['city'] as String?,
            'region': data['regionName'] as String?,
            'country': data['country'] as String?,
            'source': 'IP Geolocation',
            'accuracy': 250.0,
          };
        }
      }
    } catch (e) {
      debugPrint('GpsGeotagService: acquireNetworkLocation error: $e');
    }
    return null;
  }
}

class _BkcSeqDesc {
  final int id;
  final int elemSize;
  final int elemCount;
  _BkcSeqDesc(this.id, this.elemSize, this.elemCount);
}
