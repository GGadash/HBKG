import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/acoustic_data.dart';
import '../../core/utils/file_naming.dart';
import '../../theme/hbkg_style.dart';
import '../frequency/widgets/octave_analysis_report.dart';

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
          project: 'TrafficStudy',
          location: 'EastAvenue',
          extension: 'bkz',
          timestamp: DateTime(now.year, now.month, now.day, 1, 7, 54),
        ),
        'date': 'Today, 01:07',
        'duration': '01:15:00',
        'size': '3.8 MB',
        'profile': 'Realistic',
      },
      {
        'name': FileNamingService.generateFileName(
          prefix: 'HBKG',
          type: 'Simulated_Session',
          project: 'FactoryPlant',
          location: 'TurbineHall',
          extension: 'bkz',
          timestamp: now.subtract(const Duration(days: 1, hours: 3)),
        ),
        'date': 'Yesterday, 22:14',
        'duration': '00:45:00',
        'size': '2.1 MB',
        'profile': 'Event-based',
      },
      {
        'name': FileNamingService.generateFileName(
          prefix: 'HBKG',
          type: 'Simulated_Session',
          project: 'BaselineNight',
          location: 'BoundaryNorth',
          extension: 'bkz',
          timestamp: now.subtract(const Duration(days: 2, hours: 6)),
        ),
        'date': '2 days ago, 04:30',
        'duration': '08:00:00',
        'size': '19.4 MB',
        'profile': 'Smooth Pink Noise',
      },
    ];
  }

  void _generateNewDemoFile(AppState appState) {
    final now = DateTime.now();
    final profileName = appState.demoEngine.profile.name;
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
        'profile': profileName[0].toUpperCase() + profileName.substring(1),
      });
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Generated new simulated session file: $fileName'),
        backgroundColor: HbkgColors.greenLive,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;
    final data = appState.demoData;
    final engine = appState.demoEngine;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Banner: Explaining Demo Studio Isolation & Global Toggle
            Card(
              color: HbkgColors.amberWarning.withValues(alpha: 0.1),
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: HbkgColors.amberWarning, width: 1.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: HbkgColors.amberWarning,
                      radius: 20,
                      child: Icon(Icons.science, color: Colors.black, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Demo Simulation Studio (Isolated Environment)',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Generates realistic acoustic profiles for offline exploration and testing. Simulated files and runs are completely isolated from physical SLM internal storage.',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Global Demo Mode Toggle
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: appState.isDemo ? HbkgColors.amberWarning : Colors.white12,
                        foregroundColor: appState.isDemo ? Colors.black : Colors.white,
                      ),
                      icon: Icon(appState.isDemo ? Icons.check_circle : Icons.toggle_off_outlined),
                      label: Text(appState.isDemo ? 'Demo Active Globally' : 'Activate in Main Views'),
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

            // Simulation Engine Controls & Parameters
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
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        // Primary Engine Start / Stop Trigger
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: engine.isRunning ? HbkgColors.greenLive : HbkgColors.blueSecondary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          ),
                          icon: Icon(engine.isRunning ? Icons.pause_circle_outline : Icons.play_circle_outline, size: 18),
                          label: Text(
                            engine.isRunning ? 'Pause Simulation Engine' : 'Start Simulation Demo',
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
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Profile Selector
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Acoustic Profile: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            const SizedBox(width: 6),
                            SegmentedButton<DemoProfile>(
                              style: const ButtonStyle(visualDensity: VisualDensity.compact),
                              segments: const [
                                ButtonSegment(
                                  value: DemoProfile.realistic,
                                  label: Text('Realistic (Default)'),
                                ),
                                ButtonSegment(
                                  value: DemoProfile.smooth,
                                  label: Text('Smooth Pink'),
                                ),
                                ButtonSegment(
                                  value: DemoProfile.eventBased,
                                  label: Text('Event-based / Transient'),
                                ),
                              ],
                              selected: {engine.profile},
                              onSelectionChanged: (set) {
                                if (set.isNotEmpty) appState.setDemoProfile(set.first);
                              },
                            ),
                          ],
                        ),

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

            // Live Simulator Readouts Grid
            LayoutBuilder(
              builder: (context, constraints) {
                final count = constraints.maxWidth > 1000 ? 4 : (constraints.maxWidth > 650 ? 3 : 2);
                return GridView.count(
                  crossAxisCount: count,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.4,
                  children: [
                    _buildDemoTile('LAF (Simulated)', data.laf.toStringAsFixed(1), 'dB', accent),
                    _buildDemoTile('LAS (Simulated)', data.las.toStringAsFixed(1), 'dB', HbkgColors.blueSecondary),
                    _buildDemoTile('LAeq (Simulated)', data.laeq.toStringAsFixed(1), 'dB', HbkgColors.adaptiveTextPrimary(context)),
                    _buildDemoTile('LCpeak (Simulated)', data.lcpeak.toStringAsFixed(1), 'dB', HbkgColors.amberWarning),
                    _buildDemoTile('LCeq - LAeq', data.lceqMinusLaeq.toStringAsFixed(1), 'dB', Colors.cyanAccent),
                    _buildDemoTile('LAIeq - LAFeq', data.laieqMinusLafeq.toStringAsFixed(1), 'dB', const Color(0xFFFF4081)),
                    _buildDemoTile('LZeq (Simulated)', data.lzeq.toStringAsFixed(1), 'dB', const Color(0xFFFFD54F)),
                    _buildDemoTile('Elapsed Time', '${data.elapsedSeconds.toStringAsFixed(0)}s', 'sec', Colors.greenAccent),
                  ],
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
                              child: const Icon(Icons.science_outlined, color: HbkgColors.amberWarning),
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
                            color: HbkgColors.amberWarning.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Demo Studio Isolation',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: HbkgColors.amberWarning),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Renders the exact same interactive chart, cursor box, NR rating, and data table!
                    OctaveAnalysisReportWidget(
                      data: data,
                      frequencyMode: appState.frequencyMode,
                      onFrequencyModeChanged: appState.setFrequencyMode,
                      projectName: 'Simulated Acoustic Survey (${engine.profile.name.toUpperCase()})',
                      isOffline: false,
                      dataProvenance: 'Demo Simulation Studio',
                      showToolbar: false, // already configured above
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

  Widget _buildDemoTile(String title, String value, String unit, Color color) {
    return Card(
      color: Colors.white.withValues(alpha: 0.03),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.bold)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                ),
                const SizedBox(width: 4),
                Text(unit, style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary)),
              ],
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
