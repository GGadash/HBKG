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
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: HbkgColors.darkBorder, width: 1.0),
          foregroundColor: HbkgColors.textPrimary,
        ),
      ),
    );
  }

  ThemeData get lightTheme {
    final accent = primaryAccent;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: HbkgColors.lightBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
        surface: Colors.white,
        surfaceContainerHighest: const Color(0xFFE2E8F0),
        outline: const Color(0xFF64748B),
      ).copyWith(
        primary: accent,
        onSurface: const Color(0xFF0F172A),
        onSurfaceVariant: const Color(0xFF0F172A),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.bold),
        headlineMedium: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.bold),
        titleLarge: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
        titleSmall: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: Color(0xFF0F172A)),
        bodyMedium: TextStyle(color: Color(0xFF1E293B)),
        bodySmall: TextStyle(color: Color(0xFF1E293B)),
        labelLarge: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
        labelMedium: TextStyle(color: Color(0xFF0F172A)),
        labelSmall: TextStyle(color: Color(0xFF334155)),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1.0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Color(0xFF64748B), width: 1.2),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFF475569), width: 1.5),
          foregroundColor: const Color(0xFF0F172A),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: const Color(0xFF0F172A),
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
      listTileTheme: const ListTileThemeData(
        textColor: Color(0xFF0F172A),
        subtitleTextStyle: TextStyle(color: Color(0xFF475569), fontSize: 12),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: const TextStyle(color: Color(0xFF0F172A), fontSize: 18, fontWeight: FontWeight.bold),
        contentTextStyle: const TextStyle(color: Color(0xFF1E293B), fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.white,
        selectedIconTheme: IconThemeData(color: accent),
        selectedLabelTextStyle: TextStyle(color: accent, fontWeight: FontWeight.bold),
        indicatorColor: accent.withValues(alpha: 0.15),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: accent.withValues(alpha: 0.2),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFCBD5E1),
        thickness: 1,
      ),
      dataTableTheme: const DataTableThemeData(
        headingTextStyle: TextStyle(
          color: Color(0xFF0F172A),
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
        dataTextStyle: TextStyle(
          color: Color(0xFF1E293B),
          fontSize: 12,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: const TextStyle(color: Color(0xFF475569)),
        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFF0F172A);
            }
            return const Color(0xFF475569);
          }),
        ),
      ),
    );
  }
}
