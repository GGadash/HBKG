<p align="center">
  <img src="../assets/images/hbkg_logo.png" alt="HBKG Logo" width="480" />
</p>

# HBKG Studio - Comprehensive Operator & Developer Wiki

Welcome to the official documentation and technical wiki for **HBKG Sound Level Meter Studio (v2.0.0)**.

---

## 1. System Requirements & Compatibility

### Workstation Requirements
- **Operating Systems**:
  - Windows 10 / 11 (64-bit x64 / ARM64).
  - Android 11+ (API Level 30+).
- **RAM**: Minimum 4 GB (8 GB recommended for long recording sessions).
- **Disk Space**: 150 MB for core installation; additional storage for recorded video and high-resolution WAV/BKC files.
- **External Dependencies**:
  - **FFmpeg**: Required for high-efficiency H.264 video encoding and AAC/Opus/FLAC audio multiplexing. Place `ffmpeg.exe` in the application directory or system `PATH`.

### Hardware Instrument Compatibility
- **Primary Target**: HBK 2255 Sound Level Meter (Class-1, Web-XI Open Interface).
- **Compatibility Target**: B&K 2245 Sound Level Meter (Class-1, Web-XI Open Interface).
- **Connection Interfaces**: Local Wi-Fi (Instrument Access Point or Client Mode), Direct Ethernet (USB-C to LAN adapter, default static IP `192.168.137.214`).

---

## 2. Windows Distribution Packages & Installation

HBKG Studio supports multiple deployment formats for Windows workstations:

### 2.1 Portable Standalone ZIP Package (Recommended)
- **Archive Path**: `dist/HBKG_Studio_v2.0.0_Windows_x64_Portable.zip` *(~44.2 MB, available on GitHub Releases)*
- **Installation**: True zero-installation. Unzip to any folder (or run directly from a USB flash drive) and launch `hbkg.exe`.
- **Privileges**: No administrator permissions, UAC elevation, or registry entries required.
- **Contents**:
  - `hbkg.exe` (native host process runner)
  - `flutter_windows.dll` (rendering and platform engine)
  - `sqlite3.dll` & plugin DLLs (relational database engine)
  - `data/app.so` (compiled ~13.9 MB machine-code acoustic engine)
  - `data/flutter_assets` (fonts, icons, shaders)
  - `QUICK_START.txt`, `README.md`, `LICENSE`, `DISCLAIMER.md`, `THIRD_PARTY_NOTICES.md`

### 2.2 Local Release Directory
- **Path**: [`build/windows/x64/runner/Release/`](../build/windows/x64/runner/Release/)
- Direct output of `flutter build windows --release`. Can be run directly on the build machine or packaged for distribution.

### 2.3 Windows Setup Installer (Inno Setup)
- **Script**: [`windows/installer/hbkg_setup.iss`](../windows/installer/hbkg_setup.iss)
- **Output Executable**: `dist/HBKG_Studio_v2.0.0_Windows_x64_Setup.exe`
- **Features**: Standard Windows installation wizard for enterprise desktops. Installs into `C:\Program Files\HBKG Studio`, creates Start Menu and Desktop shortcuts, and registers an uninstaller in Windows *Settings -> Apps*.

---

## 3. Hardware Connectivity & Diagnostics

### Connecting to the Instrument
1. Power on the HBK 2255 or B&K 2245 sound level meter.
2. Connect your workstation to the meter's Wi-Fi network or plug via Ethernet cable.
3. Launch HBKG Studio and navigate to the **Connection** tab.
4. Enter the instrument's IP address (default fallback hint: `192.168.137.214`).
5. Click **Connect**. HBKG queries `GET /WebXI/v1/device` to verify firmware, model name, and communication readiness.

---

## 3. Screen-by-Screen Operator Guide

### 3.1 Dashboard
- **Instantaneous Readout**: High-visibility digital sound level readout for $L_F$, $L_S$, $L_I$, and short-term $L_{\text{eq},t}$.
- **Broadband Weighting Switcher**: Instant switching between A, C, and Z frequency weightings.
- **Measurement Control Bar**: Start, Pause, Resume, and Stop controls with safety confirmation.
- **GPS Coordinates**: Displays active latitude, longitude, altitude, and satellite lock status.

### 3.2 SLM Screen (Mirrored Display & Recording)
- **High-FPS Mirroring**: Streams the physical meter's graphical display in real time (up to 4 Hz native refresh).
- **Screenshot Capture**:
  - Click **Capture Screenshot (PNG)** to save an uncompressed image of the instrument screen.
  - Automatically formats the filename with project, site, and timestamp tokens.
- **Video Recording**:
  - Click **Record Video (MP4)** to start immediate screen capture.
  - Configure encoding parameters via the gear icon or the **Settings** tab.
  - **10-Preset x264 Effort Slider**: Choose between `0: Ultrafast` up to `9: Placebo` (Default: **`6: Slow`** for optimal file compression).
  - **Default Silent Video (`-an`)**: Video recording defaults to no audio track for compact file size.
  - **Audio Multiplexing**: When enabled, choose between **AAC** ($192\text{ kbps}$ default), **Opus** ($128\text{ kbps}$ default), or **FLAC** (Lossless, middle default **`5/8`**).

### 3.3 Frequency Analysis (1/3-Octave Histograms)
- **Three Operational Modes**:
  1. **Live Mode**: Displays real-time short-term Leq ($L_{\text{eq},t}$) in bars and instantaneous levels ($L$) in horizontal cap markers. Cumulative values are grayed out.
  2. **Measuring Mode**: Displays cumulative Leq ($L_{\text{Aeq}}$, $L_{\text{Ceq}}$, $L_{\text{Zeq}}$) and statistical percentiles ($L_{10}$, $L_{50}$, $L_{90}$) in bars; short-term Leq or $L$ in cap markers.
  3. **Saved Mode**: Analyzes loaded `.bkc` or JSON measurement records.
- **Multi-Weighting Overlap & Visual Order**:
  - Bars overlay in standard acoustic order: **Z behind $\rightarrow$ C middle $\rightarrow$ A on top**.
  - Percentiles overlay: **$L_{10}$ behind $\rightarrow$ $L_{50}$ middle $\rightarrow$ $L_{90}$ on top**.
- **Acoustic Reversal Highlight**:
  - In frequency bands where A-weighting exceeds Z or C (e.g. $2\text{ kHz} - 4\text{ kHz}$ due to ear sensitivity), HBKG automatically renders contrasting borders and luminance highlights to preserve readability.
- **Nominal Frequencies**:
  - Normal (33 bands: $12.5\text{ Hz} - 20\text{ kHz}$)
  - Extended (36 bands: $6.3\text{ Hz} - 20\text{ kHz}$)
  - Infrasound (44 bands: $1\text{ Hz} - 20\text{ kHz}$)

### 3.4 Data Table & Trends
- Real-time tabular log displaying timestamped samples, broadband Leq values, peak sound pressure ($L_{\text{peak}}$), and active ISO event markers.
- Filter, search, and jump to specific acoustic events.

### 3.5 Acoustic Event Markers & Reporting (ISO 1996 / ENP Specification)
- **4 Standard Acoustic Event Marking Categories**:
  - **M1 (Yellow)**: Ambient (Default: `M1: Ambient`, customizable e.g. `Music`, `Traffic`).
  - **M2 (Blue)**: Residual (Default: `M2: Residual`).
  - **M3 (Green)**: Background (Default: `M3: Background`).
  - **M4 (Red)**: Exclude (Default: `M4: Exclude`).
- **Customizable Labels**: All 4 marker channels can be customized to project-specific event names in the Marker Custom Labels dialog, or reset to ISO 1996 defaults.
- **Pre-Delay & Post-Delay Buffering**:
  - Retroactively captures the sound event 5 seconds before the operator pressed the button, ensuring transient onset profiles are fully preserved.
- **Enlarged Touch-Friendly Clear Button**:
  - High-contrast amber warning styling, 34px height and enlarged touch pill designed for responsive field operation with work gloves.
- **Marker Auto-Clearing Lifecycle Workflows** (Configurable in Settings):
  1. *Prompt after Export / Save (Default)*: Prompts to clear session markers immediately after export to prevent cross-measurement contamination.
  2. *Double-tap Stop button when idle*: Double-tapping Stop clears previous markers.
  3. *Prompt on New Measurement Start*: Prompts on new measurement start.
  4. *Manual Only*: Keeps markers until manually cleared.
- **Multi-Format Export & Publication-Ready HTML Reporting**:
  - **Interactive Event Marker HTML Report** (`<baseName>.markers.html`): 9-column metrology table, inverted timeline tracks (Lane 4 Exclude at top down to Lane 1 Ambient at bottom), interactive dynamic vertical time grid controls, light/dark themes, and monochrome high-contrast print mode (`🎨 Color / 🔲 Mono`).
  - **Time History & Marker Visual HTML Report** (`<baseName>.history_plot.html`): Standalone interactive SVG time-series plot with grouped legend (`Total (SLM):`, `Total (Calc):`, `Live:`, `Markers:`), curve toggling, and 3 marker modes (`Top Line`, `Bottom Line`, `Full Area`).
  - **Sidecar JSON and CSV**: `<name>.markers.json` and `<name>.markers.csv` with active marker intervals and ISO 8601 timestamps.
  - **Complete Bundle (PNG + CSV + HTML)**: One-click export bundling high-res plot image, IEEE CSV (with `Active_Markers` column and marker header block), and interactive HTML report sharing the same timestamped base filename.

### 3.6 Project Metadata & Web-XI Push
- Organizes project records with standard hierarchy:
  1. **GPS**: Latitude, Longitude, Altitude
  2. **Point**: Measurement point or station identifier
  3. **Site/Location**: Industrial facility or address
  4. **Project**: Environmental study code
  5. **Operator**: Acoustician name
  6. **Client**: Project sponsor
- **Web-XI Push**: Pushes metadata directly into the instrument's internal non-volatile memory slots.

### 3.7 Device Files Catalog
- Browse files stored directly on the sound level meter's internal SD card.
- Download `.bkc` spectrum files, `.wav` audio recordings, and `.csv` logs directly to the workstation working directory.

### 3.8 Settings & Working Folder
- Configure working folder paths for screenshots, videos, and exports.
- Toggle save confirmation prompts.
- Select UI theme (Material 3 Dark / Light / Acoustic High-Contrast).
- Power management: keep screen awake during active measurement sessions.
- **Android System Navigation Bar Mode**: Configure bottom 3-button navigation behavior (`Auto/System`, `Hide/Immersive`, `Show`).
- **Demo Studio Audio Playback & Device Speaker**: Configure routing of simulation audio to device speaker/headphones, default playlist directory, and loop behavior.

### 3.9 Demo Studio & Real Audio File Playback Engine
- **Acoustic Profile Selection**:
  - **Custom Actual Audio File / Playlist**: Playback real recorded audio tracks (`.opus`, `.mp3`, `.aac`, `.wav`, `.flac`) with dynamic broadband and 1/3-octave spectrum modeling.
  - **Event-Based Profiles**: Traffic noise, bird song, construction, impulsive hammer strikes, industrial machinery.
  - **Synthesized Colored Noise**: Pink noise ($-3\text{ dB/oct}$), Brown noise ($-6\text{ dB/oct}$), White noise ($0\text{ dB/oct}$), Blue noise ($+3\text{ dB/oct}$), Grey noise (psychoacoustic inverted equal-loudness contour), and $1\text{ kHz}$ reference test tone.
- **Playlist Management**:
  - Reorderable list view with drag-and-drop handles and manual move up/down controls.
  - Alphabetical sorting and track shuffle.
  - Automatic scanning of default `audio/` directory with instant inclusion of newly added files.
- **Playback Controls & Loop Modes**:
  - Full transport controls: Play, Pause, Stop, Previous Track, Next Track, and Seek scrubber.
  - Three loop modes: **Loop Playlist (Default)**, **Loop Current Track**, and **No Loop**.
- **Level & Gain Calibration**:
  - Output volume slider ($0\% - 100\%$).
  - SPL dB gain stepper ($\pm 20\text{ dB}$) to calibrate simulated sound pressure levels to source recording dynamics.
- **Physical Speaker Streaming**:
  - Direct routing to PC or phone hardware speakers, enabled by default with toggle in Settings.
- **Dedicated Audio Playback Studio Window**:
  - Floating/modal workstation view exposing advanced playlist management, audio file inspection, and synthetic generator presets.

---

## 4. Mobile Workstation & Touch Ergonomics

### 4.1 Mobile Viewports & Screen Aspect Ratios
- **Responsive Layout**: Designed for single-hand mobile operations across modern aspect ratios from **18:9 to 21:9** (e.g. 1080x2340 px, 1080x2400 px, 1440x3120 px).
- **Navigation Bar Integration**: Never forces full-screen or auto-hides the Android system navigation bar by default.

### 4.2 Mobile Dashboard
- **Horizontal LAF Bar**: Quick-glance live sound pressure level (10–90 dB default, 0–140 dB extended).
- **4-Part Parameter HUD**:
  - *Top-Left Hero Card*: Enlarged $L_{\text{Aeq}}$ label and numeric readout.
  - *Secondary Metrics*: 6 single-row horizontal rectangles displaying $L_{\text{AF10}}$, $L_{\text{AF50}}$, $L_{\text{AF90}}$, $L_{\text{Cpeak}}$, $L_{\text{AIeq}} - L_{\text{AFeq}}$, and $L_{\text{CFeq}} - L_{\text{AFeq}}$.
- **"Display All Parameters" Screen**:
  - Tapping from the customization menu opens a dedicated live view of all meter metrics.
  - Interactive font sizing stepper (`-`, `+`, reset) and multi-touch pinch-to-zoom (0.7x to 2.5x).
- **Transport Controls Row**:
  - Ordered to match physical HBK 2255 / B&K 2245 meters: **`Lock`, `Stop`, `Pause`, `Start`**.
- **Enlarged 1/3-Octave Canvas**:
  - Height increased 50% to 80 dp for improved touch scrubbing; lower sections default to collapsed accordions.

### 4.3 Mobile Mirrored SLM Console
- **Adjustable Split View**: Fluid draggable divider between mirrored LCD and remote D-pad keypad; includes a reset button on the divider line.
- **Pinch-to-Zoom Indicator**: Fixed top-right overlay hint (`Pinch 1x–4x`).
- **Capture Controls**: Unified dark/light slate recording and screenshot buttons.

### 4.4 Mobile Frequency Analysis
- **Grouped Mode Total Column**: Dynamically splits into 1, 2, or 3 equal-width columns without inter-bar gaps when Z, C, and A are enabled.
- **Overlap Mode**: Physics-compliant overlay order (Z behind $\rightarrow$ C middle $\rightarrow$ A top) with 1.0 dp contrast outline for acoustic inversions.
- **Gated Measuring Mode**: Cumulative Leq in bars with floating short-term/instantaneous caps; displays informational toast and remains in Live mode if no active run is detected.
- **Saved Mode**: Modal sheet loader with options to open measurements from instrument internal memory or phone storage.

### 4.5 Connectivity Topologies
HBKG supports 3 primary network architectures:
1. **Instrument AP Mode**: Connect the mobile phone or PC directly to the sound level meter's built-in Wi-Fi broadcast (default AP IP: `192.168.1.1`).
2. **Hotspot / LAN (Wi-Fi)**: Create a Wi-Fi mobile hotspot on the phone or PC and connect the sound level meter to it (default IP subnet: `192.168.137.x`).
3. **Shared Infrastructure Wi-Fi / Router / LAN**: Both device and meter connect to the same router or corporate Wi-Fi network; HBKG's Subnet Discovery scans the local `/24` subnet for active meters.

### 4.6 Battery Telemetry
- Physical meter battery metrics are polled continuously from `/WebXi/Device/Battery`.
- Displays real-time charge percentage (%), current draw/charging rate (mA), and voltage (V) on both desktop and mobile status bars.

---

## 5. Sound Level Meter (SLM) Parameter Mapping & Metrological Specification

HBKG Studio is engineered for strict adherence to international acoustics standard **IEC 61672-1:2013** and the native **Brüel & Kjær / HBK Web-XI** Open API specification.

### 5.1 Fundamental Acoustic Physics & Detector Principles

| Parameter Dimension | Standard Definition | Acoustic Physics & Time Basis | Telemetry Cadence |
| :--- | :--- | :--- | :--- |
| **Fast Time Weighting ($F$)** | IEC 61672-1 | Exponential detector with time constant **$\tau = 125\text{ ms}$**. Accurately tracks rapid fluctuations in ambient acoustic pressure. | Broadcast at **$250\text{ ms}$** cadence ($\approx 4\text{ Hz}$) in Sequence 100/101. |
| **Slow Time Weighting ($S$)** | IEC 61672-1 | Exponential detector with time constant **$\tau = 1000\text{ ms}$ ($1\text{ s}$)**. Dampens rapid acoustic fluctuations to assess steady industrial noise. | Broadcast at **$250\text{ ms}$** cadence in Sequence 101/104. |
| **Impulse Time Weighting ($I$)** | IEC 61672-1 / DIN 45681 | Asymmetric exponential detector: **$\tau_{\text{rise}} = 35\text{ ms}$** and **$\tau_{\text{fall}} = 1500\text{ ms}$**. Captures transient impact and impulsive events. | Broadcast at **$250\text{ ms}$** cadence in Sequence 101/107. *(Note: $35\text{ ms}$ is the analog filter rise constant, not the network rate).* |
| **Short-Term Leq ($L_{\text{eq},1\text{s}}$)** | IEC 61672-1 | True linear energy integration over rolling sub-interval **$T = 1.0\text{ s}$**. No exponential weighting filter applied. | Evaluated and updated every **$1.0\text{ s}$** interval. |
| **Cumulative Leq ($L_{\text{eq},\text{Total}}$)** | IEC 61672-1 | Cumulative continuous energy integration over the entire elapsed measurement run **$T = \text{Run}$**. | Continuously integrated while measuring; returns sentinel `-32768` (`'---'`) when idle or paused. |
| **True Peak Sound Pressure ($L_{\text{peak}}$)** | IEC 61672-1 | Direct absolute instantaneous peak sound pressure detector with rise time **$< 50\,\mu\text{s}$**. | Rolling 1s peak updated live; cumulative maximum peak held during active run. |

### 5.2 Physical SLM Master Parameter Mapping Catalog

HBK 2255 instruments advertise up to **182 output parameters** via `/WebXi/Applications/SLM/Outputs`. The table below defines the mapping used across HBKG Studio desktop and mobile interfaces:

| Key Symbol | Desktop Display Label | Mobile Display Label | Web-XI Output Key | Detector / Time Basis | Live / Idle Mode | Measuring Mode |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **LAF (250ms)** | Fast LAF Level (250ms) | Fast LAF (250ms) | `LAF` (Seq 100/101) | $\tau = 125\text{ ms}$ (Fast) | Active Live Stream (~4 Hz) | Active Live Stream (~4 Hz) |
| **LCF (250ms)** | Fast LCF Level (250ms) | Fast LCF (250ms) | `LCF` (Seq 101/102) | $\tau = 125\text{ ms}$ (Fast) | Active Live Stream (~4 Hz) | Active Live Stream (~4 Hz) |
| **LZF (250ms)** | Fast LZF Level (250ms) | Fast LZF (250ms) | `LZF` (Seq 101/103) | $\tau = 125\text{ ms}$ (Fast) | Active Live Stream (~4 Hz) | Active Live Stream (~4 Hz) |
| **LAS (250ms)** | Slow LAS Level (250ms) | Slow LAS (250ms) | `LAS` (Seq 101/104) | $\tau = 1000\text{ ms}$ (Slow) | Active Live Stream (~4 Hz) | Active Live Stream (~4 Hz) |
| **LCS (250ms)** | Slow LCS Level (250ms) | Slow LCS (250ms) | `LCS` (Seq 101/105) | $\tau = 1000\text{ ms}$ (Slow) | Active Live Stream (~4 Hz) | Active Live Stream (~4 Hz) |
| **LZS (250ms)** | Slow LZS Level (250ms) | Slow LZS (250ms) | `LZS` (Seq 101/106) | $\tau = 1000\text{ ms}$ (Slow) | Active Live Stream (~4 Hz) | Active Live Stream (~4 Hz) |
| **LAI (250ms)** | Impulse LAI Level (250ms) | Impulse LAI (250ms) | `LAI` (Seq 101/107) | $\tau_{\text{rise}} = 35\text{ ms}, \tau_{\text{fall}} = 1.5\text{ s}$ | Active Live Stream (~4 Hz) | Active Live Stream (~4 Hz) |
| **LCI (250ms)** | Impulse LCI Level (250ms) | Impulse LCI (250ms) | `LCI` (Seq 101/108) | $\tau_{\text{rise}} = 35\text{ ms}, \tau_{\text{fall}} = 1.5\text{ s}$ | Active Live Stream (~4 Hz) | Active Live Stream (~4 Hz) |
| **LZI (250ms)** | Impulse LZI Level (250ms) | Impulse LZI (250ms) | `LZI` (Seq 101/109) | $\tau_{\text{rise}} = 35\text{ ms}, \tau_{\text{fall}} = 1.5\text{ s}$ | Active Live Stream (~4 Hz) | Active Live Stream (~4 Hz) |
| **LAeq (1s)** | 1-Second Live LAFeq | 1s LAFeq | `LAeq` (Seq 101/110) | Linear Integration $T = 1.0\text{ s}$ | Active 1s Rolling Leq | Active 1s Interval Leq |
| **LCeq (1s)** | 1-Second Live LCFeq | 1s LCFeq | `LCeq` (Seq 101/111) | Linear Integration $T = 1.0\text{ s}$ | Active 1s Rolling Leq | Active 1s Interval Leq |
| **LZeq (1s)** | 1-Second Live LZFeq | 1s LZFeq | `LZeq` (Seq 101/112) | Linear Integration $T = 1.0\text{ s}$ | Active 1s Rolling Leq | Active 1s Interval Leq |
| **LASeq (1s)** | 1-Second Live LASeq | 1s LASeq | `LASeq,1s` (Optional) | Slow Detector $T = 1.0\text{ s}$ | `---` (Template dependent) | Active 1s Interval Leq |
| **LCSeq (1s)** | 1-Second Live LCSeq | 1s LCSeq | `LCSeq,1s` (Optional) | Slow Detector $T = 1.0\text{ s}$ | `---` (Template dependent) | Active 1s Interval Leq |
| **LZSeq (1s)** | 1-Second Live LZSeq | 1s LZSeq | `LZSeq,1s` (Optional) | Slow Detector $T = 1.0\text{ s}$ | `---` (Template dependent) | Active 1s Interval Leq |
| **LAIeq (1s)** | 1-Second Live LAIeq | 1s LAIeq | `LAIeq,1s` (Optional) | Impulse Detector $T = 1.0\text{ s}$ | `---` (Template dependent) | Active 1s Interval Leq |
| **LCIeq (1s)** | 1-Second Live LCIeq | 1s LCIeq | `LCIeq,1s` (Optional) | Impulse Detector $T = 1.0\text{ s}$ | `---` (Template dependent) | Active 1s Interval Leq |
| **LZIeq (1s)** | 1-Second Live LZIeq | 1s LZIeq | `LZIeq,1s` (Optional) | Impulse Detector $T = 1.0\text{ s}$ | `---` (Template dependent) | Active 1s Interval Leq |
| **LAeq (Total)** | Total (Cumulative) LAFeq | Total LAFeq | `LAeq_Total` | Linear Integration $T = \text{Run}$ | `---` (Total Sentinel `-32768`) | Cumulative Total Leq |
| **LCeq (Total)** | Total (Cumulative) LCFeq | Total LCFeq | `LCeq_Total` | Linear Integration $T = \text{Run}$ | `---` (Total Sentinel `-32768`) | Cumulative Total Leq |
| **LZeq (Total)** | Total (Cumulative) LZFeq | Total LZFeq | `LZeq_Total` | Linear Integration $T = \text{Run}$ | `---` (Total Sentinel `-32768`) | Cumulative Total Leq |
| **LASeq (Total)** | Total (Cumulative) LASeq | Total LASeq | `LASeq_Total` | Slow Integration $T = \text{Run}$ | `---` (Total Sentinel `-32768`) | Cumulative Slow Leq |
| **LCSeq (Total)** | Total (Cumulative) LCSeq | Total LCSeq | `LCSeq_Total` | Slow Integration $T = \text{Run}$ | `---` (Total Sentinel `-32768`) | Cumulative Slow Leq |
| **LZSeq (Total)** | Total (Cumulative) LZSeq | Total LZSeq | `LZSeq_Total` | Slow Integration $T = \text{Run}$ | `---` (Total Sentinel `-32768`) | Cumulative Slow Leq |
| **LAIeq (Total)** | Total (Cumulative) LAIeq | Total LAIeq | `LAIeq_Total` | Impulse Integration $T = \text{Run}$ | `---` (Total Sentinel `-32768`) | Cumulative Impulse Leq |
| **LCIeq (Total)** | Total (Cumulative) LCIeq | Total LCIeq | `LCIeq_Total` | Impulse Integration $T = \text{Run}$ | `---` (Total Sentinel `-32768`) | Cumulative Impulse Leq |
| **LZIeq (Total)** | Total (Cumulative) LZIeq | Total LZIeq | `LZIeq_Total` | Impulse Integration $T = \text{Run}$ | `---` (Total Sentinel `-32768`) | Cumulative Impulse Leq |
| **LCpeak (1s)** | 1-Second Live LCpeak | 1s LCpeak | `LCpeak,1s` (Seq 101/116) | True Peak Detector $< 50\,\mu\text{s}$ | Active 1s Rolling Peak | Active 1s Rolling Peak |
| **LCpeak (Meas)** | Total (Cumulative) LCpeak | Total LCpeak | `LCpeak_Max` | True Peak Detector $< 50\,\mu\text{s}$ | `---` (Total Sentinel `-32768`) | Peak Hold Max (OVLD if $>143\text{ dB}$) |
| **LZpeak (1s)** | 1-Second Live LZpeak | 1s LZpeak | `LZpeak,1s` (Seq 101/117) | True Peak Detector $< 50\,\mu\text{s}$ | Active 1s Rolling Peak | Active 1s Rolling Peak |
| **LZpeak (Meas)** | Total (Cumulative) LZpeak | Total LZpeak | `LZpeak_Max` | True Peak Detector $< 50\,\mu\text{s}$ | `---` (Total Sentinel `-32768`) | Peak Hold Max |
| **LApeak (1s)** | 1-Second Live LApeak | 1s LApeak | `LApeak,1s` (Optional) | True Peak Detector $< 50\,\mu\text{s}$ | `---` (Template dependent) | Active 1s Rolling Peak |
| **LApeak (Meas)** | Total (Cumulative) LApeak | Total LApeak | `LApeak_Max` | True Peak Detector $< 50\,\mu\text{s}$ | `---` (Total Sentinel `-32768`) | Peak Hold Max |
| **LAFmax (Meas)** | Total (Cumulative) LAFmax | Total LAFmax | `LAFmax` | $\tau = 125\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Max Hold |
| **LCFmax (Meas)** | Total (Cumulative) LCFmax | Total LCFmax | `LCFmax` | $\tau = 125\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Max Hold |
| **LZFmax (Meas)** | Total (Cumulative) LZFmax | Total LZFmax | `LZFmax` | $\tau = 125\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Max Hold |
| **LAFmin (Meas)** | Total (Cumulative) LAFmin | Total LAFmin | `LAFmin` | $\tau = 125\text{ ms}$ Min Hold | `---` (Total Sentinel `-32768`) | Measurement Min Ambient Floor |
| **LCFmin (Meas)** | Total (Cumulative) LCFmin | Total LCFmin | `LCFmin` | $\tau = 125\text{ ms}$ Min Hold | `---` (Total Sentinel `-32768`) | Measurement Min Hold |
| **LZFmin (Meas)** | Total (Cumulative) LZFmin | Total LZFmin | `LZFmin` | $\tau = 125\text{ ms}$ Min Hold | `---` (Total Sentinel `-32768`) | Measurement Min Hold |
| **LASmax (Meas)** | Total (Cumulative) LASmax | Total LASmax | `LASmax` | $\tau = 1000\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Max Hold |
| **LASmin (Meas)** | Total (Cumulative) LASmin | Total LASmin | `LASmin` | $\tau = 1000\text{ ms}$ Min Hold | `---` (Total Sentinel `-32768`) | Measurement Min Hold |
| **LCSmax (Meas)** | Total (Cumulative) LCSmax | Total LCSmax | `LCSmax` | $\tau = 1000\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Max Hold |
| **LCSmin (Meas)** | Total (Cumulative) LCSmin | Total LCSmin | `LCSmin` | $\tau = 1000\text{ ms}$ Min Hold | `---` (Total Sentinel `-32768`) | Measurement Min Hold |
| **LZSmax (Meas)** | Total (Cumulative) LZSmax | Total LZSmax | `LZSmax` | $\tau = 1000\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Max Hold |
| **LZSmin (Meas)** | Total (Cumulative) LZSmin | Total LZSmin | `LZSmin` | $\tau = 1000\text{ ms}$ Min Hold | `---` (Total Sentinel `-32768`) | Measurement Min Hold |
| **LAImax (Meas)** | Total (Cumulative) LAImax | Total LAImax | `LAImax` | $\tau = 35/1500\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Max Hold |
| **LAImin (Meas)** | Total (Cumulative) LAImin | Total LAImin | `LAImin` | $\tau = 35/1500\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Min Hold |
| **LCImax (Meas)** | Total (Cumulative) LCImax | Total LCImax | `LCImax` | $\tau = 35/1500\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Max Hold |
| **LCImin (Meas)** | Total (Cumulative) LCImin | Total LCImin | `LCImin` | $\tau = 35/1500\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Min Hold |
| **LZImax (Meas)** | Total (Cumulative) LZImax | Total LZImax | `LZImax` | $\tau = 35/1500\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Max Hold |
| **LZImin (Meas)** | Total (Cumulative) LZImin | Total LZImin | `LZImin` | $\tau = 35/1500\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Min Hold |
| **LAF1** | Total Percentile LAF1 | Total LAF1 | `LAF1` | Cumulative distribution | `---` / Historical distribution | Cumulative L1 Percentile |
| **LAF5** | Total Percentile LAF5 | Total LAF5 | `LAF5` | Cumulative distribution | `---` / Historical distribution | Cumulative L5 Percentile |
| **LAF10** | Total Percentile LAF10 | Total LAF10 | `LAF10` | Cumulative distribution | `---` / Historical distribution | Cumulative L10 Percentile |
| **LAF50** | Total Percentile LAF50 | Total LAF50 | `LAF50` | Cumulative distribution | `---` / Historical distribution | Cumulative L50 Median |
| **LAF90** | Total Percentile LAF90 | Total LAF90 | `LAF90` | Cumulative distribution | `---` / Historical distribution | Cumulative L90 Floor |
| **LAF95** | Total Percentile LAF95 | Total LAF95 | `LAF95` | Cumulative distribution | `---` / Historical distribution | Cumulative L95 Percentile |
| **LAF99** | Total Percentile LAF99 | Total LAF99 | `LAF99` | Cumulative distribution | `---` / Historical distribution | Cumulative L99 Percentile |
| **LAS10** | Total Percentile LAS10 | Total LAS10 | `LAS10` | Cumulative distribution | `---` / Historical distribution | Cumulative LAS10 Percentile |
| **LAS50** | Total Percentile LAS50 | Total LAS50 | `LAS50` | Cumulative distribution | `---` / Historical distribution | Cumulative LAS50 Median |
| **LAS90** | Total Percentile LAS90 | Total LAS90 | `LAS90` | Cumulative distribution | `---` / Historical distribution | Cumulative LAS90 Floor |
| **LCF10** | Total Percentile LCF10 | Total LCF10 | `LCF10` | Cumulative distribution | `---` / Historical distribution | Cumulative LCF10 Percentile |
| **LCF50** | Total Percentile LCF50 | Total LCF50 | `LCF50` | Cumulative distribution | `---` / Historical distribution | Cumulative LCF50 Median |
| **LCF90** | Total Percentile LCF90 | Total LCF90 | `LCF90` | Cumulative distribution | `---` / Historical distribution | Cumulative LCF90 Floor |
| **LZF10** | Total Percentile LZF10 | Total LZF10 | `LZF10` | Cumulative distribution | `---` / Historical distribution | Cumulative LZF10 Percentile |
| **LZF50** | Total Percentile LZF50 | Total LZF50 | `LZF50` | Cumulative distribution | `---` / Historical distribution | Cumulative LZF50 Median |
| **LZF90** | Total Percentile LZF90 | Total LZF90 | `LZF90` | Cumulative distribution | `---` / Historical distribution | Cumulative LZF90 Floor |
| **LAIeq - LAFeq** | Impulsive (LAIeq - LAFeq) | KI (LAI - LAF) | Differential | Impulse vs Fast Energy Balance | Live Differential | Cumulative KI Penalty |
| **LCFeq - LAFeq** | Low-Freq (LCFeq - LAFeq) | LCFeq - LAFeq | Differential | C-Weight vs A-Weight Balance | Live Differential | Cumulative Balance |
| **LZeqTaiSIL** | Speech Interference (SIL) | SIL (Speech) | `SIL` | Octave Band Arithmetic Mean | `---` (Template dependent) | Cumulative Speech Index |
| **StdDev** | Acoustic Std Dev (StdDev) | StdDev (σ) | `StdDev` | Standard Deviation (σ) | `---` (Template dependent) | Cumulative Deviation |
| **SEL** | Sound Exposure Level (LAE) | SEL (LAE) | `LAE` | Normalized to $T_0 = 1\text{ s}$ | `---` (Total Sentinel `-32768`) | Cumulative Sound Exposure |
| **LCE** | Sound Exposure Level (LCE) | LCE (Sound) | `LCE` | Normalized to $T_0 = 1\text{ s}$ | `---` (Total Sentinel `-32768`) | Cumulative Sound Exposure |
| **LZE** | Sound Exposure Level (LZE) | LZE (Sound) | `LZE` | Normalized to $T_0 = 1\text{ s}$ | `---` (Total Sentinel `-32768`) | Cumulative Sound Exposure |
| **TWA** | Time-Weighted Average (8h) | TWA (8-Hour) | `TWA` | 8-Hour Workday Projected | `---` (Total Sentinel `-32768`) | Projected 8h TWA |
| **DOSE** | Accumulated Noise Dose % | Noise Dose % | `DOSE` | Daily Exposure Percentage | `---` (Total Sentinel `-32768`) | Cumulative Noise Dose % |
| **LAeq,mov** | Moving-Window Leq (Sliding) | LAeq,mov | `LAeq,mov` | Rolling Window Buffer | Rolling Buffer Leq | Rolling Buffer Leq |

---

## 6. Verification & Testing Standards

HBKG includes an extensive automated test suite covering 280+ automated unit and widget tests:
- `enp_project_export_test.dart`: Schema v19 project.dat XML generator, companion bundling with GPS preservation, and working .enp / .np 7-Zip container packaging.
- `slm_gps_geotagging_test.dart`: Sequence 141 & 142 binary reading, 48-byte in-place IEEE-754 patching, and companion metadata XML generation.
- `tool/gps_bkc_enp_test.dart`: Local BKC save file verification script for developer fixture directories.
- `dashboard_parameter_enhancements_test.dart`: 4-part hero parameter layout, parameter catalog, and 5-destination navigation bar.
- `mobile_dashboard_test.dart`: Mobile dashboard HUD, single-scroll responsiveness, and all-parameters live screen.
- `mobile_frequency_test.dart`: Mobile spectrum scrubber, 3-mode gating, and multi-weighting total columns.
- `mobile_slm_console_test.dart`: Mirrored LCD streaming, draggable divider, and remote D-pad.
- `mobile_connection_test.dart`: Subnet discovery, AP guidance, and quick presets.
- `frequency_and_storage_test.dart`: Multi-weighting spectra, IEC 61672 curve checks, storage persistence.
- `marker_engine_test.dart`: Pre-delay buffers, active duration calculation, sidecar serialization.
- `metadata_and_file_naming_test.dart`: Web-XI slot payloads, sanitization, timestamp formatting.
- `settings_defaults_test.dart`: Parameter defaults, x264 effort presets, FLAC middle compression.
- `video_encoding_test.dart`: FFmpeg parameter validation and self-contained MP4 generation.
- `webxi_client_test.dart`: Network endpoints and Web-XI protocol compliance.
- `widget_test.dart`: Navigation rail, dashboard smoke tests, and DemoEngine simulations.

---

## 7. SLM Hardware GPS, BLE Provisioning & ENP / NP Project Container Integration

### 7.1 Instrument 'About Data' & Internal Hardware GPS
- **Hardware Telemetry Readout**: Displays transducer model, serial number, factory/field sensitivity ($mV/Pa$), calibration date, instrument serial, hardware/software revisions, and meter clock directly from `/WebXi/Applications/SLM/Outputs`.
- **Internal GPS Sequences**: Monitors physical receiver coordinates logged in Sequences 141 (Latitude) and 142 (Longitude).
- **Active Satellite Acquisition**: Includes an active acquisition trigger button that commands the meter (`PUT /WebXi/Applications/SLM/Setup` with `{"ServiceGpsLocation": 1}`) to actively scan and acquire satellite lock.
- **Strict Separation of Coordinates**: Clearly labels and distinguishes internal SLM Hardware GPS from Host/Mobile Metadata GPS.

### 7.2 Bluetooth Low Energy (BLE) & Wi-Fi Provisioning
- **BLE Discovery & Pairing**: Scans and connects to HBK 2255 and B&K 2245 devices using BLE GATT services.
- **Assisted-GPS (A-GPS) Telemetry**: Feeds continuous location fixes from the host smartphone or laptop directly into the meter's internal position subsystem over BLE.
- **Wi-Fi Provisioning**: Allows scanning, saving, and transmitting external Wi-Fi SSID and passphrase credentials to the meter over BLE or Web-XI (`PUT /WebXi/Applications/SLM/Setup`).

### 7.3 BKC Geotagging & NAS Companion Bundling
- **SLM GPS Preservation**: Preserves native meter coordinates by default without alteration (`<baseName>-HBKG.total.bkc`).
- **Binary In-Place Geotagging**: For files saved indoors or without satellite lock, replaces uninitialized `-DBL_MAX` sentinel values with true 64-bit Little-Endian IEEE-754 coordinates without altering file length or structure (`<baseName>-GPS-HBKG.total.bkc`).
- **Companion File Bundling**: Bundles companion `metadata.xml`, `setup.xml`, `system.xml`, and `markers.bkc` side-by-side or as ZIP archives for direct Windows NAS folder share ingest.

### 7.4 Native Enviro Noise Partner (.enp) & Noise Partner (.np) Project Containers (Experimental)
- **Experimental Reverse-Engineering Notice**: Project container packaging (`.enp`/`.np`), custom binary marker injection (`markers.bkc`), and SLM Web-XI attachment uploads are experimental features under continuous development. Due to proprietary Brüel & Kjær schema variations and undocumented internal .NET serialization requirements, generated archives may fail to open or display marker tracks in official desktop applications (such as Enviro Noise Partner for Windows).
- **Schema v21 Project Generator**: Generates official `project.dat` XML conforming to Brüel & Kjær schema version 21 with embedded JSON `MeasurementNames`.
- **Complete Measurement Hierarchy**: Assembles `Meas\<Guid>\MeasurementFiles\` containing total BKC, companion XMLs, and root `CompressedRecordings.7z`.
- **7-Zip Container Archiving**: Packages the directory tree into `.enp` or `.np` archives using native `7z.exe` or high-performance deflate.

---

## 8. Master Project Documentation, Specifications & Visual Asset Index

This section serves as the master catalog and navigation index for all project documentation, specifications, workflows, and visual reference assets available across the HBKG repository.

### 8.1 Progress Tracking & Milestone Roadmaps
Documents tracking development milestones, completed functionality, and upcoming tasks:

- [PROJECT_STATUS.md](history/PROJECT_STATUS.md): **Milestone Status & Progress Record**: Summarizes the current engineering state, working features across all 9 views, native Windows 64-bit release binary verification, and test results.
- [NEXT_TASKS.md](history/NEXT_TASKS.md): **Task Checklist (Done vs. Pending)**: Actionable checklist tracking completed foundation items (`[x]` Tasks 1.1–6.3) and pending deliverables (`[ ]` Tasks 7.1–7.3: Android APK distribution and on-site hardware validation).
- [04_ANDROID_IMPLEMENTATION_PLAN_AND_ROADMAP.md](mobile_android/04_ANDROID_IMPLEMENTATION_PLAN_AND_ROADMAP.md): **Mobile Execution Roadmap**: Phased mobile implementation plan featuring a Mermaid Gantt timeline across 6 sequential engineering phases.
- [MODIFICATIONS_NEEDED.md](history/MODIFICATIONS_NEEDED.md): **Modification Log & Backlog**: Historical record of requested enhancements, layout adjustments, and acoustic bug fixes.
- [DECISIONS.md](history/DECISIONS.md): **Architecture Decision Records (ADR)**: Context and justification for key technology choices (Flutter/Dart unified framework, SQLite persistence, and Web-XI transport).

### 8.2 Master Technical Specifications & Requirements
In-depth requirements and formal engineering specifications:

- [HBKG_Master_Requirements_Development_Specification_AG_v1.5.md](research/HBKG_Master_Requirements_Development_Specification_AG_v1.5.md): **Master Requirements Specification (107 KB)**: The comprehensive baseline specification detailing all 20+ functional modules, acoustic formulas, and REST/WebSocket endpoints.
- [01_ANDROID_MOBILE_REQUIREMENTS_AND_ARCHITECTURE.md](mobile_android/01_ANDROID_MOBILE_REQUIREMENTS_AND_ARCHITECTURE.md): **Mobile Requirements & Constraints**: Ergonomic thumb-zone optimization, portrait/landscape handling, background measurement services, and Android storage permissions.
- [SLM_Tonal_Detection_v1_1.md](specs/SLM_Tonal_Detection_v1_1.md): **Tonal Detection Specification (81 KB)**: ISO 1996-2 / DIN 45681 acoustic standard specification for tone identification, critical band calculation, masking noise levels, and $K_T$ penalty scoring.
- [HBK_2255_Screen_On_Off_WebXI_Specification_v1_1.md](specs/HBK_2255_Screen_On_Off_WebXI_Specification_v1_1.md): **Hardware Display Power Specification (48 KB)**: Protocol documentation for controlling the physical instrument LCD backlight and power state via Web-XI commands.
- [HBK_2255_GPS_WebXI_Integration.md](specs/HBK_2255_GPS_WebXI_Integration.md): **Hardware GPS & Clock Integration**: Technical guide for reading hardware Sequences 141/142, injecting A-GPS coordinates, and synchronizing instrument time.
- [SLM_WEBXI_PARAMETERS_FILES_AND_SAFE_CONTROLS_QUICK_GUIDE.md](specs/SLM_WEBXI_PARAMETERS_FILES_AND_SAFE_CONTROLS_QUICK_GUIDE.md): **Web-XI Quick Reference**: Summary guide of available hardware endpoints, parameter mapping, and safe operation limits.

### 8.3 System Architecture, Wireframes & Screen Blueprints
Structural blueprints and interface layouts:

- [ARCHITECTURE.md](ARCHITECTURE.md): **System Architecture**: High-level block diagrams, reactive state coordination (`AppState`), service layer abstractions, and repository patterns.
- [STRUCTURE.md](STRUCTURE.md): **Codebase Structure Map**: Exhaustive directory hierarchy and file responsibility map covering the entire repository.
- [FREQUENCY_ANALYSIS_SPECIFICATION.md](FREQUENCY_ANALYSIS_SPECIFICATION.md): **Frequency Spectrum Design**: Detailed band center definitions (Infra 44 bands, Extended 36 bands, Normal 33 bands), Z/C/A drawing order, and contrast inversion rules.
- [02_MOBILE_UX_UI_DESIGN_SPECIFICATION.md](mobile_android/02_MOBILE_UX_UI_DESIGN_SPECIFICATION.md): **Mobile UX/UI Design System**: Responsive breakpoint definitions (< 600 dp mobile vs. $\ge 840$ dp desktop), Material 3 components, and dark/light color schemes.
- [03_SCREEN_BY_SCREEN_MOBILE_BLUEPRINTS.md](mobile_android/03_SCREEN_BY_SCREEN_MOBILE_BLUEPRINTS.md): **Mobile Wireframe Blueprints**: Complete ASCII wireframes and layout blueprints for all mobile screens.
- [05_SCREEN_BY_SCREEN_BLUEPRINTS.md](vibe_transfer/05_SCREEN_BY_SCREEN_BLUEPRINTS.md): **Desktop Workstation Blueprints**: Multi-pane layout designs for desktop workstation viewports.

### 8.4 Workflows, Protocols & Acoustic Mathematics
Operational workflows and underlying scientific calculations:

- [DATA_FLOW.md](DATA_FLOW.md): **Data Flow & Telemetry Sequences**: State machine transitions (Idle $\rightarrow$ Measuring $\rightarrow$ Paused $\rightarrow$ Stopped) and WebSocket stream lifecycle.
- [00_SYSTEM_ARCHITECTURE_AND_PATTERNS.md](vibe_transfer/00_SYSTEM_ARCHITECTURE_AND_PATTERNS.md): **Architectural Patterns**: Event loops, reactive subscriptions, and error handling strategies.
- [01_WEBXI_OPENAPI_HARDWARE_PROTOCOL.md](vibe_transfer/01_WEBXI_OPENAPI_HARDWARE_PROTOCOL.md): **Web-XI Hardware Protocol**: Communication specification for REST endpoints and binary WebSocket streams.
- [02_ACOUSTIC_ENGINE_AND_MATHEMATICS.md](vibe_transfer/02_ACOUSTIC_ENGINE_AND_MATHEMATICS.md): **Acoustic Mathematics**: IEC 61672 mathematical formulations for $L_{\text{eq}}$, time weightings F/S/I, percentiles $L_N$, spectral summation, and impulsive prominence.
- [ACOUSTIC_PARAMETERS_AND_SLM_KNOWLEDGE_BASE.md](ACOUSTIC_PARAMETERS_AND_SLM_KNOWLEDGE_BASE.md): **Acoustic Parameters & Sound Level Meter Metrology Master Knowledge Base**: Complete metrology reference, the three temporal acoustic scopes (cumulative vs. short-term vs. instantaneous), cross-platform naming matrix (SLM LCD, Noise Partner, ENP, HBKG), Web-XI outputs, and UI rules.
- [03_BINARY_AND_STORAGE_FORMATS.md](vibe_transfer/03_BINARY_AND_STORAGE_FORMATS.md): **Binary & Storage Specifications**: Binary `.bkc` layout, SQLite session schemas, and `.enp` 7-Zip package structures.

### 8.5 Benchmark Research & Comparative Analysis
Industry benchmark studies and comparative platform evaluations:

- [Influence_4_combined_synthesis.md](research/Influence_4_combined_synthesis.md): **Combined Influence Synthesis**: Unified synthesis of best practices across official HBK desktop and mobile applications.
- [05_BENCHMARK_ANALYSIS_NOISE_PARTNER_ENVIRO_SLM_WEB.md](mobile_android/05_BENCHMARK_ANALYSIS_NOISE_PARTNER_ENVIRO_SLM_WEB.md): **Competitive Feature Matrix**: Side-by-side feature comparison between HBKG and official HBK software suites.
- [Influence_1_noise-partner_Android.md](research/Influence_1_noise-partner_Android.md): **HBK Noise Partner Android Analysis**: Evaluation of mobile workflow, keypad interaction, and telemetry streaming.
- [Influence_2_enviro_noise-partner_iOS.md](research/Influence_2_enviro_noise-partner_iOS.md): **Enviro Noise Partner iOS Analysis**: Examination of map views, checklist annotations, and project sharing.
- [Influence_3_enviro_noise-partner_Windows.md](research/Influence_3_enviro_noise-partner_Windows.md): **Enviro Noise Partner Windows Analysis**: Analysis of desktop report generation, project management, and data presentation.

### 8.6 Visual, Graphical & Diagrammatic Asset Catalog
Visual previews, UI captures, and presentation graphics:

- **[Application Screenshots Gallery](../screenshots/)**: 21 high-resolution PNG captures showcasing the app interface across all screens:
  - `01_dashboard_measuring_live.png`: Active measuring dashboard with real-time numeric readouts and progress status.
  - `03_slm_screen_live_remote.png`: Mirrored LCD display with authentic 7-key D-pad remote keypad.
  - `06_frequency_analysis_live.png`: 1/3-octave frequency histogram in Live mode with real-time spectra.
  - `07_frequency_analysis_measuring.png`: Frequency Analysis in Measuring mode showing cumulative bars and live caps.
  - `10_frequency_analysis_color_customizer.png`: Dynamic color customizer dialog (Colorful vs. Gradient palette modes).
  - `12_data_table_screen.png`: Continuous data table with ISO 1996 event marker highlights.
  - `15_export_center_screen.png`: Multi-format export center supporting PDF, Word, Excel, CSV, JSON, and HTML.
  - `17_connection_hardware_screen.png`: Hardware discovery and connection management interface.
- **[Branding Assets & Application Icons](../assets/icons/)**: High-resolution branding artwork, adaptive Android launcher icons, and Windows application icons.
- **[Demo Studio Audio Library & Licenses](../audio/LICENSE.md)**: Open-source Creative Commons environmental, industrial, and tonal audio files.

---

## 9. Copyright, Licensing, Disclaimer & Support

- **Copyright**: © 2026 **Gadash (Akila DJ)**. Open-source under the **MIT License** ([`LICENSE`](../LICENSE)).
- **Third-Party Notices**: See [`THIRD_PARTY_NOTICES.md`](../THIRD_PARTY_NOTICES.md) and [`audio/LICENSE.md`](../audio/LICENSE.md).
- **Legal & Safety Disclaimer**: Independent third-party software — not affiliated with or certified by Hottinger Brüel & Kjær A/S (HBK). Always cross-check measurements directly on the physical SLM ([`DISCLAIMER.md`](../DISCLAIMER.md)).
- **Related Projects**: Explore [`GGadash/BnKG`](https://github.com/GGadash/BnKG), [`GGadash/GDTT`](https://github.com/GGadash/GDTT), and more at **[github.com/GGadash](https://github.com/GGadash/)**.
- **Support Development**: [Sponsor Project HBKG on Ko-Fi ☕](https://ko-fi.com/s/06caf1c2f0) · [Creator Ko-Fi Page](https://ko-fi.com/gadash).

