import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';

/// Metadata definition for acoustic parameters in the dashboard catalog.
class AcousticParameterInfo {
  final String key;
  final String title;
  final String subtitle;
  final String category; // 'A-Weighted', 'C-Weighted', 'Z-Weighted Flat', 'Compliance & Analysis', 'Percentile'
  final bool isAvailableNow;
  final String? note;

  const AcousticParameterInfo({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.category,
    this.isAvailableNow = true,
    this.note,
  });
}

/// Comprehensive catalog of SLM acoustic parameters
const List<AcousticParameterInfo> allSlmParameterCatalog = [
  // Primary Leq & Percentiles (Requested top order)
  AcousticParameterInfo(
    key: 'LAeq',
    title: 'LAeq',
    subtitle: 'Cumulative Integrating Leq (Continuous Equivalent)',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LAF10',
    title: 'LAF10',
    subtitle: 'Statistical Percentile Level exceeded 10% of time (Peak events)',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAF50',
    title: 'LAF50',
    subtitle: 'Statistical Percentile Level exceeded 50% of time (Median noise)',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAF90',
    title: 'LAF90',
    subtitle: 'Statistical Percentile Level exceeded 90% of time (Background floor)',
    category: 'Percentiles (Statistical)',
  ),
  AcousticParameterInfo(
    key: 'LAIeq - LAFeq',
    title: 'LAIeq - LAFeq',
    subtitle: 'Impulsive Prominence Penalty (KI acoustic indicator)',
    category: 'Compliance & Analysis',
  ),
  AcousticParameterInfo(
    key: 'LCFeq - LAFeq',
    title: 'LCFeq - LAFeq',
    subtitle: 'Low-Frequency Dominance Balance (C - A eq differential)',
    category: 'Compliance & Analysis',
  ),
  AcousticParameterInfo(
    key: 'LAF',
    title: 'LAF',
    subtitle: 'Live Fast A-Weighted Sound Level (125 ms rise/fall)',
    category: 'Instantaneous A-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LAS',
    title: 'LAS',
    subtitle: 'Live Slow A-Weighted Sound Level (1000 ms rise/fall)',
    category: 'Instantaneous A-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LAI',
    title: 'LAI',
    subtitle: 'Live Impulse A-Weighted Sound Level (35 ms rise, 1500 ms decay)',
    category: 'Instantaneous A-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LCF',
    title: 'LCF',
    subtitle: 'Live Fast C-Weighted Sound Level (Machinery & low-frequency)',
    category: 'Instantaneous C-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LZF',
    title: 'LZF',
    subtitle: 'Live Fast Flat Z-Weighted Sound Level (Zero frequency weighting)',
    category: 'Instantaneous Z-Weighted',
  ),
  AcousticParameterInfo(
    key: 'LAeq,t',
    title: 'LAeq,t',
    subtitle: 'Live Short-Term Leq (~125ms continuous sub-interval)',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LCeq',
    title: 'LCeq',
    subtitle: 'Cumulative C-Weighted Integrating Leq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LZeq',
    title: 'LZeq',
    subtitle: 'Cumulative Flat Z-Weighted Integrating Leq',
    category: 'Integrating Leq',
  ),
  AcousticParameterInfo(
    key: 'LCpeak,1s',
    title: 'LCpeak,1s',
    subtitle: 'Live Short-Term 1-Second C-Weighted Peak Level',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LCpeak',
    title: 'LCpeak',
    subtitle: 'Cumulative Measurement C-Weighted Peak Level',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LZpeak',
    title: 'LZpeak',
    subtitle: 'Cumulative Measurement Flat Z-Weighted Peak Level',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LAFmax',
    title: 'LAFmax',
    subtitle: 'Maximum Fast A-Weighted Level recorded during run',
    category: 'Peaks & Extrema',
  ),
  AcousticParameterInfo(
    key: 'LAFmin',
    title: 'LAFmin',
    subtitle: 'Minimum Fast A-Weighted Level recorded during run',
    category: 'Peaks & Extrema',
  ),

  // Extended / Upcoming parameters planned for future firmware profile updates
  AcousticParameterInfo(
    key: 'LAF5',
    title: 'LAF5',
    subtitle: 'Statistical Percentile Level exceeded 5% of measurement time',
    category: 'Percentiles (Statistical)',
    isAvailableNow: false,
    note: 'Coming in upcoming B&K 2255 setup template release.',
  ),
  AcousticParameterInfo(
    key: 'LAF95',
    title: 'LAF95',
    subtitle: 'Statistical Percentile Level exceeded 95% of measurement time',
    category: 'Percentiles (Statistical)',
    isAvailableNow: false,
    note: 'Coming in upcoming B&K 2255 setup template release.',
  ),
  AcousticParameterInfo(
    key: 'LCS',
    title: 'LCS',
    subtitle: 'Live Slow C-Weighted Sound Level',
    category: 'Instantaneous C-Weighted',
    isAvailableNow: false,
    note: 'Requires template with multi-detector streaming enabled.',
  ),
  AcousticParameterInfo(
    key: 'LZS',
    title: 'LZS',
    subtitle: 'Live Slow Flat Z-Weighted Sound Level',
    category: 'Instantaneous Z-Weighted',
    isAvailableNow: false,
    note: 'Requires template with multi-detector streaming enabled.',
  ),
  AcousticParameterInfo(
    key: 'LCI',
    title: 'LCI',
    subtitle: 'Live Impulse C-Weighted Sound Level',
    category: 'Instantaneous C-Weighted',
    isAvailableNow: false,
    note: 'Requires template with impulse detector enabled.',
  ),
  AcousticParameterInfo(
    key: 'LZI',
    title: 'LZI',
    subtitle: 'Live Impulse Flat Z-Weighted Sound Level',
    category: 'Instantaneous Z-Weighted',
    isAvailableNow: false,
    note: 'Requires template with impulse detector enabled.',
  ),
  AcousticParameterInfo(
    key: 'LAeq,mov',
    title: 'LAeq,mov',
    subtitle: 'Running Moving-Window Equivalent Sound Level (Sliding Leq)',
    category: 'Integrating Leq',
    isAvailableNow: false,
    note: 'Firmware sliding window accumulator profile.',
  ),
  AcousticParameterInfo(
    key: 'SEL',
    title: 'SEL (LAE)',
    subtitle: 'Sound Exposure Level normalized to 1-second reference',
    category: 'Compliance & Analysis',
    isAvailableNow: false,
    note: 'ISO 1996 sound exposure integration.',
  ),
  AcousticParameterInfo(
    key: 'TWA',
    title: 'TWA',
    subtitle: 'Time-Weighted Average (8-hour occupational exposure norm)',
    category: 'Occupational Health',
    isAvailableNow: false,
    note: 'OSHA / NIOSH occupational assessment profile.',
  ),
  AcousticParameterInfo(
    key: 'DOSE',
    title: 'Noise Dose %',
    subtitle: 'Accumulated daily noise dose percentage',
    category: 'Occupational Health',
    isAvailableNow: false,
    note: 'OSHA / ACGIH dosimetry profile.',
  ),
];

/// Opens the Parameter Customization dialog for Desktop and Mobile views
void showDashboardParameterDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => const DashboardParameterDialog(),
  );
}

class DashboardParameterDialog extends StatefulWidget {
  const DashboardParameterDialog({super.key});

  @override
  State<DashboardParameterDialog> createState() => _DashboardParameterDialogState();
}

class _DashboardParameterDialogState extends State<DashboardParameterDialog> {
  late List<String> _order;
  late Set<String> _enabled;
  late String _arrangement;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    _order = List.of(appState.dashboardParameterOrder);
    _enabled = Set.of(appState.dashboardEnabledParameters);
    _arrangement = appState.mobileParameterArrangement;
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      if (oldIndex < newIndex) {
        newIndex -= 1;
      }
      final item = _order.removeAt(oldIndex);
      _order.insert(newIndex, item);
    });
  }

  void _toggleParam(String param, bool? value) {
    setState(() {
      if (value == true) {
        _enabled.add(param);
        if (!_order.contains(param)) {
          _order.add(param);
        }
      } else {
        _enabled.remove(param);
      }
    });
  }

  void _save(AppState appState) {
    appState.setDashboardParameterOrder(_order);
    for (final p in _order) {
      appState.toggleDashboardParameter(p, _enabled.contains(p));
    }
    appState.setMobileParameterArrangement(_arrangement);
    Navigator.of(context).pop();
  }

  void _showAddParametersCatalog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _AddParametersCatalogSheet(
          currentOrder: _order,
          onAddParam: (paramKey) {
            setState(() {
              if (!_order.contains(paramKey)) {
                _order.add(paramKey);
              }
              _enabled.add(paramKey);
            });
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 580,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dialog Header
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: accent.withValues(alpha: 0.15),
                    child: Icon(Icons.tune, color: accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customize Dashboard Parameters',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Reorder by dragging handles, toggle visibility, or add metrics',
                          style: TextStyle(fontSize: 12, color: Colors.white70),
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
              const Divider(height: 24),

              // Mobile View Grid Arrangement Setting
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.grid_view, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'Mobile Grid Layout',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'auto', label: Text('Auto', style: TextStyle(fontSize: 11))),
                        ButtonSegment(value: '2x2', label: Text('2x2', style: TextStyle(fontSize: 11))),
                        ButtonSegment(value: '3x3', label: Text('3x3', style: TextStyle(fontSize: 11))),
                      ],
                      selected: {_arrangement},
                      onSelectionChanged: (val) {
                        setState(() => _arrangement = val.first);
                      },
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Reorderable Parameter List Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Active Parameters (${_enabled.length} selected of ${_order.length})',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Parameters', style: TextStyle(fontSize: 12)),
                    onPressed: () => _showAddParametersCatalog(context),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Reorderable List
              Expanded(
                child: Material(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ReorderableListView.builder(
                      itemCount: _order.length,
                      // ignore: deprecated_member_use
                      onReorder: _onReorder,
                      itemBuilder: (context, index) {
                        final paramKey = _order[index];
                        final isChecked = _enabled.contains(paramKey);
                        final info = allSlmParameterCatalog.firstWhere(
                          (c) => c.key == paramKey,
                          orElse: () => AcousticParameterInfo(
                            key: paramKey,
                            title: paramKey,
                            subtitle: 'Custom Parameter',
                            category: 'Custom',
                          ),
                        );

                        return Container(
                          key: ValueKey(paramKey),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                                width: 0.5,
                              ),
                            ),
                          ),
                          child: Material(
                            type: MaterialType.transparency,
                            child: CheckboxListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.only(left: 6, right: 12),
                              secondary: ReorderableDragStartListener(
                                index: index,
                                child: const Icon(Icons.drag_handle, color: Colors.white38),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    info.title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: isChecked ? null : Colors.white38,
                                    ),
                                  ),
                                  if (index == 0) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: accent.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'HERO (1st)',
                                        style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: accent),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              subtitle: Text(
                                info.subtitle,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isChecked ? Colors.white60 : Colors.white24,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              value: isChecked,
                              onChanged: (val) => _toggleParam(paramKey, val),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

              const SizedBox(height: 14),

              // Bottom Action Bar: Reset to Default, Cancel, Apply
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: 8,
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.restore, size: 16),
                    label: const Text('Reset to Default', style: TextStyle(fontSize: 12)),
                    onPressed: () {
                      setState(() {
                        _order = List.of(AppState.defaultDashboardParameters);
                        _enabled = Set.of(AppState.defaultDashboardParameters);
                        _arrangement = 'auto';
                      });
                    },
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton.icon(
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Save & Apply'),
                    onPressed: () => _save(appState),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Catalog Modal Bottom Sheet showing All Available & Upcoming SLM Parameters
class _AddParametersCatalogSheet extends StatelessWidget {
  final List<String> currentOrder;
  final ValueChanged<String> onAddParam;

  const _AddParametersCatalogSheet({
    required this.currentOrder,
    required this.onAddParam,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;

    return Material(
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      elevation: 16,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.75,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag pill
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          const SizedBox(height: 12),

          Row(
            children: [
              const Icon(Icons.library_add, size: 22),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'All Available Parameters',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Select parameters to add to your live dashboard layout',
                      style: TextStyle(fontSize: 11, color: Colors.white60),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const Divider(),

          // Information banner regarding future release parameters
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: accent.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: accent),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Future Releases Notice: Active parameters read directly from SLM Web-XI streaming. Extended metrics marked with "Future Release" will be populated in upcoming firmware profiles.',
                    style: TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),

          // Scrollable List of Catalog Parameters
          Expanded(
            child: ListView.builder(
              itemCount: allSlmParameterCatalog.length,
              itemBuilder: (context, index) {
                final item = allSlmParameterCatalog[index];
                final isAdded = currentOrder.contains(item.key);

                return ListTile(
                  dense: true,
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.category,
                          style: const TextStyle(fontSize: 8.5, color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    item.subtitle,
                    style: const TextStyle(fontSize: 11, color: Colors.white60),
                  ),
                  trailing: isAdded
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.green.shade400, width: 0.8),
                          ),
                          child: const Text(
                            'Added',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.greenAccent),
                          ),
                        )
                      : (item.isAvailableNow
                          ? FilledButton.tonal(
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Add', style: TextStyle(fontSize: 11)),
                              onPressed: () {
                                onAddParam(item.key);
                                Navigator.of(context).pop();
                              },
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.amber.shade400, width: 0.8),
                              ),
                              child: const Text(
                                'Future Release',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amberAccent),
                              ),
                            )),
                  onTap: () {
                    if (isAdded) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${item.title} is already active on your dashboard.'),
                          duration: const Duration(seconds: 1),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    } else if (item.isAvailableNow) {
                      onAddParam(item.key);
                      Navigator.of(context).pop();
                    } else {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(item.title),
                          content: Text(
                            '${item.subtitle}\n\n${item.note ?? "This parameter will be available in upcoming B&K 2255 firmware releases."}',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    ),
    );
  }
}
