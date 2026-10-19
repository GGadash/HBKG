import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import 'widgets/mobile_frequency_view.dart';
import 'widgets/octave_analysis_report.dart';

export 'widgets/octave_analysis_report.dart';
export 'widgets/mobile_frequency_view.dart';

class FrequencyAnalysisScreen extends StatelessWidget {
  final ValueNotifier<OctavePlotMode?>? plotModeNotifier;
  final ValueNotifier<bool>? extendRangeNotifier;

  const FrequencyAnalysisScreen({
    super.key,
    this.plotModeNotifier,
    this.extendRangeNotifier,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscapePhone = size.height < 500 && size.width < AppConstants.desktopBreakpoint;
    final isMobile = size.width < AppConstants.mobileBreakpoint || isLandscapePhone;

    if (isMobile) {
      return const MobileFrequencyView();
    }

    final appState = context.watch<AppState>();

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: OctaveAnalysisReportWidget(
          data: appState.latestData,
          frequencyMode: appState.frequencyMode,
          onFrequencyModeChanged: appState.setFrequencyMode,
          projectName: appState.metadata.project,
          isOffline: appState.isOffline,
          dataProvenance: appState.dataProvenance,
          showToolbar: true,
          plotModeNotifier: plotModeNotifier,
          extendRangeNotifier: extendRangeNotifier,
        ),
      ),
    );
  }
}
