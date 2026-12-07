import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../theme/app_theme.dart';
import '../about/about_dialog.dart';
import '../charts/charts_screen.dart';
import '../common/artistic_badges.dart';
import '../common/disclaimer_dialog.dart';
import 'widgets/mobile_more_sheet.dart';
import '../connection/connection_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../demo/demo_studio_screen.dart';
import '../export/export_screen.dart';
import '../files/device_files_screen.dart';
import '../frequency/frequency_analysis_screen.dart';
import '../history/time_history_screen.dart';
import '../metadata/metadata_editor_screen.dart';
import '../settings/settings_screen.dart';
import '../slm_screen/slm_screen_view.dart';
import '../table/data_table_screen.dart';

class MainNavigationShell extends StatefulWidget {
  final int initialIndex;
  final ValueNotifier<int>? navigationNotifier;
  final ValueNotifier<OctavePlotMode?>? plotModeNotifier;
  final ValueNotifier<bool>? extendRangeNotifier;

  const MainNavigationShell({
    super.key,
    this.initialIndex = 0,
    this.navigationNotifier,
    this.plotModeNotifier,
    this.extendRangeNotifier,
  });

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    widget.navigationNotifier?.addListener(_onNavNotifierChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        checkAndShowFirstRunDisclaimer(context);
      }
    });
  }

  void _onNavNotifierChanged() {
    if (mounted && widget.navigationNotifier != null) {
      setState(() {
        _selectedIndex = widget.navigationNotifier!.value;
      });
    }
  }

  @override
  void dispose() {
    widget.navigationNotifier?.removeListener(_onNavNotifierChanged);
    super.dispose();
  }

  List<Widget> get _screens => [
    DashboardScreen(
      onNavigateToFrequency: () => setState(() => _selectedIndex = 2),
      extendRangeNotifier: widget.extendRangeNotifier,
    ),                                // 0. Dashboard
    const SlmScreenView(),            // 1. SLM Screen (Live View & Hardware Remote)
    FrequencyAnalysisScreen(
      plotModeNotifier: widget.plotModeNotifier,
      extendRangeNotifier: widget.extendRangeNotifier,
    ),                                // 2. Frequency Analysis (1/3 Octave)
    const TimeHistoryScreen(),        // 3. Time History / Log
    const ConnectionScreen(),         // 4. Connection & Hardware Setup
    DeviceFilesScreen(
      onNavigateToDemo: () => setState(() => _selectedIndex = 10),
      onNavigateToFrequency: () => setState(() => _selectedIndex = 2),
    ),                                // 5. Device Files
    const ExportScreen(),             // 6. Export Center
    const MetadataEditorScreen(),     // 7. Metadata Editor (Hardware Slots & Templates)
    const ChartsScreen(),             // 8. Charts & Trends
    const DataTableScreen(),          // 9. Data Table
    const DemoStudioScreen(),         // 10. Demo Studio (Simulated Environment)
    const SettingsScreen(),           // 11. Settings Editor
  ];

  final List<String> _titles = const [
    'Dashboard',
    'SLM Screen (Live View & Hardware Remote)',
    'Frequency Analysis (1/3-Octave)',
    'Time History / Log',
    'Connection & Hardware Setup',
    'Device Files',
    'Export Center',
    'Metadata Editor (Hardware Slots & Templates)',
    'Charts & Trends',
    'Data Table',
    'Demo Studio (Simulated Environment)',
    'Settings Editor',
  ];

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final primaryColor = Theme.of(context).colorScheme.primary;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isPhoneLandscape = constraints.maxHeight < 500 && constraints.maxWidth < AppConstants.desktopBreakpoint;
        final isDesktop = constraints.maxWidth >= AppConstants.tabletBreakpoint && !isPhoneLandscape;
        final isMobile = constraints.maxWidth < AppConstants.mobileBreakpoint || isPhoneLandscape;
        final isCompact = constraints.maxWidth < 750 && !isPhoneLandscape;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 56,
            titleSpacing: isMobile ? 8 : 12,
            leading: (isMobile && _selectedIndex > 4)
                ? IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Back to Dashboard',
                    onPressed: () => setState(() => _selectedIndex = 0),
                  )
                : null,
            title: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isMobile) ...[
                    // Dual Brand Badges with centered hyphens and ampersand
                    const ArtisticBrandBadge(isLegacyVariant: false, fontSize: 14.5),
                    const SizedBox(width: 6),
                    const ArtisticBrandBadge(isLegacyVariant: true, fontSize: 12.5),
                    const SizedBox(width: 10),
                  ] else if (_selectedIndex <= 4) ...[
                    const ArtisticBrandBadge(isLegacyVariant: false, fontSize: 13.5),
                    const SizedBox(width: 6),
                  ],
                  if (!isCompact || (isMobile && _selectedIndex > 4))
                    Text(
                      _titles[_selectedIndex],
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            actions: isMobile
                ? [
                    _buildMobileThemeButton(context, primaryColor),
                    _buildMobileStatusIndicator(appState, primaryColor),
                    IconButton(
                      icon: const Icon(Icons.info_outline_rounded, size: 20),
                      tooltip: 'About HBKG',
                      onPressed: () => showHbkgAboutDialog(context),
                    ),
                    const SizedBox(width: 4),
                  ]
                : [
                    // Equal-width System | Dark | Light Toggle in Window Header
                    _buildThemeModeSelector(context, primaryColor),
                    const SizedBox(width: 8),

              // Connected Instrument Identity Banner (Accurate, never assumed)
              Builder(
                builder: (ctx) {
                  final isDark = Theme.of(ctx).brightness == Brightness.dark;
                  final containerBg = isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9);
                  final containerBorder = isDark ? Colors.white12 : const Color(0xFFCBD5E1);
                  final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
                  final textSecondary = isDark ? Colors.white60 : const Color(0xFF475569);

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: containerBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: containerBorder),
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
                                  : (appState.isDemo ? const Color(0xFFEA580C) : textSecondary),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              appState.isConnected
                                  ? '${appState.deviceInfo.model} (${appState.deviceInfo.serialNumber})'
                                  : (appState.isDemo
                                      ? 'DEMO VIRTUAL SIMULATOR (SIMULATED DATA)'
                                      : 'No Instrument Connected'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: (appState.isConnected || appState.isDemo)
                                    ? (appState.isDemo ? const Color(0xFFEA580C) : textPrimary)
                                    : textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Connection Status Indicator
              Builder(
                builder: (ctx) {
                  final isDark = Theme.of(ctx).brightness == Brightness.dark;
                  final inactiveBg = isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9);
                  final inactiveBorder = isDark ? Colors.white24 : const Color(0xFFCBD5E1);
                  final inactiveText = isDark ? Colors.white60 : const Color(0xFF475569);

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: appState.isConnected
                              ? primaryColor.withValues(alpha: 0.15)
                              : (appState.isDemo
                                  ? const Color(0xFFEA580C).withValues(alpha: 0.20)
                                  : inactiveBg),
                          border: Border.all(
                            color: appState.isConnected
                                ? primaryColor
                                : (appState.isDemo ? const Color(0xFFEA580C) : inactiveBorder),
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
                                  : (appState.isDemo ? const Color(0xFFEA580C) : inactiveText),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              appState.isConnected
                                  ? 'ONLINE'
                                  : (appState.isDemo ? 'DEMO ACTIVE' : 'OFFLINE'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: appState.isConnected
                                    ? primaryColor
                                    : (appState.isDemo ? const Color(0xFFEA580C) : inactiveText),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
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
          body: Column(
            children: [
              Consumer<AppState>(
                builder: (context, appState, _) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (appState.isPreviewOnly)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          color: Colors.amber.shade900,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.warning_amber_rounded, size: 16, color: Colors.white),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'PREVIEW MODE (Agreement Declined) — Hardware control disabled.',
                                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () => showDisclaimerDialog(context, isFirstRun: false),
                                borderRadius: BorderRadius.circular(4),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black26,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: Colors.white70, width: 0.8),
                                  ),
                                  child: const Text(
                                    'Review & Accept Agreement',
                                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (appState.isDemo && isDesktop)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFFC2410C), Color(0xFFEA580C)], // High-visibility safety orange warning
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.science_outlined, size: 15, color: Colors.white),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'DEMO SIMULATION ACTIVE — SYNTHETIC ACOUSTIC DATA (NOT REAL MEASUREMENTS FROM PHYSICAL SLM)',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.3,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () => appState.deactivateDemoMode(),
                                borderRadius: BorderRadius.circular(4),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black26,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: Colors.white70, width: 0.8),
                                  ),
                                  child: const Text(
                                    'Stop Demo',
                                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
              Expanded(
                child: isDesktop
                    ? Row(
                        children: [
                    // Navigation Rail on wide screens (scrollable to prevent overflow on small vertical viewports)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: constraints.maxHeight),
                            child: IntrinsicHeight(
                              child: NavigationRail(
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
                                    icon: Icon(Icons.history_toggle_off_outlined),
                                    selectedIcon: Icon(Icons.history_toggle_off),
                                    label: Text('History'),
                                  ),
                                  NavigationRailDestination(
                                    icon: Icon(Icons.link_outlined),
                                    selectedIcon: Icon(Icons.link),
                                    label: Text('Connection'),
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
                                    icon: Icon(Icons.tune_outlined),
                                    selectedIcon: Icon(Icons.tune),
                                    label: Text('Metadata'),
                                  ),
                                  NavigationRailDestination(
                                    icon: Icon(Icons.show_chart_outlined),
                                    selectedIcon: Icon(Icons.show_chart),
                                    label: Text('Charts'),
                                  ),
                                  NavigationRailDestination(
                                    icon: Icon(Icons.table_chart_outlined),
                                    selectedIcon: Icon(Icons.table_chart),
                                    label: Text('Data Table'),
                                  ),
                                  NavigationRailDestination(
                                    icon: Icon(Icons.science_outlined),
                                    selectedIcon: Icon(Icons.science),
                                    label: Text('Demo Studio'),
                                  ),
                                  NavigationRailDestination(
                                    icon: Icon(Icons.settings_outlined),
                                    selectedIcon: Icon(Icons.settings),
                                    label: Text('Settings'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: _screens[_selectedIndex]),
                  ],
                )
              : _screens[_selectedIndex],
              ),
            ],
          ),
          bottomNavigationBar: isDesktop
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex <= 4 ? _selectedIndex : 5,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  onDestinationSelected: (index) {
                    if (index < 5) {
                      setState(() => _selectedIndex = index);
                    } else {
                      showMobileMoreSheet(
                        context: context,
                        currentIndex: _selectedIndex,
                        onSelectIndex: (newIndex) {
                          setState(() => _selectedIndex = newIndex);
                        },
                      );
                    }
                  },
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
                      label: 'Spectrum',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.history_toggle_off_outlined),
                      selectedIcon: Icon(Icons.history_toggle_off),
                      label: 'History',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.link_outlined),
                      selectedIcon: Icon(Icons.link),
                      label: 'Connect',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.grid_view_outlined),
                      selectedIcon: Icon(Icons.grid_view),
                      label: 'More',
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final containerBg = isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9);
    final containerBorder = isDark ? Colors.white12 : const Color(0xFFCBD5E1);
    final textSecondary = isDark ? Colors.white70 : const Color(0xFF475569);

    return Container(
      height: 30,
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: containerBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildThemeToggleOption(
            emoji: '💻',
            icon: Icons.computer,
            label: 'System',
            isSelected: current == ThemeMode.system,
            accent: accent,
            inactiveColor: textSecondary,
            onTap: () => themeProvider.setThemeMode(ThemeMode.system),
          ),
          Container(width: 1, height: 16, color: containerBorder),
          _buildThemeToggleOption(
            emoji: '🌙',
            icon: Icons.dark_mode_outlined,
            label: 'Dark',
            isSelected: current == ThemeMode.dark,
            accent: accent,
            inactiveColor: textSecondary,
            onTap: () => themeProvider.setThemeMode(ThemeMode.dark),
          ),
          Container(width: 1, height: 16, color: containerBorder),
          _buildThemeToggleOption(
            emoji: '☀️',
            icon: Icons.light_mode_outlined,
            label: 'Light',
            isSelected: current == ThemeMode.light,
            accent: accent,
            inactiveColor: textSecondary,
            onTap: () => themeProvider.setThemeMode(ThemeMode.light),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeToggleOption({
    required String emoji,
    required IconData icon,
    required String label,
    required bool isSelected,
    required Color accent,
    required Color inactiveColor,
    required VoidCallback onTap,
  }) {
    final color = isSelected ? accent : inactiveColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? accent.withValues(alpha: 0.22) : Colors.transparent,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              emoji,
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Compact Mobile Theme Button: cycles through System -> Dark -> Light -> System
  Widget _buildMobileThemeButton(BuildContext context, Color accent) {
    final themeProvider = context.watch<AppThemeProvider>();
    final current = themeProvider.themeMode;
    final icon = current == ThemeMode.dark
        ? Icons.dark_mode_rounded
        : (current == ThemeMode.light ? Icons.light_mode_rounded : Icons.computer_rounded);

    return IconButton(
      icon: Icon(icon, size: 20, color: accent),
      tooltip: 'Theme: ${current == ThemeMode.system ? "System" : (current == ThemeMode.dark ? "Dark" : "Light")}',
      onPressed: () {
        final next = current == ThemeMode.system
            ? ThemeMode.dark
            : (current == ThemeMode.dark ? ThemeMode.light : ThemeMode.system);
        themeProvider.setThemeMode(next);
      },
    );
  }

  /// Compact Mobile Connection Status Indicator
  Widget _buildMobileStatusIndicator(AppState appState, Color primaryColor) {
    final statusColor = appState.isConnected
        ? primaryColor
        : (appState.isDemo ? const Color(0xFFEA580C) : const Color(0xFF94A3B8));
    final statusText = appState.isConnected
        ? 'LIVE'
        : (appState.isDemo ? 'DEMO ACTIVE' : 'OFFLINE');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: statusColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 3, backgroundColor: statusColor),
          const SizedBox(width: 4),
          Text(
            statusText,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
          ),
        ],
      ),
    );
  }
}

