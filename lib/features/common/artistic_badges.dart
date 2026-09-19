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
    this.fontSize = 14,
    this.customColor,
    this.withBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = customColor ?? theme.colorScheme.primary;
    final textColor = isLegacyVariant ? Colors.white.withValues(alpha: 0.9) : primaryColor;
    final subCharColor = isLegacyVariant ? Colors.white60 : primaryColor.withValues(alpha: 0.7);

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
            ? Colors.white.withValues(alpha: 0.07)
            : primaryColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(fontSize * 0.35),
        border: Border.all(
          color: isLegacyVariant
              ? Colors.white.withValues(alpha: 0.25)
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

  /// Modern: HBK-G (with smaller hyphen '-')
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
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Text(
                '—', // em/en dash or hyphen rendered smaller
                style: TextStyle(
                  color: sub,
                  fontWeight: FontWeight.w800,
                  fontSize: fontSize * 0.65,
                ),
              ),
            ),
          ),
          TextSpan(
            text: 'G',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w900,
              fontSize: fontSize * 1.08,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  /// Legacy: H-B&K-G (with smaller hyphens and ampersand '&')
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
              padding: const EdgeInsets.symmetric(horizontal: 1.0),
              child: Text(
                '-',
                style: TextStyle(
                  color: sub,
                  fontWeight: FontWeight.bold,
                  fontSize: fontSize * 0.6,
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
              child: Text(
                '&',
                style: TextStyle(
                  color: sub,
                  fontWeight: FontWeight.w900,
                  fontSize: fontSize * 0.62,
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
              padding: const EdgeInsets.symmetric(horizontal: 1.0),
              child: Text(
                '-',
                style: TextStyle(
                  color: sub,
                  fontWeight: FontWeight.bold,
                  fontSize: fontSize * 0.6,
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
