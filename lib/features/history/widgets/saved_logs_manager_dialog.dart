import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/models/time_history_models.dart';
import '../../../core/services/time_history_service.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';

class SavedLogsManagerDialog extends StatefulWidget {
  final ValueChanged<List<TimeHistoryPoint>> onLoadLog;

  const SavedLogsManagerDialog({
    super.key,
    required this.onLoadLog,
  });

  @override
  State<SavedLogsManagerDialog> createState() => _SavedLogsManagerDialogState();
}

class _SavedLogsManagerDialogState extends State<SavedLogsManagerDialog> {
  bool _isLoading = true;
  List<SavedTimeHistoryLogItem> _logs = [];
  final Set<String> _selectedFilePaths = {};
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _refreshLogs();
  }

  Future<void> _refreshLogs() async {
    setState(() => _isLoading = true);
    final appState = context.read<AppState>();
    final list = await TimeHistoryService.listSavedLogs(appState);
    if (mounted) {
      setState(() {
        _logs = list;
        _isLoading = false;
        _selectedFilePaths.clear();
      });
    }
  }

  Map<String, List<SavedTimeHistoryLogItem>> _groupLogsByDate(List<SavedTimeHistoryLogItem> items) {
    final Map<String, List<SavedTimeHistoryLogItem>> groups = {};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (final item in items) {
      final d = DateTime(item.sessionDate.year, item.sessionDate.month, item.sessionDate.day);
      String label;
      if (d == today) {
        label = 'Today (${_formatDate(item.sessionDate)})';
      } else if (d == yesterday) {
        label = 'Yesterday (${_formatDate(item.sessionDate)})';
      } else {
        label = _formatDate(item.sessionDate);
      }
      groups.putIfAbsent(label, () => []).add(item);
    }
    return groups;
  }

  String _formatDate(DateTime dt) {
    return '${dt.year.toString().padLeft(4, "0")}-${dt.month.toString().padLeft(2, "0")}-${dt.day.toString().padLeft(2, "0")}';
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, "0")}:${dt.minute.toString().padLeft(2, "0")}:${dt.second.toString().padLeft(2, "0")}';
  }

  String _formatDuration(double sec) {
    final s = sec.toInt();
    final m = s ~/ 60;
    final remS = s % 60;
    return '${m}m ${remS}s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appState = context.watch<AppState>();

    final filtered = _logs.where((l) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return l.measurementName.toLowerCase().contains(q) || l.fileName.toLowerCase().contains(q);
    }).toList();

    final grouped = _groupLogsByDate(filtered);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 680),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Row(
                children: [
                  const Icon(Icons.history_edu_rounded, color: HbkgColors.greenLive, size: 22),
                  const SizedBox(width: 10),
                  const Text(
                    'Saved Time History Archive',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 20),
                    tooltip: 'Refresh',
                    onPressed: _refreshLogs,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Filter & Multi-Select Toolbar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 36,
                      child: TextField(
                        style: const TextStyle(fontSize: 12),
                        decoration: InputDecoration(
                          hintText: 'Search by measurement name or file...',
                          prefixIcon: const Icon(Icons.search, size: 16),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onChanged: (val) => setState(() => _searchQuery = val.trim()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Select All / Deselect All
                  TextButton.icon(
                    icon: Icon(
                      _selectedFilePaths.length == filtered.length && filtered.isNotEmpty
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      size: 16,
                    ),
                    label: Text(
                      _selectedFilePaths.length == filtered.length && filtered.isNotEmpty
                          ? 'Deselect All'
                          : 'Select All',
                      style: const TextStyle(fontSize: 11),
                    ),
                    onPressed: filtered.isEmpty
                        ? null
                        : () {
                            setState(() {
                              if (_selectedFilePaths.length == filtered.length) {
                                _selectedFilePaths.clear();
                              } else {
                                _selectedFilePaths.addAll(filtered.map((l) => l.filePath));
                              }
                            });
                          },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Content Area
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.inventory_2_outlined, size: 48, color: isDark ? Colors.white24 : Colors.black26),
                              const SizedBox(height: 8),
                              const Text('No saved time history sessions found in history-saved/', style: TextStyle(fontSize: 12.5)),
                              const SizedBox(height: 4),
                              Text(
                                '${appState.defaultWorkingFolder}\\history-saved',
                                style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace', color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
                          itemCount: grouped.length,
                          itemBuilder: (context, idx) {
                            final groupKey = grouped.keys.elementAt(idx);
                            final items = grouped[groupKey]!;
                            final allInGroupSelected = items.every((i) => _selectedFilePaths.contains(i.filePath));

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8.0),
                              child: ExpansionTile(
                                initiallyExpanded: _searchQuery.isNotEmpty || idx == 0,
                                leading: Checkbox(
                                  value: allInGroupSelected,
                                  onChanged: (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedFilePaths.addAll(items.map((i) => i.filePath));
                                      } else {
                                        _selectedFilePaths.removeAll(items.map((i) => i.filePath));
                                      }
                                    });
                                  },
                                ),
                                title: Text(
                                  '$groupKey (${items.length} sessions)',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                                ),
                                children: items.map((log) => _buildLogItemRow(context, log, isDark)).toList(),
                              ),
                            );
                          },
                        ),
            ),

            const Divider(height: 1),
            // Footer Action Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.folder_open, size: 14),
                    label: const Text('Open Folder', style: TextStyle(fontSize: 11.5)),
                    onPressed: () async {
                      await StorageService.openFolder(
                        '${appState.defaultWorkingFolder}\\history-saved',
                      );
                    },
                  ),
                  const Spacer(),
                  if (_selectedFilePaths.isNotEmpty) ...[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
                      icon: const Icon(Icons.delete_outline, size: 14),
                      label: Text('Delete (${_selectedFilePaths.length})', style: const TextStyle(fontSize: 11.5)),
                      onPressed: () => _confirmDeleteSelected(context),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (_selectedFilePaths.length == 1) ...[
                    FilledButton.icon(
                      icon: const Icon(Icons.play_arrow_rounded, size: 16),
                      label: const Text('Load into Plot', style: TextStyle(fontSize: 11.5)),
                      onPressed: () => _loadSingleSelected(context, _selectedFilePaths.first),
                    ),
                  ] else ...[
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogItemRow(BuildContext context, SavedTimeHistoryLogItem log, bool isDark) {
    final isSelected = _selectedFilePaths.contains(log.filePath);

    return ListTile(
      dense: true,
      leading: Checkbox(
        value: isSelected,
        onChanged: (val) {
          setState(() {
            if (val == true) {
              _selectedFilePaths.add(log.filePath);
            } else {
              _selectedFilePaths.remove(log.filePath);
            }
          });
        },
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              log.measurementName,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _formatTime(log.sessionDate),
            style: const TextStyle(fontSize: 10.5, color: Colors.grey, fontFamily: 'monospace'),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3.0),
        child: Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _buildBadge('Duration: ${_formatDuration(log.durationSeconds)}', Colors.blueGrey),
            _buildBadge('Interval: ${log.intervalLabel}', Colors.teal),
            _buildBadge('LAeq: ${log.laeqAvg.toStringAsFixed(1)} dB', const Color(0xFFDC2626)),
            _buildBadge('LAFmax: ${log.lafmax.toStringAsFixed(1)} dB', Colors.cyan),
            if (log.csvCompanionPath != null) _buildBadge('CSV', Colors.green),
            if (log.plotImagePath != null) _buildBadge('PNG', Colors.purple),
          ],
        ),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.open_in_new, size: 16),
        tooltip: 'Load this session into plot',
        onPressed: () => _loadSingleSelected(context, log.filePath),
      ),
    );
  }

  Widget _buildBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 0.6),
      ),
      child: Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: color)),
    );
  }

  Future<void> _loadSingleSelected(BuildContext context, String filePath) async {
    final points = await TimeHistoryService.loadSavedLogPoints(filePath);
    if (points != null && points.isNotEmpty) {
      widget.onLoadLog(points);
      if (context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Loaded ${points.length} history points into plot.'),
            backgroundColor: HbkgColors.greenLive,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to load points from file.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _confirmDeleteSelected(BuildContext context) async {
    final count = _selectedFilePaths.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Text('Are you sure you want to permanently delete $count saved log session(s) and their companions?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await TimeHistoryService.deleteSavedLogs(_selectedFilePaths.toList());
      await _refreshLogs();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted $count session(s).'),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}
