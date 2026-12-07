import 'package:flutter/material.dart';

/// Supported acoustic annotation categories conforming to official ENP / Web-XI schema
enum AnnotationType {
  text,
  voice,
  photo,
  video;

  String get label {
    switch (this) {
      case AnnotationType.text:
        return 'Text Note';
      case AnnotationType.voice:
        return 'Voice Memo';
      case AnnotationType.photo:
        return 'Photo';
      case AnnotationType.video:
        return 'Video';
    }
  }

  IconData get icon {
    switch (this) {
      case AnnotationType.text:
        return Icons.edit_note;
      case AnnotationType.voice:
        return Icons.volume_up;
      case AnnotationType.photo:
        return Icons.camera_alt;
      case AnnotationType.video:
        return Icons.videocam;
    }
  }

  String get emoji {
    switch (this) {
      case AnnotationType.text:
        return '📝';
      case AnnotationType.voice:
        return '🎙️';
      case AnnotationType.photo:
        return '📷';
      case AnnotationType.video:
        return '📹';
    }
  }

  Color get color {
    switch (this) {
      case AnnotationType.text:
        return const Color(0xFF10B981); // Emerald green
      case AnnotationType.voice:
        return const Color(0xFFF59E0B); // Amber
      case AnnotationType.photo:
        return const Color(0xFF3B82F6); // Blue
      case AnnotationType.video:
        return const Color(0xFF8B5CF6); // Purple
    }
  }

  String get colorHex {
    switch (this) {
      case AnnotationType.text:
        return '#10B981';
      case AnnotationType.voice:
        return '#F59E0B';
      case AnnotationType.photo:
        return '#3B82F6';
      case AnnotationType.video:
        return '#8B5CF6';
    }
  }
}

/// Precise capture source for multimedia annotations
enum AnnotationMediaSource {
  textQuickpart,
  deviceMic,
  slmMic,
  cameraPhoto,
  screenshot,
  cameraVideo,
  screenRecording,
  fileAttachment;

  String get label {
    switch (this) {
      case AnnotationMediaSource.textQuickpart:
        return 'Quickpart Note';
      case AnnotationMediaSource.deviceMic:
        return 'Device Microphone';
      case AnnotationMediaSource.slmMic:
        return 'SLM Microphone';
      case AnnotationMediaSource.cameraPhoto:
        return 'Camera Photo';
      case AnnotationMediaSource.screenshot:
        return 'Display Screenshot';
      case AnnotationMediaSource.cameraVideo:
        return 'Camera Video';
      case AnnotationMediaSource.screenRecording:
        return 'Screen Recording';
      case AnnotationMediaSource.fileAttachment:
        return 'File Attachment';
    }
  }

  String get defaultExtension {
    switch (this) {
      case AnnotationMediaSource.textQuickpart:
        return 'txt';
      case AnnotationMediaSource.deviceMic:
      case AnnotationMediaSource.slmMic:
        return 'm4a';
      case AnnotationMediaSource.cameraPhoto:
      case AnnotationMediaSource.screenshot:
        return 'jpg';
      case AnnotationMediaSource.cameraVideo:
      case AnnotationMediaSource.screenRecording:
        return 'mp4';
      case AnnotationMediaSource.fileAttachment:
        return 'dat';
    }
  }
}

/// Helper for standard 2-digit sequential media file naming
String generateDefaultMediaFileName(int index, AnnotationMediaSource source, {String? customExt}) {
  final idxStr = index.toString().padLeft(2, '0');
  final ext = customExt ?? source.defaultExtension;
  switch (source) {
    case AnnotationMediaSource.deviceMic:
      return 'voice_mic_$idxStr.$ext';
    case AnnotationMediaSource.slmMic:
      return 'voice_slm_$idxStr.$ext';
    case AnnotationMediaSource.cameraPhoto:
      return 'photo_cam_$idxStr.$ext';
    case AnnotationMediaSource.screenshot:
      return 'photo_screen_$idxStr.$ext';
    case AnnotationMediaSource.cameraVideo:
      return 'video_cam_$idxStr.$ext';
    case AnnotationMediaSource.screenRecording:
      return 'video_screen_$idxStr.$ext';
    case AnnotationMediaSource.fileAttachment:
      return 'attach_$idxStr.$ext';
    case AnnotationMediaSource.textQuickpart:
      return 'note_$idxStr.$ext';
  }
}

/// An individual field annotation accompanying sound level measurements.
/// Compatible with B&K ArrayOfAnnotationMetadata and Enviro Noise Partner.
class AcousticAnnotation {
  final String id;
  final int index; // 1-based sequential display index (#1, #2, ...)
  final AnnotationType type;
  final String text; // Note content or title/description
  final double? elapsedSeconds; // Offset relative to active measurement start
  final DateTime deviceTimestamp; // Local host PC / device time
  final DateTime utcTimestamp; // Official UTC timestamp
  final double? latitude;
  final double? longitude;
  final double? altitude;
  final double uncertainty;
  final bool isSyncedToSlm;
  final String? slmDestination; // e.g. "UnAttached/hbkg_note_123" or "Attached/2026_11_16/..."
  final String? measurementDisplayName; // Associated measurement tag if any

  // Multimedia specific fields
  final String? mediaFilePath; // Local file path on device / PC
  final String? mediaThumbnailPath; // Optional thumbnail image path
  final AnnotationMediaSource? mediaSource; // Specific capture origin
  final String? mediaMimeType; // audio/mp4, image/jpeg, video/mp4, etc.
  final int? mediaFileSizeBytes; // Size in bytes
  final double? mediaDurationSeconds; // For voice or video
  final int? imageWidth; // Resolution width
  final int? imageHeight; // Resolution height

  const AcousticAnnotation({
    required this.id,
    required this.index,
    this.type = AnnotationType.text,
    required this.text,
    this.elapsedSeconds,
    required this.deviceTimestamp,
    required this.utcTimestamp,
    this.latitude,
    this.longitude,
    this.altitude,
    this.uncertainty = 10.0,
    this.isSyncedToSlm = false,
    this.slmDestination,
    this.measurementDisplayName,
    this.mediaFilePath,
    this.mediaThumbnailPath,
    this.mediaSource,
    this.mediaMimeType,
    this.mediaFileSizeBytes,
    this.mediaDurationSeconds,
    this.imageWidth,
    this.imageHeight,
  });

  AcousticAnnotation copyWith({
    String? id,
    int? index,
    AnnotationType? type,
    String? text,
    double? elapsedSeconds,
    DateTime? deviceTimestamp,
    DateTime? utcTimestamp,
    double? latitude,
    double? longitude,
    double? altitude,
    double? uncertainty,
    bool? isSyncedToSlm,
    String? slmDestination,
    String? measurementDisplayName,
    String? mediaFilePath,
    String? mediaThumbnailPath,
    AnnotationMediaSource? mediaSource,
    String? mediaMimeType,
    int? mediaFileSizeBytes,
    double? mediaDurationSeconds,
    int? imageWidth,
    int? imageHeight,
  }) {
    return AcousticAnnotation(
      id: id ?? this.id,
      index: index ?? this.index,
      type: type ?? this.type,
      text: text ?? this.text,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      deviceTimestamp: deviceTimestamp ?? this.deviceTimestamp,
      utcTimestamp: utcTimestamp ?? this.utcTimestamp,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      altitude: altitude ?? this.altitude,
      uncertainty: uncertainty ?? this.uncertainty,
      isSyncedToSlm: isSyncedToSlm ?? this.isSyncedToSlm,
      slmDestination: slmDestination ?? this.slmDestination,
      measurementDisplayName: measurementDisplayName ?? this.measurementDisplayName,
      mediaFilePath: mediaFilePath ?? this.mediaFilePath,
      mediaThumbnailPath: mediaThumbnailPath ?? this.mediaThumbnailPath,
      mediaSource: mediaSource ?? this.mediaSource,
      mediaMimeType: mediaMimeType ?? this.mediaMimeType,
      mediaFileSizeBytes: mediaFileSizeBytes ?? this.mediaFileSizeBytes,
      mediaDurationSeconds: mediaDurationSeconds ?? this.mediaDurationSeconds,
      imageWidth: imageWidth ?? this.imageWidth,
      imageHeight: imageHeight ?? this.imageHeight,
    );
  }

  /// Formatted elapsed time representation (e.g. "+00:00:15.2 (15.2s)")
  String get formattedOffset {
    if (elapsedSeconds == null) return '--- (Unattached)';
    final sec = elapsedSeconds!;
    final totalMs = (sec * 1000).toInt();
    final h = totalMs ~/ 3600000;
    final m = (totalMs % 3600000) ~/ 60000;
    final s = (totalMs % 60000) ~/ 1000;
    final frac = ((totalMs % 1000) ~/ 100);
    return '+${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}.$frac (${sec.toStringAsFixed(1)}s)';
  }

  /// Local ISO time string: "YYYY-MM-DD HH:MM:SS"
  String get localTimeStr {
    final y = deviceTimestamp.year.toString().padLeft(4, '0');
    final m = deviceTimestamp.month.toString().padLeft(2, '0');
    final d = deviceTimestamp.day.toString().padLeft(2, '0');
    final h = deviceTimestamp.hour.toString().padLeft(2, '0');
    final min = deviceTimestamp.minute.toString().padLeft(2, '0');
    final s = deviceTimestamp.second.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min:$s';
  }

  /// UTC ISO-8601 string: "YYYY-MM-DDTHH:MM:SSZ"
  String get utcIsoStr {
    return '${utcTimestamp.toIso8601String().split('.').first}Z';
  }

  /// Whether GPS coordinates are valid
  bool get hasCoordinates => latitude != null && longitude != null;

  /// Formatted GPS string (alias for coordinatesStr)
  String get gpsFormatted => coordinatesStr;

  /// Coordinate label if available
  String get coordinatesStr {
    if (latitude == null || longitude == null) return 'No Geotag';
    final lat = latitude!.toStringAsFixed(6);
    final lon = longitude!.toStringAsFixed(6);
    final alt = altitude != null ? ' (${altitude!.toStringAsFixed(1)}m)' : '';
    return '$lat, $lon$alt (±${uncertainty.toStringAsFixed(1)}m)';
  }

  /// Formatted file size string (e.g. "1.2 MB" or "450 KB")
  String get formattedFileSize {
    if (mediaFileSizeBytes == null) return '';
    final bytes = mediaFileSizeBytes!;
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Formatted media duration string (e.g. "00:15.4")
  String get formattedDuration {
    if (mediaDurationSeconds == null) return '';
    final totalSec = mediaDurationSeconds!;
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toStringAsFixed(1).padLeft(4, '0');
    return '$m:$s';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'index': index,
        'type': type.name,
        'text': text,
        'elapsedSeconds': elapsedSeconds,
        'deviceTimestamp': deviceTimestamp.toIso8601String(),
        'utcTimestamp': utcTimestamp.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'altitude': altitude,
        'uncertainty': uncertainty,
        'isSyncedToSlm': isSyncedToSlm,
        'slmDestination': slmDestination,
        'measurementDisplayName': measurementDisplayName,
        'mediaFilePath': mediaFilePath,
        'mediaThumbnailPath': mediaThumbnailPath,
        'mediaSource': mediaSource?.name,
        'mediaMimeType': mediaMimeType,
        'mediaFileSizeBytes': mediaFileSizeBytes,
        'mediaDurationSeconds': mediaDurationSeconds,
        'imageWidth': imageWidth,
        'imageHeight': imageHeight,
      };

  factory AcousticAnnotation.fromJson(Map<String, dynamic> json) {
    return AcousticAnnotation(
      id: json['id'] as String? ?? UniqueKey().toString(),
      index: (json['index'] as num?)?.toInt() ?? 1,
      type: AnnotationType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => AnnotationType.text,
      ),
      text: json['text'] as String? ?? '',
      elapsedSeconds: (json['elapsedSeconds'] as num?)?.toDouble(),
      deviceTimestamp: DateTime.parse(json['deviceTimestamp'] as String),
      utcTimestamp: DateTime.parse(json['utcTimestamp'] as String),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      altitude: (json['altitude'] as num?)?.toDouble(),
      uncertainty: (json['uncertainty'] as num?)?.toDouble() ?? 10.0,
      isSyncedToSlm: json['isSyncedToSlm'] as bool? ?? false,
      slmDestination: json['slmDestination'] as String?,
      measurementDisplayName: json['measurementDisplayName'] as String?,
      mediaFilePath: json['mediaFilePath'] as String?,
      mediaThumbnailPath: json['mediaThumbnailPath'] as String?,
      mediaSource: json['mediaSource'] != null
          ? AnnotationMediaSource.values.firstWhere(
              (s) => s.name == json['mediaSource'],
              orElse: () => AnnotationMediaSource.fileAttachment,
            )
          : null,
      mediaMimeType: json['mediaMimeType'] as String?,
      mediaFileSizeBytes: (json['mediaFileSizeBytes'] as num?)?.toInt(),
      mediaDurationSeconds: (json['mediaDurationSeconds'] as num?)?.toDouble(),
      imageWidth: (json['imageWidth'] as num?)?.toInt(),
      imageHeight: (json['imageHeight'] as num?)?.toInt(),
    );
  }

  /// Official XML companion file conforming to B&K ArrayOfAnnotationMetadata schema
  String toWebXiXmlDescriptor({
    required String payloadFileName,
    String? destinationOnSxu,
    DateTime? measurementStartTime,
  }) {
    final lat = latitude != null ? latitude!.toStringAsFixed(6) : '0.000000';
    final lon = longitude != null ? longitude!.toStringAsFixed(6) : '0.000000';
    // B&K / ENP expects 'Image' for photos so they appear in ENP Gallery!
    final typeName = type == AnnotationType.text
        ? 'Text'
        : (type == AnnotationType.voice
            ? 'Voice'
            : (type == AnnotationType.photo ? 'Image' : 'Video'));

    // Align CreationDate to measurement start time if known, ensuring:
    // CreationDate - measurementStartTime == elapsedSeconds down to microsecond precision!
    // Always use local/naive numerals matching the SLM measurement clock base.
    final DateTime targetTime;
    if (measurementStartTime != null && elapsedSeconds != null) {
      final localStart = measurementStartTime.isUtc ? measurementStartTime.toLocal() : measurementStartTime;
      targetTime = localStart.add(
        Duration(microseconds: (elapsedSeconds! * 1000000).round()),
      );
    } else {
      targetTime = deviceTimestamp.isUtc ? deviceTimestamp.toLocal() : deviceTimestamp;
    }

    final y = targetTime.year.toString().padLeft(4, '0');
    final mon = targetTime.month.toString().padLeft(2, '0');
    final day = targetTime.day.toString().padLeft(2, '0');
    final h = targetTime.hour.toString().padLeft(2, '0');
    final min = targetTime.minute.toString().padLeft(2, '0');
    final s = targetTime.second.toString().padLeft(2, '0');
    final us = (targetTime.microsecond % 1000000).toString().padLeft(6, '0');
    final creationDateStr = '$y-$mon-${day}T$h:$min:$s.${us}Z';

    String durationXml = '';
    if (mediaDurationSeconds != null && mediaDurationSeconds! > 0) {
      final totalSec = mediaDurationSeconds!;
      final durH = (totalSec ~/ 3600).toString().padLeft(2, '0');
      final durM = ((totalSec.toInt() % 3600) ~/ 60).toString().padLeft(2, '0');
      final durS = (totalSec.toInt() % 60).toString().padLeft(2, '0');
      final fracSec = ((totalSec - totalSec.floor()) * 10000000).toInt().toString().padLeft(7, '0');
      durationXml = '    <DurationString>$durH:$durM:$durS.$fracSec</DurationString>\r\n';
    }

    return '<?xml version="1.0" encoding="utf-8"?>\r\n'
        '<ArrayOfAnnotationMetadata xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">\r\n'
        '  <AnnotationMetadata>\r\n'
        '    <Version>0</Version>\r\n'
        '    <Latitude>$lat</Latitude>\r\n'
        '    <Longitude>$lon</Longitude>\r\n'
        '    <Uncertainty>${uncertainty.toStringAsFixed(1)}</Uncertainty>\r\n'
        '    <Type>$typeName</Type>\r\n'
        '    <File>$payloadFileName</File>\r\n'
        '    <CreationDate>$creationDateStr</CreationDate>\r\n'
        '    <ProfileTime>0001-01-01T00:00:00</ProfileTime>\r\n'
        '$durationXml'
        '    <DestinationOnSxu />\r\n'
        '  </AnnotationMetadata>\r\n'
        '</ArrayOfAnnotationMetadata>';
  }

  /// CSV line for export
  String toCsvRow() {
    final cleanText = text.replaceAll('"', '""').replaceAll('\n', ' ');
    final latStr = latitude?.toStringAsFixed(6) ?? '';
    final lonStr = longitude?.toStringAsFixed(6) ?? '';
    final altStr = altitude?.toStringAsFixed(1) ?? '';
    final offsetStr = elapsedSeconds != null ? elapsedSeconds!.toStringAsFixed(3) : '';
    final mediaPathStr = mediaFilePath ?? '';
    final mediaSrcStr = mediaSource?.name ?? '';
    return '$index,${type.name.toUpperCase()},$offsetStr,$localTimeStr,$utcIsoStr,$latStr,$lonStr,$altStr,$uncertainty,"$cleanText",$isSyncedToSlm,"$mediaPathStr","$mediaSrcStr"';
  }

  static String csvHeader() =>
      'Index,Type,Elapsed_s,Local_Time,UTC_Time,Latitude,Longitude,Altitude,Uncertainty,Content,Is_Synced_To_SLM,Media_File_Path,Media_Source';
}

/// Modern vector art icon for acoustic annotations conforming to user requirements:
/// - Text: Notepad with 'T' letter
/// - Voice: Speaker with sound wave
/// - Photo: Camera with lens and shutter
/// - Video: Video recorder with camera body and lens
class AnnotationVectorIcon extends StatelessWidget {
  final AnnotationType type;
  final double size;
  final Color? color;
  final bool isSelected;
  final bool isMoving;

  const AnnotationVectorIcon({
    super.key,
    required this.type,
    this.size = 18.0,
    this.color,
    this.isSelected = false,
    this.isMoving = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Colors.white;

    Widget iconContent;
    switch (type) {
      case AnnotationType.text:
        // Notepad with 'T' letter inside
        iconContent = Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.description, size: size, color: effectiveColor),
            Positioned(
              top: size * 0.28,
              child: Text(
                'T',
                style: TextStyle(
                  fontSize: size * 0.44,
                  fontWeight: FontWeight.w900,
                  color: type.color,
                  height: 1.0,
                ),
              ),
            ),
          ],
        );
        break;
      case AnnotationType.voice:
        // Speaker icon
        iconContent = Icon(Icons.volume_up_rounded, size: size, color: effectiveColor);
        break;
      case AnnotationType.photo:
        // Camera icon
        iconContent = Icon(Icons.photo_camera_rounded, size: size, color: effectiveColor);
        break;
      case AnnotationType.video:
        // Video recorder icon
        iconContent = Icon(Icons.videocam_rounded, size: size, color: effectiveColor);
        break;
    }

    if (!isMoving) return iconContent;

    return Transform.scale(
      scale: 1.25,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: type.color.withValues(alpha: 0.8),
              blurRadius: 8,
              spreadRadius: 2,
            ),
          ],
        ),
        child: iconContent,
      ),
    );
  }
}
