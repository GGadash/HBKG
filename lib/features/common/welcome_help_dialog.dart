import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../theme/hbkg_style.dart';
import '../dashboard/widgets/slm_parameter_reference_dialog.dart';
import 'disclaimer_dialog.dart';
import 'permissions_guidance_dialog.dart';

/// Interactive onboarding and quick-help dialog.
/// Displays application feature overview, operational best practices,
/// and clickable links to online documentation, Wiki, and instrument manuals.
class WelcomeHelpDialog extends StatelessWidget {
  const WelcomeHelpDialog({super.key});

  static Future<void> show(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const WelcomeHelpDialog(),
    );
  }

  Future<void> _launchExternalUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.menu_book_rounded, color: primary, size: 24),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome to HBKG Studio',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Quick Start Guide & Acoustic Reference',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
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
              // Welcome Banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                        : [const Color(0xFFE2E8F0), const Color(0xFFF8FAFC)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.equalizer, size: 16, color: HbkgColors.greenLive),
                        const SizedBox(width: 6),
                        Text(
                          'HBKG Sound Level Meter Studio v${AppConstants.appVersion}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Cross-platform remote client and acoustic analysis workstation for '
                      'Brüel & Kjær (HBK) 2255 and 2245 Class-1 Sound Level Meters.',
                      style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[300] : Colors.grey[800], height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Core Tabs & Navigation
              const Text(
                'Key Application Modules & Workflows:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              _buildFeatureItem(
                icon: Icons.dashboard_outlined,
                iconColor: HbkgColors.blueSecondary,
                title: 'Dashboard',
                description:
                    'Real-time acoustic levels, high-contrast dynamic hero HUD, customizable parameter sequence, '
                    'and SLM About Data hardware overview.',
                isDark: isDark,
              ),
              _buildFeatureItem(
                icon: Icons.screenshot_monitor,
                iconColor: Colors.tealAccent,
                title: 'SLM Screen & Remote Keypad',
                description:
                    'Mirrored 240x320 LCD screen with pinch-to-zoom (1x–4x), tactile D-pad control, '
                    'and lossless screenshot / MP4 video recording.',
                isDark: isDark,
              ),
              _buildFeatureItem(
                icon: Icons.bar_chart,
                iconColor: Colors.amberAccent,
                title: '1/3-Octave Frequency Analysis',
                description:
                    'Strict IEC 61672:2013 histograms. Live mode shows short-term Leq,t and instantaneous L; '
                    'Measuring/Saved mode displays cumulative Leq and percentiles (L10, L50, L90).',
                isDark: isDark,
              ),
              _buildFeatureItem(
                icon: Icons.folder_open,
                iconColor: Colors.purpleAccent,
                title: 'Device Files & Projects',
                description:
                    'Browse, stream, and download raw binary measurement containers (.bkc, .np, .enp) '
                    'directly from the instrument’s internal flash storage.',
                isDark: isDark,
              ),
              _buildFeatureItem(
                icon: Icons.edit_note,
                iconColor: Colors.greenAccent,
                title: 'Metadata Editor & Templates',
                description:
                    'Configure Web-XI 9-slot metadata fields, embed Host and SLM GPS geotags, '
                    'and manage ISO-compliant acoustic templates.',
                isDark: isDark,
              ),
              _buildFeatureItem(
                icon: Icons.graphic_eq_rounded,
                iconColor: Colors.deepOrangeAccent,
                title: 'Demo Studio & Audio Playback',
                description:
                    'Offline acoustic simulation supporting Opus, MP3, AAC, WAV, and FLAC audio files. '
                    'Includes playlist reordering, speaker output, and dynamic level/spectrum synchronization.',
                isDark: isDark,
              ),

              const SizedBox(height: 14),

              // Documentation Links
              const Text(
                'Online Documentation, Wiki & Support:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              _buildDocLink(
                icon: Icons.table_chart,
                iconColor: Colors.deepPurpleAccent,
                title: 'SLM Parameter Reference Specification & Mapping Tables',
                subtitle: 'Review IEC 61672-1 definitions, detector physics (Fast/Slow/Impulse), cadences, and Web-XI mappings',
                onTap: () {
                  Navigator.of(context).pop();
                  showSlmParameterReferenceDialog(context);
                },
                isDark: isDark,
              ),
              const SizedBox(height: 6),
              _buildDocLink(
                icon: Icons.terminal,
                iconColor: HbkgColors.blueSecondary,
                title: 'Developer GitHub Profile & Wiki',
                subtitle: 'github.com/GGadash (Acoustic projects, issue tracker, wiki)',
                onTap: () => _launchExternalUrl(AppConstants.developerGithub),
                isDark: isDark,
              ),
              const SizedBox(height: 6),
              _buildDocLink(
                icon: Icons.menu_book,
                iconColor: Colors.green,
                title: 'HBK 2255 / B&K 2245 Product Documentation',
                subtitle: 'Official manuals, Web-XI open API specifications, calibration standards',
                onTap: () => _launchExternalUrl('https://www.bksv.com'),
                isDark: isDark,
              ),
              const SizedBox(height: 6),
              _buildDocLink(
                icon: Icons.security,
                iconColor: Colors.amber,
                title: 'App Permissions & Hardware Access Guidance',
                subtitle: 'Review Location, Storage, and BLE Bluetooth access settings',
                onTap: () {
                  Navigator.of(context).pop();
                  PermissionsGuidanceDialog.show(context);
                },
                isDark: isDark,
              ),
              const SizedBox(height: 6),
              _buildDocLink(
                icon: Icons.warning_amber_rounded,
                iconColor: Colors.orange,
                title: 'Legal, Safety & Metrological Disclaimer',
                subtitle: 'Review liability limits, parameter labeling notes, and verification rules',
                onTap: () {
                  Navigator.of(context).pop();
                  showDisclaimerDialog(context, isFirstRun: false);
                },
                isDark: isDark,
              ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: HbkgColors.greenDark,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Get Started'),
        ),
      ],
    );
  }

  Widget _buildFeatureItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(fontSize: 11, height: 1.35, color: isDark ? Colors.grey[300] : Colors.grey[800]),
                children: [
                  TextSpan(
                    text: '$title: ',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: description),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocLink({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 10, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
