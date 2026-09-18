import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../theme/hbkg_style.dart';
import '../about/about_dialog.dart';
import '../charts/charts_screen.dart';
import '../connection/connection_screen.dart';
import '../dashboard/dashboard_screen.dart';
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
    SlmScreenView(),            // 1. SLM Screen
    FrequencyAnalysisScreen(),  // 2. Frequency Analysis (1/3 Octave)
    DataTableScreen(),          // 3. Data Table
    ChartsScreen(),             // 4. Charts
    DeviceFilesScreen(),        // 5. Device Files
    ExportScreen(),             // 6. Export Center
    SettingsScreen(),           // 7. Settings Editor
    ConnectionScreen(),         // 8. Connection
  ];

  final List<String> _titles = const [
    'Dashboard',
    'SLM Screen',
    'Frequency Analysis (1/3-Octave)',
    'Data Table',
    'Charts & Trends',
    'Device Files',
    'Export Center',
    'Settings Editor',
    'Connection',
  ];

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final primaryColor = Theme.of(context).colorScheme.primary;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 850;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dual Brand Badges: HBK-G & H-B&K-G
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.15),
                    border: Border.all(color: primaryColor, width: 1.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    AppConstants.brandVisualHbkg,
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    border: Border.all(color: Colors.white24, width: 1.0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    AppConstants.brandVisualLegacy,
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    _titles[_selectedIndex],
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              // Connected Instrument Full Name Banner
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.speaker_phone, size: 15, color: primaryColor),
                        const SizedBox(width: 6),
                        Text(
                          appState.isDemo
                              ? AppConstants.defaultInstrumentLabel
                              : '${appState.deviceInfo.model} (${appState.deviceInfo.serialNumber})',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Connection Status Badge
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: appState.isDemo
                          ? HbkgColors.amberWarning.withValues(alpha: 0.15)
                          : primaryColor.withValues(alpha: 0.15),
                      border: Border.all(
                        color: appState.isDemo ? HbkgColors.amberWarning : primaryColor,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 4,
                          backgroundColor:
                              appState.isDemo ? HbkgColors.amberWarning : primaryColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          appState.isDemo ? 'DEMO' : 'CONNECTED',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: appState.isDemo ? HbkgColors.amberWarning : primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Prominent About HBKG Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    side: BorderSide(color: primaryColor.withValues(alpha: 0.6)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  icon: const Icon(Icons.info_outline, size: 18),
                  label: const Text(
                    'About HBKG',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  onPressed: () => showHbkgAboutDialog(context),
                ),
              ),
            ],
          ),
          body: isWide
              ? Row(
                  children: [
                    // Navigation Rail on wide screens (Desktop / Tablet Landscape)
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
                      icon: Icon(Icons.file_download_outlined),
                      selectedIcon: Icon(Icons.file_download),
                      label: 'Export',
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
}
