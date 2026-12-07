import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_state.dart';
import '../../core/models/app_metadata.dart';
import '../../theme/hbkg_style.dart';
import '../common/slm_gps_status_badge.dart';

/// Interactive modal dialog for viewing, editing, and synchronizing SLM metadata,
/// GPS geolocation, and field visibility toggles.
void showMetadataDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => const _MetadataDialogContent(),
  );
}

class _MetadataDialogContent extends StatefulWidget {
  const _MetadataDialogContent();

  @override
  State<_MetadataDialogContent> createState() => _MetadataDialogContentState();
}

class _MetadataDialogContentState extends State<_MetadataDialogContent> {
  late TextEditingController _pointController;
  late TextEditingController _locationController;
  late TextEditingController _projectController;
  late TextEditingController _operatorController;
  late TextEditingController _clientController;
  late TextEditingController _notesController;
  late TextEditingController _weatherController;
  late TextEditingController _jobIdController;

  late TextEditingController _latController;
  late TextEditingController _lonController;
  late TextEditingController _altController;

  bool _metadataAll = true;
  bool _isSyncing = false;
  bool _isAcquiringGps = false;

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    final meta = appState.metadata;

    _pointController = TextEditingController(text: meta.point);
    _locationController = TextEditingController(text: meta.location);
    _projectController = TextEditingController(text: meta.project);
    _operatorController = TextEditingController(text: meta.operator);
    _clientController = TextEditingController(text: meta.client);
    _notesController = TextEditingController(text: meta.notes);
    _weatherController = TextEditingController(text: meta.weather);
    _jobIdController = TextEditingController(text: meta.jobId);

    _latController = TextEditingController(text: meta.latitude?.toStringAsFixed(6) ?? '');
    _lonController = TextEditingController(text: meta.longitude?.toStringAsFixed(6) ?? '');
    _altController = TextEditingController(text: meta.altitude?.toStringAsFixed(1) ?? '');
    _metadataAll = meta.metadataAll;
  }

  @override
  void dispose() {
    _pointController.dispose();
    _locationController.dispose();
    _projectController.dispose();
    _operatorController.dispose();
    _clientController.dispose();
    _notesController.dispose();
    _weatherController.dispose();
    _jobIdController.dispose();
    _latController.dispose();
    _lonController.dispose();
    _altController.dispose();
    super.dispose();
  }

  AppMetadata _buildCurrentMetadata(AppState appState) {
    final lat = double.tryParse(_latController.text.trim());
    final lon = double.tryParse(_lonController.text.trim());
    final alt = double.tryParse(_altController.text.trim());

    return appState.metadata.copyWith(
      point: _pointController.text.trim(),
      location: _locationController.text.trim(),
      project: _projectController.text.trim(),
      operator: _operatorController.text.trim(),
      client: _clientController.text.trim(),
      notes: _notesController.text.trim(),
      weather: _weatherController.text.trim(),
      jobId: _jobIdController.text.trim(),
      latitude: lat,
      longitude: lon,
      altitude: alt,
      metadataAll: _metadataAll,
      clearGps: lat == null || lon == null,
    );
  }

  Future<void> _saveLocal(AppState appState) async {
    final updated = _buildCurrentMetadata(appState);
    await appState.updateMetadata(updated);
  }

  Future<void> _pushToSlm(AppState appState) async {
    setState(() => _isSyncing = true);
    await _saveLocal(appState);
    final success = await appState.pushMetadataToSlm();
    setState(() => _isSyncing = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Metadata pushed to physical SLM! Values appear on the SLM screen prompt upon measurement stop (press OK on device to save).'
                : 'Failed to push metadata. Verify instrument connection.',
          ),
          backgroundColor: success ? HbkgColors.greenDark : Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _pullFromSlm(AppState appState) async {
    setState(() => _isSyncing = true);
    final success = await appState.fetchMetadataFromSlm();
    setState(() => _isSyncing = false);

    if (mounted) {
      if (success) {
        final meta = appState.metadata;
        _projectController.text = meta.project;
        _operatorController.text = meta.operator;
        _locationController.text = meta.location;
        _clientController.text = meta.client;
        _notesController.text = meta.notes;
        _weatherController.text = meta.weather;
        _jobIdController.text = meta.jobId;
        _latController.text = meta.latitude?.toStringAsFixed(6) ?? '';
        _lonController.text = meta.longitude?.toStringAsFixed(6) ?? '';
        _altController.text = meta.altitude?.toStringAsFixed(1) ?? '';
        setState(() => _metadataAll = meta.metadataAll);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hardware metadata refreshed from physical SLM!'),
            backgroundColor: HbkgColors.greenDark,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to read metadata from SLM. Is device connected?'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _acquireLocation(AppState appState) async {
    setState(() => _isAcquiringGps = true);
    final success = await appState.acquireGpsLocation();
    setState(() => _isAcquiringGps = false);

    if (mounted) {
      if (success && appState.metadata.latitude != null) {
        _latController.text = appState.metadata.latitude!.toStringAsFixed(6);
        _lonController.text = appState.metadata.longitude!.toStringAsFixed(6);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Acquired Host (Mobile/PC) Location: ${appState.metadata.gpsFormatted}'),
            backgroundColor: HbkgColors.greenDark,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to acquire host location automatically (Wi-Fi/GPS provider unreachable). You can use "Push Default HQ Location" or enter coordinates manually.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _acquireSlmGps(AppState appState) async {
    if (!appState.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('SLM is offline. Connect instrument to acquire its internal GPS.'), backgroundColor: Colors.orange),
      );
      return;
    }
    setState(() => _isAcquiringGps = true);
    await appState.refreshSlmGpsStatus();
    setState(() => _isAcquiringGps = false);

    final about = appState.slmAboutData;
    if (about != null && about.hasValidGps) {
      _latController.text = about.latitude!.toStringAsFixed(6);
      _lonController.text = about.longitude!.toStringAsFixed(6);
      if (about.altitude != null && about.altitude! > -1e+300) {
        _altController.text = about.altitude!.toStringAsFixed(1);
      }
      await appState.updateMetadata(appState.metadata.copyWith(
        latitude: about.latitude,
        longitude: about.longitude,
        altitude: about.altitude,
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Acquired SLM GPS: ${about.formattedLatitude}, ${about.formattedLongitude} (${about.formattedPrecision})'),
            backgroundColor: HbkgColors.greenDark,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('SLM has not acquired a valid satellite fix yet (Sequences 141 & 142 empty).'),
            backgroundColor: Colors.amber,
          ),
        );
      }
    }
  }

  Future<void> _pushDefaultHqLocation(AppState appState) async {
    const defaultLat = 6.900295;
    const defaultLon = 79.926210;
    _latController.text = defaultLat.toStringAsFixed(6);
    _lonController.text = defaultLon.toStringAsFixed(6);
    await appState.setGpsCoordinates(latitude: defaultLat, longitude: defaultLon);
    if (appState.isConnected) {
      final ok = await appState.pushGpsToSlm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ok
                ? 'Default HQ Location (6.900295, 79.926210) applied and pushed to SLM!'
                : 'Default HQ Location (6.900295, 79.926210) applied locally. Instrument sync failed.'),
            backgroundColor: ok ? HbkgColors.greenDark : Colors.orange,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Default HQ Location (6.900295, 79.926210) applied locally.'),
            backgroundColor: HbkgColors.greenDark,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final meta = appState.metadata;
    final theme = Theme.of(context);
    final isConnected = appState.isConnected;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.assignment_outlined, color: HbkgColors.greenLive),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Metadata & Geolocation Hub',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Configure SLM 9-slot metadata, GPS coordinates, and display parameter toggles',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.normal, color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const SlmGpsStatusBadge(),
          if (_isSyncing) ...[
            const SizedBox(width: 8),
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ],
      ),
      content: SizedBox(
        width: 680,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Hardware Sync Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isConnected
                      ? HbkgColors.greenLive.withValues(alpha: 0.08)
                      : Colors.white.withValues(alpha: 0.04),
                  border: Border.all(
                    color: isConnected ? HbkgColors.greenLive.withValues(alpha: 0.3) : Colors.white12,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      isConnected ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                      size: 18,
                      color: isConnected ? HbkgColors.greenLive : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isConnected
                            ? 'Connected to SLM (${appState.deviceInfo.model}, SN: ${appState.deviceInfo.serialNumber}). Sync active.'
                            : 'Instrument offline. Changes will be saved locally in HBKG Studio.',
                        style: TextStyle(
                          fontSize: 11,
                          color: HbkgColors.adaptiveTextSecondary(context),
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                      icon: const Icon(Icons.download, size: 14),
                      label: const Text('Fetch from SLM', style: TextStyle(fontSize: 11)),
                      onPressed: isConnected && !_isSyncing ? () => _pullFromSlm(appState) : null,
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        backgroundColor: HbkgColors.greenDark,
                      ),
                      icon: const Icon(Icons.upload, size: 14),
                      label: const Text('Push to SLM', style: TextStyle(fontSize: 11)),
                      onPressed: isConnected && !_isSyncing ? () => _pushToSlm(appState) : null,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 2. Metadata Parameter Visibility Selector
              const Text(
                'DISPLAY & EXPORT PARAMETER SELECTOR',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.8),
              ),
              const SizedBox(height: 4),
              Text(
                'Select which metadata fields to display in Live Dashboard, Data Table, and export headers:',
                style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: MetadataField.values.map((field) {
                  final isSelected = meta.selectedFields.contains(field);
                  return FilterChip(
                    label: Text('${field.icon} ${field.label}', style: const TextStyle(fontSize: 11)),
                    selected: isSelected,
                    onSelected: (_) => appState.toggleMetadataField(field),
                  );
                }).toList(),
              ),

              const Divider(height: 28),

              // 3. Project & Measurement Slots (SLM Metadata 1–8)
              const Text(
                'SLM HARDWARE METADATA SLOTS (SLOTS 1–8)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.8),
              ),
              const SizedBox(height: 10),

              // Slot 1: GPS Location
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withValues(alpha: 0.03)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark ? Colors.white12 : const Color(0xFFCBD5E1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.satellite_alt_rounded, size: 16, color: Colors.blueAccent),
                            SizedBox(width: 8),
                            Text(
                              'Slot 1: GPS Location (Coordinates & Elevation)',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        if (meta.latitude != null)
                          TextButton.icon(
                            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                            icon: const Icon(Icons.map_outlined, size: 13),
                            label: const Text('View on Map', style: TextStyle(fontSize: 11)),
                            onPressed: () async {
                              final url = meta.openStreetMapUrl;
                              if (url != null) {
                                final uri = Uri.parse(url);
                                if (await canLaunchUrl(uri)) launchUrl(uri);
                              }
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _latController,
                            decoration: const InputDecoration(
                              labelText: 'Latitude (°)',
                              hintText: 'e.g. 6.900295',
                              prefixIcon: Icon(Icons.my_location, size: 16),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _lonController,
                            decoration: const InputDecoration(
                              labelText: 'Longitude (°)',
                              hintText: 'e.g. 79.926210',
                              prefixIcon: Icon(Icons.my_location, size: 16),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: _altController,
                            decoration: const InputDecoration(
                              labelText: 'Altitude (m)',
                              hintText: '15.0',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: theme.colorScheme.primary,
                          ),
                          icon: _isAcquiringGps
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.smartphone, size: 13),
                          label: const Text('Acquire Host (Mobile/PC) GPS', style: TextStyle(fontSize: 11)),
                          onPressed: _isAcquiringGps ? null : () => _acquireLocation(appState),
                        ),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.satellite_alt, size: 13, color: Colors.greenAccent),
                          label: const Text('Acquire SLM GPS', style: TextStyle(fontSize: 11)),
                          onPressed: _isAcquiringGps ? null : () => _acquireSlmGps(appState),
                        ),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.business_outlined, size: 13),
                          label: const Text('Push Default HQ Location', style: TextStyle(fontSize: 11)),
                          onPressed: () => _pushDefaultHqLocation(appState),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.clear, size: 13),
                          label: const Text('Clear Coordinates', style: TextStyle(fontSize: 11)),
                          onPressed: () {
                            _latController.clear();
                            _lonController.clear();
                            _altController.clear();
                            appState.clearGpsCoordinates();
                          },
                        ),
                        if (isConnected)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              foregroundColor: HbkgColors.greenLive,
                            ),
                            icon: const Icon(Icons.send, size: 13),
                            label: const Text('Push GPS to Slot 1', style: TextStyle(fontSize: 11)),
                            onPressed: () async {
                              final scaffoldMessenger = ScaffoldMessenger.of(context);
                              final lat = double.tryParse(_latController.text.trim());
                              final lon = double.tryParse(_lonController.text.trim());
                              if (lat != null && lon != null) {
                                await appState.setGpsCoordinates(latitude: lat, longitude: lon);
                                final ok = await appState.pushGpsToSlm();
                                scaffoldMessenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok ? 'GPS coordinates pushed to SLM Slot 1!' : 'Failed to push GPS to SLM.',
                                    ),
                                    backgroundColor: ok ? HbkgColors.greenDark : Colors.redAccent,
                                  ),
                                );
                              }
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pointController,
                      decoration: const InputDecoration(
                        labelText: 'Point (Slot 2)',
                        hintText: 'e.g. Point',
                        prefixIcon: Icon(Icons.gps_fixed, size: 18),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Site / Location (Slot 3)',
                        hintText: 'e.g. Industry Name',
                        prefixIcon: Icon(Icons.place_outlined, size: 18),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _projectController,
                      decoration: const InputDecoration(
                        labelText: 'Project Name (Slot 4)',
                        hintText: 'e.g. Industry Name / Date',
                        prefixIcon: Icon(Icons.folder_open, size: 18),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _operatorController,
                      decoration: const InputDecoration(
                        labelText: 'Operator / Engineer (Slot 5)',
                        hintText: 'e.g. CEA',
                        prefixIcon: Icon(Icons.person_outline, size: 18),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _clientController,
                      decoration: const InputDecoration(
                        labelText: 'Client / Sponsor (Slot 6)',
                        hintText: 'e.g. Industry',
                        prefixIcon: Icon(Icons.business_outlined, size: 18),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _notesController,
                      decoration: const InputDecoration(
                        labelText: 'Notes / Survey (Slot 7)',
                        hintText: 'Acoustic survey observations...',
                        prefixIcon: Icon(Icons.notes, size: 18),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _weatherController,
                      decoration: const InputDecoration(
                        labelText: 'Weather & Wind (Slot 8)',
                        hintText: 'e.g. Clear, 24°C, 1.2 m/s Wind',
                        prefixIcon: Icon(Icons.wb_sunny_outlined, size: 18),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _jobIdController,
                      decoration: const InputDecoration(
                        labelText: 'Job / File Reference (Slot 8)',
                        hintText: 'e.g. JOB-2026-001',
                        prefixIcon: Icon(Icons.receipt_long_outlined, size: 18),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('SLM Hardware Prompt (MetadataAll)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                subtitle: Text(
                  'When enabled, stopping a measurement on the physical instrument opens the metadata screen on the SLM display.',
                  style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                ),
                value: _metadataAll,
                onChanged: (val) => setState(() => _metadataAll = val),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: HbkgColors.greenDark),
          onPressed: () async {
            final navigator = Navigator.of(context);
            await _saveLocal(appState);
            navigator.pop();
          },
          child: const Text('Save & Apply'),
        ),
      ],
    );
  }
}
