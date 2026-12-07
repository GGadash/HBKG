import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/acoustic_template_model.dart';
import '../../core/models/app_metadata.dart';
import '../../core/utils/storage_service.dart';
import '../../theme/hbkg_style.dart';
import 'template_manager_dialog.dart';
import 'widgets/field_annotations_card.dart';
import 'widgets/mobile_metadata_view.dart';

class MetadataEditorScreen extends StatefulWidget {
  const MetadataEditorScreen({super.key});

  @override
  State<MetadataEditorScreen> createState() => _MetadataEditorScreenState();
}

class _MetadataEditorScreenState extends State<MetadataEditorScreen> {
  bool _masterMetadataAll = false;
  bool _isSyncing = false;
  bool _isAcquiringGps = false;

  // Controllers for 9 slots
  late List<TextEditingController> _nameControllers;
  late List<TextEditingController> _textControllers;
  late List<TextEditingController> _numberControllers;
  late List<bool> _slotEnabled;
  late List<int> _slotTypes; // 0=Text, 1=Picklist, 2=Number
  late List<List<String>> _slotPicklists;
  late List<int> _slotSelectedIndices;

  // GPS Controllers
  late TextEditingController _latController;
  late TextEditingController _lonController;
  late TextEditingController _altController;

  List<AcousticTemplate> _templates = [];

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    final meta = appState.metadata;

    _masterMetadataAll = meta.metadataAll;

    _nameControllers = List.generate(9, (i) => TextEditingController(text: _defaultSlotName(i + 1, meta)));
    _textControllers = List.generate(9, (i) => TextEditingController(text: _defaultSlotText(i + 1, meta)));
    _numberControllers = List.generate(9, (i) => TextEditingController(text: '0.0'));
    // By default, enable first 6 slots (0..5: GPS Location, Point, Site/Location, Project, Operator, Client), others disabled
    _slotEnabled = List.generate(9, (i) => i < 6);
    _slotTypes = List.generate(9, (i) => 0); // 0=Text default
    _slotPicklists = List.generate(9, (i) => <String>[]);
    _slotSelectedIndices = List.generate(9, (i) => 0);

    _latController = TextEditingController(text: (meta.latitude ?? 6.900295).toStringAsFixed(6));
    _lonController = TextEditingController(text: (meta.longitude ?? 79.926210).toStringAsFixed(6));
    _altController = TextEditingController(text: meta.altitude?.toStringAsFixed(1) ?? '');

    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final list = await AcousticTemplateService.loadTemplates();
    if (mounted) {
      setState(() => _templates = list);
    }
  }

  String _defaultSlotName(int slot, AppMetadata meta) {
    switch (slot) {
      case 1: return 'GPS Location';
      case 2: return 'Point';
      case 3: return 'Site/Location';
      case 4: return 'Project';
      case 5: return 'Operator';
      case 6: return 'Client';
      case 7: return 'Notes';
      case 8: return 'Weather';
      case 9: return 'Job ID';
      default: return 'Metadata $slot';
    }
  }

  String _defaultSlotText(int slot, AppMetadata meta) {
    switch (slot) {
      case 1: return '${(meta.latitude ?? 6.900295).toStringAsFixed(6)}, ${(meta.longitude ?? 79.926210).toStringAsFixed(6)}';
      case 2: return meta.point;
      case 3: return meta.location;
      case 4: return meta.project;
      case 5: return meta.operator;
      case 6: return meta.client;
      case 7: return meta.notes;
      case 8: return meta.weather;
      case 9: return meta.jobId;
      default: return '';
    }
  }

  @override
  void dispose() {
    for (var c in _nameControllers) {
      c.dispose();
    }
    for (var c in _textControllers) {
      c.dispose();
    }
    for (var c in _numberControllers) {
      c.dispose();
    }
    _latController.dispose();
    _lonController.dispose();
    _altController.dispose();
    super.dispose();
  }

  void _applyTemplate(AcousticTemplate template) {
    setState(() {
      for (final slot in template.slots) {
        final idx = slot.slot - 1;
        if (idx >= 0 && idx < 9) {
          _slotEnabled[idx] = slot.enabled;
          _nameControllers[idx].text = slot.name;
          _slotTypes[idx] = slot.type;
          _textControllers[idx].text = slot.text;
          _numberControllers[idx].text = slot.value.toString();
          _slotPicklists[idx] = List<String>.from(slot.picklist);
          _slotSelectedIndices[idx] = slot.selectedIndex;
        }
      }
    });

    StorageService.showNotification(
      context,
      'Applied template: ${template.title}',
      icon: Icons.check_circle_outline,
    );
  }

  void _applySingleFieldTemplate(int idx, SingleFieldTemplate tmpl) {
    setState(() {
      _slotEnabled[idx] = true;
      _nameControllers[idx].text = tmpl.name;
      _slotTypes[idx] = tmpl.type;
      if (tmpl.type == 0) {
        _textControllers[idx].text = tmpl.text;
      } else if (tmpl.type == 1) {
        _slotPicklists[idx] = List<String>.from(tmpl.picklist);
        _slotSelectedIndices[idx] = 0;
      } else if (tmpl.type == 2) {
        _numberControllers[idx].text = tmpl.value.toString();
      }
    });

    StorageService.showNotification(
      context,
      'Applied "${tmpl.label}" to Slot ${idx + 1}',
      icon: Icons.check_circle_outline,
    );
  }

  Map<String, dynamic> _buildPayload() {
    final payload = <String, dynamic>{
      'MetadataAll': _masterMetadataAll ? 1 : 0,
    };

    for (int i = 0; i < 9; i++) {
      final slot = i + 1;
      final enabled = _slotEnabled[i];
      final name = _nameControllers[i].text.trim();
      final type = _slotTypes[i];

      payload['Metadata${slot}Metadata'] = enabled ? 1 : 0;
      if (enabled) {
        payload['Metadata${slot}Name'] = name.isNotEmpty ? name : 'Field $slot';
        payload['Metadata${slot}Type'] = type;

        if (type == 0) {
          payload['Metadata${slot}Text'] = _textControllers[i].text.trim();
        } else if (type == 1) {
          final picklist = _slotPicklists[i];
          final selIdx = _slotSelectedIndices[i].clamp(0, picklist.isEmpty ? 0 : picklist.length - 1);
          payload['Metadata${slot}Index'] = selIdx;
          payload['Metadata${slot}Text'] = picklist.isNotEmpty ? picklist[selIdx] : '';
          for (int p = 0; p < picklist.length; p++) {
            payload['Metadata$slot$p'] = picklist[p];
          }
        } else if (type == 2) {
          final numVal = double.tryParse(_numberControllers[i].text.trim()) ?? 0.0;
          payload['Metadata${slot}Value'] = numVal;
          payload['Metadata${slot}Text'] = numVal.toString();
        }
      }
    }

    return payload;
  }

  Future<void> _pushToSlm(AppState appState) async {
    setState(() => _isSyncing = true);
    final payload = _buildPayload();
    final ok = await appState.webXiClient.pushMetadataSetup(payload);
    setState(() => _isSyncing = false);

    if (mounted) {
      StorageService.showNotification(
        context,
        ok
            ? 'Metadata pushed to physical SLM! Values appear on the SLM screen prompt upon measurement stop (press OK on device to save).'
            : 'Failed to push metadata to SLM.',
        icon: ok ? Icons.check_circle_outline : Icons.error_outline,
        isError: !ok,
      );
    }
  }

  Future<void> _fetchFromSlm(AppState appState) async {
    setState(() => _isSyncing = true);
    final data = await appState.webXiClient.fetchMetadataSetup();
    setState(() => _isSyncing = false);

    if (data != null && mounted) {
      setState(() {
        if (data.containsKey('MetadataAll')) {
          _masterMetadataAll = data['MetadataAll'] == 1;
        }
        for (int i = 0; i < 9; i++) {
          final slot = i + 1;
          if (data.containsKey('Metadata${slot}Metadata')) {
            _slotEnabled[i] = data['Metadata${slot}Metadata'] == 1;
          }
          if (data.containsKey('Metadata${slot}Name')) {
            _nameControllers[i].text = data['Metadata${slot}Name']?.toString() ?? '';
          }
          if (data.containsKey('Metadata${slot}Type')) {
            _slotTypes[i] = (data['Metadata${slot}Type'] as num?)?.toInt() ?? 0;
          }
          if (data.containsKey('Metadata${slot}Text')) {
            _textControllers[i].text = data['Metadata${slot}Text']?.toString() ?? '';
          }
          if (data.containsKey('Metadata${slot}Value')) {
            _numberControllers[i].text = data['Metadata${slot}Value']?.toString() ?? '0.0';
          }
        }
      });

      StorageService.showNotification(
        context,
        'Synchronized metadata from physical SLM internal memory',
        icon: Icons.check_circle_outline,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isPhoneLandscape = constraints.maxHeight < 500 && constraints.maxWidth < AppConstants.desktopBreakpoint;
        final isMobile = constraints.maxWidth < AppConstants.mobileBreakpoint || isPhoneLandscape;
        if (isMobile) {
          return const MobileMetadataView();
        }
        return _buildDesktopLayout(context);
      },
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    final appState = context.watch<AppState>();
    final isConnected = appState.isConnected;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Field Survey Annotations Section (Top of Metadata)
            const FieldAnnotationsCard(),

            // Top Master Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.tune, color: HbkgColors.greenLive, size: 22),
                            const SizedBox(width: 10),
                            const Text(
                              'SLM METADATA & ACOUSTIC TEMPLATE EDITOR',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.8),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isConnected ? HbkgColors.greenLive.withValues(alpha: 0.15) : Colors.white10,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: isConnected ? HbkgColors.greenLive : Colors.white24, width: 0.8),
                          ),
                          child: Text(
                            isConnected ? 'SLM ONLINE' : 'OFFLINE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isConnected ? HbkgColors.greenLive : Colors.white60,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Configure the 9 hardware metadata slots stored inside the B&K 2245 / HBK 2255 Sound Level Meter. Measurements saved on device inherit these project tags.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    const Divider(height: 24),

                    // Controls Row
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        // Master MetadataAll Switch
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: _masterMetadataAll,
                              onChanged: (val) {
                                setState(() => _masterMetadataAll = val);
                                appState.setMetadataAll(val);
                              },
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Prompt Metadata on Measurement End (MetadataAll)',
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'When enabled, SLM prompts operator to review tags upon measurement stop.',
                                  style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                                ),
                              ],
                            ),
                          ],
                        ),

                        // Action Buttons
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            // Edit Templates Dialog Button
                            OutlinedButton.icon(
                              icon: const Icon(Icons.edit_note, size: 16),
                              label: const Text('Edit Templates', style: TextStyle(fontSize: 12)),
                              onPressed: () => showTemplateManagerDialog(
                                context,
                                onApplyTemplate: (tmpl) {
                                  _applyTemplate(tmpl);
                                  _loadTemplates();
                                },
                              ),
                            ),

                            // Template Library Menu
                            PopupMenuButton<AcousticTemplate>(
                              tooltip: 'Apply Standard Acoustic Template',
                              itemBuilder: (ctx) => _templates.map((tmpl) {
                                return PopupMenuItem<AcousticTemplate>(
                                  value: tmpl,
                                  child: Row(
                                    children: [
                                      Text(tmpl.icon, style: const TextStyle(fontSize: 16)),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(tmpl.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                                            Text(tmpl.description, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onSelected: _applyTemplate,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Theme.of(context).colorScheme.primary),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.auto_awesome, size: 16),
                                    SizedBox(width: 6),
                                    Text('Apply Template Library', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                    SizedBox(width: 4),
                                    Icon(Icons.arrow_drop_down, size: 16),
                                  ],
                                ),
                              ),
                            ),

                            // Fetch from SLM
                            OutlinedButton.icon(
                              icon: const Icon(Icons.download, size: 16),
                              label: const Text('Fetch from SLM', style: TextStyle(fontSize: 12)),
                              onPressed: isConnected && !_isSyncing ? () => _fetchFromSlm(appState) : null,
                            ),

                            // Push to SLM
                            FilledButton.icon(
                              icon: _isSyncing
                                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.upload, size: 16),
                              label: const Text('Push All to SLM', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              onPressed: isConnected && !_isSyncing ? () => _pushToSlm(appState) : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 9 Slot Cards Grid (Slot 1 is GPS Location with Acquire GPS button)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 9,
              separatorBuilder: (ctx, idx) => const SizedBox(height: 12),
              itemBuilder: (ctx, idx) => _buildSlotCard(context, idx + 1, isDark),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlotCard(BuildContext context, int slot, bool isDark) {
    final idx = slot - 1;
    final enabled = _slotEnabled[idx];
    final type = _slotTypes[idx];

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: enabled ? (isDark ? Colors.white24 : const Color(0xFFCBD5E1)) : Colors.transparent,
          width: 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: enabled ? Theme.of(context).colorScheme.primary : Colors.grey,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$slot',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Slot $slot: ${_nameControllers[idx].text.isEmpty ? "Field $slot" : _nameControllers[idx].text}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: enabled ? null : Colors.grey,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    PopupMenuButton<SingleFieldTemplate>(
                      tooltip: 'Import Field Template into Slot $slot',
                      icon: const Icon(Icons.file_download_outlined, size: 18),
                      itemBuilder: (ctx) => standardFieldTemplates.map((fieldTmpl) {
                        return PopupMenuItem<SingleFieldTemplate>(
                          value: fieldTmpl,
                          child: Row(
                            children: [
                              Text(fieldTmpl.icon, style: const TextStyle(fontSize: 16)),
                              const SizedBox(width: 8),
                              Text(fieldTmpl.label, style: const TextStyle(fontSize: 12.5)),
                            ],
                          ),
                        );
                      }).toList(),
                      onSelected: (fieldTmpl) => _applySingleFieldTemplate(idx, fieldTmpl),
                    ),
                    const SizedBox(width: 4),
                    Text(enabled ? 'Enabled' : 'Disabled', style: TextStyle(fontSize: 11, color: enabled ? HbkgColors.greenLive : Colors.grey)),
                    Switch(
                      value: enabled,
                      onChanged: (val) => setState(() => _slotEnabled[idx] = val),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 16),

            // Slot Details
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Field Name
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _nameControllers[idx],
                    enabled: enabled,
                    decoration: const InputDecoration(
                      labelText: 'Field Label / Name',
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),

                // Field Type Selector
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<int>(
                    initialValue: type,
                    decoration: const InputDecoration(
                      labelText: 'Data Type',
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Text (Freeform)')),
                      DropdownMenuItem(value: 1, child: Text('Picklist (Enum)')),
                      DropdownMenuItem(value: 2, child: Text('Numeric Value')),
                    ],
                    onChanged: enabled
                        ? (val) {
                            if (val != null) setState(() => _slotTypes[idx] = val);
                          }
                        : null,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Value Editor based on Type
            if (type == 0) ...[
              TextField(
                controller: _textControllers[idx],
                enabled: enabled,
                decoration: InputDecoration(
                  labelText: slot == 1 ? 'GPS Coordinates (Lat, Long)' : 'Default / Active Text Value',
                  hintText: slot == 1 ? 'e.g. 6.900295, 79.926210' : 'Enter text tag',
                  isDense: true,
                ),
              ),
              if (slot == 1) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                      icon: _isAcquiringGps
                          ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.smartphone, size: 13),
                      label: const Text('Acquire Host (Mobile/PC) GPS', style: TextStyle(fontSize: 11)),
                      onPressed: enabled && !_isAcquiringGps
                          ? () async {
                              final appState = Provider.of<AppState>(context, listen: false);
                              setState(() => _isAcquiringGps = true);
                              final ok = await appState.acquireGpsLocation();
                              if (!context.mounted) return;
                              setState(() => _isAcquiringGps = false);
                              if (ok && appState.metadata.latitude != null) {
                                final lat = appState.metadata.latitude!.toStringAsFixed(6);
                                final lon = appState.metadata.longitude!.toStringAsFixed(6);
                                _textControllers[0].text = '$lat, $lon';
                                StorageService.showNotification(
                                  context,
                                  'Acquired Host Location: ${appState.metadata.gpsFormatted}',
                                  icon: Icons.my_location,
                                );
                              }
                            }
                          : null,
                    ),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                      icon: const Icon(Icons.satellite_alt, size: 13, color: Colors.greenAccent),
                      label: const Text('Acquire SLM GPS', style: TextStyle(fontSize: 11)),
                      onPressed: enabled && !_isAcquiringGps
                          ? () async {
                              final appState = Provider.of<AppState>(context, listen: false);
                              if (!appState.isConnected) {
                                StorageService.showNotification(context, 'SLM is offline. Connect instrument first.', icon: Icons.warning_amber, isError: true);
                                return;
                              }
                              setState(() => _isAcquiringGps = true);
                              await appState.refreshSlmGpsStatus();
                              if (!context.mounted) return;
                              setState(() => _isAcquiringGps = false);
                              final about = appState.slmAboutData;
                              if (about != null && about.hasValidGps) {
                                final lat = about.latitude!.toStringAsFixed(6);
                                final lon = about.longitude!.toStringAsFixed(6);
                                _textControllers[0].text = '$lat, $lon';
                                await appState.updateMetadata(appState.metadata.copyWith(
                                  latitude: about.latitude,
                                  longitude: about.longitude,
                                  altitude: about.altitude,
                                ));
                                StorageService.showNotification(
                                  context,
                                  'Acquired SLM GPS: ${about.formattedLatitude}, ${about.formattedLongitude} (${about.formattedPrecision})',
                                  icon: Icons.gps_fixed,
                                );
                              } else {
                                StorageService.showNotification(
                                  context,
                                  'SLM has no satellite fix yet (Sequences 141 & 142 empty).',
                                  icon: Icons.satellite_outlined,
                                  isError: true,
                                );
                              }
                            }
                          : null,
                    ),
                    Consumer<AppState>(
                      builder: (context, appState, _) {
                        if (appState.metadata.openStreetMapUrl == null) return const SizedBox();
                        return OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.map_outlined, size: 13),
                          label: const Text('View on Map', style: TextStyle(fontSize: 11)),
                          onPressed: () => launchUrl(Uri.parse(appState.metadata.openStreetMapUrl!)),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ] else if (type == 2) ...[
              TextField(
                controller: _numberControllers[idx],
                enabled: enabled,
                decoration: const InputDecoration(
                  labelText: 'Default / Active Numeric Value',
                  hintText: 'e.g. 85.0',
                  isDense: true,
                ),
                keyboardType: TextInputType.number,
              ),
            ] else if (type == 1) ...[
              // Picklist entries manager
              _buildPicklistEditor(context, idx, enabled),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPicklistEditor(BuildContext context, int slotIdx, bool enabled) {
    final list = _slotPicklists[slotIdx];
    final selectedIdx = _slotSelectedIndices[slotIdx];
    final newEntryCtrl = TextEditingController();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: list.isNotEmpty ? selectedIdx.clamp(0, list.length - 1) : null,
                decoration: const InputDecoration(
                  labelText: 'Active Picklist Selection',
                  isDense: true,
                ),
                items: list.asMap().entries.map((entry) {
                  return DropdownMenuItem<int>(
                    value: entry.key,
                    child: Text(entry.value),
                  );
                }).toList(),
                onChanged: enabled && list.isNotEmpty
                    ? (val) {
                        if (val != null) setState(() => _slotSelectedIndices[slotIdx] = val);
                      }
                    : null,
                hint: const Text('No options added yet'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: list.asMap().entries.map((e) {
            final isSel = e.key == selectedIdx;
            return Chip(
              label: Text(e.value, style: TextStyle(fontSize: 11, fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
              backgroundColor: isSel ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.2) : null,
              onDeleted: enabled
                  ? () {
                      setState(() {
                        list.removeAt(e.key);
                        if (_slotSelectedIndices[slotIdx] >= list.length) {
                          _slotSelectedIndices[slotIdx] = (list.length - 1).clamp(0, 99);
                        }
                      });
                    }
                  : null,
            );
          }).toList(),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: newEntryCtrl,
                enabled: enabled,
                decoration: const InputDecoration(
                  hintText: 'Add new picklist option...',
                  isDense: true,
                ),
                onSubmitted: (val) {
                  if (val.trim().isNotEmpty) {
                    setState(() {
                      list.add(val.trim());
                      newEntryCtrl.clear();
                    });
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.add_circle, color: HbkgColors.greenLive),
              onPressed: enabled
                  ? () {
                      if (newEntryCtrl.text.trim().isNotEmpty) {
                        setState(() {
                          list.add(newEntryCtrl.text.trim());
                          newEntryCtrl.clear();
                        });
                      }
                    }
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}
