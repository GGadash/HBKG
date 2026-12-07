import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../theme/hbkg_style.dart';
import '../common/artistic_badges.dart';
import '../common/disclaimer_dialog.dart';
import '../common/permissions_guidance_dialog.dart';
import '../common/welcome_help_dialog.dart';

void showHbkgAboutDialog(BuildContext context) {
  final primaryColor = Theme.of(context).colorScheme.primary;

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/icons/app_icon.png',
              width: 36,
              height: 36,
              errorBuilder: (_, _, _) => const Icon(Icons.equalizer, color: HbkgColors.greenLive, size: 32),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ArtisticBrandBadge(isLegacyVariant: false, fontSize: 17),
                    SizedBox(width: 8),
                    ArtisticBrandBadge(isLegacyVariant: true, fontSize: 14),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/images/hbkg_logo.png',
                    height: 72,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
            const Text(
              AppConstants.appFullName,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Text('Version: ${AppConstants.appVersion} (Cross-Platform: Windows + Android 10+)',
                style: TextStyle(fontSize: 12, color: HbkgColors.adaptiveTextSecondary(ctx))),
            const SizedBox(height: 4),
            Text(
              'Created by Gadash (Akila DJ), using Google AI (AG with Gemini 3.8, etc)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: HbkgColors.adaptiveTextPrimary(ctx)),
            ),
            const Divider(height: 20),

            // Tools & Technologies Used
            const Text(
              'Core Frameworks & Technologies:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              '• Frontend UI: Flutter 3.x with Dart\n'
              '• Systems & Interop: C#/C++, Win32 APIs, POSIX sockets\n'
              '• Networking: Web-XI RESTful HTTP, WebSocket streams, mDNS / Zeroconf\n'
              '• Data & Storage: SQLite relational session logs, IEEE CSV, JSON, XLSX',
              style: TextStyle(fontSize: 11.5, height: 1.4, color: HbkgColors.adaptiveTextSecondary(ctx)),
            ),
            const Divider(height: 20),

            // Target Instruments
            const Text(
              'Target Instruments:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              '• Primary Target: HBK 2255 Sound Level Meter (Web-XI Open Interface)\n'
              '• Compatibility Target: B&K 2245 Sound Level Meter\n'
              '• Common Selector Label: HBK 2255 / B&K 2245',
              style: TextStyle(fontSize: 12, height: 1.4, color: HbkgColors.adaptiveTextSecondary(ctx)),
            ),
            const Divider(height: 20),

            // Continuous Evolution & Community Discussions Notice
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.construction, color: primaryColor, size: 15),
                      const SizedBox(width: 6),
                      Text(
                        'Project Status: Under Active Construction',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: primaryColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'HBKG Sound Level Meter Studio is under active construction and continuous development.\n\n'
                    '⚠️ Experimental Features & Proprietary File Notice:\n'
                    '• Marker export, .enp / .np project archive generation, and Web-XI SLM hardware marker synchronization are experimental features under reverse-engineering development.\n'
                    '• Generated project files (.enp) and pushed marker files may not open or display as expected in official Brüel & Kjær desktop applications (such as Enviro Noise Partner for Windows).\n'
                    '• Some features may not work at all or function partially while active development is underway.\n'
                    '• For certified reporting and legal records, please utilize standard IEEE CSV, Excel, or JSON export logs.\n\n'
                    'Explore other related acoustic, signal processing, and sound measurement tools and companion utilities under the GitHub user profile GGadash.\n\n'
                    'To comment, review, discuss features, report issues, or suggest improvements, join the discussions and issue tracker on GitHub.',
                    style: TextStyle(fontSize: 11, height: 1.35, color: HbkgColors.adaptiveTextSecondary(ctx)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Developer Profile & GitHub (Clickable via url_launcher)
            Row(
              children: [
                const Icon(Icons.code, color: HbkgColors.blueSecondary, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Developer Profile & GitHub Repository:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: primaryColor),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildLinkRow(
              context: ctx,
              icon: Icons.terminal,
              iconColor: HbkgColors.blueSecondary,
              title: 'Developer GitHub Profile (GGadash)',
              url: AppConstants.developerGithub,
              subtitle: 'github.com/GGadash (See other related acoustic tools & updates)',
            ),
            const SizedBox(height: 12),

            // Sponsor & Support Section (Clickable via url_launcher)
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
            _buildLinkRow(
              context: ctx,
              icon: Icons.coffee,
              iconColor: Colors.amber,
              title: 'Ko-Fi Creator Page (Akila DJ)',
              url: AppConstants.sponsorUrlMain,
              subtitle: 'ko-fi.com/gadash',
            ),
            const SizedBox(height: 6),
            _buildLinkRow(
              context: ctx,
              icon: Icons.volunteer_activism,
              iconColor: Colors.pinkAccent,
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
            Text(
              'HBKG is an independent open-source remote studio developed by Gadash (Akila DJ). It is not affiliated with, sponsored by, or endorsed by Hottinger Brüel & Kjær A/S (HBK). All trademarks, logos, and product names belong to their respective owners.\n\n'
              'USE CAREFULLY AT YOUR OWN RISK. The developer is not responsible for data loss or meter setting corruption. Consult HBK directly for operational guidance. Built-in safety controls (keyguard interlocks) have been tested and verified on GitHub.\n\n'
              'Original project code is licensed under the MIT License.',
              style: TextStyle(fontSize: 11, height: 1.4, color: HbkgColors.adaptiveTextSecondary(ctx)),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                  icon: const Icon(Icons.warning_amber_rounded, size: 14, color: Colors.amber),
                  label: const Text('View Full Safety & Legal Disclaimer', style: TextStyle(fontSize: 11)),
                  onPressed: () => showDisclaimerDialog(ctx),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                  icon: const Icon(Icons.security, size: 14, color: HbkgColors.blueSecondary),
                  label: const Text('App Permissions & Access', style: TextStyle(fontSize: 11)),
                  onPressed: () => PermissionsGuidanceDialog.show(ctx),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                  icon: const Icon(Icons.help_outline, size: 14, color: Colors.greenAccent),
                  label: const Text('Help, Wiki & Guides', style: TextStyle(fontSize: 11)),
                  onPressed: () => WelcomeHelpDialog.show(ctx),
                ),
              ],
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

Widget _buildLinkRow({
  required BuildContext context,
  required IconData icon,
  required Color iconColor,
  required String title,
  required String url,
  required String subtitle,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return InkWell(
    onTap: () async {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    },
    borderRadius: BorderRadius.circular(8),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: HbkgColors.adaptiveTextPrimary(context),
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? HbkgColors.blueSecondary : const Color(0xFF0284C7),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.open_in_new, size: 16, color: HbkgColors.adaptiveTextSecondary(context)),
            tooltip: 'Open link in browser',
            onPressed: () async {
              final uri = Uri.parse(url);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
          ),
          IconButton(
            icon: Icon(Icons.copy, size: 16, color: HbkgColors.adaptiveTextSecondary(context)),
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
    ),
  );
}
