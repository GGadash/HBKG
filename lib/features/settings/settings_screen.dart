import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/safety/safety_interlock.dart';
import '../../theme/app_theme.dart';
import '../../theme/hbkg_style.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<AppThemeProvider>();

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Appearance & Theming Card (Section 36 & 67)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.palette_outlined, color: HbkgColors.greenLive),
                        SizedBox(width: 8),
                        Text('Appearance & Theme',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Configure visual mode and color palette. Mode order: System | Dark | Light (Default: Dark). Default Theme: HBKG Style.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                    ),
                    const Divider(height: 24),

                    // ThemeMode Selector: System | Dark | Light in exact order
                    const Text('Appearance Mode', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(value: ThemeMode.system, label: Text('System')),
                        ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                        ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                      ],
                      selected: {themeProvider.themeMode},
                      onSelectionChanged: (set) {
                        if (set.isNotEmpty) themeProvider.setThemeMode(set.first);
                      },
                    ),

                    const SizedBox(height: 16),

                    // Adjacent Theme Palette Selector: HBKG Style (default), Colorful, Blue, Red, Green
                    const Text('Color Theme', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ThemeSelection.values.map((th) {
                        final isSelected = themeProvider.themeSelection == th;
                        String label = 'HBKG Style';
                        if (th == ThemeSelection.colorful) label = 'Colorful';
                        if (th == ThemeSelection.blue) label = 'Blue';
                        if (th == ThemeSelection.red) label = 'Red';
                        if (th == ThemeSelection.green) label = 'Green';

                        return ChoiceChip(
                          label: Text(label),
                          selected: isSelected,
                          onSelected: (sel) {
                            if (sel) themeProvider.setThemeSelection(th);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // SLM Configuration Card (Section 15)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.tune, color: HbkgColors.blueSecondary),
                        SizedBox(width: 8),
                        Text('SLM Measurement Parameters',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Web-XI device setup. Changing parameters sends write commands to the SLM with safety confirmation.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                    ),
                    const Divider(height: 24),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Primary Frequency Weighting'),
                      subtitle: const Text('Broadband input channel'),
                      trailing: DropdownButton<String>(
                        value: 'A-weighting',
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: 'A-weighting', child: Text('A-weighting')),
                          DropdownMenuItem(value: 'C-weighting', child: Text('C-weighting')),
                          DropdownMenuItem(value: 'Z-weighting', child: Text('Z-weighting (Linear)')),
                        ],
                        onChanged: (val) async {
                          final approved = await SafetyInterlock.confirmAction(
                            context: context,
                            actionName: 'Change Frequency Weighting',
                            description: 'Switch SLM primary frequency weighting to $val.',
                            level: SafetyLevel.level2SafeWrite,
                          );
                          if (approved && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Updated weighting to $val.')),
                            );
                          }
                        },
                      ),
                    ),

                    const Divider(),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Time Weighting'),
                      subtitle: const Text('Detector exponential time constant (Fast / Slow / Impulse)'),
                      trailing: DropdownButton<String>(
                        value: 'Fast (125 ms)',
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: 'Fast (125 ms)', child: Text('Fast (125 ms)')),
                          DropdownMenuItem(value: 'Slow (1000 ms)', child: Text('Slow (1000 ms)')),
                          DropdownMenuItem(value: 'Impulse (35 ms)', child: Text('Impulse (35 ms)')),
                        ],
                        onChanged: (val) async {
                          final approved = await SafetyInterlock.confirmAction(
                            context: context,
                            actionName: 'Change Time Weighting',
                            description: 'Switch SLM time detector to $val.',
                            level: SafetyLevel.level2SafeWrite,
                          );
                          if (approved && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Updated time weighting to $val.')),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Permissions & Safety Interlock Card
            StatefulBuilder(
              builder: (context, setStateLocal) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.shield_outlined, color: HbkgColors.greenLive),
                            SizedBox(width: 8),
                            Text('Permissions & Safety Interlock',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Configure operational safety dialogs. Critical things like factory reset are strictly excluded from HBKG. Non-critical tasks are auto-permitted by default.',
                          style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                        ),
                        const Divider(height: 24),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Auto-Permit Non-Critical Tasks (Default: On)'),
                          subtitle: const Text(
                            'Execute safe commands (Start/Pause measurement, profile selection, screenshot capture) without popping up a confirmation modal every time.',
                            style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                          ),
                          value: SafetyInterlock.autoPermitSafeTasks,
                          onChanged: (val) {
                            setStateLocal(() {
                              SafetyInterlock.autoPermitSafeTasks = val;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
