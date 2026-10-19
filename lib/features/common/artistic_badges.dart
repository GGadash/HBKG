import 'package:flutter/material.dart';

/// Artistic brand badge for "HBK-G" and "H-B&K-G"
/// where '-' and '&' are rendered in smaller artistic typography.
class ArtisticBrandBadge extends StatelessWidget {
  final bool isLegacyVariant; // true for H-B&K-G, false for HBK-G
  final double fontSize;
  final Color? customColor;
  final bool withBackground;

  const ArtisticBrandBadge({
    super.key,
    this.isLegacyVariant = false,
    this.fontSize = 15,
    this.customColor,
    this.withBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = customColor ?? theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isLegacyVariant
        ? (isDark ? Colors.white.withValues(alpha: 0.9) : const Color(0xFF0F172A))
        : primaryColor;
    final subCharColor = isLegacyVariant
        ? (isDark ? Colors.white60 : const Color(0xFF475569))
        : primaryColor.withValues(alpha: 0.7);

    final badgeChild = isLegacyVariant
        ? _buildLegacyText(textColor, subCharColor)
        : _buildModernText(textColor, subCharColor);

    if (!withBackground) {
      return badgeChild;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: fontSize * 0.5, vertical: fontSize * 0.2),
      decoration: BoxDecoration(
        color: isLegacyVariant
            ? (isDark ? Colors.white.withValues(alpha: 0.07) : const Color(0xFFF1F5F9))
            : primaryColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(fontSize * 0.35),
        border: Border.all(
          color: isLegacyVariant
              ? (isDark ? Colors.white.withValues(alpha: 0.25) : const Color(0xFFCBD5E1))
              : primaryColor.withValues(alpha: 0.8),
          width: 1.2,
        ),
        boxShadow: isLegacyVariant
            ? null
            : [
                BoxShadow(
                  color: primaryColor.withValues(alpha: 0.15),
                  blurRadius: 6,
                  spreadRadius: 0.5,
                ),
              ],
      ),
      child: badgeChild,
    );
  }

  /// Modern: HBK-G (with smaller, narrower hyphen '-' vertically centered)
  Widget _buildModernText(Color primary, Color sub) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: 'HBK',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w900,
              fontSize: fontSize,
              letterSpacing: 1.0,
            ),
          ),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Container(
                width: fontSize * 0.26,
                height: (fontSize * 0.09).clamp(1.5, 3.0),
                decoration: BoxDecoration(
                  color: sub,
                  borderRadius: BorderRadius.circular(1.0),
                ),
              ),
            ),
          ),
          TextSpan(
            text: 'G',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w900,
              fontSize: fontSize * 1.06,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  /// Legacy: H-B&K-G (with centered narrow hyphens and vertically centered ampersand '&')
  Widget _buildLegacyText(Color primary, Color sub) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: 'H',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w800,
              fontSize: fontSize * 0.95,
            ),
          ),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Container(
                width: fontSize * 0.24,
                height: (fontSize * 0.09).clamp(1.5, 3.0),
                decoration: BoxDecoration(
                  color: sub,
                  borderRadius: BorderRadius.circular(1.0),
                ),
              ),
            ),
          ),
          TextSpan(
            text: 'B',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w800,
              fontSize: fontSize * 0.95,
            ),
          ),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.0),
              child: Transform.translate(
                offset: Offset(0, fontSize * 0.05),
                child: Text(
                  '&',
                  style: TextStyle(
                    color: sub,
                    fontWeight: FontWeight.w900,
                    fontSize: fontSize * 0.62,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
          TextSpan(
            text: 'K',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w800,
              fontSize: fontSize * 0.95,
            ),
          ),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Container(
                width: fontSize * 0.24,
                height: (fontSize * 0.09).clamp(1.5, 3.0),
                decoration: BoxDecoration(
                  color: sub,
                  borderRadius: BorderRadius.circular(1.0),
                ),
              ),
            ),
          ),
          TextSpan(
            text: 'G',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w900,
              fontSize: fontSize,
            ),
          ),
        ],
      ),
    );
  }
}
