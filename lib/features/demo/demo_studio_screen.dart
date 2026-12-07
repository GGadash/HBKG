import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/acoustic_data.dart';
import '../../core/services/demo_audio_service.dart';
import '../../core/simulation/demo_engine.dart';
import '../../core/utils/file_naming.dart';
import '../../theme/hbkg_style.dart';
import '../dashboard/widgets/dashboard_parameter_dialog.dart';
import '../frequency/widgets/mobile_frequency_view.dart';
import '../frequency/widgets/octave_analysis_report.dart';
import 'widgets/audio_playback_studio_dialog.dart';

class DemoStudioScreen extends StatefulWidget {
  const DemoStudioScreen({super.key});

  @override
  State<DemoStudioScreen> createState() => _DemoStudioScreenState();
}

class _DemoStudioScreenState extends State<DemoStudioScreen> {
  // Isolated Simulated Demo Files Catalog
  late List<Map<String, String>> _demoFiles;

  @override
  void initState() {
    super.initState();
    _initDemoFiles();
  }

  void _initDemoFiles() {
    final now = DateTime.now();
    _demoFiles = [
      {
        'name': FileNamingService.generateFileName(
          prefix: 'HBKG',
          type: 'Simulated_Session',
          project: 'TransientEvents',
          location: 'StationWest',
          extension: 'bkz',
          timestamp: DateTime(now.year, now.month, now.day, 1, 7, 54),
        ),
        'date': 'Today, 01:07',
        'duration': '01:15:00',
        'size': '3.8 MB',
        'profile': 'Event-based / Transient',
      },
      {
        'name': FileNamingService.generateFileName(
          prefix: 'HBKG',
          type: 'Simulated_Session',
          project: 'TrafficStudy',
          location: 'EastAvenue',
          extension: 'bkz',
          timestamp: now.subtract(const Duration(days: 1, hours: 3)),
        ),
        'date': 'Yesterday, 22:14',
        'duration': '00:45:00',
        'size': '2.1 MB',
        'profile': 'Realistic Environmental',
      },
      {
        'name': FileNamingService.generateFileName(
          prefix: 'HBKG',
          type: 'Simulated_Session',
          project: 'AcousticLab',
          location: 'PinkNoiseTest',
          extension: 'bkz',
          timestamp: now.subtract(const Duration(days: 2, hours: 6)),
        ),
        'date': '2 days ago, 04:30',
        'duration': '08:00:00',
        'size': '19.4 MB',
        'profile': 'Pink Noise',
      },
    ];
  }

  void _generateNewDemoFile(AppState appState) {
    final now = DateTime.now();
    final profileName = _getProfileDisplayName(appState.demoEngine.profile);
    final projectName = appState.metadata.project.isNotEmpty
        ? appState.metadata.project
        : 'DemoSurvey';
    final locationName = appState.metadata.location.isNotEmpty
        ? appState.metadata.location
        : 'Station1';

    final fileName = FileNamingService.generateFileName(
      prefix: 'HBKG',
      type: 'Simulated_Session',
      project: projectName,
      location: locationName,
      extension: 'bkz',
      timestamp: now,
    );

    setState(() {
      _demoFiles.insert(0, {
        'name': fileName,
        'date': 'Just now',
        'duration': '${(appState.demoData.elapsedSeconds / 60).toStringAsFixed(0)} min',
        'size': '1.2 MB',
        'profile': profileName,
      });
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Generated new simulated session file: $fileName'),
        backgroundColor: const Color(0xFFEA580C),
      ),
    );
  }

  String _getProfileDisplayName(DemoProfile profile) {
    switch (profile) {
      case DemoProfile.audioPlayback:
        return 'Audio Playback Simulation';
      case DemoProfile.eventBased:
        return 'Event-based / Transient';
      case DemoProfile.realistic:
        return 'Realistic Environmental';
      case DemoProfile.brownNoise:
        return 'Brownian / Red Noise';
      case DemoProfile.greyNoise:
        return 'Grey Noise';
      case DemoProfile.pinkNoise:
      case DemoProfile.smooth:
        return 'Pink Noise (Flat)';
      case DemoProfile.blueNoise:
        return 'Blue Noise (+6 dB/oct)';
      case DemoProfile.whiteNoise:
        return 'White Noise (+3 dB/oct)';
    }
  }

  Color _getProfileColor(DemoProfile profile) {
    switch (profile) {
      case DemoProfile.audioPlayback:
        return const Color(0xFF8B5CF6);
      case DemoProfile.eventBased:
        return const Color(0xFFFF4081);
      case DemoProfile.realistic:
        return HbkgColors.greenLive;
      case DemoProfile.brownNoise:
        return const Color(0xFFA16207);
      case DemoProfile.greyNoise:
        return const Color(0xFF94A3B8);
      case DemoProfile.pinkNoise:
      case DemoProfile.smooth:
        return const Color(0xFFEC4899);
      case DemoProfile.blueNoise:
        return const Color(0xFF38BDF8);
      case DemoProfile.whiteNoise:
        return Colors.white70;
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;
    final data = appState.demoData;
    final engine = appState.demoEngine;
    final size = MediaQuery.of(context).size;
    final isLandscapePhone = size.height < 500 && size.width < AppConstants.desktopBreakpoint;
    final isMobile = size.width < AppConstants.mobileBreakpoint || isLandscapePhone;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Banner: Explaining Demo Studio Isolation & Global Toggle with Safety Orange
            Card(
              color: const Color(0xFFEA580C).withValues(alpha: 0.12),
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: Color(0xFFEA580C), width: 1.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xFFEA580C),
                      radius: 20,
                      child: Icon(Icons.science, color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Demo Simulation Studio (Isolated Environment)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFEA580C),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Generates mathematically and acoustically validated signal profiles for offline exploration and testing. Simulated files and measurements are completely isolated from physical SLM internal storage.',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white.withValues(alpha: 0.85) : const Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Global Demo Mode Toggle
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: appState.isDemo ? const Color(0xFFEA580C) : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                        foregroundColor: appState.isDemo ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF1E293B)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      icon: Icon(appState.isDemo ? Icons.check_circle : Icons.toggle_off_outlined),
                      label: Text(
                        appState.isDemo ? 'Demo Active Globally' : 'Activate in Main Views',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        if (appState.isDemo) {
                          appState.deactivateDemoMode();
                        } else {
                          appState.activateDemoMode();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Simulation Engine Controls & Acoustic Profile Selection
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Simulation Parameters & Generator Controls',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        // Primary Engine Start / Stop Trigger
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: engine.isRunning ? const Color(0xFF0284C7) : const Color(0xFFEA580C),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          ),
                          icon: Icon(engine.isRunning ? Icons.pause_circle_outline : Icons.play_circle_outline, size: 18),
                          label: Text(
                            engine.isRunning ? 'Pause Simulation Engine' : 'Start Simulation Engine',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          onPressed: () {
                            setState(() {
                              if (engine.isRunning) {
                                engine.stop();
                              } else {
                                engine.start();
                              }
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Acoustic Profile Selector (Custom Actual Audio File 1st, Event-based 2nd, Realistic 3rd, Long button for Color Noises)
                    _buildProfileSelector(context, appState, engine),

                    const SizedBox(height: 12),

                    // Dedicated Audio Playback Controls & Transport Row
                    _buildAudioPlaybackControlsRow(context, appState),

                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 14),

                    Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Frequency Mode Selector
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Frequency Mode: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            const SizedBox(width: 6),
                            SegmentedButton<FrequencyMode>(
                              style: const ButtonStyle(visualDensity: VisualDensity.compact),
                              segments: const [
                                ButtonSegment(
                                  value: FrequencyMode.infraSound,
                                  label: Text('1Hz - 20kHz'),
                                ),
                                ButtonSegment(
                                  value: FrequencyMode.extended,
                                  label: Text('6.3Hz - 20kHz (Default)'),
                                ),
                                ButtonSegment(
                                  value: FrequencyMode.normal,
                                  label: Text('12.5Hz - 20kHz'),
                                ),
                              ],
                              selected: {appState.frequencyMode},
                              onSelectionChanged: (set) {
                                if (set.isNotEmpty) appState.setFrequencyMode(set.first);
                              },
                            ),
                          ],
                        ),

                        // Quick Summary Save
                        OutlinedButton.icon(
                          icon: const Icon(Icons.save_alt, size: 16),
                          label: const Text('Save Demo Summary'),
                          onPressed: () => _saveDemoSummary(context, data),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Section Header: Full Parameter Matrix (Matching Dashboard Layout & Order, No SLM Hardware Controls)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.dashboard_customize_outlined, size: 18, color: Color(0xFFEA580C)),
                    SizedBox(width: 8),
                    Text(
                      'Live Simulated Acoustic Parameters (All Dashboard Metrics)',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEA580C).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFEA580C).withValues(alpha: 0.4)),
                  ),
                  child: const Text(
                    'SIMULATED DATA',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFFEA580C)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Live Simulator Readouts Grid: Renders ALL Dashboard Parameters in Matching Order
            LayoutBuilder(
              builder: (context, constraints) {
                final count = constraints.maxWidth > 1250
                    ? 5
                    : (constraints.maxWidth > 950
                        ? 4
                        : (constraints.maxWidth > 650 ? 3 : 2));

                // Same parameter sequence as Dashboard tab + complete set of extended acoustic metrics
                final demoParamKeys = [
                  'LAeq (Total)',
                  'LAF10',
                  'LAF50',
                  'LAF90',
                  'LCeq (Total)',
                  'LAFmax (Meas)',
                  'LAIeq - LAFeq',
                  'LCFmax (Meas)',
                  'LCFeq - LAFeq',
                  'LCpeak (Meas)',
                  'LZeq (Total)',
                  'LZpeak (Meas)',
                  'LAFmin (Meas)',
                  'LCpeak,1s (Curr)',
                  'LZpeak,1s (Curr)',
                  'LAeq (Current)',
                  'LCeq (Current)',
                  'LZeq (Current)',
                  'LAF',
                  'LAS',
                  'LAI',
                  'LCF',
                  'LCS',
                  'LCI',
                  'LZF',
                  'LZS',
                  'LZI',
                  'LAF5',
                  'LAF95',
                  'LAeq,mov',
                ];

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: count,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.45,
                  ),
                  itemCount: demoParamKeys.length + 2, // +2 for Duration and Profile
                  itemBuilder: (context, index) {
                    if (index < demoParamKeys.length) {
                      final key = demoParamKeys[index];
                      final info = resolveParamInfo(
                        key,
                        data,
                        false,
                        accent,
                        isMeasuringOrLoaded: true,
                        isDark: isDark,
                      );

                      final isOverload = (key == 'LCpeak' || key == 'LCpeak (Meas)') && data.isOverload;

                      return _buildDemoParameterCard(
                        context,
                        title: info.$1,
                        subtitle: info.$2,
                        value: info.$3,
                        unit: 'dB',
                        accentColor: info.$4,
                        badge: isOverload ? 'OVERLOAD' : null,
                      );
                    } else if (index == demoParamKeys.length) {
                      // Extended Metric 1: Elapsed Duration
                      return _buildDemoParameterCard(
                        context,
                        title: 'Elapsed Time',
                        subtitle: 'Simulation Run Duration',
                        value: '${data.elapsedSeconds.toStringAsFixed(0)}s',
                        unit: 'sec',
                        accentColor: Colors.greenAccent,
                      );
                    } else {
                      // Extended Metric 2: Profile Indicator
                      final profName = _getProfileDisplayName(engine.profile);
                      return _buildDemoParameterCard(
                        context,
                        title: 'Acoustic Profile',
                        subtitle: 'Active Sound Generator',
                        value: profName.split(' ').first,
                        unit: '',
                        accentColor: _getProfileColor(engine.profile),
                      );
                    }
                  },
                );
              },
            ),

            const SizedBox(height: 16),

            // Isolated Simulated Demo Files Catalog Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Simulated Demo Files Catalog (Isolated from SLM)',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Demo session files saved with strict timestamp formatting (yyyy-MM-dd_HHhMMsSS).',
                              style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(context)),
                            ),
                          ],
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Generate New Demo File'),
                          onPressed: () => _generateNewDemoFile(appState),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    if (_demoFiles.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Center(
                          child: Text(
                            'No simulated demo files. Click "Generate New Demo File" to create one.',
                            style: TextStyle(color: HbkgColors.adaptiveTextSecondary(context), fontSize: 13),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _demoFiles.length,
                        separatorBuilder: (ctx, idx) => const Divider(height: 1),
                        itemBuilder: (ctx, idx) {
                          final file = _demoFiles[idx];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            leading: CircleAvatar(
                              backgroundColor: isDark ? HbkgColors.darkBorder : const Color(0xFFE2E8F0),
                              child: const Icon(Icons.science_outlined, color: Color(0xFFEA580C)),
                            ),
                            title: Text(
                              file['name']!,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 12.5),
                            ),
                            subtitle: Text(
                              'Date: ${file['date']} | Duration: ${file['duration']} | Size: ${file['size']} | Profile: ${file['profile']}',
                              style: TextStyle(fontSize: 11.5, color: HbkgColors.adaptiveTextSecondary(context)),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.download_outlined),
                                  tooltip: 'Export / Download simulated file',
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Exported ${file['name']} to local folder.')),
                                    );
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: HbkgColors.redOverload),
                                  tooltip: 'Remove from Demo Studio',
                                  onPressed: () {
                                    setState(() {
                                      _demoFiles.removeAt(idx);
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Removed ${file['name']} from Demo Studio.')),
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Mirrored 1/3-Octave Band Spectrum & Table (Matching FrequencyAnalysisScreen & PDF)
            Card(
              color: isDark ? const Color(0xFF131822) : const Color(0xFFF8FAFC),
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.equalizer, size: 18, color: HbkgColors.blueSecondary),
                            SizedBox(width: 8),
                            Text(
                              'Mirrored 1/3-Octave Analysis (Simulated Data)',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEA580C).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFFEA580C).withValues(alpha: 0.5)),
                          ),
                          child: const Text(
                            'Demo Studio Isolation',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFEA580C)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Renders the exact same interactive chart, cursor box, NR rating, and data table!
                    if (isMobile)
                      MobileFrequencyView(
                        customData: data,
                        isDemoStudio: true,
                        isEmbedded: true,
                      )
                    else
                      OctaveAnalysisReportWidget(
                        data: data,
                        frequencyMode: appState.frequencyMode,
                        onFrequencyModeChanged: appState.setFrequencyMode,
                        projectName: 'Simulated Acoustic Survey (${engine.profile.name.toUpperCase()})',
                        isOffline: false,
                        dataProvenance: '[DEMO SIMULATION — NOT REAL SLM DATA]',
                        showToolbar: true,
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

  /// Profile Selector UI: Event-based (1st & Default), Realistic (2nd), and big long button for Color Noises
  Widget _buildProfileSelector(BuildContext context, AppState appState, DemoEngine engine) {
    final currentProfile = engine.profile;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isNoiseSelected = currentProfile == DemoProfile.brownNoise ||
        currentProfile == DemoProfile.greyNoise ||
        currentProfile == DemoProfile.pinkNoise ||
        currentProfile == DemoProfile.blueNoise ||
        currentProfile == DemoProfile.whiteNoise ||
        currentProfile == DemoProfile.smooth;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Acoustic Profile:',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // 0. Beginning: Custom Actual Audio File / Playlist (First Option per User Direction)
            ChoiceChip(
              avatar: Icon(
                Icons.audio_file,
                size: 16,
                color: currentProfile == DemoProfile.audioPlayback
                    ? Colors.white
                    : const Color(0xFF8B5CF6),
              ),
              label: const Text('Custom Actual Audio File / Playlist'),
              selected: currentProfile == DemoProfile.audioPlayback,
              selectedColor: const Color(0xFF8B5CF6),
              labelStyle: TextStyle(
                color: currentProfile == DemoProfile.audioPlayback ? Colors.white : null,
                fontWeight: currentProfile == DemoProfile.audioPlayback ? FontWeight.bold : FontWeight.w600,
                fontSize: 12,
              ),
              onSelected: (selected) {
                appState.setDemoProfile(DemoProfile.audioPlayback);
              },
            ),

            // 1. Event-based / Transient (Default)
            ChoiceChip(
              avatar: Icon(
                Icons.flash_on,
                size: 16,
                color: currentProfile == DemoProfile.eventBased
                    ? Colors.white
                    : const Color(0xFFFF4081),
              ),
              label: const Text('Event-based / Transient (Default)'),
              selected: currentProfile == DemoProfile.eventBased,
              selectedColor: const Color(0xFFE11D48),
              labelStyle: TextStyle(
                color: currentProfile == DemoProfile.eventBased ? Colors.white : null,
                fontWeight: currentProfile == DemoProfile.eventBased ? FontWeight.bold : FontWeight.w600,
                fontSize: 12,
              ),
              onSelected: (selected) {
                if (selected) appState.setDemoProfile(DemoProfile.eventBased);
              },
            ),

            // 2. Second: Realistic Environmental
            ChoiceChip(
              avatar: Icon(
                Icons.nature_people,
                size: 16,
                color: currentProfile == DemoProfile.realistic
                    ? Colors.white
                    : HbkgColors.greenLive,
              ),
              label: const Text('Realistic Environmental'),
              selected: currentProfile == DemoProfile.realistic,
              selectedColor: HbkgColors.greenLive,
              labelStyle: TextStyle(
                color: currentProfile == DemoProfile.realistic ? Colors.white : null,
                fontWeight: currentProfile == DemoProfile.realistic ? FontWeight.bold : FontWeight.w600,
                fontSize: 12,
              ),
              onSelected: (selected) {
                if (selected) appState.setDemoProfile(DemoProfile.realistic);
              },
            ),

            // 3. A big long button, split into Brown, Grey, Pink, Blue, and White Noise
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isNoiseSelected
                    ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0))
                    : (isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9)),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isNoiseSelected ? const Color(0xFF0284C7) : (isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                  width: isNoiseSelected ? 1.5 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.waves,
                          size: 16,
                          color: isNoiseSelected ? const Color(0xFF38BDF8) : HbkgColors.adaptiveTextSecondary(context),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Noise Generator:',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: isNoiseSelected
                                ? (isDark ? Colors.white : const Color(0xFF0F172A))
                                : HbkgColors.adaptiveTextSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  _buildNoiseSubButton('Brown', DemoProfile.brownNoise, const Color(0xFFA16207), currentProfile, appState, isDark),
                  const SizedBox(width: 4),
                  _buildNoiseSubButton('Grey', DemoProfile.greyNoise, const Color(0xFF94A3B8), currentProfile, appState, isDark),
                  const SizedBox(width: 4),
                  _buildNoiseSubButton('Pink', DemoProfile.pinkNoise, const Color(0xFFEC4899), currentProfile, appState, isDark),
                  const SizedBox(width: 4),
                  _buildNoiseSubButton('Blue', DemoProfile.blueNoise, const Color(0xFF38BDF8), currentProfile, appState, isDark),
                  const SizedBox(width: 4),
                  _buildNoiseSubButton('White', DemoProfile.whiteNoise, const Color(0xFFF8FAFC), currentProfile, appState, isDark),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNoiseSubButton(
    String label,
    DemoProfile profile,
    Color color,
    DemoProfile activeProfile,
    AppState appState,
    bool isDark,
  ) {
    final isSelected = activeProfile == profile || (profile == DemoProfile.pinkNoise && activeProfile == DemoProfile.smooth);
    return InkWell(
      onTap: () => appState.setDemoProfile(profile),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? color : (isDark ? Colors.white10 : Colors.white),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? color : (isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
            width: isSelected ? 1.5 : 0.8,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? (color == const Color(0xFFF8FAFC) ? Colors.black : Colors.white) : color,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected
                    ? (color == const Color(0xFFF8FAFC) ? Colors.black : Colors.white)
                    : (isDark ? Colors.white70 : const Color(0xFF334155)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Prominent Audio Playback Controls & Transport Row on Main Demo Screen
  Widget _buildAudioPlaybackControlsRow(BuildContext context, AppState appState) {
    final audio = appState.demoAudioService;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final track = audio.currentTrack;
    final isAudioActive = appState.demoProfile == DemoProfile.audioPlayback;

    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isAudioActive
                ? const Color(0xFF8B5CF6).withValues(alpha: isDark ? 0.16 : 0.08)
                : (isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isAudioActive
                  ? const Color(0xFF8B5CF6).withValues(alpha: 0.5)
                  : (isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
              width: isAudioActive ? 1.4 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Line 1: Track indicator, name, time elapsed, and dedicated studio window button
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isAudioActive ? 'AUDIO PLAYBACK ACTIVE' : 'AUDIO PLAYBACK STANDBY',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF8B5CF6),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (track != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        track.formatBadge,
                        style: const TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                          color: HbkgColors.blueSecondary,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      track != null ? track.title : 'No track loaded — Tap Studio / Playlist Window to select',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isAudioActive ? (isDark ? Colors.white : const Color(0xFF0F172A)) : Colors.grey,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${audio.positionString} / ${audio.durationString}',
                    style: const TextStyle(fontSize: 11, fontFamily: 'monospace', fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 10),
                  // Small Dedicated Window Button
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      side: const BorderSide(color: Color(0xFF8B5CF6), width: 1.2),
                      backgroundColor: const Color(0xFF8B5CF6).withValues(alpha: 0.08),
                    ),
                    icon: const Icon(Icons.open_in_new, size: 14, color: Color(0xFF8B5CF6)),
                    label: const Text(
                      'Dedicated Studio Window',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF8B5CF6)),
                    ),
                    onPressed: () {
                      showAudioPlaybackStudioDialog(context, appState);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Line 2: Transport controls, loop mode, volume and gain steppers
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.skip_previous, size: 20),
                        tooltip: 'Previous Track',
                        visualDensity: VisualDensity.compact,
                        onPressed: audio.playlist.isNotEmpty ? () => audio.previousTrack() : null,
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF8B5CF6),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        ),
                        onPressed: () {
                          if (!isAudioActive) {
                            appState.setDemoProfile(DemoProfile.audioPlayback);
                          }
                          audio.togglePlayPause();
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(audio.isPlaying ? Icons.pause : Icons.play_arrow, size: 16),
                            const SizedBox(width: 4),
                            Text(audio.isPlaying ? 'Pause' : 'Play', style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.stop, size: 20),
                        tooltip: 'Stop Playback',
                        visualDensity: VisualDensity.compact,
                        onPressed: audio.isPlaying || audio.isPaused ? () => audio.stop() : null,
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_next, size: 20),
                        tooltip: 'Next Track',
                        visualDensity: VisualDensity.compact,
                        onPressed: audio.playlist.isNotEmpty ? () => audio.nextTrack() : null,
                      ),
                      const SizedBox(width: 6),
                      // Loop Mode Toggle Button (Default: Loop Playlist)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          side: BorderSide(
                            color: audio.loopMode != DemoLoopMode.none
                                ? const Color(0xFF8B5CF6)
                                : Colors.grey.withValues(alpha: 0.4),
                          ),
                        ),
                        icon: Icon(
                          audio.loopMode == DemoLoopMode.track
                              ? Icons.repeat_one
                              : (audio.loopMode == DemoLoopMode.playlist ? Icons.repeat : Icons.arrow_forward),
                          size: 14,
                          color: audio.loopMode != DemoLoopMode.none ? const Color(0xFF8B5CF6) : Colors.grey,
                        ),
                        label: Text(
                          audio.loopMode == DemoLoopMode.track
                              ? 'Loop Track'
                              : (audio.loopMode == DemoLoopMode.playlist ? 'Loop Playlist' : 'No Loop'),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: audio.loopMode != DemoLoopMode.none ? const Color(0xFF8B5CF6) : Colors.grey,
                          ),
                        ),
                        onPressed: () {
                          audio.cycleLoopMode();
                          appState.setDemoAudioLoopMode(audio.loopMode);
                        },
                      ),
                    ],
                  ),

                  // Volume & SPL Level Calibration Controls
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.volume_down, size: 16),
                        tooltip: 'Volume Down',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => audio.volumeDown(),
                      ),
                      SizedBox(
                        width: 70,
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4),
                            activeTrackColor: HbkgColors.greenLive,
                            thumbColor: HbkgColors.greenLive,
                          ),
                          child: Slider(
                            value: audio.volume,
                            onChanged: (val) => audio.setVolume(val),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.volume_up, size: 16),
                        tooltip: 'Volume Up',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => audio.volumeUp(),
                      ),
                      Text(
                        '${(audio.volume * 100).toInt()}%',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                      ),
                      const SizedBox(width: 8),
                      // SPL Gain Stepper
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('SPL Gain: ', style: TextStyle(fontSize: 10, color: Colors.grey)),
                            InkWell(
                              onTap: () => audio.dbGainDown(),
                              child: const Icon(Icons.remove, size: 12),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3.0),
                              child: Text(
                                '${audio.dbGain >= 0 ? "+" : ""}${audio.dbGain.toStringAsFixed(0)} dB',
                                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold),
                              ),
                            ),
                            InkWell(
                              onTap: () => audio.dbGainUp(),
                              child: const Icon(Icons.add, size: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  /// Modern Dashboard-Style Acoustic Parameter Card for Demo Studio
  Widget _buildDemoParameterCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String value,
    required String unit,
    required Color accentColor,
    String? badge,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      color: accentColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: HbkgColors.redOverload,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              style: TextStyle(fontSize: 10, color: HbkgColors.adaptiveTextSecondary(context)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                      letterSpacing: -0.5,
                    ),
                  ),
                  if (unit.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    Text(
                      unit,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _saveDemoSummary(BuildContext context, AcousticData data) {
    final csv = StringBuffer();
    csv.writeln('Parameter,Value,Unit');
    csv.writeln('Timestamp,${data.timestamp.toIso8601String()},ISO');
    csv.writeln('LAF,${data.laf.toStringAsFixed(1)},dB');
    csv.writeln('LAS,${data.las.toStringAsFixed(1)},dB');
    csv.writeln('LAI,${data.lai.toStringAsFixed(1)},dB');
    csv.writeln('LAeq,${data.laeq.toStringAsFixed(1)},dB');
    csv.writeln('LCeq,${data.lceq.toStringAsFixed(1)},dB');
    csv.writeln('LZeq,${data.lzeq.toStringAsFixed(1)},dB');
    csv.writeln('LCpeak,${data.lcpeak.toStringAsFixed(1)},dB');
    csv.writeln('LZpeak,${data.lzpeak.toStringAsFixed(1)},dB');
    csv.writeln('LCeq-LAeq,${data.lceqMinusLaeq.toStringAsFixed(1)},dB');
    csv.writeln('LAIeq-LAFeq,${data.laieqMinusLafeq.toStringAsFixed(1)},dB');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle_outline, color: HbkgColors.greenLive),
            SizedBox(width: 8),
            Text('Demo Summary Saved'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Main values captured from active simulation:'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                csv.toString(),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
