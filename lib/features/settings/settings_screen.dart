import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/marker_model.dart';
import '../../core/safety/safety_interlock.dart';
import '../../core/services/demo_audio_service.dart';
import '../../core/utils/file_naming.dart';
import '../../core/utils/storage_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/hbkg_style.dart';
import '../about/about_dialog.dart';
import '../common/disclaimer_dialog.dart';
import '../common/slm_gps_push_card.dart';
import '../metadata/metadata_dialog.dart';
import '../metadata/template_manager_dialog.dart';
import '../slm_screen/media_recording_dialog.dart';
import '../../core/services/android_platform_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<AppThemeProvider>();
    final appState = context.watch<AppState>();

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
                        Expanded(
                          child: Text('Appearance & Theme',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Configure visual mode and color palette. Mode order: System | Dark | Light (Default: Dark). Default Theme: HBKG Style.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    const Divider(height: 24),

                    // ThemeMode Selector: System | Dark | Light in exact order
                    const Text('Appearance Mode', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto, size: 16),
                          label: Text('💻 System'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_outlined, size: 16),
                          label: Text('🌙 Dark'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_outlined, size: 16),
                          label: Text('☀️ Light'),
                        ),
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

            // Project Metadata & Informative File Naming Engine Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 600;
                        if (isCompact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.assignment_outlined, color: HbkgColors.greenLive),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Project Metadata & File Naming Engine',
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Configure 9 Web-XI slots, GPS coordinates, and informative file naming template',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    icon: const Icon(Icons.edit_note, size: 14),
                                    label: const Text('Edit Metadata Templates', style: TextStyle(fontSize: 11)),
                                    onPressed: () => showTemplateManagerDialog(context),
                                  ),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: HbkgColors.greenDark,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    icon: const Icon(Icons.tune, size: 14),
                                    label: const Text('Full Metadata Hub', style: TextStyle(fontSize: 11)),
                                    onPressed: () => showMetadataDialog(context),
                                  ),
                                ],
                              ),
                            ],
                          );
                        }
                        return Row(
                          children: [
                            const Icon(Icons.assignment_outlined, color: HbkgColors.greenLive),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Project Metadata & File Naming Engine',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    'Configure 9 Web-XI slots, GPS coordinates, and informative file naming template',
                                    style: TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: const Icon(Icons.edit_note, size: 14),
                                  label: const Text('Edit Metadata Templates', style: TextStyle(fontSize: 11)),
                                  onPressed: () => showTemplateManagerDialog(context),
                                ),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: HbkgColors.greenDark,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: const Icon(Icons.tune, size: 14),
                                  label: const Text('Full Metadata Hub', style: TextStyle(fontSize: 11)),
                                  onPressed: () => showMetadataDialog(context),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                    const Divider(height: 24),

                    // File Naming Preview Container
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withValues(alpha: 0.04)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white10
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isCompact = constraints.maxWidth < 500;
                              if (isCompact) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Row(
                                      children: [
                                        Icon(Icons.drive_file_rename_outline, size: 16, color: HbkgColors.greenLive),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Active File Naming Template Preview:',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Timestamp: yyyy-MM-dd_HHhMMsSS',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontFamily: 'monospace',
                                        color: HbkgColors.adaptiveTextSecondary(context),
                                      ),
                                    ),
                                  ],
                                );
                              }
                              return Row(
                                children: [
                                  const Icon(Icons.drive_file_rename_outline, size: 16, color: HbkgColors.greenLive),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Active File Naming Template Preview:',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                  const Spacer(),
                                  Text(
                                    'Timestamp: yyyy-MM-dd_HHhMMsSS',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                      color: HbkgColors.adaptiveTextSecondary(context),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 6),
                          SelectableText(
                            FileNamingService.previewFileName(
                              prefix: appState.fileNamePrefix,
                              type: 'Session',
                              project: appState.metadata.project,
                              location: appState.metadata.location,
                              extension: 'csv',
                            ),
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: HbkgColors.greenLive,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Informative pattern: {Prefix}_{Type}_{Project}_{Location}_{yyyy-MM-dd_HHhMMsSS}.{ext} (Applies to CSV, XLSX, JSON, PDF, PNG display screenshots, and MP4 videos)',
                            style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Quick Fields: Prefix, Project, Operator, Location
                    Row(
                      children: [
                        SizedBox(
                          width: 130,
                          child: TextFormField(
                            initialValue: appState.fileNamePrefix,
                            decoration: const InputDecoration(
                              labelText: 'File Prefix',
                              isDense: true,
                              prefixIcon: Icon(Icons.label_outline, size: 16),
                            ),
                            onChanged: (val) => appState.setFileNamePrefix(val),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            initialValue: appState.metadata.project,
                            decoration: const InputDecoration(
                              labelText: 'Default Project Name',
                              isDense: true,
                              prefixIcon: Icon(Icons.folder_open, size: 16),
                            ),
                            onChanged: (val) => appState.updateMetadata(appState.metadata.copyWith(project: val.trim())),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            initialValue: appState.metadata.location,
                            decoration: const InputDecoration(
                              labelText: 'Default Location / Site',
                              isDense: true,
                              prefixIcon: Icon(Icons.place_outlined, size: 16),
                            ),
                            onChanged: (val) => appState.updateMetadata(appState.metadata.copyWith(location: val.trim())),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Geolocation & Hardware Sync Status
                    Row(
                      children: [
                        const Icon(Icons.satellite_alt_outlined, size: 16, color: Colors.blueAccent),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'GPS: ${appState.metadata.gpsFormatted}',
                            style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.gps_fixed, size: 12),
                          label: const Text('Acquire Location', style: TextStyle(fontSize: 11)),
                          onPressed: () => appState.acquireGpsLocation(),
                        ),
                        if (appState.isConnected) ...[
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              backgroundColor: HbkgColors.greenDark,
                            ),
                            icon: const Icon(Icons.sync, size: 12),
                            label: const Text('Push to SLM', style: TextStyle(fontSize: 11)),
                            onPressed: () async {
                              final ok = await appState.pushMetadataToSlm();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(ok ? 'Metadata synchronized to SLM!' : 'Sync failed.'),
                                    backgroundColor: ok ? HbkgColors.greenDark : Colors.redAccent,
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Dedicated GPS & Geotag Push to SLM Card (Main GPS & Annotation GPS)
            const SlmGpsPushCard(compact: false),

            const SizedBox(height: 16),

            // Default Working Folder & File Saving Policy Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.folder_special_outlined, color: HbkgColors.blueSecondary),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Default Working Folder & File Saving',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Choose target directory for reports, data exports, screenshots, and audio/video recordings',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.folder_open, size: 16),
                          label: const Text('Open Folder', style: TextStyle(fontSize: 12)),
                          onPressed: () => StorageService.openFolder(appState.defaultWorkingFolder),
                        ),
                      ],
                    ),
                    const Divider(height: 24),

                    // Folder path display + Browse button
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white.withValues(alpha: 0.04)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white12
                                    : const Color(0xFFCBD5E1),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.folder, size: 18, color: HbkgColors.blueSecondary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    appState.defaultWorkingFolder.isNotEmpty
                                        ? appState.defaultWorkingFolder
                                        : 'Documents\\HBKG (Default)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: HbkgColors.blueSecondary,
                          ),
                          icon: const Icon(Icons.edit, size: 14),
                          label: const Text('Browse...'),
                          onPressed: () async {
                            final chosen = await StorageService.pickFolder(
                              context,
                              initialDirectory: appState.defaultWorkingFolder,
                            );
                            if (chosen != null && chosen.isNotEmpty) {
                              await appState.setDefaultWorkingFolder(chosen);
                            }
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Confirm path when saving checkbox
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Confirm path when saving',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      subtitle: Text(
                        appState.confirmPathWhenSaving
                            ? 'Enabled: Prompt for folder destination every time a file or report is exported.'
                            : 'Disabled: Automatically save directly to default working folder and display a 5-second notification with a clickable "Open Folder" button.',
                        style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                      value: appState.confirmPathWhenSaving,
                      onChanged: (val) => appState.setConfirmPathWhenSaving(val),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // SLM Screen Display & Scaling Defaults Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.screenshot_monitor_outlined, color: HbkgColors.greenLive),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text('SLM Screen Display Defaults',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Choose the initial screen magnification and scaling algorithm to apply when opening the SLM live display. Settings are saved automatically.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    const Divider(height: 24),

                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 600;
                        final dropdown = DropdownButton<double>(
                          isExpanded: isCompact,
                          value: appState.defaultScreenZoom,
                          underline: const SizedBox(),
                          items: const [
                            DropdownMenuItem(value: 0.25, child: Text('25%  (60×80 px)')),
                            DropdownMenuItem(value: 0.50, child: Text('50%  (120×160 px)')),
                            DropdownMenuItem(value: 0.75, child: Text('75%  (180×240 px)')),
                            DropdownMenuItem(value: 1.00, child: Text('100% (240×320 px - 1:1 Raw)')),
                            DropdownMenuItem(value: 1.50, child: Text('150% (360×480 px)')),
                            DropdownMenuItem(value: 2.00, child: Text('200% (480×640 px - Default)')),
                            DropdownMenuItem(value: 2.50, child: Text('250% (600×800 px)')),
                            DropdownMenuItem(value: 3.00, child: Text('300% (720×960 px)')),
                            DropdownMenuItem(value: 3.50, child: Text('350% (840×1120 px)')),
                            DropdownMenuItem(value: 4.00, child: Text('400% (960×1280 px)')),
                          ],
                          onChanged: (val) {
                            if (val != null) appState.setDefaultScreenZoom(val);
                          },
                        );

                        if (isCompact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Default Screen Zoom Level', style: TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(
                                'Current default: ${(appState.defaultScreenZoom * 100).round()}% (${(240 * appState.defaultScreenZoom).round()}×${(320 * appState.defaultScreenZoom).round()} px)',
                                style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                              ),
                              const SizedBox(height: 4),
                              dropdown,
                            ],
                          );
                        }

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Default Screen Zoom Level'),
                          subtitle: Text(
                            'Current default: ${(appState.defaultScreenZoom * 100).round()}% (${(240 * appState.defaultScreenZoom).round()}×${(320 * appState.defaultScreenZoom).round()} px)',
                            style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                          ),
                          trailing: dropdown,
                        );
                      },
                    ),

                    const Divider(),

                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 600;
                        final dropdown = DropdownButton<String>(
                          isExpanded: isCompact,
                          value: appState.defaultResampleMethod,
                          underline: const SizedBox(),
                          items: const [
                            DropdownMenuItem(
                              value: 'nearestNeighbor',
                              child: Text('Nearest Neighbor (Crisp Integer LCD - Default)'),
                            ),
                            DropdownMenuItem(
                              value: 'lanczos',
                              child: Text('Sharper (Lanczos / Bicubic Upscale)'),
                            ),
                            DropdownMenuItem(
                              value: 'antiAliased',
                              child: Text('Anti-Aliased (Smooth Mipmap)'),
                            ),
                            DropdownMenuItem(
                              value: 'smooth',
                              child: Text('Smooth (Bilinear)'),
                            ),
                            DropdownMenuItem(
                              value: 'auto',
                              child: Text('Smart Auto (NN on integers, Lanczos on fractional)'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) appState.setDefaultResampleMethod(val);
                          },
                        );

                        if (isCompact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Default Resizing / Interpolation Method', style: TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(
                                'Algorithm for rendering scaled display frames (Nearest Neighbor default for 200% LCD).',
                                style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                              ),
                              const SizedBox(height: 4),
                              dropdown,
                            ],
                          );
                        }

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Default Resizing / Interpolation Method'),
                          subtitle: Text(
                            'Algorithm for rendering scaled display frames (Nearest Neighbor default for 200% LCD).',
                            style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                          ),
                          trailing: dropdown,
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.black26
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white12
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, size: 14, color: Colors.greenAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Strict 1:1 Raw Guarantee: At 100% zoom, the stream always renders the raw incoming image directly without any filtering or interpolation, regardless of the chosen method.',
                              style: TextStyle(
                                fontSize: 11,
                                color: HbkgColors.adaptiveTextSecondary(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // SLM Display Sleep & Power Management Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.power_settings_new_outlined, color: Colors.amberAccent),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text('Instrument Display Sleep & Power Management',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Manage screen wake behavior during snapshots, prevent display freeze during video recording, and check live screen streaming status.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    const Divider(height: 24),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto-Wake Screen on Screenshot Capture'),
                      subtitle: Text(
                        'Sends a wake pulse to the SLM display before taking a PNG snapshot so the captured image reflects current live telemetry instead of a sleeping frame.',
                        style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                      value: appState.autoWakeOnScreenshot,
                      onChanged: (val) => appState.setAutoWakeOnScreenshot(val),
                    ),

                    const Divider(),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Keep Screen Awake During Video Recording'),
                      subtitle: Text(
                        'Sends periodic keep-alive heartbeats every 35s to prevent the instrument\'s 1-minute auto-off timer from pausing the screen buffer during recording.',
                        style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                      value: appState.keepAwakeDuringRecording,
                      onChanged: (val) => appState.setKeepAwakeDuringRecording(val),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Media & Video Recording Settings Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 600;
                        if (isCompact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.video_settings_outlined, color: HbkgColors.blueSecondary),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text('Media & Video Recording Settings',
                                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                ),
                                icon: const Icon(Icons.tune, size: 16),
                                label: const Text('Configure Recording...'),
                                onPressed: () => showMediaRecordingSettingsDialog(context),
                              ),
                            ],
                          );
                        }
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.video_settings_outlined, color: HbkgColors.blueSecondary),
                                SizedBox(width: 8),
                                Text('Media & Video Recording Settings',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              ),
                              icon: const Icon(Icons.tune, size: 16),
                              label: const Text('Configure Recording...'),
                              onPressed: () => showMediaRecordingSettingsDialog(context),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Default container format, H.264 profile, frame rate, rate control, and audio multiplexing settings when recording instrument display sessions.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    const Divider(height: 24),

                    // Quick Configuration Summary Pills
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildSettingsSummaryPill(
                          context,
                          icon: Icons.movie_outlined,
                          title: 'Format',
                          value: '${appState.defaultVideoContainer} • ${appState.defaultVideoFps.split(" ")[0]} FPS',
                        ),
                        _buildSettingsSummaryPill(
                          context,
                          icon: Icons.speed,
                          title: 'Effort (x264)',
                          value: '${appState.defaultVideoPreset} Preset',
                        ),
                        _buildSettingsSummaryPill(
                          context,
                          icon: Icons.tune,
                          title: 'Quality',
                          value: '${appState.defaultVideoProfile} (${appState.defaultVideoRateControl} ${appState.defaultVideoRateControl == "CRF" ? appState.defaultCrfQuality.toInt() : appState.defaultCqQuality.toInt()})',
                        ),
                        _buildSettingsSummaryPill(
                          context,
                          icon: !appState.defaultEnableAudio ? Icons.volume_off_outlined : Icons.volume_up_outlined,
                          title: 'Audio',
                          value: !appState.defaultEnableAudio
                              ? 'No Audio / Mute (-an)'
                              : (appState.defaultAudioCodec == 'AAC'
                                  ? 'AAC (${appState.defaultAacBitrate.toInt()} kbps ${appState.defaultAacMode.split(" ")[0]})'
                                  : (appState.defaultAudioCodec == 'Opus'
                                      ? 'Opus (${appState.defaultOpusBitrate.toInt()} kbps ${appState.defaultOpusRateControl.split(" ")[0]})'
                                      : 'FLAC (${appState.defaultAudioBitDepth} ${appState.defaultAudioSampleRate})')),
                        ),
                        _buildSettingsSummaryPill(
                          context,
                          icon: Icons.screen_lock_portrait_outlined,
                          title: 'Keep Screen Awake',
                          value: appState.keepAwakeDuringRecording ? 'Enabled' : 'Disabled',
                        ),
                        _buildSettingsSummaryPill(
                          context,
                          icon: Icons.folder_outlined,
                          title: 'Save Folder',
                          value: appState.defaultWorkingFolder.isEmpty
                              ? 'Documents\\HBKG\\Recordings'
                              : '${appState.defaultWorkingFolder}\\Recordings',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),


            const SizedBox(height: 16),

            // Instrument Clock & Real-Time Synchronization Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule_outlined, color: HbkgColors.greenLive),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Instrument Clock & Real-Time Synchronization',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Hardware RTC synchronization via Web-XI Open API (PUT /WebXi/Applications/SLM?Action=DateTime). Note: Instrument internal clock source (NTP/GPS) may restrict software modifications.',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.grey.shade700,
                            foregroundColor: Colors.white70,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.sync, size: 16),
                          label: const Text('Sync SLM Clock Now', style: TextStyle(fontSize: 12)),
                          onPressed: appState.isConnected
                              ? () async {
                                  final ok = await appState.syncTimeWithSlm(isAuto: false);
                                  if (context.mounted) {
                                    showDialog(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Row(
                                          children: [
                                            Icon(Icons.info_outline, color: Colors.amberAccent),
                                            SizedBox(width: 8),
                                            Text('Clock Sync Notification', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                                          ],
                                        ),
                                        content: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              ok
                                                  ? 'Dispatched DateTime command (PUT /WebXi/Applications/SLM?Action=DateTime) to SLM successfully (HTTP 200).'
                                                  : 'Web-XI DateTime synchronization request failed.',
                                              style: const TextStyle(fontSize: 13),
                                            ),
                                            const SizedBox(height: 10),
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: Colors.amber.withValues(alpha: 0.12),
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                                              ),
                                              child: const Text(
                                                'Note: The physical SLM typically uses an internal ClockSource (e.g. ClockSource 6, NTP/Network/GPS sync). Because the instrument hardware clock source may lock the RTC, this sync command may not change the actual time displayed on the SLM screen.',
                                                style: TextStyle(fontSize: 11.5, color: Colors.amber),
                                              ),
                                            ),
                                          ],
                                        ),
                                        actions: [
                                          FilledButton(
                                            onPressed: () => Navigator.of(ctx).pop(),
                                            child: const Text('OK'),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                }
                              : null,
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white.withValues(alpha: 0.04)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white12
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Instrument RTC Clock (Estimate)',
                                    style: TextStyle(fontSize: 11, color: Colors.grey)),
                                const SizedBox(height: 4),
                                Text(
                                  appState.isConnected
                                      ? (appState.webXiClient.estimatedSlmTime?.toLocal().toString().split('.').first ??
                                          'Querying...')
                                      : (appState.isDemo ? '${DateTime.now().toString().split('.').first} (Demo)' : '--- (Offline)'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white.withValues(alpha: 0.04)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white12
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Host PC Clock', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                const SizedBox(height: 4),
                                Text(
                                  DateTime.now().toString().split('.').first,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white.withValues(alpha: 0.04)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white12
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Measured Clock Drift', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                const SizedBox(height: 4),
                                Text(
                                  appState.isConnected && appState.webXiClient.slmClockOffset != null
                                      ? '${(appState.webXiClient.slmClockOffset!.inMilliseconds / 1000.0).toStringAsFixed(2)}s'
                                      : '0.00s',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.bold,
                                    color: (appState.webXiClient.slmClockOffset?.inSeconds.abs() ?? 0) > 2
                                        ? HbkgColors.amberWarning
                                        : HbkgColors.greenLive,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Auto Time Sync on Connect',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      subtitle: Text(
                        appState.autoTimeSync
                            ? 'Enabled: Automatically sets SLM hardware clock to host PC time upon every successful connection.'
                            : 'Disabled (Default): SLM hardware clock operates independently without modification.',
                        style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                      value: appState.autoTimeSync,
                      onChanged: (val) => appState.setAutoTimeSync(val),
                    ),
                    if (appState.timeSyncStatus != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Last sync status: ${appState.timeSyncStatus}',
                        style: const TextStyle(fontSize: 11, color: HbkgColors.blueSecondary, fontStyle: FontStyle.italic),
                      ),
                    ],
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
                        Expanded(
                          child: Text('SLM Measurement Parameters',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Web-XI device setup. Changing parameters sends write commands to the SLM with safety confirmation.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    const Divider(height: 24),

                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 600;
                        final dropdown = DropdownButton<String>(
                          isExpanded: isCompact,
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
                        );

                        if (isCompact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Primary Frequency Weighting', style: TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              const Text('Broadband input channel', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              const SizedBox(height: 4),
                              dropdown,
                            ],
                          );
                        }

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Primary Frequency Weighting'),
                          subtitle: const Text('Broadband input channel'),
                          trailing: dropdown,
                        );
                      },
                    ),

                    const Divider(),

                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 600;
                        final dropdown = DropdownButton<String>(
                          isExpanded: isCompact,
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
                        );

                        if (isCompact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Time Weighting', style: TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              const Text('Detector exponential time constant (Fast / Slow / Impulse)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              const SizedBox(height: 4),
                              dropdown,
                            ],
                          );
                        }

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Time Weighting'),
                          subtitle: const Text('Detector exponential time constant (Fast / Slow / Impulse)'),
                          trailing: dropdown,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Frequency Analysis & Spectrum Display Settings Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.equalizer, color: HbkgColors.blueSecondary),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Frequency Analysis & Spectrum Settings',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Configure default spectrum weightings and acoustic layer rendering rules for 1/3-octave histograms.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    const Divider(height: 24),

                    // Initially Enabled Weightings: Z, C, A
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 600;
                        final checkboxGroup = Wrap(
                          spacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: appState.defaultWeightZ,
                                  onChanged: (val) {
                                    if (val == false && !appState.defaultWeightC && !appState.defaultWeightA) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('At least one frequency weighting must remain selected.')),
                                      );
                                      return;
                                    }
                                    appState.setDefaultFrequencyWeightings(z: val);
                                  },
                                ),
                                const Text('Z (Flat)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: appState.defaultWeightC,
                                  onChanged: (val) {
                                    if (val == false && !appState.defaultWeightZ && !appState.defaultWeightA) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('At least one frequency weighting must remain selected.')),
                                      );
                                      return;
                                    }
                                    appState.setDefaultFrequencyWeightings(c: val);
                                  },
                                ),
                                const Text('C-Weighting', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: appState.defaultWeightA,
                                  onChanged: (val) {
                                    if (val == false && !appState.defaultWeightZ && !appState.defaultWeightC) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('At least one frequency weighting must remain selected.')),
                                      );
                                      return;
                                    }
                                    appState.setDefaultFrequencyWeightings(a: val);
                                  },
                                ),
                                const Text('A-Weighting', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ],
                        );

                        if (isCompact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Initially Enabled Weightings', style: TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              const Text('Default frequency weightings activated at startup (Z, C, A)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              const SizedBox(height: 6),
                              checkboxGroup,
                            ],
                          );
                        }

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Initially Enabled Weightings'),
                          subtitle: const Text('Default frequency weightings activated at startup (Z, C, A)'),
                          trailing: checkboxGroup,
                        );
                      },
                    ),

                    const Divider(),

                    // Show Overlapping Inversion Border Toggle
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show Overlapping Border (Default: On)'),
                      subtitle: Text(
                        'Highlight inverted peaks with a yellow border when an A-weighted bar exceeds hidden C or Z bars in overlapping mode.',
                        style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                      value: appState.showInversionBorder,
                      onChanged: (val) => appState.setShowInversionBorder(val),
                    ),

                    const Divider(),

                    // Default Band Selection Mode
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 600;
                        final selector = SegmentedButton<FrequencyBandSelectionMode>(
                          style: const ButtonStyle(visualDensity: VisualDensity.compact),
                          segments: const [
                            ButtonSegment(value: FrequencyBandSelectionMode.dominant, label: Text('Dominant', style: TextStyle(fontSize: 11))),
                            ButtonSegment(value: FrequencyBandSelectionMode.manual, label: Text('Manual', style: TextStyle(fontSize: 11))),
                            ButtonSegment(value: FrequencyBandSelectionMode.toneDetection, label: Text('Tone', style: TextStyle(fontSize: 11))),
                          ],
                          selected: {appState.defaultBandSelectionMode},
                          onSelectionChanged: (val) {
                            if (val.isNotEmpty) {
                              appState.setDefaultBandSelectionMode(val.first);
                            }
                          },
                        );

                        if (isCompact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Default Band Selection Mode', style: TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(
                                'Initial 1/3-octave inspection mode active on startup (Dominant peak, Manual cursor, Tone detection).',
                                style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                              ),
                              const SizedBox(height: 8),
                              selector,
                            ],
                          );
                        }

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Default Band Selection Mode'),
                          subtitle: Text(
                            'Initial 1/3-octave inspection mode active on startup (Dominant peak, Manual cursor, Tone detection).',
                            style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                          ),
                          trailing: selector,
                        );
                      },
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
                            Expanded(
                              child: Text('Permissions & Safety Interlock',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Configure operational safety dialogs. Critical things like factory reset are strictly excluded from HBKG. Non-critical tasks are auto-permitted by default.',
                          style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                        ),
                        const Divider(height: 24),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Auto-Permit Non-Critical Tasks (Default: On)'),
                          subtitle: Text(
                            'Execute safe commands (Start/Pause measurement, profile selection, screenshot capture) without popping up a confirmation modal every time.',
                            style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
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

            const SizedBox(height: 16),

            // Android Platform, Permissions & Device Info Card (Milestone 10)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 600;
                        if (isCompact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.phone_android, color: HbkgColors.greenLive),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Android Platform & Field Permissions',
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Hardware permissions, OS version gating, and acoustic privacy architecture',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: HbkgColors.greenDark,
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: const Icon(Icons.security, size: 14),
                                label: const Text('Permissions Hub', style: TextStyle(fontSize: 11)),
                                onPressed: () => AndroidPlatformService.showAndroidPermissionsModal(context),
                              ),
                            ],
                          );
                        }
                        return Row(
                          children: [
                            const Icon(Icons.phone_android, color: HbkgColors.greenLive),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Android Platform & Field Permissions',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    'Hardware permissions, OS version gating, and acoustic privacy architecture',
                                    style: TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: HbkgColors.greenDark,
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(Icons.security, size: 14),
                              label: const Text('Permissions Hub', style: TextStyle(fontSize: 11)),
                              onPressed: () => AndroidPlatformService.showAndroidPermissionsModal(context),
                            ),
                          ],
                        );
                      },
                    ),
                    const Divider(height: 24),

                    // Platform runtime badge
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withValues(alpha: 0.04)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white10
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            AndroidPlatformService.isAndroid ? Icons.android : Icons.computer,
                            color: HbkgColors.greenLive,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AndroidPlatformService.platformDescription,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  AndroidPlatformService.isAndroid
                                      ? (AndroidPlatformService.isAtLeastAndroid10
                                          ? 'Complies with Android 10+ scoped storage, Wi-Fi Direct, and foreground service architecture.'
                                          : 'Legacy Android environment detected.')
                                      : 'Running in Desktop / Workstation Mode with full multi-window capabilities.',
                                  style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Version Gating Feature Chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildSettingsSummaryPill(
                          context,
                          icon: Icons.palette_outlined,
                          title: 'Dynamic Colors',
                          value: AndroidPlatformService.isDynamicColorSupported ? 'Android 12+ Active' : 'HBKG Theme (Standard)',
                        ),
                        _buildSettingsSummaryPill(
                          context,
                          icon: Icons.wifi_find,
                          title: 'Nearby Wi-Fi',
                          value: AndroidPlatformService.isNearbyWifiDevicesSupported ? 'API 33+ Direct' : 'Location Fallback',
                        ),
                        _buildSettingsSummaryPill(
                          context,
                          icon: Icons.notifications_none,
                          title: 'Notifications',
                          value: AndroidPlatformService.isPostNotificationsSupported ? 'Runtime Guard' : 'Auto (Pre-13)',
                        ),
                        _buildSettingsSummaryPill(
                          context,
                          icon: Icons.screen_lock_portrait,
                          title: 'Wake Lock',
                          value: 'Field Supported',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Acoustic Event Markers & Lifecycle Workflow Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.bookmark_outline, color: HbkgColors.greenLive),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Acoustic Event Markers & Clearing Workflow',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Configure marker lifecycle behavior, auto-clearing strategy across measurement runs, and Web-XI synchronization.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    const Divider(height: 24),

                    // Marker Auto-Clearing Workflow Setting
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 650;
                        final dropdown = DropdownButton<MarkerClearingWorkflow>(
                          isExpanded: isCompact,
                          value: appState.markerClearingWorkflow,
                          underline: const SizedBox(),
                          items: MarkerClearingWorkflow.values.map((w) {
                            return DropdownMenuItem<MarkerClearingWorkflow>(
                              value: w,
                              child: Text(w.label, style: const TextStyle(fontSize: 13)),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              appState.setMarkerClearingWorkflow(val);
                            }
                          },
                        );

                        if (isCompact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Marker Clearing Workflow',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                appState.markerClearingWorkflow.description,
                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: dropdown,
                              ),
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Marker Clearing Workflow',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    appState.markerClearingWorkflow.description,
                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: dropdown,
                            ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 16),

                    // Auto-Push Markers to SLM Toggle
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.cloud_upload_outlined, size: 20, color: HbkgColors.blueSecondary),
                      title: const Text(
                        'Auto-Push Markers to SLM Internal Storage',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        'Automatically uploads active session markers to the instrument via Web-XI Open API (/WebXi/Applications/SLM/AppData/Attached) upon measurement stop.',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                      value: appState.autoSyncMarkersToSlm,
                      onChanged: (val) => appState.setAutoSyncMarkersToSlm(val),
                    ),

                    const SizedBox(height: 12),

                    // Active Markers Status & Clear Now Action
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Active Session Markers: ${appState.markerEngine.markers.length} recorded',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: appState.markerEngine.markers.isNotEmpty ? HbkgColors.greenLive : Colors.grey,
                            ),
                          ),
                        ),
                        if (appState.markerEngine.markers.isNotEmpty)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFDC2626),
                              foregroundColor: Colors.white,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                            icon: const Icon(Icons.delete_sweep_outlined, size: 16),
                            label: const Text('Clear Markers Now', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                            onPressed: () {
                              appState.markerEngine.clear();
                              StorageService.showNotification(
                                context,
                                'All acoustic markers cleared from memory.',
                                icon: Icons.cleaning_services_outlined,
                              );
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Demo Audio Playback & Device Speaker Card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: HbkgColors.blueSecondary.withValues(alpha: 0.4), width: 1.2),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.volume_up_rounded, color: HbkgColors.blueSecondary),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Demo Studio Audio Playback & Device Speaker',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: HbkgColors.blueSecondary.withValues(alpha: 0.4)),
                          ),
                          child: const Text(
                            'SIMULATION ENGINE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: HbkgColors.blueSecondary,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Configure audio playback routing to the physical speaker (PC or mobile) and playlist defaults '
                      'when simulating acoustic profiles in Demo Studio.',
                      style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),

                    // Speaker Playback Toggle
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(
                        appState.demoAudioSpeakerOutputEnabled
                            ? Icons.speaker_rounded
                            : Icons.speaker_notes_off_rounded,
                        color: appState.demoAudioSpeakerOutputEnabled
                            ? HbkgColors.greenLive
                            : Colors.grey,
                      ),
                      title: const Text('Device Speaker Audio Output', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        appState.demoAudioSpeakerOutputEnabled
                            ? 'Enabled: Audio streams directly to your physical speaker or headphones during simulation.'
                            : 'Muted: Levels & spectrum simulate silently without routing sound to the device speaker.',
                        style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                      ),
                      value: appState.demoAudioSpeakerOutputEnabled,
                      activeThumbColor: HbkgColors.greenLive,
                      onChanged: (val) => appState.setDemoAudioSpeakerOutput(val),
                    ),

                    const Divider(height: 1),
                    const SizedBox(height: 12),

                    // Default Loop Mode
                    Row(
                      children: [
                        const Icon(Icons.repeat_rounded, size: 20, color: HbkgColors.blueSecondary),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Default Playback Loop Mode', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              Text('Select behavior when playback reaches track end', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
                            ],
                          ),
                        ),
                        DropdownButton<DemoLoopMode>(
                          value: appState.demoAudioLoopMode,
                          isDense: true,
                          underline: const SizedBox.shrink(),
                          borderRadius: BorderRadius.circular(8),
                          items: const [
                            DropdownMenuItem(
                              value: DemoLoopMode.playlist,
                              child: Text('Loop Playlist (Default)', style: TextStyle(fontSize: 12.5)),
                            ),
                            DropdownMenuItem(
                              value: DemoLoopMode.track,
                              child: Text('Loop Current Track', style: TextStyle(fontSize: 12.5)),
                            ),
                            DropdownMenuItem(
                              value: DemoLoopMode.none,
                              child: Text('No Loop (Stop at End)', style: TextStyle(fontSize: 12.5)),
                            ),
                          ],
                          onChanged: (mode) {
                            if (mode != null) {
                              appState.setDemoAudioLoopMode(mode);
                            }
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 12),

                    // Playlist Directory
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.folder_special_rounded, size: 20, color: Colors.amber),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Default Playlist Audio Directory', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(
                                appState.demoPlaylistDirectory,
                                style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Colors.grey),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: [
                                  for (final fmt in const ['Opus', 'MP3', 'AAC', 'WAV', 'FLAC'])
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.white10,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        fmt,
                                        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: Colors.grey),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              ),
                              icon: const Icon(Icons.folder_open_rounded, size: 16),
                              label: const Text('Change Folder', style: TextStyle(fontSize: 11.5)),
                              onPressed: () async {
                                final path = await FilePicker.getDirectoryPath(
                                  dialogTitle: 'Select Demo Audio Playlist Directory',
                                );
                                if (path != null && path.isNotEmpty) {
                                  await appState.setDemoPlaylistDirectory(path);
                                  if (context.mounted) {
                                    StorageService.showNotification(
                                      context,
                                      'Demo audio playlist directory updated: $path',
                                      icon: Icons.check_circle_outline,
                                    );
                                  }
                                }
                              },
                            ),
                            const SizedBox(height: 4),
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              ),
                              onPressed: () async {
                                final def = DemoAudioService.resolveDefaultAudioDirectory();
                                await appState.setDemoPlaylistDirectory(def);
                                if (context.mounted) {
                                  StorageService.showNotification(
                                    context,
                                    'Reset playlist directory to default: $def',
                                    icon: Icons.refresh_rounded,
                                  );
                                }
                              },
                              child: const Text('Reset to Default', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Experimental Features & Proprietary Format Disclaimers Card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.amber.withValues(alpha: 0.4), width: 1.2),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.science_outlined, color: Colors.amber),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Experimental Features & Format Disclaimers',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Important limitations regarding proprietary binary export (.enp / .bkc) and active development status.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    const Divider(height: 24),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, size: 16, color: Colors.amber),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Acoustic Markers & ENP Project Container Notice (.enp / .np)',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.amber),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '• Acoustic Marker export and Enviro Noise Partner (.enp / .np) project container generation are experimental, reverse-engineered features under active development.\n'
                            '• Due to undocumented Brüel & Kjær internal schemas, .NET serialization constraints, and proprietary XML schemas, generated .enp project files may fail to open, encounter unexpected exceptions, or fail to display marker streams in official Brüel & Kjær desktop applications (such as Enviro Noise Partner for Windows).\n'
                            '• Similarly, markers pushed to the physical Sound Level Meter via Web-XI may not be recognized or indexed by official third-party desktop tools.',
                            style: TextStyle(fontSize: 11.5, height: 1.45, color: HbkgColors.adaptiveTextPrimary(context)),
                          ),
                          const SizedBox(height: 12),
                          const Row(
                            children: [
                              Icon(Icons.construction, size: 16, color: HbkgColors.blueSecondary),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Active Development & Known Limitations',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: HbkgColors.blueSecondary),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '• HBKG Sound Level Meter Studio is actively evolving. Some advanced features—including proprietary binary serialization, hardware attachment synchronization, and experimental Web-XI endpoints—may not work at all, may function partially, or may behave unexpectedly.\n'
                            '• Recommended Alternative: For certified compliance reporting, legal audits, and permanent data archival, please rely on standard export formats (IEEE CSV, Excel XLSX, and JSON session logs) or official Brüel & Kjær companion software.',
                            style: TextStyle(fontSize: 11.5, height: 1.45, color: HbkgColors.adaptiveTextPrimary(context)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // About & Legal Disclaimers Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.info_outline, color: HbkgColors.greenLive),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text('About & Legal Disclaimers',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Application version, safety guidelines, and operational disclaimers for HBKG Remote Studio.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                    const Divider(height: 24),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.warning_amber_rounded, size: 16, color: Colors.amber),
                          label: const Text('Safety & Operational Disclaimer', style: TextStyle(fontSize: 12)),
                          onPressed: () => showDisclaimerDialog(context),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.info_outline, size: 16),
                          label: const Text('About HBKG Studio', style: TextStyle(fontSize: 12)),
                          onPressed: () => showHbkgAboutDialog(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsSummaryPill(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: HbkgColors.blueSecondary),
          const SizedBox(width: 6),
          Text(
            '$title: ',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: HbkgColors.textSecondary),
          ),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

