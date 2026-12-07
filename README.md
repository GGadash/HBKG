<p align="center">
  <img src="assets/images/hbkg_logo.png" alt="HBKG Logo" width="480" />
</p>

# HBKG — Sound Level Meter Remote Studio

[![Version](https://img.shields.io/badge/Version-2.0.0-blue.svg)](https://github.com/GGadash/HBKG/releases)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Android-green.svg)](https://flutter.dev)
[![Wiki](https://img.shields.io/badge/Docs-GitHub%20Wiki-0ea5e9.svg)](https://github.com/GGadash/HBKG/wiki)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Standards](https://img.shields.io/badge/Standards-IEC%2061672%20%7C%20ISO%201996-purple.svg)](https://github.com/GGadash/HBKG/wiki/Acoustic-Metrology-and-Parameters)
[![Tests](https://img.shields.io/badge/Tests-282%20Cases-brightgreen.svg)](test/)
[![Ko-Fi](https://img.shields.io/badge/Support-Ko--Fi%20☕-FF5E5B.svg)](https://ko-fi.com/s/06caf1c2f0)

**HBKG Studio** is a cross-platform desktop and mobile remote workstation engineered for the open Web-XI interface of **HBK 2255** and **B&K 2245** Class-1 Sound Level Meters. Developed by **Gadash (Akila DJ)**, HBKG empowers acousticians, environmental noise consultants, and test engineers with real-time telemetry streaming, remote display mirroring, high-efficiency screen video recording, multi-weighting 1/3-octave frequency analysis, Time History logging, multimedia field annotations, and ISO 1996 event tagging.

> **[Explore the GitHub Wiki](https://github.com/GGadash/HBKG/wiki)** · **[Download Releases](https://github.com/GGadash/HBKG/releases)** · **[Changelog](CHANGELOG.md)** · **[Disclaimer](DISCLAIMER.md)** · **[Buy Gadash a Coffee ☕](https://ko-fi.com/gadash)**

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

### 5. SLM Hardware GPS, BLE Provisioning & ENP / NP Project Exporter
- **SLM 'About Data' & Internal Hardware GPS**:
  - Displays physical instrument telemetry (`/WebXi/Applications/SLM/Outputs`): transducer serial, sensitivity, calibration date, instrument serial, hardware/software revisions, and internal clock.
  - Monitors internal hardware GPS coordinates (Sequences 141 & 142) with active acquisition trigger (`ServiceGpsLocation: 1`).
  - Strict acoustic logic: clearly distinguishes between SLM Hardware GPS and Host/Mobile Metadata GPS.
- **Bluetooth Low Energy (BLE) & Wi-Fi Provisioning**:
  - Discovers and pairs with HBK 2255 / B&K 2245 over BLE.
  - Transmits continuous Assisted-GPS (A-GPS) from smartphone/laptop to the meter's internal position subsystem.
  - Provisions external Wi-Fi networks (SSID and passphrase) directly to the meter over BLE or Web-XI.
- **BKC Geotagging & Companion Bundling**:
  - Preserves native SLM GPS by default (`<baseName>-HBKG.total.bkc`).
  - Optional in-place binary patching replacing `-DBL_MAX` with valid coordinates (`<baseName>-GPS-HBKG.total.bkc`).
  - Bundles companion `metadata.xml`, `setup.xml`, `system.xml`, and `markers.bkc` for direct Windows NAS folder sharing.
- **Native `.enp` & `.np` Project Containers (Experimental)**:
  - Generates reverse-engineered project archives for import into Enviro Noise Partner Desktop and Noise Partner Desktop. *(Note: Proprietary B&K format schemas are under active development and may fail to open or load markers in certain desktop versions).*

### 6. Mobile Workstation & Touch-First Field Ergonomics
- **Aspect Ratio & Navigation Bar Compatibility**:
  - Dynamically responsive across common mobile aspect ratios from **18:9 to 21:9** (e.g. 1080x2340 px common Android profile).
  - Respects standard Android 3-button system navigation bars without forced full-screen hiding; includes settings toggle (`Auto/System`, `Hide/Immersive`, `Show`).
- **Mobile Dashboard 4-Part Layout**:
  - **Top-Left**: High-visibility $L_{\text{Aeq}}$ hero box with enlarged label and value readout.
  - **Remaining 3 Split Sections**: 6 secondary parameters in single-row horizontal rectangles ($L_{\text{AF10}}$, $L_{\text{AF50}}$, $L_{\text{AF90}}$, $L_{\text{Cpeak}}$, $L_{\text{AIeq}} - L_{\text{AFeq}}$, $L_{\text{CFeq}} - L_{\text{AFeq}}$).
  - **Display All Parameters View**: Dedicated live readout listing all meter metrics with text size stepper (`-`, `+`, reset) and pinch-to-zoom.
  - **HBK 2255 Hardware Button Order**: Transport control row ordered: **`Lock`, `Stop`, `Pause`, `Start`**.
  - **Spectrum & Metrics**: 50% enlarged live 1/3-octave spectrum card (80 dp height); lower cumulative/event sections collapsed by default.
- **Mobile Mirrored LCD Screen Console**:
  - Draggable vertical split view with reset button for sizing mirrored screen vs keypad controls.
  - Fixed-corner pinch-to-zoom indicator (`Pinch 1x–4x`).
  - Unified dark/light slate recording and screenshot buttons.
- **Mobile 1/3-Octave Frequency Analysis**:
  - Grouped mode: Right-hand Total broadband column dynamically divides into 1, 2, or 3 columns with zero inter-bar gap when A, C, and Z are selected.
  - Overlap mode: Physics-compliant $Z \rightarrow C \rightarrow A$ rendering with thin 1.0 dp contrast outline for acoustic inversions.
  - Gated Measuring Mode: Cumulative Leq in bars with floating short-term/instantaneous caps; prevents switching when no active run exists.
  - Saved Mode: Loader sheet with options to open measurements from instrument internal memory or phone storage.
- **5-Destination Mobile Navigation Bar**:
  - Direct bottom destinations for **Dashboard**, **SLM**, **Spectrum**, **Connection**, and **More**.
- **Three Field Connection Topologies**:
  1. **Instrument AP Mode**: Connect phone directly to SLM's internal Wi-Fi access point (e.g. `192.168.1.1`).
  2. **Hotspot / LAN (Wi-Fi)**: Connect SLM to mobile phone or laptop Wi-Fi hotspot (e.g. `192.168.137.x`).
  3. **Shared Wi-Fi / Router / LAN**: Both device and SLM on same infrastructure network with automatic `/24` subnet scanning.
- **Physical Battery Telemetry**:
  - Real-time hardware polling of battery level (%), charging current (mA), and voltage (V) from `/WebXi/Device/Battery`.

### 7. Demo Studio, Audio Simulation & Real Audio File Playback
- **Multi-Format Audio File Playback**:
  - Direct acoustic file playback and spectrum modeling supporting **Opus, MP3, AAC, WAV, and FLAC**.
  - Default playlist directory loaded from `audio/` (bundled in portable release packages).
  - Auto-detection and instant loading of newly dropped or browsed audio files.
- **Dynamic Acoustic Level & 1/3-Octave Spectrum Sync**:
  - Live sound pressure levels ($L_{\text{AF}}, L_{\text{AS}}, L_{\text{AI}}, L_{\text{eq}}, L_{\text{peak}}$) and 1/3-octave frequency bands synchronize dynamically with the active audio track's sound profile (e.g. low-frequency traffic rumble, mid-frequency machinery hum, high-frequency bird chirps).
  - Volume attenuation slider and SPL gain calibration stepper ($\pm 20\text{ dB}$) to adjust for varying source recording levels.
- **Playlist Management & Reordering**:
  - Interactive playlist with drag-and-drop move handles, manual track up/down buttons, alphabetical sort, and shuffle.
  - Three loop modes: **Loop Playlist (Default)**, **Loop Current Track**, and **No Loop**.
- **Physical Device Speaker Audio Routing**:
  - Direct routing of simulation audio to device speaker (PC or mobile phone), enabled by default with master toggle in Settings.
- **Dedicated Audio Playback Studio Window**:
  - Comprehensive studio popup modal accessible from the Demo screen, featuring full transport scrubber, track metadata tags, and integrated synthetic noise generators (Pink, Brown, White, Grey, Blue, 1 kHz Tone).
- **Open Standards & Permissive Licensing**:
  - Full licensing documentation in [`audio/LICENSE.md`](audio/LICENSE.md) attributing Freesound CC0/CC-BY sample tracks and standard open codecs.

---

## Sound Level Meter (SLM) Parameter Mapping & Metrological Specification

HBKG Studio is engineered for strict adherence to international acoustics standard **IEC 61672-1:2013** and the native **Brüel & Kjær / HBK Web-XI** Open API specification.

### 1. Fundamental Acoustic Physics & Detector Principles

| Parameter Dimension | Standard Definition | Acoustic Physics & Time Basis | Telemetry Cadence |
| :--- | :--- | :--- | :--- |
| **Fast Time Weighting ($F$)** | IEC 61672-1 | Exponential detector with time constant **$\tau = 125\text{ ms}$**. Accurately tracks rapid fluctuations in ambient acoustic pressure. | Broadcast at **$250\text{ ms}$** cadence ($\approx 4\text{ Hz}$) in Sequence 100/101. |
| **Slow Time Weighting ($S$)** | IEC 61672-1 | Exponential detector with time constant **$\tau = 1000\text{ ms}$ ($1\text{ s}$)**. Dampens rapid acoustic fluctuations to assess steady industrial noise. | Broadcast at **$250\text{ ms}$** cadence in Sequence 101/104. |
| **Impulse Time Weighting ($I$)** | IEC 61672-1 / DIN 45681 | Asymmetric exponential detector: **$\tau_{\text{rise}} = 35\text{ ms}$** and **$\tau_{\text{fall}} = 1500\text{ ms}$**. Captures transient impact and impulsive events. | Broadcast at **$250\text{ ms}$** cadence in Sequence 101/107. *(Note: $35\text{ ms}$ is the analog filter rise constant, not the network rate).* |
| **Short-Term Leq ($L_{\text{eq},1\text{s}}$)** | IEC 61672-1 | True linear energy integration over rolling sub-interval **$T = 1.0\text{ s}$**. No exponential weighting filter applied. | Evaluated and updated every **$1.0\text{ s}$** interval. |
| **Cumulative Leq ($L_{\text{eq},\text{Total}}$)** | IEC 61672-1 | Cumulative continuous energy integration over the entire elapsed measurement run **$T = \text{Run}$**. | Continuously integrated while measuring; returns sentinel `-32768` (`'---'`) when idle or paused. |
| **True Peak Sound Pressure ($L_{\text{peak}}$)** | IEC 61672-1 | Direct absolute instantaneous peak sound pressure detector with rise time **$< 50\,\mu\text{s}$**. | Rolling 1s peak updated live; cumulative maximum peak held during active run. |

### 2. Physical SLM Master Parameter Mapping Catalog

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
| **LAImin (Meas)** | Total (Cumulative) LAImin | Total LAImin | `LAImin` | $\tau = 35/1500\text{ ms}$ Min Hold | `---` (Total Sentinel `-32768`) | Measurement Min Hold |
| **LCImax (Meas)** | Total (Cumulative) LCImax | Total LCImax | `LCImax` | $\tau = 35/1500\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Max Hold |
| **LCImin (Meas)** | Total (Cumulative) LCImin | Total LCImin | `LCImin` | $\tau = 35/1500\text{ ms}$ Min Hold | `---` (Total Sentinel `-32768`) | Measurement Min Hold |
| **LZImax (Meas)** | Total (Cumulative) LZImax | Total LZImax | `LZImax` | $\tau = 35/1500\text{ ms}$ Max Hold | `---` (Total Sentinel `-32768`) | Measurement Max Hold |
| **LZImin (Meas)** | Total (Cumulative) LZImin | Total LZImin | `LZImin` | $\tau = 35/1500\text{ ms}$ Min Hold | `---` (Total Sentinel `-32768`) | Measurement Min Hold |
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

---

## Architecture & Project Structure

HBKG is engineered with clean layered separation between presentation widgets, state coordination (`AppState`), and core protocol services:

- [System Architecture](docs/ARCHITECTURE.md): Reactive state machine and subsystem design.
- [Data Flow & Sequences](docs/DATA_FLOW.md): Communication flows and telemetry sequences.
- [Codebase Structure Map](docs/STRUCTURE.md): Complete directory and file inventory.
- [Operator & Developer Wiki](docs/WIKI.md): Comprehensive feature manual.
- [Security Policy](SECURITY.md): Threat model, network isolation, and process safety.

### Project Documentation, Progress & Visual Asset Index

| Category | Primary Documents & Links | Description & Scope |
| :--- | :--- | :--- |
| **Progress Tracking & Roadmaps** | • [PROJECT_STATUS.md](docs/history/PROJECT_STATUS.md)<br>• [NEXT_TASKS.md](docs/history/NEXT_TASKS.md)<br>• [Mobile Roadmap](docs/mobile_android/04_ANDROID_IMPLEMENTATION_PLAN_AND_ROADMAP.md)<br>• [MODIFICATIONS_NEEDED.md](docs/history/MODIFICATIONS_NEEDED.md) | **Work Done vs. To Do**: Complete milestone records, working features log, task checklist (`[x]` done vs. `[ ]` pending), and mobile Gantt roadmap. |
| **Requirements & Specifications** | • [Master Specification v1.5](docs/research/HBKG_Master_Requirements_Development_Specification_AG_v1.5.md)<br>• [Acoustic Parameters & Metrology KB](docs/ACOUSTIC_PARAMETERS_AND_SLM_KNOWLEDGE_BASE.md)<br>• [Tonal Detection Spec](docs/specs/SLM_Tonal_Detection_v1_1.md)<br>• [Display Power Spec](docs/specs/HBK_2255_Screen_On_Off_WebXI_Specification_v1_1.md)<br>• [GPS Integration](docs/specs/HBK_2255_GPS_WebXI_Integration.md)<br>• [Web-XI Quick Guide](docs/specs/SLM_WEBXI_PARAMETERS_FILES_AND_SAFE_CONTROLS_QUICK_GUIDE.md) | **Technical Requirements**: Master functional specification, IEC 61672 / ISO 1996 metrology KB, tonal algorithms, physical screen control, and GPS positioning. |
| **Design, Blueprints & Wireframes** | • [ARCHITECTURE.md](docs/ARCHITECTURE.md)<br>• [DATA_FLOW.md](docs/DATA_FLOW.md)<br>• [Frequency Analysis Spec](docs/FREQUENCY_ANALYSIS_SPECIFICATION.md)<br>• [Mobile Blueprints](docs/mobile_android/03_SCREEN_BY_SCREEN_MOBILE_BLUEPRINTS.md)<br>• [Desktop Blueprints](docs/vibe_transfer/05_SCREEN_BY_SCREEN_BLUEPRINTS.md) | **System Blueprints**: Reactive architecture, telemetry sequences, 1/3-octave band specifications (33/36/44 bands), and ASCII UI wireframes. |
| **Benchmark Research & Synthesis** | • [Combined Influence Synthesis](docs/research/Influence_4_combined_synthesis.md)<br>• [Benchmark Comparison Matrix](docs/mobile_android/05_BENCHMARK_ANALYSIS_NOISE_PARTNER_ENVIRO_SLM_WEB.md)<br>• [Android Research](docs/research/Influence_1_noise-partner_Android.md)<br>• [iOS Research](docs/research/Influence_2_enviro_noise-partner_iOS.md) | **Industry Benchmark**: Deep-dive analysis of official HBK Noise Partner and Enviro Noise Partner suites across Android, iOS, and Windows. |
| **Visual, Graphical & Licensing Assets** | • [Screenshots Gallery (21 Screens)](screenshots/)<br>• [Demo Audio Samples & Licenses](audio/LICENSE.md)<br>• [Branding Logos & Icons](assets/icons/) | **Visual & Audio Assets**: 21 high-resolution screen captures across application views, royalty-free sample audio library, and app branding assets. |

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

## Windows & Android Release Distribution Packages

Pre-built binaries are published on the [GitHub Releases](https://github.com/GGadash/HBKG/releases) page (ignored from Git source history):

| Distribution Format | Package / Output Path | Description & Use Case |
| :--- | :--- | :--- |
| **Windows Portable ZIP (x64)** | `HBKG_Studio_v2.0.0_Windows_x64_Portable.zip` *(~44.2 MB)* | **Recommended for Windows.** Zero-installation portable archive. Extract anywhere and run `hbkg.exe`. Bundles `flutter_windows.dll`, `sqlite3.dll`, `ffmpeg.exe`, `data/app.so`, and sample `audio/`. |
| **Android APK (Universal)** | `HBKG_Studio_v2.0.0_Android_Release.apk` *(~77.3 MB)* | Installable Android 10+ (API 29+) fat release APK bundling `arm64-v8a`, `armeabi-v7a`, and `x86_64` libraries. |
| **Local Release Build Directory** | `build/windows/x64/runner/Release/` | Direct local compilation output containing `hbkg.exe`, `flutter_windows.dll`, `sqlite3.dll`, and `data/` (`app.so`, `flutter_assets`). |
| **Windows Setup Installer (Inno Setup)** | Script: [`windows/installer/hbkg_setup.iss`](windows/installer/hbkg_setup.iss) | Standard Windows setup wizard script for installing to `Program Files\HBKG Studio` with Start Menu/Desktop shortcuts and uninstaller. Compile using [Inno Setup 6](https://jrsoftware.org/isdl.php). |

> [!NOTE]
> **Understanding Standalone Execution in Flutter Desktop:**
> In Flutter for Windows, `hbkg.exe` (~71 KB) is the native host process entry point. It requires its accompanying sibling runtime libraries (`flutter_windows.dll`, `sqlite3.dll`), optional `ffmpeg.exe` for media transcoding/recording, and the `data/` directory (which houses `app.so`—the compiled ~13.9 MB AOT machine-code engine containing all Dart acoustic math, models, and UI). The **Portable ZIP package** packages all these components together so that the application runs out of the box anywhere.

### Quick Installation for End Users (GitHub Download or Shared Files)

* **Windows (`HBKG_Studio_v2.0.0_Windows_x64_Portable.zip`):**
  1. Right-click the `.zip` file &rarr; **Extract All...** into any folder (do not run directly from inside the compressed `.zip` preview).
  2. Double-click **`hbkg.exe`**. *(If Windows Defender SmartScreen displays "Windows protected your PC" because the binary is not EV code-signed, click **More info &rarr; Run anyway**).*
* **Android (`HBKG_Studio_v2.0.0_Android_Release.apk`, Android 10+):**
  1. Copy or download the `.apk` file to your Android phone and tap it in your File Manager / Browser downloads.
  2. If prompted, enable **Allow from this source** for your browser or file manager.
  3. Because HBKG is distributed directly (not via Google Play Store), Android / Google Play Protect may warn about an unrecognized developer or unsigned/self-signed app &rarr; tap **More details &rarr; Install anyway** (or **Install**).
  4. *(For upgrades across releases: if a future update uses a different signing key, uninstall the previous version once before installing the new APK.)*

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
6. **Experimental Features & Active Development Status**: HBKG Studio is under active development. Advanced features—such as proprietary project container export (`.enp`/`.np`), custom marker generation (`markers.bkc`), and SLM hardware annotation pushing—are experimental reverse-engineered capabilities. They may encounter exceptions, fail to open in official Brüel & Kjær software, or function partially. For certified compliance, rely on standard IEEE CSV, Excel, SQLite logs, or official manufacturer mobile applications.

For the full legal statement, see [DISCLAIMER.md](DISCLAIMER.md).

---

## Copyright, License & Credits

* **Copyright & Authorship**: Copyright © 2026 **Gadash (Akila DJ)**. Released under the **MIT License** — see [LICENSE](LICENSE).
* **Open Source Stack**: Built with [Flutter](https://flutter.dev) & [Dart](https://dart.dev) (BSD 3-Clause), alongside `provider`, `fl_chart`, `sqflite_common_ffi`, `pdf`, `excel`, `csv`, `archive`, `audioplayers`, `record`, and `flutter_blue_plus`. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for complete notices.
* **Media Pipeline**: External command-line integration with **FFmpeg** (`x264`, `AAC`, `Opus`, `FLAC`) for SLM screen capture and Opus-to-WAV audio playback caching.
* **Demo Audio Assets**: Sample environmental, industrial, and musical audio loops in [`audio/`](audio/) are generously provided under **CC0 1.0** and **CC-BY 3.0 / 4.0** licenses by Freesound.org creators (`capaholiczsfx`, `dragon-studio`, `soul_serenity_sounds`, `idoberg`, and `freesound_community`). Full credits in [`audio/LICENSE.md`](audio/LICENSE.md).
* **Standards Referenced**: **IEC 61672-1:2013**, **IEC 61260-1:2014**, **IEC 60942**, **ISO 1996-1 / ISO 1996-2**, and **DIN 45681**.

---

## Related Projects by Gadash (`GGadash`)

Explore companion acoustic, environmental telemetry, and data-engineering tools on GitHub:

| Repository | Focus & Purpose |
| :--- | :--- |
| **[`GGadash/HBKG`](https://github.com/GGadash/HBKG)** | Cross-platform Windows & Android Sound Level Meter Remote Studio *(this project)* — [GitHub Wiki](https://github.com/GGadash/HBKG/wiki) |
| **[`GGadash/BnKG`](https://github.com/GGadash/BnKG)** | **B&KG**: Early Windows SLM remote desktop studio prototype for HBK 2255 / B&K 2245 via Web-XI |
| **[`GGadash/GDTT`](https://github.com/GGadash/GDTT)** | **Data Transform Tool**: Offline-first desktop utility for verifiable environmental time-series transformation & aggregation |
| **[`GGadash/AirGradient-Test-API-App`](https://github.com/GGadash/AirGradient-Test-API-App)** | Air-quality telemetry explorer for AirGradient APIs with live dashboards & parameter lists |
| **[`GGadash/OpenAQ`](https://github.com/GGadash/OpenAQ)** & **[`GGadash/Air`](https://github.com/GGadash/Air)** | Open environmental air-quality data tooling & utilities |

> Visit the full developer profile at **[github.com/GGadash](https://github.com/GGadash/)** for updates, issue discussions, and future releases.

---

## Support the Project — Keep the Decibel Meters Running ☕

HBKG Studio is built and maintained independently as free, open-source engineering software—with **zero telemetry, zero ads, and zero paywalls**.

If HBKG saves you time on environmental noise surveys, laboratory monitoring, or acoustic post-processing, consider fueling late-night Web-XI reverse-engineering and field testing with a coffee:

| Support Option | Link | Purpose |
| :--- | :--- | :--- |
| ☕ **Sponsor Project HBKG Directly** | **[ko-fi.com/s/06caf1c2f0](https://ko-fi.com/s/06caf1c2f0)** | Supports HBK 2255/2245 compatibility work, Android/Windows builds & acoustic feature milestones |
| 💛 **Gadash (Akila DJ) Creator Page** | **[ko-fi.com/gadash](https://ko-fi.com/gadash)** | General open-source environmental & acoustic software sponsorship |
| ⭐ **Star & Share Feedback** | **[GitHub Issues & Wiki](https://github.com/GGadash/HBKG/issues)** | Star the repository, test builds on your instrument, and report edge cases |
