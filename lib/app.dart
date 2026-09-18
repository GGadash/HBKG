import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/app_state.dart';
import 'core/constants/app_constants.dart';
import 'core/session/session_manager.dart';
import 'features/shell/main_navigation_shell.dart';
import 'theme/app_theme.dart';

class HbkgApp extends StatelessWidget {
  const HbkgApp({super.key});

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
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: themeProvider.themeMode, // System | Dark | Light (Default: Dark)
            home: const MainNavigationShell(),
          );
        },
      ),
    );
  }
}
