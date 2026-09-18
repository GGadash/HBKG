import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../theme/hbkg_style.dart';

void showHbkgAboutDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: HbkgColors.greenLive.withValues(alpha: 0.15),
              border: Border.all(color: HbkgColors.greenLive),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              AppConstants.brandVisualHbkg,
              style: TextStyle(
                color: HbkgColors.greenLive,
                fontWeight: FontWeight.bold,
                fontSize: 16,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Text(AppConstants.appName, style: TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              AppConstants.appFullName,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Text('Version: ${AppConstants.appVersion} (Cross-Platform: Windows + Android 11+)',
                style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary)),
            Text('Creator: ${AppConstants.appAuthor}',
                style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary)),
            const Divider(height: 20),
            const Text(
              'Target Instruments:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            const SizedBox(height: 4),
            const Text(
              '• Primary Target: HBK 2255 Sound Level Meter (Web-XI Open Interface)\n'
              '• Compatibility Target: B&K 2245 Sound Level Meter',
              style: TextStyle(fontSize: 12, height: 1.4),
            ),
            const Divider(height: 20),
            const Text(
              'Legal & Independent Positioning Disclaimer:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: HbkgColors.amberWarning),
            ),
            const SizedBox(height: 4),
            const Text(
              'HBKG is an independent open-source remote studio developed by Gadash. It is not affiliated with, sponsored by, or endorsed by Hottinger Brüel & Kjær A/S (HBK). All trademarks, logos, and product names belong to their respective owners.\n\n'
              'Original project code is licensed under the MIT License.',
              style: TextStyle(fontSize: 11, height: 1.4, color: HbkgColors.textSecondary),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
