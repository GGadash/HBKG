import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'package:url_launcher/url_launcher.dart';
import '../app_state.dart';
import '../services/gps_geotag_service.dart';
import '../../theme/hbkg_style.dart';

/// Centralized file saving and directory service.
///
/// Features:
/// - Default working directory management (`Documents\HBKG`).
/// - Optional save path confirmation via interactive browsing/entry dialog.
/// - 5-second notification with clickable "Open Folder" action.
class StorageService {
  /// Resolves the fallback default working directory.
  static Future<String> getInitialDefaultFolder() async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final hbkgDir = Directory('${docDir.path}${Platform.pathSeparator}HBKG');
      if (!await hbkgDir.exists()) {
        await hbkgDir.create(recursive: true);
      }
      return hbkgDir.path;
    } catch (_) {
      return Directory.current.path;
    }
  }

  /// Opens native Windows FolderBrowserDialog or fallback directory picker.
  static Future<String?> pickFolder(BuildContext context, {String? initialDirectory}) async {
    if (Platform.isWindows) {
      try {
        final initPath = initialDirectory ?? (await getInitialDefaultFolder());
        final psCommand = '''
Add-Type -AssemblyName System.Windows.Forms
\$dialog = New-Object System.Windows.Forms.FolderBrowserDialog
\$dialog.Description = "Select Working Directory for HBKG Studio"
\$dialog.SelectedPath = "$initPath"
\$dialog.ShowNewFolderButton = \$true
if (\$dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
  Write-Output \$dialog.SelectedPath
}
''';
        final result = await Process.run('powershell', ['-NoProfile', '-Command', psCommand]);
        if (result.exitCode == 0) {
          final chosen = result.stdout.toString().trim();
          if (chosen.isNotEmpty && await Directory(chosen).exists()) {
            return chosen;
          }
        }
      } catch (_) {
        // Fallback to in-app path input dialog if PowerShell GUI is restricted
      }
    }

    // Interactive In-App Dialog Fallback
    final defaultPath = initialDirectory ?? await getInitialDefaultFolder();
    if (!context.mounted) return null;
    final controller = TextEditingController(text: defaultPath);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.folder_open, color: HbkgColors.blueSecondary),
            SizedBox(width: 8),
            Text('Select Working Folder'),
          ],
        ),
        content: SizedBox(
          width: 450,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter or paste the folder path where exports, recordings, and captures will be saved:',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'Folder Path',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.folder),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Documents/HBKG'),
                    onPressed: () async {
                      controller.text = await getInitialDefaultFolder();
                    },
                  ),
                  ActionChip(
                    label: const Text('Desktop'),
                    onPressed: () async {
                      try {
                        final home = Platform.environment['USERPROFILE'] ?? '';
                        if (home.isNotEmpty) controller.text = '$home\\Desktop';
                      } catch (_) {}
                    },
                  ),
                  ActionChip(
                    label: const Text('Downloads'),
                    onPressed: () async {
                      try {
                        final home = Platform.environment['USERPROFILE'] ?? '';
                        if (home.isNotEmpty) controller.text = '$home\\Downloads';
                      } catch (_) {}
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final path = controller.text.trim();
              Navigator.of(ctx).pop(path.isNotEmpty ? path : null);
            },
            child: const Text('Select'),
          ),
        ],
      ),
    );
  }

  /// Opens native Windows OpenFileDialog to select a measurement or export file.
  static Future<String?> pickFile(
    BuildContext context, {
    String? initialDirectory,
    String filter = 'Measurement Files (*.bkz;*.json;*.csv)|*.bkz;*.json;*.csv|All files (*.*)|*.*',
  }) async {
    if (Platform.isWindows) {
      try {
        final initPath = initialDirectory ?? (await getInitialDefaultFolder());
        final psCommand = '''
Add-Type -AssemblyName System.Windows.Forms
\$dialog = New-Object System.Windows.Forms.OpenFileDialog
\$dialog.Title = "Select Measurement File"
\$dialog.InitialDirectory = "$initPath"
\$dialog.Filter = "$filter"
if (\$dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
  Write-Output \$dialog.FileName
}
''';
        final result = await Process.run('powershell', ['-NoProfile', '-Command', psCommand]);
        if (result.exitCode == 0) {
          final chosen = result.stdout.toString().trim();
          if (chosen.isNotEmpty && await File(chosen).exists()) {
            return chosen;
          }
        }
      } catch (_) {}
    }
    return null;
  }

  /// Saves a file honoring the user's confirmation policy.
  ///
  /// If `confirmPathWhenSaving` is true (and not bypassed): prompts the user to confirm/browse the folder.
  /// If false: saves directly to `defaultWorkingFolder`.
  /// Shows a 5-second SnackBar with a button to open the folder.
  static Future<File?> saveFile({
    required BuildContext context,
    required AppState appState,
    required String fileName,
    required List<int> bytes,
    String? subFolder,
    bool bypassFolderConfirmation = false,
  }) async {
    String targetFolder = appState.defaultWorkingFolder;
    if (targetFolder.isEmpty) {
      targetFolder = await getInitialDefaultFolder();
      appState.setDefaultWorkingFolder(targetFolder);
    }

    if (subFolder != null && subFolder.isNotEmpty) {
      targetFolder = '$targetFolder${Platform.pathSeparator}$subFolder';
    }

    if (!context.mounted) return null;

    // If confirmation is enabled (and not bypassed), prompt folder
    if (appState.confirmPathWhenSaving && !bypassFolderConfirmation) {
      final confirmed = await pickFolder(context, initialDirectory: targetFolder);
      if (confirmed == null || confirmed.isEmpty) {
        if (context.mounted) {
          showNotification(
            context,
            'Save canceled.',
            icon: Icons.cancel_outlined,
            color: Colors.white60,
          );
        }
        return null;
      }
      targetFolder = confirmed;
    }

    try {
      final dir = Directory(targetFolder);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      final fullPath = '$targetFolder${Platform.pathSeparator}$fileName';
      final file = File(fullPath);

      List<int> outputBytes = bytes;
      if (appState.autoGeotagDownloadedBkc &&
          fileName.toLowerCase().endsWith('.total.bkc') &&
          appState.effectiveGpsLatitude != null &&
          appState.effectiveGpsLongitude != null) {
        final u8 = Uint8List.fromList(outputBytes);
        if (!GpsGeotagService.hasValidGps(u8)) {
          outputBytes = GpsGeotagService.patchBkcGps(
            u8,
            latitude: appState.effectiveGpsLatitude!,
            longitude: appState.effectiveGpsLongitude!,
            altitude: appState.effectiveGpsAltitude ?? 0.0,
          );
        }
      }

      await file.writeAsBytes(outputBytes, flush: true);

      if (context.mounted) {
        showSaveSuccessNotification(context, fullPath, targetFolder);
      }
      return file;
    } catch (e) {
      if (context.mounted) {
        showNotification(
          context,
          'Failed to save file: $e',
          isError: true,
        );
      }
      return null;
    }
  }

  /// Displays a prominent 5-second notification with a clickable "Open Folder" button and manual close [✕] button.
  static void showSaveSuccessNotification(
    BuildContext context,
    String fullFilePath, [
    String? folderPath,
    String title = 'File Saved Successfully',
  ]) {
    final effectiveFolder = folderPath ?? File(fullFilePath).parent.path;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: HbkgColors.greenLive, width: 1.2),
          borderRadius: BorderRadius.circular(8),
        ),
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: HbkgColors.greenLive, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    fullFilePath,
                    style: const TextStyle(fontSize: 11, color: Colors.white70, fontFamily: 'monospace'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              icon: const Icon(Icons.folder_open, size: 14, color: HbkgColors.greenLive),
              label: const Text('Open Folder', style: TextStyle(color: HbkgColors.greenLive, fontSize: 11.5, fontWeight: FontWeight.bold)),
              onPressed: () => openFolder(effectiveFolder, selectFile: fullFilePath),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 16, color: Colors.white70),
              tooltip: 'Close notification',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Displays a unified 5-second notification with a manual close [✕] button.
  static void showNotification(
    BuildContext context,
    String message, {
    IconData icon = Icons.info_outline,
    Color? color,
    bool isError = false,
    Duration duration = const Duration(seconds: 5),
  }) {
    final effectiveColor = color ?? (isError ? HbkgColors.redOverload : HbkgColors.greenLive);
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: duration,
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: effectiveColor, width: 1.2),
          borderRadius: BorderRadius.circular(8),
        ),
        content: Row(
          children: [
            Icon(isError ? Icons.error_outline : icon, color: effectiveColor, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 16, color: Colors.white70),
              tooltip: 'Close notification',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Opens the folder in the native file explorer (Windows Explorer, Finder, etc.)
  static Future<void> openFolder(String folderPath, {String? selectFile}) async {
    try {
      if (Platform.isWindows) {
        if (selectFile != null && await File(selectFile).exists()) {
          await Process.run('explorer.exe', ['/select,', selectFile]);
          return;
        }
        await Process.run('explorer.exe', [folderPath]);
      } else {
        final uri = Uri.directory(folderPath);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri);
        }
      }
    } catch (_) {}
  }
}
