# HBKG — Modifications & Enhancements Specification

**Authoritative User Requirements Document**  
**Project:** HBKG — SLM Remote Desktop Studio for Open API of HBK 2255 & B&K 2245, by Gadash (Akila DJ)  
**Date:** 2026-09-19  
**Status:** Saved & Active for Implementation  

---

## 1. Demo Mode Isolation & Main App Realism
- **Demo is Secondary:** The demo simulation is functional, but it is not the main focus of HBKG.
- **Relocate Demo:** Move the Demo simulation into its own dedicated section/tab (e.g., `Demo Studio` / `Offline Simulation`).
- **Main App Purity:** Do NOT display demo or simulated data in the main application views (Dashboard, Live SLM Screen, Frequency Analysis, Data Table).
- **No Assumed / Fake Connected State:**
  - If no physical instrument is actively connected, do NOT display assumed info, mock serial numbers (e.g. `HBK-2255-001928`), or a fake "CONNECTED" badge.
  - Clearly display **"Disconnected"** or **"Searching / Offline"** with guidance to connect.
- **Demo Tab Scope:** Within the dedicated Demo tab, show all demo parameters, spectrum, and controls for offline evaluation.
- **Lightweight Demo Save:** Saving demo data should be simple and lightweight (main summary values only), rather than full disk logging.

---

## 2. Open API & Web-XI Protocol Alignment
- **Root URL (`http://<IP>/`):** Returns general device info and identification if connected to the network.
- **Display URL (`http://<IP>/display` or `http://<IP>/display/`):**
  - This is the exact endpoint for the live SLM screen display (not the root IP).
  - Supplies a continuously refreshing PNG / bitmap image.
- **Display Screenshot Capture:**
  - Capture and save high-resolution PNG screenshots directly from the incoming display stream at native resolution.
- **Display Video Recording:**
  - Capture incoming display

## Section 1: Display Stream & Native Pixel Dimensions (Verified)
- Native instrument display dimensions are confirmed: **240px wide × 320px tall** (3:4 portrait ratio).
- Physical display stream path: `http://<IP>/display/tmp/screenDump.png`.
- Default display scale: **200%** ($480 \times 640\text{ px}$).
- Discrete zoom sizes supported via prominent `+` and `-` buttons, preset selector dropdown, and `Ctrl +/-` shortcuts:
  - **25%** ($60 \times 80\text{ px}$)
  - **50%** ($120 \times 160\text{ px}$)
  - **75%** ($180 \times 240\text{ px}$)
  - **100%** ($240 \times 320\text{ px}$)
  - **150%** ($360 \times 480\text{ px}$)
  - **200%** ($480 \times 640\text{ px}$) — Default
  - **250%** ($600 \times 800\text{ px}$)
  - **300%** ($720 \times 960\text{ px}$)
  - **350%** ($840 \times 1120\text{ px}$)
  - **400%** ($960 \times 1280\text{ px}$)
- "Reset 200%" quick-action button restores the default scale when deviated.
- **Resizing / Interpolation Method Controls:**
  - A very small, compact button placed near the enlarged `+` and `-` zoom buttons allows configuring image scaling algorithms.
  - **100% Raw Bypass Guarantee:** At 100% zoom ($240 \times 320\text{ px}$), the display strictly renders the original incoming image unscaled without any improving measures, filtering, or interpolation (`FilterQuality.none`, `isAntiAlias: false`), completely ignoring chosen resizing methods.
  - **200% Initial Default:** When initially loaded at 200%, uses **Nearest Neighbor** (exact $2 \times 2$ pixel integer doubling for authentic crisp LCD screen rendering).
  - **Zoom Transition:** When `+` or `-` is pressed, the system automatically transitions to the default sharp upscaling method: **Sharper (Lanczos / Bicubic)**.
  - If zoomed to 150% and then returned to 200%, the sharp method (or user-selected method) remains active.
  - Supported algorithms:
    1. **Sharper (Lanczos / Bicubic)** — Advanced edge-preserving cubic reconstruction kernel (`FilterQuality.high`).
    2. **Nearest Neighbor** — Razor-sharp 1:1 pixel replication (`FilterQuality.none`).
    3. **Anti-Aliased** — Smooth anti-aliased reconstruction with mipmaps (`FilterQuality.medium`).
    4. **Smooth (Bilinear)** — Soft linear interpolation (`FilterQuality.low`).
    5. **Smart Auto** — Nearest Neighbor on integer scales (100%, 200%, 300%, 400%), Lanczos on fractional scales.

## Section 2: Hardware Keypad Controls & Keyboard Bindings
- **Action URLs:**
  - Up: `PUT http://<IP>/WebXi/Applications/SLM?Action=keyUp`
  - Down: `PUT http://<IP>/WebXi/Applications/SLM?Action=keyDown`
  - Left: `PUT http://<IP>/WebXi/Applications/SLM?Action=keyLeft`
  - Right: `PUT http://<IP>/WebXi/Applications/SLM?Action=keyRight`
  - Center Menu: `PUT http://<IP>/WebXi/Applications/SLM?Action=keyMenu`
  - Start / Pause: `PUT http://<IP>/WebXi/Applications/SLM?Action=StartPause`
  - Stop: `PUT http://<IP>/WebXi/Applications/SLM?Action=Stop`
- **Physical Keyboard Listeners:**
  - Keyboard Arrow keys (`↑`, `↓`, `←`, `→`) trigger directional navigation.
  - `Enter` / `M` triggers Center Menu / OK.
  - `Space` / `R` triggers Start / Pause.
  - `Esc` / `S` triggers Stop.
  - Show small key indicator labels directly on each on-screen button.

## Section 3: Video & Audio Studio Controls & Settings Defaults
- **Hardware Display Refresh Cycle (Verified):**
  - The HBK 2255 / 2245 instrument updates its internal display framebuffer `/display/tmp/screenDump.png` at **4 Hz** (every 250 ms, precisely synchronized with the 250 ms acoustic reporting interval).
  - Default video recording frame rate is **4 FPS (1x Native Default)** to match hardware telemetry without wasteful redundant frame duplication.
- **Video Frame Rate Options (Common & Practical Speeds):**
  - **1x Native Default:** 4 FPS (1:1 direct instrument refresh)
  - **Multipliers & Speeds:** 8 FPS (2x), 2 FPS (0.5x), 1 FPS (0.25x), 0.4 FPS (0.1x Slow-Mo / Timelapse)
  - **NTSC Broadcast Standards:** 60/1001 (59.94 FPS), 30/1001 (29.97 FPS), 24/1001 (23.976 FPS Film)
  - **Integer Standard Video Rates:** 60 FPS, 30 FPS, 24 FPS, 15 FPS, 10 FPS, 8 FPS, 4 FPS, 1 FPS (1-sec interval)
- **Runtime Recording Studio & Capture Panel:**
  - Container dropdown: **MP4 (Default)**, **MKV**, **MOV**.
  - Video Profile / Tuning: **Still Image (Optimized for SLM screen updates - Default)**, **Standard Video**, **High Quality / Lossless**.
  - Video Rate Control: Support both **CRF (Constant Rate Factor)** and **CQ (Constant Quantizer)** with explicit `Low Q` and `High Q` boundary labels.
  - Video Frame Rate selector on main media panel and export modal.
  - **Audio Encoding Controls & Advanced Parameters:**
    - Codec selector: **FLAC (Default)**, **AAC**, **Opus**, **None (Mute)**.
    - **Audio Quality Level:** Master (Lossless / 24-bit 48 kHz), High Quality (Hi-Res Default), Standard (192 kbps), Voice / Telemetry (64-128 kbps).
    - **Compression Effect / Effort / Efficiency Level (with Visual Indicators):**
      - Interactive 0–8 slider with real-time status badges:
        - Low (0–2): `Fast Encode (Low CPU, Larger File)` (Orange badge)
        - Medium (3–5): `Balanced CPU & Compression (Default)` (Blue badge)
        - High (6–8): `Max Compression Efficiency (Smallest File, High CPU)` (Green badge)
    - **Sampling Rates:** Input / Native (Passthrough), 96 kHz (Ultra Hi-Res), 48 kHz (Standard SLM Default), 44.1 kHz (CD Audio), 24 kHz (Telemetry), 16 kHz (Narrowband).
    - **Bit Depths:** Input / Native (Passthrough), 32-bit Float (Full Dynamic Range), 24-bit (Hi-Res Default), 16-bit (Standard Audio).
    - Codec-specific parameters:
      - **AAC:** Profiles (AAC-LC, HE-AAC v1/v2), Bitrate (64k to 320k), CBR/VBR.
      - **Opus:** Application profile (Audio/Music vs VoIP/Speech), Bitrate (32k to 256k), Frame size (20ms/40ms).
    - **Small Configure Button (`Icons.tune`):** Placed in the Display Capture & Recording Studio header, launching a comprehensive fine-tuning modal dialog for all video and audio export options.
- **Settings Tab — User-Configurable Defaults & Persistence:**
  - **SLM Screen Defaults:**
    - Default screen zoom level: **200% default** ($480 \times 640\text{ px}$), with discrete levels from 25% to 400%.
    - Default resizing / interpolation method: **Nearest Neighbor (Default for crisp 200% LCD)**, with options for Lanczos / Bicubic, Anti-Aliased, Bilinear, and Smart Auto.
    - Guaranteed 100% unscaled raw bypass regardless of configuration.
  - **Media Recording Defaults:**
    - Default video container (MP4 default).
    - Default video profile (Still Image default).
    - Default video frame rate (4 FPS 1x Native Default).
    - Default rate control (CRF default with level 18; CQ default with level 16).
    - Default audio track codec (FLAC default).
    - Default audio quality level (High Quality Hi-Res default).
    - Default audio compression effort (Level 5 Balanced default).
    - Default audio sampling rate (48 kHz default).
    - Default audio bit depth (24-bit default).
    - All choices persist across application restarts in `SharedPreferences`.

## Section 4: Telemetry Availability by Measurement State
- **Idle / Stopped State:** Instantaneous metrics (`LAF`, `LAS`, `LAI`, `LCF`, `LZF`) stream actively. Cumulative metrics (`LAeq`, `LCeq`, `LZeq`, `LAIeq - LAFeq`) return `-32768` (sentinel) and display `---` on both SLM screen and app.
- **Measuring / Active State:** Full cumulative integration values populate live.
- **Real Working Web-XI Endpoints (Verified on Hardware):**
  - `GET http://<IP>/webxi/Applications/SLM/State` — Retrieve measurement state (Idle, Measuring, Paused, Stopped).
  - `PUT http://<IP>/WebXi/Applications/SLM?Action=StartPause` — Start or pause measurement.
  - `GET http://<IP>/webxi/applications/SLM/Outputs/<Parameter>` — Returns integer values in **centibels (dB * 100)**:
    - Example: `$laf = Invoke-RestMethod -Uri "http://<IP>/webxi/applications/SLM/Outputs/LAF"`
    - Conversion formula: `dB_value = raw_integer / 100.0`
    - Supported outputs: `LAF`, `LAS`, `LAeq`, `LCeq`, `LCpeak`, `LZpeak`, `LAfeq`, `LAieq`, `1/3-octave spectrum`, etc.
- **Dynamic IP Resolution:**
  - IP must never be hardcoded. Use user-entered IP or auto-discovered network IP.
  - Default test hint: `192.168.137.178`.

---

## 3. UI Appearance & Top Window Controls
- **Theme Mode in Header:**
  - Place `System | Dark | Light` toggle buttons directly in the **top header of the main window** (app bar), not buried inside Settings.
  - The three buttons must have equal width and clean segmented appearance.
- **Color Palette in Settings:**
  - The accent color theme selector (HBKG Style, Colorful, Blue, Red, Green) remains in Settings.

---

## 4. About Dialog, Graphics & Clickable Links
- **Clickable Links:**
  - Make all external links interactive and clickable using `url_launcher` (Ko-Fi creator link `https://ko-fi.com/gadash`, project support `https://ko-fi.com/s/06caf1c2f0`, documentation, etc.).
- **Artistic Graphic Badges:**
  - Create vector/graphic visual treatments for **HBK-G** and **H-B&K-G**.
  - In these graphics, the hyphen `-` and ampersand `&` must be rendered in a distinct smaller font size.
  - Embed these graphics in the top background of the About window and use them across suitable sections of the app.

---

## 5. Professional 1/3-Octave Frequency Analysis
- **Acoustic Standards:**
  - Frequency analysis plots must follow the conventions of professional sound level meters and acoustic noise software (Brüel & Kjær, Cirrus Research, Norsonic, NTi Audio).
  - Render as a histogram-like bar spectrum with clear 1/3-octave center frequency tick labels.
  - Maintain a synchronized tabular data list alongside the plot (horizontal layout on desktop, vertical on mobile).
  - Modes: Extended (6.3 Hz – 20 kHz default), Infra-sound (1 Hz – 20 kHz), Normal (12.5 Hz – 20 kHz).
  - Display broadband **LAeq** and **LZeq** reference bars.

---

## 6. Data Provenance & Measurement Integrity
- **Primary Source is SLM:**
  - Main parameters and frequency graphs must use live and cumulative measurement data obtained directly from the physical SLM.
  - Do not substitute local calculations for SLM measurements.
  - Clearly label data sources on screen:
    - `[SLM Live]` for values queried from Web-XI.
    - `[Local Calc]` for derived values computed locally (e.g. `LCeq - LAeq`, `LAIeq - LAFeq`).
- **Subtle Logging:**
  - Local logging is an optional secondary feature. Do not make it intrusive or place it ahead of primary measurement tools.

---

## 7. Streamlined Safety & Permissions
- **Non-Destructive Auto-Permit:**
  - Default action: Automatically allow non-destructive / safe operational commands (Start/Pause, Add Marker, read queries) without interrupting the user with repeated confirmation modals.
  - Retain safety interlock only for consequential configuration changes.

---

## 8. Time History / Log, Layout Stability & Measurement Identification (Milestone 11)

### 8.1 4th Navigation Tab: "Time History / Log"
- **Nomenclature:**
  - Full Technical Section Title: **"Time History / Log"** (used in documentation, headers, dialogs).
  - Navigation Tab & Button Label: **"History"** (compact 7 characters, ideal for mobile bottom navigation).
- **Navigation Hierarchy:**
  - Placed strictly as the **4th tab** across both desktop NavigationRail and mobile bottom bar:
    1. Dashboard
    2. SLM Screen
    3. Frequency Analysis (1/3-Octave)
    4. **History** (Time History / Log)
    5. Connection (or Files)
    6. More (for remaining secondary screens)
  - Mobile bottom navigation bar updated to accommodate all first 5 tabs + More (total 6 buttons) with narrower padding and scaled labels to prevent viewport overflow.

### 8.2 Dual Logging Architecture
- **Mode 1: SLM Hardware Logging (Direct Instrument Profile)**:
  - Streams or reads log points directly from the physical B&K 2255 via Web-XI (`/WebXi/Applications/SLM/Sequences/SLM/Logging/`).
  - **Hardware Gating & Gating Feedback**: If SLM logging is disabled in the active measurement setup template (`ControlLoggingMode == 0` or missing feature), the button is visually grayed out. Tapping it shows an informational warning: *"Instrument logging is disabled in current template. Please enable logging on the SLM or use App Logging."* The app then automatically defaults to Mode 2.
- **Mode 2: App-Side Real-Time Logging (Local Rolling Buffer)**:
  - Continuously samples and stores short-term Leq ($L_{\text{Aeq},t}$, $L_{\text{Ceq},t}$, $L_{\text{Zeq},t}$) and instantaneous levels ($L_{\text{AF}}$, $L_{\text{AS}}$, $L_{\text{CF}}$, $L_{\text{ZF}}$).
  - Allows multi-parameter selection (e.g., plot $L_{\text{AF}}$ and $L_{\text{Aeq},t}$ simultaneously).
  - Memory Safeguards: Bounded in-memory rolling buffer (default 30 minutes) with optional disk logging for continuous unattended sessions to prevent memory leaks/overuse.

### 8.3 Time History Controls, Resolution & Summary
- **Weighting & Time Selectors**:
  - Frequency weighting checkboxes: **A, C, Z**.
  - Time weighting / mode selectors: **Fast (F), Slow (S), Impulse (I)**.
  - Interval / resolution selector: **100ms / 125ms** (Fast logging interval), **250ms, 500ms, 1s (default), 2s, 5s, 10s, 30s, 1 min**.
  - Horizontal viewport zoom spans: **1 min, 5 min, 15 min, 1 hour, Full measurement**.
- **Acoustic Summary Panel & Reference Line**:
  - Live summary statistics box: Cumulative $L_{\text{eq}}$, $L_{\text{max}}$, $L_{\text{min}}$, $L_{\text{peak}}$.
  - Horizontal reference line for cumulative $L_{\text{Aeq}}$ rendered across the time plot.

### 8.4 Marker Integration in Time History
- Prominent, enlarged acoustic event marker buttons (M1, M2, M3, Exclude) directly on this screen.
- Visual marker duration bars/ribbons drawn along the time axis matching marker colors (Yellow M1, Green M2, Cyan M3, Red Exclude).
- Configurable ribbon placement via settings: below timeline or above plot area.

### 8.5 Measurement Identification & File Naming Rules
- **UI Display Labels**:
  - Format: `2255-SN 01 (YYYY-MM-DD)` (e.g. `2255-100868 #18 (2026-11-13)`).
  - Date is appended after the measurement number across all UI display badges (Dashboard, SLM Console, Frequency, Markers, Files list, Export targets).
- **Physical Disk / Export File Naming (Strict Negative Constraint)**:
  - NEVER use arbitrary synthetic concatenated names like `SLM-SN_2026-11-12_01_textdescriptior.bkc`.
  - Maintain clean, standard Brüel & Kjær file naming (`YYYY_MM_DD_HH_MM_SS.total.bkc`, `ProjectName.enp`, `Measurement_01.bkc`).

### 8.6 Frequency Tab Graph Height Stabilization
- **Fixed-Height Container**: Reserve a constant vertical height for readout info cards above the 1/3-octave bar chart to eliminate all layout jitter when tones are detected or bands selected.
- **Selectable Readout Layout in Frequency Settings**:
  - **Two-Column (Side-by-Side)**: Manual inspection card left, Auto tone card right.
  - **Two-Row (Stacked)**: Compact stacked horizontal strips.

### 8.7 SLM Files Screen Default Collapsed Folders
- In `device_files_screen.dart` and `mobile_device_files_view.dart`, all date group folders (including today / last day) start **collapsed by default** (`initiallyExpanded: false`).
- Retain quick "Expand All" / "Collapse All" actions in the toolbar.

### 8.8 Mobile Dashboard Marker Controls
- Add the `Auto Push (ON/OFF)` toggle switch and manual `Push to SLM` action button to `MobileDashboardView` (`_buildAcousticMarkersSection`), matching the desktop and mobile SLM screen experiences.

---

## 9. Advanced Time History Controls, Custom Trace Styling & Log Archive Engine

### 9.1 Reordered Ergonomic Screen Hierarchy
- **Header Toolbar**: Title, Mode picker (SLM Hardware vs. App Real-Time), Transport buttons (**Start**, **Pause**, **Stop**, **Clear**), "Saved Logs" archive button, and **⚙ History Settings** button.
- **Noise Value Bar (Summary Statistics)**: Relocated above the plot and above the controls bar ($L_{\text{Aeq}}$, $L_{\text{Aeq},t}$, $L_{\text{AFmax}}$, $L_{\text{AFmin}}$, $L_{\text{Cpeak}}$).
- **Controls Bar**: Weighting checkboxes (A, C, Z), Time Selection (Fast, Slow, Impulse), Trace toggles (`LAeq,t (Interval Avg)`, `LAF`/`LAS`/`LAI`, `LCpeak`), `Log Interval` dropdown, Span dropdown.
- **Main Plot Card**:
  - Embedded toolbar with **dB Scale** (`Default` [10–90 dB] | `Extended` [0–150 dB] | `Auto` [10 dB steps]) and **`[📷 Save Plot ▾]`** action.
  - Clip indicators (`▲ CLIP >90 dB` / `▲ CLIP >150 dB`) with top clamp.
  - Zero-jitter fixed-time bucket waveform rendering and timeline marker ribbons.
- **Add Marker Bar**: Positioned directly beneath the plot card.

### 9.2 Session Transport & Clear Protocol
- **Default State**: Idle / stopped by default upon entering screen; plot displays clean standby instructions until user taps Start.
- **Start**: Initializes session and begins recording data points into buffer.
- **Pause / Resume**: Temporarily halts incoming point accumulation while preserving active buffer and view.
- **Stop**: Finalizes logging session, freezes plot, and auto-saves to disk.
- **Clear Session**: Single unified action with safety prompt: **"Save & Clear"** (default) vs. **"Discard"**.
- **Dual Timestamps**: Every `TimeHistoryPoint` records both `deviceTimestamp` (PC/phone local clock) and `slmTimestamp` (physical instrument clock from Web-XI stream).

### 9.3 Zero-Jitter Downsampling & Viewport Scaling
- **Fixed-Time Decimation**: Eliminates waveform jitter/oscillation by binning samples into fixed absolute time slots ($\lfloor t / \Delta t \rfloor$) instead of variable modulo decimation.
- **Proportional Span Fill**: Fixed spans ($30\text{m}$, $1\text{h}$) maintain full-window X-axes and fill proportionally (e.g. 15 minutes on a 1-hour span fills the first $25\%$).
- **"Auto" Span**: Starts at 1 minute, expanding by 1 minute increments ($\lceil t / 60 \rceil \times 60$) as elapsed time grows.

### 9.4 Vertical dB Scale Engine (Default | Extended | Auto)
- **`Default` (10 to 90 dB)**: $y_{\min} = 10, y_{\max} = 90$. Shows `▲ CLIP (>90 dB)` badge and red limit line when exceeded.
- **`Extended` (0 to 150 dB)**: $y_{\min} = 0, y_{\max} = 150$. Shows `▲ CLIP (>150 dB)` alert badge for high peaks.
- **`Auto`**: Starts at 20 to 80 dB baseline. Expands and contracts dynamically in discrete **10 dB steps** based on visible window.

### 9.5 Pause Behavior Controls & History Settings
- **Pause Display Modes**:
  1. `Show Timeline Gap`: Real-time clock continues; plot leaves blank area during pause.
  2. `Continuous (Exclude Pause Duration)`: Timer freezes during pause; traces continue where left off.
- **Pause Break Line**: Optional vertical dashed amber line with `❚❚ PAUSE` tag when continuing.
- **⚙ History Settings Dialog**:
  - Configures and persists all defaults (Weightings, Time Selection, Interval, Span, dB Scale, Ribbon Placement, Auto-save).
  - Trace Style Customizer for each plotted line:
    - **Color**: Palette presets + custom color picker.
    - **Thickness**: 3 levels (Thin: 1.2px, Medium: 2.2px, Thick: 3.5px).
    - **Style**: Solid, Dashed, Dotted.
    - **Smoothness**: Normal/Sharp (`isCurved: false`), Smooth (`curveSmoothness: 0.2`), Spline (`curveSmoothness: 0.35`).

### 9.6 Save Plot & Data
- Compact `[📷 Save Plot ▾]` button in chart toolbar.
- **Smart PNG Snapshot**: Captures clean report card via `RepaintBoundary` (header info, configuration strip, summary noise levels, chart canvas, and legend).
- **CSV Data Export**: Full numerical time series with dual timestamps and metadata.
- **Save Both**: Bundles PNG + CSV into `<defaultWorkingFolder>/history-saved/`.
- **5-Second Save Notification**: Displays a SnackBar with an "Open Folder" action button upon saving, matching existing app save facilities.

### 9.7 "Saved Logs" Archive Manager & Mode Change Guard
- Dedicated folder: `<defaultWorkingFolder>/history-saved/` (houses both log data files and plot images).
- Date-grouped expandable list, multi-selection, "Select All", "Select All in Date", Load into Plot, Export, Delete, and Open Folder.
- Warning alert dialog when changing logging mode or interval during an active session, auto-archiving the current log and resetting cleanly.


