import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/hbkg_style.dart';
import '../about/about_dialog.dart';
import '../charts/charts_screen.dart';
import '../common/artistic_badges.dart';
import '../connection/connection_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../demo/demo_studio_screen.dart';
import '../export/export_screen.dart';
import '../files/device_files_screen.dart';
import '../frequency/frequency_analysis_screen.dart';
import '../settings/settings_screen.dart';
import '../slm_screen/slm_screen_view.dart';
import '../table/data_table_screen.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    DashboardScreen(),          // 0. Dashboard
    SlmScreenView(),            // 1. SLM Screen (Live View & Hardware Remote)
    FrequencyAnalysisScreen(),  // 2. Frequency Analysis (1/3 Octave)
    DataTableScreen(),          // 3. Data Table
    ChartsScreen(),             // 4. Charts
    DeviceFilesScreen(),        // 5. Device Files
    ExportScreen(),             // 6. Export Center
    SettingsScreen(),           // 7. Settings Editor
    ConnectionScreen(),         // 8. Connection
    DemoStudioScreen(),         // 9. Demo Studio (Isolated)
  ];

  final List<String> _titles = const [
    'Dashboard',
    'SLM Screen (Live View & Hardware Remote)',
    'Frequency Analysis (1/3-Octave)',
    'Data Table',
    'Charts & Trends',
    'Device Files',
    'Export Center',
    'Settings Editor',
    'Connection & Hardware Setup',
    'Demo Studio (Simulated Environment)',
  ];

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final primaryColor = Theme.of(context).colorScheme.primary;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 950;
        final isCompact = constraints.maxWidth < 750;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 56,
            titleSpacing: 12,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dual Brand Badges with smaller '-' and '&'
                const ArtisticBrandBadge(isLegacyVariant: false, fontSize: 13),
                const SizedBox(width: 6),
                const ArtisticBrandBadge(isLegacyVariant: true, fontSize: 11),
                const SizedBox(width: 10),
                if (!isCompact)
                  Flexible(
                    child: Text(
                      _titles[_selectedIndex],
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
            actions: [
              // Equal-width System | Dark | Light Toggle in Window Header
              _buildThemeModeSelector(context, primaryColor),
              const SizedBox(width: 8),

              // Connected Instrument Identity Banner (Accurate, never assumed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          appState.isConnected
                              ? Icons.sensors
                              : (appState.isDemo ? Icons.science_outlined : Icons.sensors_off_outlined),
                          size: 15,
                          color: appState.isConnected
                              ? primaryColor
                              : (appState.isDemo ? HbkgColors.amberWarning : Colors.white38),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          appState.isConnected
                              ? '${appState.deviceInfo.model} (${appState.deviceInfo.serialNumber})'
                              : (appState.isDemo
                                  ? 'Demo (HBK 2255 Simulated)'
                                  : 'No Instrument Connected'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: appState.isConnected || appState.isDemo
                                ? Colors.white
                                : Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Connection Status Indicator
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: appState.isConnected
                          ? primaryColor.withValues(alpha: 0.15)
                          : (appState.isDemo
                              ? HbkgColors.amberWarning.withValues(alpha: 0.15)
                              : Colors.white.withValues(alpha: 0.05)),
                      border: Border.all(
                        color: appState.isConnected
                            ? primaryColor
                            : (appState.isDemo ? HbkgColors.amberWarning : Colors.white24),
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 3.5,
                          backgroundColor: appState.isConnected
                              ? primaryColor
                              : (appState.isDemo ? HbkgColors.amberWarning : Colors.white38),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          appState.isConnected
                              ? 'ONLINE'
                              : (appState.isDemo ? 'DEMO' : 'OFFLINE'),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: appState.isConnected
                                ? primaryColor
                                : (appState.isDemo ? HbkgColors.amberWarning : Colors.white60),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Prominent About HBKG Button
              Padding(
                padding: const EdgeInsets.only(left: 4.0, right: 12.0),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    side: BorderSide(color: primaryColor.withValues(alpha: 0.6)),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.info_outline, size: 16),
                  label: const Text(
                    'About',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                  onPressed: () => showHbkgAboutDialog(context),
                ),
              ),
            ],
          ),
          body: isWide
              ? Row(
                  children: [
                    // Navigation Rail on wide screens
                    NavigationRail(
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (index) => setState(() => _selectedIndex = index),
                      labelType: NavigationRailLabelType.all,
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.dashboard_outlined),
                          selectedIcon: Icon(Icons.dashboard),
                          label: Text('Dashboard'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.screenshot_monitor_outlined),
                          selectedIcon: Icon(Icons.screenshot_monitor),
                          label: Text('SLM Screen'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.equalizer_outlined),
                          selectedIcon: Icon(Icons.equalizer),
                          label: Text('Frequency'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.table_chart_outlined),
                          selectedIcon: Icon(Icons.table_chart),
                          label: Text('Data Table'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.show_chart_outlined),
                          selectedIcon: Icon(Icons.show_chart),
                          label: Text('Charts'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.folder_outlined),
                          selectedIcon: Icon(Icons.folder),
                          label: Text('Files'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.file_download_outlined),
                          selectedIcon: Icon(Icons.file_download),
                          label: Text('Export'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.settings_outlined),
                          selectedIcon: Icon(Icons.settings),
                          label: Text('Settings'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.link_outlined),
                          selectedIcon: Icon(Icons.link),
                          label: Text('Connection'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.science_outlined),
                          selectedIcon: Icon(Icons.science),
                          label: Text('Demo Studio'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: _screens[_selectedIndex]),
                  ],
                )
              : _screens[_selectedIndex],
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) => setState(() => _selectedIndex = index),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard),
                      label: 'Dashboard',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.screenshot_monitor_outlined),
                      selectedIcon: Icon(Icons.screenshot_monitor),
                      label: 'SLM',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.equalizer_outlined),
                      selectedIcon: Icon(Icons.equalizer),
                      label: 'Frequency',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.table_chart_outlined),
                      selectedIcon: Icon(Icons.table_chart),
                      label: 'Table',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.show_chart_outlined),
                      selectedIcon: Icon(Icons.show_chart),
                      label: 'Charts',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.science_outlined),
                      selectedIcon: Icon(Icons.science),
                      label: 'Demo',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings),
                      label: 'Settings',
                    ),
                  ],
                ),
        );
      },
    );
  }

  /// Equal-width System | Dark | Light Toggle in Window Header
  Widget _buildThemeModeSelector(BuildContext context, Color accent) {
    final themeProvider = context.watch<AppThemeProvider>();
    final current = themeProvider.themeMode;

    return Container(
      height: 30,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildThemeToggleOption(
            label: 'System',
            isSelected: current == ThemeMode.system,
            accent: accent,
            onTap: () => themeProvider.setThemeMode(ThemeMode.system),
          ),
          Container(width: 1, height: 16, color: Colors.white12),
          _buildThemeToggleOption(
            label: 'Dark',
            isSelected: current == ThemeMode.dark,
            accent: accent,
            onTap: () => themeProvider.setThemeMode(ThemeMode.dark),
          ),
          Container(width: 1, height: 16, color: Colors.white12),
          _buildThemeToggleOption(
            label: 'Light',
            isSelected: current == ThemeMode.light,
            accent: accent,
            onTap: () => themeProvider.setThemeMode(ThemeMode.light),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeToggleOption({
    required String label,
    required bool isSelected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: Container(
        width: 58,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? accent.withValues(alpha: 0.25) : Colors.transparent,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? accent : Colors.white70,
          ),
        ),
      ),
    );
  }
}
