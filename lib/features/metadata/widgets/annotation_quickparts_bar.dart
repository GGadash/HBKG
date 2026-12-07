import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../theme/hbkg_style.dart';

/// Quickparts and Acoustic Presets insertion bar for text annotations.
class AnnotationQuickpartsBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final AppState appState;

  const AnnotationQuickpartsBar({
    super.key,
    required this.controller,
    this.focusNode,
    required this.appState,
  });

  /// The 10 exact acoustic preset categories requested by user
  static const List<String> acousticPresets = [
    'Traffic / Road Noise',
    'Nocturnal Creature Noise',
    'Bird Noise',
    'Dog Barking Noise',
    'Wind Noise',
    'Noise from other industry(s)',
    'Construction Noise',
    'Household Noises',
    'Animal Noise',
    'Calibration Check Measurement',
  ];

  static const List<String> _daysOfWeek = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];

  void _insertText(String textToInsert, {bool placeCursorAtEnd = true}) {
    final currentText = controller.text;
    final selection = controller.selection;

    int newCursorPos;
    if (selection.isValid && selection.start >= 0 && selection.end >= 0) {
      final start = selection.start;
      final end = selection.end;
      final newText = currentText.replaceRange(start, end, textToInsert);
      controller.text = newText;
      newCursorPos = start + textToInsert.length;
    } else {
      // Append with newline or space if needed
      final separator = currentText.isEmpty || currentText.endsWith('\n') ? '' : ' ';
      final fullAppend = '$separator$textToInsert';
      controller.text = '$currentText$fullAppend';
      newCursorPos = controller.text.length;
    }

    if (placeCursorAtEnd) {
      controller.selection = TextSelection.collapsed(offset: newCursorPos);
    }
    focusNode?.requestFocus();
  }

  /// 1. Insert GPS Quickpart
  void _insertGps() {
    final lat = appState.effectiveGpsLatitude;
    final lon = appState.effectiveGpsLongitude;
    if (lat != null && lon != null) {
      final latStr = lat.toStringAsFixed(6);
      final lonStr = lon.toStringAsFixed(6);
      _insertText('GPS Coordinates: $latStr, $lonStr');
    } else {
      _insertText('GPS Coordinates: [Pending GPS lock]');
    }
  }

  /// 2. Insert Timestamp Quickpart
  void _insertTimestamp() {
    final now = appState.authoritativeCurrentTime;
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final h = now.hour.toString().padLeft(2, '0');
    final min = now.minute.toString().padLeft(2, '0');
    final s = now.second.toString().padLeft(2, '0');
    final dayName = _daysOfWeek[now.weekday - 1];

    _insertText('Timestamp: $y-$m-$d, $h:$min:$s - $dayName');
  }

  /// 3. Insert Application Quickpart
  void _insertAppTag() {
    _insertText('Annotator application: HBKG Studio v2.0 (Windows/Android)');
  }

  /// 4. Insert Operator Quickpart
  void _insertOperator() {
    _insertText('SLM Operator / Sampler: ');
  }

  /// 5. Insert Acoustic Preset
  void _insertPreset(String preset) {
    _insertText('[$preset]');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.flash_on, size: 12, color: HbkgColors.amberWarning),
            const SizedBox(width: 4),
            Text(
              'QUICKPARTS & PRESETS',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
                color: HbkgColors.adaptiveTextSecondary(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // GPS Chip
            _buildQuickpartChip(
              context: context,
              label: 'GPS Coordinates',
              icon: Icons.my_location,
              color: const Color(0xFF3B82F6),
              onTap: _insertGps,
              tooltip: 'Insert current DD latitude, longitude (6 decimals)',
            ),

            // Timestamp Chip
            _buildQuickpartChip(
              context: context,
              label: 'Date & Time',
              icon: Icons.access_time,
              color: const Color(0xFF10B981),
              onTap: _insertTimestamp,
              tooltip: 'Insert YYYY-MM-DD, HH:MM:SS - Day of week',
            ),

            // App Tag Chip
            _buildQuickpartChip(
              context: context,
              label: 'App Info',
              icon: Icons.laptop_chromebook,
              color: const Color(0xFF8B5CF6),
              onTap: _insertAppTag,
              tooltip: 'Insert annotator application identifier',
            ),

            // Operator Chip
            _buildQuickpartChip(
              context: context,
              label: 'Operator',
              icon: Icons.person_outline,
              color: const Color(0xFFEC4899),
              onTap: _insertOperator,
              tooltip: 'Insert "SLM Operator / Sampler: "',
            ),

            // Acoustic Presets Menu Button
            PopupMenuButton<String>(
              tooltip: 'Select from 10 common acoustic noise sources',
              onSelected: _insertPreset,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              position: PopupMenuPosition.under,
              itemBuilder: (ctx) => acousticPresets.map((preset) {
                return PopupMenuItem<String>(
                  value: preset,
                  height: 34,
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: HbkgColors.amberWarning,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '[$preset]',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                );
              }).toList(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2D2415) : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: HbkgColors.amberWarning.withValues(alpha: 0.6), width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.volume_up, size: 12, color: HbkgColors.amberWarning),
                    const SizedBox(width: 4),
                    const Text(
                      'Acoustic Presets',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFD97706),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, size: 14, color: Color(0xFFD97706)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickpartChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.15 : 0.08),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color.withValues(alpha: 0.5), width: 0.8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 11, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : const Color(0xFF334155),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
