import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/hbkg_style.dart';
import '../../about/about_dialog.dart';

/// Item definition for the mobile secondary modules hub.
class _HubItem {
  final int index;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _HubItem({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

/// Displays the mobile "More" Hub modal bottom sheet allowing 1-tap switching
/// to secondary acoustic modules without screen clutter.
Future<void> showMobileMoreSheet({
  required BuildContext context,
  required int currentIndex,
  required ValueChanged<int> onSelectIndex,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => MobileMoreSheet(
      currentIndex: currentIndex,
      onSelectIndex: onSelectIndex,
    ),
  );
}

class MobileMoreSheet extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelectIndex;

  const MobileMoreSheet({
    super.key,
    required this.currentIndex,
    required this.onSelectIndex,
  });

  static const List<_HubItem> _items = [
    _HubItem(
      index: 4,
      title: 'Connection',
      subtitle: 'Hotspot, AP & IP',
      icon: Icons.sensors_rounded,
      color: Color(0xFF0284C7),
    ),
    _HubItem(
      index: 5,
      title: 'Device Files',
      subtitle: 'SD Card BKC/CSV',
      icon: Icons.folder_shared_outlined,
      color: Color(0xFF10B981),
    ),
    _HubItem(
      index: 6,
      title: 'Export Center',
      subtitle: 'Reports & Share Sheet',
      icon: Icons.file_download_outlined,
      color: Color(0xFF8B5CF6),
    ),
    _HubItem(
      index: 7,
      title: 'Metadata',
      subtitle: 'Slots 1–9 & GPS',
      icon: Icons.tune_outlined,
      color: Color(0xFFF59E0B),
    ),
    _HubItem(
      index: 8,
      title: 'Charts & Trends',
      subtitle: 'Time History Logging',
      icon: Icons.show_chart_outlined,
      color: Color(0xFFEC4899),
    ),
    _HubItem(
      index: 9,
      title: 'Data Table',
      subtitle: 'Live Acoustic Log',
      icon: Icons.table_chart_outlined,
      color: Color(0xFF14B8A6),
    ),
    _HubItem(
      index: 10,
      title: 'Demo Studio',
      subtitle: 'Signal Simulation',
      icon: Icons.science_outlined,
      color: Color(0xFFF97316),
    ),
    _HubItem(
      index: 11,
      title: 'Settings',
      subtitle: 'Media & Folders',
      icon: Icons.settings_outlined,
      color: Color(0xFF64748B),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF131B2E) : Colors.white;
    final borderColor = isDark ? Colors.white12 : const Color(0xFFE2E8F0);

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle pill
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 6),
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black26,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.grid_view_rounded,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HBKG Studio Hub',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Select tool or system configuration',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Tools Grid
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.2,
                    ),
                    itemCount: _items.length,
                    itemBuilder: (ctx, i) {
                      final item = _items[i];
                      final isSelected = currentIndex == item.index;

                      return Material(
                        color: isSelected
                            ? item.color.withValues(alpha: 0.15)
                            : (isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF8FAFC)),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            Navigator.of(context).pop();
                            onSelectIndex(item.index);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? item.color
                                    : (isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: item.color.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(item.icon, size: 18, color: item.color),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.5,
                                          color: isSelected
                                              ? item.color
                                              : (isDark ? Colors.white : const Color(0xFF0F172A)),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.subtitle,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isDark ? Colors.white54 : Colors.black45,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 12),

                  // Quick Theme & About Strip
                  Row(
                    children: [
                      // Theme Switcher for mobile
                      Expanded(
                        child: Consumer<AppThemeProvider>(
                          builder: (context, themeProvider, _) {
                            final current = themeProvider.themeMode;
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: borderColor),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _themeOption(
                                      label: 'System',
                                      icon: Icons.computer_rounded,
                                      selected: current == ThemeMode.system,
                                      onTap: () => themeProvider.setThemeMode(ThemeMode.system),
                                    ),
                                  ),
                                  Expanded(
                                    child: _themeOption(
                                      label: 'Dark',
                                      icon: Icons.dark_mode_rounded,
                                      selected: current == ThemeMode.dark,
                                      onTap: () => themeProvider.setThemeMode(ThemeMode.dark),
                                    ),
                                  ),
                                  Expanded(
                                    child: _themeOption(
                                      label: 'Light',
                                      icon: Icons.light_mode_rounded,
                                      selected: current == ThemeMode.light,
                                      onTap: () => themeProvider.setThemeMode(ThemeMode.light),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),

                      // About Button
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          side: BorderSide(color: borderColor),
                        ),
                        icon: const Icon(Icons.info_outline_rounded, size: 16),
                        label: const Text('About', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                        onPressed: () {
                          Navigator.of(context).pop();
                          showHbkgAboutDialog(context);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _themeOption({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? HbkgColors.blueSecondary.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? HbkgColors.blueSecondary : Colors.grey,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? HbkgColors.blueSecondary : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
