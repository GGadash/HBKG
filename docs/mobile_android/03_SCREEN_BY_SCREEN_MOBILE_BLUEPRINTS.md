# HBKG Android Mobile — Screen-by-Screen Architectural Blueprints

This document provides ASCII wireframes, widget hierarchies, and functional behaviors for each mobile screen in **HBKG Android Studio**.

---

## 1. Primary Navigation Shell: Bottom Navigation Bar

In compact mobile mode (`< 600 dp` width), the desktop side rail transforms into an ergonomic Android Material 3 **Bottom Navigation Bar**:

```text
┌────────────────────────────────────────────────────────┐
│  HBKG [● LIVE] 192.168.137.214      [Battery 92%] [⋮]   │ Top Bar
├────────────────────────────────────────────────────────┤
│                                                        │
│                  ACTIVE SCREEN CONTENT                 │
│                                                        │
├────────────────────────────────────────────────────────┤
│  [ 📊 Dashboard ]  [ 📱 SLM ]  [ 📈 Spectrum ]  [ ☰ More ]│ Bottom Nav
└────────────────────────────────────────────────────────┘
```
- **Dashboard**: Primary real-time measurement gauges, Leq, and event markers.
- **SLM**: Mirrored remote display stream with pinch-to-zoom and recording controls.
- **Spectrum**: 1/3-octave multi-weighting histograms and percentile analysis.
- **More (Drawer / Modal Hub)**: Data Table, Charts, Device Files (SD card), Metadata, Settings, and About.

---

## 2. Screen 1: Mobile Dashboard (Live & Measuring)

### Wireframe (Portrait Orientation)
```text
┌────────────────────────────────────────────────────────┐
│ HBKG Studio  [HBK 2255: Connected]          [⚙ Settings]│
├────────────────────────────────────────────────────────┤
│ ▼ SECTION A: BROADBAND SOUND LEVEL (Adjustable Height) │
│                                                        │
│                    64.2 dB                             │
│                  L_AF (Fast)                           │
│                                                        │
│   [ LAeq: 62.8 ]    [ LCpeak: 88.4 ]    [ LZeq: 69.1 ]  │
│   Elapsed: 00:04:32            GPS: 6.927°N, 79.861°E   │
│                                                        │
├════════════════════════════════════════════════════════┤ ◄── DRAG HANDLE
│ ▲ SECTION B: 1/3-OCTAVE PREVIEW (Adjustable Height)   │
│   ▄█▄ █ ▄▄█▄ █▄▄█ █▄▄ █ ▄█▄ █▄▄█ █▄▄ █▄▄█ █▄▄ ▄█▄ █▄   │
│   63  125  250  500  1k   2k   4k   8k  16k  Total   │
├────────────────────────────────────────────────────────┤
│ ▼ PRIMARY MISSION CONTROL BAR                          │
│ ┌──────────────────────┐  ┌───────┐  ┌───────────────┐ │
│ │  ▶ START MEASUREMENT │  │ Z C A │  │ Fast Slow Imp │ │
│ └──────────────────────┘  └───────┘  └───────────────┘ │
├────────────────────────────────────────────────────────┤
│ ▼ 4-CHANNEL ISO 1996 EVENT MARKER PANEL                │
│ [🔴 Community Noise] [🟢 Industrial]                   │
│ [🔵 Traffic / Road]   [🟡 Rail / Construction]         │
└────────────────────────────────────────────────────────┘
```

### Key Mobile Behaviors:
- **Vertical Drag Handle**: Dragging up/down redistributes vertical space between the digital broadband meter and the frequency preview.
- **Tactile Weighting Selectors**: Segmented pills for `Z | C | A` and `Fast | Slow | Impulse` provide single-tap switching with haptic feedback.
- **Event Marker Buttons**: 2x2 grid sized $\ge 52\text{ dp}$ high for reliable one-handed thumb actuation during field observations.

---

---

## 3. Screen 2: Mobile SLM Mirrored Console & Remote Keypad (SLM Screen Tab)

Inspired by the live SLM remote display interface (`http://192.168.137.214/display/`) and the high-polish **HBK Noise Partner** Android app, this screen provides an ergonomic, authentic **digital twin console** of the physical sound level meter.

### Wireframe
```text
┌────────────────────────────────────────────────────────┐
│ [● IP: 192.168.137.214]  [Fit ▼]  [🗖 Full]   [⚙ Settings] │
├────────────────────────────────────────────────────────┤
│ ╭──────────────── STATUS LIGHT RING ─────────────────╮ │
│ │ ● STATUS: MEASURING (Solid Green / Class 1 Live)    │ │
│ ╰─────────────────────────────────────────────────────╯ │
│                                                        │
│             ╭─── INSTRUMENT BEZEL ───╮                 │
│             │ ┌────────────────────┐ │                 │
│             │ │ HBK 2255 LCD SCREEN│ │                 │
│             │ │  MIRRORED STREAM   │ │                 │
│             │ │   (8 FPS / 125ms)  │ │                 │
│             │ │      [240x320]     │ │                 │
│             │ │                    │ │                 │
│             │ │  * Real-Time LCD * │ │                 │
│             │ └────────────────────┘ │                 │
│             ╰────────────────────────╯                 │
│                (Pinch to Zoom 1x–4x)                   │
│                                                        │
├────────────────────────────────────────────────────────┤
│ HARDWARE CONTROL KEYPAD (MIRRORING /display/ & NP)     │
│                     ┌──────────┐                       │
│                     │    ▲     │  (Up)                 │
│                     └──────────┘                       │
│            ┌──────────┐ ┌──────────┐ ┌──────────┐      │
│            │    ◀     │ │    ☰     │ │    ▶     │      │
│            │  (Left)  │ │  (Menu)  │ │ (Right)  │      │
│            └──────────┘ └──────────┘ └──────────┘      │
│                     ┌──────────┐                       │
│                     │    ▼     │  (Down)               │
│                     └──────────┘                       │
│            ┌──────────┐              ┌──────────┐      │
│            │    ■     │              │    ⦿     │      │
│            │  (Stop)  │              │ (Start/P)│      │
│            └──────────┘              └──────────┘      │
├────────────────────────────────────────────────────────┤
│ FLOATING MEDIA RECORDING BAR                           │
│ ┌──────────────────────┐  ┌──────────────────────────┐ │
│ │ 📸 Screenshot (PNG)  │  │ 🎥 Record Video (MP4)    │ │
│ └──────────────────────┘  └──────────────────────────┘ │
│ [ ⚙ Recording Settings: MP4 • No Audio (Default) • Fast]│
└────────────────────────────────────────────────────────┘
```

### Progressive Disclosure Architecture: Primary vs. Secondary Options

To keep the field workflow swift and uncluttered while retaining **100% of PC workstation options**, controls are partitioned into **Two Operational Tiers**:

#### Tier 1: Primary Mission Controls (Always Visible on Main Screen)
1. **Mirrored LCD Display**:
   - Streams live 8 FPS display frames (`tmp/screenDump.png` at 125 ms interval per `/display/`).
   - Sharp rendering within an instrument bezel. Supports smooth pinch-to-zoom (1.0x to 4.0x) and panning via `InteractiveViewer`.
2. **Status Light Ring Banner**:
   - Replicates the physical instrument LED status ring:
     - **Solid Green**: Active measurement in progress.
     - **Slow Flashing Amber**: Standby / Idle (ready to measure).
     - **Fast Flashing Amber**: Measurement paused.
     - **Solid Purple / Red**: Microphone overload / input clipping.
3. **Tactile Hardware Keypad**:
   - 7 physical-twin control buttons matching `/display/` and Noise Partner:
     - **Up (`▲`)**: `PUT /WebXi/Applications/SLM?Action=keyUp`.
     - **Down (`▼`)**: `PUT /WebXi/Applications/SLM?Action=keyDown`.
     - **Left (`◀`)**: `PUT /WebXi/Applications/SLM?Action=keyleft`.
     - **Right (`▶`)**: `PUT /WebXi/Applications/SLM?Action=keyRight`.
     - **Menu (`☰`)**: `PUT /WebXi/Applications/SLM?Action=keyMenu` (also acts as OK / Select).
     - **Stop (`■`)**: `PUT /WebXi/Applications/SLM?Action=Stop`.
     - **Start / Pause (`⦿`)**: `PUT /WebXi/Applications/SLM?Action=StartPause`.
   - **Continuous Long-Press**: Holding any navigation key sends `Action=key<Name>&Argument=1000` for accelerated menu scrolling.
   - **Haptic Feedback**: Fires `HapticFeedback.lightImpact()` on every button actuation.
4. **Quick Media Actions**:
   - **Screenshot (PNG)**: Instant capture saving directly to Android gallery/storage.
   - **Record Video (MP4)**: 1-tap start/stop toggle with active duration badge.

#### Tier 2: Secondary Options (Tucked into Collapsible Bottom Sheets & Dialogs)
Tapping the **Settings Gear (`⚙`)** or bottom pills smoothly slides up dedicated modal bottom sheets:

1. **Media Recording Settings Sheet**:
   - **Audio Track Selection**:
     - `1st Option (Default)`: **No Audio / Mute** (no audio track muxed into MP4).
     - `2nd Option`: **AAC (Lossy)** — Hardware AAC-LC (64–320 kbps).
     - `3rd Option`: **Opus (Lossy)** — Low-latency speech & ambient (32–192 kbps).
     - `4th Option`: **FLAC (Lossless)** — Linear PCM / FLAC high-fidelity capture.
   - **Video Effort Preset**:
     - 10-preset x264 effort slider: `0: Ultrafast` to `9: Placebo` (default `5: Medium` / `6: Slow`).
     - Dynamic tooltip explaining: *"Faster = lower CPU, larger file; Slower = smaller file, higher CPU"*.
   - **Container**: MP4 / MKV selector.

2. **Display & Stream Settings Sheet**:
   - **Zoom Presets**: Fit to Screen, 1x Native, 2x, 3x, 4x.
   - **Interpolation Filter**: Nearest Neighbor, Bilinear, Bicubic.
   - **Stream Refresh Interval**: 125 ms (8 Hz default per `/display/`), 250 ms (4 Hz), 500 ms (2 Hz).
   - **Display Inversion**: Normal LCD vs. Inverted High-Contrast mode for direct sunlight.

3. **Keypad Mode Switcher**:
   - **Console Mode (Default)**: Renders the D-pad and transport buttons below the screen.
   - **Full-Screen Digitizer Mode**: Maximizes the LCD to full screen and forwards tap coordinates directly to the meter digitizer.

4. **Webserver Display Prerequisite Check**:
   - Automatically polls `GET /WebXi/Applications/SLM/Setup/NetworkWebserverDisplay`.
   - If `0`, displays a gentle floating banner: *"Web server display disabled on SLM. Tap to enable."* Tapping executes `PUT .../NetworkWebserverDisplay` with value `1` automatically.

---

## 4. Screen 3: Mobile 1/3-Octave Frequency Analysis

### 4.1 Portrait Mode (Condensed Dual View)
```text
┌────────────────────────────────────────────────────────┐
│ Frequency Analysis   [Live ▼]   [Overlapping ▼]    [⚙] │
├────────────────────────────────────────────────────────┤
│ Weights: [☑ Z (Default)]  [☐ C]  [☐ A]    Cap: [Leq ▼] │
├────────────────────────────────────────────────────────┤
│ dB                                                     │
│ 90┤                                                    │
│ 70┤        ▄▄█▄▄                                       │
│ 50┤   ▄▄█▄▄█████▄▄█▄▄                                  │
│ 30┤ ▄▄███████████████▄▄█▄▄                             │
│ 10┴────────────────────────────────────────────────    │
│   20 31.5 63 125 250 500 1k 2k 4k 8k 16k (Hz)          │
│   Selected Band: 1.0 kHz = 58.4 dB [Z]                 │
├────────────────────────────────────────────────────────┤
│ ▼ SUMMARY & PERCENTILE METRICS (Collapsible Card)      │
│ Total LZeq: 71.4 dB  |  L10: 74.2  |  L50: 68.1        │
└────────────────────────────────────────────────────────┘
```

### 4.2 Landscape Mode (Full 36-Band Acoustic Inspection)
```text
┌────────────────────────────────────────────────────────────────────────┐
│ [Dashboard] │ dB                                                       │
│ 64.2 dB     │ 90┤                                                      │
│ LZeq,t      │ 70┤                ▄█▄                                   │
│ ─────────── │ 50┤         ▄▄█▄▄  ███ ▄▄█▄▄                             │
│ Mode: Live  │ 30┤   ▄▄█▄▄ █████▄▄███▄█████▄▄█▄▄                        │
│ Weight: Z   │ 10┴──────────────────────────────────────────────────────│
│ Cap: L      │   6.3 12.5 25 50 100 200 400 800 1.6k 3.15k 6.3k 12.5k 20k│
│ [▶ START]   │   Scrubber Crosshair: 2.5 kHz = 61.2 dB (A > Z Highlight)│
└────────────────────────────────────────────────────────────────────────┘
```

### Key Mobile Behaviors:
- **Touch Scrubber**: Touching and dragging across the frequency spectrum displays a dynamic vertical crosshair with a floating tool-tip badge showing the exact band frequency, weighted dB level, and provenance flags.
- **Acoustic Reversal Treatment**: Retains the contrasting borders and highlight styling when A-weighting exceeds Z or C at 2–4 kHz.

---

## 5. Screen 4: Mobile Data Table, Trends & Export Hub

### Wireframe
```text
┌────────────────────────────────────────────────────────┐
│ Data Table & Logs   [Filter: All ▼]      [Export ⤓]    │
├────────────────────────────────────────────────────────┤
│ Buffer: 248 rows in memory | SQLite Log: Active        │
├────────────────────────────────────────────────────────┤
│ ┌────────────────────────────────────────────────────┐ │
│ │ 11:34:12.4  |  Elapsed: 142.0s  |  Status: Logged  │ │
│ │ LAF: 62.4 dB   LAS: 61.8 dB   LCpeak: 84.1 dB      │ │
│ │ Marker: [🔴 Community Noise]                       │ │
│ └────────────────────────────────────────────────────┘ │
│ ┌────────────────────────────────────────────────────┐ │
│ │ 11:34:11.4  |  Elapsed: 141.0s  |  Status: Logged  │ │
│ │ LAF: 68.9 dB   LAS: 64.2 dB   LCpeak: 91.2 dB      │ │
│ │ Marker: None                                       │ │
│ └────────────────────────────────────────────────────┘ │
│ (Virtualized dynamic ListView with high-speed scroll)   │
├────────────────────────────────────────────────────────┤
│ ACTION SHEET: [ Share CSV ]  [ Share Excel ]  [ JSON ] │
└────────────────────────────────────────────────────────┘
```

### Key Mobile Behaviors:
- **Card-Based Tabular Rows**: On mobile narrow displays, horizontal data tables wrap into readable vertical sample cards.
- **Android Native Share Sheet**: Tapping **Export** generates the file in the app sandbox and invokes Android's native share modal (`Intent.ACTION_SEND`), letting the engineer send the report directly via email, messaging, or cloud storage.
