import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_constants.dart';
import '../../theme/hbkg_style.dart';

void showHbkgAboutDialog(BuildContext context) {
  final primaryColor = Theme.of(context).colorScheme.primary;

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Badge 1: HBK-G
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.15),
                  border: Border.all(color: primaryColor, width: 1.5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  AppConstants.brandVisualHbkg,
                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Badge 2: H-B&K-G
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  border: Border.all(color: Colors.white38, width: 1.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  AppConstants.brandVisualLegacy,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(AppConstants.appName,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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
            Text('Creator & Lead Engineer: ${AppConstants.appAuthor}',
                style: const TextStyle(fontSize: 12, color: HbkgColors.textSecondary)),
            const Divider(height: 20),

            // Target Instruments
            const Text(
              'Target Instruments:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            const SizedBox(height: 4),
            const Text(
              '• Primary Target: HBK 2255 Sound Level Meter (Web-XI Open Interface)\n'
              '• Compatibility Target: B&K 2245 Sound Level Meter\n'
              '• Common Selector Label: HBK 2255 / B&K 2245',
              style: TextStyle(fontSize: 12, height: 1.4),
            ),
            const Divider(height: 20),

            // Sponsor & Support Section
            Row(
              children: [
                const Icon(Icons.favorite, color: Colors.pinkAccent, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Support & Sponsor Gadash:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: primaryColor),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildSponsorRow(
              context: ctx,
              title: 'Ko-Fi Creator Page',
              url: AppConstants.sponsorUrlMain,
              subtitle: 'ko-fi.com/gadash',
            ),
            const SizedBox(height: 6),
            _buildSponsorRow(
              context: ctx,
              title: 'Project HBKG Support',
              url: AppConstants.sponsorUrlProject,
              subtitle: 'ko-fi.com/s/06caf1c2f0',
            ),
            const Divider(height: 20),

            // Legal & Independent Positioning Disclaimer
            const Text(
              'Legal & Independent Positioning Disclaimer:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: HbkgColors.amberWarning),
            ),
            const SizedBox(height: 4),
            const Text(
              'HBKG is an independent open-source remote studio developed by Gadash (Akila DJ). It is not affiliated with, sponsored by, or endorsed by Hottinger Brüel & Kjær A/S (HBK). All trademarks, logos, and product names belong to their respective owners.\n\n'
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

Widget _buildSponsorRow({
  required BuildContext context,
  required String title,
  required String url,
  required String subtitle,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Colors.white12),
    ),
    child: Row(
      children: [
        const Icon(Icons.coffee, color: Colors.amber, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              Text(subtitle, style: const TextStyle(fontSize: 11, color: HbkgColors.textSecondary)),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.copy, size: 16),
          tooltip: 'Copy link',
          onPressed: () {
            Clipboard.setData(ClipboardData(text: url));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Copied link: $url'),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
      ],
    ),
  );
}
