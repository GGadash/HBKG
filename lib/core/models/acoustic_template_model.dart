import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Configuration for an individual metadata slot
class SlotConfig {
  final int slot;
  final bool enabled;
  final String name;
  final int type; // 0 = Text, 1 = Picklist, 2 = Number
  final String text;
  final double value;
  final List<String> picklist;
  final int selectedIndex;

  const SlotConfig({
    required this.slot,
    this.enabled = true,
    required this.name,
    this.type = 0,
    this.text = '',
    this.value = 0.0,
    this.picklist = const [],
    this.selectedIndex = 0,
  });

  Map<String, dynamic> toJson() => {
    'slot': slot,
    'enabled': enabled,
    'name': name,
    'type': type,
    'text': text,
    'value': value,
    'picklist': picklist,
    'selectedIndex': selectedIndex,
  };

  factory SlotConfig.fromJson(Map<String, dynamic> json) => SlotConfig(
    slot: json['slot'] as int? ?? 1,
    enabled: json['enabled'] as bool? ?? true,
    name: json['name'] as String? ?? 'Field',
    type: json['type'] as int? ?? 0,
    text: json['text'] as String? ?? '',
    value: (json['value'] as num?)?.toDouble() ?? 0.0,
    picklist: (json['picklist'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    selectedIndex: json['selectedIndex'] as int? ?? 0,
  );

  SlotConfig copyWith({
    int? slot,
    bool? enabled,
    String? name,
    int? type,
    String? text,
    double? value,
    List<String>? picklist,
    int? selectedIndex,
  }) => SlotConfig(
    slot: slot ?? this.slot,
    enabled: enabled ?? this.enabled,
    name: name ?? this.name,
    type: type ?? this.type,
    text: text ?? this.text,
    value: value ?? this.value,
    picklist: picklist ?? this.picklist,
    selectedIndex: selectedIndex ?? this.selectedIndex,
  );
}

/// Predefined or user-customized multi-slot acoustic metadata template
class AcousticTemplate {
  final String id;
  final String title;
  final String description;
  final String icon;
  final bool isCustom;
  final List<SlotConfig> slots;

  const AcousticTemplate({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    this.isCustom = false,
    required this.slots,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'icon': icon,
    'isCustom': isCustom,
    'slots': slots.map((s) => s.toJson()).toList(),
  };

  factory AcousticTemplate.fromJson(Map<String, dynamic> json) => AcousticTemplate(
    id: json['id'] as String? ?? 'custom_${DateTime.now().millisecondsSinceEpoch}',
    title: json['title'] as String? ?? 'Custom Template',
    description: json['description'] as String? ?? '',
    icon: json['icon'] as String? ?? '📋',
    isCustom: json['isCustom'] as bool? ?? true,
    slots: (json['slots'] as List?)
            ?.map((s) => SlotConfig.fromJson(s as Map<String, dynamic>))
            .toList() ??
        const [],
  );

  AcousticTemplate copyWith({
    String? id,
    String? title,
    String? description,
    String? icon,
    bool? isCustom,
    List<SlotConfig>? slots,
  }) => AcousticTemplate(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    icon: icon ?? this.icon,
    isCustom: isCustom ?? this.isCustom,
    slots: slots ?? this.slots,
  );
}

/// Single-field quick import template for individual metadata slot buttons
class SingleFieldTemplate {
  final String label;
  final String name;
  final int type;
  final String text;
  final double value;
  final List<String> picklist;
  final String icon;

  const SingleFieldTemplate({
    required this.label,
    required this.name,
    this.type = 0,
    this.text = '',
    this.value = 0.0,
    this.picklist = const [],
    this.icon = '🏷️',
  });
}

/// Standard single-field presets for per-slot "Import Template" action
final List<SingleFieldTemplate> standardFieldTemplates = [
  const SingleFieldTemplate(
    label: 'Combined GPS Coordinates',
    name: 'GPS Location',
    type: 0,
    text: '6.900295, 79.926210',
    icon: '🛰️',
  ),
  const SingleFieldTemplate(
    label: 'Measurement Point',
    name: 'Point',
    type: 0,
    text: 'Point',
    icon: '🎯',
  ),
  const SingleFieldTemplate(
    label: 'Site / Location',
    name: 'Site/Location',
    type: 0,
    text: 'Industry Name',
    icon: '📍',
  ),
  const SingleFieldTemplate(
    label: 'Project Name',
    name: 'Project',
    type: 0,
    text: 'Industry Name / Date',
    icon: '🏷️',
  ),
  const SingleFieldTemplate(
    label: 'Operator / Engineer',
    name: 'Operator',
    type: 0,
    text: 'CEA',
    icon: '👤',
  ),
  const SingleFieldTemplate(
    label: 'Client / Sponsor',
    name: 'Client',
    type: 0,
    text: 'Industry',
    icon: '🏢',
  ),
  const SingleFieldTemplate(
    label: 'Job Reference ID',
    name: 'Job ID',
    type: 0,
    text: 'JOB-2026-001',
    icon: '📋',
  ),
  const SingleFieldTemplate(
    label: 'Noise Source Type',
    name: 'Noise Source',
    type: 1,
    picklist: [
      'Traffic (Road)',
      'Industrial Plant',
      'Construction Works',
      'Aircraft Flyover',
      'Railway Pass-by',
      'HVAC / Ventilation',
      'Community Entertainment',
    ],
    icon: '🔊',
  ),
  const SingleFieldTemplate(
    label: 'Weather Condition',
    name: 'Weather',
    type: 1,
    picklist: ['Clear Sky', 'Overcast', 'Light Fog', 'Drizzle', 'Dry Windy'],
    icon: '🌤️',
  ),
  const SingleFieldTemplate(
    label: 'Wind Speed (m/s)',
    name: 'Wind Speed',
    type: 2,
    value: 1.5,
    icon: '💨',
  ),
  const SingleFieldTemplate(
    label: 'Ground Surface',
    name: 'Ground Surface',
    type: 1,
    picklist: [
      'Soft (Grass / Soil / Foliage)',
      'Hard (Asphalt / Concrete / Water)',
      'Mixed Ground',
    ],
    icon: '🌱',
  ),
  const SingleFieldTemplate(
    label: 'Building / Apartment ID',
    name: 'Building Unit',
    type: 0,
    text: 'Apartment 101 - Facade',
    icon: '🏠',
  ),
  const SingleFieldTemplate(
    label: 'Permit Criteria Limit (dB)',
    name: 'Criteria Limit dB',
    type: 2,
    value: 75.0,
    icon: '⚠️',
  ),
  const SingleFieldTemplate(
    label: 'Work Shift',
    name: 'Shift Schedule',
    type: 1,
    picklist: [
      'Shift A (Morning 06:00-14:00)',
      'Shift B (Evening 14:00-22:00)',
      'Shift C (Night 22:00-06:00)',
    ],
    icon: '⏱️',
  ),
];

/// Built-in standard templates
final List<AcousticTemplate> defaultBuiltInTemplates = [
  const AcousticTemplate(
    id: 'iso1996_env',
    title: 'Environmental Noise Assessment (ISO 1996)',
    description: 'Standard parameters for ambient community and environmental noise monitoring.',
    icon: '🌿',
    slots: [
      SlotConfig(slot: 1, enabled: true, name: 'GPS Location', type: 0, text: '6.900295, 79.926210'),
      SlotConfig(slot: 2, enabled: true, name: 'Point', type: 0, text: 'Point'),
      SlotConfig(slot: 3, enabled: true, name: 'Site/Location', type: 0, text: 'Industry Name'),
      SlotConfig(slot: 4, enabled: true, name: 'Project', type: 0, text: 'Industry Name / Date'),
      SlotConfig(slot: 5, enabled: true, name: 'Operator', type: 0, text: 'CEA'),
      SlotConfig(slot: 6, enabled: true, name: 'Client', type: 0, text: 'Industry'),
      SlotConfig(slot: 7, enabled: false, name: 'Noise Source', type: 1, picklist: ['Traffic Road', 'Industrial Plant', 'Construction', 'Aircraft', 'Railway'], selectedIndex: 0),
      SlotConfig(slot: 8, enabled: false, name: 'Weather', type: 1, picklist: ['Clear Sky', 'Overcast', 'Light Fog', 'Drizzle'], selectedIndex: 0),
      SlotConfig(slot: 9, enabled: false, name: 'Job ID', type: 0, text: 'JOB-ENV-2026'),
    ],
  ),
  const AcousticTemplate(
    id: 'iso16283_bldg',
    title: 'Building Sound Insulation (ISO 16283)',
    description: 'Airborne and impact sound transmission measurement between rooms.',
    icon: '🏢',
    slots: [
      SlotConfig(slot: 1, enabled: true, name: 'Project', type: 0, text: 'Acoustic Insulation Survey'),
      SlotConfig(slot: 2, enabled: true, name: 'Operator', type: 0, text: 'Building Surveyor'),
      SlotConfig(slot: 3, enabled: true, name: 'Location', type: 0, text: 'Residential Tower Block A - Apt 402'),
      SlotConfig(slot: 4, enabled: true, name: 'Client', type: 0, text: 'Architectural Developer'),
      SlotConfig(slot: 5, enabled: false, name: 'GPS Location', type: 0, text: '6.900295, 79.926210'),
      SlotConfig(slot: 6, enabled: false, name: 'Room Type', type: 1, picklist: ['Source Room', 'Receiving Room', 'Facade Outdoor', 'Hallway'], selectedIndex: 0),
      SlotConfig(slot: 7, enabled: false, name: 'Partition Type', type: 1, picklist: ['Heavy Masonry 200mm', 'Light Drywall Twin Stud', 'Concrete Slab Floor', 'Double Glazed Window'], selectedIndex: 0),
      SlotConfig(slot: 8, enabled: false, name: 'Standards Norm', type: 0, text: 'ISO 16283-1 / ASTM E336'),
      SlotConfig(slot: 9, enabled: false, name: 'Job ID', type: 0, text: 'BLD-2026-042'),
    ],
  ),
  const AcousticTemplate(
    id: 'iso9612_occup',
    title: 'Occupational Noise Exposure (ISO 9612 / OSHA)',
    description: 'Workplace sound exposure assessment and occupational safety survey.',
    icon: '🏭',
    slots: [
      SlotConfig(slot: 1, enabled: true, name: 'Project', type: 0, text: 'Occupational Sound Dosimetry'),
      SlotConfig(slot: 2, enabled: true, name: 'Operator', type: 0, text: 'HSE Safety Inspector'),
      SlotConfig(slot: 3, enabled: true, name: 'Location', type: 0, text: 'Manufacturing Plant Floor 2'),
      SlotConfig(slot: 4, enabled: true, name: 'Client', type: 0, text: 'Industrial Health Safety Board'),
      SlotConfig(slot: 5, enabled: false, name: 'GPS Location', type: 0, text: '6.900295, 79.926210'),
      SlotConfig(slot: 6, enabled: false, name: 'Worker Role', type: 0, text: 'CNC Machine Operator'),
      SlotConfig(slot: 7, enabled: false, name: 'PPE / Protection', type: 1, picklist: ['Earmuffs Class 5', 'Foam Earplugs SNR 28', 'Dual Protection', 'None'], selectedIndex: 0),
      SlotConfig(slot: 8, enabled: false, name: 'Noise Criteria dB', type: 2, value: 85.0),
      SlotConfig(slot: 9, enabled: false, name: 'Job ID', type: 0, text: 'HSE-2026-9612'),
    ],
  ),
  const AcousticTemplate(
    id: 'const_boundary',
    title: 'Construction Boundary Compliance',
    description: 'Boundary noise limits and civil construction site tracking.',
    icon: '🚧',
    slots: [
      SlotConfig(slot: 1, enabled: true, name: 'Project', type: 0, text: 'Civil Construction Stage 3'),
      SlotConfig(slot: 2, enabled: true, name: 'Operator', type: 0, text: 'Environmental Compliance Officer'),
      SlotConfig(slot: 3, enabled: true, name: 'Location', type: 0, text: 'North Perimeter Boundary Fence'),
      SlotConfig(slot: 4, enabled: true, name: 'Client', type: 0, text: 'Metro Transit Authority'),
      SlotConfig(slot: 5, enabled: false, name: 'GPS Location', type: 0, text: '6.900295, 79.926210'),
      SlotConfig(slot: 6, enabled: false, name: 'Boundary Station', type: 1, picklist: ['Station 1 (North)', 'Station 2 (East)', 'Station 3 (South School)', 'Station 4 (West Gate)'], selectedIndex: 0),
      SlotConfig(slot: 7, enabled: false, name: 'Permit Limit dB', type: 2, value: 75.0),
      SlotConfig(slot: 8, enabled: false, name: 'Active Plant', type: 1, picklist: ['Piling Rig', 'Excavator', 'Dump Truck', 'Concrete Pump', 'Generator'], selectedIndex: 0),
      SlotConfig(slot: 9, enabled: false, name: 'Job ID', type: 0, text: 'CIVIL-2026-BND'),
    ],
  ),
];

/// Persistence helper for acoustic metadata templates
class AcousticTemplateService {
  static const _storageKey = 'hbkg_custom_metadata_templates_v2';

  /// Loads combined built-in and user-customized templates
  static Future<List<AcousticTemplate>> loadTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) {
      return List<AcousticTemplate>.from(defaultBuiltInTemplates);
    }

    try {
      final decoded = jsonDecode(raw) as List;
      final loaded = decoded
          .map((e) => AcousticTemplate.fromJson(e as Map<String, dynamic>))
          .toList();
      return loaded.isNotEmpty ? loaded : List<AcousticTemplate>.from(defaultBuiltInTemplates);
    } catch (_) {
      return List<AcousticTemplate>.from(defaultBuiltInTemplates);
    }
  }

  /// Saves templates list
  static Future<bool> saveTemplates(List<AcousticTemplate> templates) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = templates.map((t) => t.toJson()).toList();
    return await prefs.setString(_storageKey, jsonEncode(jsonList));
  }

  /// Resets back to factory defaults
  static Future<List<AcousticTemplate>> resetToDefaults() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    return List<AcousticTemplate>.from(defaultBuiltInTemplates);
  }
}
