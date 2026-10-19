import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/hbkg_style.dart';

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
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
              constraints: const BoxConstraints(maxWidth: 580),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                      ),
                      child: const Text(
                        'USE CAREFULLY AND CAUTIOUSLY AT YOUR OWN RISK',
                        style: TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Welcome to HBKG Sound Level Meter Remote Studio. Please review the following technical, safety, metrological, and legal notices before operating the application:\n\n'
                      '1. Use Carefully & at Your Own Risk:\n'
                      'Use this software carefully, cautiously, and strictly at your own risk. The developer and contributors are not responsible for any data loss, application or meter setting corruption, project file damage, or measurement interruptions.\n\n'
                      '2. Physical Hardware & HBK Consultation:\n'
                      'This software interfaces with Brüel & Kjær (HBK) 2255 and 2245 Class-1 Sound Level Meters over IP networks via public Web-XI interfaces. Remote commands and configuration changes take immediate physical effect on the instrument. HBKG is an independent open-source tool and is not affiliated with or endorsed by Hottinger Brüel & Kjær A/S (HBK). To ensure full compliance, consult HBK directly for official documentation and recommendations.\n\n'
                      '3. Acoustic Calibration & Metrological Compliance:\n'
                      'For official statutory or compliance noise monitoring (IEC 61672 / ISO 1996), operators must verify physical transducer calibration using an approved Class-1 sound calibrator (IEC 60942) before and after each measurement directly on the instrument.\n\n'
                      '4. Built-In Safety Controls & Verification:\n'
                      'Built-in safety controls (including keypad lock guards, measurement interlocks, rate-limiters, and non-destructive read fallbacks) have been integrated and verified across unit and widget tests. Always verify field readiness prior to unattended surveys.\n\n'
                      '5. Limitation of Liability & Warranty:\n'
                      'This software is provided "as is", without warranty of any kind, express or implied. Under no circumstances shall the authors or contributors be liable for any claims, equipment discrepancies, or damages arising from the use of this software.',
                      style: TextStyle(fontSize: 12, height: 1.45),
                    ),
                    const SizedBox(height: 14),
                    if (isFirstRun)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: const Text('Do not show this safety disclaimer on startup again', style: TextStyle(fontSize: 12)),
                        value: doNotShowAgain,
                        onChanged: (val) {
                          setState(() => doNotShowAgain = val ?? true);
                        },
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: HbkgColors.greenDark,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: () async {
                  if (isFirstRun && doNotShowAgain) {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(_kDisclaimerKey, true);
                  }
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                  }
                },
                child: const Text('I Understand & Accept'),
              ),
            ],
          );
        },
      );
    },
  );
}
