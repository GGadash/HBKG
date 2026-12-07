import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_state.dart';
import '../../theme/hbkg_style.dart';
import 'permissions_guidance_dialog.dart';

const String _kDisclaimerKey = 'hbkg_disclaimer_accepted_v1';

/// Checks if the disclaimer has been accepted; if not, displays the modal dialog on first run.
Future<void> checkAndShowFirstRunDisclaimer(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  final accepted = prefs.getBool(_kDisclaimerKey) ?? false;
  if (!accepted && context.mounted) {
    await showDisclaimerDialog(context, isFirstRun: true);
  }
}

/// Displays the disclaimer dialog. Can be called on first run or from Settings -> About.
Future<void> showDisclaimerDialog(BuildContext context, {bool isFirstRun = false}) async {
  bool doNotShowAgain = true;

  await showDialog<void>(
    context: context,
    barrierDismissible: !isFirstRun,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (dialogCtx, setState) {
          final isDark = Theme.of(dialogCtx).brightness == Brightness.dark;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 28),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Important Disclaimer & Safety Notice',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'USE CAREFULLY, CAUTIOUSLY AND STRICTLY AT YOUR OWN RISK',
                            style: TextStyle(
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Auxiliary tool only. Authoritative values must be obtained directly from physical SLM & official software.',
                            style: TextStyle(fontSize: 10.5, color: Colors.amberAccent),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Welcome to HBKG Sound Level Meter Remote Studio. Please review the following technical, '
                      'metrological, safety, and legal terms before using the application:\n\n'
                      '1. Parameter Labeling & Operational Context Notice:\n'
                      'Some acoustic parameter labels in HBKG may occasionally feature abbreviated, simplified, or alternate nomenclature '
                      'compared to specific instrument firmware versions, and short-term levels (Leq,t, LAF, etc.) serve distinct purposes from '
                      'cumulative aggregate measurements (Leq, L10, L90). Consequently, values displayed on screen may not always match the label text '
                      'or official profile indexes. Always cross-check and verify displayed numbers directly against the physical SLM screen.\n\n'
                      '2. Auxiliary Aid Status & Official Verification Mandate:\n'
                      'HBKG is designed to assist, control, monitor, and accelerate acoustic workflows. It is an auxiliary companion tool. '
                      'The final, authoritative, legally compliant, and metrologically certified values MUST be obtained directly from the physical '
                      'Sound Level Meter (HBK 2255 / B&K 2245) and official manufacturer software (including Enviro Noise Partner, Noise Partner, and '
                      'Measurement Partner Suite).\n\n'
                      '3. Developer Liability & Data Safety:\n'
                      'The developer and contributors assume NO liability or responsibility for inaccurate readings, misinformation, misleading displays, '
                      'data loss, project corruption, instrument firmware/setting alterations, financial loss, or regulatory non-compliance. '
                      'Use strictly and entirely at your own risk.\n\n'
                      '4. Physical Hardware & Independent Positioning:\n'
                      'This software communicates with Brüel & Kjær (HBK) 2255 and 2245 Class-1 Sound Level Meters via open Web-XI network interfaces. '
                      'HBKG is an independent open-source tool and is not affiliated with, sponsored by, or endorsed by Hottinger Brüel & Kjær A/S (HBK). '
                      'Consult HBK directly for official manuals, recommendations, and instrument support.\n\n'
                      '5. Acoustic Field Calibration & Traceability:\n'
                      'For official statutory or compliance noise monitoring (IEC 61672 / ISO 1996), operators must verify physical transducer calibration '
                      'using an approved Class-1 sound calibrator (IEC 60942) before and after each measurement session directly on the physical instrument.\n\n'
                      '6. Limitation of Liability & Warranty:\n'
                      'THIS SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES '
                      'OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, AND NONINFRINGEMENT.',
                      style: TextStyle(fontSize: 11.5, height: 1.45),
                    ),
                    const SizedBox(height: 14),
                    if (isFirstRun)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: const Text(
                          'Do not show this safety disclaimer on startup again (Persist Acceptance)',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        value: doNotShowAgain,
                        onChanged: (val) {
                          setState(() => doNotShowAgain = val ?? true);
                        },
                      ),
                  ],
                ),
              ),
            ),
            actionsAlignment: MainAxisAlignment.spaceBetween,
            actions: [
              // Disagree / Preview Mode Only Button
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.orangeAccent,
                  side: const BorderSide(color: Colors.orangeAccent),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text('Disagree (Preview Mode Only)', style: TextStyle(fontSize: 11.5)),
                onPressed: () {
                  final appState = Provider.of<AppState>(dialogCtx, listen: false);
                  appState.setPreviewOnly(true);
                  Navigator.of(dialogCtx).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Preview Mode Active: Real-time telemetry is visible for evaluation. '
                        'Instrument controls and remote keypad are locked until agreement is accepted.',
                      ),
                      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.grey.shade900,
                      duration: const Duration(seconds: 5),
                      action: SnackBarAction(
                        label: 'Accept',
                        textColor: Colors.greenAccent,
                        onPressed: () => showDisclaimerDialog(context, isFirstRun: false),
                      ),
                    ),
                  );
                },
              ),

              // Agree & Unlock Button
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: HbkgColors.greenDark,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                ),
                icon: const Icon(Icons.check_circle_outline, size: 16),
                label: const Text('I Understand & Accept', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                onPressed: () async {
                  final appState = Provider.of<AppState>(dialogCtx, listen: false);
                  appState.setPreviewOnly(false);

                  if (isFirstRun && doNotShowAgain) {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(_kDisclaimerKey, true);
                  }
                  if (dialogCtx.mounted) {
                    Navigator.of(dialogCtx).pop();
                  }

                  // If this was first run, immediately guide through app permissions & welcome help
                  if (isFirstRun && context.mounted) {
                    await PermissionsGuidanceDialog.show(context, autoOpenWelcomeHelp: true);
                  }
                },
              ),
            ],
          );
        },
      );
    },
  );
}
