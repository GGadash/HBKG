import 'package:flutter/material.dart';

class HbkgColors {
  // Authentic HBKG Instrument Palette
  static const Color darkBackground = Color(0xFF0F1115);
  static const Color darkSurface = Color(0xFF181B22);
  static const Color darkCard = Color(0xFF1E222B);
  static const Color darkBorder = Color(0xFF2E3442);

  // Status and Acoustic Accents
  static const Color greenLive = Color(0xFF00E676);
  static const Color greenDark = Color(0xFF00B050);
  static const Color amberWarning = Color(0xFFFF9100);
  static const Color redOverload = Color(0xFFFF3D00);
  static const Color blueSecondary = Color(0xFF00B0FF);
  static const Color purpleTertiary = Color(0xFFB388FF);

  // Text hierarchy
  static const Color textPrimary = Color(0xFFEDEDED);
  static const Color textSecondary = Color(0xFFA0A6B2);
  static const Color textMuted = Color(0xFF6B7280);

  // Theme-adaptive text colors
  static Color adaptiveTextPrimary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? textPrimary : const Color(0xFF0F172A);

  static Color adaptiveTextSecondary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? textSecondary : const Color(0xFF475569);

  // Virtual SLM Display Palette
  static const Color slmLcdBg = Color(0xFF0A0C0E);
  static const Color slmLcdText = Color(0xFFFFFFFF);
  static const Color slmLcdGreen = Color(0xFF00E676);
  static const Color slmLcdOrange = Color(0xFFFF9100);
  static const Color slmBezel = Color(0xFF252830);
}
