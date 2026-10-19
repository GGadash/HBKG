import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/slm_file_item.dart';
import '../../core/safety/safety_interlock.dart';
import '../../core/utils/storage_service.dart';
import '../../theme/hbkg_style.dart';
import 'widgets/mobile_device_files_view.dart';

class DeviceFilesScreen extends StatefulWidget {
  final VoidCallback? onNavigateToDemo;
  final VoidCallback? onNavigateToFrequency;

  const DeviceFilesScreen({
    super.key,
    this.onNavigateToDemo,
    this.onNavigateToFrequency,
  });

  @override
  State<DeviceFilesScreen> createState() => _DeviceFilesScreenState();
}

class _DeviceFilesScreenState extends State<DeviceFilesScreen> {
  final Set<String> _selectedPaths = {};
  bool _isDownloadingBulk = false;

  void _toggleSelectAll(List<SlmFileItem> allFiles) {
    setState(() {
      if (_selectedPaths.length == allFiles.length) {
        _selectedPaths.clear();
      } else {
        _selectedPaths.addAll(allFiles.map((f) => f.path));
      }
    });
  }

  void _toggleDateGroup(List<SlmFileItem> groupFiles) {
    setState(() {
      final allSelected = groupFiles.every((f) => _selectedPaths.contains(f.path));
      if (allSelected) {
        for (final f in groupFiles) {
          _selectedPaths.remove(f.path);
        }
      } else {
        for (final f in groupFiles) {
          _selectedPaths.add(f.path);
        }
      }
    });
  }

  Future<void> _downloadSelectedFiles(AppState appState, List<SlmFileItem> allFiles) async {
    final selectedFiles = allFiles.where((f) => _selectedPaths.contains(f.path)).toList();
    if (selectedFiles.isEmpty) return;

    setState(() => _isDownloadingBulk = true);
    int successCount = 0;

    for (final item in selectedFiles) {
      final ok = await appState.downloadSlmFile(context, item);
      if (ok) successCount++;
    }

    setState(() => _isDownloadingBulk = false);

    if (mounted) {
      StorageService.showNotification(
        context,
        'Downloaded $successCount of ${selectedFiles.length} files to Working Folder.',
        color: successCount == selectedFiles.length ? HbkgColors.greenDark : HbkgColors.amberWarning,
      );
    }
  }

  Future<void> _downloadAsProjectPackage(AppState appState, List<SlmFileItem> allFiles, {String format = 'enp'}) async {
    final selectedFiles = allFiles.where((f) => _selectedPaths.contains(f.path)).toList();
    if (selectedFiles.isEmpty) return;

    setState(() => _isDownloadingBulk = true);

    try {
      final archive = Archive();

      for (final item in selectedFiles) {
        final bytes = await appState.webXiClient.downloadFile(item.path);
        if (bytes != null) {
          archive.addFile(ArchiveFile(item.name, bytes.length, bytes));
        }
      }

      // Also include active acoustic markers sidecar if available
      if (appState.markerEngine.markers.isNotEmpty) {
        final markerCsv = [
          'Category,Label,StartTimestamp,EndTimestamp,DurationSeconds,IsAutoFlagged',
          ...appState.markerEngine.markers.map((m) => m.toCsvRow()),
        ].join('\n');
        final markerBytes = markerCsv.codeUnits;
        archive.addFile(ArchiveFile('measurement.markers.csv', markerBytes.length, markerBytes));
      }

      final zipEncoder = ZipEncoder();
      final zippedBytes = zipEncoder.encode(archive);

      if (zippedBytes != null && mounted) {
        final timestampStr = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
        final ext = format.toLowerCase();
        final zipName = '${appState.fileNamePrefix}_ProjectPackage_$timestampStr.$ext';

        await StorageService.saveFile(
          context: context,
          appState: appState,
          fileName: zipName,
          bytes: zippedBytes,
          subFolder: 'Project_Packages',
        );
      }
    } catch (e) {
      if (mounted) {
        StorageService.showNotification(
          context,
          'Failed to package project: $e',
          color: HbkgColors.redOverload,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloadingBulk = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < AppConstants.mobileBreakpoint ||
            (constraints.maxHeight < 500 && constraints.maxWidth < AppConstants.desktopBreakpoint);
        if (isMobile) {
          return MobileDeviceFilesView(
            onNavigateToDemo: widget.onNavigateToDemo,
            onNavigateToFrequency: widget.onNavigateToFrequency,
          );
        }
        return _buildDesktopLayout(context);
      },
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    final appState = context.watch<AppState>();
    final isConnected = appState.isConnected;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final List<SlmFileItem> slmFiles = appState.slmFiles;

    // Group files by dateGroup (e.g. "2026-10-11")
    final Map<String, List<SlmFileItem>> dateGroups = {};
    for (final file in slmFiles) {
      final key = file.dateGroup ?? 'Other Dates';
      dateGroups.putIfAbsent(key, () => []).add(file);
    }

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isConnected) ...[
              // Informative banner when physical SLM is offline
              Card(
                color: isDark ? const Color(0xFF1E2433) : const Color(0xFFF1F5F9),
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                    width: 1.2,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                            radius: 20,
                            child: Icon(
                              Icons.sensors_off_outlined,
                              color: isDark ? Colors.white70 : const Color(0xFF475569),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Physical Instrument Offline',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'The Device Files view connects directly to the internal flash / eMMC memory of a physical Sound Level Meter (HBK 2255 / 2245). No physical instrument is currently connected.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: HbkgColors.adaptiveTextSecondary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Text(
                        'To view, explore, or generate simulated measurement files, visit the isolated Demo Studio. Simulated records are segregated to prevent confusion with official acoustic calibration data.',
                        style: TextStyle(
                          fontSize: 12,
                          color: HbkgColors.adaptiveTextSecondary(context),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: HbkgColors.amberWarning,
                              foregroundColor: Colors.black,
                            ),
                            icon: const Icon(Icons.science, size: 18),
                            label: const Text(
                              'Open Demo Simulation Studio',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            onPressed: widget.onNavigateToDemo,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Physical Storage Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isConnected
                              ? '${appState.deviceInfo.model} Internal Memory'
                              : 'SLM Internal Memory (Offline)',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isConnected
                              ? 'Storage: ${appState.deviceInfo.storagePercent}% remaining (Internal eMMC High-Speed Flash) • ${slmFiles.length} files across ${dateGroups.length} dates'
                              : 'Hardware storage status unavailable while offline.',
                          style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (slmFiles.isNotEmpty) ...[
                          OutlinedButton.icon(
                            icon: Icon(
                              _selectedPaths.length == slmFiles.length ? Icons.deselect : Icons.select_all,
                              size: 16,
                            ),
                            label: Text(
                              _selectedPaths.length == slmFiles.length ? 'Deselect All' : 'Select All',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () => _toggleSelectAll(slmFiles),
                          ),
                          if (_selectedPaths.isNotEmpty) ...[
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary,
                              ),
                              icon: _isDownloadingBulk
                                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.download, size: 16),
                              label: Text('Download Selected (${_selectedPaths.length})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              onPressed: _isDownloadingBulk ? null : () => _downloadSelectedFiles(appState, slmFiles),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Select Project Package format (.zip)',
                              onSelected: (fmt) {
                                if (fmt == 'enp' || fmt == 'np') {
                                  StorageService.showNotification(
                                    context,
                                    'Proprietary .${fmt.toUpperCase()} 7-Zip project export is not implemented yet. Please use .ZIP Compressed Archive to package instrument files.',
                                    icon: Icons.info_outline,
                                    color: HbkgColors.amberWarning,
                                    duration: const Duration(seconds: 5),
                                  );
                                  return;
                                }
                                _downloadAsProjectPackage(appState, slmFiles, format: fmt);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: HbkgColors.purpleTertiary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.archive_outlined, size: 16, color: Colors.white),
                                    SizedBox(width: 6),
                                    Text(
                                      'Export Package (.zip / .enp / .np)',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                                    ),
                                    SizedBox(width: 4),
                                    Icon(Icons.arrow_drop_down, size: 16, color: Colors.white70),
                                  ],
                                ),
                              ),
                              itemBuilder: (ctx) => [
                                const PopupMenuItem(
                                  value: 'zip',
                                  child: Row(
                                    children: [
                                      Icon(Icons.archive, color: Colors.greenAccent, size: 16),
                                      SizedBox(width: 8),
                                      Text('.ZIP Compressed Archive (Standard)'),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'enp',
                                  child: Row(
                                    children: [
                                      Icon(Icons.folder_zip_outlined, color: Colors.white38, size: 16),
                                      SizedBox(width: 8),
                                      Text('.ENP Project (Not Implemented)', style: TextStyle(color: Colors.white38)),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'np',
                                  child: Row(
                                    children: [
                                      Icon(Icons.folder_zip_outlined, color: Colors.white38, size: 16),
                                      SizedBox(width: 8),
                                      Text('.NP Project (Not Implemented)', style: TextStyle(color: Colors.white38)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                        FilledButton.icon(
                          icon: appState.isLoadingSlmFiles
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.refresh, size: 18),
                          label: const Text('Refresh SLM Files'),
                          onPressed: isConnected && !appState.isLoadingSlmFiles
                              ? () async {
                                  await appState.refreshSlmFiles();
                                  if (context.mounted) {
                                    StorageService.showNotification(
                                      context,
                                      'Found ${appState.slmFiles.length} files in physical instrument memory.',
                                    );
                                  }
                                }
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // File Listing with Date Grouping Accordion
            Expanded(
              child: Card(
                child: !isConnected
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.folder_off_outlined,
                                size: 48,
                                color: HbkgColors.adaptiveTextSecondary(context),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'No Physical Instrument Connected',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Connect an HBK 2255 or 2245 via USB, Wi-Fi, or Ethernet to view on-device files.\nFor offline testing, switch to the Demo Studio.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: HbkgColors.adaptiveTextSecondary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : appState.isLoadingSlmFiles
                        ? const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 14),
                                Text('Querying Web-XI file system...'),
                              ],
                            ),
                          )
                        : slmFiles.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.folder_open_outlined,
                                        size: 48,
                                        color: HbkgColors.adaptiveTextSecondary(context),
                                      ),
                                      const SizedBox(height: 12),
                                      const Text(
                                        'No Measurement Files Found',
                                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        appState.slmFilesError ?? 'No files currently stored in SLM internal memory. Tap Refresh to re-scan.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: HbkgColors.adaptiveTextSecondary(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : ListView.builder(
                                itemCount: dateGroups.length,
                                itemBuilder: (ctx, idx) {
                                  final dateKey = dateGroups.keys.elementAt(idx);
                                  final filesInDate = dateGroups[dateKey]!;
                                  final allDateSelected = filesInDate.every((f) => _selectedPaths.contains(f.path));
                                  final someDateSelected = filesInDate.any((f) => _selectedPaths.contains(f.path));

                                  return ExpansionTile(
                                    initiallyExpanded: idx == 0,
                                    leading: Checkbox(
                                      value: allDateSelected ? true : (someDateSelected ? null : false),
                                      tristate: true,
                                      onChanged: (_) => _toggleDateGroup(filesInDate),
                                    ),
                                    title: Text(
                                      'Date: $dateKey',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    subtitle: Text(
                                      '${filesInDate.length} file(s) • Total: ${_formatTotalBytes(filesInDate)}',
                                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                                    ),
                                    children: filesInDate.map((file) {
                                      final isSelected = _selectedPaths.contains(file.path);

                                      return Container(
                                        color: isSelected ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08) : null,
                                        child: ListTile(
                                          leading: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Checkbox(
                                                value: isSelected,
                                                onChanged: (val) {
                                                  setState(() {
                                                    if (val == true) {
                                                      _selectedPaths.add(file.path);
                                                    } else {
                                                      _selectedPaths.remove(file.path);
                                                    }
                                                  });
                                                },
                                              ),
                                              CircleAvatar(
                                                backgroundColor: isDark ? HbkgColors.darkBorder : const Color(0xFFE2E8F0),
                                                child: Icon(
                                                  file.name.endsWith('.wav')
                                                      ? Icons.audiotrack
                                                      : (file.name.endsWith('.total.bkc') ? Icons.assessment : Icons.folder_zip_outlined),
                                                  color: file.name.endsWith('.total.bkc') ? Colors.cyanAccent : HbkgColors.greenLive,
                                                ),
                                              ),
                                            ],
                                          ),
                                          title: Text(
                                            file.name,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13),
                                          ),
                                          subtitle: Text(
                                            '${file.durationString != null ? "Duration: ${file.durationString} • " : ""}Size: ${file.formattedSize} • ${file.fileType}',
                                            style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                                          ),
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (file.name.endsWith('.bkc') ||
                                                  file.name.endsWith('.bkz') ||
                                                  file.name.endsWith('.json') ||
                                                  file.name.endsWith('.csv'))
                                                IconButton(
                                                  icon: const Icon(Icons.show_chart, color: HbkgColors.greenLive),
                                                  tooltip: 'Load into Frequency Analysis',
                                                  onPressed: () async {
                                                    final ok = await appState.loadSlmFileIntoFrequencyAnalysis(context, file);
                                                    if (ok && widget.onNavigateToFrequency != null) {
                                                      widget.onNavigateToFrequency!();
                                                    }
                                                  },
                                                ),
                                              IconButton(
                                                icon: const Icon(Icons.download_for_offline_outlined),
                                                tooltip: 'Download file to Working Folder',
                                                onPressed: () => appState.downloadSlmFile(context, file),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.delete_outline, color: HbkgColors.redOverload),
                                                tooltip: 'Delete from SLM (Level 3 Confirmation)',
                                                onPressed: () async {
                                                  final approved = await SafetyInterlock.confirmAction(
                                                    context: context,
                                                    actionName: 'Delete File from SLM',
                                                    description: 'Permanently remove ${file.name} from instrument internal memory.',
                                                    level: SafetyLevel.level3Consequential,
                                                  );
                                                  if (approved && context.mounted) {
                                                    final ok = await appState.deleteSlmFile(file);
                                                    if (context.mounted) {
                                                      StorageService.showNotification(
                                                        context,
                                                        ok ? 'Deleted ${file.name} from instrument.' : 'Failed to delete ${file.name}',
                                                        isError: !ok,
                                                        color: ok ? HbkgColors.greenDark : HbkgColors.redOverload,
                                                      );
                                                    }
                                                  }
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTotalBytes(List<SlmFileItem> files) {
    final total = files.fold<int>(0, (sum, f) => sum + f.sizeBytes);
    if (total < 1024) return '$total B';
    if (total < 1024 * 1024) return '${(total / 1024).toStringAsFixed(1)} KB';
    return '${(total / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
