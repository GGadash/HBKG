import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/slm_file_item.dart';
import '../../../core/safety/safety_interlock.dart';
import '../../../core/services/marker_bkc_service.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';

/// Touch-optimized Mobile Device Files & SD Card Browser
/// Provides card-based browsing of physical SLM eMMC internal memory,
/// storage capacity gauges, 1-tap downloads, frequency analysis loading,
/// and project package archiving (.zip).
class MobileDeviceFilesView extends StatefulWidget {
  final VoidCallback? onNavigateToDemo;
  final VoidCallback? onNavigateToFrequency;

  const MobileDeviceFilesView({
    super.key,
    this.onNavigateToDemo,
    this.onNavigateToFrequency,
  });

  @override
  State<MobileDeviceFilesView> createState() => _MobileDeviceFilesViewState();
}

class _MobileDeviceFilesViewState extends State<MobileDeviceFilesView> {
  final Set<String> _selectedPaths = {};
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'All'; // 'All', 'Acoustic', 'Audio', 'Config'
  bool _isDownloadingBulk = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  Future<void> _downloadAsProjectPackage(AppState appState, List<SlmFileItem> allFiles) async {
    final selectedFiles = allFiles.where((f) => _selectedPaths.contains(f.path)).toList();
    if (selectedFiles.isEmpty) return;

    setState(() => _isDownloadingBulk = true);

    try {
      final archive = Archive();

      for (final item in selectedFiles) {
        final bytes = appState.isConnected
            ? await appState.webXiClient.downloadFile(item.path)
            : 'SIMULATED DEMO BKC DATA'.codeUnits;
        if (bytes != null) {
          archive.addFile(ArchiveFile(item.name, bytes.length, bytes));
        }
      }

      if (appState.markerEngine.markers.isNotEmpty) {
        final officialMarkersBkc = MarkerBkcService.generateMarkersBkc(
          markers: appState.markerEngine.markers,
          measurementStartTime: appState.liveData?.measurementStartTime ?? DateTime.now(),
        );
        archive.addFile(ArchiveFile('markers.bkc', officialMarkersBkc.length, officialMarkersBkc));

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
        final zipName = '${appState.fileNamePrefix}_ProjectPackage_$timestampStr.zip';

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
    final appState = context.watch<AppState>();
    final isConnected = appState.isConnected;
    final isDemo = appState.isDemo;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rawFiles = appState.slmFiles;

    // Apply search and filter
    final query = _searchController.text.trim().toLowerCase();
    final filteredFiles = rawFiles.where((file) {
      // Type filter
      if (_selectedFilter == 'Acoustic' &&
          !file.name.endsWith('.bkc') &&
          !file.name.endsWith('.bkz')) {
        return false;
      }
      if (_selectedFilter == 'Audio' && !file.name.endsWith('.wav')) {
        return false;
      }
      if (_selectedFilter == 'Config' &&
          !file.name.endsWith('.xml') &&
          !file.name.endsWith('.json')) {
        return false;
      }
      if (_selectedFilter == 'Selected' && !_selectedPaths.contains(file.path)) {
        return false;
      }

      // Query search
      if (query.isNotEmpty) {
        final matchName = file.name.toLowerCase().contains(query);
        final matchDate = (file.dateGroup ?? '').toLowerCase().contains(query);
        final matchType = file.fileType.toLowerCase().contains(query);
        if (!matchName && !matchDate && !matchType) return false;
      }

      return true;
    }).toList();

    // Group files by dateGroup
    final Map<String, List<SlmFileItem>> dateGroups = {};
    for (final file in filteredFiles) {
      final key = file.dateGroup ?? 'Other Dates';
      dateGroups.putIfAbsent(key, () => []).add(file);
    }

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
              children: [
                // 1. Storage Status Hero Card
                _buildStorageHeroCard(context, appState, rawFiles.length, isDark),

                const SizedBox(height: 12),

                // Offline Notice Banner (if offline)
                if (!isConnected && !isDemo)
                  _buildOfflineNoticeCard(context, isDark)
                else ...[
                  // 2. Search & Filter Bar
                  _buildSearchAndFilterRibbon(context, rawFiles),

                  const SizedBox(height: 12),

                  // 3. File Listing or Empty State
                  if (appState.isLoadingSlmFiles)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40.0),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 12),
                            Text('Querying SLM file system...', style: TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                    )
                  else if (filteredFiles.isEmpty)
                    _buildEmptyStateCard(context, rawFiles.isEmpty)
                  else
                    for (final dateKey in dateGroups.keys)
                      _buildDateGroupCard(context, dateKey, dateGroups[dateKey]!, appState, isDark),
                ],

                const SizedBox(height: 80), // Padding for floating multi-select bar
              ],
            ),
          ),
        ],
      ),
      bottomSheet: _selectedPaths.isNotEmpty
          ? _buildMultiSelectBottomBar(context, appState, rawFiles)
          : null,
    );
  }

  // ==========================================
  // 1. STORAGE HERO CARD
  // ==========================================
  Widget _buildStorageHeroCard(
      BuildContext context, AppState appState, int totalFileCount, bool isDark) {
    final isConnected = appState.isConnected;
    final isDemo = appState.isDemo;
    final storagePercent = isConnected
        ? appState.deviceInfo.storagePercent
        : (isDemo ? 88 : 0);

    Color capacityColor = HbkgColors.greenLive;
    if (storagePercent < 15) {
      capacityColor = HbkgColors.redOverload;
    } else if (storagePercent < 30) {
      capacityColor = HbkgColors.amberWarning;
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isConnected
              ? HbkgColors.greenLive.withValues(alpha: 0.3)
              : (isDemo ? HbkgColors.amberWarning.withValues(alpha: 0.3) : Colors.transparent),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: capacityColor.withValues(alpha: 0.15),
                  child: Icon(Icons.sd_storage_outlined, color: capacityColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isConnected
                            ? '${appState.deviceInfo.model} Internal Memory'
                            : (isDemo ? 'Virtual SLM Flash Memory' : 'SLM Internal Memory (Offline)'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isConnected || isDemo
                            ? 'eMMC High-Speed Flash • $storagePercent% Free Remaining'
                            : 'Connect instrument to access on-device records',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: HbkgColors.adaptiveTextSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  icon: appState.isLoadingSlmFiles
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh, size: 18),
                  tooltip: 'Refresh SLM Files',
                  onPressed: isConnected || isDemo
                      ? () => appState.refreshSlmFiles()
                      : null,
                ),
              ],
            ),

            if (isConnected || isDemo) ...[
              const SizedBox(height: 12),

              // Storage Capacity Progress Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (100 - storagePercent) / 100.0,
                  backgroundColor: isDark ? Colors.white12 : Colors.grey.shade300,
                  valueColor: AlwaysStoppedAnimation<Color>(capacityColor),
                  minHeight: 6,
                ),
              ),

              const SizedBox(height: 8),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '$totalFileCount measurement records on device',
                      style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$storagePercent% Storage Free',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: capacityColor,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // OFFLINE NOTICE CARD
  // ==========================================
  Widget _buildOfflineNoticeCard(BuildContext context, bool isDark) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(Icons.sensors_off_outlined, size: 36, color: HbkgColors.adaptiveTextSecondary(context)),
            const SizedBox(height: 10),
            const Text(
              'No Physical Instrument Connected',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'The Device Files view connects directly to the internal flash memory of an HBK 2255 or 2245 via Web-XI.\nConnect via Wi-Fi AP or explore simulated records in Demo Studio.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              icon: const Icon(Icons.science_outlined, size: 16),
              label: const Text('Try Demo Simulation Studio', style: TextStyle(fontSize: 12)),
              onPressed: () {
                final appState = context.read<AppState>();
                appState.activateDemoMode();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 2. SEARCH & FILTER RIBBON
  // ==========================================
  Widget _buildSearchAndFilterRibbon(BuildContext context, List<SlmFileItem> rawFiles) {
    final bkcCount = rawFiles.where((f) => f.name.endsWith('.bkc') || f.name.endsWith('.bkz')).length;
    final wavCount = rawFiles.where((f) => f.name.endsWith('.wav')).length;

    return Column(
      children: [
        // Search Input
        TextField(
          controller: _searchController,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Search files by name, date...',
            prefixIcon: const Icon(Icons.search, size: 18),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 16),
                    onPressed: () {
                      setState(() {
                        _searchController.clear();
                      });
                    },
                  )
                : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 8),

        // Filter Chips Row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: Text('All (${rawFiles.length})', style: const TextStyle(fontSize: 11)),
                selected: _selectedFilter == 'All',
                onSelected: (_) => setState(() => _selectedFilter = 'All'),
              ),
              const SizedBox(width: 6),
              FilterChip(
                avatar: const Icon(Icons.bar_chart, size: 14, color: HbkgColors.greenLive),
                label: Text('Acoustic ($bkcCount)', style: const TextStyle(fontSize: 11)),
                selected: _selectedFilter == 'Acoustic',
                onSelected: (_) => setState(() => _selectedFilter = 'Acoustic'),
              ),
              const SizedBox(width: 6),
              FilterChip(
                avatar: const Icon(Icons.audiotrack, size: 14, color: Colors.orangeAccent),
                label: Text('Audio ($wavCount)', style: const TextStyle(fontSize: 11)),
                selected: _selectedFilter == 'Audio',
                onSelected: (_) => setState(() => _selectedFilter = 'Audio'),
              ),
              if (_selectedPaths.isNotEmpty) ...[
                const SizedBox(width: 6),
                FilterChip(
                  avatar: const Icon(Icons.check_circle, size: 14, color: HbkgColors.blueSecondary),
                  label: Text('Selected (${_selectedPaths.length})', style: const TextStyle(fontSize: 11)),
                  selected: _selectedFilter == 'Selected',
                  onSelected: (_) => setState(() => _selectedFilter = 'Selected'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // 3. DATE GROUP CARD & FILE ITEMS
  // ==========================================
  Widget _buildDateGroupCard(BuildContext context, String dateKey, List<SlmFileItem> groupFiles,
      AppState appState, bool isDark) {
    final allSelected = groupFiles.every((f) => _selectedPaths.contains(f.path));
    final someSelected = groupFiles.any((f) => _selectedPaths.contains(f.path));

    final totalBytes = groupFiles.fold<int>(0, (sum, f) => sum + f.sizeBytes);
    String sizeStr;
    if (totalBytes < 1024 * 1024) {
      sizeStr = '${(totalBytes / 1024).toStringAsFixed(1)} KB';
    } else {
      sizeStr = '${(totalBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        key: ValueKey('mobile_group_${dateKey}_${_searchController.text.trim().isNotEmpty}'),
        initiallyExpanded: _searchController.text.trim().isNotEmpty,
        leading: Checkbox(
          value: allSelected ? true : (someSelected ? null : false),
          tristate: true,
          onChanged: (_) => _toggleDateGroup(groupFiles),
        ),
        title: Text(
          dateKey,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
        ),
        subtitle: Text(
          '${groupFiles.length} file(s) • Total: $sizeStr',
          style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
        ),
        children: groupFiles.map((file) {
          final isSelected = _selectedPaths.contains(file.path);

          IconData fileIcon = Icons.insert_drive_file_outlined;
          Color iconColor = Colors.grey;

          if (file.name.endsWith('.total.bkc')) {
            fileIcon = Icons.assessment;
            iconColor = Colors.cyanAccent;
          } else if (file.name.endsWith('.bkc') || file.name.endsWith('.bkz')) {
            fileIcon = Icons.bar_chart;
            iconColor = HbkgColors.greenLive;
          } else if (file.name.endsWith('.wav')) {
            fileIcon = Icons.audiotrack;
            iconColor = Colors.orangeAccent;
          }

          return ListTile(
            tileColor: isSelected ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08) : null,
            dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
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
                    radius: 16,
                    backgroundColor: iconColor.withValues(alpha: 0.15),
                    child: Icon(fileIcon, color: iconColor, size: 16),
                  ),
                ],
              ),
              title: Text(
                file.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 12),
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${file.durationString != null ? "Duration: ${file.durationString} • " : ""}Size: ${file.formattedSize}',
                style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Fast Download
                  IconButton(
                    icon: const Icon(Icons.download_outlined, size: 18),
                    tooltip: 'Download file',
                    onPressed: () => appState.downloadSlmFile(context, file),
                  ),
                  // Details sheet
                  IconButton(
                    icon: const Icon(Icons.more_vert, size: 18),
                    tooltip: 'File details & options',
                    onPressed: () => _showFileDetailsSheet(context, file, appState),
                  ),
                ],
              ),
              onTap: () => _showFileDetailsSheet(context, file, appState),
            );
        }).toList(),
      ),
    );
  }

  // ==========================================
  // EMPTY STATE CARD
  // ==========================================
  Widget _buildEmptyStateCard(BuildContext context, bool isCompletelyEmpty) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Icon(Icons.folder_open_outlined, size: 40, color: HbkgColors.adaptiveTextSecondary(context)),
            const SizedBox(height: 10),
            Text(
              isCompletelyEmpty ? 'No Measurement Files on SLM' : 'No Files Match Current Filter',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              isCompletelyEmpty
                  ? 'Internal memory contains no saved measurement records.'
                  : 'Try clearing your search query or switching filter tabs.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 4. FILE DETAILS & ACTIONS BOTTOM SHEET
  // ==========================================
  void _showFileDetailsSheet(BuildContext context, SlmFileItem file, AppState appState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final isAcoustic = file.name.endsWith('.bkc') ||
            file.name.endsWith('.bkz') ||
            file.name.endsWith('.json') ||
            file.name.endsWith('.csv');

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag pill
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade600,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: HbkgColors.greenLive.withValues(alpha: 0.15),
                    child: const Icon(Icons.description_outlined, color: HbkgColors.greenLive, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          file.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, fontFamily: 'monospace'),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          file.fileType,
                          style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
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

              const Divider(height: 20),

              // Metadata Table
              _buildDetailRow('Path', file.path),
              _buildDetailRow('Size', '${file.formattedSize} (${file.sizeBytes} bytes)'),
              _buildDetailRow('Modified', file.formattedDate),
              if (file.durationString != null) _buildDetailRow('Duration', file.durationString!),
              if (file.measurementIndex != null) _buildDetailRow('Index', '#${file.measurementIndex}'),

              const SizedBox(height: 16),

              // Action Buttons
              if (isAcoustic) ...[
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: HbkgColors.greenDark,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.show_chart, size: 18),
                    label: const Text('Analyze in Frequency Screen', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      final ok = await appState.loadSlmFileIntoFrequencyAnalysis(context, file);
                      if (ok && widget.onNavigateToFrequency != null) {
                        widget.onNavigateToFrequency!();
                      }
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],

              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.download_for_offline_outlined, size: 18),
                  label: const Text('Download to Device Storage', style: TextStyle(fontSize: 13)),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    appState.downloadSlmFile(context, file);
                  },
                ),
              ),

              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HbkgColors.redOverload,
                    side: const BorderSide(color: HbkgColors.redOverload),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete from SLM (Level 3)', style: TextStyle(fontSize: 13)),
                  onPressed: () async {
                    Navigator.of(ctx).pop();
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
              ),

              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 5. MULTI-SELECTION BOTTOM BAR
  // ==========================================
  Widget _buildMultiSelectBottomBar(
      BuildContext context, AppState appState, List<SlmFileItem> allFiles) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_selectedPaths.length} Selected',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _selectedPaths.clear()),
                    child: const Text(
                      'Clear Selection',
                      style: TextStyle(fontSize: 11, color: Colors.grey, decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
              icon: _isDownloadingBulk
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.download, size: 16),
              label: const Text('Download', style: TextStyle(fontSize: 12)),
              onPressed: _isDownloadingBulk ? null : () => _downloadSelectedFiles(appState, allFiles),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
              icon: const Icon(Icons.archive_outlined, size: 16),
              label: const Text('Export .ZIP', style: TextStyle(fontSize: 12)),
              onPressed: _isDownloadingBulk ? null : () => _downloadAsProjectPackage(appState, allFiles),
            ),
          ],
        ),
      ),
    );
  }
}
