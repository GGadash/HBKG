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
  - Capture incoming display stream frames and encode them into MP4 video (H.264 / AVC with customizable CRF/CQ profile selection).
  - Integrate tools like FFmpeg for clean frame stitching.
- **Future Audio Room:**
  - HBK 2255 supports audio streaming; design architecture to allow future audio capture (FLAC / AAC / Opus) multiplexed with display video.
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
