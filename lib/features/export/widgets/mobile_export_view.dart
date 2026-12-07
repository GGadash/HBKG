import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_state.dart';
import '../../../core/services/export_service.dart';
import '../../../core/session/session_manager.dart';
import '../../../core/utils/file_naming.dart';
import '../../../core/utils/storage_service.dart';
import '../../../theme/hbkg_style.dart';
import '../../common/slm_gps_status_badge.dart';
import '../../metadata/metadata_dialog.dart';

/// Touch-optimized mobile export and native sharing screen
class MobileExportView extends StatefulWidget {
  const MobileExportView({super.key});

  @override
  State<MobileExportView> createState() => _MobileExportViewState();
}

class _MobileExportViewState extends State<MobileExportView> {
  String _selectedFormat = 'CSV';
  bool _includeSpectrum = true;
  bool _includeMetadata = true;
  bool _isExporting = false;
  String? _lastExportPath;

  final List<Map<String, dynamic>> _formatOptions = [
    {
      'id': 'CSV',
      'label': 'CSV Spreadsheet',
      'ext': '.csv',
      'icon': Icons.table_chart_outlined,
      'color': HbkgColors.greenLive,
      'desc': 'Comma-separated values for Excel, Python, MATLAB, and R.',
    },
    {
      'id': 'XLSX',
      'label': 'Excel Workbook',
      'ext': '.xlsx',
      'icon': Icons.grid_on_outlined,
      'color': Colors.tealAccent,
      'desc': 'Styled Microsoft Excel workbook with dedicated Metadata tab.',
    },
    {
      'id': 'JSON',
      'label': 'JSON Data Stream',
      'ext': '.json',
      'icon': Icons.code_outlined,
      'color': Colors.amberAccent,
      'desc': 'Full hierarchical JSON with Web-XI metadata and markers.',
    },
    {
      'id': 'PDF',
      'label': 'PDF Report Document',
      'ext': '.pdf',
      'icon': Icons.picture_as_pdf_outlined,
      'color': Colors.redAccent,
      'desc': 'Acoustic measurement certificate with parameters and sample log.',
    },
    {
      'id': 'BKC',
      'label': 'HBK BKC Container',
      'ext': '.total.bkc',
      'icon': Icons.archive_outlined,
      'color': Colors.cyanAccent,
      'desc': 'Official binary container format for re-import into SLM Studio.',
    },
    {
      'id': 'ENP Archive',
      'label': 'Enviro Noise Partner (.enp)',
      'ext': '.enp',
      'icon': Icons.map_outlined,
      'color': Colors.lightGreenAccent,
      'desc': 'Official 7-Zip project container with GPS map pushpins and companion XMLs.',
    },
    {
      'id': 'NP Archive',
      'label': 'Noise Partner (.np)',
      'ext': '.np',
      'icon': Icons.folder_zip_outlined,
      'color': Colors.purpleAccent,
      'desc': 'Standard HBK Noise Partner project container with total.bkc and setup.',
    },
  ];

  Future<void> _performExportAction({
    required SessionManager sessionManager,
    required AppState appState,
    required bool andShare,
  }) async {
    setState(() => _isExporting = true);

    try {
      final fullPath = await ExportService.exportSession(
        sessionManager: sessionManager,
        appState: appState,
        format: _selectedFormat,
        includeSpectrum: _includeSpectrum,
        includeMetadata: _includeMetadata,
      );

      setState(() {
        _lastExportPath = fullPath;
        _isExporting = false;
      });

      if (mounted) {
        StorageService.showNotification(
          context,
          'Exported to $fullPath',
          icon: Icons.check_circle_outline,
          color: HbkgColors.greenDark,
        );

        if (andShare) {
          await ExportService.shareFile(
            filePath: fullPath,
            subject: 'HBKG Acoustic Report ($_selectedFormat)',
            text: 'HBKG Sound Level Meter Measurement Report: ${appState.metadata.project}',
          );
        }
      }
    } catch (e) {
      setState(() => _isExporting = false);
      if (mounted) {
        StorageService.showNotification(
          context,
          'Export error: $e',
          icon: Icons.error_outline,
          isError: true,
          color: HbkgColors.redOverload,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionManager = context.watch<SessionManager>();
    final appState = context.watch<AppState>();
    final meta = appState.metadata;
    final rowCount = sessionManager.liveTableRows.length;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    String sampleExt = _selectedFormat.toLowerCase();
    if (_selectedFormat == 'HTML Report') sampleExt = 'html';
    if (_selectedFormat == 'DOCX') sampleExt = 'docx';
    if (_selectedFormat == 'BKC') sampleExt = 'bkc';

    final previewFileName = FileNamingService.previewFileName(
      prefix: appState.fileNamePrefix,
      type: 'Session',
      project: meta.project,
      location: meta.location,
      extension: sampleExt,
    );

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Hero Header Card
            _buildHeroHeaderCard(context, appState, rowCount, isDark),

            const SizedBox(height: 12),

            // 2. Format Selection Section
            _buildFormatSelectionSection(context, isDark),

            const SizedBox(height: 12),

            // 3. Export Options Card
            _buildOptionsCard(context, isDark),

            const SizedBox(height: 12),

            // 4. Filename Preview Card
            _buildFilenamePreviewCard(context, previewFileName, isDark),

            const SizedBox(height: 16),

            // 5. Action Buttons (Export to Storage & Export and Share)
            _buildActionButtons(context, sessionManager, appState, rowCount),

            // 6. Success Banner & Share Action
            if (_lastExportPath != null) ...[
              const SizedBox(height: 14),
              _buildSuccessBanner(context, _lastExportPath!, isDark),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 1. HERO HEADER CARD
  // ==========================================
  Widget _buildHeroHeaderCard(BuildContext context, AppState appState, int rowCount, bool isDark) {
    final meta = appState.metadata;
    final isConnected = appState.isConnected;
    final isDemo = appState.isDemo;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                  child: Icon(Icons.share, color: Theme.of(context).colorScheme.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Export & Share Center',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Generate & Share Standard Acoustic Reports',
                        style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SlmGpsStatusBadge(compact: true),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: rowCount > 0
                            ? HbkgColors.greenLive.withValues(alpha: 0.15)
                            : (isDemo ? HbkgColors.amberWarning.withValues(alpha: 0.15) : Colors.white10),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: rowCount > 0
                              ? HbkgColors.greenLive
                              : (isDemo ? HbkgColors.amberWarning : Colors.white24),
                        ),
                      ),
                      child: Text(
                        rowCount > 0 ? '$rowCount ROWS' : (isDemo ? 'DEMO SIM' : '0 ROWS'),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: rowCount > 0
                              ? HbkgColors.greenLive
                              : (isDemo ? HbkgColors.amberWarning : Colors.white60),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Metadata summary chips row
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (appState.activeMeasurementDisplayName.isNotEmpty)
                  _buildMetadataChip(context, '📊', appState.activeMeasurementDisplayName),
                _buildMetadataChip(context, '🏷️', meta.project),
                _buildMetadataChip(context, '📍', meta.location),
                _buildMetadataChip(context, '👤', meta.operator),
                if (meta.latitude != null) _buildMetadataChip(context, '🛰️', meta.gpsShort),
                if (isConnected) _buildMetadataChip(context, '⚡', appState.deviceInfo.model),
              ],
            ),

            const SizedBox(height: 10),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                ),
                icon: const Icon(Icons.edit_note, size: 14),
                label: const Text('Edit Project Tags & GPS', style: TextStyle(fontSize: 11)),
                onPressed: () => showMetadataDialog(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataChip(BuildContext context, String emoji, String value) {
    final text = value.isNotEmpty ? value : 'Not Specified';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 10)),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 2. FORMAT SELECTION SECTION
  // ==========================================
  Widget _buildFormatSelectionSection(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
          child: Text(
            'Select Export Format',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
        const SizedBox(height: 6),
        for (final fmt in _formatOptions) ...[
          _buildFormatCard(context, fmt, isDark),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildFormatCard(BuildContext context, Map<String, dynamic> fmt, bool isDark) {
    final isSelected = _selectedFormat == fmt['id'];
    final color = fmt['color'] as Color;

    return Card(
      elevation: isSelected ? 2 : 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isSelected ? Theme.of(context).colorScheme.primary : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
          width: isSelected ? 1.5 : 0.8,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => _selectedFormat = fmt['id']),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(fmt['icon'] as IconData, color: color, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            fmt['label'],
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            fmt['ext'],
                            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: color),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      fmt['desc'],
                      style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context)),
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                color: isSelected ? HbkgColors.greenLive : HbkgColors.adaptiveTextSecondary(context),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // 3. EXPORT OPTIONS CARD
  // ==========================================
  Widget _buildOptionsCard(BuildContext context, bool isDark) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        child: Column(
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Include 1/3-Octave Bands (31 columns)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              subtitle: Text('Embeds full 20 Hz to 20 kHz frequency levels',
                  style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context))),
              value: _includeSpectrum,
              onChanged: (val) => setState(() => _includeSpectrum = val),
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Embed Metadata Headers & Geolocation', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              subtitle: Text('Embeds Project, Site, Operator, and GPS tags',
                  style: TextStyle(fontSize: 11, color: HbkgColors.adaptiveTextSecondary(context))),
              value: _includeMetadata,
              onChanged: (val) => setState(() => _includeMetadata = val),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 4. FILENAME PREVIEW CARD
  // ==========================================
  Widget _buildFilenamePreviewCard(BuildContext context, String previewFileName, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.drive_file_rename_outline, size: 14, color: HbkgColors.greenLive),
              const SizedBox(width: 6),
              const Text('Standard File Naming Preview:',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 4),
          SelectableText(
            previewFileName,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: HbkgColors.greenLive,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Format: [Prefix]_[Type]_[Project]_[Location]_[Timestamp].[Ext]',
            style: TextStyle(fontSize: 10, color: HbkgColors.adaptiveTextSecondary(context)),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 5. ACTION BUTTONS
  // ==========================================
  Widget _buildActionButtons(
      BuildContext context, SessionManager sessionManager, AppState appState, int rowCount) {
    final canExport = rowCount > 0 || appState.isDemo;

    return Row(
      children: [
        // Export to Device Storage
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: _isExporting
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.file_download_outlined, size: 18),
            label: Text(_isExporting ? 'Exporting...' : 'Save File',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
            onPressed: canExport && !_isExporting
                ? () => _performExportAction(
                      sessionManager: sessionManager,
                      appState: appState,
                      andShare: false,
                    )
                : null,
          ),
        ),
        const SizedBox(width: 10),

        // Export and Share via Native Android Share Sheet
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              backgroundColor: Theme.of(context).colorScheme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: _isExporting
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.share, size: 18),
            label: const Text('Export & Share',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
            onPressed: canExport && !_isExporting
                ? () => _performExportAction(
                      sessionManager: sessionManager,
                      appState: appState,
                      andShare: true,
                    )
                : null,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // 6. SUCCESS BANNER & SHARE ACTION
  // ==========================================
  Widget _buildSuccessBanner(BuildContext context, String fullPath, bool isDark) {
    return Card(
      color: HbkgColors.greenDark.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: HbkgColors.greenDark, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle, color: HbkgColors.greenLive, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Export Saved Successfully!',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                  ),
                  icon: const Icon(Icons.share, size: 14),
                  label: const Text('Share', style: TextStyle(fontSize: 11)),
                  onPressed: () => ExportService.shareFile(
                    filePath: fullPath,
                    subject: 'HBKG Acoustic Report ($_selectedFormat)',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SelectableText(
              'Path: $fullPath',
              style: TextStyle(fontSize: 10.5, color: HbkgColors.adaptiveTextSecondary(context)),
            ),
          ],
        ),
      ),
    );
  }
}
