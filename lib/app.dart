import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/app_state.dart';
import 'core/constants/app_constants.dart';
import 'core/session/session_manager.dart';
import 'features/frequency/widgets/octave_analysis_report.dart';
import 'features/shell/main_navigation_shell.dart';
import 'theme/app_theme.dart';

class HbkgApp extends StatelessWidget {
  final int initialIndex;
  final ValueNotifier<int>? navigationNotifier;
  final ValueNotifier<OctavePlotMode?>? plotModeNotifier;
  final ValueNotifier<bool>? extendRangeNotifier;
  final GlobalKey? repaintBoundaryKey;
  final GlobalKey<NavigatorState>? navigatorKey;

  const HbkgApp({
    super.key,
    this.initialIndex = 0,
    this.navigationNotifier,
    this.plotModeNotifier,
    this.extendRangeNotifier,
    this.repaintBoundaryKey,
    this.navigatorKey,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppThemeProvider()),
        ChangeNotifierProvider(create: (_) => SessionManager()),
        ChangeNotifierProxyProvider<SessionManager, AppState>(
          create: (ctx) => AppState(sessionManager: ctx.read<SessionManager>()),
          update: (ctx, sessionMgr, prev) => prev ?? AppState(sessionManager: sessionMgr),
        ),
      ],
      child: Consumer<AppThemeProvider>(
        builder: (context, themeProvider, child) {
          final shell = MainNavigationShell(
            initialIndex: initialIndex,
            navigationNotifier: navigationNotifier,
            plotModeNotifier: plotModeNotifier,
            extendRangeNotifier: extendRangeNotifier,
          );

          return MaterialApp(
            navigatorKey: navigatorKey,
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: themeProvider.themeMode, // System | Dark | Light (Default: Dark)
            builder: (context, childWidget) {
              if (repaintBoundaryKey != null) {
                return RepaintBoundary(key: repaintBoundaryKey, child: childWidget!);
              }
              return childWidget!;
            },
            home: shell,
          );
        },
      ),
    );
  }
}
