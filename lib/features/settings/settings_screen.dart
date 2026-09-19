import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/safety/safety_interlock.dart';
import '../../theme/app_theme.dart';
import '../../theme/hbkg_style.dart';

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
                        Text('SLM Screen Display Defaults',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Choose the initial screen magnification and scaling algorithm to apply when opening the SLM live display. Settings are saved automatically.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                    ),
                    const Divider(height: 24),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Default Screen Zoom Level'),
                      subtitle: Text(
                        'Current default: ${(appState.defaultScreenZoom * 100).round()}% (${(240 * appState.defaultScreenZoom).round()}×${(320 * appState.defaultScreenZoom).round()} px)',
                        style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                      ),
                      trailing: DropdownButton<double>(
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
                      ),
                    ),

                    const Divider(),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Default Resizing / Interpolation Method'),
                      subtitle: const Text(
                        'Algorithm for rendering scaled display frames (Nearest Neighbor default for 200% LCD).',
                        style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                      ),
                      trailing: DropdownButton<String>(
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
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, size: 14, color: Colors.greenAccent),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Strict 1:1 Raw Guarantee: At 100% zoom, the stream always renders the raw incoming image directly without any filtering or interpolation, regardless of the chosen method.',
                              style: TextStyle(fontSize: 11, color: Colors.white70),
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

            // Default MP4 & Media Recording Studio Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.video_settings_outlined, color: HbkgColors.blueSecondary),
                        SizedBox(width: 8),
                        Text('Default Media & Video Recording Settings',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Default container format, H.264 profile, rate control, and audio multiplexing settings when recording instrument display sessions.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                    ),
                    const Divider(height: 24),

                    // Video Container & Profile
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Default Container', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                initialValue: appState.defaultVideoContainer,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'MP4', child: Text('MP4 (H.264 / AAC / FLAC - Default)')),
                                  DropdownMenuItem(value: 'MKV', child: Text('MKV (Matroska Universal)')),
                                  DropdownMenuItem(value: 'MOV', child: Text('MOV (Apple QuickTime)')),
                                ],
                                onChanged: (val) {
                                  if (val != null) appState.setDefaultVideoSettings(container: val);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Video Profile & Tuning', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                initialValue: appState.defaultVideoProfile,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'Still Image (Optimized)', child: Text('Still Image (Optimized for SLM - Default)')),
                                  DropdownMenuItem(value: 'Standard Video', child: Text('Standard Video (Smooth Motion)')),
                                  DropdownMenuItem(value: 'High Quality / Lossless', child: Text('High Quality / Lossless')),
                                ],
                                onChanged: (val) {
                                  if (val != null) appState.setDefaultVideoSettings(profile: val);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Video Frame Rate
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Default Frame Rate (FPS)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            Text('SLM Hardware Refresh: 4 Hz (250 ms cycle)',
                                style: TextStyle(fontSize: 11, color: HbkgColors.blueSecondary)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        DropdownButtonFormField<String>(
                          initialValue: appState.defaultVideoFps,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: '4 FPS (1x Native Default)', child: Text('4 FPS (1x Native Default - 4 Hz SLM Display Cycle)')),
                            DropdownMenuItem(value: '8 FPS (2x Speed)', child: Text('8 FPS (2x Speed Up)')),
                            DropdownMenuItem(value: '2 FPS (0.5x Speed)', child: Text('2 FPS (0.5x Half Speed)')),
                            DropdownMenuItem(value: '1 FPS (0.25x Speed)', child: Text('1 FPS (0.25x Quarter Speed)')),
                            DropdownMenuItem(value: '0.4 FPS (0.1x Speed)', child: Text('0.4 FPS (0.1x Slow Motion / Timelapse)')),
                            DropdownMenuItem(value: '60/1001 (59.94 FPS NTSC)', child: Text('60/1001 (59.94 FPS NTSC Broadcast)')),
                            DropdownMenuItem(value: '30/1001 (29.97 FPS NTSC)', child: Text('30/1001 (29.97 FPS NTSC Broadcast)')),
                            DropdownMenuItem(value: '24/1001 (23.976 FPS Film)', child: Text('24/1001 (23.976 FPS Film Broadcast)')),
                            DropdownMenuItem(value: '60 FPS', child: Text('60 FPS (Ultra Smooth Standard)')),
                            DropdownMenuItem(value: '30 FPS', child: Text('30 FPS (Standard Video)')),
                            DropdownMenuItem(value: '24 FPS', child: Text('24 FPS (Cinematic standard)')),
                            DropdownMenuItem(value: '15 FPS', child: Text('15 FPS (Compact Video)')),
                            DropdownMenuItem(value: '10 FPS', child: Text('10 FPS')),
                            DropdownMenuItem(value: '8 FPS', child: Text('8 FPS')),
                            DropdownMenuItem(value: '4 FPS', child: Text('4 FPS (Direct 1:1 Refresh)')),
                            DropdownMenuItem(value: '1 FPS', child: Text('1 FPS (1-sec Interval Timelapse)')),
                          ],
                          onChanged: (val) {
                            if (val != null) appState.setDefaultVideoSettings(fps: val);
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Rate Control: CRF vs CQ
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Rate Control Mode:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        SegmentedButton<String>(
                          style: const ButtonStyle(visualDensity: VisualDensity.compact),
                          segments: const [
                            ButtonSegment(value: 'CRF', label: Text('CRF (Rate Factor)')),
                            ButtonSegment(value: 'CQ', label: Text('CQ (Quantizer)')),
                          ],
                          selected: {appState.defaultVideoRateControl},
                          onSelectionChanged: (set) {
                            if (set.isNotEmpty) appState.setDefaultVideoSettings(rateControl: set.first);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (appState.defaultVideoRateControl == 'CRF') ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('High Q (14)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                          Text('Default CRF: ${appState.defaultCrfQuality.toInt()}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          const Text('Low Q (30)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                        ],
                      ),
                      Slider(
                        value: appState.defaultCrfQuality,
                        min: 14.0,
                        max: 30.0,
                        divisions: 16,
                        label: 'CRF ${appState.defaultCrfQuality.toInt()}',
                        onChanged: (val) => appState.setDefaultVideoSettings(crf: val),
                      ),
                    ] else ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('High Q (10)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                          Text('Default CQ: ${appState.defaultCqQuality.toInt()}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          const Text('Low Q (40)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                        ],
                      ),
                      Slider(
                        value: appState.defaultCqQuality,
                        min: 10.0,
                        max: 40.0,
                        divisions: 30,
                        label: 'CQ ${appState.defaultCqQuality.toInt()}',
                        onChanged: (val) => appState.setDefaultVideoSettings(cq: val),
                      ),
                    ],

                    const Divider(height: 20),

                    // Audio Default Codec & Quality Level
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Default Audio Track Codec', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                initialValue: appState.defaultAudioCodec,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'FLAC', child: Text('FLAC (Lossless Hi-Res - Default)')),
                                  DropdownMenuItem(value: 'AAC', child: Text('AAC (Universal Compatibility)')),
                                  DropdownMenuItem(value: 'Opus', child: Text('Opus (Interactive Audio)')),
                                  DropdownMenuItem(value: 'None', child: Text('None (Mute Video)')),
                                ],
                                onChanged: (val) {
                                  if (val != null) appState.setDefaultAudioSettings(codec: val);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Audio Quality Level', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                initialValue: appState.defaultAudioQualityLevel,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'High Quality (Hi-Res)', child: Text('High Quality (Hi-Res - Default)')),
                                  DropdownMenuItem(value: 'Master (Lossless / 24-bit 48 kHz)', child: Text('Master (Lossless / 24-bit 48 kHz)')),
                                  DropdownMenuItem(value: 'Standard (192 kbps)', child: Text('Standard (192 kbps)')),
                                  DropdownMenuItem(value: 'Voice / Telemetry (64-128 kbps)', child: Text('Voice / Telemetry (64-128 kbps)')),
                                ],
                                onChanged: (val) {
                                  if (val != null) appState.setDefaultAudioSettings(qualityLevel: val);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Sampling Rate & Bit Depth
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Default Sampling Rate', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                initialValue: appState.defaultAudioSampleRate,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'Input / Native', child: Text('Input / Native (Passthrough)')),
                                  DropdownMenuItem(value: '96 kHz', child: Text('96 kHz (Ultra Hi-Res)')),
                                  DropdownMenuItem(value: '48 kHz', child: Text('48 kHz (Standard SLM Default)')),
                                  DropdownMenuItem(value: '44.1 kHz', child: Text('44.1 kHz (CD Audio)')),
                                  DropdownMenuItem(value: '24 kHz', child: Text('24 kHz (Telemetry / Voice)')),
                                  DropdownMenuItem(value: '16 kHz', child: Text('16 kHz (Narrowband)')),
                                ],
                                onChanged: (val) {
                                  if (val != null) appState.setDefaultAudioSettings(sampleRate: val);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Default Bit Depth', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                initialValue: appState.defaultAudioBitDepth,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'Input / Native', child: Text('Input / Native (Passthrough)')),
                                  DropdownMenuItem(value: '32-bit Float', child: Text('32-bit Float (Full Dynamic Range)')),
                                  DropdownMenuItem(value: '24-bit', child: Text('24-bit (Hi-Res Default)')),
                                  DropdownMenuItem(value: '16-bit', child: Text('16-bit (Standard Audio)')),
                                ],
                                onChanged: (val) {
                                  if (val != null) appState.setDefaultAudioSettings(bitDepth: val);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Compression Effort / Efficiency Level (with visual indicators)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Compression Effort / Efficiency Level:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: appState.defaultAudioCompressionEffort <= 2
                                    ? Colors.orange.withValues(alpha: 0.2)
                                    : (appState.defaultAudioCompressionEffort <= 5
                                        ? Colors.blue.withValues(alpha: 0.2)
                                        : Colors.green.withValues(alpha: 0.2)),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: appState.defaultAudioCompressionEffort <= 2
                                      ? Colors.orangeAccent
                                      : (appState.defaultAudioCompressionEffort <= 5
                                          ? Colors.blueAccent
                                          : Colors.greenAccent),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                appState.defaultAudioCompressionEffort <= 2
                                    ? 'Effort ${appState.defaultAudioCompressionEffort.toInt()}/8: Fast Encode (Low CPU)'
                                    : (appState.defaultAudioCompressionEffort <= 5
                                        ? 'Effort ${appState.defaultAudioCompressionEffort.toInt()}/8: Balanced (Default)'
                                        : 'Effort ${appState.defaultAudioCompressionEffort.toInt()}/8: Max Compression Efficiency'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: appState.defaultAudioCompressionEffort <= 2
                                      ? Colors.orangeAccent
                                      : (appState.defaultAudioCompressionEffort <= 5
                                          ? Colors.blueAccent
                                          : Colors.greenAccent),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: appState.defaultAudioCompressionEffort,
                          min: 0.0,
                          max: 8.0,
                          divisions: 8,
                          label: 'Effort ${appState.defaultAudioCompressionEffort.toInt()}',
                          onChanged: (val) => appState.setDefaultAudioSettings(compressionEffort: val),
                        ),
                      ],
                    ),
                    if (appState.defaultAudioCodec == 'AAC') ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Low Q (64k)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                          Text('AAC Bitrate: ${appState.defaultAacBitrate.toInt()} kbps',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          const Text('High Q (320k)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                        ],
                      ),
                      Slider(
                        value: appState.defaultAacBitrate,
                        min: 64.0,
                        max: 320.0,
                        divisions: 16,
                        label: '${appState.defaultAacBitrate.toInt()} kbps',
                        onChanged: (val) => appState.setDefaultAudioSettings(aacBitrate: val),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          DropdownButton<String>(
                            value: appState.defaultAacProfile,
                            isDense: true,
                            underline: const SizedBox(),
                            items: const [
                              DropdownMenuItem(value: 'AAC-LC (Standard)', child: Text('AAC-LC (Standard)')),
                              DropdownMenuItem(value: 'HE-AAC v1', child: Text('HE-AAC v1')),
                              DropdownMenuItem(value: 'HE-AAC v2', child: Text('HE-AAC v2')),
                            ],
                            onChanged: (v) {
                              if (v != null) appState.setDefaultAudioSettings(aacProfile: v);
                            },
                          ),
                          DropdownButton<String>(
                            value: appState.defaultAacMode,
                            isDense: true,
                            underline: const SizedBox(),
                            items: const [
                              DropdownMenuItem(value: 'CBR (Constant)', child: Text('Constant Bitrate (CBR)')),
                              DropdownMenuItem(value: 'VBR (Variable)', child: Text('Variable Bitrate (VBR)')),
                            ],
                            onChanged: (v) {
                              if (v != null) appState.setDefaultAudioSettings(aacMode: v);
                            },
                          ),
                        ],
                      ),
                    ] else if (appState.defaultAudioCodec == 'Opus') ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Low Q (32k)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                          Text('Opus Bitrate: ${appState.defaultOpusBitrate.toInt()} kbps',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          const Text('High Q (256k)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                        ],
                      ),
                      Slider(
                        value: appState.defaultOpusBitrate,
                        min: 32.0,
                        max: 256.0,
                        divisions: 14,
                        label: '${appState.defaultOpusBitrate.toInt()} kbps',
                        onChanged: (val) => appState.setDefaultAudioSettings(opusBitrate: val),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          DropdownButton<String>(
                            value: appState.defaultOpusApplication,
                            isDense: true,
                            underline: const SizedBox(),
                            items: const [
                              DropdownMenuItem(value: 'Audio / Music (Full Band)', child: Text('Music / Full Band')),
                              DropdownMenuItem(value: 'VoIP / Speech', child: Text('VoIP / Speech')),
                            ],
                            onChanged: (v) {
                              if (v != null) appState.setDefaultAudioSettings(opusApplication: v);
                            },
                          ),
                          DropdownButton<String>(
                            value: appState.defaultOpusFrameSize,
                            isDense: true,
                            underline: const SizedBox(),
                            items: const [
                              DropdownMenuItem(value: '20 ms', child: Text('20 ms Frame')),
                              DropdownMenuItem(value: '40 ms', child: Text('40 ms Frame')),
                            ],
                            onChanged: (v) {
                              if (v != null) appState.setDefaultAudioSettings(opusFrameSize: v);
                            },
                          ),
                        ],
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
