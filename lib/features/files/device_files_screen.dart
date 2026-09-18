import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/safety/safety_interlock.dart';
import '../../theme/hbkg_style.dart';

class DeviceFilesScreen extends StatelessWidget {
  const DeviceFilesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    final dummyFiles = [
      {
        'name': 'Project_2026-09-17_Traffic.bkz',
        'date': '2026-09-17 18:30',
        'duration': '01:45:00',
        'size': '4.2 MB',
        'type': 'Broadband + 1/3 Octave',
      },
      {
        'name': 'Survey_2026-09-16_Industrial.bkz',
        'date': '2026-09-16 11:15',
        'duration': '00:30:00',
        'size': '1.8 MB',
        'type': 'Broadband Logging',
      },
      {
        'name': 'Baseline_Night_2026-09-15.bkz',
        'date': '2026-09-15 23:00',
        'duration': '08:00:00',
        'size': '18.6 MB',
        'type': 'Environmental Noise',
      },
    ];

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${appState.deviceInfo.model} Internal Memory',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Storage: ${appState.deviceInfo.storagePercent}% remaining (${appState.isDemo ? "Simulated Flash" : "Internal eMMC"})',
                          style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Refresh SLM Files'),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Queried file catalogue from instrument.')),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Card(
                child: ListView.separated(
                  itemCount: dummyFiles.length,
                  separatorBuilder: (ctx, idx) => const Divider(height: 1),
                  itemBuilder: (ctx, idx) {
                    final file = dummyFiles[idx];
                    return ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: HbkgColors.darkBorder,
                        child: Icon(Icons.folder_zip_outlined, color: HbkgColors.greenLive),
                      ),
                      title: Text(file['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        'Date: ${file['date']} | Duration: ${file['duration']} | Size: ${file['size']} | ${file['type']}',
                        style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.download_for_offline_outlined),
                            tooltip: 'Download file from SLM',
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Downloading ${file['name']} to local storage...')),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: HbkgColors.redOverload),
                            tooltip: 'Delete from SLM',
                            onPressed: () async {
                              final approved = await SafetyInterlock.confirmAction(
                                context: context,
                                actionName: 'Delete File from SLM',
                                description: 'Permanently remove ${file['name']} from instrument memory.',
                                level: SafetyLevel.level3Consequential,
                              );
                              if (approved && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Deleted ${file['name']}.')),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
