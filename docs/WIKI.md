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
- **Archive Path**: [`dist/HBKG_Studio_v2.0.0_Windows_x64_Portable.zip`](../dist/HBKG_Studio_v2.0.0_Windows_x64_Portable.zip) *(14.5 MB)*
- **Installation**: True zero-installation. Unzip to any folder (or run directly from a USB flash drive) and launch `hbkg.exe`.
- **Privileges**: No administrator permissions, UAC elevation, or registry entries required.
- **Contents**:
  - `hbkg.exe` (native host process runner)
  - `flutter_windows.dll` (rendering and platform engine)
  - `sqlite3.dll` & plugin DLLs (relational database engine)
  - `data/app.so` (compiled 9.6 MB machine-code acoustic engine)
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

### 3.5 Acoustic Event Markers (ISO 1996)
- **4-Channel Color Ribbon System**:
  - Channel 1 (Red): Community / Aircraft Noise
  - Channel 2 (Green): Industrial / Mechanical Noise
  - Channel 3 (Blue): Traffic / Road Noise
  - Channel 4 (Amber): Rail / Construction Noise
- **Pre-Delay & Post-Delay Buffering**:
  - Retroactively captures the sound event 5 seconds before the operator pressed the button, ensuring transient onset profiles are not missed.
- **Sidecar Export**:
  - Markers are saved alongside measurement files as `<name>.markers.json` and `<name>.markers.csv`.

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

---

## 4. Verification & Testing Standards

HBKG includes an extensive automated test suite covering:
- `frequency_and_storage_test.dart`: Multi-weighting spectra, IEC 61672 curve checks, storage persistence.
- `marker_engine_test.dart`: Pre-delay buffers, active duration calculation, sidecar serialization.
- `metadata_and_file_naming_test.dart`: Web-XI slot payloads, sanitization, timestamp formatting.
- `settings_defaults_test.dart`: Parameter defaults, x264 effort presets, FLAC middle compression.
- `video_encoding_test.dart`: FFmpeg parameter validation and self-contained MP4 generation.
- `webxi_client_test.dart`: Network endpoints and Web-XI protocol compliance.
- `widget_test.dart`: Navigation rail, dashboard smoke tests, and DemoEngine simulations.
