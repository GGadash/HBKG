import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import 'hbkg_style.dart';

class AppThemeProvider extends ChangeNotifier {
  // Appearance order: System | Dark | Light (Default: Dark)
  ThemeMode _themeMode = ThemeMode.dark;
  ThemeSelection _themeSelection = ThemeSelection.hbkgStyle;

  ThemeMode get themeMode => _themeMode;
  ThemeSelection get themeSelection => _themeSelection;

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  void setThemeSelection(ThemeSelection selection) {
    _themeSelection = selection;
    notifyListeners();
  }

  Color get primaryAccent {
    switch (_themeSelection) {
      case ThemeSelection.hbkgStyle:
        return HbkgColors.greenLive; // #00E676
      case ThemeSelection.colorful:
        return const Color(0xFFFF4081); // Vibrant Pink / Magenta
      case ThemeSelection.blue:
        return const Color(0xFF00B0FF); // Crisp Electric Blue
      case ThemeSelection.red:
        return const Color(0xFFFF5252); // Signal Red
      case ThemeSelection.green:
        return const Color(0xFF00E676); // Emerald Green
    }
  }

  ThemeData get darkTheme {
    final accent = primaryAccent;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: HbkgColors.darkBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
        surface: HbkgColors.darkSurface,
        surfaceContainerHighest: HbkgColors.darkCard,
        outline: HbkgColors.darkBorder,
      ).copyWith(
        primary: accent,
        onSurface: HbkgColors.textPrimary,
      ),
      cardTheme: CardThemeData(
        color: HbkgColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: HbkgColors.darkBorder, width: 1),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: HbkgColors.darkSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: HbkgColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: HbkgColors.darkSurface,
        selectedIconTheme: IconThemeData(color: accent),
        selectedLabelTextStyle: TextStyle(color: accent, fontWeight: FontWeight.bold),
        indicatorColor: accent.withValues(alpha: 0.2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: accent.withValues(alpha: 0.25),
      ),
      dividerTheme: const DividerThemeData(
        color: HbkgColors.darkBorder,
        thickness: 1,
      ),
    );
  }

  ThemeData get lightTheme {
    final accent = primaryAccent;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF4F6F8),
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
        surface: Colors.white,
        surfaceContainerHighest: const Color(0xFFE9ECEF),
        outline: const Color(0xFFD1D5DB),
      ).copyWith(
        primary: accent,
        onSurface: const Color(0xFF1E293B),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Color(0xFF0F172A),
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        selectedIconTheme: IconThemeData(color: accent),
        selectedLabelTextStyle: TextStyle(color: accent, fontWeight: FontWeight.bold),
        indicatorColor: accent.withValues(alpha: 0.15),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: accent.withValues(alpha: 0.2),
      ),
    );
  }
}
