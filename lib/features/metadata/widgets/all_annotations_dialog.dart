import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/models/acoustic_annotation.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import 'field_annotations_card.dart';

/// Tab view selector for Active vs. Historical Archive notes
enum AnnotationViewTab { active, archive }

/// Modal dialog providing comprehensive inspection, filtering, editing,
/// push-to-SLM, and export of all recorded field survey annotations.
class AllAnnotationsDialog extends StatefulWidget {
  final AnnotationViewTab initialTab;

  const AllAnnotationsDialog({
    super.key,
    this.initialTab = AnnotationViewTab.active,
  });

  @override
  State<AllAnnotationsDialog> createState() => _AllAnnotationsDialogState();
}

class _AllAnnotationsDialogState extends State<AllAnnotationsDialog> {
  late AnnotationViewTab _currentTab;
  AnnotationType? _selectedTypeFilter; // null = All
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _currentTab = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArchiveTab = _currentTab == AnnotationViewTab.archive;
    final displayedList = isArchiveTab ? appState.archivedAnnotations : appState.annotations;
    final isConnected = appState.isConnected;

    // Filter by type and search query
    final filtered = displayedList.where((a) {
      if (_selectedTypeFilter != null && a.type != _selectedTypeFilter) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        final textMatches = a.text.toLowerCase().contains(q);
        final idxMatches = a.index.toString() == q;
        final typeMatches = a.type.label.toLowerCase().contains(q);
        return textMatches || idxMatches || typeMatches;
      }
      return true;
    }).toList();

    final unsyncedCount = appState.annotations.where((a) => !a.isSyncedToSlm).length;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 780,
          maxHeight: 700,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Top Header Row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: HbkgColors.greenLive.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.list_alt, color: HbkgColors.greenLive, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'ALL FIELD SURVEY ANNOTATIONS',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: (isArchiveTab ? Colors.purple : HbkgColors.blueSecondary).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                isArchiveTab
                                    ? '${appState.archivedAnnotationsCount} Archived'
                                    : '${appState.annotations.length} Active',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isArchiveTab ? Colors.purpleAccent : HbkgColors.blueSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isArchiveTab
                              ? 'Historical archive of pushed notes retained for 3 months (90 days) alongside measurement runs'
                              : 'Review, edit, upload, or export timestamped field notes attached to measurements',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: HbkgColors.adaptiveTextSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // 2. Tab Switcher Row: Active Notes vs. 90-Day Archive
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTabButton(
                        label: 'Active / Pending Notes',
                        count: appState.annotations.length,
                        icon: Icons.edit_note,
                        isSelected: !isArchiveTab,
                        activeColor: HbkgColors.greenDark,
                        onTap: () => setState(() {
                          _currentTab = AnnotationViewTab.active;
                          _selectedTypeFilter = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildTabButton(
                        label: 'Historical Archive (90d)',
                        count: appState.archivedAnnotationsCount,
                        icon: Icons.archive_outlined,
                        isSelected: isArchiveTab,
                        activeColor: Colors.purple.shade700,
                        onTap: () => setState(() {
                          _currentTab = AnnotationViewTab.archive;
                          _selectedTypeFilter = null;
                        }),
                      ),
                    ),
                  ],
                ),
              ),

              if (isArchiveTab) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.purpleAccent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, size: 14, color: Colors.purpleAccent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Pushed notes are permanently stored inside SLM measurement files and retained in this local archive for 3 months (90 days).',
                          style: TextStyle(
                            fontSize: 11,
                            color: HbkgColors.adaptiveTextPrimary(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // 3. Filters & Search Row
              Row(
                children: [
                  // Filter Chips
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip(
                            label: 'All (${displayedList.length})',
                            isSelected: _selectedTypeFilter == null,
                            onTap: () => setState(() => _selectedTypeFilter = null),
                          ),
                          const SizedBox(width: 6),
                          for (final t in AnnotationType.values) ...[
                            _buildFilterChip(
                              label: '${t.emoji} ${t.label} (${displayedList.where((a) => a.type == t).length})',
                              isSelected: _selectedTypeFilter == t,
                              onTap: () => setState(() => _selectedTypeFilter = t),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (!isArchiveTab) ...[
                    const SizedBox(width: 8),
                    // Add Note Quick Button
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: HbkgColors.greenDark,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      ),
                      icon: const Icon(Icons.add, size: 14),
                      label: const Text('Add Note', style: TextStyle(fontSize: 11.5)),
                      onPressed: () => showAddAnnotationDialog(context, appState),
                    ),
                    const SizedBox(width: 6),
                    // Clear Annotations Button
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HbkgColors.amberWarning,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        side: const BorderSide(color: HbkgColors.amberWarning, width: 0.8),
                      ),
                      icon: const Icon(Icons.cleaning_services_outlined, size: 14),
                      label: const Text('Clear', style: TextStyle(fontSize: 11.5)),
                      onPressed: () => showClearAnnotationsDialog(context, appState),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 10),

              // Search bar
              TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, size: 18),
                  hintText: isArchiveTab ? 'Search archived notes by text or #index...' : 'Search active notes by text or #index...',
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16),
                          onPressed: () => setState(() => _searchQuery = ''),
                        )
                      : null,
                ),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),

              const SizedBox(height: 12),

              // 4. Main List of Annotation Cards
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(isArchiveTab ? Icons.archive_outlined : Icons.search_off, size: 40, color: Colors.white24),
                            const SizedBox(height: 8),
                            Text(
                              displayedList.isEmpty
                                  ? (isArchiveTab
                                      ? 'No archived annotations found.\nPushed notes will appear here with 90-day retention.'
                                      : 'No active field annotations recorded yet.')
                                  : 'No annotations matching the current filter.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: HbkgColors.adaptiveTextSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (ctx, idx) {
                          final annot = filtered[idx];
                          return _buildAnnotationDetailCard(ctx, annot, appState, isDark, isArchive: isArchiveTab);
                        },
                      ),
              ),

              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),

              // 5. Footer Actions Row
              Row(
                children: [
                  // Clear Button (Active vs Archive)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.delete_sweep_outlined, size: 16),
                    label: Text(
                      isArchiveTab ? 'Clear Archive' : 'Clear Active',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    onPressed: displayedList.isEmpty
                        ? null
                        : () => _confirmClearAll(context, appState, isArchive: isArchiveTab),
                  ),

                  const Spacer(),

                  // Export Notes Button (JSON & CSV)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    ),
                    icon: const Icon(Icons.download_outlined, size: 15),
                    label: Text(
                      isArchiveTab ? 'Export Archive' : 'Export Notes',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    onPressed: displayedList.isEmpty
                        ? null
                        : () => _exportAnnotations(context, appState, isArchive: isArchiveTab),
                  ),
                  const SizedBox(width: 8),

                  // Push All Unsynced to SLM Button (Active view only)
                  if (!isArchiveTab && unsyncedCount > 0) ...[
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: HbkgColors.blueSecondary,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      ),
                      icon: const Icon(Icons.cloud_upload, size: 15),
                      label: Text(
                        'Push All Unsynced ($unsyncedCount)',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                      onPressed: isConnected
                          ? () => appState.pushAllUnsyncedAnnotations(context: context)
                          : () => StorageService.showNotification(
                                context,
                                'Connect sound level meter to push annotations.',
                                icon: Icons.warning_amber,
                                isError: true,
                              ),
                    ),
                    const SizedBox(width: 8),
                  ],

                  // Close Button
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    ),
                    child: const Text('Close', style: TextStyle(fontSize: 11.5)),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton({
    required String label,
    required int count,
    required IconData icon,
    required bool isSelected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6.5),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected ? activeColor : Colors.transparent,
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: isSelected ? Colors.white : HbkgColors.adaptiveTextSecondary(context),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : HbkgColors.adaptiveTextPrimary(context),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.25)
                      : (Theme.of(context).brightness == Brightness.dark
                          ? Colors.white12
                          : Colors.black.withValues(alpha: 0.08)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : HbkgColors.adaptiveTextPrimary(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? HbkgColors.greenDark
              : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04)),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? HbkgColors.greenLive : (isDark ? Colors.white12 : Colors.black12),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : HbkgColors.adaptiveTextPrimary(context),
          ),
        ),
      ),
    );
  }

  Widget _buildAnnotationDetailCard(
    BuildContext context,
    AcousticAnnotation annot,
    AppState appState,
    bool isDark, {
    bool isArchive = false,
  }) {
    final isConnected = appState.isConnected;
    final timeStr = _formatTimestamp(annot.deviceTimestamp);
    final utcStr = annot.utcTimestamp.toIso8601String().split('.').first;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isArchive
              ? (isDark ? Colors.purple.withValues(alpha: 0.4) : Colors.purple.withValues(alpha: 0.25))
              : (annot.isSyncedToSlm
                  ? (isDark ? Colors.white12 : const Color(0xFFE2E8F0))
                  : HbkgColors.amberWarning.withValues(alpha: 0.4)),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Index, Type, Timestamps, Sync/Archive Badge
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: annot.type.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '#${annot.index}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: annot.type.color,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${annot.type.emoji} ${annot.type.label}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              if (annot.elapsedSeconds != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: HbkgColors.blueSecondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    '+${annot.elapsedSeconds!.toStringAsFixed(1)}s offset',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: HbkgColors.blueSecondary,
                    ),
                  ),
                ),
              const Spacer(),
              // Sync or Archive Status Badge
              if (isArchive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: Colors.purpleAccent,
                      width: 0.6,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 11, color: Colors.purpleAccent),
                      SizedBox(width: 4),
                      Text(
                        'SLM Saved / Archive',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.purpleAccent,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: annot.isSyncedToSlm
                        ? HbkgColors.greenLive.withValues(alpha: 0.12)
                        : HbkgColors.amberWarning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: annot.isSyncedToSlm ? HbkgColors.greenLive : HbkgColors.amberWarning,
                      width: 0.6,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        annot.isSyncedToSlm ? Icons.cloud_done : Icons.cloud_off,
                        size: 11,
                        color: annot.isSyncedToSlm ? HbkgColors.greenLive : HbkgColors.amberWarning,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        annot.isSyncedToSlm ? 'SLM Synced' : 'Local Only',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: annot.isSyncedToSlm ? HbkgColors.greenLive : HbkgColors.amberWarning,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 8),

          // Row 2: Text Content Box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: isDark ? Colors.black.withValues(alpha: 0.25) : Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
            ),
            child: SelectableText(
              annot.text,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: HbkgColors.adaptiveTextPrimary(context),
              ),
            ),
          ),

          if (annot.mediaFilePath != null || annot.mediaSource != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: annot.type.color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: annot.type.color.withValues(alpha: 0.3), width: 0.6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(annot.type.icon, size: 12, color: annot.type.color),
                  const SizedBox(width: 5),
                  Text(
                    '${annot.mediaSource?.label ?? annot.type.label}'
                    '${annot.imageWidth != null ? " • ${annot.imageWidth}×${annot.imageHeight}" : ""}'
                    '${annot.formattedDuration.isNotEmpty ? " • ${annot.formattedDuration}" : ""}'
                    '${annot.formattedFileSize.isNotEmpty ? " • ${annot.formattedFileSize}" : ""}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: annot.type.color,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 8),

          // Row 3: Timestamps, Geotag, and Actions
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.access_time, size: 12, color: Colors.white38),
                        const SizedBox(width: 4),
                        Text(
                          '$timeStr (UTC: $utcStr)',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: HbkgColors.adaptiveTextSecondary(context),
                          ),
                        ),
                      ],
                    ),
                    if (annot.hasCoordinates)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on_outlined, size: 12, color: HbkgColors.blueSecondary),
                          const SizedBox(width: 4),
                          Text(
                            annot.gpsFormatted,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: HbkgColors.adaptiveTextSecondary(context),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              // Card Action Buttons
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isArchive && !annot.isSyncedToSlm)
                    IconButton(
                      icon: const Icon(Icons.cloud_upload_outlined, size: 17, color: HbkgColors.amberWarning),
                      tooltip: 'Push to Physical SLM',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: isConnected
                          ? () => appState.pushAnnotationToSlm(annot, context: context)
                          : () => StorageService.showNotification(
                                context,
                                'Connect sound level meter first.',
                                icon: Icons.warning_amber,
                                isError: true,
                              ),
                    ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    tooltip: 'Edit Note',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => showEditAnnotationDialog(context, appState, annot),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 17, color: Colors.redAccent),
                    tooltip: isArchive ? 'Delete from Archive' : 'Delete Note',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _confirmDeleteAnnotation(context, appState, annot, isArchive: isArchive),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAnnotation(
    BuildContext context,
    AppState appState,
    AcousticAnnotation annot, {
    required bool isArchive,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArchive ? 'Delete Archived Annotation?' : 'Delete Field Annotation?'),
        content: Text('Are you sure you want to delete Note #${annot.index}?\n\n"${annot.text}"'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              if (isArchive) {
                await appState.deleteArchivedAnnotation(annot.id);
              } else {
                await appState.deleteAnnotation(annot.id);
              }
              if (context.mounted) {
                StorageService.showNotification(
                  context,
                  'Deleted Note #${annot.index}',
                  icon: Icons.delete_outline,
                );
              }
            },
          ),
        ],
      ),
    );
  }

  void _confirmClearAll(
    BuildContext context,
    AppState appState, {
    required bool isArchive,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArchive ? 'Clear Historical Archive?' : 'Clear Active Field Annotations?'),
        content: Text(
          isArchive
              ? 'This will permanently remove all ${appState.archivedAnnotationsCount} archived notes from local storage. Active session notes remain intact.'
              : 'This will permanently remove all active notes from memory. Archived notes in the 90-day archive remain intact.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: Text(isArchive ? 'Clear Archive' : 'Clear Active'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              if (isArchive) {
                await appState.clearArchivedAnnotations(context: context);
              } else {
                await appState.clearAllAnnotations(context: context);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _exportAnnotations(
    BuildContext context,
    AppState appState, {
    required bool isArchive,
  }) async {
    final list = isArchive ? appState.archivedAnnotations : appState.annotations;
    if (list.isEmpty) return;

    final now = DateTime.now();
    final timestampStr = now.toIso8601String().replaceAll(':', '-').split('.').first;
    final baseName = isArchive
        ? '${appState.fileNamePrefix}_ArchivedAnnotations_$timestampStr'
        : '${appState.fileNamePrefix}_FieldAnnotations_$timestampStr';

    // 1. JSON Export
    final jsonContent = const JsonEncoder.withIndent('  ').convert({
      'exportTimestamp': now.toIso8601String(),
      'category': isArchive ? 'HistoricalArchive_90Days' : 'ActiveFieldNotes',
      'totalAnnotations': list.length,
      'annotations': list.map((a) => a.toJson()).toList(),
    });

    await StorageService.saveFile(
      context: context,
      appState: appState,
      fileName: '$baseName.json',
      bytes: utf8.encode(jsonContent),
      subFolder: 'Annotations',
      bypassFolderConfirmation: true,
    );

    // 2. CSV Export
    final csvLines = [
      AcousticAnnotation.csvHeader(),
      ...list.map((a) => a.toCsvRow()),
    ].join('\n');

    if (context.mounted) {
      await StorageService.saveFile(
        context: context,
        appState: appState,
        fileName: '$baseName.csv',
        bytes: utf8.encode(csvLines),
        subFolder: 'Annotations',
        bypassFolderConfirmation: true,
      );
    }

    if (context.mounted) {
      StorageService.showNotification(
        context,
        'Exported ${list.length} ${isArchive ? "archived" : "active"} annotations to JSON & CSV files.',
        icon: Icons.check_circle_outline,
        color: HbkgColors.greenDark,
      );
    }
  }

  String _formatTimestamp(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm:$ss';
  }
}
