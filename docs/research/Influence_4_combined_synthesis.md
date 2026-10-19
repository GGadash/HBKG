# Influence 4: Master Synthesis & Strategic Feature Roadmap for HBKG Studio

> **Document Identifier:** `Influence_4_combined_synthesis.md`  
> **Synthesized From:**  
> - `Influence_1_noise-partner_Android.md` (*Noise Partner Android* – `com.hbk.remotecontrol`)  
> - `Influence_2_enviro_noise-partner_iOS.md` (*Enviro Noise Partner iOS* – `com.bksv.environmentalnoise`)  
> - `Influence_3_enviro_noise-partner_Windows.md` (*Enviro Noise Partner Windows Desktop* – `EnviroNoiseOffice.exe` v2.2.1)  
> **Target Project:** HBKG Studio (Flutter Windows Desktop & Android Cross-Platform)  
> **Author:** Gadash (Akila DJ) & Antigravity  
> **Date:** September 2026  
> **Status:** Authoritative Synthesis & Decision Menu for Implementation  

---

## 1. Executive Overview & Synthesis Objectives

This document is the **capstone architectural synthesis** of the HBK companion application ecosystem across platforms (Android, iOS, Windows Desktop). It reconciles the field remote-control strengths of **Noise Partner** and the high-grade analytical/legal compliance capabilities of **Enviro Noise Partner** with the existing architecture of **HBKG Studio**.

### Guiding Principles for HBKG Evolution
1. **Zero Regression Guarantee:** No existing working feature, screen, test, or protocol binding in HBKG Studio may be dropped, degraded, or broken.
2. **Informed User Sovereignty:** All prospective features are categorized by technical complexity, acoustic value, and implementation effort so the user can make informed, modular adoption decisions.
3. **Non-Destructive Mathematical Architecture:** Raw SLM telemetry and imported file buffers remain immutable. All markers, exclusions, rating penalties, and residual corrections operate as real-time non-destructive calculation layers.
4. **Desktop Supremacy with Mobile Readiness:** Exploit the expansive screen real estate of Windows 10/11 Desktop (dual-pane views, high-density charts, multi-cursor inspection) while keeping widget logic responsive and ready for Android deployment.

---

## 2. Comprehensive Cross-Platform Comparative Matrix

The following matrix compares all platforms and official applications alongside **HBKG Studio (Current)** and **HBKG Studio (Target Evolution)**:

| Feature / Architectural Domain | Noise Partner (Android / iOS) | Noise Partner (PC BZ-7400) | Enviro Noise Partner (iOS) | Enviro Noise Partner PC (`EnviroNoiseOffice.exe`) | HBKG Studio (Current) | HBKG Studio (Target Evolution) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Primary Platform / Framework** | Kotlin / Swift (Native) | C# / WPF (.NET Framework) | Swift / Cocoa Touch | C# / WPF (.NET 9 x64) | **Flutter / Dart 3** (Windows Desktop) | **Flutter / Dart 3** (Windows + Android) |
| **SLM Communication Protocol** | BLE Discovery + Web-XI REST/WS | USB / Wi-Fi Web-XI REST | BLE Discovery + Web-XI REST/WS | Web-XI REST + Direct `.bkc` binary parsing | **Web-XI REST API** (`/WebXi/Applications/SLM`) | **Web-XI REST + SSE / WebSocket Stream** |
| **Hardware Keypad Mirroring** | Full 7-key D-pad + concentric circle | Virtual keyboard shortcuts | Minimal action controls | Minimal post-processing controls | **Authentic 7-key D-pad + shortcuts** | **Authentic 7-key D-pad + keyboard hotkeys** |
| **Virtual SLM Display** | Native framebuffer stream | Static snapshots | Optional small stream | None (Analytical post-processing) | **Direct PNG stream with discrete zoom & filters** | **Unscaled 100% bypass + Lanczos / Nearest 200%** |
| **Measurement Modes** | Broadband sound survey | Broadband reporting | Time-history survey + 1/3-octave logging | Post-processing & legal compliance rating | **Broadband + Dedicated 1/3-Octave** | **Dual-Split Time Profile + 1/3-Octave + Compliance** |
| **1/3-Octave Frequency Modes** | None (Broadband only) | Fixed 1/1 & 1/3-octave | 36 bands (6.3 Hz – 20 kHz) | 36 bands (Extended) + 12.5 Hz Normal | **3 Modes: Infra (1Hz), Extended (6.3Hz), Normal (12.5Hz)** | **3 Modes + Dual LZeq/LZF Bar+Line Rendering** |
| **Time-History Stepped Profile** | None | Simple trend line | **1-second stepped profile with Lmax/Lmin** | **High-density multi-parameter stepped profile** | Basic dynamic trend chart | **Stepped Profile with Marker Overlays & Scrub** |
| **Marker Ribbon & Exclusions** | None | Single marker note | **4-channel ribbon (M1, M2, M3, Exclude)** | **4-channel non-destructive marker roles** | Single Event Marker trigger | **4-channel ribbon + Back-Erase buffer** |
| **Back-Erase / Pre-Delay Buffer** | None | None | **5 s / 10 s retroactive pre-delay** | Retroactive timeline adjustment | None | **Configurable (3s / 5s / 10s) Back-Erase buffer** |
| **Objective Tonality Analysis** | None | None | Visual spectrum cursor check | **Automated ISO 1996-2 / DIN 45681 ($K_t$)** | Broadband difference ($L_{\text{Ceq}} - L_{\text{Aeq}}$) | **Automated ISO 1996-2 1/3-Octave $K_t$ Scan** |
| **Impulsivity Assessment** | None | Basic $L_{\text{AIeq}}$ readout | $L_{\text{AIeq}} - L_{\text{AFeq}}$ metric | **Multi-national: BS 4142, TA Lärm, DS/ISO/PAS 1996-3** | **Prominence metric $L_{\text{AIeq}} - L_{\text{AFeq}}$** | **$L_{\text{AIeq}} - L_{\text{AFeq}}$ + Fast 100ms logging detector** |
| **Residual Sound Correction** | None | None | None | **Logarithmic formula with 3-tier status cells** | None | **Logarithmic subtraction engine ($L_t - L_{\text{res}}$)** |
| **Automated Profile Search** | None | None | None | **7-mode search (Level, Tone, Impulse, Weather)** | None | **Threshold & Tonal Exceedance Search** |
| **Audio Capabilities** | Voice notes | None | **Live Wi-Fi audio stream to headphones** | **Pitch-corrected WSOLA scrub (2x to 16x)** | Audio format encoder studio (FLAC/AAC/Opus) | **Live audio preview + Export encoder studio** |
| **Export Formats** | Basic summary PDF | CSV / Excel basic | Summary PDF, CSV | **Excel COM/XML with formulas, Word SVG, PDF** | **PDF, Word (.docx), Excel (XLSX), CSV, JSON, HTML** | **Enhanced XLSX with embedded formulas & SVG Word** |

---

## 3. High-Value Architectural Patterns Discovered

### Pattern 1: Non-Destructive Mathematical Overlay (From Desktop Office BZ-7401)
In professional environmental noise software, raw telemetry values are **never modified or erased**. When an operator marks an interval as `Exclude` or applies a `Residual Sound Correction`:
$$\text{Raw Measurement} \xrightarrow{\text{immutable}} \text{Calculation Filter} \xrightarrow{\text{dynamic}} L_{\text{Aeq, residual-corrected}} \xrightarrow{+ K_t + K_i} L_r$$
- **HBKG Fit:** The SQLite database and memory buffers store the raw, certified telemetry received from Web-XI. The calculation engine processes markers as intervals $[t_{\text{start}}, t_{\text{end}}]$, re-evaluating $L_{\text{Aeq}}$ instantaneously whenever markers are toggled or modified.

### Pattern 2: Dual-Split Synchronized View (From iOS Enviro Noise Partner)
Rather than toggling between separate "Charts" and "Frequency Analysis" tabs, environmental surveying excels when the operator views:
- **Upper Half:** Stepped time-history profile ($L_{\text{Aeq}}$, $L_{\text{AFmax}}$, $L_{\text{AFmin}}$) across the entire session with interactive timeline scrubbing.
- **Lower Half:** 36-band 1/3-octave spectrum showing the exact frequency distribution corresponding to the selected time cursor position.
- **HBKG Fit:** Can be implemented as a dedicated **"Surveyor Split Studio"** or seamlessly integrated into the existing Frequency Analysis and Charts screens.

### Pattern 3: Retroactive Event Tagging with Pre-Delay Buffer (From iOS Enviro Noise Partner)
Operators cannot anticipate sudden noise events (barking dog, sirens, aircraft flyover). By the time the operator reacts, the initial peak has passed.
- **Mechanism:** The application maintains a continuous rolling 10-second FIFO buffer in memory. When the operator taps `Exclude`, the marker's start timestamp is set to:
  $$t_{\text{start}} = t_{\text{tap}} - \Delta t_{\text{pre-delay}} \quad (\text{where } \Delta t = 5\text{ s or } 10\text{ s})$$
- **HBKG Fit:** Requires adding a simple configurable rolling ring buffer of timestamps to the session controller.

### Pattern 4: Residual Sound Subtraction Engine (From Windows Desktop BZ-7401)
When measuring a specific target noise source in the presence of continuous background noise (traffic, wind, distant plant), the true specific sound level $L_{\text{spec}}$ must be calculated by logarithmic subtraction:
$$L_{\text{spec}} = 10 \log_{10} \left( 10^{\frac{L_{\text{total}}}{10}} - 10^{\frac{L_{\text{residual}}}{10}} \right)$$
- **Regulatory Rules (ISO 1996-2 / BS 4142):**
  1. If $\Delta L = L_{\text{total}} - L_{\text{residual}} > 10\text{ dB}$: Residual noise has negligible influence. Correction = $0\text{ dB}$ (No color / Normal).
  2. If $3\text{ dB} \le \Delta L \le 10\text{ dB}$: Valid logarithmic subtraction. Correction applied (Yellow status).
  3. If $\Delta L < 3\text{ dB}$: Target source is indistinguishable from residual noise. Maximum allowable correction is capped at $3.0\text{ dB}$, with a legal warning that the measurement is unreliable (Red status).

### Pattern 5: Dual-Element Spectrum Bar & Dynamic Line (From Physical SLM & User Specification)
The physical HBK 2255 / B&K 2245 instrument display renders 1/3-octave bands using a distinct dual-visual technique:
- **Tall Solid Bar ($L_{\text{Zeq}}$):** Represents the cumulative equivalent energy integrated over the measurement duration. Populates and updates **only when the instrument is actively measuring** (`Measuring` state).
- **Thin Dynamic Line / Whiskers ($L_{\text{ZF}}$):** Represents the fast instantaneous sound pressure level. It dances dynamically with real-time acoustic fluctuations at 4 Hz.
- **State Enforcement:** In `Idle` or `Stopped` state, cumulative $L_{\text{Zeq}}$ is dormant (or retains the final integrated value), while $L_{\text{ZF}}$ continues to stream live.

---

## 4. Categorized Feature Adoption Menu for HBKG Studio

To give you complete control over which capabilities to adopt into HBKG Studio, features are divided into four clear tiers:

```
┌────────────────────────────────────────────────────────────────────────┐
│                     HBKG FEATURE ADOPTION MENU                         │
├────────────────────────────────────────────────────────────────────────┤
│  [Tier 1: Essential Refinements & User-Specified Fixes]                │
│  [Tier 2: High-Impact Environmental Acoustics Features]                │
│  [Tier 3: Advanced Analytical & Inspection Tools]                      │
│  [Tier 4: Enterprise Desktop Post-Processing & Reporting]              │
└────────────────────────────────────────────────────────────────────────┘
```

---

### Tier 1: Essential Refinements & User-Specified Fixes (Immediate Priority)
*These address specific pending user requests and polish existing screens without altering architecture.*

- [ ] **1.1 Live Frequency Spectrum Dual-Layer Rendering ($L_{\text{Zeq}}$ Bar + $L_{\text{ZF}}$ Dynamic Line):**
  - Render $L_{\text{Zeq}}$ as the solid colored histogram bar (integrated over measurement time, active only when instrument is in `Measuring` state).
  - Render $L_{\text{ZF}}$ as a thin, high-contrast overlay line / crossbar that dances with real-time noise changes.
  - Automatically detect Web-XI state (`/WebXi/Applications/SLM/State`): if idle/stopped, $L_{\text{Zeq}}$ shows `---` or frozen final level, while $L_{\text{ZF}}$ continues live.
- [ ] **1.2 Dynamic Project & File Naming Logic:**
  - Replace hardcoded sample names (`211213 003`) with intelligent dynamic naming:
    - *Live Mode:* `<DeviceModel>_<DeviceSerial>_<YYYYMMDD_HHmmss>` (e.g., `HBK2255_001928_20260922_143000`).
    - *Loaded File Mode:* Original imported file name + timestamp.
    - *Custom User Name:* Editable text field in AppBar / Session header.
- [ ] **1.3 UI Theme Contrast & Glyph Visibility Overhaul:**
  - Fix `+` and `-` zoom button symbols: make them crisp and prominent (light color in dark mode, dark/black in light mode).
  - Fix "Save Video" button text color in dark mode (match the high-contrast dark text styling of the "Screenshot" button).
  - Enhance overall Light Mode aesthetic: darker typography, clear button borders/outlines, refined card elevations.
- [ ] **1.4 Octave Band Frequency Verification (UNCE Table Alignment):**
  - Verify starting frequencies: Extended range begins strictly at **6.3 Hz** (not 63 Hz).
  - Full range: 6.3 Hz to 20 kHz (36 bands) for Extended; 1 Hz to 20 kHz (44 bands) for Infra; 12.5 Hz to 20 kHz (33 bands) for Normal.
  - Ensure graph ticks, bar widths, and synchronized data table rows align 1:1 with the physical SLM's UNCE band list.

---

### Tier 2: High-Impact Environmental Acoustics Features (Core Architectural Value)
*These transform HBKG Studio from a remote screen viewer into a true environmental noise powerhouse.*

- [ ] **2.1 4-Channel Non-Destructive Marker Ribbon with Pre-Delay (Back-Erase):**
  - Add 4 marker buttons to Dashboard and Frequency Analysis:
    1. `Marker 1` (Blue – General Event)
    2. `Marker 2` (Yellow – Specific Source, e.g., Chiller / Compressor)
    3. `Marker 3` (Purple – Secondary Source)
    4. `Exclude` (Red – Contaminating noise, e.g., Siren, Dog bark, Aircraft)
  - Configurable **Pre-Delay Buffer** (Off, 3 s, 5 s, 10 s): Automatically backdates the start time of the marker when tapped.
  - Live exclusion recalculation: instantly displays $L_{\text{Aeq}}$ with and without excluded intervals.
- [ ] **2.2 Dual-Split Surveyor View (Time-History Profile + 1/3-Octave Spectrum):**
  - Synchronized split-screen layout on desktop:
    - Upper: Stepped 1-second time-history profile ($L_{\text{Aeq}}$, $L_{\text{AFmax}}$, $L_{\text{AFmin}}$) with colored marker strips.
    - Lower: 36-band 1/3-octave bar spectrum linked directly to the scrubbing cursor.
  - Scrubbing the upper profile updates the lower spectrum to reveal the exact frequency signature at that second.
- [ ] **2.3 Objective 1/3-Octave Tonality Detector (ISO 1996-2 / DIN 45681):**
  - Automatically evaluate adjacent band level differences:
    $$\Delta L = L_{\text{band}} - \frac{L_{\text{band}-1} + L_{\text{band}+1}}{2}$$
  - Trigger tonal flag when:
    - $\Delta L \ge 15\text{ dB}$ in low frequencies (25 Hz – 125 Hz)
    - $\Delta L \ge 8\text{ dB}$ in middle frequencies (160 Hz – 400 Hz)
    - $\Delta L \ge 5\text{ dB}$ in high frequencies (500 Hz – 10 kHz)
  - Highlight tonal bands with an amber/red warning marker and compute tonal penalty $K_t$ (2 to 6 dB).
- [ ] **2.4 Residual Sound Correction Engine:**
  - Allow designating any marked section as `Residual Sound` ($L_{\text{res}}$).
  - Automatically calculate specific source level: $L_{\text{spec}} = 10 \log_{10} (10^{L_{\text{tot}}/10} - 10^{L_{\text{res}}/10})$.
  - Visual status indicator:
    - *Green / None:* $\Delta L > 10\text{ dB}$ (Negligible residual impact).
    - *Yellow:* $3\text{ dB} \le \Delta L \le 10\text{ dB}$ (Corrected).
    - *Red:* $\Delta L < 3\text{ dB}$ (Unreliable / Capped at 3 dB).

---

### Tier 3: Advanced Analytical & Inspection Tools
*These elevate post-processing, navigation, and multi-parameter acoustic analysis.*

- [ ] **3.1 Day-Evening-Night ($L_{\text{den}} / L_{\text{dn}}$) Time Block Aggregator:**
  - Standard compliance periods:
    - Day: 07:00 – 19:00 (12 h)
    - Evening: 19:00 – 23:00 (4 h, +5 dB penalty)
    - Night: 23:00 – 07:00 (8 h, +10 dB penalty)
  - Automatically segment continuous measurement sessions into standardized 10-min, 15-min, 1-hour, or Day/Evening/Night blocks with overall rating levels ($L_r$).
- [ ] **3.2 Automated Profile Search Engine:**
  - Scan time-history sessions for:
    - *Level Exceedance:* $L_{\text{Aeq}} > X\text{ dB}$ for duration $> Y\text{ s}$.
    - *C-A Difference:* $L_{\text{Ceq}} - L_{\text{Aeq}} \ge 15\text{ dB}$ (low-frequency dominance scan).
    - *Impulsive Events:* $L_{\text{AIeq}} - L_{\text{AFeq}} \ge 2\text{ dB}$ or peak exceedance.
  - Automatically apply markers to all detected event intervals.
- [ ] **3.3 Live Audio Streaming Preview:**
  - Receive live audio stream over Wi-Fi from SLM endpoint (`/WebXi/Applications/SLM/AudioStream`).
  - Provide live headphone playback toggle with volume slider and mute control.

---

### Tier 4: Enterprise Desktop Post-Processing & Reporting
*These bridge HBKG Studio with formal engineering documentation.*

- [ ] **4.1 Advanced Excel Master Workbook Export:**
  - Generate multi-tab `.xlsx` with live formulas (`SUMPRODUCT`, `10*LOG10(...)`, `MAX`, `PERCENTILE`).
  - Tabs: *Project Summary*, *1s Time History*, *1/3-Octave Leq Matrix*, *Exclusions & Residuals*.
- [ ] **4.2 Microsoft Word SVG Report Template (`.docx`):**
  - Generate professional Word document with embedded vector SVG spectrum graphs and compliance check tables.
- [ ] **4.3 Multi-Measurement Project Comparator:**
  - Overlay up to 4 measurement sessions on the same time-history or frequency chart for before-and-after noise mitigation analysis.

---

## 5. Architectural Implementation Blueprint for HBKG Codebase

The following diagram illustrates how new features cleanly integrate into the existing Flutter architecture without disturbing existing modules:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                            HBKG STUDIO ARCHITECTURE                         │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  [ Presentation Layer ]                                                     │
│    ├── DashboardScreen (Live meters, indicators, quick keypad)               │
│    ├── SlmScreen (Zoomable display mirror, authentic 7-key D-pad)           │
│    ├── FrequencyAnalysisScreen (Dual-layer LZeq bar + LZF dynamic line)     │
│    ├── [NEW] SurveyorSplitView (Synchronized Time Profile + Spectrum)       │
│    ├── DataTableScreen (Scrollable 999-row live history)                    │
│    └── ExportCenterScreen (PDF, Word, Excel, CSV, JSON, HTML)               │
│                                                                             │
│  [ Business Logic & Calculation Engines ]                                   │
│    ├── WebXiController (State tracking: Idle vs Measuring vs Paused)        │
│    ├── [NEW] MarkerEngine (4-channel ribbons, 10s pre-delay back-erase)     │
│    ├── [NEW] ComplianceMathEngine (ISO 1996-2 Kt tonality, residual sub)   │
│    ├── [NEW] TimeBlockAggregator (Lden, Day/Evening/Night slicing)          │
│    └── AudioStudioController (FLAC / AAC / Opus media encoding)             │
│                                                                             │
│  [ Data Layer ]                                                             │
│    ├── WebXiService (HTTP REST client for /WebXi/Applications/SLM)          │
│    ├── DatabaseService (SQLite session persistence & raw sample storage)   │
│    └── ExportService (Document generators: PDF, XLSX, DOCX, CSV)            │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 6. Next Steps & Decision Recommendations

1. **Immediate Execution (Tier 1):**
   - Implement **Task 1.1** (Dual-layer $L_{\text{Zeq}}$ bar + $L_{\text{ZF}}$ dynamic line in Frequency Analysis with measuring-state gating).
   - Implement **Task 1.2** (Dynamic project/file naming).
   - Implement **Task 1.3** (UI theme contrast, `+`/`-` button glyph visibility, Save Video button styling).
   - Implement **Task 1.4** (Verify UNCE octave bands starting at 6.3 Hz).

2. **Strategic Choices (Tiers 2–4):**
   - Review the candidate list above and select which higher-tier features (Marker Ribbon with Back-Erase, Dual-Split View, ISO Tonality, Residual Sound subtraction) to schedule next.
