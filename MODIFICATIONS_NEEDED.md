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

## Section 3: Video & Audio Studio Controls
- **Video Rate Control:**
  - Support both **CRF (Constant Rate Factor)** and **CQ (Constant Quantizer)**.
  - Sliders labeled with **Low Q** and **High Q** at the boundaries.
- **Audio Encoding Settings per Codec:**
  - **FLAC:** Compression strength (0–8, Fast to Max), Bit depth (16/24-bit).
  - **AAC:** Profiles (AAC-LC, HE-AAC), Bitrate (64k to 320k, Low Q to High Q), CBR/VBR.
  - **Opus:** Application profile (Audio/Music vs VoIP/Speech), Bitrate (32k to 256k, Low Q to High Q), Frame size.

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
