# HBKG — Sound Level Meter Remote Studio

[![Version](https://img.shields.io/badge/Version-2.0.0-blue.svg)](https://github.com/GGadash/)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Android-green.svg)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Standards](https://img.shields.io/badge/Standards-IEC%2061672%20%7C%20ISO%201996-purple.svg)](docs/WIKI.md)
[![Build](https://img.shields.io/badge/Tests-53%20Passing-brightgreen.svg)](test/)

**HBKG Studio** is a cross-platform desktop and mobile remote workstation engineered for the open Web-XI interface of **HBK 2255** and **B&K 2245** Class-1 Sound Level Meters. Developed by **Gadash (Akila DJ)**, HBKG empowers acousticians, environmental noise consultants, and test engineers with real-time telemetry streaming, remote display mirroring, high-efficiency screen video recording, multi-weighting 1/3-octave frequency analysis, and ISO 1996 event tagging.

---

## Visual Showcase & Screenshots

| Live Dashboard & Broadband Gauges | Remote Mirrored SLM Display |
| :---: | :---: |
| ![Dashboard](screenshots/01_dashboard_measuring_live.png) | ![SLM Screen](screenshots/03_slm_screen_live_remote.png) |

| 1/3-Octave Multi-Weighting Frequency Analysis | Media Recording & x264 Encoding Presets |
| :---: | :---: |
| ![Frequency Analysis](screenshots/07_frequency_analysis_measuring.png) | ![Save Video Options](screenshots/05_slm_screen_save_video_options.png) |

| Project & GPS Metadata Editor | Color Palette Customizer |
| :---: | :---: |
| ![Metadata Dialog](screenshots/19_metadata_project_dialog.png) | ![Color Customizer](screenshots/10_frequency_analysis_color_customizer.png) |

*Full screenshot gallery available in the [screenshots/](screenshots/) folder.*

---

## Key Features & Capabilities

### 1. Web-XI Hardware Integration & Display Mirroring
- **Real-Time Screen Streaming**: Streams the physical sound level meter's display in real time (up to 4 Hz native refresh) over Wi-Fi or Ethernet.
- **Safety-Guarded Remote Controls**: Remote keypad actuation with protective confirmation interlocks to prevent accidental setting modifications.
- **Instant Display Capture**: High-resolution uncompressed PNG screenshot capture with automatic project-based naming.

### 2. Studio Video Recording Pipeline
- **Discrete 10-Preset x264 Effort Slider**:
  - Full range of standard x264 presets: `0: Ultrafast` to `9: Placebo`.
  - Default preset: **`6: Slow`** — high compression efficiency optimized for screen captures.
  - Contextual badge dynamically displays CPU utilization vs. file size trade-offs.
  - Optimized `-tune stillimage` profile for sharp text and spectrum rendering.
- **Clean Silent Video Default (`-an`)**: Video recordings default to no audio track for compact archiving.
- **Multi-Codec Audio Multiplexing**:
  - **AAC**: Universal MP4 compatibility ($192\text{ kbps}$ default, CBR/VBR/ABR).
  - **Opus**: High-fidelity speech & music ($128\text{ kbps}$ default, VBR, Complexity $0-10$).
  - **FLAC**: Mathematically lossless studio audio ($16/24\text{-bit}$, middle compression default **`5/8`**).

### 3. Comprehensive 1/3-Octave Frequency Analysis
- **Three Operational Modes**:
  - **Live Mode**: Real-time short-term Leq ($L_{\text{Aeq},t}$, $L_{\text{Ceq},t}$, $L_{\text{Zeq},t}$) in bars, instantaneous levels ($L_F$, $L_S$, $L_I$) in horizontal caps. Cumulative values disabled.
  - **Measuring Mode**: Active cumulative Leq ($L_{\text{Aeq}}$, $L_{\text{Ceq}}$, $L_{\text{Zeq}}$) and statistical percentiles ($L_{10}$, $L_{50}$, $L_{90}$) in bars; short-term Leq or $L$ in caps.
  - **Saved Mode**: Detailed offline inspection of loaded `.bkc` binary files or JSON measurements.
- **Strict Acoustic Compliance (IEC 61672)**:
  - Weightings Z, C, and A read directly from the meter profile.
  - No synthetic hacks or arbitrary mathematical offsets.
  - Default overlay order: **Z behind $\rightarrow$ C middle $\rightarrow$ A on top** ($L_{10} \rightarrow L_{50} \rightarrow L_{90}$).
  - **Dynamic Reversal Highlighting**: Contrasting outlines and luminance highlights appear automatically if A-weighting exceeds Z or C (e.g. at $2\text{ kHz} - 4\text{ kHz}$).

### 4. Acoustic Event Markers (ISO 1996)
- **4-Channel Color-Coded Ribbons**: Community, Industrial, Traffic, and Rail/Construction events.
- **Pre-Delay & Post-Delay Buffering**: Pre-delay buffer (5 seconds default) captures sound transients before button actuation.
- **Automatic Sidecars**: Writes `<name>.markers.json` and `<name>.markers.csv` alongside measurement files.

### 5. Structured Metadata & Export Center
- **Deterministic File Naming**: Formats as `<Prefix>_<Point>_<Site>_<Project>_<Timestamp>.<ext>`.
- **On-Device Push**: Pushes Project, Site, Point, Client, Operator, and GPS coordinates directly into Web-XI metadata slots 1–9.
- **Export Formats**: IEEE-compliant CSV, structured JSON, formatted Excel (XLSX), and raw BKC.

---

## Architecture & Project Structure

HBKG is engineered with clean layered separation between presentation widgets, state coordination (`AppState`), and core protocol services:

- [System Architecture](docs/ARCHITECTURE.md): Reactive state machine and subsystem design.
- [Data Flow & Sequences](docs/DATA_FLOW.md): Communication flows and telemetry sequences.
- [Codebase Structure Map](docs/STRUCTURE.md): Complete directory and file inventory.
- [Operator & Developer Wiki](docs/WIKI.md): Comprehensive feature manual.
- [Security Policy](docs/SECURITY.md): Threat model, network isolation, and process safety.

---

## Getting Started & Build Instructions

### Prerequisites
1. **Flutter SDK**: Version 3.13.3 or higher.
2. **Visual Studio 2022**: With *Desktop development with C++* workload.
3. **FFmpeg**: Placed in `PATH` for video recording (e.g. `ffmpeg.exe`).

### Building on Windows
```bash
# Clone the repository
git clone https://github.com/GGadash/HBKG.git
cd HBKG

# Fetch Flutter dependencies
flutter pub get

# Run all automated tests
flutter test

# Compile optimized Windows release binary
flutter build windows --release
```
The compiled executable directory will be located at:
`build\windows\x64\runner\Release\`

---

## Windows Release Builds & Distribution Packages

HBKG Studio is distributed in multiple Windows formats to support different deployment scenarios:

| Distribution Format | Location / File Path | Description & Use Case |
| :--- | :--- | :--- |
| 📦 **Portable Standalone Package (ZIP)** | [`dist/HBKG_Studio_v2.0.0_Windows_x64_Portable.zip`](dist/HBKG_Studio_v2.0.0_Windows_x64_Portable.zip) *(14.5 MB)* | **Recommended for all users.** True zero-installation portable archive. Extract anywhere (e.g. Desktop, Documents, or USB flash drive) and double-click `hbkg.exe` to run immediately without administrator privileges or registry changes. Bundles all required runtime DLLs, compiled `app.so` engine, fonts, and offline documentation. |
| 📁 **Local Release Build Directory** | [`build/windows/x64/runner/Release/`](build/windows/x64/runner/Release/) | Direct local compilation output directory containing [`hbkg.exe`](build/windows/x64/runner/Release/hbkg.exe), `flutter_windows.dll`, `sqlite3.dll`, and the `data/` asset folder (`app.so`, `flutter_assets`). |
| ⚙️ **Windows Setup Installer (Inno Setup)** | Script: [`windows/installer/hbkg_setup.iss`](windows/installer/hbkg_setup.iss)<br>Output: `dist/HBKG_Studio_v2.0.0_Windows_x64_Setup.exe` | Standard Windows setup wizard script for corporate IT deployment. Automatically installs to `Program Files\HBKG Studio`, creates Start Menu and Desktop shortcuts, and registers an uninstaller in Windows Settings. Compile using [Inno Setup 6](https://jrsoftware.org/isdl.php). |

> [!NOTE]
> **Understanding Standalone Execution in Flutter Desktop:**
> In Flutter for Windows, `hbkg.exe` (92 KB) is the native host process entry point. It requires its accompanying sibling runtime libraries (`flutter_windows.dll`, `sqlite3.dll`) and the `data/` directory (which houses `app.so`—the compiled 9.6 MB machine-code engine containing all Dart acoustic math, models, and UI). The **Portable ZIP package** packages all these components together so that the application runs out of the box anywhere.

---

## Security Policy

- **Local Network Scoping**: Web-XI telemetry stays confined strictly to local subnets (`192.168.x.x`).
- **No Cloud Exfiltration**: Zero analytics SDKs, advertising beacons, or telemetry trackers.
- **Safe Process Invocation**: FFmpeg is invoked exclusively via tokenized parameter lists without shell interpolation.
- **Path Sanitization**: Filenames strip path traversal sequences (`..`, `/`, `\`).

For full details, review [SECURITY.md](SECURITY.md).

---

## Legal, Safety & Metrological Disclaimer

> [!WARNING]
> **USE CAREFULLY, CAUTIOUSLY, AND STRICTLY AT YOUR OWN RISK.**

1. **Liability Limitation**: The developer and contributors assume no liability and cannot be held responsible for any loss of acoustic data, measurement corruption, instrument firmware/setting alterations, project disruption, or statutory non-compliance.
2. **Independent Third-Party Tool**: HBKG is an independent open-source project developed by Gadash (Akila DJ). It is **not affiliated with, endorsed by, or certified by Hottinger Brüel & Kjær A/S (HBK)**.
3. **Trademark Acknowledgment**: *HBK*, *Brüel & Kjær*, *HBK 2255*, *B&K 2245*, *Enviro Partner*, and *Noise Partner* are registered trademarks of Hottinger Brüel & Kjær A/S.
4. **Metrological Calibration**: For legal or statutory environmental noise assessments (IEC 61672 / ISO 1996), operators must verify physical transducer calibration using an approved Class-1 sound calibrator (IEC 60942) before and after each survey directly on the meter.
5. **Operational Guidance**: Contact Hottinger Brüel & Kjær (HBK) directly for official technical documentation and operational best practices.

For the full legal statement, see [DISCLAIMER.md](DISCLAIMER.md).

---

## License & Attributions

HBKG Studio is released under the **MIT License**. See [LICENSE](LICENSE) for details.

Third-party dependencies, Flutter packages, FFmpeg, and international standards are attributed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

---

## Author & Support

- **Author**: Gadash (Akila DJ)
- **GitHub**: [github.com/GGadash](https://github.com/GGadash/)
- **Support & Sponsorship**:
  - [Ko-Fi Creator Page](https://ko-fi.com/gadash)
  - [Project HBKG Support](https://ko-fi.com/s/06caf1c2f0)
