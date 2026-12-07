// ignore_for_file: avoid_print, use_build_context_synchronously
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/app_state.dart';
import 'core/parsers/bkc_parser.dart';
import 'features/about/about_dialog.dart';
import 'features/frequency/widgets/octave_analysis_report.dart';
import 'features/metadata/metadata_dialog.dart';
import 'features/slm_screen/slm_screen_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ScreenshotTourRunner());
}

class ScreenshotTourRunner extends StatefulWidget {
  const ScreenshotTourRunner({super.key});

  @override
  State<ScreenshotTourRunner> createState() => _ScreenshotTourRunnerState();
}

class _ScreenshotTourRunnerState extends State<ScreenshotTourRunner> {
  final GlobalKey _repaintKey = GlobalKey();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final ValueNotifier<int> _navNotifier = ValueNotifier<int>(0);
  final ValueNotifier<OctavePlotMode?> _plotModeNotifier = ValueNotifier<OctavePlotMode?>(null);
  final ValueNotifier<bool> _extendRangeNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startTour();
    });
  }

  Future<void> _capture(String filename) async {
    await Future.delayed(const Duration(milliseconds: 700));
    final boundary = _repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      print('[ERROR] RepaintBoundary is null for $filename');
      return;
    }
    final image = await boundary.toImage(pixelRatio: 1.5);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData != null) {
      final bytes = byteData.buffer.asUint8List();
      final file = File('screenshots/$filename');
      await file.writeAsBytes(bytes);
      print('[CAPTURED] screenshots/$filename (${bytes.length} bytes)');
    }
  }

  Future<void> _startTour() async {
    print('=====================================================');
    print('[TOUR] Starting Complete 20-Screenshot Capture Tour');
    print('=====================================================');

    final dir = Directory('screenshots');
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }

    // 1. Initial wait for Web-XI connection to 192.168.137.214 and initial display frame
    print('[TOUR] Connecting to SLM 192.168.137.214...');
    await Future.delayed(const Duration(seconds: 4));

    BuildContext? navCtx = _navigatorKey.currentContext;
    while (navCtx == null) {
      await Future.delayed(const Duration(milliseconds: 200));
      navCtx = _navigatorKey.currentContext;
    }

    final appState = Provider.of<AppState>(navCtx, listen: false);

    // If active measurement file is available on disk, pre-load it for Saved mode
    final userProfile = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '';
    final bkcFile = File('$userProfile${Platform.pathSeparator}Downloads${Platform.pathSeparator}2026_09_22_00_28_46.total.bkc');
    if (bkcFile.existsSync()) {
      try {
        final bkcBytes = await bkcFile.readAsBytes();
        final meas = BkcParser.parse(bkcBytes, fileName: '2026_09_22_00_28_46.total.bkc');
        appState.setActiveSavedMeasurement(meas);
        print('[TOUR] Pre-loaded 2026_09_22_00_28_46.total.bkc for Saved Mode');
      } catch (e) {
        print('[TOUR] Error preloading BKC: $e');
      }
    }

    // 01: Dashboard (Standard 10-90 dB)
    print('[TOUR] Capturing 01: Dashboard (Live)');
    _navNotifier.value = 0;
    _extendRangeNotifier.value = false;
    await Future.delayed(const Duration(milliseconds: 1500));
    await _capture('01_dashboard_measuring_live.png');

    // 02: Dashboard (Extended Range 0-140 dB)
    print('[TOUR] Capturing 02: Dashboard (Extended Range)');
    _extendRangeNotifier.value = true;
    await Future.delayed(const Duration(milliseconds: 800));
    await _capture('02_dashboard_extended_range.png');
    _extendRangeNotifier.value = false;

    // 03: SLM Screen (Live Remote)
    print('[TOUR] Capturing 03: SLM Screen (Live Remote)');
    _navNotifier.value = 1;
    await Future.delayed(const Duration(milliseconds: 2500));
    await _capture('03_slm_screen_live_remote.png');

    // 04: SLM Screen - Save Image Options Dialog
    print('[TOUR] Capturing 04: Save Image Options Dialog');
    try {
      if (SlmScreenView.openScreenshotOptionsCallback != null) {
        SlmScreenView.openScreenshotOptionsCallback!(_navigatorKey.currentContext!);
        await Future.delayed(const Duration(milliseconds: 1000));
        await _capture('04_slm_screen_save_image_options.png');
        Navigator.of(_navigatorKey.currentContext!).pop();
        await Future.delayed(const Duration(milliseconds: 400));
      }
    } catch (e) {
      print('[ERROR] Dialog 04: $e');
    }

    // 05: SLM Screen - Save Video Options Dialog
    print('[TOUR] Capturing 05: Save Video Options Dialog');
    try {
      if (SlmScreenView.openVideoOptionsCallback != null) {
        SlmScreenView.openVideoOptionsCallback!(_navigatorKey.currentContext!);
        await Future.delayed(const Duration(milliseconds: 1000));
        await _capture('05_slm_screen_save_video_options.png');
        Navigator.of(_navigatorKey.currentContext!).pop();
        await Future.delayed(const Duration(milliseconds: 400));
      }
    } catch (e) {
      print('[ERROR] Dialog 05: $e');
    }

    // 06: Frequency Analysis (Live Mode)
    print('[TOUR] Capturing 06: Frequency Analysis (Live)');
    _navNotifier.value = 2;
    _plotModeNotifier.value = OctavePlotMode.liveSingle;
    _extendRangeNotifier.value = false;
    await Future.delayed(const Duration(milliseconds: 1500));
    await _capture('06_frequency_analysis_live.png');

    // 07: Frequency Analysis (Measuring Mode)
    print('[TOUR] Capturing 07: Frequency Analysis (Measuring)');
    _plotModeNotifier.value = OctavePlotMode.measuringDual;
    await Future.delayed(const Duration(milliseconds: 1200));
    await _capture('07_frequency_analysis_measuring.png');

    // 08: Frequency Analysis (Saved Mode)
    print('[TOUR] Capturing 08: Frequency Analysis (Saved)');
    _plotModeNotifier.value = OctavePlotMode.savedTriple;
    await Future.delayed(const Duration(milliseconds: 1200));
    await _capture('08_frequency_analysis_saved_mode.png');

    // 09: Frequency Analysis (Extended Range -40 to 140 dB)
    print('[TOUR] Capturing 09: Frequency Analysis (Extended Range)');
    _extendRangeNotifier.value = true;
    await Future.delayed(const Duration(milliseconds: 800));
    await _capture('09_frequency_analysis_extended_range.png');
    _extendRangeNotifier.value = false;
    _plotModeNotifier.value = OctavePlotMode.liveSingle;

    // 10: Frequency Analysis - Color Customizer Dialog
    print('[TOUR] Capturing 10: Frequency Color Customizer Dialog');
    try {
      if (OctaveAnalysisReportWidget.openColorDialogCallback != null) {
        OctaveAnalysisReportWidget.openColorDialogCallback!(_navigatorKey.currentContext!);
        await Future.delayed(const Duration(milliseconds: 1000));
        await _capture('10_frequency_analysis_color_customizer.png');
        Navigator.of(_navigatorKey.currentContext!).pop();
        await Future.delayed(const Duration(milliseconds: 400));
      }
    } catch (e) {
      print('[ERROR] Dialog 10: $e');
    }

    // 11: Frequency Analysis - Open from Connected SLM Dialog
    print('[TOUR] Capturing 11: Open from Connected SLM Dialog');
    try {
      if (OctaveAnalysisReportWidget.openSlmPickerCallback != null) {
        OctaveAnalysisReportWidget.openSlmPickerCallback!(_navigatorKey.currentContext!, appState);
        await Future.delayed(const Duration(milliseconds: 1200));
        await _capture('11_frequency_analysis_open_slm_dialog.png');
        Navigator.of(_navigatorKey.currentContext!).pop();
        await Future.delayed(const Duration(milliseconds: 400));
      }
    } catch (e) {
      print('[ERROR] Dialog 11: $e');
    }

    // 12: Data Table Screen (Index 8)
    print('[TOUR] Capturing 12: Data Table Screen');
    _navNotifier.value = 8;
    await Future.delayed(const Duration(milliseconds: 1200));
    await _capture('12_data_table_screen.png');

    // 13: Charts & Trends Screen (Index 7)
    print('[TOUR] Capturing 13: Charts & Trends');
    _navNotifier.value = 7;
    await Future.delayed(const Duration(milliseconds: 1200));
    await _capture('13_charts_trends_screen.png');

    // 14: Device Files Catalog (Index 4)
    print('[TOUR] Capturing 14: Device Files Catalog');
    _navNotifier.value = 4;
    await appState.refreshSlmFiles();
    await Future.delayed(const Duration(milliseconds: 2000));
    await _capture('14_device_files_catalog.png');

    // 15: Export Center (Index 5)
    print('[TOUR] Capturing 15: Export Center');
    _navNotifier.value = 5;
    await Future.delayed(const Duration(milliseconds: 1000));
    await _capture('15_export_center_screen.png');

    // 15b: Metadata Editor Screen (Index 6)
    print('[TOUR] Capturing 15b: Metadata Editor Screen');
    _navNotifier.value = 6;
    await Future.delayed(const Duration(milliseconds: 1200));
    await _capture('15b_metadata_editor_screen.png');

    // 16: Settings Editor (Index 10)
    print('[TOUR] Capturing 16: Settings Editor');
    _navNotifier.value = 10;
    await Future.delayed(const Duration(milliseconds: 1000));
    await _capture('16_settings_editor_screen.png');

    // 17: Connection & Hardware Setup (Index 3)
    print('[TOUR] Capturing 17: Connection & Hardware');
    _navNotifier.value = 3;
    await Future.delayed(const Duration(milliseconds: 1200));
    await _capture('17_connection_hardware_screen.png');

    // 18: Demo Studio (Index 9)
    print('[TOUR] Capturing 18: Demo Studio');
    _navNotifier.value = 9;
    await Future.delayed(const Duration(milliseconds: 1500));
    await _capture('18_demo_studio_screen.png');

    // 19: Metadata & GPS Dialog
    print('[TOUR] Capturing 19: Metadata & GPS Dialog');
    _navNotifier.value = 0;
    await Future.delayed(const Duration(milliseconds: 800));
    try {
      showMetadataDialog(_navigatorKey.currentContext!);
      await Future.delayed(const Duration(milliseconds: 1000));
      await _capture('19_metadata_project_dialog.png');
      Navigator.of(_navigatorKey.currentContext!).pop();
      await Future.delayed(const Duration(milliseconds: 400));
    } catch (e) {
      print('[ERROR] Dialog 19: $e');
    }

    // 20: About Dialog
    print('[TOUR] Capturing 20: About Dialog');
    try {
      showHbkgAboutDialog(_navigatorKey.currentContext!);
      await Future.delayed(const Duration(milliseconds: 1000));
      await _capture('20_about_hbk_heritage_dialog.png');
      Navigator.of(_navigatorKey.currentContext!).pop();
      await Future.delayed(const Duration(milliseconds: 400));
    } catch (e) {
      print('[ERROR] Dialog 20: $e');
    }

    print('=====================================================');
    print('[TOUR] ALL 20 SCREENSHOTS CAPTURED SUCCESSFULLY!');
    print('=====================================================');
    await Future.delayed(const Duration(seconds: 1));
    exit(0);
  }

  @override
  Widget build(BuildContext context) {
    return HbkgApp(
      repaintBoundaryKey: _repaintKey,
      navigatorKey: _navigatorKey,
      navigationNotifier: _navNotifier,
      plotModeNotifier: _plotModeNotifier,
      extendRangeNotifier: _extendRangeNotifier,
    );
  }
}
