# Screen-by-Screen Engineering Blueprints & UI Hierarchy

This document details the exact frontend component structure, user interaction states, and backend logic bindings for every screen and modal dialog in HBKG Studio.

---

## Screen 0: Dashboard (Broadband Sound Survey)

```
┌────────────────────────────────────────────────────────────────────────┐
│ Header: [IDLE / NOT MEASURING] Badge   [Start Local Log Button]        │
│ Scale Control: [x] Extend Range (20–140 dB)                           │
├────────────────────────────────────────────────────────────────────────┤
│ Acoustic Parameter Grid (childAspectRatio: 1.18):                      │
│ ┌────────────────┐ ┌────────────────┐ ┌────────────────┐ ┌───────────┐ │
│ │ LAeq           │ │ LCeq           │ │ LZeq           │ │ LCeq-LAeq │ │
│ │ 49.0 dB        │ │ 54.1 dB        │ │ 56.3 dB        │ │  5.1 dB   │ │
│ └────────────────┘ └────────────────┘ └────────────────┘ └───────────┘ │
│ ┌────────────────┐ ┌────────────────┐ ┌────────────────┐ ┌───────────┐ │
│ │ LAIeq - LAFeq  │ │ LAF            │ │ LAS            │ │ LCpeak    │ │
│ │  1.2 dB        │ │ 48.2 dB        │ │ 47.9 dB        │ │ 68.4 dB   │ │
│ └────────────────┘ └────────────────┘ └────────────────┘ └───────────┘ │
├────────────────────────────────────────────────────────────────────────┤
│ Mini 1/3-Octave Spectral Preview Bar Chart                             │
│ [View Full Frequency Analysis Screen >>]                               │
└────────────────────────────────────────────────────────────────────────┘
```

- **Frontend:** Responsive `GridView.count` (crossAxisCount 2 to 4 based on width). Parameter tiles feature enlarged typography (title 19pt, value 34pt monospace, unit 15pt).
- **Backend:** Watches `AppState.latestData`. Tiles show live integrating values when `slmState == running`, static final values when `paused` or `resultMeasured`, and dashes/sentinels when `activated`. State badge is positioned left of `Start Local Log`.
- **Reference Screenshot:** `screenshots/01_dashboard_measuring_live.png`, `screenshots/02_dashboard_extended_range.png`.

---

## Screen 1: SLM Screen (Live View & Hardware Remote)

- **Frontend:**
  - Dual-layout container: wide screen places virtual keypad on the right; narrow screen stacks keypad below the display.
  - Virtual display enclosed in authentic dark bezel (`#1E293B`) with zoom controls (1.0x, 1.5x, 2.0x, 2.5x, 3.0x) and filter dropdown (`Smart Auto`, `Nearest Neighbor`, `Bilinear`, `Bicubic`).
  - Hardware Remote: Circular D-pad (`Up`, `Down`, `Left`, `Right`), center `Menu` button, `Back` button, and physical action triggers.
  - Action Bar: `Save Display Image (PNG)` with options dropdown, `Save Video (MP4)` with options dropdown, `Stream Audio (WLAN)`, and `Display Sleep / Wake` toggle.
- **Backend:**
  - Continuous 4 Hz frame polling via `WebXiClient.fetchDisplayFrame` (`/display/tmp/screenDump.png`).
  - Keypad taps invoke `AppState.sendSlmKey(key)` which sends `POST /WebXi/Applications/SLM/Key`.
  - Save Image writes PNG directly to default folder. Save Video buffers frames to temp disk and executes FFmpeg muxer.
- **Reference Screenshot:** `screenshots/03_slm_screen_live_remote.png`, `screenshots/04_slm_screen_save_image_options.png`, `screenshots/05_slm_screen_save_video_options.png`.

---

## Screen 2: Frequency Analysis (1/3-Octave Spectral Studio)

- **Frontend:**
  - **Toolbar:** Band profile switcher (`Extended (36 Bands)`, `Normal (33 Bands)`, `Infrasound (44 Bands)`), Mode switcher (`Live`, `Measuring`, `Saved`), `Extend Range (20–140 dB)` checkbox, Color Palette button, and `Open from Connected SLM...` button.
  - **Chart Header:** Displays mode-specific project and file names:
    - *Live:* `<Device Model> / Live Stream`
    - *Measuring:* `<Project Name> / <Active Run or File>`
    - *Saved:* `<Loaded Project Name> / <Loaded File Name>`
  - **Series Checkboxes:**
    - *Live:* `LZF` (Red), `LCF` (Green), `LAF` (Blue).
    - *Measuring & Saved:* `LZeq` (Red), `LCeq` (Green), `LAeq` (Blue), and `LZF (Cap)` (Elevated Grey line).
  - **Bar Rendering:** Active weightings render as adjacent side-by-side colored vertical bars within each frequency slot. The peak cap renders as an elevated floating line cap with drop shadow.
  - **Right Total Columns:** Dedicated container (width: 90px) matching the label row beneath:
    - *Live:* `LAF`, `LCF`, `LZF` totals.
    - *Measuring & Saved:* `LAeq`, `LCeq`, `LZeq` totals plus floating cap.
  - **Interactive Cursor Overlay:** Clicking any band displays a vertical red cursor line and opens a detail card with exact decibel values.
  - **Broadband Table:** Displays ISO Noise Rating (NR), decisive band, $L_{\text{Aeq}}, L_{\text{Ceq}}, L_{\text{Zeq}}$, and differentials.
- **Backend:**
  - In `Saved` mode, all values are sourced strictly from `AppState.activeSavedMeasurement` and are completely isolated from live instrument telemetry—values remain permanently frozen over time.
- **Reference Screenshot:** `screenshots/06_frequency_analysis_live.png` through `screenshots/11_frequency_analysis_open_slm_dialog.png`.

---

## Screen 3: Data Table

- **Frontend:** High-density, multi-column scrollable data grid displaying historical logs: `Timestamp`, `Elapsed Time`, `LAF`, `LAS`, `LCpeak`, `LZpeak`, `LAeq`, `LCeq`, `LZeq`. Includes toolbar with row count indicators, auto-scroll pause toggle, and clear buffer action.
- **Backend:** Backed by `SessionManager.history` with a bounded ring buffer (up to 999 visible rows) to prevent memory bloat and garbage collection pauses during long sessions.
- **Reference Screenshot:** `screenshots/12_data_table_screen.png`.

---

## Screen 4: Charts & Trends

- **Frontend:** Multi-series line chart rendering acoustic parameters over time with interactive crosshair tooltips, time-window zoom sliders (10s, 30s, 1m, 5m, Full), and series visibility toggles.
- **Backend:** Consumes `SessionManager.history` stream, plotting decibel levels along the Y-axis (20–140 dB) against elapsed time on the X-axis.
- **Reference Screenshot:** `screenshots/13_charts_trends_screen.png`.

---

## Screen 5: Device Files (Remote Flash File Manager)

- **Frontend:** Visual directory browser for on-device internal storage (`/WebXi/FileSystem/Internal Storage/BKC`). Shows file name, size (formatted in KB/MB), modification timestamp, and action buttons (`Download to PC`, `Load in Frequency Analysis`, `Delete from SLM`).
- **Backend:** Queries Web-XI file system endpoints. File deletion is protected by Safety Level 3 confirmation dialog. Direct loading parses `.bkc` / `.json` / `.csv` and updates `AppState.activeSavedMeasurement`.
- **Reference Screenshot:** `screenshots/14_device_files_catalog.png`.

---

## Screen 6: Export Center

- **Frontend:** Multi-format compliance export station. Offers cards for PDF Compliance Report, Excel Workbook (.xlsx), Word Document (.docx), CSV Dataset, and JSON Data. Provides checkboxes for metadata inclusion, spectrum tables, and chart rasterization.
- **Backend:** Orchestrates `pdf`, `excel`, and file writers. Automatically invokes `StorageService.saveFile` and notifies user upon completion.
- **Reference Screenshot:** `screenshots/15_export_center_screen.png`.

---

## Screen 7: Settings Editor

- **Frontend:** Categorized preference panels:
  1. *SLM Display & Scaling:* Default zoom factor (2.0x), default resample method (`auto`).
  2. *Video Recording Encoder:* Container (MP4), profile, rate control (CRF), CRF quality value (18.0), FPS (4 FPS).
  3. *Audio Streaming & Codecs:* Codec (FLAC, AAC, Opus), sample rate, bit depth, compression effort.
  4. *Storage & Directory:* Default working folder path, folder browse picker, "Confirm path when saving" checkbox.
  5. *Power & Screen Sleep:* Auto-wake on screenshot, keep display awake during active recording.
- **Backend:** Automatically synchronizes and persists all values to `SharedPreferences`.
- **Reference Screenshot:** `screenshots/16_settings_editor_screen.png`.

---

## Screen 8: Connection & Hardware Setup

- **Frontend:** Network host configuration card with IP address input, HTTP port input, `Connect` / `Disconnect` buttons, and connected device summary badge. Below, an interactive multi-subnet discovery panel with `Scan Subnet` button, progress bar, and list of discovered instruments.
- **Backend:** Runs the multi-interface ARP scanner, verifies Web-XI handshakes, rejects routers/gateways, and populates `AppState.deviceInfo`.
- **Reference Screenshot:** `screenshots/17_connection_hardware_screen.png`.

---

## Screen 9: Demo Studio (Isolated Simulation Environment)

- **Frontend:** Complete testing sandbox with simulation controls: profile picker (`Realistic`, `Smooth`, `Event-Based`), simulated sound level meter dials, live virtual 1/3-octave bar spectrum, and artificial transient noise injection triggers.
- **Backend:** Driven by `DemoEngine`, completely isolated from real hardware connection status and disk loggers.
- **Reference Screenshot:** `screenshots/18_demo_studio_screen.png`.

---

## Modal Dialogs

### 1. Project Metadata & GPS Geolocation Dialog
- **Frontend:** Edits setup slots 1 through 9: Project, Operator, Location, Client, Notes, Weather. Displays GPS coordinates (latitude, longitude, altitude) with direct OpenStreetMap hyperlink.
- **Backend:** Reads and writes to `AppState.metadata` and can synchronize directly with the SLM hardware setup dictionary via `PUT /WebXi/Applications/SLM/Setup`.
- **Reference Screenshot:** `screenshots/19_metadata_project_dialog.png`.

### 2. About & Heritage Dialog
- **Frontend:** Displays dual B&K heritage brand badges, official full product title, version, developer credits (Gadash / Akila DJ), Google AI attribution, and third-party open-source licenses.
- **Reference Screenshot:** `screenshots/20_about_hbk_heritage_dialog.png`.
