import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_state.dart';
import '../../theme/hbkg_style.dart';
import '../../core/utils/storage_service.dart';

/// Checks and displays a one-time first-run advisory regarding SLM display audio streaming.
Future<void> checkAndShowAudioAdvisory(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  final alreadyShown = prefs.getBool('has_shown_audio_recording_advisory') ?? false;
  if (alreadyShown || !context.mounted) return;

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.info_outline, color: HbkgColors.blueSecondary),
          SizedBox(width: 8),
          Text('Audio Recording Notice', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
      content: const SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'The HBK Sound Level Meter Web-XI screen interface captures the physical LCD display buffer. Live microphone acoustic audio is not transmitted over this display connection.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            SizedBox(height: 12),
            Text(
              '\u2022 Select "No Audio / Mute" for clean, pure screen captures without a dummy audio track.\n'
              '\u2022 When AAC, Opus, or FLAC is enabled, a synchronized placeholder audio stream is multiplexed into the video file.\n'
              '\u2022 Please test your recording configuration to ensure compatibility with your preferred media player.',
              style: TextStyle(fontSize: 12, height: 1.4, color: HbkgColors.textSecondary),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () async {
            await prefs.setBool('has_shown_audio_recording_advisory', true);
            if (ctx.mounted) Navigator.of(ctx).pop();
          },
          child: const Text('Understood / Don\'t Show Again'),
        ),
      ],
    ),
  );
}

/// Unified dialog for configuring Media & Video Recording settings.
/// Shared identically across SLM Screen Options and Settings Tab.
Future<void> showMediaRecordingSettingsDialog(BuildContext context) async {
  final appState = context.read<AppState>();

  String container = appState.defaultVideoContainer;
  String preset = appState.defaultVideoPreset;
  String profile = appState.defaultVideoProfile;
  String fps = appState.defaultVideoFps;
  String rateControl = appState.defaultVideoRateControl;
  double crf = appState.defaultCrfQuality;
  double cq = appState.defaultCqQuality;
  bool keepAwake = appState.keepAwakeDuringRecording;

  // Audio settings (Disabled by default: -an)
  bool enableAudio = appState.defaultEnableAudio;
  String audioCodec = appState.defaultAudioCodec;
  if (!['AAC', 'Opus', 'FLAC'].contains(audioCodec)) {
    audioCodec = 'AAC';
  }

  double aacBitrate = appState.defaultAacBitrate;
  String aacProfile = appState.defaultAacProfile;
  String aacMode = appState.defaultAacMode;

  double opusBitrate = appState.defaultOpusBitrate;
  String opusApp = appState.defaultOpusApplication;
  String opusFrameSize = appState.defaultOpusFrameSize;
  String opusRateControl = appState.defaultOpusRateControl;
  double opusComplexity = appState.defaultOpusComplexity;

  double flacEffort = appState.defaultAudioCompressionEffort;
  String flacBitDepth = appState.defaultAudioBitDepth;
  String flacSampleRate = appState.defaultAudioSampleRate;

  const x264PresetNames = [
    'ultrafast',
    'superfast',
    'veryfast',
    'faster',
    'fast',
    'medium',
    'slow',
    'slower',
    'veryslow',
    'placebo',
  ];

  const x264PresetDisplayNames = [
    'Ultrafast',
    'Superfast',
    'Veryfast',
    'Faster',
    'Fast',
    'Medium',
    'Slow',
    'Slower',
    'Veryslow',
    'Placebo',
  ];

  const x264PresetDescriptions = [
    'Ultrafast (0/9): Instant encoding, lowest CPU usage, largest file size.',
    'Superfast (1/9): Very fast encoding, minimal CPU processing, high bitrate.',
    'Veryfast (2/9): Fast encoding speed with slightly improved compression.',
    'Faster (3/9): Low CPU overhead, modest compression efficiency.',
    'Fast (4/9): Good speed with moderate file compression.',
    'Medium (5/9): Standard x264 balanced default.',
    'Slow (6/9) [Default]: High compression efficiency, small file size. Optimal for screen captures.',
    'Slower (7/9): Higher compression, noticeably longer encoding time.',
    'Veryslow (8/9): Maximum practical compression with small files, heavy CPU utilization.',
    'Placebo (9/9): Diminishing returns; exhaustive search with extreme CPU time.',
  ];

  int presetIndex = 6;
  final cleanPreset = preset.toLowerCase().replaceAll(' ', '').replaceAll('-', '');
  for (int i = 0; i < x264PresetNames.length; i++) {
    if (x264PresetNames[i] == cleanPreset) {
      presetIndex = i;
      break;
    }
  }

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.video_settings, color: HbkgColors.blueSecondary),
                SizedBox(width: 8),
                Text('Media & Video Recording Settings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Configure video container, frame rate, rate control quality, and audio multiplexing settings.',
                      style: TextStyle(fontSize: 12, color: HbkgColors.textSecondary),
                    ),
                    const Divider(height: 20),

                    // SECTION 1: VIDEO SETTINGS
                    const Text('Video Format & Compression Effort (x264):',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: HbkgColors.blueSecondary)),
                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: container,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Container Format', isDense: true, border: OutlineInputBorder()),
                            items: const [
                              DropdownMenuItem(value: 'MP4', child: Text('MP4 (H.264 / AAC - Default)')),
                              DropdownMenuItem(value: 'MKV', child: Text('MKV (Matroska Universal)')),
                              DropdownMenuItem(value: 'MOV', child: Text('MOV (Apple QuickTime)')),
                            ],
                            onChanged: (v) {
                              if (v != null) setDialogState(() => container = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: profile,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Tuning Profile', isDense: true, border: OutlineInputBorder()),
                            items: const [
                              DropdownMenuItem(value: 'Still Image (Optimized)', child: Text('Still Image (Optimized - Default)')),
                              DropdownMenuItem(value: 'Standard Video', child: Text('Standard Video (Smooth Motion)')),
                              DropdownMenuItem(value: 'High Quality / Lossless', child: Text('High Quality / Lossless')),
                            ],
                            onChanged: (v) {
                              if (v != null) setDialogState(() => profile = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // x264 Encoding Effort Slider (0: Ultrafast to 9: Placebo in exact order)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Fastest (0: Ultrafast)',
                          style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'x264 Effort: ${x264PresetDisplayNames[presetIndex]} ($presetIndex/9)${presetIndex == 6 ? " [Default]" : (presetIndex == 5 ? " [x264 Default]" : "")}',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: HbkgColors.blueSecondary),
                        ),
                        const Text(
                          'Max Compression (9: Placebo)',
                          style: TextStyle(fontSize: 10, color: HbkgColors.greenLive, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Slider(
                      value: presetIndex.toDouble(),
                      min: 0.0,
                      max: 9.0,
                      divisions: 9,
                      label: '${x264PresetDisplayNames[presetIndex]} ($presetIndex/9)',
                      onChanged: (val) {
                        setDialogState(() {
                          presetIndex = val.round();
                          preset = x264PresetDisplayNames[presetIndex];
                        });
                      },
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.black26 : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: presetIndex >= 6
                              ? Colors.green.withValues(alpha: 0.3)
                              : (presetIndex <= 2 ? Colors.amber.withValues(alpha: 0.3) : Colors.blue.withValues(alpha: 0.3)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            presetIndex >= 6 ? Icons.compress : (presetIndex <= 2 ? Icons.bolt : Icons.tune),
                            size: 16,
                            color: presetIndex >= 6
                                ? HbkgColors.greenLive
                                : (presetIndex <= 2 ? HbkgColors.amberWarning : HbkgColors.blueSecondary),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              x264PresetDescriptions[presetIndex],
                              style: const TextStyle(fontSize: 11, color: HbkgColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      initialValue: fps,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Frame Rate (FPS)',
                        isDense: true,
                        border: OutlineInputBorder(),
                        helperText: 'SLM Hardware Refresh is 4 Hz (250 ms cycle). 4 FPS provides 1:1 real-time playback.',
                      ),
                      items: const [
                        DropdownMenuItem(value: '4 FPS (1x Native Default)', child: Text('4 FPS (1x Native Default - 4 Hz SLM Display Cycle)')),
                        DropdownMenuItem(value: '8 FPS (2x Speed)', child: Text('8 FPS (2x Speed Up)')),
                        DropdownMenuItem(value: '2 FPS (0.5x Speed)', child: Text('2 FPS (0.5x Half Speed)')),
                        DropdownMenuItem(value: '1 FPS (0.25x Speed)', child: Text('1 FPS (0.25x Quarter Speed)')),
                        DropdownMenuItem(value: '0.4 FPS (0.1x Speed)', child: Text('0.4 FPS (0.1x Slow Motion / Timelapse)')),
                        DropdownMenuItem(value: '60 FPS', child: Text('60 FPS (Ultra Smooth)')),
                        DropdownMenuItem(value: '30 FPS', child: Text('30 FPS (Standard Video)')),
                        DropdownMenuItem(value: '24 FPS', child: Text('24 FPS (Cinematic)')),
                        DropdownMenuItem(value: '15 FPS', child: Text('15 FPS (Compact Video)')),
                        DropdownMenuItem(value: '10 FPS', child: Text('10 FPS')),
                      ],
                      onChanged: (v) {
                        if (v != null) setDialogState(() => fps = v);
                      },
                    ),
                    const SizedBox(height: 14),

                    // Rate Control Mode
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Rate Control Mode ($rateControl):',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        SegmentedButton<String>(
                          style: const ButtonStyle(visualDensity: VisualDensity.compact),
                          segments: const [
                            ButtonSegment(value: 'CRF', label: Text('CRF (Rate Factor)')),
                            ButtonSegment(value: 'CQ', label: Text('CP / CQ (Quantizer)')),
                          ],
                          selected: {rateControl},
                          onSelectionChanged: (set) {
                            if (set.isNotEmpty) setDialogState(() => rateControl = set.first);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    if (rateControl == 'CRF') ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('High Quality (8)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                          Text('CRF: ${crf.toInt()}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          const Text('Low Quality (30)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                        ],
                      ),
                      Slider(
                        value: crf.clamp(8.0, 30.0),
                        min: 8.0,
                        max: 30.0,
                        divisions: 22,
                        label: 'CRF ${crf.toInt()}',
                        onChanged: (val) => setDialogState(() => crf = val),
                      ),
                    ] else ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('High Quality (4)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                          Text('CP / CQ: ${cq.toInt()}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          const Text('Low Quality (40)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                        ],
                      ),
                      Slider(
                        value: cq.clamp(4.0, 40.0),
                        min: 4.0,
                        max: 40.0,
                        divisions: 36,
                        label: 'CP ${cq.toInt()}',
                        onChanged: (val) => setDialogState(() => cq = val),
                      ),
                    ],

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Keep Screen Awake During Video Recording', style: TextStyle(fontSize: 12.5)),
                      subtitle: const Text(
                        'Prevents SLM auto-off sleep timer from interrupting screen stream while recording.',
                        style: TextStyle(fontSize: 11, color: HbkgColors.textSecondary),
                      ),
                      value: keepAwake,
                      onChanged: (val) => setDialogState(() => keepAwake = val),
                    ),

                    const Divider(height: 24),

                    // SECTION 2: AUDIO SETTINGS
                    // Default: Disabled (No audio track in container: -an)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Enable Audio Track in Video Recording',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      subtitle: const Text(
                        'Default: Disabled. Video will contain no audio stream (-an) for pure screen capture.',
                        style: TextStyle(fontSize: 11, color: HbkgColors.textSecondary),
                      ),
                      value: enableAudio,
                      onChanged: (val) => setDialogState(() => enableAudio = val),
                    ),
                    const SizedBox(height: 8),

                    if (!enableAudio) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.black26 : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.volume_off_outlined, size: 16, color: HbkgColors.greenLive),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Audio Track Disabled (-an): No audio stream is multiplexed into the container. The video will be completely silent without empty audio tracks.',
                                style: TextStyle(fontSize: 11, color: HbkgColors.greenLive),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      DropdownButtonFormField<String>(
                        initialValue: audioCodec,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Audio Codec Format',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'AAC',
                            child: Text('1. AAC (Lossy - Universal Compatibility / Default)'),
                          ),
                          DropdownMenuItem(
                            value: 'Opus',
                            child: Text('2. Opus (Lossy - Interactive / Low Latency)'),
                          ),
                          DropdownMenuItem(
                            value: 'FLAC',
                            child: Text('3. FLAC (Lossless - Studio Hi-Res Audio)'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setDialogState(() => audioCodec = v);
                        },
                      ),
                      const SizedBox(height: 10),

                      if (audioCodec == 'AAC') ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Low Q (64k)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                            Text('AAC Bitrate: ${aacBitrate.toInt()} kbps', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            const Text('High Q (320k)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                          ],
                        ),
                        Slider(
                          value: aacBitrate,
                          min: 64.0,
                          max: 320.0,
                          divisions: 16,
                          label: '${aacBitrate.toInt()} kbps',
                          onChanged: (val) => setDialogState(() => aacBitrate = val),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: aacProfile,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'AAC Profile', isDense: true, border: OutlineInputBorder()),
                                items: const [
                                  DropdownMenuItem(value: 'AAC-LC (Standard)', child: Text('AAC-LC (Standard - Universal)')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setDialogState(() => aacProfile = v);
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: aacMode,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Bitrate Mode', isDense: true, border: OutlineInputBorder()),
                                items: const [
                                  DropdownMenuItem(value: 'CBR (Constant)', child: Text('Constant (CBR - Recommended)')),
                                  DropdownMenuItem(value: 'VBR (Variable)', child: Text('Variable (VBR)')),
                                  DropdownMenuItem(value: 'ABR (Average)', child: Text('Average (ABR)')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setDialogState(() => aacMode = v);
                                },
                              ),
                            ),
                          ],
                        ),
                      ] else if (audioCodec == 'Opus') ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Speech (32k)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                            Text('Opus Bitrate: ${opusBitrate.toInt()} kbps', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            const Text('Studio (256k)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                          ],
                        ),
                        Slider(
                          value: opusBitrate,
                          min: 32.0,
                          max: 256.0,
                          divisions: 14,
                          label: '${opusBitrate.toInt()} kbps',
                          onChanged: (val) => setDialogState(() => opusBitrate = val),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: opusApp,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Application Mode', isDense: true, border: OutlineInputBorder()),
                                items: const [
                                  DropdownMenuItem(value: 'Audio / Music (Full Band)', child: Text('Full Band Audio (Acoustics)')),
                                  DropdownMenuItem(value: 'VoIP / Speech', child: Text('Speech / Telemetry')),
                                  DropdownMenuItem(value: 'Low Delay', child: Text('Low Delay (Interactive)')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setDialogState(() => opusApp = v);
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: opusRateControl,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Rate Control', isDense: true, border: OutlineInputBorder()),
                                items: const [
                                  DropdownMenuItem(value: 'VBR (Variable)', child: Text('Variable (VBR - Recommended)')),
                                  DropdownMenuItem(value: 'Constrained VBR', child: Text('Constrained VBR (CVBR)')),
                                  DropdownMenuItem(value: 'CBR (Constant)', child: Text('Constant (CBR)')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setDialogState(() => opusRateControl = v);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: opusFrameSize,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Frame Duration', isDense: true, border: OutlineInputBorder()),
                                items: const [
                                  DropdownMenuItem(value: '20 ms', child: Text('20 ms (Default)')),
                                  DropdownMenuItem(value: '10 ms', child: Text('10 ms (Low Latency)')),
                                  DropdownMenuItem(value: '40 ms', child: Text('40 ms')),
                                  DropdownMenuItem(value: '60 ms', child: Text('60 ms')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setDialogState(() => opusFrameSize = v);
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<double>(
                                initialValue: opusComplexity,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Complexity Effort', isDense: true, border: OutlineInputBorder()),
                                items: const [
                                  DropdownMenuItem(value: 10.0, child: Text('10 (Max Quality / Default)')),
                                  DropdownMenuItem(value: 8.0, child: Text('8 (High Quality)')),
                                  DropdownMenuItem(value: 6.0, child: Text('6 (Balanced)')),
                                  DropdownMenuItem(value: 4.0, child: Text('4 (Fast)')),
                                  DropdownMenuItem(value: 0.0, child: Text('0 (Fastest / Low CPU)')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setDialogState(() => opusComplexity = v);
                                },
                              ),
                            ),
                          ],
                        ),
                      ] else if (audioCodec == 'FLAC') ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Fastest (0)', style: TextStyle(fontSize: 10, color: HbkgColors.amberWarning)),
                            Text('FLAC Effort: ${flacEffort.toInt()}/8${flacEffort.toInt() == 5 ? " [Default Middle]" : ""}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            const Text('Max Compression (8)', style: TextStyle(fontSize: 10, color: HbkgColors.greenLive)),
                          ],
                        ),
                        Slider(
                          value: flacEffort,
                          min: 0.0,
                          max: 8.0,
                          divisions: 8,
                          label: 'Effort ${flacEffort.toInt()}${flacEffort.toInt() == 5 ? " (Default Middle)" : ""}',
                          onChanged: (val) => setDialogState(() => flacEffort = val),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: flacBitDepth,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Bit Depth', isDense: true, border: OutlineInputBorder()),
                                items: const [
                                  DropdownMenuItem(value: '24-bit', child: Text('24-bit (Hi-Res Acoustic)')),
                                  DropdownMenuItem(value: '16-bit', child: Text('16-bit (Standard Audio)')),
                                  DropdownMenuItem(value: '32-bit Float', child: Text('32-bit Float')),
                                  DropdownMenuItem(value: 'Input / Native', child: Text('Input / Native')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setDialogState(() => flacBitDepth = v);
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: flacSampleRate,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Sampling Rate', isDense: true, border: OutlineInputBorder()),
                                items: const [
                                  DropdownMenuItem(value: '48 kHz', child: Text('48 kHz (Default / Broadcast)')),
                                  DropdownMenuItem(value: '44.1 kHz', child: Text('44.1 kHz')),
                                  DropdownMenuItem(value: '96 kHz', child: Text('96 kHz (Hi-Res)')),
                                  DropdownMenuItem(value: '24 kHz', child: Text('24 kHz')),
                                  DropdownMenuItem(value: '16 kHz', child: Text('16 kHz')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setDialogState(() => flacSampleRate = v);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],

                    const SizedBox(height: 12),

                    // Advisory Box
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.amber.withValues(alpha: 0.08) : Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, size: 16, color: Colors.amber),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Hardware Note: The SLM Web-XI HTTP screen buffer provides visual LCD telemetry. Microphone audio is not transmitted over this connection. If an audio codec is enabled, a silent placeholder stream is multiplexed.',
                              style: TextStyle(fontSize: 11, height: 1.35, color: HbkgColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Divider(height: 24),

                    // SECTION 3: SAVE FOLDER
                    const Text('Default Save Folder:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.black26 : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.folder_outlined, size: 18, color: HbkgColors.blueSecondary),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              appState.defaultWorkingFolder.isEmpty
                                  ? 'Documents\\HBKG\\Recordings'
                                  : '${appState.defaultWorkingFolder}\\Recordings',
                              style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            ),
                            icon: const Icon(Icons.folder_open, size: 14),
                            label: const Text('Browse', style: TextStyle(fontSize: 11)),
                            onPressed: () async {
                              final picked = await StorageService.pickFolder(context, initialDirectory: appState.defaultWorkingFolder);
                              if (picked != null && picked.isNotEmpty) {
                                await appState.setDefaultWorkingFolder(picked);
                                setDialogState(() {});
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  await appState.setDefaultVideoSettings(
                    container: container,
                    preset: preset,
                    profile: profile,
                    fps: fps,
                    rateControl: rateControl,
                    crf: crf,
                    cq: cq,
                  );
                  await appState.setDefaultAudioSettings(
                    enableAudio: enableAudio,
                    codec: audioCodec,
                    aacBitrate: aacBitrate,
                    aacProfile: aacProfile,
                    aacMode: aacMode,
                    opusBitrate: opusBitrate,
                    opusApplication: opusApp,
                    opusFrameSize: opusFrameSize,
                    opusRateControl: opusRateControl,
                    opusComplexity: opusComplexity,
                    compressionEffort: flacEffort,
                    flacCompression: flacEffort,
                    bitDepth: flacBitDepth,
                    sampleRate: flacSampleRate,
                  );
                  await appState.setKeepAwakeDuringRecording(keepAwake);

                  if (dialogCtx.mounted) {
                    Navigator.of(dialogCtx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Video & audio recording settings applied.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
                child: const Text('Save & Apply'),
              ),
            ],
          );
        },
      );
    },
  );
}
