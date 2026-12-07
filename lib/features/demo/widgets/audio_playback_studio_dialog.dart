import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/demo_audio_service.dart';
import '../../../core/simulation/demo_engine.dart';
import '../../../theme/hbkg_style.dart';

/// Interactive Dedicated Audio Playback & Synthesis Studio Window for Demo Mode.
/// Provides full playlist management with drag-and-drop move handlers, file import,
/// device speaker routing toggle, SPL volume calibration, and synthetic noise generators.
void showAudioPlaybackStudioDialog(BuildContext context, AppState appState) {
  final isMobile = MediaQuery.of(context).size.width < AppConstants.mobileBreakpoint;

  if (isMobile) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.92,
        child: _AudioPlaybackStudioView(appState: appState, isDialog: false),
      ),
    );
  } else {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880, maxHeight: 720),
          child: _AudioPlaybackStudioView(appState: appState, isDialog: true),
        ),
      ),
    );
  }
}

class _AudioPlaybackStudioView extends StatefulWidget {
  final AppState appState;
  final bool isDialog;

  const _AudioPlaybackStudioView({
    required this.appState,
    required this.isDialog,
  });

  @override
  State<_AudioPlaybackStudioView> createState() => _AudioPlaybackStudioViewState();
}

class _AudioPlaybackStudioViewState extends State<_AudioPlaybackStudioView> {
  int _activeTab = 0; // 0: Audio Playlist & Files, 1: Synthetic Noise Presets

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final audio = widget.appState.demoAudioService;

    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
          appBar: _buildAppBar(context, isDark, audio),
          body: Column(
            children: [
              // Top Section: Real-time Transport, Progress Scrubber & Hardware Controls
              _buildTransportCard(context, isDark, audio),

              // Mode Tabs: Audio Playlist vs. Synthetic Noise Generators
              _buildTabSelector(context, isDark),

              // Content Area: Reorderable Playlist or Noise Presets
              Expanded(
                child: _activeTab == 0
                    ? _buildPlaylistView(context, isDark, audio)
                    : _buildSyntheticNoiseView(context, isDark),
              ),
            ],
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, bool isDark, DemoAudioService audio) {
    return AppBar(
      elevation: 0,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.queue_music, color: Color(0xFF8B5CF6), size: 20),
          ),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Demo Audio Playback & Synthesis Studio',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              Text(
                'Opus • MP3 • AAC • WAV • FLAC Audio Engine & Sound Level Simulator',
                style: TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
      actions: [
        // Speaker Playback Status Chip
        Tooltip(
          message: audio.speakerOutputEnabled
              ? 'Device speaker output enabled (playing sound through PC/phone)'
              : 'Device speaker output muted (meters update silently)',
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
            child: FilterChip(
              avatar: Icon(
                audio.speakerOutputEnabled ? Icons.volume_up : Icons.volume_off,
                size: 16,
                color: audio.speakerOutputEnabled ? HbkgColors.greenLive : Colors.grey,
              ),
              label: Text(
                audio.speakerOutputEnabled ? 'Speaker: ON' : 'Speaker: OFF',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: audio.speakerOutputEnabled ? HbkgColors.greenLive : Colors.grey,
                ),
              ),
              selected: audio.speakerOutputEnabled,
              onSelected: (val) {
                widget.appState.setDemoAudioSpeakerOutput(val);
              },
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildTransportCard(BuildContext context, bool isDark, DemoAudioService audio) {
    final track = audio.currentTrack;
    final totalMs = audio.totalDuration.inMilliseconds;
    final currentMs = audio.currentPosition.inMilliseconds;
    final progress = totalMs > 0 ? (currentMs / totalMs).clamp(0.0, 1.0) : 0.0;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: audio.isPlaying
              ? const Color(0xFF8B5CF6).withValues(alpha: 0.6)
              : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
          width: audio.isPlaying ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Current Track Banner
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  track != null ? '#${audio.currentIndex + 1} of ${audio.playlist.length}' : 'STANDBY',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF8B5CF6),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (track != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: HbkgColors.blueSecondary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    track.formatBadge,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: HbkgColors.blueSecondary,
                    ),
                  ),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  track?.title ?? 'No audio track playing — Select a track below',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${audio.positionString} / ${audio.durationString}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Scrubber Progress Bar
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              activeTrackColor: const Color(0xFF8B5CF6),
              inactiveTrackColor: isDark ? Colors.white12 : Colors.grey.shade300,
              thumbColor: const Color(0xFF8B5CF6),
            ),
            child: Slider(
              value: progress,
              onChanged: totalMs > 0
                  ? (val) {
                      final seekMs = (val * totalMs).round();
                      audio.seek(Duration(milliseconds: seekMs));
                    }
                  : null,
            ),
          ),

          // Transport Controls & Volume Strip
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              // Playback Transport Buttons
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.skip_previous),
                    tooltip: 'Previous Track',
                    onPressed: audio.playlist.isNotEmpty ? () => audio.previousTrack() : null,
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF8B5CF6),
                      foregroundColor: Colors.white,
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(12),
                    ),
                    onPressed: () {
                      if (widget.appState.demoProfile != DemoProfile.audioPlayback) {
                        widget.appState.setDemoProfile(DemoProfile.audioPlayback);
                      }
                      audio.togglePlayPause();
                    },
                    child: Icon(
                      audio.isPlaying ? Icons.pause : Icons.play_arrow,
                      size: 24,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.stop),
                    tooltip: 'Stop Playback',
                    onPressed: audio.isPlaying || audio.isPaused ? () => audio.stop() : null,
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next),
                    tooltip: 'Next Track',
                    onPressed: audio.playlist.isNotEmpty ? () => audio.nextTrack() : null,
                  ),
                  const SizedBox(width: 6),

                  // Loop Mode Button (Cycle: Playlist -> Track -> None)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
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
                      size: 16,
                      color: audio.loopMode != DemoLoopMode.none ? const Color(0xFF8B5CF6) : Colors.grey,
                    ),
                    label: Text(
                      audio.loopMode == DemoLoopMode.track
                          ? 'Loop Track'
                          : (audio.loopMode == DemoLoopMode.playlist ? 'Loop Playlist' : 'No Loop'),
                      style: TextStyle(
                        fontSize: 11,
                        color: audio.loopMode != DemoLoopMode.none ? const Color(0xFF8B5CF6) : Colors.grey,
                      ),
                    ),
                    onPressed: () {
                      audio.cycleLoopMode();
                      widget.appState.setDemoAudioLoopMode(audio.loopMode);
                    },
                  ),
                ],
              ),

              // Volume & SPL Calibration Level Controls
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.volume_down, size: 18),
                    tooltip: 'Volume Down',
                    onPressed: () => audio.volumeDown(),
                  ),
                  SizedBox(
                    width: 90,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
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
                    icon: const Icon(Icons.volume_up, size: 18),
                    tooltip: 'Volume Up',
                    onPressed: () => audio.volumeUp(),
                  ),
                  Text(
                    '${(audio.volume * 100).toInt()}%',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                  ),
                  const SizedBox(width: 10),

                  // SPL dB Calibration Gain Stepper
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Gain: ', style: TextStyle(fontSize: 10.5, color: Colors.grey)),
                        InkWell(
                          onTap: () => audio.dbGainDown(),
                          child: const Icon(Icons.remove, size: 14),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Text(
                            '${audio.dbGain >= 0 ? "+" : ""}${audio.dbGain.toStringAsFixed(0)} dB',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        InkWell(
                          onTap: () => audio.dbGainUp(),
                          child: const Icon(Icons.add, size: 14),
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
  }

  Widget _buildTabSelector(BuildContext context, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _activeTab = 0),
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _activeTab == 0
                      ? const Color(0xFF8B5CF6)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.queue_music,
                        size: 16,
                        color: _activeTab == 0 ? Colors.white : Colors.grey,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Actual Audio Files & Playlist',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _activeTab == 0 ? Colors.white : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _activeTab = 1),
              borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _activeTab == 1
                      ? const Color(0xFF0284C7)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.waves,
                        size: 16,
                        color: _activeTab == 1 ? Colors.white : Colors.grey,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Synthetic Acoustic Noise Presets',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _activeTab == 1 ? Colors.white : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 0: Playlist & File Management
  // ---------------------------------------------------------------------------
  Widget _buildPlaylistView(BuildContext context, bool isDark, DemoAudioService audio) {
    return Column(
      children: [
        // Playlist Toolbar: Folder Info, Add Files, Scan, Shuffle
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.folder_open, size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        audio.currentFolderPath ?? 'Default App Audio Folder',
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Reorder / Shuffle
              IconButton(
                icon: const Icon(Icons.shuffle, size: 18),
                tooltip: 'Shuffle Playlist',
                onPressed: () => audio.shufflePlaylist(),
              ),
              IconButton(
                icon: const Icon(Icons.sort_by_alpha, size: 18),
                tooltip: 'Sort by Name (A-Z)',
                onPressed: () => audio.sortAlphabetical(),
              ),

              // Auto-rescan folder
              IconButton(
                icon: const Icon(Icons.refresh, size: 18),
                tooltip: 'Rescan Folder (Auto-detect new files)',
                onPressed: () async {
                  await audio.scanFolder();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Scanned audio folder: ${audio.playlist.length} files found.')),
                    );
                  }
                },
              ),

              // Change Folder
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                icon: const Icon(Icons.folder_shared, size: 14),
                label: const Text('Change Folder', style: TextStyle(fontSize: 11)),
                onPressed: () async {
                  final selectedDir = await FilePicker.getDirectoryPath();
                  if (selectedDir != null) {
                    await widget.appState.setDemoPlaylistDirectory(selectedDir);
                  }
                },
              ),
              const SizedBox(width: 6),

              // Add External Audio Files
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF8B5CF6),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Add Files', style: TextStyle(fontSize: 11)),
                onPressed: () async {
                  final pickedFiles = await FilePicker.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['opus', 'mp3', 'aac', 'm4a', 'wav', 'flac'],
                  );
                  if (pickedFiles.isNotEmpty) {
                    final validPaths = pickedFiles.map((f) => f.path).whereType<String>().toList();
                    await audio.addCustomFiles(validPaths);
                  }
                },
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        // Reorderable Playlist View
        Expanded(
          child: audio.playlist.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.audio_file_outlined, size: 48, color: Colors.grey),
                      const SizedBox(height: 12),
                      const Text(
                        'No audio files in playlist',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Supported formats: Opus, MP3, AAC, WAV, and FLAC.\nPlace audio files in E:\\AI\\Antigravity\\HBKG\\audio or tap Add Files above.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, color: Colors.grey),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Scan Default Audio Directory'),
                        onPressed: () => audio.scanFolder(),
                      ),
                    ],
                  ),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  itemCount: audio.playlist.length,
                  onReorder: (oldIndex, newIndex) => audio.reorderTrack(oldIndex, newIndex),
                  itemBuilder: (context, index) {
                    final item = audio.playlist[index];
                    final isCurrent = index == audio.currentIndex;
                    final isPlayingThis = isCurrent && audio.isPlaying;

                    return Container(
                      key: ValueKey(item.id),
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? const Color(0xFF8B5CF6).withValues(alpha: isDark ? 0.2 : 0.1)
                            : (isDark ? const Color(0xFF1E293B) : Colors.white),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isCurrent
                              ? const Color(0xFF8B5CF6)
                              : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                          width: isCurrent ? 1.4 : 0.8,
                        ),
                      ),
                      child: ListTile(
                        dense: true,
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Reorder Move Handle
                            ReorderableDragStartListener(
                              index: index,
                              child: const MouseRegion(
                                cursor: SystemMouseCursors.grab,
                                child: Icon(Icons.drag_handle, color: Colors.grey, size: 20),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Play state button
                            IconButton(
                              icon: Icon(
                                isPlayingThis ? Icons.pause_circle_filled : (isCurrent ? Icons.play_circle_fill : Icons.play_circle_outline),
                                color: isCurrent ? const Color(0xFF8B5CF6) : Colors.grey,
                                size: 24,
                              ),
                              onPressed: () {
                                if (isCurrent) {
                                  audio.togglePlayPause();
                                } else {
                                  audio.playTrackAtIndex(index);
                                }
                              },
                            ),
                          ],
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                            color: isCurrent ? const Color(0xFF8B5CF6) : null,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.blueGrey.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                item.formatBadge,
                                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Category: ${item.acousticCategory}',
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              item.formattedSize,
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Quick Manual Move Up/Down
                            IconButton(
                              icon: const Icon(Icons.arrow_upward, size: 15),
                              tooltip: 'Move Up',
                              onPressed: index > 0 ? () => audio.moveTrackUp(index) : null,
                            ),
                            IconButton(
                              icon: const Icon(Icons.arrow_downward, size: 15),
                              tooltip: 'Move Down',
                              onPressed: index < audio.playlist.length - 1 ? () => audio.moveTrackDown(index) : null,
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 16, color: Colors.grey),
                              tooltip: 'Remove from playlist',
                              onPressed: () => audio.removeTrack(index),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 1: Synthetic Noise Presets
  // ---------------------------------------------------------------------------
  Widget _buildSyntheticNoiseView(BuildContext context, bool isDark) {
    final appState = widget.appState;
    final engine = appState.demoEngine;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Calibrated Laboratory Acoustic Test Signals & Noise Generators:',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Synthesize standard reference acoustic noises to benchmark meters, 1/3-octave spectrum, and tonal analysis.',
            style: TextStyle(fontSize: 11.5, color: Colors.grey),
          ),
          const SizedBox(height: 14),

          Expanded(
            child: GridView.count(
              crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                _buildNoiseCard(
                  title: 'Pink Noise (1/f)',
                  subtitle: '-3 dB / octave flat energy across all 1/3-octave bands (IEC 61672 reference)',
                  profile: DemoProfile.pinkNoise,
                  color: const Color(0xFFEC4899),
                  icon: Icons.waves,
                  engine: engine,
                  appState: appState,
                  isDark: isDark,
                ),
                _buildNoiseCard(
                  title: 'Brownian Noise (1/f²)',
                  subtitle: '-6 dB / octave heavy low-frequency warm acoustic rumble',
                  profile: DemoProfile.brownNoise,
                  color: const Color(0xFFA16207),
                  icon: Icons.grain,
                  engine: engine,
                  appState: appState,
                  isDark: isDark,
                ),
                _buildNoiseCard(
                  title: 'Grey Noise (A-Weighted)',
                  subtitle: 'Psychoacoustic equal-loudness contour inversion noise',
                  profile: DemoProfile.greyNoise,
                  color: const Color(0xFF94A3B8),
                  icon: Icons.equalizer,
                  engine: engine,
                  appState: appState,
                  isDark: isDark,
                ),
                _buildNoiseCard(
                  title: 'Blue Noise (+3dB/oct)',
                  subtitle: '+3 dB / octave high-frequency emphasis for ultrasonic testing',
                  profile: DemoProfile.blueNoise,
                  color: const Color(0xFF38BDF8),
                  icon: Icons.scatter_plot,
                  engine: engine,
                  appState: appState,
                  isDark: isDark,
                ),
                _buildNoiseCard(
                  title: 'White Noise (Flat)',
                  subtitle: 'Constant spectral power density across linear frequency',
                  profile: DemoProfile.whiteNoise,
                  color: const Color(0xFFE2E8F0),
                  icon: Icons.graphic_eq,
                  engine: engine,
                  appState: appState,
                  isDark: isDark,
                ),
                _buildNoiseCard(
                  title: 'Event-based / Transient',
                  subtitle: 'Realistic environmental sound with intermittent surge events',
                  profile: DemoProfile.eventBased,
                  color: const Color(0xFFE11D48),
                  icon: Icons.flash_on,
                  engine: engine,
                  appState: appState,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoiseCard({
    required String title,
    required String subtitle,
    required DemoProfile profile,
    required Color color,
    required IconData icon,
    required DemoEngine engine,
    required AppState appState,
    required bool isDark,
  }) {
    final isSelected = engine.profile == profile;

    return InkWell(
      onTap: () {
        appState.setDemoProfile(profile);
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: isDark ? 0.2 : 0.12)
              : (isDark ? const Color(0xFF1E293B) : Colors.white),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : (isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
            width: isSelected ? 1.8 : 0.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? color : null,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_circle, size: 16, color: color),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                subtitle,
                style: const TextStyle(fontSize: 10.5, color: Colors.grey, height: 1.3),
                overflow: TextOverflow.fade,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
