import 'dart:convert';

/// Enumeration of metadata fields available for selection and display.
enum MetadataField {
  gps('GPS Coordinates', 'GPS', '🛰️'),
  point('Measurement Point', 'Point', '🎯'),
  location('Site / Location', 'Site/Loc', '📍'),
  project('Project Name', 'Project', '🏷️'),
  operator('Operator', 'Operator', '👤'),
  client('Client / Sponsor', 'Client', '🏢'),
  jobId('Job Reference ID', 'Job ID', '📋'),
  weather('Weather & Environment', 'Weather', '🌤️'),
  deviceInfo('Device Model & Serial', 'Device', '📱'),
  calibration('Calibration Information', 'Calibration', '🎚️');

  final String label;
  final String shortLabel;
  final String icon;

  const MetadataField(this.label, this.shortLabel, this.icon);
}

/// Authoritative metadata model representing the HBK 2255 / 2245 9 metadata slots,
/// GPS coordinates, and application project metadata.
class AppMetadata {
  // 9 Web-XI Hardware Metadata Slots:
  // Slot 1: GPS Location
  // Slot 2: Point
  // Slot 3: Site / Location
  // Slot 4: Project
  // Slot 5: Operator
  // Slot 6: Client
  final String point;
  final String location;
  final String project;
  final String operator;
  final String client;
  final String notes;
  final String weather;
  final String jobId;
  
  // GPS Coordinates (Slot 1)
  final double? latitude;
  final double? longitude;
  final double? altitude;
  final double? accuracy;

  // Master SLM Prompt Setting (/WebXi/Applications/SLM/Setup/MetadataAll)
  final bool metadataAll;

  // Set of metadata fields selected by user for display in Dashboard, Data Table, and Exports
  final Set<MetadataField> selectedFields;

  const AppMetadata({
    this.point = 'Point',
    this.location = 'Industry Name',
    this.project = 'Industry Name / Date',
    this.operator = 'CEA',
    this.client = 'Industry',
    this.notes = 'Baseline ambient sound assessment',
    this.weather = 'Clear, 24°C, 1.2 m/s Wind',
    this.jobId = 'JOB-2026-001',
    this.latitude = 6.900295,
    this.longitude = 79.926210,
    this.altitude,
    this.accuracy,
    this.metadataAll = false,
    this.selectedFields = const {
      MetadataField.gps,
      MetadataField.point,
      MetadataField.location,
      MetadataField.project,
      MetadataField.operator,
      MetadataField.client,
    },
  });

  /// Formatted GPS string (e.g. "6.927083° N, 79.861244° E" or "--")
  String get gpsFormatted {
    if (latitude == null || longitude == null) return 'No GPS Coordinates';
    final latDir = latitude! >= 0 ? 'N' : 'S';
    final lonDir = longitude! >= 0 ? 'E' : 'W';
    final latAbs = latitude!.abs().toStringAsFixed(6);
    final lonAbs = longitude!.abs().toStringAsFixed(6);
    final altStr = altitude != null ? ' (${altitude!.toStringAsFixed(1)}m)' : '';
    return '$latAbs° $latDir, $lonAbs° $lonDir$altStr';
  }

  /// Compact single-line GPS coordinates
  String get gpsShort {
    if (latitude == null || longitude == null) return '--';
    final latDir = latitude! >= 0 ? 'N' : 'S';
    final lonDir = longitude! >= 0 ? 'E' : 'W';
    return '${latitude!.abs().toStringAsFixed(4)}° $latDir, ${longitude!.abs().toStringAsFixed(4)}° $lonDir';
  }

  /// URL to view coordinates on OpenStreetMap
  String? get openStreetMapUrl {
    if (latitude == null || longitude == null) return null;
    return 'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude#map=17/$latitude/$longitude';
  }

  /// URL to view coordinates on Google Maps
  String? get googleMapsUrl {
    if (latitude == null || longitude == null) return null;
    return 'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';
  }

  /// Converts this metadata into a Web-XI Setup JSON payload for PUT /WebXi/Applications/SLM/Setup
  Map<String, dynamic> toWebXiPayload() {
    final payload = <String, dynamic>{
      'MetadataAll': metadataAll ? 1 : 0,

      // Slot 1: GPS Location (Combined Lat & Long, Enabled by default)
      'Metadata1Metadata': 1,
      'Metadata1Name': 'GPS Location',
      'Metadata1Type': 0, // Text
      'Metadata1Text': '${(latitude ?? 6.900295).toStringAsFixed(6)}, ${(longitude ?? 79.926210).toStringAsFixed(6)}',

      // Slot 2: Point (Text)
      'Metadata2Metadata': 1,
      'Metadata2Name': 'Point',
      'Metadata2Type': 0, // Text
      'Metadata2Text': point,

      // Slot 3: Site / Location (Text)
      'Metadata3Metadata': 1,
      'Metadata3Name': 'Site/Location',
      'Metadata3Type': 0, // Text
      'Metadata3Text': location,

      // Slot 4: Project (Text)
      'Metadata4Metadata': 1,
      'Metadata4Name': 'Project',
      'Metadata4Type': 0, // Text
      'Metadata4Text': project,

      // Slot 5: Operator (Text)
      'Metadata5Metadata': 1,
      'Metadata5Name': 'Operator',
      'Metadata5Type': 0, // Text
      'Metadata5Text': operator,

      // Slot 6: Client (Text)
      'Metadata6Metadata': 1,
      'Metadata6Name': 'Client',
      'Metadata6Type': 0, // Text
      'Metadata6Text': client,

      // Slots 7 to 9: Disabled by default (only send MetadataNMetadata: 0 to prevent 403 Forbidden)
      'Metadata7Metadata': 0,
      'Metadata8Metadata': 0,
      'Metadata9Metadata': 0,
    };
    return payload;
  }

  /// Parses Web-XI setup response to populate metadata
  static AppMetadata fromWebXiSetup(
    Map<String, dynamic> setup, {
    AppMetadata? existing,
  }) {
    final base = existing ?? const AppMetadata();
    final bool metaAll = setup['MetadataAll'] == 1;

    String slotText(int slot, String defaultVal) {
      final val = setup['Metadata${slot}Text'];
      if (val is String && val.trim().isNotEmpty) return val.trim();
      return defaultVal;
    }

    double? parseCoord(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toDouble();
      if (val is String) {
        final cleaned = val.replaceAll('°', '').replaceAll('N', '').replaceAll('E', '').trim();
        return double.tryParse(cleaned);
      }
      return null;
    }

    double? lat;
    double? lon;

    // Check Slot 1 first (new GPS Slot 1), then fallback to legacy Slot 5 or Slot 9
    final slot1Text = setup['Metadata1Text'];
    if (slot1Text is String && slot1Text.contains(',')) {
      final parts = slot1Text.split(',');
      if (parts.length >= 2) {
        lat = parseCoord(parts[0]);
        lon = parseCoord(parts[1]);
      }
    }

    if (lat == null || lon == null) {
      final slot5Text = setup['Metadata5Text'] ?? setup['Metadata9Text'];
      if (slot5Text is String && slot5Text.contains(',')) {
        final parts = slot5Text.split(',');
        if (parts.length >= 2) {
          lat = parseCoord(parts[0]);
          lon = parseCoord(parts[1]);
        }
      }
    }

    lat ??= parseCoord(setup['Metadata1Text']) ?? parseCoord(setup['Metadata5Text']) ?? parseCoord(setup['Metadata8Text']) ?? base.latitude;
    lon ??= parseCoord(setup['Metadata9Text']) ?? base.longitude;

    // Detect mapping version:
    // New v3 mapping: Slot 2 is Point, Slot 3 is Site/Location, Slot 4 is Project
    // Previous v2 mapping: Slot 2 is Project, Slot 3 is Operator, Slot 4 is Location
    // Legacy v1 mapping: Slot 1 is Project
    final slot2Name = setup['Metadata2Name']?.toString().toLowerCase() ?? '';
    final String pt;
    final String loc;
    final String proj;
    final String oper;
    final String cli;

    if (slot2Name.contains('point')) {
      pt = slotText(2, base.point);
      loc = slotText(3, base.location);
      proj = slotText(4, base.project);
      oper = slotText(5, base.operator);
      cli = slotText(6, base.client);
    } else if (slot2Name.contains('project')) {
      pt = base.point;
      proj = slotText(2, base.project);
      oper = slotText(3, base.operator);
      loc = slotText(4, base.location);
      cli = slotText(5, base.client);
    } else {
      pt = base.point;
      proj = slotText(1, base.project);
      oper = slotText(2, base.operator);
      loc = slotText(3, base.location);
      cli = slotText(4, base.client);
    }

    return base.copyWith(
      metadataAll: metaAll,
      point: pt,
      location: loc,
      project: proj,
      operator: oper,
      client: cli,
      notes: slotText(7, base.notes),
      weather: slotText(8, base.weather),
      jobId: slotText(9, base.jobId),
      latitude: lat,
      longitude: lon,
    );
  }

  /// Create a copy with optional updated fields
  AppMetadata copyWith({
    String? point,
    String? location,
    String? project,
    String? operator,
    String? client,
    String? notes,
    String? weather,
    String? jobId,
    double? latitude,
    double? longitude,
    double? altitude,
    double? accuracy,
    bool? metadataAll,
    Set<MetadataField>? selectedFields,
    bool clearGps = false,
  }) {
    return AppMetadata(
      point: point ?? this.point,
      location: location ?? this.location,
      project: project ?? this.project,
      operator: operator ?? this.operator,
      client: client ?? this.client,
      notes: notes ?? this.notes,
      weather: weather ?? this.weather,
      jobId: jobId ?? this.jobId,
      latitude: clearGps ? null : (latitude ?? this.latitude),
      longitude: clearGps ? null : (longitude ?? this.longitude),
      altitude: clearGps ? null : (altitude ?? this.altitude),
      accuracy: clearGps ? null : (accuracy ?? this.accuracy),
      metadataAll: metadataAll ?? this.metadataAll,
      selectedFields: selectedFields ?? this.selectedFields,
    );
  }

  /// Serialization for SharedPreferences persistence
  Map<String, dynamic> toJson() {
    return {
      'point': point,
      'location': location,
      'project': project,
      'operator': operator,
      'client': client,
      'notes': notes,
      'weather': weather,
      'jobId': jobId,
      'latitude': latitude,
      'longitude': longitude,
      'altitude': altitude,
      'accuracy': accuracy,
      'metadataAll': metadataAll,
      'selectedFields': selectedFields.map((f) => f.name).toList(),
    };
  }

  /// Deserialization from SharedPreferences
  factory AppMetadata.fromJson(Map<String, dynamic> json) {
    Set<MetadataField> parsedFields = const {
      MetadataField.gps,
      MetadataField.point,
      MetadataField.location,
      MetadataField.project,
      MetadataField.operator,
      MetadataField.client,
    };

    if (json['selectedFields'] is List) {
      final list = json['selectedFields'] as List;
      final set = <MetadataField>{};
      for (final item in list) {
        for (final field in MetadataField.values) {
          if (field.name == item) set.add(field);
        }
      }
      if (set.isNotEmpty) parsedFields = set;
    }

    return AppMetadata(
      point: json['point'] as String? ?? 'Point',
      location: json['location'] as String? ?? 'Industry Name',
      project: json['project'] as String? ?? 'Industry Name / Date',
      operator: json['operator'] as String? ?? 'CEA',
      client: json['client'] as String? ?? 'Industry',
      notes: json['notes'] as String? ?? 'Baseline ambient sound assessment',
      weather: json['weather'] as String? ?? 'Clear, 24°C, 1.2 m/s Wind',
      jobId: json['jobId'] as String? ?? 'JOB-2026-001',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      altitude: (json['altitude'] as num?)?.toDouble(),
      accuracy: (json['accuracy'] as num?)?.toDouble(),
      metadataAll: json['metadataAll'] as bool? ?? true,
      selectedFields: parsedFields,
    );
  }

  String toJsonString() => jsonEncode(toJson());

  factory AppMetadata.fromJsonString(String source) {
    try {
      final map = jsonDecode(source) as Map<String, dynamic>;
      return AppMetadata.fromJson(map);
    } catch (_) {
      return const AppMetadata();
    }
  }
}
