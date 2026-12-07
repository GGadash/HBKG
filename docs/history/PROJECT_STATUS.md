# HBKG Project Status

**Last updated:** 2026-12-07  
**Specification:** v1.5 (Cross-Platform: Windows Desktop + Android 10+ / API 29+)  
**Current milestone:** Milestone 18 — Demo Audio Playback Studio, Opus Transcode Cache & Public v2.0.0 GitHub Release Preparation  
**Current branch:** main  
**Native Windows Executable:** `build\windows\x64\runner\Release\hbkg.exe`  
**Portable Package:** `dist\HBKG_Studio_v2.0.0_Windows_x64_Portable.zip`  
**Android APK:** `dist\HBKG_Studio_v2.0.0_Android_Release.apk`  
**Web Live Preview:** http://localhost:5055  

## Current State
- Specification updated to v1.5 with cross-platform requirements (Windows 10/11 + Android 11+ / API 30+).
- Architectural decision confirmed: **Flutter (Dart)** selected as unified framework.
- Flutter SDK 3.47.4 / Dart 3.13.3 installed in `C:\flutter` with user `PATH` configured.
- Visual Studio 2022 C++ Build Tools & Windows 10/11 SDK installed and verified `[√]` in `flutter doctor`.
- **Native Windows Release Executable Compiled:**
  - Path: `build\windows\x64\runner\Release\hbkg.exe`
  - Self-contained with `flutter_windows.dll`, `sqlite3.dll`, and `data/` assets.
  - Successfully launched and tested without crash.
- Complete core architecture, theme engine, navigation shell, demo simulation, and SQLite session logging implemented and validated.

## Working Features
- **Native Windows 64-bit Desktop Application:**
  - Standalone desktop app (`hbkg.exe`) with official metadata:
    - ProductName: `HBKG`
    - CompanyName: `Gadash (Akila DJ)`
    - FileDescription: `HBKG - SLM Remote Desktop Studio for Open API of HBK 2255 & B&K 2245`
- **Strict Navigation Order with Dedicated Frequency Analysis Screen:**
  1. Dashboard (1st)
  2. SLM Screen (2nd)
  3. Frequency Analysis (3rd — 1/3 Octave Spectrum)
  4. Data Table (4th)
  5. Charts & Trends (5th)
  6. Device Files (6th)
  7. Export Center (7th)
  8. Settings Editor (8th)
  9. Connection (9th)
- **Dedicated Frequency Analysis Tab:**
  - 3 selectable frequency coverage modes:
    - **Infra-sound:** 1 Hz to 20 kHz (44 bands)
    - **Extended (Default):** 6.3 Hz to 20 kHz (36 bands)
    - **Normal:** 12.5 Hz to 20 kHz (33 bands)
  - Responsive layout: dynamic horizontal side-by-side plot & table on desktop ($\ge 900\text{px}$), vertical stacked on mobile portrait.
  - Interactive bar plot with live values and color gradient.
  - Integrated broadband **LAeq** and **LZeq** comparison bars and data rows.
  - Scrollable, searchable tabular value list with peak band highlight.
- **Physical SLM Remote Keypad (Section 15 & SLM Built-in Display):**
  - Replicated exact 7-button layout from the SLM built-in web display (`http://<ip>/display/`):
    - D-Pad: Up (`↑`), Down (`↓`), Left (`←`), Right (`→`), Center Menu (`☰`)
    - Action Keys: Stop solid square (`■`), Record/Measure bullseye circle (`◉`)
  - Additional remote shortcuts: Event Marker, Time Weighting cycle, Frequency Weighting cycle, Screen snapshot.
  - Removed all dangerous/destructive remote actions (e.g. factory reset, microphone calibration).
- **Acoustic Metrics & Impulsive Prominence:**
  - Added prominence of impulsive noise parameter: **`LAIeq - LAFeq`** (with explicit 'F').
  - Standard acoustic parameters: LAF, LAS, LAI, LCpeak, LZpeak, LAeq, LAfeq, LAieq, LCeq, LZeq, LCeq - LAeq.
- **Multi-Format Export Center:**
  - **PDF Report:** Generates formatted multi-page PDF documents with metrics summary, sample tables, and headers.
  - **Word (.docx):** Generates valid Office Open XML Word (.docx) document packages with formatted data tables.
  - **CSV:** Formatted comma-separated values with optional 1/3-octave spectrum columns.
  - **XLSX:** Multi-sheet Excel workbook.
  - **JSON:** Pretty-printed structured JSON records.
  - **HTML Report:** Styled acoustic session reports.
- **Appearance & Theming:**
  - Mode selector: `System | Dark | Light` in exact order, defaulting to **Dark**.
  - Color palette: Defaulting to authentic **HBKG Style** (dark base, green live readout, amber warnings, red overload), plus Colorful, Blue, Red, Green.
  - Dynamic theme propagation across navigation rail, app bar, charts, and buttons.
- **Branding & About Dialog:**
  - Prominent dual visual branding: **`HBK-G`** and **`H-B&K-G`** artistic badges in App Bar and About dialog.
  - Prominent "About HBKG" button in AppBar.
  - Creator: Gadash (Akila DJ).
  - Target instrument display: `HBK 2255 / B&K 2245`.
  - Full connected instrument name banner in AppBar.
  - Ko-Fi creator & project sponsor links (`https://ko-fi.com/gadash` and `https://ko-fi.com/s/06caf1c2f0`).

- **Field Survey Annotations & Acoustic Observations (ENP / Web-XI Compliant):**
  - **4 Annotation Types:** Text Note (fully functional with local persistence & Web-XI upload), Voice Memo, Photo, and Video (with v2.1 placeholder workflows).
  - **Metadata Tab Integration:** Dedicated, high-contrast Field Annotations card positioned at the very top of Metadata Editor (desktop and mobile), featuring summary counters, Auto-Push toggle, Push Unsynced button, and "View All Annotations" modal dialog.
  - **History Timeline Ribbon Pins:** Point-in-time circular annotation pins (`📝 #1`, `#2`) overlaid along the exact same horizontal timeline strip as acoustic event markers, with rich hover tooltips and interactive preview/edit dialogs.
  - **Thumb-Zone Fast Action:** Compact `[+ Note]` button in acoustic markers card and timeline controls for instant note logging without leaving the Time History screen.
  - **Direct SLM Hardware Sync:** Automated HTTP upload of media payload and companion XML descriptor (`ArrayOfAnnotationMetadata`) to `/WebXi/Applications/SLM/AppData/Attached/<Date>/<Timestamp>` (if measurement active) or `/UnAttached` (if standby).
  - **Multimedia Field Survey Annotations (Text, Voice, Photo, Video):**
    - Comprehensive support for all 4 standard EnviroNoise Partner (ENP) types.
    - 2-digit sequential media file naming (`voice_mic_01.m4a`, `photo_cam_01.jpg`, `video_cam_01.mp4`, `attach_01.jpg`).
    - Stale image preview resolution with in-memory `_previewBytes` and Flutter `ImageCache` eviction.
    - Exact local time numeral preservation ensuring millisecond-accurate timeline placement ($\Delta t = \text{CreationDate} - \text{StartTime}$).
    - 10-preset acoustic quickparts toolbar (`[Traffic / Road Noise]`, `[Nocturnal Creature Noise]`, `[Bird Noise]`, `[Dog Barking Noise]`, etc.).
  - **Export Center & Reporting:** Full inclusion in session CSV comments header (`# --- Field Survey Annotations & Notes ---`) and standalone interactive HTML acoustic reports (`.history_report.html`) with SVG timeline pins, popover media viewer, and bundled attachments.

## Tests & Builds Last Verified
- **Static Analysis:** `dart analyze lib test` clean with **0 errors** and **0 warnings**.
- **Demo Audio & Acoustic Models:** `flutter test test/demo_audio_playback_test.dart test/acoustic_models_test.dart` (19/19 passed after Opus fix).
- **Windows Release Build:** `flutter build windows --release` succeeded (`hbkg.exe` + `app.so` + bundled `ffmpeg.exe` + `audio/`, packaged into `dist/HBKG_Studio_v2.0.0_Windows_x64_Portable.zip`).
- **Android Release APK:** `flutter build apk --release` succeeded (`dist/HBKG_Studio_v2.0.0_Android_Release.apk`, 77.3 MB universal fat APK).
- **Live hardware verification:** Physical HBK 2255 (`192.168.137.214`) measurement `2026_11_19_02_44_26` verified with all 4 multimedia annotations successfully stored and indexed on instrument flash memory.
