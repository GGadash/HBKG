# HBKG Mobile — Benchmark & Influence Analysis: SLM Web Interface (/display/), Noise Partner & Enviro Noise Partner

## 1. Executive Summary & Objective

This document analyzes the design patterns, ergonomics, technical workflows, and functional limits of:
1. **The Live SLM Remote Display Interface** (`http://192.168.137.214/display/`) and Diagnostic Root (`http://192.168.137.214/`) hosted directly on the HBK 2255 Sound Level Meter hardware.
2. **HBK Noise Partner** (`com.hbk.remotecontrol`) — The official mobile companion app for general broadband sound measurement and acoustic decoupling.
3. **HBK Enviro Noise Partner** (`com.bksv.environmentalnoise`) — The specialized companion app for environmental noise surveys, ISO 1996 event markers, and 1/3-octave tonal investigation.

By studying these reference implementations, **HBKG Sound Level Meter Studio Mobile** adopts their proven ergonomic strengths while delivering a vastly superior mobile experience — combining the **hardware keypad mirroring of `/display/`**, the **sleek digital-twin console of Noise Partner**, and the **advanced multi-weighting, overlapping histograms, and native media recording of HBKG PC**.

---

## 2. Live SLM Remote Display Interface (`http://192.168.137.214/display/`)

Direct interrogation of the instrument connected at `http://192.168.137.214/display/` reveals the exact protocol, HTML structure, endpoints, and event loops used by the physical meter for browser-based remote control:

### 2.1 Hardware Architecture & Setup Pre-requisite
- **Setup State Hook**:
  - The page queries `GET /WebXi/Applications/SLM/Setup/NetworkWebserverDisplay`.
  - If `1`, the display canvas and control buttons are revealed (`#screen.style.display = 'block'`).
  - If `0`, the page reveals an informative setup prompt:
    > *"Please enable the webserver display on the SLM. System Settings → Network settings → Web server display"*
- **Hardware Telemetry Profile**:
  - Device Type: `HBK 2255` (Class 1 Sound Level Meter)
  - Serial Number: `100868`, Hardware: `1.7.0.1`, Firmware: `FW-2255-000` (Software `1.3.0.478`).

### 2.2 Live Display Stream Architecture
- **Image Source**: `tmp/screenDump.png`
- **Streaming Loop**:
  ```javascript
  var screenShotElement = document.getElementById('screenShot');
  function updateScreenshot() {
      var newImage = new Image();
      newImage.src = 'tmp/screenDump.png?rand=' + Math.random();
      newImage.onload = function() { screenShotElement.src = newImage.src; };
  }
  setInterval(updateScreenshot, 125); // 125 ms = 8 FPS
  ```
- **Stream Rate**: Updates every **125 ms** (exactly 8 Hz), matching the SLM's internal display frame refresh cycle.
- **Cache-Busting**: Appends `?rand=` query parameter to bypass browser caching.

### 2.3 Physical Button Controls & REST Endpoints
The `/display/` page implements 7 physical buttons arranged in a clean D-pad and transport cluster:

```text
               ┌──────────┐
               │    ↑     │  Up: keypress('Up') -> PUT /WebXi/Applications/SLM?Action=keyUp
               └──────────┘
      ┌──────────┐ ┌──────────┐ ┌──────────┐
      │    ←     │ │    ☰     │ │    →     │  Left: keypress('left')
      └──────────┘ └──────────┘ └──────────┘  Menu: keypress('Menu')
               ┌──────────┐                   Right: keypress('Right')
               │    ↓     │  Down: keypress('Down') -> PUT /WebXi/Applications/SLM?Action=keyDown
               └──────────┘
      ┌──────────┐            ┌──────────┐
      │    ■     │            │    ⦿     │  Stop: PUT /WebXi/Applications/SLM?Action=Stop
      └──────────┘            └──────────┘  Start/Pause: PUT /WebXi/Applications/SLM?Action=StartPause
```

### 2.4 Control Interaction Rules:
1. **Single Click vs. Long-Press Repeat**:
   - Single click sends `Action=key<Name>`.
   - Holding a button down for $>500\text{ ms}$ sends `Action=key<Name>&Argument=1000`, triggering continuous scrolling or acceleration on the instrument.
2. **Haptic Touch Feedback**:
   - Executes `navigator.vibrate(5)` on every button press, providing tactile confirmation.
3. **Keyboard Shortcuts**:
   - `Enter` $\rightarrow$ Menu (`☰`).
   - `r` $\rightarrow$ Start / Pause (`⦿`).
   - `s` $\rightarrow$ Stop (`■`).
   - Arrow keys $\rightarrow$ D-Pad navigation.

---

## 3. HBK Noise Partner Benchmark (`com.hbk.remotecontrol`)

**HBK Noise Partner** is the official mobile companion app developed by Brüel & Kjær / HBK for Android and iOS.

### 3.1 Core Ergonomic Philosophy: Acoustic Decoupling
- An operator standing next to a sound level meter causes sound wave diffraction, shadowing, and reflections off their chest and shoulders, distorting high-frequency acoustic measurements ($> 1\text{ kHz}$) by up to $1.5 - 3.0\text{ dB}$.
- Noise Partner decouples the operator from the sound field by allowing full wireless remote control from 10 to 30 meters away over Wi-Fi, preserving true Class 1 acoustic free-field integrity.

### 3.2 Visual & Tactile Refinements in Noise Partner:
1. **Instrument Enclosure Digital Twin**:
   - Unlike the bare-bones HTML layout of `http://192.168.137.214/display/`, Noise Partner renders an elegant, photorealistic virtual bezel representing the physical sound level meter.
   - The screen sits centered within an authentic instrument bezel with rounded corners.
2. **Hardware Status Light Ring Emulation**:
   - Emulates the signature physical LED light ring surrounding the top of the meter:
     - **Solid Vivid Green**: Actively measuring.
     - **Slow Flashing Amber**: Idle / standby (ready to measure).
     - **Fast Flashing Amber**: Paused during an active measurement.
     - **Solid Purple / Red**: Acoustic overload / microphone clipping.
3. **Tactile Virtual Keypad**:
   - Renders 3D-styled, tactile physical buttons (Up, Down, Left, Right, Menu, Stop, Start/Pause) positioned directly below the display screen within comfortable thumb reach.
4. **Broadband Focus**:
   - Focuses primarily on single broadband levels (e.g. $L_{\text{AF}}$, $L_{\text{Aeq}}$) and field annotations (camera photos and audio voice notes).

---

## 4. HBK Enviro Noise Partner Benchmark (`com.bksv.environmentalnoise`)

**HBK Enviro Noise Partner** is designed specifically for environmental compliance surveys (ISO 1996, BS 4142, and EPA standards).

### 4.1 Key UI/UX Patterns in Enviro Noise Partner:
1. **4-Channel ISO 1996 Event Marker Ribbons**:
   - Provides 4 distinct, color-coded marker channels (e.g. M1: Community, M2: Industrial, M3: Traffic, M4: Aircraft) to isolate transient sound events from ambient background levels.
2. **Retroactive Pre-Delay Buffer (5s / 10s)**:
   - When an operator hears a noise event and presses a marker button, the app automatically backdates the event onset by 5 or 10 seconds to capture the true beginning of the acoustic transient.
3. **1/1- and 1/3-Octave Real-Time Frequency Analysis**:
   - Spectrum bar charts for detecting tonal penalties and pure tones.
4. **Stepped Time-History Strip Charts**:
   - Continuous graphical logging curve with marker spans highlighted directly above the graph.

---

## 5. Comprehensive Benchmark Comparison Matrix

| Feature / Capability | SLM Web Server (`/display/`) | Noise Partner (`com.hbk.remotecontrol`) | Enviro Noise Partner (`com.bksv.environmentalnoise`) | **HBKG Studio Mobile (Our App)** |
| :--- | :---: | :---: | :---: | :---: |
| **Platform Target** | Web Browser (HTML5) | iOS & Android | iOS | **Android 10+ & Windows PC** |
| **SLM Screen Stream** | 8 FPS (`tmp/screenDump.png`) | Proprietary Web-XI stream | Proprietary Web-XI stream | **8 FPS 125ms Stream + Zoom (1x–4x)** |
| **Hardware Keypad** | Basic HTML buttons | Polished virtual D-pad | Limited | **Tactile Console D-Pad + Haptic Triggers** |
| **Status Light Ring** | None | Yes (LED Ring emulation) | Yes (LED Ring emulation) | **Full Status Ring Banner & Overload Alert** |
| **Primary vs Collapsible** | Fixed HTML layout | Fixed screens | Fixed screens | **Progressive Disclosure: Main vs Sheets** |
| **Simultaneous Z/C/A** | None | Single Selected | Single Selected | **Simultaneous Z, C, and A (IEC 61672)** |
| **Histogram Overlap** | None | None | Grouped Only | **Overlapping & Grouped (User Choice)** |
| **Dynamic Reversal Outline**| None | None | None | **High-contrast outline when $A > Z$** |
| **Manually Adjustable Split**| None | None | None | **Vertical Draggable Split Handle** |
| **ISO 1996 Markers** | None | None | 4 Channels + Pre-delay | **4 Channels + Pre-delay + Haptics** |
| **Media Recording** | None | Photos + Voice Notes | Voice Notes Only | **Native Video (MP4) + Mute/AAC/Opus/FLAC** |
| **Audio Track Options** | None | Fixed Voice Note | Fixed Voice Note | **No Audio (Default), AAC, Opus, FLAC** |
| **Offline Data Export** | Manual File Download | Cloud / Proprietary | Cloud / Proprietary | **CSV, XLSX, JSON via Native Share Sheet** |
| **Network Discovery** | Manual IP Entry | Bluetooth / Wi-Fi | Bluetooth / Wi-Fi | **Hotspot Auto-Scan, AP Binding, mDNS** |

---

## 6. Synthesis: The HBKG Mobile SLM Screen Architecture

In response to findings from `http://192.168.137.214/display/` and the Noise Partner Android app, the **HBKG Mobile SLM Screen Tab** is structured around **Two Golden Rules**:
1. **Primary Controls Always on Main Screen**:
   - The Mirrored LCD Display (sharp 125ms 8 FPS stream).
   - The Status Light Ring indicator banner.
   - The Virtual Hardware D-Pad & Control Keypad (Up, Down, Left, Right, Menu, Stop, Start/Pause).
   - Quick Media Actions: Screenshot (PNG) and Record Video (MP4 toggle).
2. **Progressive Disclosure for Advanced PC Options**:
   - Secondary settings from the PC workstation app are neatly organized inside slide-up bottom sheets and expandable toolbars:
     - **Media Recording Settings Sheet**: Audio track selector (No Audio/Mute, AAC, Opus, FLAC), x264 10-preset effort slider (`ultrafast` to `placebo`), bitrate, sample rates.
     - **Display & Zoom Settings Sheet**: Fit to View, 1x, 2x, 3x, 4x zoom levels; Interpolation filters (Bilinear, Bicubic, Nearest); Refresh rate (125ms / 250ms / 500ms); Invert LCD filter.
     - **Keypad Mode Switcher**: Toggle between **Virtual Keypad Console** (D-pad below screen) and **Full Screen Display** (direct touch forwarding on screen).
     - **Webserver Display Prerequisite Check**: Automatic check against `/WebXi/Applications/SLM/Setup/NetworkWebserverDisplay` with a 1-tap enable prompt if inactive.
