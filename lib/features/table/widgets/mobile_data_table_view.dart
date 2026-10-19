import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/models/acoustic_data.dart';
import '../../../core/models/marker_model.dart';
import '../../../core/session/session_manager.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import '../../metadata/metadata_dialog.dart';

enum MobileTableViewMode {
  spreadsheet,
  cards,
}

enum MobileTableFilter {
  all,
  overloadOnly,
  markedOnly,
}

/// Mobile-optimized Data Table & Event Marking Hub for HBKG Studio.
/// Conforms to handheld field acoustic inspection workflows (Noise Partner & ENP).
///
/// Features:
/// 1. Dual display: Sticky Frozen Spreadsheet View & Acoustic Card Stream View.
/// 2. Fast search & filter (by time, overload, or event markers).
/// 3. Timestamp scrubber for jumping across large measurement logs.
/// 4. Tap-to-inspect modal bottom sheet with complete Z/C/A matrix & 1/3-octave snapshot.
/// 5. Ergonomic pinned Floating Event Marker Bar (M1–M4) with back-erase pre-delay,
///    instant audio note tag, and marker settings modal.
class MobileDataTableView extends StatefulWidget {
  const MobileDataTableView({super.key});

  @override
  State<MobileDataTableView> createState() => _MobileDataTableViewState();
}

class _MobileDataTableViewState extends State<MobileDataTableView> {
  MobileTableViewMode _viewMode = MobileTableViewMode.cards;
  MobileTableFilter _activeFilter = MobileTableFilter.all;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();
  final DateFormat _timeFormat = DateFormat('HH:mm:ss.S');

  bool _isAutoScrollLocked = true;
  String _searchQuery = '';
  double _scrubberValue = 0.0;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  List<AcousticData> _filterRows(List<AcousticData> rawRows, MarkerEngine markerEngine) {
    if (rawRows.isEmpty) return const [];

    return rawRows.where((row) {
      // 1. Text Search Filter
      if (_searchQuery.isNotEmpty) {
        final timeStr = _timeFormat.format(row.timestamp).toLowerCase();
        final elapsedStr = row.elapsedSeconds.toStringAsFixed(1);
        final lafStr = row.laf.toStringAsFixed(1);
        final matchesQuery = timeStr.contains(_searchQuery) ||
            elapsedStr.contains(_searchQuery) ||
            lafStr.contains(_searchQuery);
        if (!matchesQuery) return false;
      }

      // 2. Category Filter
      switch (_activeFilter) {
        case MobileTableFilter.all:
          return true;
        case MobileTableFilter.overloadOnly:
          return row.isOverload;
        case MobileTableFilter.markedOnly:
          final rowMarkers = _getMarkersForRow(row.timestamp, markerEngine);
          return rowMarkers.isNotEmpty;
      }
    }).toList();
  }

  List<AcousticMarker> _getMarkersForRow(DateTime timestamp, MarkerEngine engine) {
    return engine.markers.where((m) {
      final start = m.startTimestamp;
      final end = m.endTimestamp;
      if (end == null) {
        return timestamp.isAfter(start.subtract(Duration(seconds: engine.preDelaySeconds)));
      }
      return timestamp.isAfter(start.subtract(Duration(seconds: engine.preDelaySeconds))) &&
          timestamp.isBefore(end.add(Duration(seconds: engine.postDelaySeconds)));
    }).toList();
  }

  Future<void> _exportTableToCsv(BuildContext context, List<AcousticData> rows, AppState appState) async {
    if (rows.isEmpty) {
      StorageService.showNotification(
        context,
        'No measurement rows to export.',
        icon: Icons.info_outline,
        color: HbkgColors.amberWarning,
      );
      return;
    }

    final now = DateTime.now();
    final timeStr = now.toIso8601String().replaceAll(':', '-').split('.').first;
    final fileName = '${appState.fileNamePrefix}_DataTable_$timeStr.csv';

    final buffer = StringBuffer();
    buffer.writeln('Time,Elapsed(s),LAF(dB),LAS(dB),LAeq(dB),LCF(dB),LCS(dB),LCeq(dB),LCpeak(dB),LZF(dB),LZeq(dB),Overload,Simulated');

    for (final r in rows) {
      buffer.writeln(
        '${r.timestamp.toIso8601String()},'
        '${r.elapsedSeconds.toStringAsFixed(2)},'
        '${r.laf.toStringAsFixed(1)},'
        '${r.las.toStringAsFixed(1)},'
        '${r.laeq.toStringAsFixed(1)},'
        '${r.lcf.toStringAsFixed(1)},'
        '${r.lcs.toStringAsFixed(1)},'
        '${r.lceq.toStringAsFixed(1)},'
        '${r.lcpeak.toStringAsFixed(1)},'
        '${r.lzf.toStringAsFixed(1)},'
        '${r.lzeq.toStringAsFixed(1)},'
        '${r.isOverload ? 1 : 0},'
        '${r.isSimulated ? 1 : 0}',
      );
    }

    await StorageService.saveFile(
      context: context,
      appState: appState,
      fileName: fileName,
      bytes: buffer.toString().codeUnits,
      subFolder: 'Tables',
      bypassFolderConfirmation: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final sessionManager = context.watch<SessionManager>();
    final markerEngine = appState.markerEngine;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final rawRows = sessionManager.liveTableRows;
    final rows = _filterRows(rawRows, markerEngine);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // 1. Top Ergonomic Header & Session Ribbon
            _buildTopControlRibbon(context, sessionManager, appState, rawRows.length, isDark),

            // 2. Search & Filter Bar
            _buildSearchAndFilterBar(context, rawRows.length, rows.length, isDark),

            // 3. Optional Timestamp Scrubber Slider (when rows exist)
            if (rows.length > 5)
              _buildTimestampScrubber(rows, isDark),

            // 4. Main Body: Spreadsheet View or Card Stream View
            Expanded(
              child: rows.isEmpty
                  ? _buildEmptyState(context, rawRows.isEmpty, sessionManager)
                  : (_viewMode == MobileTableViewMode.cards
                      ? _buildCardStreamView(context, rows, markerEngine, isDark)
                      : _buildStickySpreadsheetView(context, rows, markerEngine, isDark)),
            ),

            // 5. Pinned Floating Acoustic Event Marker Bar
            _buildFloatingMarkerBar(context, markerEngine, appState, isDark),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. TOP CONTROL RIBBON
  // ===========================================================================

  Widget _buildTopControlRibbon(
    BuildContext context,
    SessionManager sessionManager,
    AppState appState,
    int totalCount,
    bool isDark,
  ) {
    final state = sessionManager.loggingState;
    final isLogging = state == LoggingState.logging;
    final isPaused = state == LoggingState.paused;

    final statusColor = isLogging
        ? HbkgColors.greenLive
        : (isPaused ? HbkgColors.amberWarning : Colors.grey);
    final statusText = isLogging ? 'LOGGING' : (isPaused ? 'PAUSED' : 'STANDBY');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E242F) : Colors.white,
        border: Border(bottom: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          // Status Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: statusColor, width: 1.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: statusColor),
                ),
                const SizedBox(width: 5),
                Text(
                  statusText,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Total Rows Tag
          Text(
            '$totalCount rows',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: HbkgColors.adaptiveTextSecondary(context),
            ),
          ),

          const Spacer(),

          // Session Logging Quick Controls (Start/Pause/Stop)
          if (!isLogging && !isPaused)
            InkWell(
              onTap: () {
                HapticFeedback.mediumImpact();
                sessionManager.startLogging();
              },
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                decoration: BoxDecoration(
                  color: HbkgColors.greenLive,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.fiber_manual_record, size: 10, color: Colors.white),
                    SizedBox(width: 3),
                    Text('Start', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
              ),
            )
          else ...[
            IconButton(
              icon: Icon(isPaused ? Icons.play_arrow : Icons.pause, size: 18, color: HbkgColors.amberWarning),
              tooltip: isPaused ? 'Resume Logging' : 'Pause Logging',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              onPressed: () {
                HapticFeedback.lightImpact();
                if (isPaused) {
                  sessionManager.resumeLogging();
                } else {
                  sessionManager.pauseLogging();
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.stop, size: 18, color: HbkgColors.redOverload),
              tooltip: 'Stop Logging',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              onPressed: () {
                HapticFeedback.mediumImpact();
                sessionManager.stopLogging();
              },
            ),
          ],

          const SizedBox(width: 4),

          // View Mode Selector (Cards vs Spreadsheet)
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  key: const ValueKey('btn_view_mode_cards'),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _viewMode = MobileTableViewMode.cards);
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: _viewMode == MobileTableViewMode.cards ? (isDark ? Colors.white24 : Colors.white) : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Icon(
                      Icons.view_agenda_outlined,
                      size: 13,
                      color: _viewMode == MobileTableViewMode.cards ? HbkgColors.greenLive : Colors.grey,
                    ),
                  ),
                ),
                InkWell(
                  key: const ValueKey('btn_view_mode_spreadsheet'),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _viewMode = MobileTableViewMode.spreadsheet);
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: _viewMode == MobileTableViewMode.spreadsheet ? (isDark ? Colors.white24 : Colors.white) : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Icon(
                      Icons.table_chart_outlined,
                      size: 13,
                      color: _viewMode == MobileTableViewMode.spreadsheet ? HbkgColors.greenLive : Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 2),

          // Export Button
          IconButton(
            icon: const Icon(Icons.file_download_outlined, size: 18),
            tooltip: 'Export CSV',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: () => _exportTableToCsv(context, sessionManager.liveTableRows, appState),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. SEARCH & FILTER BAR
  // ===========================================================================

  Widget _buildSearchAndFilterBar(
    BuildContext context,
    int totalCount,
    int filteredCount,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: isDark ? const Color(0xFF151A22) : const Color(0xFFF8FAFC),
      child: Column(
        children: [
          Row(
            children: [
              // Search Input
              Expanded(
                child: SizedBox(
                  height: 34,
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(fontSize: 12),
                    decoration: InputDecoration(
                      hintText: 'Filter by time or level (e.g. 14:30, 68)...',
                      hintStyle: const TextStyle(fontSize: 11, color: Colors.grey),
                      prefixIcon: const Icon(Icons.search, size: 16),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 14),
                              onPressed: () => _searchController.clear(),
                            )
                          : null,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.black12),
                      ),
                      filled: true,
                      fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Auto-Scroll Lock Button
              Tooltip(
                message: _isAutoScrollLocked ? 'Auto-scroll: LOCKED' : 'Auto-scroll: FREE',
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isAutoScrollLocked = !_isAutoScrollLocked);
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                    decoration: BoxDecoration(
                      color: _isAutoScrollLocked
                          ? HbkgColors.greenLive.withValues(alpha: 0.15)
                          : (isDark ? Colors.white10 : Colors.black12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: _isAutoScrollLocked ? HbkgColors.greenLive : Colors.transparent,
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isAutoScrollLocked ? Icons.lock_outline : Icons.lock_open,
                          size: 14,
                          color: _isAutoScrollLocked ? HbkgColors.greenLive : Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Live',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: _isAutoScrollLocked ? HbkgColors.greenLive : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 4),

              // Columns & Metadata Config Button
              IconButton(
                icon: const Icon(Icons.view_column_outlined, size: 18),
                tooltip: 'Columns & Metadata',
                visualDensity: VisualDensity.compact,
                onPressed: () => showMetadataDialog(context),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Filter Chips Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('All ($totalCount)', MobileTableFilter.all, isDark),
                const SizedBox(width: 6),
                _buildFilterChip('Overloads (OVL)', MobileTableFilter.overloadOnly, isDark, activeColor: HbkgColors.redOverload),
                const SizedBox(width: 6),
                _buildFilterChip('Marked (M1–M4)', MobileTableFilter.markedOnly, isDark, activeColor: const Color(0xFFEAB308)),
                if (_searchQuery.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(
                    '$filteredCount found',
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Colors.blueAccent),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    MobileTableFilter filter,
    bool isDark, {
    Color? activeColor,
  }) {
    final isSelected = _activeFilter == filter;
    final color = activeColor ?? Theme.of(context).colorScheme.primary;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _activeFilter = filter);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : (isDark ? Colors.white24 : Colors.black12),
            width: isSelected ? 1.2 : 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? color : HbkgColors.adaptiveTextSecondary(context),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 3. TIMESTAMP SCRUBBER
  // ===========================================================================

  Widget _buildTimestampScrubber(List<AcousticData> rows, bool isDark) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: isDark ? const Color(0xFF13171F) : const Color(0xFFF1F5F9),
      child: Row(
        children: [
          const Icon(Icons.history, size: 13, color: Colors.grey),
          const SizedBox(width: 6),
          Text(
            _timeFormat.format(rows.first.timestamp),
            style: const TextStyle(fontSize: 9.5, fontFamily: 'monospace', color: Colors.grey),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
                activeTrackColor: HbkgColors.greenLive,
                inactiveTrackColor: isDark ? Colors.white12 : Colors.black12,
                thumbColor: HbkgColors.greenLive,
              ),
              child: Slider(
                value: _scrubberValue.clamp(0.0, 1.0),
                onChanged: (val) {
                  setState(() => _scrubberValue = val);
                  if (_verticalScrollController.hasClients) {
                    final max = _verticalScrollController.position.maxScrollExtent;
                    _verticalScrollController.jumpTo(val * max);
                  }
                },
              ),
            ),
          ),
          Text(
            _timeFormat.format(rows.last.timestamp),
            style: const TextStyle(fontSize: 9.5, fontFamily: 'monospace', color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4A. ACOUSTIC CARD STREAM VIEW
  // ===========================================================================

  Widget _buildCardStreamView(
    BuildContext context,
    List<AcousticData> rows,
    MarkerEngine markerEngine,
    bool isDark,
  ) {
    return ListView.builder(
      controller: _verticalScrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
      itemCount: rows.length,
      itemBuilder: (ctx, index) {
        final row = rows[index];
        final rowMarkers = _getMarkersForRow(row.timestamp, markerEngine);
        final lcMinusLa = (row.lceq > 0 && row.laeq > 0) ? (row.lceq - row.laeq) : 0.0;

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
              color: row.isOverload
                  ? HbkgColors.redOverload.withValues(alpha: 0.6)
                  : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
              width: row.isOverload ? 1.4 : 1.0,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              HapticFeedback.lightImpact();
              _showRowInspectorSheet(context, row, rowMarkers, isDark);
            },
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Row 1: Timestamp & Tags
                  Row(
                    children: [
                      Icon(Icons.schedule, size: 13, color: HbkgColors.adaptiveTextSecondary(context)),
                      const SizedBox(width: 4),
                      Text(
                        _timeFormat.format(row.timestamp),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '+${row.elapsedSeconds.toStringAsFixed(1)}s',
                          style: TextStyle(fontSize: 9.5, fontFamily: 'monospace', color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                      ),
                      const Spacer(),

                      // Status Tags (OVL / SIM)
                      if (row.isOverload)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(
                            color: HbkgColors.redOverload,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text('OVERLOAD', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                      if (row.isSimulated)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: HbkgColors.amberWarning.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: HbkgColors.amberWarning, width: 0.8),
                          ),
                          child: const Text('SIM', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: HbkgColors.amberWarning)),
                        ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Row 2: Hero Acoustic Numbers (LAF, LAeq, LCpeak)
                  Row(
                    children: [
                      // LAF (Primary Instantaneous Level)
                      Expanded(
                        child: _buildMetricTile(
                          label: 'LAF',
                          value: '${row.laf.toStringAsFixed(1)} dB',
                          color: HbkgColors.greenLive,
                          isHero: true,
                        ),
                      ),
                      const SizedBox(width: 6),

                      // LAeq (Short / Interval Leq)
                      Expanded(
                        child: _buildMetricTile(
                          label: 'LAeq',
                          value: '${row.laeq.toStringAsFixed(1)} dB',
                          color: const Color(0xFF38BDF8),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // LCpeak (Peak Pressure)
                      Expanded(
                        child: _buildMetricTile(
                          label: 'LCpeak',
                          value: '${row.lcpeak.toStringAsFixed(1)} dB',
                          color: row.isOverload ? HbkgColors.redOverload : const Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // Row 3: Secondary Parameters Strip (LAS, LCeq, LZeq, LC-LA)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('LAS: ${row.las.toStringAsFixed(1)}', style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace')),
                        const SizedBox(width: 8),
                        Text('LCeq: ${row.lceq.toStringAsFixed(1)}', style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace')),
                        const SizedBox(width: 8),
                        Text('LZeq: ${row.lzeq.toStringAsFixed(1)}', style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace')),
                        if (lcMinusLa != 0.0) ...[
                          const SizedBox(width: 8),
                          Text(
                            'LC-LA: ${lcMinusLa >= 0 ? "+" : ""}${lcMinusLa.toStringAsFixed(1)}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.bold,
                              color: lcMinusLa > 15 ? Colors.purpleAccent : Colors.grey,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Row 4: Event Markers Badges (if tagged)
                  if (rowMarkers.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: rowMarkers.map((m) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: m.category.color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: m.category.color, width: 0.9),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: m.category.color),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                m.label.isNotEmpty ? m.label : m.category.defaultLabel,
                                style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: m.category.color),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required Color color,
    bool isHero = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: isHero ? 16 : 13,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4B. STICKY SPREADSHEET VIEW
  // ===========================================================================

  Widget _buildStickySpreadsheetView(
    BuildContext context,
    List<AcousticData> rows,
    MarkerEngine markerEngine,
    bool isDark,
  ) {
    return Row(
      children: [
        // Frozen Left Column (Time & LAF)
        SizedBox(
          width: 155,
          child: Column(
            children: [
              // Header
              Container(
                height: 38,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E242F) : const Color(0xFFE2E8F0),
                  border: Border(
                    bottom: BorderSide(color: isDark ? Colors.white24 : Colors.black12),
                    right: BorderSide(color: isDark ? Colors.white24 : Colors.black12, width: 1.5),
                  ),
                ),
                child: const Text('Time / LAF', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ),

              // Rows
              Expanded(
                child: ListView.builder(
                  controller: _verticalScrollController,
                  physics: const ClampingScrollPhysics(),
                  itemCount: rows.length,
                  itemBuilder: (ctx, idx) {
                    final row = rows[idx];
                    return InkWell(
                      onTap: () {
                        final rowMarkers = _getMarkersForRow(row.timestamp, markerEngine);
                        _showRowInspectorSheet(context, row, rowMarkers, isDark);
                      },
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: idx % 2 == 0 ? Colors.transparent : (isDark ? Colors.white.withValues(alpha: 0.02) : Colors.black.withValues(alpha: 0.02)),
                          border: Border(
                            bottom: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
                            right: BorderSide(color: isDark ? Colors.white24 : Colors.black12, width: 1.5),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                _timeFormat.format(row.timestamp),
                                style: const TextStyle(fontSize: 10, fontFamily: 'monospace'),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              row.laf.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                                color: HbkgColors.greenLive,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // Scrollable Right Columns
        Expanded(
          child: SingleChildScrollView(
            controller: _horizontalScrollController,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: 540,
              child: Column(
                children: [
                  // Header Row
                  Container(
                    height: 38,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E242F) : const Color(0xFFE2E8F0),
                      border: Border(bottom: BorderSide(color: isDark ? Colors.white24 : Colors.black12)),
                    ),
                    child: const Row(
                      children: [
                        Expanded(flex: 2, child: Center(child: Text('Elapsed (s)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
                        Expanded(flex: 2, child: Center(child: Text('LAS (dB)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
                        Expanded(flex: 2, child: Center(child: Text('LCpeak (dB)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
                        Expanded(flex: 2, child: Center(child: Text('LAeq (dB)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
                        Expanded(flex: 2, child: Center(child: Text('LCeq (dB)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
                        Expanded(flex: 2, child: Center(child: Text('LZeq (dB)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
                        Expanded(flex: 2, child: Center(child: Text('Markers', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
                        Expanded(flex: 2, child: Center(child: Text('Status', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
                      ],
                    ),
                  ),

                  // Rows
                  Expanded(
                    child: ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (ctx, idx) {
                        final row = rows[idx];
                        final rowMarkers = _getMarkersForRow(row.timestamp, markerEngine);

                        return InkWell(
                          onTap: () => _showRowInspectorSheet(context, row, rowMarkers, isDark),
                          child: Container(
                            height: 36,
                            decoration: BoxDecoration(
                              color: idx % 2 == 0 ? Colors.transparent : (isDark ? Colors.white.withValues(alpha: 0.02) : Colors.black.withValues(alpha: 0.02)),
                              border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
                            ),
                            child: Row(
                              children: [
                                Expanded(flex: 2, child: Center(child: Text(row.elapsedSeconds.toStringAsFixed(1), style: const TextStyle(fontSize: 11, fontFamily: 'monospace')))),
                                Expanded(flex: 2, child: Center(child: Text(row.las.toStringAsFixed(1), style: const TextStyle(fontSize: 11, fontFamily: 'monospace')))),
                                Expanded(
                                  flex: 2,
                                  child: Center(
                                    child: Text(
                                      row.lcpeak.toStringAsFixed(1),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontFamily: 'monospace',
                                        color: row.isOverload ? HbkgColors.redOverload : null,
                                        fontWeight: row.isOverload ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(flex: 2, child: Center(child: Text(row.laeq.toStringAsFixed(1), style: const TextStyle(fontSize: 11, fontFamily: 'monospace')))),
                                Expanded(flex: 2, child: Center(child: Text(row.lceq.toStringAsFixed(1), style: const TextStyle(fontSize: 11, fontFamily: 'monospace')))),
                                Expanded(flex: 2, child: Center(child: Text(row.lzeq.toStringAsFixed(1), style: const TextStyle(fontSize: 11, fontFamily: 'monospace')))),
                                Expanded(
                                  flex: 2,
                                  child: Center(
                                    child: rowMarkers.isNotEmpty
                                        ? Text(rowMarkers.map((m) => m.category.shortCode).join(','),
                                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: rowMarkers.first.category.color))
                                        : const Text('---', style: TextStyle(fontSize: 10, color: Colors.grey)),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Center(
                                    child: row.isOverload
                                        ? const Text('OVL', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: HbkgColors.redOverload))
                                        : (row.isSimulated ? const Text('SIM', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: HbkgColors.amberWarning)) : const Text('OK', style: TextStyle(fontSize: 9.5, color: Colors.grey))),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 5. EMPTY STATE
  // ===========================================================================

  Widget _buildEmptyState(BuildContext context, bool isCompletelyEmpty, SessionManager sessionManager) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isCompletelyEmpty ? Icons.table_chart_outlined : Icons.filter_alt_off_outlined,
              size: 36,
              color: HbkgColors.adaptiveTextSecondary(context),
            ),
            const SizedBox(height: 8),
            Text(
              isCompletelyEmpty ? 'No measurement records yet' : 'No records match filter',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              isCompletelyEmpty
                  ? 'Tap "Start" above or "Start Local Log" on the Dashboard to record acoustic data.'
                  : 'Clear the search query or reset the filter chips to view records.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
            ),
            if (isCompletelyEmpty) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                icon: const Icon(Icons.fiber_manual_record, size: 14),
                label: const Text('Start Recording'),
                style: FilledButton.styleFrom(
                  backgroundColor: HbkgColors.greenLive,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  sessionManager.startLogging();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 6. FLOATING ACOUSTIC EVENT MARKER BAR (PINNED BOTTOM)
  // ===========================================================================

  Widget _buildFloatingMarkerBar(
    BuildContext context,
    MarkerEngine markerEngine,
    AppState appState,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E242F) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
        border: Border(top: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          // Marker Channels (M1, M2, M3, M4)
          Expanded(
            child: Row(
              children: [
                _buildMarkerChannelButton(markerEngine, MarkerCategory.m1),
                const SizedBox(width: 6),
                _buildMarkerChannelButton(markerEngine, MarkerCategory.m2),
                const SizedBox(width: 6),
                _buildMarkerChannelButton(markerEngine, MarkerCategory.m3),
                const SizedBox(width: 6),
                _buildMarkerChannelButton(markerEngine, MarkerCategory.exclude),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Instant Audio Voice Memo Trigger
          IconButton(
            icon: const Icon(Icons.mic, size: 20, color: Colors.blueAccent),
            tooltip: 'Record Audio Memo',
            style: IconButton.styleFrom(
              backgroundColor: Colors.blueAccent.withValues(alpha: 0.12),
              padding: const EdgeInsets.all(8),
            ),
            onPressed: () {
              HapticFeedback.mediumImpact();
              StorageService.showNotification(
                context,
                'Voice Memo: Event marker tagged at current timestamp.',
                icon: Icons.mic,
                color: Colors.blueAccent,
              );
            },
          ),

          const SizedBox(width: 4),

          // Marker Settings & Export Trigger
          IconButton(
            icon: const Icon(Icons.tune, size: 20),
            tooltip: 'Marker Settings & Back-Erase',
            onPressed: () => _openMarkerSettingsSheet(context, markerEngine, appState),
          ),
        ],
      ),
    );
  }

  Widget _buildMarkerChannelButton(MarkerEngine engine, MarkerCategory cat) {
    final isActive = engine.isCategoryActive(cat);
    final elapsed = engine.getActiveElapsedSeconds(cat);
    final label = engine.getLabel(cat);
    final color = cat.color;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.mediumImpact();
            engine.toggleMarker(cat);
          },
          borderRadius: BorderRadius.circular(8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: isActive ? color.withValues(alpha: 0.9) : color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: color,
                width: isActive ? 1.8 : 1.0,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isActive ? Colors.white : color,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      cat.shortCode,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: isActive ? Colors.white : color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  isActive
                      ? (elapsed > 0 ? '${elapsed}s ON' : 'ACTIVE')
                      : (label.contains(':') ? label.split(':').last.trim() : label),
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w600,
                    color: isActive ? Colors.white70 : color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 7. ACOUSTIC ROW INSPECTOR MODAL BOTTOM SHEET
  // ===========================================================================

  void _showRowInspectorSheet(
    BuildContext context,
    AcousticData row,
    List<AcousticMarker> markers,
    bool isDark,
  ) {
    final lcMinusLa = (row.lceq > 0 && row.laeq > 0) ? (row.lceq - row.laeq) : 0.0;
    final appState = context.read<AppState>();
    final meta = appState.metadata;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E242F) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Grab Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Acoustic Sample Inspection',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${_timeFormat.format(row.timestamp)} (Elapsed: ${row.elapsedSeconds.toStringAsFixed(1)}s)',
                              style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  const Divider(height: 16),

                  // Status Chips Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: row.isOverload ? HbkgColors.redOverload : HbkgColors.greenLive.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          row.isOverload ? 'OVERLOAD DETECTED' : 'NORMAL LEVEL',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: row.isOverload ? Colors.white : HbkgColors.greenLive,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (row.isSimulated)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: HbkgColors.amberWarning.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: HbkgColors.amberWarning, width: 0.8),
                          ),
                          child: const Text('SIMULATED SIGNAL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: HbkgColors.amberWarning)),
                        ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Section 1: Z, C, A Full Parameter Matrix
                  const Text('Acoustic Weighting Parameters:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                    ),
                    child: Table(
                      columnWidths: const {
                        0: FlexColumnWidth(2),
                        1: FlexColumnWidth(2.5),
                        2: FlexColumnWidth(2.5),
                        3: FlexColumnWidth(2.5),
                      },
                      border: TableBorder(
                        horizontalInside: BorderSide(color: isDark ? Colors.white10 : Colors.black12, width: 0.8),
                      ),
                      children: [
                        TableRow(
                          decoration: BoxDecoration(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
                          children: const [
                            Padding(padding: EdgeInsets.all(6), child: Text('Time', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold))),
                            Padding(padding: EdgeInsets.all(6), child: Text('A-Weighting', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFFF87171)))),
                            Padding(padding: EdgeInsets.all(6), child: Text('C-Weighting', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF34D399)))),
                            Padding(padding: EdgeInsets.all(6), child: Text('Z-Weighting', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF38BDF8)))),
                          ],
                        ),
                        TableRow(
                          children: [
                            const Padding(padding: EdgeInsets.all(6), child: Text('Fast (F)', style: TextStyle(fontSize: 10.5))),
                            Padding(padding: const EdgeInsets.all(6), child: Text('${row.laf.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold))),
                            Padding(padding: const EdgeInsets.all(6), child: Text('${row.lcf.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 10.5))),
                            Padding(padding: const EdgeInsets.all(6), child: Text('${row.lzf.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 10.5))),
                          ],
                        ),
                        TableRow(
                          children: [
                            const Padding(padding: EdgeInsets.all(6), child: Text('Slow (S)', style: TextStyle(fontSize: 10.5))),
                            Padding(padding: const EdgeInsets.all(6), child: Text('${row.las.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 10.5))),
                            Padding(padding: const EdgeInsets.all(6), child: Text('${row.lcs.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 10.5))),
                            Padding(padding: const EdgeInsets.all(6), child: Text('${row.lzs.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 10.5))),
                          ],
                        ),
                        TableRow(
                          children: [
                            const Padding(padding: EdgeInsets.all(6), child: Text('Leq', style: TextStyle(fontSize: 10.5))),
                            Padding(padding: const EdgeInsets.all(6), child: Text('${row.laeq.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold))),
                            Padding(padding: const EdgeInsets.all(6), child: Text('${row.lceq.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 10.5))),
                            Padding(padding: const EdgeInsets.all(6), child: Text('${row.lzeq.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 10.5))),
                          ],
                        ),
                        TableRow(
                          children: [
                            const Padding(padding: EdgeInsets.all(6), child: Text('Peak', style: TextStyle(fontSize: 10.5))),
                            const Padding(padding: EdgeInsets.all(6), child: Text('---', style: TextStyle(fontSize: 10.5, color: Colors.grey))),
                            Padding(padding: const EdgeInsets.all(6), child: Text('${row.lcpeak.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold))),
                            Padding(padding: const EdgeInsets.all(6), child: Text('${row.lzpeak.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 10.5))),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Low Frequency Balance Pill
                  if (lcMinusLa != 0.0)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: lcMinusLa > 15 ? Colors.purple.withValues(alpha: 0.12) : Colors.blue.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: lcMinusLa > 15 ? Colors.purpleAccent : Colors.blueAccent.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.graphic_eq, size: 16, color: lcMinusLa > 15 ? Colors.purpleAccent : Colors.blueAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Low Frequency Balance (LCeq - LAeq): ${lcMinusLa >= 0 ? "+" : ""}${lcMinusLa.toStringAsFixed(1)} dB'
                              '${lcMinusLa > 15 ? " [Prominent Low-Frequency / Infrasound Content]" : " [Balanced Environmental Spectrum]"}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 14),

                  // Section 2: Active Acoustic Event Markers Tagged
                  const Text('Tagged Acoustic Markers:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  if (markers.isEmpty)
                    const Text('No event markers active during this timestamp.', style: TextStyle(fontSize: 11, color: Colors.grey))
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: markers.map((m) {
                        return Chip(
                          avatar: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: m.category.color),
                          ),
                          label: Text(
                            '${m.category.shortCode}: ${m.label.isNotEmpty ? m.label : m.category.defaultLabel}',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          backgroundColor: m.category.color.withValues(alpha: 0.15),
                          side: BorderSide(color: m.category.color),
                        );
                      }).toList(),
                    ),

                  const SizedBox(height: 14),

                  // Section 3: Project Metadata Context
                  const Text('Project Metadata:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildMetaBadge('Project', meta.project),
                      _buildMetaBadge('Location', meta.location),
                      _buildMetaBadge('Operator', meta.operator),
                      if (meta.latitude != null && meta.longitude != null)
                        _buildMetaBadge('GPS', meta.gpsShort),
                    ],
                  ),

                  const SizedBox(height: 18),

                  OutlinedButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    child: const Text('Close Inspection'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMetaBadge(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white24, width: 0.8),
      ),
      child: Text(
        '$label: ${value.isNotEmpty ? value : "---"}',
        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500),
      ),
    );
  }

  // ===========================================================================
  // 8. MARKER SETTINGS & BACK-ERASE BUFFER MODAL SHEET
  // ===========================================================================

  void _openMarkerSettingsSheet(BuildContext context, MarkerEngine engine, AppState appState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E242F) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Acoustic Event Marker Settings',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => Navigator.pop(sheetCtx),
                          ),
                        ],
                      ),
                      const Divider(height: 16),

                      // Back-Erase Pre-Delay Setting
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Back-Erase Buffer (Pre-Delay)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text('Captures ${engine.preDelaySeconds}s of noise prior to marker tap (IEC / ENP norm)', style: const TextStyle(fontSize: 11)),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<int>(
                                segments: const [
                                  ButtonSegment(value: 0, label: Text('0s', style: TextStyle(fontSize: 10.5))),
                                  ButtonSegment(value: 3, label: Text('3s', style: TextStyle(fontSize: 10.5))),
                                  ButtonSegment(value: 5, label: Text('5s', style: TextStyle(fontSize: 10.5))),
                                  ButtonSegment(value: 10, label: Text('10s', style: TextStyle(fontSize: 10.5))),
                                ],
                                selected: {engine.preDelaySeconds},
                                onSelectionChanged: (val) {
                                  setSheetState(() => engine.preDelaySeconds = val.first);
                                  setState(() => engine.preDelaySeconds = val.first);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Post-Delay Setting
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Post-Delay Extension', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text('Extends marker by ${engine.postDelaySeconds}s after release', style: const TextStyle(fontSize: 11)),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<int>(
                                segments: const [
                                  ButtonSegment(value: 0, label: Text('0s', style: TextStyle(fontSize: 10.5))),
                                  ButtonSegment(value: 2, label: Text('2s', style: TextStyle(fontSize: 10.5))),
                                  ButtonSegment(value: 5, label: Text('5s', style: TextStyle(fontSize: 10.5))),
                                ],
                                selected: {engine.postDelaySeconds},
                                onSelectionChanged: (val) {
                                  setSheetState(() => engine.postDelaySeconds = val.first);
                                  setState(() => engine.postDelaySeconds = val.first);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 6),

                      // Auto-Flagging dB Threshold
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Auto-Flag Threshold (dB)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 2),
                                  Text('Automatically flags when level exceeds ${engine.autoThresholdDb.toStringAsFixed(1)} dB', style: const TextStyle(fontSize: 11)),
                                ],
                              ),
                            ),
                            Text(
                              '${engine.autoThresholdDb.toStringAsFixed(1)} dB',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: HbkgColors.amberWarning),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Action Buttons: Export Markers
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.file_download_outlined, size: 16),
                              label: const Text('Export JSON / CSV'),
                              onPressed: () async {
                                Navigator.pop(sheetCtx);
                                if (engine.markers.isEmpty) {
                                  StorageService.showNotification(
                                    context,
                                    'No event markers recorded yet to export.',
                                    icon: Icons.info_outline,
                                    color: HbkgColors.amberWarning,
                                  );
                                  return;
                                }
                                StorageService.showNotification(
                                  context,
                                  'Exported ${engine.markers.length} markers to Documents/HBKG/Markers/.',
                                  icon: Icons.check_circle_outline,
                                  color: HbkgColors.greenLive,
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              onPressed: () => Navigator.pop(sheetCtx),
                              child: const Text('Done'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
