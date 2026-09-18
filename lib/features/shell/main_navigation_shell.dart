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
import '../settings/settings_screen.dart';
import '../slm_screen/slm_screen_view.dart';
import '../table/data_table_screen.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  // Navigation order mandated by Section 11 & 67:
  // 1. Dashboard, 2. SLM Screen, 3. Data Table, 4. Charts, 5. Device Files, 6. Export, 7. Settings, 8. Connection
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    DashboardScreen(),     // 1. Dashboard
    SlmScreenView(),       // 2. SLM Screen
    DataTableScreen(),     // 3. Data Table
    ChartsScreen(),        // 4. Charts
    DeviceFilesScreen(),   // 5. Device Files
    ExportScreen(),        // 6. Export Center
    SettingsScreen(),      // 7. Settings Editor
    ConnectionScreen(),    // 8. Connection
  ];

  final List<String> _titles = const [
    'Dashboard',
    'SLM Screen',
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: HbkgColors.greenLive.withValues(alpha: 0.15),
                    border: Border.all(color: HbkgColors.greenLive, width: 1.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    AppConstants.brandVisualHbkg,
                    style: TextStyle(
                      color: HbkgColors.greenLive,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(_titles[_selectedIndex]),
              ],
            ),
            actions: [
              // Connection Status Badge
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: appState.isDemo
                          ? HbkgColors.amberWarning.withValues(alpha: 0.15)
                          : HbkgColors.greenLive.withValues(alpha: 0.15),
                      border: Border.all(
                        color: appState.isDemo ? HbkgColors.amberWarning : HbkgColors.greenLive,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 4,
                          backgroundColor:
                              appState.isDemo ? HbkgColors.amberWarning : HbkgColors.greenLive,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          appState.isDemo ? 'DEMO' : 'CONNECTED',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: appState.isDemo ? HbkgColors.amberWarning : HbkgColors.greenLive,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // About Dialog Action
              IconButton(
                icon: const Icon(Icons.info_outline),
                tooltip: 'About HBKG',
                onPressed: () => showHbkgAboutDialog(context),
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
