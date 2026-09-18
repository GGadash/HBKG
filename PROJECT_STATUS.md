# HBKG Project Status

**Last updated:** 2026-09-19 01:05  
**Specification:** v1.5 (Cross-Platform: Windows Desktop + Android 11+)  
**Current milestone:** Milestone 1 — Cross-Platform Foundation & Enhanced Interactive Studio  
**Current branch:** master  
**Live Preview:** http://localhost:5055  

## Current State
- Specification updated to v1.5 with cross-platform requirements (Windows 10/11 + Android 11+ / API 30+).
- Architectural decision confirmed: **Flutter (Dart)** selected as unified framework.
- Flutter SDK 3.47.4 / Dart 3.13.3 installed in `C:\flutter` with user `PATH` configured.
- Flutter cross-platform project scaffolded for **Windows Desktop** and **Android 11+** (`minSdk = 30`, network & cleartext traffic permissions configured).
- Complete core architecture, theme engine, navigation shell, demo simulation, and SQLite session logging implemented and validated.
- All user-requested enhancements implemented, verified with unit tests, analyzed with 0 issues, and built to `build/web`.

## Working Features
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

## Tests Last Run
- `flutter test`: 5/5 tests passed (all unit tests for acoustic models, frequency modes, derived metrics, and smoke test passed).
- `flutter analyze`: 0 issues found (clean static analysis).
- `flutter build web`: Built successfully (51.7s); live preview at `http://localhost:5055`.

## Next Recommended Tasks
- Test on physical HBK 2255 hardware when device is online.
- Compile native Windows `.exe` when Visual Studio Build Tools are installed.
- Compile Android APK when Android SDK is configured.
