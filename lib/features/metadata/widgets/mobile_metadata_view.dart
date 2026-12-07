import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/app_state.dart';
import '../../../core/models/acoustic_template_model.dart';
import '../../../core/models/app_metadata.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import 'field_annotations_card.dart';

/// Touch-optimized mobile metadata editor for Web-XI hardware slots 1–9
class MobileMetadataView extends StatefulWidget {
  const MobileMetadataView({super.key});

  @override
  State<MobileMetadataView> createState() => _MobileMetadataViewState();
}

class _MobileMetadataViewState extends State<MobileMetadataView> {
  bool _masterMetadataAll = false;
  bool _isSyncing = false;
  bool _isAcquiringGps = false;

  late List<TextEditingController> _nameControllers;
  late List<TextEditingController> _textControllers;
  late List<TextEditingController> _numberControllers;
  late List<bool> _slotEnabled;
  late List<int> _slotTypes; // 0=Text, 1=Picklist, 2=Number
  late List<List<String>> _slotPicklists;
  late List<int> _slotSelectedIndices;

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
    _slotEnabled = List.generate(9, (i) => i < 6); // First 6 slots enabled by default
    _slotTypes = List.generate(9, (i) => 0); // 0=Text
    _slotPicklists = List.generate(9, (i) => <String>[]);
    _slotSelectedIndices = List.generate(9, (i) => 0);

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

    if (mounted) {
      StorageService.showNotification(
        context,
        'Applied template: ${template.title}',
        icon: Icons.check_circle_outline,
      );
    }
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

    if (mounted) {
      StorageService.showNotification(
        context,
        'Applied "${tmpl.label}" to Slot ${idx + 1}',
        icon: Icons.check_circle_outline,
      );
    }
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

    bool ok = false;
    if (appState.isConnected) {
      ok = await appState.webXiClient.pushMetadataSetup(payload);
    } else {
      // Offline / Demo Studio simulated push
      final merged = AppMetadata.fromWebXiSetup(payload, existing: appState.metadata);
      await appState.updateMetadata(merged);
      await Future.delayed(const Duration(milliseconds: 150));
      ok = true;
    }

    if (mounted) {
      setState(() => _isSyncing = false);
      StorageService.showNotification(
        context,
        ok
            ? (appState.isConnected
                ? 'Metadata pushed to physical SLM! Values appear on the SLM screen prompt upon measurement stop.'
                : 'Metadata saved to Virtual SLM memory! Tags will be embedded into demo measurements.')
            : 'Failed to push metadata to SLM.',
        icon: ok ? Icons.check_circle_outline : Icons.error_outline,
        isError: !ok,
        color: ok ? HbkgColors.greenDark : HbkgColors.redOverload,
      );
    }
  }

  Future<void> _fetchFromSlm(AppState appState) async {
    setState(() => _isSyncing = true);

    Map<String, dynamic>? data;
    if (appState.isConnected) {
      data = await appState.webXiClient.fetchMetadataSetup();
    } else {
      // Demo / simulated fetch from app metadata
      await Future.delayed(const Duration(milliseconds: 150));
      data = appState.metadata.toWebXiPayload();
    }

    if (mounted) {
      setState(() => _isSyncing = false);
      final resultData = data;
      if (resultData != null) {
        setState(() {
          if (resultData.containsKey('MetadataAll')) {
            _masterMetadataAll = resultData['MetadataAll'] == 1;
          }
          for (int i = 0; i < 9; i++) {
            final slot = i + 1;
            if (resultData.containsKey('Metadata${slot}Metadata')) {
              _slotEnabled[i] = resultData['Metadata${slot}Metadata'] == 1;
            }
            if (resultData.containsKey('Metadata${slot}Name')) {
              _nameControllers[i].text = resultData['Metadata${slot}Name']?.toString() ?? '';
            }
            if (resultData.containsKey('Metadata${slot}Type')) {
              _slotTypes[i] = (resultData['Metadata${slot}Type'] as num?)?.toInt() ?? 0;
            }
            if (resultData.containsKey('Metadata${slot}Text')) {
              _textControllers[i].text = resultData['Metadata${slot}Text']?.toString() ?? '';
            }
            if (resultData.containsKey('Metadata${slot}Value')) {
              _numberControllers[i].text = resultData['Metadata${slot}Value']?.toString() ?? '0.0';
            }
          }
        });

        StorageService.showNotification(
          context,
          appState.isConnected
              ? 'Synchronized metadata from physical SLM internal memory'
              : 'Synchronized metadata from Virtual SLM storage',
          icon: Icons.check_circle_outline,
          color: HbkgColors.greenDark,
        );
      }
    }
  }

  Future<void> _acquireGpsLocation(AppState appState) async {
    setState(() => _isAcquiringGps = true);
    final ok = await appState.acquireGpsLocation();
    if (!mounted) return;

    if (ok && appState.metadata.latitude != null) {
      final lat = appState.metadata.latitude!.toStringAsFixed(6);
      final lon = appState.metadata.longitude!.toStringAsFixed(6);
      setState(() {
        _textControllers[0].text = '$lat, $lon';
      });
      StorageService.showNotification(
        context,
        'Acquired Location: ${appState.metadata.gpsFormatted}',
        icon: Icons.my_location,
        color: HbkgColors.greenDark,
      );
    } else {
      // Fallback coordinate injection for demo/testing
      const fallbackLat = '6.900295';
      const fallbackLon = '79.926210';
      await appState.setGpsCoordinates(
        latitude: double.parse(fallbackLat),
        longitude: double.parse(fallbackLon),
      );
      if (mounted) {
        setState(() {
          _textControllers[0].text = '$fallbackLat, $fallbackLon';
        });
        StorageService.showNotification(
          context,
          'Set Coordinates: $fallbackLat° N, $fallbackLon° E',
          icon: Icons.my_location,
          color: HbkgColors.greenDark,
        );
      }
    }
    if (mounted) {
      setState(() => _isAcquiringGps = false);
    }
  }

  Future<void> _acquireSlmGpsLocation(AppState appState) async {
    if (!appState.isConnected) {
      StorageService.showNotification(
        context,
        'SLM is offline. Connect instrument first.',
        icon: Icons.warning_amber,
        isError: true,
      );
      return;
    }
    setState(() => _isAcquiringGps = true);
    await appState.refreshSlmGpsStatus();
    if (!mounted) return;
    setState(() => _isAcquiringGps = false);

    final about = appState.slmAboutData;
    if (about != null && about.hasValidGps) {
      final lat = about.latitude!.toStringAsFixed(6);
      final lon = about.longitude!.toStringAsFixed(6);
      setState(() {
        _textControllers[0].text = '$lat, $lon';
      });
      await appState.updateMetadata(appState.metadata.copyWith(
        latitude: about.latitude,
        longitude: about.longitude,
        altitude: about.altitude,
      ));
      if (mounted) {
        StorageService.showNotification(
          context,
          'Acquired SLM Hardware GPS: ${about.formattedLatitude}, ${about.formattedLongitude} (${about.formattedPrecision})',
          icon: Icons.gps_fixed,
          color: HbkgColors.greenDark,
        );
      }
    } else {
      if (mounted) {
        StorageService.showNotification(
          context,
          'No GNSS fix available on SLM hardware yet. Ensure clear sky view or enable GNSS in SLM settings.',
          icon: Icons.gps_off,
          isError: true,
        );
      }
    }
  }

  void _showTemplatePickerSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          builder: (_, scrollController) {
            return Column(
              children: [
                // Drag handle
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade600,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Acoustic Metadata Templates',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Configure all 9 hardware slots in one tap',
                              style: TextStyle(fontSize: 11.5, color: Colors.grey),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: _templates.length,
                    itemBuilder: (c, idx) {
                      final tmpl = _templates[idx];
                      final activeSlotCount = tmpl.slots.where((s) => s.enabled).length;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.4)),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            _applyTemplate(tmpl);
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                                      child: Text(tmpl.icon, style: const TextStyle(fontSize: 18)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            tmpl.title,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '$activeSlotCount of 9 Slots Active',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: Theme.of(context).colorScheme.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    FilledButton.tonal(
                                      style: FilledButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                                      ),
                                      child: const Text('Apply', style: TextStyle(fontSize: 12)),
                                      onPressed: () {
                                        Navigator.of(ctx).pop();
                                        _applyTemplate(tmpl);
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  tmpl.description,
                                  style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 0. Field Survey Annotations (Top of Metadata)
            const FieldAnnotationsCard(isMobile: true),

            const SizedBox(height: 4),

            // 1. Hero Summary Card
            _buildHeroSummaryCard(context, appState, isDark),

            const SizedBox(height: 12),

            // 2. 9 Slot Cards
            for (int slot = 1; slot <= 9; slot++) ...[
              _buildMobileSlotCard(context, slot, appState, isDark),
              const SizedBox(height: 10),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 1. HERO SUMMARY CARD
  // ==========================================
  Widget _buildHeroSummaryCard(BuildContext context, AppState appState, bool isDark) {
    final isConnected = appState.isConnected;
    final isDemo = appState.isDemo;
    final activeCount = _slotEnabled.where((e) => e).length;

    Color badgeColor = Colors.grey;
    String badgeText = 'OFFLINE';
    if (isConnected) {
      badgeColor = HbkgColors.greenLive;
      badgeText = 'SLM ONLINE';
    } else if (isDemo) {
      badgeColor = HbkgColors.amberWarning;
      badgeText = 'DEMO STUDIO';
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: badgeColor.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                  child: Icon(Icons.tune, color: Theme.of(context).colorScheme.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hardware Metadata Slots',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '9 Web-XI Tags Stored Inside Instrument',
                        style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: badgeColor),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: badgeColor),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // MetadataAll Switch Tile
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Prompt on Measurement Stop',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                        ),
                        Text(
                          'MetadataAll: Prompts operator on device LCD',
                          style: TextStyle(fontSize: 10.5, color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _masterMetadataAll,
                    onChanged: (val) {
                      setState(() => _masterMetadataAll = val);
                      appState.setMetadataAll(val);
                    },
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Row 1: Active Slot count and Template Library picker button
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$activeCount of 9 Active',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                const Spacer(),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                  ),
                  icon: const Icon(Icons.auto_awesome, size: 14),
                  label: const Text('Templates', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  onPressed: () => _showTemplatePickerSheet(context),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Row 2: Fetch and Push All Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                    ),
                    icon: const Icon(Icons.download, size: 14),
                    label: const Text('Fetch', style: TextStyle(fontSize: 11)),
                    onPressed: _isSyncing ? null : () => _fetchFromSlm(appState),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                    ),
                    icon: _isSyncing
                        ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.upload, size: 14),
                    label: const Text('Push All', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    onPressed: _isSyncing ? null : () => _pushToSlm(appState),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 2. MOBILE SLOT CARD (SLOTS 1 TO 9)
  // ==========================================
  Widget _buildMobileSlotCard(BuildContext context, int slot, AppState appState, bool isDark) {
    final idx = slot - 1;
    final enabled = _slotEnabled[idx];
    final type = _slotTypes[idx];

    final primaryColor = Theme.of(context).colorScheme.primary;

    return Card(
      elevation: enabled ? 1.5 : 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: enabled
              ? (isDark ? Colors.white24 : const Color(0xFFCBD5E1))
              : (isDark ? Colors.white10 : Colors.grey.shade300),
          width: enabled ? 1.2 : 0.8,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Row: Slot Badge, Name, Field Template Menu, Enabled Switch
            Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: enabled ? primaryColor : Colors.grey,
                  child: Text(
                    '$slot',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Slot $slot: ${_nameControllers[idx].text.isEmpty ? "Field $slot" : _nameControllers[idx].text}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: enabled ? null : Colors.grey,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                PopupMenuButton<SingleFieldTemplate>(
                  tooltip: 'Import Field Template into Slot $slot',
                  icon: const Icon(Icons.playlist_add, size: 18),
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
                Switch(
                  value: enabled,
                  onChanged: (val) => setState(() => _slotEnabled[idx] = val),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),

            if (enabled) ...[
              const Divider(height: 14),

              // Field Label & Type Selector Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _nameControllers[idx],
                      style: const TextStyle(fontSize: 12.5),
                      decoration: const InputDecoration(
                        labelText: 'Field Label / Name',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      initialValue: type,
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextPrimary(context)),
                      decoration: const InputDecoration(
                        labelText: 'Data Type',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      ),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('Text')),
                        DropdownMenuItem(value: 1, child: Text('Picklist')),
                        DropdownMenuItem(value: 2, child: Text('Number')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _slotTypes[idx] = val);
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Value Editor based on Type
              if (type == 0) ...[
                TextField(
                  controller: _textControllers[idx],
                  style: const TextStyle(fontSize: 12.5),
                  decoration: InputDecoration(
                    labelText: slot == 1 ? 'GPS Coordinates (Lat, Long)' : 'Default / Active Text Value',
                    hintText: slot == 1 ? 'e.g. 6.900295, 79.926210' : 'Enter text tag',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                ),
                if (slot == 1) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        ),
                        icon: _isAcquiringGps
                            ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.gps_fixed, size: 13),
                        label: const Text('Get Device GPS Coordinates', style: TextStyle(fontSize: 11)),
                        onPressed: enabled && !_isAcquiringGps ? () => _acquireGpsLocation(appState) : null,
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                        ),
                        icon: const Icon(Icons.satellite_alt, size: 13, color: Colors.greenAccent),
                        label: const Text('Acquire SLM GPS', style: TextStyle(fontSize: 11)),
                        onPressed: enabled && !_isAcquiringGps ? () => _acquireSlmGpsLocation(appState) : null,
                      ),
                      Consumer<AppState>(
                        builder: (context, appState, _) {
                          if (appState.metadata.openStreetMapUrl == null) return const SizedBox();
                          return OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                            ),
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
                  style: const TextStyle(fontSize: 12.5),
                  decoration: const InputDecoration(
                    labelText: 'Default / Active Numeric Value',
                    hintText: 'e.g. 85.0',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
              ] else if (type == 1) ...[
                _buildMobilePicklistEditor(context, idx),
              ],
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 3. MOBILE PICKLIST EDITOR
  // ==========================================
  Widget _buildMobilePicklistEditor(BuildContext context, int idx) {
    final list = _slotPicklists[idx];
    final selIdx = _slotSelectedIndices[idx].clamp(0, list.isEmpty ? 0 : list.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Picklist Options (${list.length})',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
              ),
              icon: const Icon(Icons.add, size: 14),
              label: const Text('Add Option', style: TextStyle(fontSize: 11)),
              onPressed: () => _showAddPicklistDialog(context, idx),
            ),
          ],
        ),
        if (list.isEmpty)
          const Text(
            'No picklist items. Tap "+ Add Option" to add choices.',
            style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(list.length, (pIdx) {
              final isSelected = pIdx == selIdx;
              return ChoiceChip(
                label: Text(list[pIdx], style: const TextStyle(fontSize: 11)),
                selected: isSelected,
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _slotSelectedIndices[idx] = pIdx);
                  }
                },
              );
            }),
          ),
      ],
    );
  }

  void _showAddPicklistDialog(BuildContext context, int idx) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Add Picklist Option', style: TextStyle(fontSize: 15)),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'e.g. Traffic Road, Earmuffs Class 5'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final txt = controller.text.trim();
                if (txt.isNotEmpty) {
                  setState(() {
                    _slotPicklists[idx].add(txt);
                  });
                }
                Navigator.of(ctx).pop();
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }
}
