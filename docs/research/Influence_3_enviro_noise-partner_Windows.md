# Influence 3: HBK Enviro Noise Partner (Windows Desktop) – Architecture, Features & Post-Processing Guide

> **Document Identifier:** `Influence_3_enviro_noise-partner_Windows.md`  
> **Source Application:** Enviro Noise Partner PC Desktop Software (BZ-7401 / BZ-7400)  
> **Local Installation Path:** `C:\Users\Gadash\AppData\Local\Bruel_and_Kjaer_EnviroNoise_Partner\app-2.2.1\`  
> **Primary Executable:** `EnviroNoiseOffice.exe` (Version 2.2.1)  
> **Developer:** Hottinger Brüel & Kjær A/S (Virum, Denmark)  
> **Platform / Architecture:** Microsoft Windows Desktop (x64, .NET 8/9 / WPF / WinUI / MvvmCross runtime)  
> **Target Hardware:** B&K 2245 & HBK 2255 Sound Level Meters  
> **Target Instrument Verification Endpoint:** `http://192.168.137.214/WebXi/`  
> **Applicable Standards:** ISO 1996-1/2 (Environmental Noise), DIN 45681 (Tonal Evaluation), BS 4142 (Industrial Sound Assessment), DS/ISO/PAS 1996-3:2022 (Fast Logging Impulsivity), ISO 140-4 (Acoustic Insulation), NF S31-010 (French Tonalité Marquée), DM 16-03-1998 (Italian Environmental Noise), IEC 61672-1 Class 1, IEC 61260-1 Class 1 (CPB Octave Filters)

---

## 1. Executive Summary & Desktop Architecture

While the mobile apps (Noise Partner on Android and Enviro Noise Partner on iOS) serve as field controllers and remote data loggers, the **Enviro Noise Partner Windows Desktop Application** (`EnviroNoiseOffice.exe` / `BZ-7401`) is the analytical nerve center where raw acoustic measurements are transformed into legally defensible compliance reports.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                       HBK MEASUREMENT ECOSYSTEM FLOW                        │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│   [ Field SLM: 2245 / 2255 ] ──(Wi-Fi / BLE)──► [ Mobile App: iOS / Android ]│
│         │                                             │                     │
│         │  (Direct USB / Wi-Fi / LAN / Cloud / NAS)   │ (Project Share)     │
│         ▼                                             ▼                     │
│   ┌─────────────────────────────────────────────────────────────────────┐   │
│   │            ENVIRO NOISE PARTNER WINDOWS DESKTOP (BZ-7401)            │   │
│   ├─────────────────────────────────────────────────────────────────────┤   │
│   │ • Non-destructive marker editing & retroactive exclusion            │   │
│   │ • Automated rating level calculation: Lr = LAeq + Kt + Ki           │   │
│   │ • Pitch-corrected high-speed audio scrubbing & source verification  │   │
│   │ • Day-Evening-Night (Lden / Ldn) & custom report period slicing     │   │
│   │ • Advanced multi-cursor FFT & 1/3-octave harmonic analysis          │   │
│   │ • Automated Profile Search Engine (Level, Tones, Impulses, Weather) │   │
│   │ • Residual Sound Correction Engine with color-coded status          │   │
│   │ • Professional Excel template calculation & Word/PDF certification  │   │
│   └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Core Desktop Philosophy

1. **Non-Destructive Post-Processing:**  
   Raw measurement samples stored by the SLM in `.bkc` binary containers are inviolate. In the desktop application, markers, exclusions, tonality penalties, and time slices are applied as mathematical overlays. An operator can toggle an exclusion on or off, adjust start and stop times, or test different normative standards without altering the underlying raw physical samples.
2. **Audit Efficiency (High-Speed Pitch-Corrected Audio):**  
   Environmental surveys frequently span 24 to 72 continuous hours. Reviewing continuous audio in real time is commercially impractical. The desktop application incorporates a pitch-corrected scrub engine (playing audio at 2×, 4×, 8×, or 16× speed with vocal formant and pitch preservation), allowing acoustic consultants to audit an entire 8-hour night shift in under 30 minutes.
3. **Regulatory Mathematics Automation:**  
   Environmental reports require calculating complex penalization formulas:
   $$L_r = L_{\text{Aeq, residual-corrected}} + K_t + K_i$$
   where $K_t$ is the tonality penalty (ISO 1996-2 / DIN 45681) and $K_i$ is the impulsiveness penalty. The desktop software computes these values automatically across standardized report periods (10 min, 15 min, 1 hour, day, evening, night).
4. **Deep Office Workflow Integration:**  
   Rather than producing generic, unformatted CSV dumps, the desktop application directly drives Microsoft Excel via structured workbook templates containing pre-baked compliance macros, formulas, graphs, and corporate headers, as well as Microsoft Word templates with vector SVG graphics (`ReportTemplateSvg.docx`).

---

## 2. Verified Local Application Binary & Assembly Architecture

Direct structural inspection of the installed files on `C:\Users\Gadash\AppData\Local\Bruel_and_Kjaer_EnviroNoise_Partner\app-2.2.1\` reveals the core technology stack used by Brüel & Kjær:

| Subsystem | Underlying Assemblies / Libraries | Purpose & Engineering Role |
|---|---|---|
| **Core Executable** | `EnviroNoiseOffice.exe`, `EnviroNoiseOffice.dll` | Main application entrypoint, .NET 9 runtime host. |
| **SLM Communication** | `BK.Platform.Communication.WebXi.dll` | Authoritative Web-XI REST client handling HTTP/WebSocket telemetry with B&K 2245 & HBK 2255. |
| **Acoustic Data Container** | `BK.Platform.Data.FileFormat-Bkc.dll` | High-performance parser and serializer for the native `.bkc` binary measurement container format. |
| **Presentation & Themes** | `BK.Platform.Presentation.WPFStyles.dll`, `SXU.Shared.WPF.dll` | HBK official dark/light design system, vector icons, buttons, dialogs, and high-DPI scaling. |
| **Acoustic Charting Engine** | `OxyPlot.Wpf.dll`, `OxyPlot.dll` | High-performance WPF rendering for stepped time-history profiles, multi-trace envelopes, and 36-band CPB histograms. |
| **Audio Processing & DSP** | `CSCore.dll`, `NAudio.Core.dll`, `NAudio.Flac.dll` | Audio streaming, PCM sample playback, scrubbing, and sound-level synchronizer. |
| **Video & Media Playback** | `LibVLCSharp.dll`, `libvlc\`, `ffmpeg\` | High-definition video and multimedia playback for site inspection evidence. |
| **Spectral & FFT Math** | `FftSharp.dll` | Fast Fourier Transform calculation engine for high-resolution FFT spectra and narrow-band tonality analysis. |
| **Geographic Mapping** | `Microsoft.Maps.MapControl.WPF.dll` | Bing Maps WPF control for plotting SLM GPS coordinates, boundary perimeters, and photo locations. |
| **Document & Excel Exporters** | `DocumentFormat.OpenXml.dll`, `ExcelWriter.dll`, `OpenXmlPowerTools.dll`, `Microsoft.Office.Interop.Excel.dll`, `Microsoft.Office.Interop.Word.dll` | Tri-mode export engine (DOM, XmlWriter, COM Interop) driving Excel workbooks and Word SVG reports. |
| **Network & BLE Discovery** | `Zeroconf.dll`, `Plugin.BLE.dll` | mDNS / Bonjour zero-configuration network discovery and Bluetooth Low Energy handshaking. |
| **Auto-Updater** | `Squirrel.exe`, `SquirrelLib.dll` | Asynchronous background update deployment. |

---

## 3. Multi-Pane Desktop Workspace Architecture

The Windows application utilizes a high-efficiency multi-pane dashboard designed for high-resolution 1080p, 1440p, and 4K displays:

```
┌───────────────────────────────────────────────────────────────────────────────────────────────────────────┐
│ [≡] Project  View  Tools  Setup  Export  Help                HBK Enviro Noise Partner (BZ-7401)   [—][□][✕]│
├───────────────────────────────────────────────────────────────────────────────────────────────────────────┤
│ [📁 New] [📂 Open] [💾 Save] [💾 Save As] [📥 Import SLM] [📤 Export] [📄 Report] [✉️ Mail] [❓ Help]      │
├──────────────────────────┬────────────────────────────────────────────────────────┬───────────────────────┤
│ PROJECT BROWSER          │ CENTER DISPLAY TABS:                                   │ COLLAPSIBLE INSPECTORS│
│ [Select All]             │ [ Measurements ] [ Calculations ] [ Gallery ] [ Map ]  │                       │
├──────────────────────────┼────────────────────────────────────────────────────────┼───────────────────────┤
│ 📁 Boundary Survey 2026  │ UPPER OVERVIEW WINDOW (Timeline Context)               │ 🔍 PROFILE SEARCH     │
│  ├── 📄 Pos 1_Fence_Day  │ ───[██████████████████████████████████████████████]─── │ • Level Trigger       │
│  │   ├── ⦿ Total         ├────────────────────────────────────────────────────────┤ • Tonality (Auto)     │
│  │   ├── 📈 Profile (1s) │ LOWER DETAIL WINDOW: STEPPED PROFILE & CURSOR          │ • Difference (C - A)  │
│  │   ├── 📊 1/3 Octave   │ dB                                                     │ • Low Frequency       │
│  │   ├── 🎙️ Audio (WAV)  │ 100┼                                                   │ • Impulsivity (Fast)  │
│  │   └── 📷 Photos (2)   │  80┼                       ┌───────────┐               │ • Time Blocks (15m/1h)│
│  ├── 📄 Pos 1_Fence_Night│  60┼           ┌──┐        │           │     ┌──┐      │ • Weather (Wind/Rain) │
│  └── 📁 Calculations (3) │  40┼──────┌────┘  └────────┘           └─────┘  └───   │ ───────────────────── │
│      ├── 🧮 Tonality_1k  │  20┴──────┴─────────────────────────────────────────   │ 🏷️ MARKER SETTINGS    │
│      ├── 🧮 ResidualCorr │    12:00:00   12:15:00   12:30:00   12:45:00   13:00:00│ • Ambient (Summed)    │
│      └── 🧮 Impulses_01  │    Cursor: 12:25:14 | LAeq: 54.2 dB | LAFmax: 68.1 dB  │ • Residual (Subtracted│
│                          ├────────────────────────────────────────────────────────┤ • Background (Floor)  │
│                          │ MULTI-TRACK MARKERS & EXCLUSIONS TIMELINE              │ • Exclude (Rejected)  │
│                          │ [1: Ambient] [2: Residual] [3: Background] [4: Exclude]│ ───────────────────── │
│                          ├────────────────────────────────────────────────────────┤ 📐 POST-PROCESSING    │
│                          │ CPB 1/3-OCTAVE / FFT SPECTRAL INVESTIGATOR             │ • Residual Correction │
│                          │ dB                                                     │ • Tonality Standards  │
│                          │ 80┼                      █                             │ • FFT Setup (Lines)   │
│                          │ 60┼                    █ █ █                           │ ───────────────────── │
│                          │ 40┼                █ █ █ █ █ █ █                       │ 📷 ANNOTATIONS        │
│                          │ 20┼────█ █ █ █ █ █ █ █ █ █ █ █ █ █ █ █ █ █ █ █ █ █ █── │ • Gallery (Photos/Vid)│
│                          │     6.3   25   100  250   1k   4k   10k  20k   A   Z │ • Map (GPS Pin Drop)  │
│                          │     Selected Band: 1 kHz = 68.2 dB | ΔL = +11.4 dB (TONE)│ • Commentaries (Voice)│
│                          ├────────────────────────────────────────────────────────┤ • Field Notes (Text)  │
│                          │ HIGH-SPEED AUDIO SCRUBBER                              │ ───────────────────── │
│                          │ [ ▶ Play ] [ ⏸ Pause ] [ 1× ▼ ] [ 🔁 Loop ] ────────── │ 📊 REPORT SETTINGS    │
│                          │ 00:25:14 / 01:00:00 ───●────────────────────────────── │ • Template Selection  │
│                          │ Pitch Preserved Playback (WSOLA Engine: 1×, 2×, 4×, 8×)│ • Author & Metadata   │
├──────────────────────────┴────────────────────────────────────────────────────────┴───────────────────────┤
│ BOTTOM TASKS STATUS BAR: [ 📥 Web-Xi Import: 100868 (Complete) ] [ 📤 Excel Export: Ready ]               │
└───────────────────────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 4. Detailed Architectural Analysis of Desktop Panes

### Pane 1: Project Explorer & Measurement Hierarchy
* **Hierarchical Tree:**
  * Root Project Node: e.g., `Boundary Survey 2026`.
  * Folder Nodes: Allow grouping measurements by location, date, or regime (e.g., `Daytime Survey`, `Nighttime Baseline`, `Reference Measurements`).
  * Measurement Node: Contains sub-streams:
    * `Total`: Integrated broadband parameters.
    * `Profile (1s / 100ms)`: High-resolution time-history arrays.
    * `1/3 Octave / 1/1 Octave Spectrum`: Logged spectral arrays across all frequency bands.
    * `Audio Recordings`: Synchronized WAV clips.
    * `Annotations`: Embedded photographs, inspection checklists, and text notes.
  * Calculations Node: Lists all persistent user calculations (Tonality, Impulsivity, Residual Sound Corrections, and Time Blocks).
* **Batch Operations:** Allows dragging and dropping multiple measurement runs into a unified report group to calculate combined cumulative rating levels.

---

### Pane 2: Dual Synchronized Time-History & Spectral Profiler
* **Upper Overview Window:**
  * Displays the total duration of the selected survey runs, keeping the user oriented while zoomed in.
* **Lower Detail Window (Interactive Stepped Profile):**
  * Displays continuous time-history traces with user-selectable parameters:
    * Primary Trace: Stepped $L_{\text{Aeq}}$ (1 s or 100 ms).
    * Envelope Traces: $L_{\text{AFmax}}$ (peak envelope) and $L_{\text{AFmin}}$ (trough envelope).
    * Statistical Percentile Traces: $L_{10}$ (transient peaks), $L_{50}$ (median), $L_{90}$ (background acoustic floor), $L_{95}$.
    * Moving $L_{\text{Aeq}}$: Running Leq calculation across a sliding time window (e.g., sliding 15-minute average).
* **Lower Spectral Canvas:**
  * Displays the full 36-band 1/3-octave spectrum (6.3 Hz to 20 kHz) or high-resolution FFT spectrum.
  * **Time-Cursor Synchronization:** Dragging the cursor in the upper time-history profile updates the spectrum plot below in real time to show the exact frequency distribution at that specific second.
  * **Frequency-Cursor Synchronization:** Clicking any frequency band (e.g., 1000 Hz) in the spectrum plot displays that single frequency band's temporal evolution curve in the upper profile.

---

### Pane 3: Ground-Truth Marker System & Mathematical Functions

Enviro Noise Partner PC defines four functional marker roles that dictate exact regulatory calculations:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                       ENVIRO NOISE PARTNER MARKER ROLES                     │
├────────────────────┬────────────────────────────────────────────────────────┤
│ Marker Function    │ Mathematical Role & Definition                         │
├────────────────────┼────────────────────────────────────────────────────────┤
│ Ambient Sound      │ Total sound present (Target sound + all other sounds). │
│                    │ Summed ambient markers serve as the baseline for       │
│                    │ specific sound isolation.                              │
├────────────────────┼────────────────────────────────────────────────────────┤
│ Residual Sound     │ All sound other than the sound of interest. Summed     │
│                    │ residual markers are logarithmically subtracted from   │
│                    │ the ambient sum to derive Lspecific.                   │
├────────────────────┼────────────────────────────────────────────────────────┤
│ Background Sound   │ Typical residual sound when target source is inactive; │
│                    │ represents background acoustic floor (L90 benchmark).  │
├────────────────────┼────────────────────────────────────────────────────────┤
│ Exclude            │ Extraneous sound (siren, dog, plane, operator noise).  │
│                    │ Excluded epochs are completely omitted from energy     │
│                    │ integration without destroying raw samples.            │
├────────────────────┼────────────────────────────────────────────────────────┤
│ None               │ General descriptive event tag (no mathematical role).  │
└────────────────────┴────────────────────────────────────────────────────────┘
```

* **Interactive Features:**
  * **Automated Merge:** Overlapping markers of the same type are merged automatically upon creation or import.
  * **Keyboard Shortcuts:** Typing numbers `1` through `9` on the keyboard instantly applies corresponding marker types to selected profile spans.
  * **Spacebar Playback:** Pressing the spacebar instantly auditions the exact audio interval spanned by the selected marker.
  * **Interactive Trimming:** Grab cursor edges in the profile graph or double-click to edit timestamps with millisecond accuracy.

---

### Pane 4: High-Speed Audio Auditioning & Scrubbing Engine
* **Pitch-Corrected Time Compression (WSOLA Engine):**
  * Environmental noise recordings contain hours of steady-state hums and quiet ambient noise.
  * The desktop application incorporates a **Waveform Similarity Overlap-Add (WSOLA)** DSP engine.
  * Playback speeds: `0.5×`, `1.0×`, `2.0×`, `4.0×`, `8.0×`, and `16.0×`.
  * When running at 4× or 8× speed, the pitch is electronically preserved without the "chipmunk" distortion, allowing the consultant's ear to detect tonal whines or distinguishing source signatures in a fraction of the time.
* **Audio Scrubbing:** Clicking anywhere on the time-history curve instantly seeks the audio playback engine to that exact audio sample.

---

### Pane 5: Comprehensive Regulatory Summary Table
* Automatically segments the measurement into regulatory periods:
  * **Day:** 07:00 to 19:00 (or custom national standard).
  * **Evening:** 19:00 to 23:00.
  * **Night:** 23:00 to 07:00.
* For each interval, computes:
  * Gross $L_{\text{Aeq}}$, Excluded Duration, Net $L_{\text{Aeq}}$.
  * $L_{\text{AFmax}}$, $L_{\text{AFmin}}$, $L_{10}$, $L_{\text{50}}$, $L_{90}$, $L_{95}$.
  * $L_{\text{den}}$ (Day-Evening-Night compound metric with 5 dB evening penalty and 10 dB night penalty).
  * $L_{\text{dn}}$ (Day-Night compound metric).

---

### Pane 6: Context Inspector, Weather & Multimedia Gallery
* **Integrated Geographic Mapping:** Displays the SLM's GPS coordinates on an interactive satellite/street map (`Microsoft.Maps.MapControl.WPF.dll`).
* **Calibrated Weather Correlation:** Graphs wind speed, wind direction, temperature, and precipitation alongside sound levels from Vaisala MM-0316-A and MM-0256-A weather kits.
* **Multimedia Viewer:** Clickable gallery to view high-resolution site photographs, play recorded video clips via LibVLC, or review field checklists.

---

## 5. Automated Profile Search Engine (Seven Analytical Modes)

The PC software includes a sophisticated event-mining search engine that scans multi-hour profiles and automatically tags matching sections:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    PROFILE SEARCH CAPABILITY MATRIX                         │
├────────────────────┬────────────────────────────────────────────────────────┤
│ Search Mode        │ Analytical Criteria & Standards                        │
├────────────────────┼────────────────────────────────────────────────────────┤
│ 1. Level Trigger   │ Rising or falling slope threshold crossing (e.g.,      │
│                    │ LAF > 75 dB).                                          │
├────────────────────┼────────────────────────────────────────────────────────┤
│ 2. Tonality Search │ Automated scan locating all timestamps exhibiting a    │
│                    │ prominent tone according to ISO 1996-2 or DIN 45681.   │
├────────────────────┼────────────────────────────────────────────────────────┤
│ 3. Difference      │ Evaluates differential between two parameters (e.g.,    │
│                    │ LCeq - LAeq, LAIeq - LAeq).                            │
├────────────────────┼────────────────────────────────────────────────────────┤
│ 4. Low Frequency   │ Assesses low-frequency noise dominance via             │
│                    │ LCeq - LAeq >= 15 dB.                                  │
├────────────────────┼────────────────────────────────────────────────────────┤
│ 5. Impulsivity     │ • Simple: Spain RD 1367 (LAIeq - LAeq > 10 / 15 dB),   │
│                    │   Germany TA Lärm, Italy DM 16-03-1998 (> 6 dB).       │
│                    │ • Fast Logging (100 ms): DS/ISO/PAS 1996-3:2022 &      │
│                    │   BS 4142 slice analysis (30-min slices, Ki penalty).  │
├────────────────────┼────────────────────────────────────────────────────────┤
│ 6. Time Blocks     │ Divides measurement into consecutive fixed intervals   │
│                    │ (10 min, 15 min, 30 min, 1 hour).                      │
├────────────────────┼────────────────────────────────────────────────────────┤
│ 7. Weather Search  │ Scans Vaisala weather records for wind speed, wind     │
│                    │ direction, and rainfall using Boolean AND logic.       │
└────────────────────┴────────────────────────────────────────────────────────┘
```

---

## 6. Deep Dive: Advanced Post-Processing Algorithms

### A. Rating Level Calculation Engine (ISO 1996 / BS 4142)

The fundamental goal of environmental acoustic consulting is determining compliance with permitted boundary noise limits:

$$L_r = 10 \log_{10}\left( 10^{\frac{L_{\text{specific}}}{10}} \right) + K_t + K_i$$

Where:
1. **Specific Sound Level ($L_{\text{specific}}$):**  
   Computed by isolating target marker intervals and subtracting residual ambient background sound:
   $$L_{\text{specific}} = 10 \log_{10}\left( 10^{\frac{L_{\text{total}}}{10}} - 10^{\frac{L_{\text{residual}}}{10}} \right)$$
2. **Tonality Penalty ($K_t$):**  
   Automatically calculated via ISO 1996-2 / DIN 45681 FFT tone-to-noise audibility ($\Delta L_{ta}$). If a tone is detected, $K_t$ ranges between 2.0 dB and 6.0 dB.
3. **Impulsiveness Penalty ($K_i$):**  
   Derived from the difference between fast and impulse time weightings:
   $$L_{\text{AFTeq}} - L_{\text{Aeq}} \quad \text{or} \quad L_{\text{AIeq}} - L_{\text{Aeq}}$$
   If sudden impact noise (hammering, punch presses) is present, an impulsiveness penalty between 3.0 dB and 9.0 dB is added.

---

### B. Residual Sound Correction Engine

* **Standards Supported:** `ISO 1996-2`, `ISO 140-4`, `BS-4142:2014`, and `User defined`.
* **Color-Coded Status In Table View:**
  * **Red:** Level difference is less than minimum ($L_{\text{ambient}} - L_{\text{residual}} < \Delta L_{\text{min}}$). Maximum allowed correction applied.
  * **Yellow:** Level difference is between maximum and minimum. Logarithmic subtraction applied.
  * **No Color:** Level difference $> \Delta L_{\text{max}}$ (residual sound is negligible, no correction needed).
* All corrected parameters are saved as named "Calculations" under the project hierarchy.

---

### C. Objective Tonality Assessment Standards Matrix

Enviro Noise Partner PC provides authoritative compliance engines across both 1/3-octave and FFT domains:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    TONALITY COMPLIANCE STANDARDS IN PC APP                  │
├────────────────────────────┬────────────────────────────────────────────────┤
│ 1/3-Octave CPB Spectra     │ • ISO 1996-2:2017 (Simplified Step Method)     │
│                            │ • DM 16-03-1998 (Italian Equal Loudness ISO226)│
│                            │ • Tonalité marquée (NF S31-010 2016 - France)  │
├────────────────────────────┼────────────────────────────────────────────────┤
│ High-Resolution FFT Spectra│ • DIN 45681:2005 & DIN 45681 Ber 2:2006-08     │
│                            │ • ISO/TS 20065:2022(E) (Objective FFT Method)  │
│                            │ • ISO 1996-2:2007 (Annex C)                    │
│                            │ • Denmark 1984/1991 (Danish EPA Guidelines)    │
└────────────────────────────┴────────────────────────────────────────────────┘
```

---

### D. Advanced Multi-Cursor FFT & 1/3-Octave Cursors

For resolving complex industrial complaints (e.g., turbine gear whine, pump vibration, electrical transformer hum), the desktop software provides four specialized cursors:
1. **Delta Cursor ($\Delta$):** Measures level differences ($\text{dB}$) and frequency spans ($\Delta f$) between two arbitrary spectral bins.
2. **Harmonic Cursor:** Places a fundamental cursor ($f_0$) and automatically spawns markers at integer multiples ($2f_0$, $3f_0$, $4f_0, \dots$) to confirm rotational machinery harmonics.
3. **Sideband Cursor:** Places a carrier cursor ($f_c$) and symmetrical modulation sidebands ($f_c \pm f_m$) to detect mechanical gear mesh modulation.
4. **Reference Cursor:** Locks a horizontal reference line (e.g., legal boundary noise limit) across the entire spectrum or time-history plot.

---

### E. Multi-Engine Document Generation Architecture

The PC software avoids basic CSV outputs in favor of professional office automation:
* **Microsoft Word Reports (`.docx`):** Driven by `ReportTemplateSvg.docx` located in `ReportTemplates\`. Embeds vector SVG charts for lossless, publication-grade reporting.
* **Microsoft Excel Workbooks (`.xlsx`):** Driven by pre-configured Excel Master Files utilizing three switchable write pipelines:
  1. *OpenXML (DOM):* Memory-cached method for small to mid-sized surveys.
  2. *OpenXML (XmlWriter):* Low-memory sequential streaming method for massive multi-day logging callsets.
  3. *COM Interop:* High-speed direct automation of Microsoft Excel desktop instances (`Microsoft.Office.Interop.Excel.dll`).
* **Tab-Separated Values (`.txt`):** Formatted for direct import into acoustic propagation modeling suites (CadnaA, SoundPLAN, Predictor-LimA).

---

## 7. Web-XI REST API Integration for Windows Desktop

The physical sound level meter (`192.168.137.214`) interfaces directly with the Windows software via the Brüel & Kjær Web-XI protocol. The desktop application uses these specific Web-XI facilities:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    DESKTOP TO INSTRUMENT WEB-XI PIPELINE                    │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│   Windows Desktop (EnviroNoiseOffice.exe)       Target SLM (192.168.137.214)│
│                                                                             │
│   GET /WebXi/Applications/SLM/Projects ──────► Returns project directories  │
│   GET /WebXi/Applications/SLM/Projects/{id} ──► Downloads .bkc container    │
│   GET /WebXi/Applications/SLM/Setup ──────────► Verifies Class 1 calibration│
│   GET /WebXi/Applications/SLM/Outputs ────────► Real-time telemetry monitor │
│   PUT /WebXi/Applications/SLM/Setup ──────────► Syncs clock, setup templates│
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

1. **High-Speed Project Ingest:**
   * Uses HTTP chunked transfer to pull multi-gigabyte project archives containing 24-bit 48 kHz uncompressed WAV files and 100 ms logged profiles directly across Wi-Fi or USB.
2. **Instrument Clock Synchronization:**
   * Syncs the instrument's real-time clock (RTC) with network NTP or PC system time before initiating long-term field surveys.
3. **Calibration Audit Verification:**
   * Fetches `/WebXi/Applications/SLM/CalibrationHistory` to verify that an acoustic calibrator check (e.g., 94.0 dB ± 0.2 dB) was executed both before and after the survey, validating legal measurement integrity.

---

## 8. Comprehensive Platform Matrix: Android vs. iOS vs. Windows

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                           HBK PARTNER APPLICATION COMPARISON                            │
├──────────────────────────┬──────────────────────┬───────────────────┬───────────────────┤
│ FEATURE AREA             │ NOISE PARTNER        │ ENVIRO NOISE      │ ENVIRO NOISE      │
│                          │ (Android)            │ (iOS)             │ (Windows Desktop) │
├──────────────────────────┼──────────────────────┼───────────────────┼───────────────────┤
│ Primary Role             │ General Remote Ctrl  │ Mobile Surveying  │ Post-Processing & │
│                          │ & Screen Mirroring   │ & Logging Field   │ Legal Compliance  │
├──────────────────────────┼──────────────────────┼───────────────────┼───────────────────┤
│ Display Focus            │ Virtual SLM Screen   │ Live Time-History │ Multi-Pane Quad   │
│                          │ with Physical D-Pad  │ Stepped Profile   │ Analytical Studio │
├──────────────────────────┼──────────────────────┼───────────────────┼───────────────────┤
│ Spectrum Display         │ Mirrored Instrument  │ Dual Split:       │ Dual Synchronized │
│                          │ LCD Viewport         │ Profile + 1/3 Oct │ 1/3 Octave & FFT  │
├──────────────────────────┼──────────────────────┼───────────────────┼───────────────────┤
│ Event Markers            │ None                 │ 4-Channel Ribbon  │ Multi-Track Drag  │
│                          │                      │ (Pre-Delay Buffer)│ & Drop Timeline   │
├──────────────────────────┼──────────────────────┼───────────────────┼───────────────────┤
│ Marker Functions         │ N/A                  │ Ambient / Exclude │ Ambient, Residual,│
│                          │                      │                   │ Background, Excl  │
├──────────────────────────┼──────────────────────┼───────────────────┼───────────────────┤
│ Profile Search           │ None                 │ None              │ 7 Modes: Level,   │
│                          │                      │                   │ Tone, Diff, Low-F,│
│                          │                      │                   │ Impulse, Time, Wx │
├──────────────────────────┼──────────────────────┼───────────────────┼───────────────────┤
│ Tonality Assessment      │ None                 │ 1/3-Octave & FFT  │ Automated ISO,    │
│                          │                      │ Indicator         │ DIN, NF, DM, EPA  │
├──────────────────────────┼──────────────────────┼───────────────────┼───────────────────┤
│ Audio Auditioning        │ Voice Memos only     │ Live Audio Stream │ Pitch-Corrected   │
│                          │                      │ to Headphones     │ WSOLA 1×–16× Scrub│
├──────────────────────────┼──────────────────────┼───────────────────┼───────────────────┤
│ Time Partitioning        │ Single elapsed run   │ 10m/15m/1h Report │ Automated Lden,   │
│                          │                      │ Periods           │ Ldn, Day/Eve/Night│
├──────────────────────────┼──────────────────────┼───────────────────┼───────────────────┤
│ Reporting & Output       │ Basic Summary View   │ Email Project     │ Excel Master Files│
│                          │                      │ Container         │ Word SVG, PDF Cert│
└──────────────────────────┴──────────────────────┴───────────────────┴───────────────────┘
```

---

## 9. Concrete Adoption Roadmap & High-Value Ideas for HBKG Studio

The current **HBKG Studio** Flutter Windows application already has rock-solid foundations:
* Native Windows executable (`hbkg.exe`) with smooth 60 FPS desktop rendering.
* Direct physical connectivity to the B&K/HBK SLM at `192.168.137.214`.
* Real-time 36-band 1/3-octave frequency analysis (6.3 Hz to 20 kHz) with live cursor.
* Light and Dark high-contrast themes.

By adopting key desktop paradigms from **Enviro Noise Partner Windows**, HBKG Studio can evolve into an elite, all-in-one acoustic field monitor and post-processing studio **without sacrificing any current feature**:

### 1. Dual-Split View: Time-History Profile + 1/3-Octave Spectrum
* **Architecture:** In the Frequency Tab, introduce a split layout where the upper 40% shows the real-time $L_{\text{Aeq}}$ time-history curve (1-second steps) and the lower 60% shows the 36-band 1/3-octave bar chart.
* **Interactive Linking:** Clicking any frequency band in the spectrum pins that frequency's time-evolution in the upper plot.

### 2. Multi-Track Marker Ribbon with Pre-Delay (Back-Erase)
* **Architecture:** Add an ergonomic marker bar beneath the profile plot (`Ambient`, `Residual`, `Background`, `Exclude`).
* **Back-Erase Buffer:** Clicking `Exclude` marks the preceding 5 or 10 seconds as excluded. Excluded regions render as a shaded coral column with an orange-red highlight header.
* **Math Integration:** Excluded intervals are mathematically removed from the active session $L_{\text{Aeq}}$ in real time.

### 3. Automated ISO 1996-2 / 1/3-Octave Tonality Indicator
* **Architecture:** Implement an on-the-fly tonal evaluation algorithm on the 36 CPB bands. If any band exceeds its adjacent neighbors by the ISO thresholds (15 dB low, 8 dB mid, 5 dB high), render a prominent notification pill:  
  `[ ⚠️ Tonal Component Detected: 1 kHz (+11.4 dB) | Penalty Kt = +3.0 dB ]`.

### 4. Regulatory Report Period Aggregator ($L_{\text{den}}$, $L_{\text{day}}$, $L_{\text{eve}}$, $L_{\text{night}}$)
* **Architecture:** Add an automated summary table that slices continuous logging data into 15-minute, 1-hour, or Day/Evening/Night blocks, calculating Leq, Lmax, Lmin, L10, L90, and compound $L_{\text{den}}$.

### 5. Multi-Format Report Exporter (Excel & PDF)
* **Architecture:** Provide a one-click export button generating a professional Microsoft Excel sheet (`.xlsx`) containing tabular logging data, spectrum tables, and pre-formatted charts, as well as a clean PDF compliance certificate.

---

*End of Document `Influence_3_enviro_noise-partner_Windows.md`.*
