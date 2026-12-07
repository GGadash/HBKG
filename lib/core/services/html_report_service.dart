import 'dart:convert';
import 'dart:math';
import 'package:path/path.dart' as p;
import '../app_state.dart';
import '../models/acoustic_annotation.dart';
import '../models/marker_model.dart';
import '../models/time_history_models.dart';

/// Service responsible for generating publication-quality, interactive HTML acoustic reports
/// conforming to IEC 61672 and ISO 1996 event standards.
class HtmlReportService {
  /// Generates the standalone Acoustic Event Marker HTML Report
  static String generateMarkerHtmlReport({
    required AppState appState,
    required List<AcousticMarker> markers,
    required String measurementDisplayName,
    DateTime? startTime,
    double? totalDurationSeconds,
  }) {
    final now = DateTime.now();
    final instrumentModel = appState.deviceInfo.model.isNotEmpty ? appState.deviceInfo.model : 'HBK 2255';
    final serialNumber = appState.deviceInfo.serialNumber.isNotEmpty ? appState.deviceInfo.serialNumber : '2255-100868';
    final measId = measurementDisplayName.isNotEmpty ? measurementDisplayName : 'Session_${now.millisecondsSinceEpoch}';

    // Timing
    final effectiveStart = startTime ?? (markers.isNotEmpty ? markers.first.startTimestamp : now);
    final durationSec = totalDurationSeconds ??
        (markers.isNotEmpty
            ? markers.map((m) => (m.measurementStartOffsetSeconds ?? 0) + (m.duration.inMilliseconds / 1000.0)).fold<double>(0.0, max)
            : 0.0);
    final safeSpan = max(1.0, durationSec > 0 ? durationSec : 10.0);

    final localStartStr = _formatLocalDateTime(effectiveStart);
    final utcStartStr = effectiveStart.toUtc().toIso8601String();

    // Table rows
    final tableBuffer = StringBuffer();
    double totalMarkedSec = 0.0;
    double totalExcludeSec = 0.0;

    for (final m in markers) {
      final durSec = m.duration.inMilliseconds / 1000.0;
      final offsetSec = m.measurementStartOffsetSeconds ?? 0.0;
      totalMarkedSec += durSec;
      if (m.category == MarkerCategory.exclude) {
        totalExcludeSec += durSec;
      }

      final pct = safeSpan > 0 ? ((durSec / safeSpan) * 100.0).toStringAsFixed(1) : '0.0';
      final markerLocalStart = effectiveStart.add(Duration(milliseconds: (offsetSec * 1000).toInt()));
      final markerLocalEnd = markerLocalStart.add(m.duration);

      final markerCode = m.category.shortCode;
      final markerLabel = m.label.isNotEmpty ? m.label : m.category.defaultLabel.split(': ').last;
      final barClass = 'bar-${m.category.name}';
      final isExclude = m.category == MarkerCategory.exclude;

      tableBuffer.writeln('''
            <tr ${isExclude ? 'style="background-color: rgba(220, 38, 38, 0.08);"' : ''}>
              <td><span class="chip $barClass">$markerCode</span></td>
              <td><strong>${_escapeHtml(markerLabel)}</strong></td>
              <td>+${offsetSec.toStringAsFixed(3)} s</td>
              <td>${durSec.toStringAsFixed(3)} s</td>
              <td><strong>$pct%</strong></td>
              <td>${_formatLocalDateTime(markerLocalStart)}</td>
              <td>${_formatLocalDateTime(markerLocalEnd)}</td>
              <td><code>${markerLocalStart.toUtc().toIso8601String()}</code></td>
              <td><code>${markerLocalEnd.toUtc().toIso8601String()}</code></td>
            </tr>''');
    }

    final totalExcludePct = safeSpan > 0 ? ((totalExcludeSec / safeSpan) * 100.0).toStringAsFixed(1) : '0.0';

    // Markers on lanes (Lanes ordered: M4 Top to M1 Bottom)
    // Lane 4: Exclude (m4)
    // Lane 3: Background (m3)
    // Lane 2: Residual (m2)
    // Lane 1: Ambient (m1)
    final m4Bars = _buildLaneBarsHtml(markers.where((m) => m.category == MarkerCategory.exclude).toList(), safeSpan, 'bar-exclude', 'M4');
    final m3Bars = _buildLaneBarsHtml(markers.where((m) => m.category == MarkerCategory.m3).toList(), safeSpan, 'bar-m3', 'M3');
    final m2Bars = _buildLaneBarsHtml(markers.where((m) => m.category == MarkerCategory.m2).toList(), safeSpan, 'bar-m2', 'M2');
    final m1Bars = _buildLaneBarsHtml(markers.where((m) => m.category == MarkerCategory.m1).toList(), safeSpan, 'bar-m1', 'M1');

    return '''<!DOCTYPE html>
<html lang="en" data-theme="dark">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>HBKG Acoustic Event Marker Report - ${_escapeHtml(measId)}</title>
  <style>
    :root[data-theme="dark"] {
      --bg-primary: #0F172A;
      --bg-secondary: #1E293B;
      --bg-card: #1E293B;
      --bg-hover: #334155;
      --border-color: #334155;
      --text-primary: #F8FAFC;
      --text-secondary: #94A3B8;
      --text-muted: #64748B;
      
      --color-m1: #EAB308; /* Yellow */
      --color-m2: #2563EB; /* Blue */
      --color-m3: #16A34A; /* Green */
      --color-exclude: #DC2626; /* Red */
      
      --timeline-track: #0B132B;
      --grid-major: rgba(255, 255, 255, 0.14);
      --grid-minor: rgba(255, 255, 255, 0.035);
      --table-stripe: rgba(255, 255, 255, 0.02);
      --shadow: 0 4px 16px rgba(0, 0, 0, 0.4);
    }

    :root[data-theme="light"] {
      --bg-primary: #F8FAFC;
      --bg-secondary: #FFFFFF;
      --bg-card: #FFFFFF;
      --bg-hover: #F1F5F9;
      --border-color: #E2E8F0;
      --text-primary: #0F172A;
      --text-secondary: #475569;
      --text-muted: #94A3B8;
      
      --color-m1: #CA8A04; /* Yellow */
      --color-m2: #1D4ED8; /* Blue */
      --color-m3: #15803D; /* Green */
      --color-exclude: #B91C1C; /* Red */
      
      --timeline-track: #F8FAFC;
      --grid-major: rgba(0, 0, 0, 0.12);
      --grid-minor: rgba(0, 0, 0, 0.035);
      --table-stripe: rgba(0, 0, 0, 0.02);
      --shadow: 0 4px 12px rgba(0, 0, 0, 0.05);
    }

    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
      background-color: var(--bg-primary);
      color: var(--text-primary);
      line-height: 1.45;
      padding: 20px;
      transition: background-color 0.2s ease, color 0.2s ease;
    }

    .container { max-width: 1240px; margin: 0 auto; }

    /* Top Nav / Actions */
    .top-bar {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 16px;
      padding-bottom: 12px;
      border-bottom: 1px solid var(--border-color);
    }
    .brand-title { display: flex; align-items: center; gap: 10px; }
    .brand-badge {
      background: linear-gradient(135deg, #10B981, #059669);
      color: white;
      font-weight: 800;
      font-size: 12px;
      padding: 3px 8px;
      border-radius: 5px;
    }
    .theme-toggle-btn {
      background: var(--bg-secondary);
      border: 1px solid var(--border-color);
      color: var(--text-primary);
      padding: 6px 12px;
      border-radius: 6px;
      cursor: pointer;
      font-size: 12px;
      font-weight: 600;
      display: flex;
      align-items: center;
      gap: 6px;
      transition: all 0.15s ease;
    }
    .theme-toggle-btn:hover { background: var(--bg-hover); }

    /* Smaller Contrast Button */
    .small-btn {
      padding: 3px 8px;
      font-size: 10.5px;
      gap: 4px;
      line-height: 1.2;
    }
    .small-btn.active {
      background: var(--bg-hover);
      border-color: var(--text-muted);
    }

    /* High-Contrast Monochrome Text Mode */
    [data-contrast="high"] .lane-label,
    [data-contrast="high"] .profile-val,
    [data-contrast="high"] .profile-label,
    [data-contrast="high"] .card-title,
    [data-contrast="high"] table th,
    [data-contrast="high"] table td,
    [data-contrast="high"] .time-tick,
    [data-contrast="high"] .brand-title h1,
    [data-contrast="high"] .brand-title p {
      color: #FFFFFF !important;
    }

    /* Light Mode + High Contrast: Print-Friendly Using Black-Only Ink */
    [data-theme="light"][data-contrast="high"] {
      --bg-primary: #FFFFFF;
      --bg-secondary: #FFFFFF;
      --bg-card: #FFFFFF;
      --border-color: #000000;
      --timeline-track: #FFFFFF;
      --table-stripe: transparent;
      --grid-major: rgba(0, 0, 0, 0.25);
      --grid-minor: rgba(0, 0, 0, 0.08);
      --shadow: none;
    }

    [data-theme="light"][data-contrast="high"] .lane-label,
    [data-theme="light"][data-contrast="high"] .profile-val,
    [data-theme="light"][data-contrast="high"] .profile-label,
    [data-theme="light"][data-contrast="high"] .card-title,
    [data-theme="light"][data-contrast="high"] table th,
    [data-theme="light"][data-contrast="high"] table td,
    [data-theme="light"][data-contrast="high"] .time-tick,
    [data-theme="light"][data-contrast="high"] .brand-title h1,
    [data-theme="light"][data-contrast="high"] .brand-title p,
    [data-theme="light"][data-contrast="high"] .info-callout,
    [data-theme="light"][data-contrast="high"] footer div {
      color: #000000 !important;
    }

    [data-theme="light"][data-contrast="high"] table,
    [data-theme="light"][data-contrast="high"] th,
    [data-theme="light"][data-contrast="high"] td,
    [data-theme="light"][data-contrast="high"] .card,
    [data-theme="light"][data-contrast="high"] .timeline-container,
    [data-theme="light"][data-contrast="high"] .profile-item,
    [data-theme="light"][data-contrast="high"] .info-callout,
    [data-theme="light"][data-contrast="high"] footer {
      border-color: #000000 !important;
    }

    [data-theme="light"][data-contrast="high"] .time-axis {
      border-top-color: #000000 !important;
    }
    [data-theme="light"][data-contrast="high"] .time-tick::before {
      background: #000000 !important;
    }

    /* Info Callout */
    .info-callout {
      background: var(--bg-secondary);
      border-left: 3px solid var(--color-m2);
      border-radius: 0 6px 6px 0;
      padding: 8px 12px;
      margin-bottom: 16px;
      font-size: 11.5px;
      color: var(--text-secondary);
      line-height: 1.5;
    }

    /* Cards */
    .card {
      background: var(--bg-card);
      border: 1px solid var(--border-color);
      border-radius: 10px;
      padding: 16px;
      margin-bottom: 16px;
      box-shadow: var(--shadow);
    }
    .card-header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 12px;
      flex-wrap: wrap;
      gap: 8px;
    }
    .card-title {
      font-size: 14px;
      font-weight: 700;
      display: flex;
      align-items: center;
      gap: 6px;
    }

    /* Compact Profile Grid */
    .profile-grid {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
      gap: 8px;
    }
    .profile-item {
      background: var(--bg-primary);
      padding: 6px 10px;
      border-radius: 6px;
      border: 1px solid var(--border-color);
    }
    .profile-label {
      font-size: 10px;
      text-transform: uppercase;
      letter-spacing: 0.4px;
      color: var(--text-muted);
      margin-bottom: 2px;
    }
    .profile-val {
      font-size: 12.5px;
      font-weight: 600;
      color: var(--text-primary);
      white-space: nowrap;
      overflow: hidden;
      text-overflow: ellipsis;
    }

    /* Timeline Toolbar & Grid Controls */
    .timeline-toolbar {
      display: flex;
      justify-content: space-between;
      align-items: center;
      flex-wrap: wrap;
      gap: 10px;
      margin-bottom: 10px;
      font-size: 11.5px;
    }
    .grid-ctrl-group {
      display: flex;
      align-items: center;
      gap: 6px;
    }
    .pill-btn-group {
      display: inline-flex;
      background: var(--bg-primary);
      padding: 2px;
      border-radius: 6px;
      border: 1px solid var(--border-color);
    }
    .pill-btn {
      background: transparent;
      border: none;
      color: var(--text-secondary);
      font-size: 11px;
      font-weight: 600;
      padding: 3px 8px;
      border-radius: 4px;
      cursor: pointer;
      transition: all 0.15s ease;
    }
    .pill-btn.active {
      background: var(--color-m2);
      color: white;
      box-shadow: 0 1px 3px rgba(0,0,0,0.2);
    }
    .pill-btn:hover:not(.active) {
      color: var(--text-primary);
      background: var(--bg-hover);
    }

    /* Timeline Graphics */
    .timeline-container {
      position: relative;
      background: var(--timeline-track);
      border-radius: 8px;
      padding: 12px 16px 36px 110px;
      border: 1px solid var(--border-color);
      overflow: hidden;
    }
    .grid-canvas {
      position: absolute;
      top: 0;
      left: 110px;
      right: 16px;
      bottom: 28px;
      pointer-events: none;
    }
    .lane {
      position: relative;
      height: 22px;
      margin-bottom: 6px;
      border-bottom: 1px dashed var(--border-color);
      display: flex;
      align-items: center;
      z-index: 2;
    }
    .lane-label {
      position: absolute;
      left: -100px;
      width: 90px;
      font-size: 11px;
      font-weight: 700;
      color: var(--text-secondary);
      text-align: right;
      white-space: nowrap;
      overflow: hidden;
      text-overflow: ellipsis;
    }
    .marker-bar {
      position: absolute;
      height: 8px;
      border-radius: 4px;
      cursor: pointer;
      box-shadow: 0 1px 4px rgba(0,0,0,0.3);
      transition: transform 0.1s ease, filter 0.1s ease;
      z-index: 5;
    }
    .marker-bar:hover {
      transform: scaleY(1.5);
      filter: brightness(1.2);
      z-index: 10;
    }
    .bar-m1 { background-color: var(--color-m1); }
    .bar-m2 { background-color: var(--color-m2); }
    .bar-m3 { background-color: var(--color-m3); }
    .bar-exclude { background-color: var(--color-exclude); }

    /* Time Axis */
    .time-axis {
      position: absolute;
      bottom: 8px;
      left: 110px;
      right: 16px;
      height: 18px;
      border-top: 1px solid var(--text-muted);
      z-index: 3;
    }
    .time-tick {
      position: absolute;
      font-size: 9.5px;
      color: var(--text-muted);
      transform: translateX(-50%);
      white-space: nowrap;
      font-weight: 600;
    }
    .time-tick::before {
      content: '';
      position: absolute;
      top: -4px;
      left: 50%;
      width: 1px;
      height: 4px;
      background: var(--text-muted);
    }
    .time-tick-minor {
      position: absolute;
      transform: translateX(-50%);
    }
    .time-tick-minor::before {
      content: '';
      position: absolute;
      top: -2px;
      left: 50%;
      width: 1px;
      height: 2px;
      background: var(--text-muted);
      opacity: 0.5;
    }

    /* Table */
    .table-responsive {
      overflow-x: auto;
      border-radius: 6px;
      border: 1px solid var(--border-color);
    }
    table {
      width: 100%;
      border-collapse: collapse;
      text-align: left;
      font-size: 11.5px;
    }
    th {
      background: var(--bg-primary);
      padding: 8px 10px;
      font-weight: 700;
      color: var(--text-secondary);
      border-bottom: 2px solid var(--border-color);
      white-space: nowrap;
    }
    td {
      padding: 8px 10px;
      border-bottom: 1px solid var(--border-color);
      color: var(--text-primary);
      white-space: nowrap;
    }
    tr:nth-child(even) { background-color: var(--table-stripe); }
    tr:hover { background-color: var(--bg-hover); }

    .chip {
      display: inline-block;
      padding: 2px 7px;
      border-radius: 3px;
      font-size: 10.5px;
      font-weight: 800;
      color: white;
    }

    /* Hover Tooltip */
    .tooltip-box {
      position: fixed;
      display: none;
      background: var(--bg-secondary);
      border: 1px solid var(--border-color);
      box-shadow: 0 4px 16px rgba(0,0,0,0.3);
      padding: 6px 10px;
      border-radius: 6px;
      font-size: 11px;
      z-index: 100;
      pointer-events: none;
      line-height: 1.35;
    }
    /* Annotations Table */
    .report-table {
      width: 100%;
      border-collapse: collapse;
      font-size: 11.5px;
    }
    .report-table th, .report-table td {
      padding: 8px 10px;
      border-bottom: 1px solid var(--border-color);
      text-align: left;
    }
    .report-table tbody tr:hover {
      background: var(--bg-hover);
    }
    .annotation-pin {
      cursor: pointer;
      transition: transform 0.15s ease, filter 0.15s ease;
    }
    .annotation-pin:hover {
      transform: scale(1.35);
      filter: drop-shadow(0 2px 5px rgba(0,0,0,0.4));
    }
    /* Interactive Annotation Modal Backdrop & Dialog */
    .annot-modal-backdrop {
      display: none;
      position: fixed;
      inset: 0;
      background: rgba(0, 0, 0, 0.65);
      backdrop-filter: blur(4px);
      z-index: 1000;
      align-items: center;
      justify-content: center;
      padding: 16px;
    }
    .annot-modal-backdrop.visible {
      display: flex;
    }
    .annot-modal-card {
      background: var(--bg-primary);
      border: 1px solid var(--border-color);
      border-radius: 10px;
      max-width: 500px;
      width: 100%;
      box-shadow: 0 12px 32px rgba(0, 0, 0, 0.4);
      padding: 18px 20px;
      animation: annotFadeIn 0.18s ease-out;
    }
    @keyframes annotFadeIn {
      from { opacity: 0; transform: scale(0.95); }
      to { opacity: 1; transform: scale(1.0); }
    }
    .annot-modal-header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 12px;
      padding-bottom: 10px;
      border-bottom: 1px solid var(--border-color);
    }
    .annot-modal-badge {
      display: inline-flex;
      align-items: center;
      gap: 5px;
      padding: 3px 8px;
      border-radius: 4px;
      font-size: 11.5px;
      font-weight: 800;
      border: 1px solid;
    }
    .annot-modal-close {
      background: none;
      border: none;
      font-size: 20px;
      color: var(--text-muted);
      cursor: pointer;
      line-height: 1;
      padding: 2px 6px;
      border-radius: 4px;
    }
    .annot-modal-close:hover {
      color: var(--text-primary);
      background: var(--bg-hover);
    }
    .annot-modal-meta {
      display: grid;
      grid-template-columns: 1fr;
      gap: 6px;
      font-size: 11.5px;
      color: var(--text-secondary);
      background: var(--bg-secondary);
      padding: 10px 12px;
      border-radius: 6px;
      border: 1px solid var(--border-color);
      margin-bottom: 12px;
    }
    .annot-modal-meta strong {
      color: var(--text-primary);
    }
    .annot-modal-content-box {
      font-size: 12.5px;
      line-height: 1.5;
      background: var(--bg-hover);
      padding: 12px;
      border-radius: 6px;
      border: 1px solid var(--border-color);
      color: var(--text-primary);
      max-height: 180px;
      overflow-y: auto;
      white-space: pre-wrap;
      word-break: break-word;
    }
    .annot-modal-footer {
      display: flex;
      justify-content: flex-end;
      margin-top: 14px;
    }
  </style>
</head>
<body>
  <div class="container">
    <!-- Top Action Bar -->
    <div class="top-bar">
      <div class="brand-title">
        <span class="brand-badge">HBKG</span>
        <div>
          <h1 style="font-size: 16px; font-weight: 800;">Acoustic Event Marker Report</h1>
          <p style="font-size: 11px; color: var(--text-secondary);">ISO 1996 / IEC 61672 Field Noise Event Record</p>
        </div>
      </div>
      <div style="display: flex; align-items: center; gap: 8px;">
        <!-- Compact Color vs. Mono Text Toggle -->
        <button class="theme-toggle-btn small-btn" id="contrast-toggle-btn" onclick="toggleTextContrast()" title="Toggle Color vs. Monochrome Text">
          <span id="contrast-icon">🎨</span> <span id="contrast-text">Color</span>
        </button>
        <!-- Light / Dark Mode Button -->
        <button class="theme-toggle-btn" onclick="toggleTheme()">
          <span id="theme-icon">☀️</span> <span id="theme-text">Light Mode</span>
        </button>
      </div>
    </div>

    <!-- Info Note -->
    <div class="info-callout">
      ℹ️ <strong>Standard Category Presets & Custom Labels</strong>: By default, marker labels are <strong>Ambient</strong> (M1), <strong>Residual</strong> (M2), <strong>Background</strong> (M3), and <strong>Exclude</strong> (M4). All marker labels and event descriptions can be customized by the operator in HBKG settings or during measurement.
    </div>

    <!-- Measurement & Hardware Profile (Compact) -->
    <div class="card">
      <div class="card-header">
        <div class="card-title">📁 Measurement & Hardware Profile</div>
        <span style="font-size: 11px; color: var(--text-muted);">$localStartStr</span>
      </div>
      <div class="profile-grid">
        <div class="profile-item">
          <div class="profile-label">Instrument</div>
          <div class="profile-val">${_escapeHtml(instrumentModel)} (${_escapeHtml(serialNumber)})</div>
        </div>
        <div class="profile-item">
          <div class="profile-label">Measurement ID</div>
          <div class="profile-val">${_escapeHtml(measId)}</div>
        </div>
        <div class="profile-item">
          <div class="profile-label">Duration</div>
          <div class="profile-val">${durationSec.toStringAsFixed(3)} s (${_formatSeconds(durationSec)})</div>
        </div>
        <div class="profile-item">
          <div class="profile-label">Start Time (Local)</div>
          <div class="profile-val">$localStartStr</div>
        </div>
        <div class="profile-item">
          <div class="profile-label">Start Time (UTC / ISO)</div>
          <div class="profile-val">$utcStartStr</div>
        </div>
        <div class="profile-item">
          <div class="profile-label">Total Events</div>
          <div class="profile-val">${markers.length} Markers Logged</div>
        </div>
      </div>
    </div>

    <!-- Timeline Graphical Plot Card -->
    <div class="card">
      <div class="card-header">
        <div class="card-title">📊 Multi-Track Event Timeline</div>
        <span style="font-size: 11px; color: var(--text-secondary);">Ordered M4 (Top) to M1 (Bottom) • Narrow Precision Bars</span>
      </div>

      <!-- Interactive Grid Controls -->
      <div class="timeline-toolbar">
        <div class="grid-ctrl-group">
          <span style="font-weight: 600; color: var(--text-secondary);">Vertical Time Grid:</span>
          <div class="pill-btn-group">
            <button class="pill-btn active" id="btn-grid-majmin" onclick="setTimelineGrid('majmin')">Major + Minor</button>
            <button class="pill-btn" id="btn-grid-maj" onclick="setTimelineGrid('maj')">Major Only</button>
            <button class="pill-btn" id="btn-grid-off" onclick="setTimelineGrid('off')">Off</button>
          </div>
        </div>

        <div class="grid-ctrl-group">
          <span style="font-weight: 600; color: var(--text-secondary);">Scale Divisions:</span>
          <div class="pill-btn-group">
            <button class="pill-btn active" id="btn-div-2s" onclick="setTimeDivision('2s')">2s (Fine)</button>
            <button class="pill-btn" id="btn-div-12" onclick="setTimeDivision('12')">12 Divs</button>
            <button class="pill-btn" id="btn-div-5s" onclick="setTimeDivision('5s')">5s (Coarse)</button>
          </div>
        </div>
      </div>

      <div class="timeline-container">
        <!-- SVG Grid Canvas for dynamic vertical gridlines -->
        <svg class="grid-canvas" id="timeline-grid-svg" width="100%" height="100%"></svg>

        <!-- Lane 4: M4 (Exclude) at TOP -->
        <div class="lane">
          <div class="lane-label" style="color: var(--color-exclude);">M4: Exclude</div>
          $m4Bars
        </div>

        <!-- Lane 3: M3 (Background) -->
        <div class="lane">
          <div class="lane-label" style="color: var(--color-m3);">M3: Background</div>
          $m3Bars
        </div>

        <!-- Lane 2: M2 (Residual) -->
        <div class="lane">
          <div class="lane-label" style="color: var(--color-m2);">M2: Residual</div>
          $m2Bars
        </div>

        <!-- Lane 1: M1 (Ambient) at BOTTOM -->
        <div class="lane">
          <div class="lane-label" style="color: var(--color-m1);">M1: Ambient</div>
          $m1Bars
        </div>

        <!-- Horizontal Time Axis (rendered dynamically) -->
        <div class="time-axis" id="time-axis-container"></div>
      </div>
    </div>

    <!-- Marker Data Table Card (NO Category column; only Marker & Label) -->
    <div class="card">
      <div class="card-header">
        <div class="card-title">📋 Acoustic Event Records</div>
        <span style="font-size: 11px; color: var(--text-secondary);">Ordered by event timeline sequence</span>
      </div>

      <div class="table-responsive">
        <table>
          <thead>
            <tr>
              <th>Marker</th>
              <th>Label</th>
              <th>Offset (s)</th>
              <th>Duration (s)</th>
              <th>% of Total</th>
              <th>Start Time (Local)</th>
              <th>End Time (Local)</th>
              <th>Start Time (UTC / ISO 8601)</th>
              <th>End Time (UTC / ISO 8601)</th>
            </tr>
          </thead>
          <tbody>
$tableBuffer
          </tbody>
          <tfoot>
            <tr style="background: var(--bg-hover); font-weight: bold;">
              <td colspan="3">Total Marked Events Duration</td>
              <td>${totalMarkedSec.toStringAsFixed(3)} s</td>
              <td>---</td>
              <td colspan="4">Sum of all active marked acoustic intervals</td>
            </tr>
            <tr style="background: var(--bg-hover); font-weight: bold; color: var(--color-exclude);">
              <td colspan="3">Total Excluded Duration (Removed from residual Leq)</td>
              <td>${totalExcludeSec.toStringAsFixed(3)} s</td>
              <td>$totalExcludePct%</td>
              <td colspan="4">Isolated acoustic intervals flagged as Exclude (M4)</td>
            </tr>
          </tfoot>
        </table>
      </div>
    </div>

    <!-- Field Survey Annotations Table (if any recorded) -->
    ${(appState.allSessionAnnotations.isNotEmpty ? appState.allSessionAnnotations : appState.annotations).isNotEmpty ? '''
    <div class="card" style="margin-top: 16px;">
      <div style="display: flex; align-items: center; justify-content: space-between; margin-bottom: 12px;">
        <div style="display: flex; align-items: center; gap: 8px;">
          <span style="font-size: 16px;">📝</span>
          <h2 style="font-size: 14px; font-weight: 800; margin: 0;">Field Survey Annotations &amp; Observations</h2>
        </div>
        <span class="chip" style="background: rgba(16, 185, 129, 0.15); color: #10B981; border: 1px solid #10B981;">${(appState.allSessionAnnotations.isNotEmpty ? appState.allSessionAnnotations : appState.annotations).length} Notes Recorded</span>
      </div>
      <div style="overflow-x: auto;">
        <table class="data-table" style="width: 100%; border-collapse: collapse; font-size: 11.5px;">
          <thead>
            <tr style="background: var(--bg-hover); text-align: left;">
              <th style="padding: 8px 10px;">#</th>
              <th style="padding: 8px 10px;">Type</th>
              <th style="padding: 8px 10px;">Timeline Offset</th>
              <th style="padding: 8px 10px;">Local Time</th>
              <th style="padding: 8px 10px;">UTC Timestamp</th>
              <th style="padding: 8px 10px;">Geotag (GPS)</th>
              <th style="padding: 8px 10px;">Observation Content</th>
              <th style="padding: 8px 10px;">SLM Sync</th>
            </tr>
          </thead>
          <tbody>
            ${_buildAnnotationsTableRows((appState.allSessionAnnotations.isNotEmpty ? appState.allSessionAnnotations : appState.annotations), effectiveStart)}
          </tbody>
        </table>
      </div>
    </div>''' : ''}

    <!-- Footer Note -->
    <footer style="margin-top: 24px; padding: 16px 0; border-top: 1px solid var(--border-color); text-align: center; font-size: 11.5px; color: var(--text-muted); line-height: 1.6;">
      <div><strong>Report Generated by HBKG</strong> • Sound Level Meter Studio</div>
      <div>
        Project &amp; Documentation: 
        <a href="https://github.com/gadash/HBKG" target="_blank" rel="noopener noreferrer" style="color: var(--color-m2); text-decoration: none; font-weight: 600;">
          github.com/gadash/HBKG
        </a>
      </div>
      <div style="font-size: 10.5px; margin-top: 4px; color: var(--text-muted);">
        Open-Source Metrological Logging &amp; Acoustic Analysis Platform for Brüel &amp; Kjær / HBK 2255 and 2245 Sound Level Meters • Conforms to IEC 61672 &amp; ISO 1996 Event Specifications
      </div>
    </footer>
  </div>

  <div class="tooltip-box" id="tooltip"></div>

  <script>
    const TOTAL_SPAN = $safeSpan;
    let currentGridMode = 'majmin';
    let currentDivMode = '2s';
    let isContrastMode = false;

    function toggleTheme() {
      const html = document.documentElement;
      const current = html.getAttribute('data-theme');
      const next = current === 'dark' ? 'light' : 'dark';
      html.setAttribute('data-theme', next);
      document.getElementById('theme-icon').textContent = next === 'dark' ? '☀️' : '🌙';
      document.getElementById('theme-text').textContent = next === 'dark' ? 'Light Mode' : 'Dark Mode';
    }

    function toggleTextContrast() {
      isContrastMode = !isContrastMode;
      const html = document.documentElement;
      if (isContrastMode) {
        html.setAttribute('data-contrast', 'high');
        document.getElementById('contrast-icon').textContent = '🔲';
        document.getElementById('contrast-text').textContent = 'Mono';
        document.getElementById('contrast-toggle-btn').classList.add('active');
      } else {
        html.removeAttribute('data-contrast');
        document.getElementById('contrast-icon').textContent = '🎨';
        document.getElementById('contrast-text').textContent = 'Color';
        document.getElementById('contrast-toggle-btn').classList.remove('active');
      }
    }

    function showTip(evt, marker, label, time) {
      const tt = document.getElementById('tooltip');
      tt.innerHTML = `<strong>\${marker}: \${label}</strong><br><span style="color:var(--text-muted)">Duration:</span> \${time}`;
      tt.style.display = 'block';
      tt.style.left = (evt.clientX + 12) + 'px';
      tt.style.top = (evt.clientY + 12) + 'px';
    }

    function hideTip() {
      document.getElementById('tooltip').style.display = 'none';
    }

    function setTimelineGrid(mode) {
      currentGridMode = mode;
      document.getElementById('btn-grid-majmin').classList.toggle('active', mode === 'majmin');
      document.getElementById('btn-grid-maj').classList.toggle('active', mode === 'maj');
      document.getElementById('btn-grid-off').classList.toggle('active', mode === 'off');
      renderTimelineGrid();
    }

    function setTimeDivision(div) {
      currentDivMode = div;
      document.getElementById('btn-div-2s').classList.toggle('active', div === '2s');
      document.getElementById('btn-div-12').classList.toggle('active', div === '12');
      document.getElementById('btn-div-5s').classList.toggle('active', div === '5s');
      renderTimelineGrid();
    }

    function formatTimeLabel(sec) {
      const s = Math.floor(sec);
      const m = Math.floor(s / 60);
      const remS = s % 60;
      const frac = sec - s;
      const fracStr = frac > 0.05 ? '.' + Math.round(frac * 10) : '';
      return `\${String(m).padStart(2, '0')}:\${String(remS).padStart(2, '0')}\${fracStr}`;
    }

    function renderTimelineGrid() {
      const svg = document.getElementById('timeline-grid-svg');
      const axis = document.getElementById('time-axis-container');
      svg.innerHTML = '';
      axis.innerHTML = '';

      let majorStep = 2.0;
      let minorStep = 1.0;

      if (currentDivMode === '2s') {
        majorStep = 2.0;
        minorStep = 1.0;
      } else if (currentDivMode === '12') {
        majorStep = TOTAL_SPAN / 12.0;
        minorStep = majorStep / 2.0;
      } else if (currentDivMode === '5s') {
        majorStep = 5.0;
        minorStep = 1.0;
      }

      if (currentGridMode === 'majmin') {
        for (let t = minorStep; t < TOTAL_SPAN; t += minorStep) {
          const isNearMajor = Math.abs(t % majorStep) < 0.05 || Math.abs((t % majorStep) - majorStep) < 0.05;
          if (!isNearMajor) {
            const pct = (t / TOTAL_SPAN) * 100;
            const line = document.createElementNS('http://www.w3.org/2000/svg', 'line');
            line.setAttribute('x1', pct + '%');
            line.setAttribute('y1', '0');
            line.setAttribute('x2', pct + '%');
            line.setAttribute('y2', '100%');
            line.setAttribute('stroke', 'var(--grid-minor)');
            line.setAttribute('stroke-width', '0.6');
            svg.appendChild(line);

            const tick = document.createElement('div');
            tick.className = 'time-tick-minor';
            tick.style.left = pct + '%';
            axis.appendChild(tick);
          }
        }
      }

      if (currentGridMode !== 'off') {
        for (let t = 0; t <= TOTAL_SPAN + 0.05; t += majorStep) {
          const clampedT = Math.min(TOTAL_SPAN, t);
          const pct = (clampedT / TOTAL_SPAN) * 100;

          if (pct > 0 && pct < 100) {
            const line = document.createElementNS('http://www.w3.org/2000/svg', 'line');
            line.setAttribute('x1', pct + '%');
            line.setAttribute('y1', '0');
            line.setAttribute('x2', pct + '%');
            line.setAttribute('y2', '100%');
            line.setAttribute('stroke', 'var(--grid-major)');
            line.setAttribute('stroke-width', '1');
            svg.appendChild(line);
          }

          const tick = document.createElement('div');
          tick.className = 'time-tick';
          tick.style.left = pct + '%';
          tick.textContent = formatTimeLabel(clampedT);
          axis.appendChild(tick);
        }
      } else {
        const t0 = document.createElement('div');
        t0.className = 'time-tick';
        t0.style.left = '0%';
        t0.textContent = '00:00';
        axis.appendChild(t0);

        const tEnd = document.createElement('div');
        tEnd.className = 'time-tick';
        tEnd.style.left = '100%';
        tEnd.textContent = formatTimeLabel(TOTAL_SPAN);
        axis.appendChild(tEnd);
      }
    }

    window.addEventListener('DOMContentLoaded', () => {
      renderTimelineGrid();
    });
  </script>
</body>
</html>''';
  }

  /// Generates the standalone Time History & Marker Visual HTML Report
  static String generateTimeHistoryPlotHtmlReport({
    required AppState appState,
    required List<TimeHistoryPoint> points,
    required String measurementDisplayName,
    List<AcousticMarker>? markers,
    Set<String>? activeTotalSlmChannels,
    Set<String>? activeTotalCalcChannels,
    Set<String>? activeLiveChannels,
    LoggingTimeInterval? interval,
    DateTime? startTime,
    bool exportMediaFiles = true,
    String? mediaSubfolderName,
  }) {
    final now = DateTime.now();
    final effectiveMarkers = markers ?? appState.markerEngine.markers;
    final effectiveTotalSlm = activeTotalSlmChannels ?? {'LAeq'};
    final effectiveTotalCalc = activeTotalCalcChannels ??
        (appState.timeHistoryBuffer.calculatedCumulativeLaeq != null &&
                appState.timeHistoryBuffer.calculatedCumulativeLaeq! > 0
            ? {'LAeq'}
            : <String>{});
    final effectiveLive = activeLiveChannels ?? {'LAF', 'LCpeak'};

    final instrumentModel = appState.deviceInfo.model.isNotEmpty ? appState.deviceInfo.model : 'HBK 2255';
    final serialNumber = appState.deviceInfo.serialNumber.isNotEmpty ? appState.deviceInfo.serialNumber : '2255-100868';
    final measId = measurementDisplayName.isNotEmpty ? measurementDisplayName : 'Session_${now.millisecondsSinceEpoch}';

    final effectiveStart = startTime ?? (points.isNotEmpty ? points.first.deviceTimestamp : now);
    final totalSpan = points.isNotEmpty ? max(1.0, points.last.elapsedSeconds - points.first.elapsedSeconds) : 10.0;

    // Acoustic Metrics
    final bool isHardwareMeasuring = appState.isMeasuring || appState.isPaused || appState.isResultMeasured;
    final live = appState.liveData;
    final buffer = appState.timeHistoryBuffer;

    // SLM Cumulative LAeq (Hardware only - strictly from hardware SLM or logged cumulative data)
    double? slmCumulativeLaeq;
    if (points.any((p) => p.cumulativeLaeq != null && p.cumulativeLaeq! > 0 && p.cumulativeLaeq! > -32000)) {
      slmCumulativeLaeq = points.lastWhere((p) => p.cumulativeLaeq != null && p.cumulativeLaeq! > 0 && p.cumulativeLaeq! > -32000).cumulativeLaeq;
    } else if (isHardwareMeasuring) {
      final v = live?.laeq ?? appState.demoData.laeq;
      if (v > 0 && v > -32000) slmCumulativeLaeq = v;
    }

    // App Calculated Cumulative LAeq (from internal energy integration)
    final double? calcCumulativeLaeq = (buffer.calculatedCumulativeLaeq != null &&
            buffer.calculatedCumulativeLaeq! > 0 &&
            buffer.calculatedCumulativeLaeq! > -32000)
        ? buffer.calculatedCumulativeLaeq
        : null;

    final hasTotalSlm = effectiveTotalSlm.contains('LAeq') && slmCumulativeLaeq != null;
    final hasTotalCalc = effectiveTotalCalc.contains('LAeq') && calcCumulativeLaeq != null;

    // Primary summary LAeq displayed in Noise Metrics Summary Bar
    final double? primaryLaeq = hasTotalSlm ? slmCumulativeLaeq : (hasTotalCalc ? calcCumulativeLaeq : null);
    final laeqStr = primaryLaeq != null ? primaryLaeq.toStringAsFixed(1) : '---';

    double maxLaf = -999.0;
    double maxLas = -999.0;
    double maxLai = -999.0;
    double maxLcpeak = -999.0;

    for (final p in points) {
      if (p.laf > -300 && p.laf > maxLaf) maxLaf = p.laf;
      if (p.las > -300 && p.las > maxLas) maxLas = p.las;
      if (p.lai > -300 && p.lai > maxLai) maxLai = p.lai;
      if (p.lcpeak > -300 && p.lcpeak > maxLcpeak) maxLcpeak = p.lcpeak;
    }

    final lafStr = maxLaf > -300 ? maxLaf.toStringAsFixed(1) : '---';
    final lasStr = maxLas > -300 ? maxLas.toStringAsFixed(1) : '---';
    final laiStr = maxLai > -300 ? maxLai.toStringAsFixed(1) : '---';
    final lcpeakStr = maxLcpeak > -300 ? maxLcpeak.toStringAsFixed(1) : '---';

    // Exclude duration
    double totalExcludeSec = 0.0;
    for (final m in effectiveMarkers) {
      if (m.category == MarkerCategory.exclude) {
        totalExcludeSec += m.duration.inMilliseconds / 1000.0;
      }
    }
    final excludePct = totalSpan > 0 ? ((totalExcludeSec / totalSpan) * 100.0).toStringAsFixed(1) : '0.0';

    // SVG Geometry Mapping:
    // X: 55 to 980 (Width: 925 px)
    // Y: 40 (90 dB) to 340 (30 dB) (Height: 300 px, 5 px/dB)
    const double xStart = 55.0;
    const double xEnd = 980.0;
    const double xWidth = xEnd - xStart;
    const double yBottom = 340.0;

    double mapX(double elapsed) {
      final clamped = elapsed.clamp(0.0, totalSpan);
      return xStart + (clamped / totalSpan) * xWidth;
    }

    double mapY(double db) {
      final clamped = db.clamp(30.0, 90.0);
      return yBottom - (clamped - 30.0) * 5.0;
    }

    // Generate Polyline points for curves
    final laeqPointsBuf = StringBuffer();
    final lafPointsBuf = StringBuffer();
    final lasPointsBuf = StringBuffer();
    final laiPointsBuf = StringBuffer();
    final lcpeakPointsBuf = StringBuffer();

    // Downsample if points exceed 500 for lightweight SVG rendering
    final step = max(1, points.length ~/ 400);
    for (int i = 0; i < points.length; i += step) {
      final p = points[i];
      final x = mapX(p.elapsedSeconds).toStringAsFixed(1);

      if (p.cumulativeLaeq != null && p.cumulativeLaeq! > 0) {
        laeqPointsBuf.write('$x,${mapY(p.cumulativeLaeq!).toStringAsFixed(1)} ');
      } else if (p.laeqShort > 0) {
        laeqPointsBuf.write('$x,${mapY(p.laeqShort).toStringAsFixed(1)} ');
      }

      if (p.laf > -300) {
        lafPointsBuf.write('$x,${mapY(p.laf).toStringAsFixed(1)} ');
      }
      if (p.las > -300) {
        lasPointsBuf.write('$x,${mapY(p.las).toStringAsFixed(1)} ');
      }
      if (p.lai > -300) {
        laiPointsBuf.write('$x,${mapY(p.lai).toStringAsFixed(1)} ');
      }
      if (p.lcpeak > -300) {
        lcpeakPointsBuf.write('$x,${mapY(p.lcpeak).toStringAsFixed(1)} ');
      }
    }

    // Ensure last point is included
    if (points.isNotEmpty && (points.length - 1) % step != 0) {
      final p = points.last;
      final x = mapX(p.elapsedSeconds).toStringAsFixed(1);
      if (p.cumulativeLaeq != null && p.cumulativeLaeq! > 0) {
        laeqPointsBuf.write('$x,${mapY(p.cumulativeLaeq!).toStringAsFixed(1)} ');
      }
      if (p.laf > -300) lafPointsBuf.write('$x,${mapY(p.laf).toStringAsFixed(1)} ');
      if (p.las > -300) lasPointsBuf.write('$x,${mapY(p.las).toStringAsFixed(1)} ');
      if (p.lai > -300) laiPointsBuf.write('$x,${mapY(p.lai).toStringAsFixed(1)} ');
      if (p.lcpeak > -300) lcpeakPointsBuf.write('$x,${mapY(p.lcpeak).toStringAsFixed(1)} ');
    }

    // Markers SVG elements
    final areaMarkersBuf = StringBuffer();
    final topMarkersBuf = StringBuffer();
    final bottomMarkersBuf = StringBuffer();

    for (int i = 0; i < effectiveMarkers.length; i++) {
      final m = effectiveMarkers[i];
      final startSec = m.measurementStartOffsetSeconds ?? 0.0;
      final durSec = m.duration.inMilliseconds / 1000.0;
      final x = mapX(startSec);
      final w = max(2.5, (durSec / totalSpan) * xWidth);
      final catName = m.category.name;
      final shortCode = m.category.shortCode;
      final label = m.label.isNotEmpty ? m.label : m.category.defaultLabel.split(': ').last;
      final mId = 'm${i + 1}';

      // Full Area
      areaMarkersBuf.writeln('''
            <g id="marker-area-$mId">
              <rect x="${x.toStringAsFixed(1)}" y="40" width="${w.toStringAsFixed(1)}" height="300" fill="var(--color-$catName)" fill-opacity="0.18" stroke="var(--color-$catName)" stroke-width="1.2" stroke-dasharray="3 3" rx="2" />
              <text x="${(x + 4).toStringAsFixed(1)}" y="55" font-size="10" font-weight="700" fill="var(--color-$catName)">$shortCode: ${_escapeHtml(label)}</text>
            </g>''');

      // Top Line: Dedicated 4-lane layout (M4 top, M3, M2, M1 bottom)
      final double topLaneY;
      switch (m.category) {
        case MarkerCategory.exclude:
          topLaneY = 15.0;
          break;
        case MarkerCategory.m3:
          topLaneY = 19.5;
          break;
        case MarkerCategory.m2:
          topLaneY = 24.0;
          break;
        case MarkerCategory.m1:
          topLaneY = 28.5;
          break;
      }

      topMarkersBuf.writeln('''
            <rect id="marker-top-$mId" x="${x.toStringAsFixed(1)}" y="${topLaneY.toStringAsFixed(1)}" width="${w.toStringAsFixed(1)}" height="3.8" rx="1.5" fill="var(--color-$catName)" fill-opacity="0.9" stroke="rgba(0,0,0,0.3)" stroke-width="0.5"
                  onmouseenter="showTip(event, '$shortCode', '${_escapeHtml(label)}', '${startSec.toStringAsFixed(1)}s - ${(startSec + durSec).toStringAsFixed(1)}s (${durSec.toStringAsFixed(1)}s)')" onmouseleave="hideTip()" />''');

      // Bottom Line: Dedicated 4-lane layout (M4 top, M3, M2, M1 bottom)
      final double bottomLaneY;
      switch (m.category) {
        case MarkerCategory.exclude:
          bottomLaneY = 343.0;
          break;
        case MarkerCategory.m3:
          bottomLaneY = 347.5;
          break;
        case MarkerCategory.m2:
          bottomLaneY = 352.0;
          break;
        case MarkerCategory.m1:
          bottomLaneY = 356.5;
          break;
      }

      bottomMarkersBuf.writeln('''
            <rect id="marker-bottom-$mId" x="${x.toStringAsFixed(1)}" y="${bottomLaneY.toStringAsFixed(1)}" width="${w.toStringAsFixed(1)}" height="3.8" rx="1.5" fill="var(--color-$catName)" fill-opacity="0.9" stroke="rgba(0,0,0,0.3)" stroke-width="0.5"
                  onmouseenter="showTip(event, '$shortCode', '${_escapeHtml(label)}', '${startSec.toStringAsFixed(1)}s - ${(startSec + durSec).toStringAsFixed(1)}s (${durSec.toStringAsFixed(1)}s)')" onmouseleave="hideTip()" />''');
    }

    // Field Survey Annotations SVG Pins & Interactive JSON Payload
    final annotationsTopBuf = StringBuffer();
    final annotationsBottomBuf = StringBuffer();
    final annotations = appState.allSessionAnnotations.isNotEmpty ? appState.allSessionAnnotations : appState.annotations;

    final annotationsJsonList = <Map<String, dynamic>>[];

    for (final a in annotations) {
      final double annotSec;
      if (a.elapsedSeconds != null) {
        annotSec = a.elapsedSeconds!;
      } else if (points.isNotEmpty) {
        annotSec = max(0.0, a.deviceTimestamp.difference(points.first.deviceTimestamp).inMilliseconds / 1000.0);
      } else {
        annotSec = 0.0;
      }

      final mediaFileBase = a.mediaFilePath != null ? p.basename(a.mediaFilePath!) : null;
      final relativeMediaPath = (exportMediaFiles && mediaSubfolderName != null && mediaFileBase != null)
          ? '$mediaSubfolderName/$mediaFileBase'
          : null;

      annotationsJsonList.add({
        'index': a.index,
        'type': a.type.label,
        'typeName': a.type.name,
        'emoji': a.type.emoji,
        'color': a.type.colorHex,
        'offsetSec': annotSec,
        'offsetFormatted': a.formattedOffset,
        'localTime': _formatLocalDateTime(a.deviceTimestamp),
        'utcTime': a.utcTimestamp.toIso8601String().split('.').first,
        'gps': a.hasCoordinates ? a.gpsFormatted : null,
        'lat': a.latitude,
        'lon': a.longitude,
        'text': a.text,
        'mediaRelativePath': relativeMediaPath,
        'isExported': exportMediaFiles && relativeMediaPath != null,
        'hasMedia': a.mediaFilePath != null,
      });

      if (annotSec < 0.0 || annotSec > totalSpan) continue;

      final x = mapX(annotSec);
      final textEsc = _escapeHtml(a.text);
      final colorHex = a.type.colorHex;
      final svgIcon = _getSvgAnnotationIcon(a.type);

      annotationsTopBuf.writeln('''
            <g class="annotation-pin" transform="translate(${x.toStringAsFixed(1)}, 23.5)"
               onclick="openAnnotationModal(${a.index})"
               onmouseenter="showTip(event, '${a.type.emoji} #${a.index}', '${_escapeHtml(a.type.label)}', '$textEsc (+${annotSec.toStringAsFixed(1)}s)')" onmouseleave="hideTip()">
              <circle cx="0" cy="0" r="7.5" fill="$colorHex" stroke="#FFFFFF" stroke-width="1.3" />
              $svgIcon
            </g>''');

      annotationsBottomBuf.writeln('''
            <g class="annotation-pin" transform="translate(${x.toStringAsFixed(1)}, 351.5)"
               onclick="openAnnotationModal(${a.index})"
               onmouseenter="showTip(event, '${a.type.emoji} #${a.index}', '${_escapeHtml(a.type.label)}', '$textEsc (+${annotSec.toStringAsFixed(1)}s)')" onmouseleave="hideTip()">
              <circle cx="0" cy="0" r="7.5" fill="$colorHex" stroke="#FFFFFF" stroke-width="1.3" />
              $svgIcon
            </g>''');
    }

    final annotationsJsonStr = jsonEncode(annotationsJsonList);

    // Legend items

    final markerChipsBuf = StringBuffer();
    for (int i = 0; i < effectiveMarkers.length; i++) {
      final m = effectiveMarkers[i];
      final catName = m.category.name;
      final shortCode = m.category.shortCode;
      final label = m.label.isNotEmpty ? m.label : m.category.defaultLabel.split(': ').last;
      final mId = 'm${i + 1}';

      markerChipsBuf.writeln('''
          <button class="legend-chip-btn" id="chip-marker-$mId" onclick="toggleMarkerTrack('$mId')" title="Click to show/hide $shortCode: ${_escapeHtml(label)}">
            <span class="legend-chip-marker" style="background: var(--color-$catName);">$shortCode: ${_escapeHtml(label)}</span>
          </button>''');
    }

    return '''<!DOCTYPE html>
<html lang="en" data-theme="dark">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>HBKG Time History & Marker Visual Report - ${_escapeHtml(measId)}</title>
  <style>
    :root[data-theme="dark"] {
      --bg-primary: #0F172A;
      --bg-secondary: #1E293B;
      --bg-card: #1E293B;
      --bg-hover: #334155;
      --border-color: #334155;
      --text-primary: #F8FAFC;
      --text-secondary: #94A3B8;
      --text-muted: #64748B;
      
      /* Exact App Acoustic Trace Colors */
      --color-laeq: #EC4899;   /* Vivid Fuchsia-Pink */
      --color-laf: #F87171;    /* Coral Red */
      --color-las: #E11D48;    /* Rose Red */
      --color-lai: #DB2777;    /* Magenta Rose */
      --color-lcpeak: #F59E0B; /* Amber */
      
      /* Marker Palette */
      --color-m1: #EAB308;     /* Yellow */
      --color-m2: #2563EB;     /* Blue */
      --color-m3: #16A34A;     /* Green */
      --color-exclude: #DC2626; /* Red */

      --grid-major: rgba(255, 255, 255, 0.12);
      --grid-minor: rgba(255, 255, 255, 0.035);
      --plot-bg: #0B132B;
      --shadow: 0 4px 20px rgba(0, 0, 0, 0.4);
    }

    :root[data-theme="light"] {
      --bg-primary: #F8FAFC;
      --bg-secondary: #FFFFFF;
      --bg-card: #FFFFFF;
      --bg-hover: #F1F5F9;
      --border-color: #E2E8F0;
      --text-primary: #0F172A;
      --text-secondary: #475569;
      --text-muted: #94A3B8;

      /* Exact App Acoustic Trace Colors (Optimized for Light Background) */
      --color-laeq: #DB2777;   /* Deep Vivid Pink */
      --color-laf: #EF4444;    /* Vivid Red */
      --color-las: #BE123C;    /* Dark Rose */
      --color-lai: #9D174D;    /* Deep Magenta */
      --color-lcpeak: #D97706; /* Dark Amber */

      /* Marker Palette */
      --color-m1: #CA8A04;     /* M1 */
      --color-m2: #1D4ED8;     /* M2 */
      --color-m3: #15803D;     /* M3 */
      --color-exclude: #B91C1C; /* M4 */

      --grid-major: rgba(0, 0, 0, 0.11);
      --grid-minor: rgba(0, 0, 0, 0.035);
      --plot-bg: #FFFFFF;
      --shadow: 0 4px 16px rgba(0, 0, 0, 0.06);
    }

    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
      background-color: var(--bg-primary);
      color: var(--text-primary);
      line-height: 1.45;
      padding: 20px;
      transition: background-color 0.2s ease, color 0.2s ease;
    }
    .container { max-width: 1240px; margin: 0 auto; }

    /* Top Action Bar */
    .top-bar {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 16px;
      padding-bottom: 12px;
      border-bottom: 1px solid var(--border-color);
    }
    .brand-title { display: flex; align-items: center; gap: 10px; }
    .brand-badge {
      background: linear-gradient(135deg, #10B981, #059669);
      color: white;
      font-weight: 800;
      font-size: 12px;
      padding: 3px 8px;
      border-radius: 5px;
    }
    .theme-toggle-btn {
      background: var(--bg-secondary);
      border: 1px solid var(--border-color);
      color: var(--text-primary);
      padding: 6px 12px;
      border-radius: 6px;
      cursor: pointer;
      font-size: 12px;
      font-weight: 600;
      display: flex;
      align-items: center;
      gap: 6px;
      transition: all 0.15s ease;
    }
    .theme-toggle-btn:hover { background: var(--bg-hover); }

    /* Smaller Contrast Button */
    .small-btn {
      padding: 3px 8px;
      font-size: 10.5px;
      gap: 4px;
      line-height: 1.2;
    }
    .small-btn.active {
      background: var(--bg-hover);
      border-color: var(--text-muted);
    }

    /* High-Contrast Monochrome Text Mode */
    [data-contrast="high"] .metric-name,
    [data-contrast="high"] .metric-val,
    [data-contrast="high"] .metric-unit,
    [data-contrast="high"] .axis-label,
    [data-contrast="high"] .legend-item span,
    [data-contrast="high"] .brand-title h1,
    [data-contrast="high"] .brand-title p,
    [data-contrast="high"] .plot-toolbar span {
      color: #FFFFFF !important;
      fill: #FFFFFF !important;
    }

    /* Light Mode + High Contrast: Print-Friendly Using Black-Only Ink */
    [data-theme="light"][data-contrast="high"] {
      --bg-primary: #FFFFFF;
      --bg-secondary: #FFFFFF;
      --bg-card: #FFFFFF;
      --border-color: #000000;
      --plot-bg: #FFFFFF;
      --grid-major: rgba(0, 0, 0, 0.25);
      --grid-minor: rgba(0, 0, 0, 0.08);
      --shadow: none;
    }

    [data-theme="light"][data-contrast="high"] .metric-name,
    [data-theme="light"][data-contrast="high"] .metric-val,
    [data-theme="light"][data-contrast="high"] .metric-unit,
    [data-theme="light"][data-contrast="high"] .axis-label,
    [data-theme="light"][data-contrast="high"] .legend-item span,
    [data-theme="light"][data-contrast="high"] .brand-title h1,
    [data-theme="light"][data-contrast="high"] .brand-title p,
    [data-theme="light"][data-contrast="high"] .plot-toolbar span,
    [data-theme="light"][data-contrast="high"] footer div {
      color: #000000 !important;
      fill: #000000 !important;
    }

    [data-theme="light"][data-contrast="high"] .card,
    [data-theme="light"][data-contrast="high"] .chart-container,
    [data-theme="light"][data-contrast="high"] .metric-pill,
    [data-theme="light"][data-contrast="high"] .top-bar,
    [data-theme="light"][data-contrast="high"] .plot-toolbar,
    [data-theme="light"][data-contrast="high"] .legend-bar,
    [data-theme="light"][data-contrast="high"] footer {
      border-color: #000000 !important;
    }

    [data-theme="light"][data-contrast="high"] line[y1="340"][y2="340"] {
      stroke: #000000 !important;
    }

    /* Cards */
    .card {
      background: var(--bg-card);
      border: 1px solid var(--border-color);
      border-radius: 10px;
      padding: 16px;
      margin-bottom: 16px;
      box-shadow: var(--shadow);
    }

    /* Metric Tiles Bar - App Exact Parameter Labels */
    .metrics-bar {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(130px, 1fr));
      gap: 10px;
      margin-bottom: 16px;
    }
    .metric-pill {
      background: var(--bg-primary);
      border: 1px solid var(--border-color);
      padding: 8px 12px;
      border-radius: 6px;
      text-align: center;
    }
    .metric-name { font-size: 11.5px; color: var(--text-muted); font-weight: 700; letter-spacing: 0.2px; }
    .metric-val { font-size: 18px; font-weight: 800; margin-top: 2px; }
    .metric-unit { font-size: 10px; font-weight: 500; color: var(--text-muted); margin-left: 2px; }

    /* Interactive Plot Toolbar with Real-Time Customization Controls */
    .plot-toolbar {
      display: flex;
      justify-content: space-between;
      align-items: center;
      flex-wrap: wrap;
      gap: 10px;
      margin-bottom: 12px;
      padding-bottom: 10px;
      border-bottom: 1px solid var(--border-color);
      font-size: 11.5px;
    }
    .ctrl-section {
      display: flex;
      align-items: center;
      gap: 8px;
      flex-wrap: wrap;
    }
    .pill-btn-group {
      display: inline-flex;
      background: var(--bg-primary);
      padding: 2px;
      border-radius: 6px;
      border: 1px solid var(--border-color);
    }
    .pill-btn {
      background: transparent;
      border: none;
      color: var(--text-secondary);
      font-size: 11px;
      font-weight: 600;
      padding: 3px 8px;
      border-radius: 4px;
      cursor: pointer;
      transition: all 0.15s ease;
    }
    .pill-btn.active {
      background: var(--color-m2);
      color: white;
      box-shadow: 0 1px 3px rgba(0,0,0,0.2);
    }
    .pill-btn:hover:not(.active) {
      color: var(--text-primary);
      background: var(--bg-hover);
    }

    /* SVG Chart */
    .chart-container {
      position: relative;
      background: var(--plot-bg);
      border: 1px solid var(--border-color);
      border-radius: 8px;
      padding: 10px;
      user-select: none;
    }
    svg { width: 100%; height: 410px; display: block; overflow: visible; }
    .axis-label { font-size: 10px; fill: var(--text-muted); font-family: sans-serif; font-weight: 600; }

    /* Grouped Interactive Legend */
    .legend-bar {
      display: flex;
      flex-wrap: wrap;
      gap: 16px;
      align-items: center;
      margin-top: 14px;
      padding-top: 12px;
      border-top: 1px solid var(--border-color);
      font-size: 11.5px;
    }
    .legend-group {
      display: inline-flex;
      align-items: center;
      gap: 6px;
      flex-wrap: wrap;
    }
    .legend-group-title {
      font-size: 10px;
      font-weight: 800;
      color: var(--text-muted);
      letter-spacing: 0.3px;
      margin-right: 2px;
    }
    .legend-chip-btn {
      background: var(--bg-primary);
      border: 1px solid var(--border-color);
      color: var(--text-primary);
      padding: 3px 8px;
      border-radius: 5px;
      font-size: 11px;
      font-weight: 700;
      cursor: pointer;
      display: inline-flex;
      align-items: center;
      gap: 6px;
      transition: all 0.15s ease;
      user-select: none;
    }
    .legend-chip-btn:hover {
      background: var(--bg-hover);
    }
    .legend-chip-btn.inactive {
      opacity: 0.35;
      text-decoration: line-through;
      filter: grayscale(0.8);
      border-style: dashed;
    }
    .legend-item { display: flex; align-items: center; gap: 6px; }
    .legend-line { width: 20px; height: 3px; border-radius: 2px; }
    .legend-chip-marker {
      padding: 2px 7px;
      border-radius: 3px;
      font-size: 10px;
      font-weight: 800;
      color: white;
    }

    /* Tooltip */
    .cursor-tooltip {
      position: absolute;
      display: none;
      background: var(--bg-secondary);
      border: 1px solid var(--border-color);
      padding: 6px 10px;
      border-radius: 6px;
      font-size: 11px;
      pointer-events: none;
      box-shadow: 0 4px 16px rgba(0,0,0,0.3);
      z-index: 10;
      line-height: 1.4;
    }
    /* Annotations Table */
    .report-table {
      width: 100%;
      border-collapse: collapse;
      font-size: 11.5px;
    }
    .report-table th, .report-table td {
      padding: 8px 10px;
      border-bottom: 1px solid var(--border-color);
      text-align: left;
    }
    .report-table tbody tr:hover {
      background: var(--bg-hover);
    }
    .annotation-pin {
      cursor: pointer;
      transition: transform 0.15s ease, filter 0.15s ease;
    }
    .annotation-pin:hover {
      transform: scale(1.35);
      filter: drop-shadow(0 2px 5px rgba(0,0,0,0.4));
    }
    /* Interactive Annotation Modal Backdrop & Dialog */
    .annot-modal-backdrop {
      display: none;
      position: fixed;
      inset: 0;
      background: rgba(0, 0, 0, 0.65);
      backdrop-filter: blur(4px);
      z-index: 1000;
      align-items: center;
      justify-content: center;
      padding: 16px;
    }
    .annot-modal-backdrop.visible {
      display: flex;
    }
    .annot-modal-card {
      background: var(--bg-primary);
      border: 1px solid var(--border-color);
      border-radius: 10px;
      max-width: 500px;
      width: 100%;
      box-shadow: 0 12px 32px rgba(0, 0, 0, 0.4);
      padding: 18px 20px;
      animation: annotFadeIn 0.18s ease-out;
    }
    @keyframes annotFadeIn {
      from { opacity: 0; transform: scale(0.95); }
      to { opacity: 1; transform: scale(1.0); }
    }
    .annot-modal-header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 12px;
      padding-bottom: 10px;
      border-bottom: 1px solid var(--border-color);
    }
    .annot-modal-badge {
      display: inline-flex;
      align-items: center;
      gap: 5px;
      padding: 3px 8px;
      border-radius: 4px;
      font-size: 11.5px;
      font-weight: 800;
      border: 1px solid;
    }
    .annot-modal-close {
      background: none;
      border: none;
      font-size: 20px;
      color: var(--text-muted);
      cursor: pointer;
      line-height: 1;
      padding: 2px 6px;
      border-radius: 4px;
    }
    .annot-modal-close:hover {
      color: var(--text-primary);
      background: var(--bg-hover);
    }
    .annot-modal-meta {
      display: grid;
      grid-template-columns: 1fr;
      gap: 6px;
      font-size: 11.5px;
      color: var(--text-secondary);
      background: var(--bg-secondary);
      padding: 10px 12px;
      border-radius: 6px;
      border: 1px solid var(--border-color);
      margin-bottom: 12px;
    }
    .annot-modal-meta strong {
      color: var(--text-primary);
    }
    .annot-modal-content-box {
      font-size: 12.5px;
      line-height: 1.5;
      background: var(--bg-hover);
      padding: 12px;
      border-radius: 6px;
      border: 1px solid var(--border-color);
      color: var(--text-primary);
      max-height: 180px;
      overflow-y: auto;
      white-space: pre-wrap;
      word-break: break-word;
    }
    .annot-modal-footer {
      display: flex;
      justify-content: flex-end;
      margin-top: 14px;
    }
  </style>
</head>
<body>
  <div class="container">
    <!-- Top Action Bar -->
    <div class="top-bar">
      <div class="brand-title">
        <span class="brand-badge">HBKG</span>
        <div>
          <h1 style="font-size: 16px; font-weight: 800;">Time History & Marker Visual Report</h1>
          <p style="font-size: 11px; color: var(--text-secondary);">Interactive Acoustic Logging Profile • ${_escapeHtml(instrumentModel)} ($serialNumber) • ${_formatLocalDateTime(effectiveStart)}</p>
        </div>
      </div>
      <div style="display: flex; align-items: center; gap: 8px;">
        <!-- Compact Color vs. Mono Text Toggle -->
        <button class="theme-toggle-btn small-btn" id="contrast-toggle-btn" onclick="toggleTextContrast()" title="Toggle Color vs. Monochrome Text">
          <span id="contrast-icon">🎨</span> <span id="contrast-text">Color</span>
        </button>
        <!-- Light / Dark Mode Button -->
        <button class="theme-toggle-btn" onclick="toggleTheme()">
          <span id="theme-icon">☀️</span> <span id="theme-text">Light Mode</span>
        </button>
      </div>
    </div>

    <!-- Noise Metrics Summary Bar (Exact App Parameters) -->
    <div class="metrics-bar">
      <div class="metric-pill">
        <div class="metric-name" style="color: var(--color-laeq);">LAeq</div>
        <div class="metric-val" style="color: var(--color-laeq);">$laeqStr<span class="metric-unit">dB</span></div>
      </div>
      <div class="metric-pill">
        <div class="metric-name" style="color: var(--color-laf);">LAF</div>
        <div class="metric-val" style="color: var(--color-laf);">$lafStr<span class="metric-unit">dB</span></div>
      </div>
      <div class="metric-pill">
        <div class="metric-name" style="color: var(--color-las);">LAS</div>
        <div class="metric-val" style="color: var(--color-las);">$lasStr<span class="metric-unit">dB</span></div>
      </div>
      <div class="metric-pill">
        <div class="metric-name" style="color: var(--color-lai);">LAI</div>
        <div class="metric-val" style="color: var(--color-lai);">$laiStr<span class="metric-unit">dB</span></div>
      </div>
      <div class="metric-pill">
        <div class="metric-name" style="color: var(--color-lcpeak);">LCpeak</div>
        <div class="metric-val" style="color: var(--color-lcpeak);">$lcpeakStr<span class="metric-unit">dB</span></div>
      </div>
      <div class="metric-pill">
        <div class="metric-name" style="color: var(--color-exclude);">Exclude</div>
        <div class="metric-val" style="color: var(--color-exclude);">${totalExcludeSec.toStringAsFixed(1)}<span class="metric-unit">s ($excludePct%)</span></div>
      </div>
      <div class="metric-pill">
        <div class="metric-name">Duration</div>
        <div class="metric-val">${_formatSeconds(totalSpan)}<span class="metric-unit">s</span></div>
      </div>
    </div>

    <!-- Plot Card -->
    <div class="card">
      <!-- Plot Toolbar with Real-Time Customization Controls -->
      <div class="plot-toolbar">
        <!-- 1. Marker Mode -->
        <div class="ctrl-section">
          <span style="font-weight: 700; color: var(--text-secondary);">Markers:</span>
          <div class="pill-btn-group">
            <button class="pill-btn active" id="btn-mode-top" onclick="setMarkerMode('top')">Top Line (Default)</button>
            <button class="pill-btn" id="btn-mode-bottom" onclick="setMarkerMode('bottom')">Bottom Line</button>
            <button class="pill-btn" id="btn-mode-area" onclick="setMarkerMode('area')">Full Area</button>
          </div>
        </div>

        <!-- 2. Horizontal dB Grid -->
        <div class="ctrl-section">
          <span style="font-weight: 700; color: var(--text-secondary);">dB Grid:</span>
          <div class="pill-btn-group">
            <button class="pill-btn active" id="btn-db-majmin" onclick="setDbGrid('majmin')">Major + Minor (2dB)</button>
            <button class="pill-btn" id="btn-db-maj" onclick="setDbGrid('maj')">Major (10dB)</button>
            <button class="pill-btn" id="btn-db-off" onclick="setDbGrid('off')">Off</button>
          </div>
        </div>

        <!-- 3. Vertical Time Grid -->
        <div class="ctrl-section">
          <span style="font-weight: 700; color: var(--text-secondary);">Time Grid:</span>
          <div class="pill-btn-group">
            <button class="pill-btn active" id="btn-time-2s" onclick="setTimeGrid('2s')">2s (Fine)</button>
            <button class="pill-btn" id="btn-time-12" onclick="setTimeGrid('12')">12 Divs</button>
            <button class="pill-btn" id="btn-time-5s" onclick="setTimeGrid('5s')">5s (Coarse)</button>
            <button class="pill-btn" id="btn-time-off" onclick="setTimeGrid('off')">Off</button>
          </div>
        </div>
      </div>

      <div class="chart-container" id="chart-wrap">
        <svg viewBox="0 0 1000 410" id="plot-svg">
          <!-- Dynamically generated dB Gridlines (Horizontal) -->
          <g id="svg-db-grid"></g>

          <!-- Dynamically generated Time Gridlines (Vertical) -->
          <g id="svg-time-grid"></g>

          <!-- GROUP 1: FULL AREA BANDS -->
          <g id="markers-area" style="display: none;">
$areaMarkersBuf
          </g>

          <!-- GROUP 2: TOP LINE (Default) -->
          <g id="markers-top">
            <rect x="55" y="14" width="925" height="19" rx="3" fill="var(--grid-major)" opacity="0.25" />
$topMarkersBuf
$annotationsTopBuf
            <text x="60" y="26" font-size="8.5" font-weight="700" fill="var(--text-muted)">EVENTS</text>
          </g>

          <!-- GROUP 3: BOTTOM LINE -->
          <g id="markers-bottom" style="display: none;">
            <rect x="55" y="342" width="925" height="19" rx="3" fill="var(--grid-major)" opacity="0.25" />
$bottomMarkersBuf
$annotationsBottomBuf
            <text x="60" y="354" font-size="8.5" font-weight="700" fill="var(--text-muted)">EVENTS</text>
          </g>

          <!-- ACOUSTIC TRACES -->
          <!-- 1. LCpeak,1s Curve -->
          <polyline id="trace-live-lcpeak" fill="none" stroke="var(--color-lcpeak)" stroke-width="1.6" stroke-dasharray="3 2"
                    points="$lcpeakPointsBuf" />

          <!-- 2. LAI Impulse Curve -->
          <polyline id="trace-live-lai" fill="none" stroke="var(--color-lai)" stroke-width="1.6"
                    points="$laiPointsBuf" />

          <!-- 3. LAF Fast Instantaneous Curve -->
          <polyline id="trace-live-laf" fill="none" stroke="var(--color-laf)" stroke-width="1.8"
                    points="$lafPointsBuf" />

          <!-- 4. LAS Slow Instantaneous Curve -->
          <polyline id="trace-live-las" fill="none" stroke="var(--color-las)" stroke-width="1.8"
                    points="$lasPointsBuf" />

          <!-- 5. Total (SLM) Cumulative Benchmark Line -->
          ${hasTotalSlm ? '''
          <line id="trace-total-slm-laeq" x1="$xStart" y1="${mapY(slmCumulativeLaeq).toStringAsFixed(1)}" x2="$xEnd" y2="${mapY(slmCumulativeLaeq).toStringAsFixed(1)}"
                stroke="var(--color-laeq)" stroke-width="2.8" stroke-dasharray="6 4" />''' : ''}

          <!-- 6. Total (Calc) Cumulative Benchmark Line -->
          ${hasTotalCalc ? '''
          <line id="trace-total-calc-laeq" x1="$xStart" y1="${mapY(calcCumulativeLaeq).toStringAsFixed(1)}" x2="$xEnd" y2="${mapY(calcCumulativeLaeq).toStringAsFixed(1)}"
                stroke="var(--color-laeq)" stroke-width="2.4" stroke-dasharray="2 3" />''' : ''}

          <!-- Bottom Time Axis Baseline -->
          <line x1="55" y1="340" x2="980" y2="340" stroke="var(--text-muted)" stroke-width="1.2" />

          <!-- Dynamic Time Ticks & Labels container -->
          <g id="svg-time-labels"></g>
        </svg>

        <div class="cursor-tooltip" id="tooltip"></div>
      </div>

      <!-- Grouped & Interactive Legend (Exact App Groups & Parameter Nomenclature) -->
      <div class="legend-bar">
        ${hasTotalSlm ? '''
        <!-- Group 1: Total (SLM) - Hardware Cumulative Integration -->
        <div class="legend-group" id="grp-total-slm">
          <span class="legend-group-title">Total (SLM):</span>
          <button class="legend-chip-btn" id="chip-total-slm-laeq" onclick="toggleTrace('total-slm-laeq')" title="Click to show/hide Total (SLM) LAeq">
            <span class="legend-line" style="background: var(--color-laeq); height: 2.8px; border-top: 1.5px dashed;"></span>
            <span>LAeq (${slmCumulativeLaeq.toStringAsFixed(1)} dB)</span>
          </button>
        </div>''' : ''}

        ${hasTotalCalc ? '''
        <!-- Group 2: Total (Calc) - App Integration -->
        <div class="legend-group" id="grp-total-calc">
          <span class="legend-group-title">Total (Calc):</span>
          <button class="legend-chip-btn" id="chip-total-calc-laeq" onclick="toggleTrace('total-calc-laeq')" title="Click to show/hide Total (Calc) LAeq">
            <span class="legend-line" style="background: var(--color-laeq); height: 2.4px; border-top: 1.5px dotted;"></span>
            <span>LAeq (${calcCumulativeLaeq.toStringAsFixed(1)} dB)</span>
          </button>
        </div>''' : ''}

        <!-- Group 3: Live Telemetry - Instantaneous & Rolling -->
        <div class="legend-group" id="grp-live">
          <span class="legend-group-title">Live:</span>
          ${effectiveLive.contains('LAF') ? '''<button class="legend-chip-btn" id="chip-live-laf" onclick="toggleTrace('live-laf')" title="Click to show/hide Live LAF (Fast)">
            <span class="legend-line" style="background: var(--color-laf); height: 2.2px;"></span>
            <span>LAF</span>
          </button>''' : ''}
          ${effectiveLive.contains('LAS') ? '''<button class="legend-chip-btn" id="chip-live-las" onclick="toggleTrace('live-las')" title="Click to show/hide Live LAS (Slow)">
            <span class="legend-line" style="background: var(--color-las); height: 2.2px;"></span>
            <span>LAS</span>
          </button>''' : ''}
          ${effectiveLive.contains('LAI') ? '''<button class="legend-chip-btn" id="chip-live-lai" onclick="toggleTrace('live-lai')" title="Click to show/hide Live LAI (Impulse)">
            <span class="legend-line" style="background: var(--color-lai); height: 2.2px;"></span>
            <span>LAI</span>
          </button>''' : ''}
          ${(effectiveLive.contains('LCpeak') || effectiveLive.contains('LCpeak_1s') || effectiveLive.contains('live_lcpeak_1s')) ? '''<button class="legend-chip-btn" id="chip-live-lcpeak" onclick="toggleTrace('live-lcpeak')" title="Click to show/hide Live LCpeak,1s">
            <span class="legend-line" style="background: var(--color-lcpeak); border-top: 1.5px dashed;"></span>
            <span>LCpeak,1s</span>
          </button>''' : ''}
        </div>

        <!-- Group 4: Acoustic Event Markers -->
        <div class="legend-group" id="grp-markers" style="margin-left: auto;">
          <span class="legend-group-title">Markers:</span>
$markerChipsBuf
        </div>

        ${annotations.isNotEmpty ? '''
        <!-- Group 5: Field Notes -->
        <div class="legend-group" id="grp-notes">
          <span class="legend-group-title">Notes:</span>
          <span class="legend-chip-marker" style="background: #10B981;">📝 ${annotations.length} Notes</span>
        </div>''' : ''}
      </div>
    </div>

    <!-- Field Survey Annotations & Acoustic Observations Card (if any recorded) -->
    ${annotations.isNotEmpty ? '''
    <div class="card" style="margin-top: 16px;">
      <div style="display: flex; align-items: center; justify-content: space-between; margin-bottom: 12px;">
        <div style="display: flex; align-items: center; gap: 8px;">
          <span style="font-size: 16px;">📝</span>
          <h2 style="font-size: 14px; font-weight: 800; margin: 0;">Field Survey Annotations &amp; Acoustic Observations</h2>
        </div>
        <span class="legend-chip-marker" style="background: rgba(16, 185, 129, 0.2); color: #10B981; border: 1px solid #10B981; font-weight: 800;">${annotations.length} Notes Recorded</span>
      </div>
      <div style="overflow-x: auto;">
        <table class="report-table">
          <thead>
            <tr style="background: var(--bg-hover);">
              <th>#</th>
              <th>Type</th>
              <th>Timeline Offset</th>
              <th>Local Time</th>
              <th>UTC Timestamp</th>
              <th>Geotag (GPS)</th>
              <th>Observation Content</th>
              <th>SLM Sync</th>
            </tr>
          </thead>
          <tbody>
            ${_buildAnnotationsTableRows(annotations, effectiveStart)}
          </tbody>
        </table>
      </div>
    </div>''' : ''}

    <!-- Footer Note with Requested Project Link & Attribution -->
    <footer style="margin-top: 24px; padding: 16px 0; border-top: 1px solid var(--border-color); text-align: center; font-size: 11.5px; color: var(--text-muted); line-height: 1.6;">
      <div><strong>Report Generated by HBKG</strong> • Sound Level Meter Studio</div>
      <div>
        Project &amp; Documentation: 
        <a href="https://github.com/gadash/HBKG" target="_blank" rel="noopener noreferrer" style="color: var(--color-m2); text-decoration: none; font-weight: 600;">
          github.com/gadash/HBKG
        </a>
      </div>
      <div style="font-size: 10.5px; margin-top: 4px; color: var(--text-muted);">
        Open-Source Metrological Logging &amp; Acoustic Analysis Platform for Brüel &amp; Kjær / HBK 2255 and 2245 Sound Level Meters • Conforms to IEC 61672 &amp; ISO 1996 Event Specifications
      </div>
    </footer>
  </div>

  <!-- Interactive Annotation Popover Modal -->
  <div id="annotation-modal-backdrop" class="annot-modal-backdrop" onclick="closeAnnotationModal(event)">
    <div class="annot-modal-card" onclick="event.stopPropagation()">
      <div class="annot-modal-header">
        <div style="display: flex; align-items: center; gap: 8px;">
          <span id="annot-modal-badge" class="annot-modal-badge">📝 Text Note</span>
          <span id="annot-modal-index" style="font-weight: 800; font-size: 13px;">#1</span>
        </div>
        <button class="annot-modal-close" onclick="closeAnnotationModal()">&times;</button>
      </div>
      <div class="annot-modal-meta">
        <div><strong>Timeline Offset:</strong> <span id="annot-modal-offset">+0.0 s</span></div>
        <div><strong>Timestamp:</strong> <span id="annot-modal-time">--:--:--</span></div>
        <div id="annot-modal-gps-row" style="display: none;"><strong>GPS:</strong> <span id="annot-modal-gps">--</span></div>
      </div>
      <div style="font-size: 10.5px; font-weight: 700; color: var(--text-muted); margin-bottom: 4px; letter-spacing: 0.3px;">Survey Observation &amp; Note:</div>
      <div id="annot-modal-text" class="annot-modal-content-box"></div>
      <div id="annot-modal-media" style="margin-top: 8px;"></div>
      <div class="annot-modal-footer">
        <button class="pill-btn active annot-modal-btn-close" onclick="closeAnnotationModal()">Close</button>
      </div>
    </div>
  </div>

  <!-- Full-Screen Lightbox Image Overlay -->
  <div id="lightbox-modal" onclick="closeLightbox()" style="display:none; position:fixed; top:0; left:0; width:100%; height:100%; background:rgba(0,0,0,0.88); z-index:99999; justify-content:center; align-items:center; cursor:pointer;">
    <img id="lightbox-img" style="max-width:92%; max-height:92%; border-radius:8px; box-shadow:0 8px 32px rgba(0,0,0,0.9); object-fit:contain;" />
  </div>

  <script>
    const TOTAL_SPAN = $totalSpan;
    const X_START = 55.0;
    const X_END = 980.0;
    const X_WIDTH = X_END - X_START;

    const Y_TOP = 40.0;
    const Y_BOTTOM = 340.0;
    const Y_HEIGHT = Y_BOTTOM - Y_TOP;

    const annotationsData = $annotationsJsonStr;

    let currentMarkerMode = 'top';
    let currentDbGridMode = 'majmin';
    let currentTimeGridMode = '2s';
    let isContrastMode = false;

    function openAnnotationModal(idx) {
      const note = annotationsData.find(a => a.index === idx);
      if (!note) return;
      const badge = document.getElementById('annot-modal-badge');
      badge.textContent = note.emoji + ' ' + note.type;
      badge.style.backgroundColor = note.color + '22';
      badge.style.color = note.color;
      badge.style.borderColor = note.color;

      document.getElementById('annot-modal-index').textContent = '#' + note.index;
      document.getElementById('annot-modal-offset').textContent = '+' + note.offsetSec.toFixed(1) + ' s (' + note.offsetFormatted + ')';
      document.getElementById('annot-modal-time').textContent = note.localTime + ' (UTC: ' + note.utcTime + ')';

      const gpsRow = document.getElementById('annot-modal-gps-row');
      const gpsSpan = document.getElementById('annot-modal-gps');
      if (note.gps) {
        gpsRow.style.display = 'block';
        gpsSpan.innerHTML = '<a href="https://www.google.com/maps?q=' + note.lat + ',' + note.lon + '" target="_blank" style="color:var(--color-m2); font-weight:700;">' + note.gps + ' ↗</a>';
      } else {
        gpsRow.style.display = 'none';
      }

      document.getElementById('annot-modal-text').textContent = note.text;

      const mediaBox = document.getElementById('annot-modal-media');
      mediaBox.innerHTML = '';
      if (note.typeName === 'voice') {
        if (note.isExported && note.mediaRelativePath) {
          mediaBox.innerHTML = '<div style="margin-top:10px;"><audio controls style="width:100%; border-radius:4px;" src="' + note.mediaRelativePath + '"></audio></div>';
        } else if (note.hasMedia) {
          mediaBox.innerHTML = '<div style="margin-top:10px; padding:8px 10px; border-radius:6px; background:rgba(245,158,11,0.12); border:1px solid rgba(245,158,11,0.3); font-size:11px; color:#F59E0B;">🎙️ Voice memo recording was not exported with this report.</div>';
        }
      } else if (note.typeName === 'photo') {
        if (note.isExported && note.mediaRelativePath) {
          mediaBox.innerHTML = '<div style="margin-top:10px; text-align:center;"><img src="' + note.mediaRelativePath + '" style="max-width:100%; max-height:240px; border-radius:6px; cursor:zoom-in; border:1px solid rgba(255,255,255,0.15);" onclick="openLightbox(this.src)" title="Click photo to expand full screen" /><div style="font-size:10px; color:var(--text-muted); margin-top:4px;">Click photo to expand full screen</div></div>';
        } else if (note.hasMedia) {
          mediaBox.innerHTML = '<div style="margin-top:10px; padding:8px 10px; border-radius:6px; background:rgba(59,130,246,0.12); border:1px solid rgba(59,130,246,0.3); font-size:11px; color:#3B82F6;">📷 Photo image file was not exported with this report.</div>';
        }
      } else if (note.typeName === 'video') {
        if (note.isExported && note.mediaRelativePath) {
          mediaBox.innerHTML = '<div style="margin-top:10px;"><video controls style="max-width:100%; max-height:240px; border-radius:6px; width:100%;" src="' + note.mediaRelativePath + '"></video></div>';
        } else if (note.hasMedia) {
          mediaBox.innerHTML = '<div style="margin-top:10px; padding:8px 10px; border-radius:6px; background:rgba(139,92,246,0.12); border:1px solid rgba(139,92,246,0.3); font-size:11px; color:#8B5CF6;">📹 Video file was not exported with this report.</div>';
        }
      }

      document.getElementById('annotation-modal-backdrop').classList.add('visible');
    }

    function openLightbox(src) {
      const lb = document.getElementById('lightbox-modal');
      const img = document.getElementById('lightbox-img');
      img.src = src;
      lb.style.display = 'flex';
    }

    function closeLightbox() {
      const lb = document.getElementById('lightbox-modal');
      if (lb) lb.style.display = 'none';
    }

    function closeAnnotationModal(e) {
      if (e && e.target !== document.getElementById('annotation-modal-backdrop') && !e.target.classList.contains('annot-modal-close') && !e.target.classList.contains('annot-modal-btn-close')) {
        return;
      }
      document.getElementById('annotation-modal-backdrop').classList.remove('visible');
    }

    document.addEventListener('keydown', function(e) {
      if (e.key === 'Escape') {
        const backdrop = document.getElementById('annotation-modal-backdrop');
        if (backdrop) backdrop.classList.remove('visible');
        closeLightbox();
      }
    });

    function toggleTheme() {
      const html = document.documentElement;
      const current = html.getAttribute('data-theme');
      const next = current === 'dark' ? 'light' : 'dark';
      html.setAttribute('data-theme', next);
      document.getElementById('theme-icon').textContent = next === 'dark' ? '☀️' : '🌙';
      document.getElementById('theme-text').textContent = next === 'dark' ? 'Light Mode' : 'Dark Mode';
    }

    function toggleTextContrast() {
      isContrastMode = !isContrastMode;
      const html = document.documentElement;
      if (isContrastMode) {
        html.setAttribute('data-contrast', 'high');
        document.getElementById('contrast-icon').textContent = '🔲';
        document.getElementById('contrast-text').textContent = 'Mono';
        document.getElementById('contrast-toggle-btn').classList.add('active');
      } else {
        html.removeAttribute('data-contrast');
        document.getElementById('contrast-icon').textContent = '🎨';
        document.getElementById('contrast-text').textContent = 'Color';
        document.getElementById('contrast-toggle-btn').classList.remove('active');
      }
    }

    function setMarkerMode(mode) {
      currentMarkerMode = mode;
      document.getElementById('btn-mode-top').classList.toggle('active', mode === 'top');
      document.getElementById('btn-mode-bottom').classList.toggle('active', mode === 'bottom');
      document.getElementById('btn-mode-area').classList.toggle('active', mode === 'area');

      document.getElementById('markers-top').style.display = mode === 'top' ? 'block' : 'none';
      document.getElementById('markers-bottom').style.display = mode === 'bottom' ? 'block' : 'none';
      document.getElementById('markers-area').style.display = mode === 'area' ? 'block' : 'none';
    }

    function setDbGrid(mode) {
      currentDbGridMode = mode;
      document.getElementById('btn-db-majmin').classList.toggle('active', mode === 'majmin');
      document.getElementById('btn-db-maj').classList.toggle('active', mode === 'maj');
      document.getElementById('btn-db-off').classList.toggle('active', mode === 'off');
      renderDbGrid();
    }

    function setTimeGrid(mode) {
      currentTimeGridMode = mode;
      document.getElementById('btn-time-2s').classList.toggle('active', mode === '2s');
      document.getElementById('btn-time-12').classList.toggle('active', mode === '12');
      document.getElementById('btn-time-5s').classList.toggle('active', mode === '5s');
      document.getElementById('btn-time-off').classList.toggle('active', mode === 'off');
      renderTimeGrid();
    }

    function toggleTrace(channelId) {
      const el = document.getElementById('trace-' + channelId);
      const btn = document.getElementById('chip-' + channelId);
      if (!el || !btn) return;
      const isVisible = el.style.display !== 'none';
      if (isVisible) {
        el.style.display = 'none';
        btn.classList.add('inactive');
      } else {
        el.style.display = 'inline';
        btn.classList.remove('inactive');
      }
    }

    function toggleMarkerTrack(markerId) {
      const topEl = document.getElementById('marker-top-' + markerId);
      const bottomEl = document.getElementById('marker-bottom-' + markerId);
      const areaEl = document.getElementById('marker-area-' + markerId);
      const btn = document.getElementById('chip-marker-' + markerId);
      if (!btn) return;

      const isInactive = btn.classList.contains('inactive');
      const newDisplay = isInactive ? '' : 'none';

      if (topEl) topEl.style.display = newDisplay;
      if (bottomEl) bottomEl.style.display = newDisplay;
      if (areaEl) areaEl.style.display = newDisplay;

      if (isInactive) {
        btn.classList.remove('inactive');
      } else {
        btn.classList.add('inactive');
      }
    }

    function showTip(evt, marker, label, time) {
      const tt = document.getElementById('tooltip');
      tt.innerHTML = `<strong>\${marker}: \${label}</strong><br><span style="color:var(--text-muted)">Duration:</span> \${time}`;
      tt.style.display = 'block';
      tt.style.left = (evt.clientX - 20) + 'px';
      tt.style.top = (evt.clientY - 45) + 'px';
    }

    function hideTip() {
      document.getElementById('tooltip').style.display = 'none';
    }

    function renderDbGrid() {
      const g = document.getElementById('svg-db-grid');
      g.innerHTML = '';
      if (currentDbGridMode === 'off') return;

      if (currentDbGridMode === 'majmin') {
        for (let db = 32; db < 90; db += 2) {
          if (db % 10 !== 0) {
            const y = Y_BOTTOM - (db - 30) * 5.0;
            const line = document.createElementNS('http://www.w3.org/2000/svg', 'line');
            line.setAttribute('x1', X_START);
            line.setAttribute('y1', y);
            line.setAttribute('x2', X_END);
            line.setAttribute('y2', y);
            line.setAttribute('stroke', 'var(--grid-minor)');
            line.setAttribute('stroke-width', '0.6');
            g.appendChild(line);
          }
        }
      }

      for (let db = 30; db <= 90; db += 10) {
        const y = Y_BOTTOM - (db - 30) * 5.0;
        const line = document.createElementNS('http://www.w3.org/2000/svg', 'line');
        line.setAttribute('x1', X_START);
        line.setAttribute('y1', y);
        line.setAttribute('x2', X_END);
        line.setAttribute('y2', y);
        line.setAttribute('stroke', 'var(--grid-major)');
        line.setAttribute('stroke-width', '1.0');
        g.appendChild(line);

        const text = document.createElementNS('http://www.w3.org/2000/svg', 'text');
        text.setAttribute('x', X_START - 10);
        text.setAttribute('y', y + 3.5);
        text.setAttribute('class', 'axis-label');
        text.setAttribute('text-anchor', 'end');
        text.textContent = `\${db} dB`;
        g.appendChild(text);
      }
    }

    function formatTimeLabel(sec) {
      const s = Math.floor(sec);
      const m = Math.floor(s / 60);
      const remS = s % 60;
      const frac = sec - s;
      const fracStr = frac > 0.05 ? '.' + Math.round(frac * 10) : '';
      return `\${String(m).padStart(2, '0')}:\${String(remS).padStart(2, '0')}\${fracStr}`;
    }

    function renderTimeGrid() {
      const gGrid = document.getElementById('svg-time-grid');
      const gLabels = document.getElementById('svg-time-labels');
      gGrid.innerHTML = '';
      gLabels.innerHTML = '';

      let majorStep = 2.0;
      let minorStep = 1.0;

      if (currentTimeGridMode === '2s') {
        majorStep = 2.0;
        minorStep = 1.0;
      } else if (currentTimeGridMode === '12') {
        majorStep = TOTAL_SPAN / 12.0;
        minorStep = majorStep / 2.0;
      } else if (currentTimeGridMode === '5s') {
        majorStep = 5.0;
        minorStep = 1.0;
      }

      if (currentTimeGridMode !== 'off') {
        for (let t = minorStep; t < TOTAL_SPAN; t += minorStep) {
          const isNearMajor = Math.abs(t % majorStep) < 0.05 || Math.abs((t % majorStep) - majorStep) < 0.05;
          if (!isNearMajor) {
            const x = X_START + (t / TOTAL_SPAN) * X_WIDTH;
            const line = document.createElementNS('http://www.w3.org/2000/svg', 'line');
            line.setAttribute('x1', x);
            line.setAttribute('y1', Y_TOP);
            line.setAttribute('x2', x);
            line.setAttribute('y2', Y_BOTTOM);
            line.setAttribute('stroke', 'var(--grid-minor)');
            line.setAttribute('stroke-width', '0.6');
            gGrid.appendChild(line);

            const tick = document.createElementNS('http://www.w3.org/2000/svg', 'line');
            tick.setAttribute('x1', x);
            tick.setAttribute('y1', Y_BOTTOM);
            tick.setAttribute('x2', x);
            tick.setAttribute('y2', Y_BOTTOM + 3);
            tick.setAttribute('stroke', 'var(--text-muted)');
            tick.setAttribute('opacity', '0.5');
            gLabels.appendChild(tick);
          }
        }

        for (let t = 0; t <= TOTAL_SPAN + 0.05; t += majorStep) {
          const clampedT = Math.min(TOTAL_SPAN, t);
          const x = X_START + (clampedT / TOTAL_SPAN) * X_WIDTH;

          if (x > X_START && x < X_END) {
            const line = document.createElementNS('http://www.w3.org/2000/svg', 'line');
            line.setAttribute('x1', x);
            line.setAttribute('y1', Y_TOP);
            line.setAttribute('x2', x);
            line.setAttribute('y2', Y_BOTTOM);
            line.setAttribute('stroke', 'var(--grid-major)');
            line.setAttribute('stroke-width', '1.0');
            gGrid.appendChild(line);
          }

          const tick = document.createElementNS('http://www.w3.org/2000/svg', 'line');
          tick.setAttribute('x1', x);
          tick.setAttribute('y1', Y_BOTTOM);
          tick.setAttribute('x2', x);
          tick.setAttribute('y2', Y_BOTTOM + 6);
          tick.setAttribute('stroke', 'var(--text-muted)');
          gLabels.appendChild(tick);

          const label = document.createElementNS('http://www.w3.org/2000/svg', 'text');
          label.setAttribute('x', x);
          label.setAttribute('y', Y_BOTTOM + 20);
          label.setAttribute('class', 'axis-label');
          label.setAttribute('text-anchor', 'middle');
          label.textContent = formatTimeLabel(clampedT);
          gLabels.appendChild(label);
        }
      } else {
        [0, TOTAL_SPAN].forEach(t => {
          const x = X_START + (t / TOTAL_SPAN) * X_WIDTH;
          const tick = document.createElementNS('http://www.w3.org/2000/svg', 'line');
          tick.setAttribute('x1', x);
          tick.setAttribute('y1', Y_BOTTOM);
          tick.setAttribute('x2', x);
          tick.setAttribute('y2', Y_BOTTOM + 6);
          tick.setAttribute('stroke', 'var(--text-muted)');
          gLabels.appendChild(tick);

          const label = document.createElementNS('http://www.w3.org/2000/svg', 'text');
          label.setAttribute('x', x);
          label.setAttribute('y', Y_BOTTOM + 20);
          label.setAttribute('class', 'axis-label');
          label.setAttribute('text-anchor', 'middle');
          label.textContent = formatTimeLabel(t);
          gLabels.appendChild(label);
        });
      }
    }

    window.addEventListener('DOMContentLoaded', () => {
      renderDbGrid();
      renderTimeGrid();
    });
  </script>
</body>
</html>''';
  }

  // --- Helper Methods ---

  static String _buildLaneBarsHtml(List<AcousticMarker> laneMarkers, double safeSpan, String barClass, String shortCode) {
    if (laneMarkers.isEmpty) return '';
    final buf = StringBuffer();
    for (final m in laneMarkers) {
      final startSec = m.measurementStartOffsetSeconds ?? 0.0;
      final durSec = m.duration.inMilliseconds / 1000.0;
      final leftPct = ((startSec / safeSpan) * 100.0).clamp(0.0, 100.0);
      final widthPct = ((durSec / safeSpan) * 100.0).clamp(0.5, 100.0 - leftPct);
      final label = m.label.isNotEmpty ? m.label : m.category.defaultLabel.split(': ').last;

      buf.writeln('''
          <div class="marker-bar $barClass" style="left: ${leftPct.toStringAsFixed(2)}%; width: ${widthPct.toStringAsFixed(2)}%;"
               onmouseenter="showTip(event, '$shortCode', '${_escapeHtml(label)}', '${startSec.toStringAsFixed(1)}s - ${(startSec + durSec).toStringAsFixed(1)}s (${durSec.toStringAsFixed(1)}s)')"
               onmouseleave="hideTip()"></div>''');
    }
    return buf.toString();
  }

  static String _getSvgAnnotationIcon(AnnotationType type) {
    switch (type) {
      case AnnotationType.text:
        return '<path d="M-3 -4 h6 a1 1 0 0 1 1 1 v6 a1 1 0 0 1 -1 1 h-6 a1 1 0 0 1 -1 -1 v-6 a1 1 0 0 1 1 -1 z M-2 -1.8 h4 M-2 0.2 h4 M-2 2.2 h2" stroke="#FFFFFF" stroke-width="0.8" fill="none" stroke-linecap="round"/>';
      case AnnotationType.voice:
        return '<path d="M-3.5 -1.8 h1.8 l2.2 -2 v7.6 l-2.2 -2 h-1.8 z" fill="#FFFFFF"/><path d="M2.2 -1.5 a2.5 2.5 0 0 1 0 3" stroke="#FFFFFF" stroke-width="0.9" fill="none" stroke-linecap="round"/>';
      case AnnotationType.photo:
        return '<path d="M-3.5 -1.8 h1.5 l0.8 -1 h2.4 l0.8 1 h1.5 a1 1 0 0 1 1 1 v4.2 a1 1 0 0 1 -1 1 h-7 a1 1 0 0 1 -1 -1 v-4.2 a1 1 0 0 1 1 -1 z" fill="none" stroke="#FFFFFF" stroke-width="0.9"/><circle cx="0" cy="0.8" r="1.3" fill="#FFFFFF"/>';
      case AnnotationType.video:
        return '<path d="M-3.8 -2.4 h4.8 a1 1 0 0 1 1 1 v2.8 a1 1 0 0 1 -1 1 h-4.8 a1 1 0 0 1 -1 -1 v-2.8 a1 1 0 0 1 1 -1 z" fill="#FFFFFF"/><path d="M2.5 -1.5 l2.2 -1.3 v5.6 l-2.2 -1.3 z" fill="#FFFFFF"/>';
    }
  }

  static String _buildAnnotationsTableRows(List<AcousticAnnotation> annotations, DateTime referenceStart) {
    final buf = StringBuffer();
    for (final a in annotations) {
      final double offsetSec = a.elapsedSeconds ??
          max(0.0, a.deviceTimestamp.difference(referenceStart).inMilliseconds / 1000.0);
      final offsetStr = '+${offsetSec.toStringAsFixed(1)} s';
      final localStr = _formatLocalDateTime(a.deviceTimestamp);
      final utcStr = a.utcTimestamp.toIso8601String().split('.').first;
      final gpsStr = a.hasCoordinates ? a.gpsFormatted : '---';
      final syncBadge = a.isSyncedToSlm
          ? '<span style="color: #10B981; font-weight: 700;">Synced</span>'
          : '<span style="color: #F59E0B; font-weight: 700;">Local Only</span>';

      buf.writeln('''
            <tr onclick="openAnnotationModal(${a.index})" style="cursor: pointer;" title="Click to view full annotation details">
              <td style="padding: 7px 10px;"><strong>#${a.index}</strong></td>
              <td style="padding: 7px 10px;">${a.type.emoji} ${_escapeHtml(a.type.label)}</td>
              <td style="padding: 7px 10px;"><code>$offsetStr</code></td>
              <td style="padding: 7px 10px;">$localStr</td>
              <td style="padding: 7px 10px;"><code>$utcStr</code></td>
              <td style="padding: 7px 10px;">$gpsStr</td>
              <td style="padding: 7px 10px;"><strong>${_escapeHtml(a.text)}</strong></td>
              <td style="padding: 7px 10px;">$syncBadge</td>
            </tr>''');
    }
    return buf.toString();
  }

  static String _formatLocalDateTime(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm:$ss';
  }

  static String _formatSeconds(double sec) {
    final s = sec.toInt();
    final m = s ~/ 60;
    final remS = s % 60;
    return '${m.toString().padLeft(2, '0')}:${remS.toString().padLeft(2, '0')}';
  }

  static String _escapeHtml(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }
}
