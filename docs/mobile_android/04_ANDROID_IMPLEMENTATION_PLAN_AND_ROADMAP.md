# HBKG Android Mobile — Implementation Roadmap & Execution Plan

This document defines the structured, sequential implementation roadmap for developing the Android Mobile edition of **HBKG Sound Level Meter Studio**.

---

## 1. High-Level Phasing Overview

```mermaid
flowchart TD
    classDef done fill:#1e293b,stroke:#059669,stroke-width:2px,color:#34d399;
    classDef inprog fill:#1e293b,stroke:#0284c7,stroke-width:2px,color:#38bdf8;
    classDef pending fill:#1e293b,stroke:#64748b,stroke-width:1px,color:#94a3b8;

    subgraph P1["Phase 1: Architecture & Adaptive Shell"]
        P1_1["1.1 Responsive Breakpoints & Shell"]:::done --> P1_2["1.2 Bottom Navigation Bar (Material 3)"]:::done
    end

    subgraph P2["Phase 2: Mobile Dashboard"]
        P2_1["2.1 Vertical Adjustable Split View"]:::done --> P2_2["2.2 Thumb Zone Controls & ISO Markers"]:::done
    end

    subgraph P3["Phase 3: Mobile Frequency Engine"]
        P3_1["3.1 Portrait 1/3-Octave Frequency View"]:::done --> P3_2["3.2 Landscape 36-Band Touch Scrubber"]:::done
    end

    subgraph P4["Phase 4: Remote Screen & Gestures"]
        P4_1["4.1 Pinch-to-Zoom & Touch Forwarding"]:::done --> P4_2["4.2 Floating Recording Bar & Bottom Sheet"]:::done
    end

    subgraph P5["Phase 5: Platform Services & Networking"]
        P5_1["5.1 Scoped Storage & Share Intents"]:::done --> P5_2["5.2 Foreground Service & Network Discovery"]:::done
    end

    subgraph P6["Phase 6: Verification & Release"]
        P6_1["6.1 Mobile Widget & Integration Tests"]:::done --> P6_2["6.2 Android APK Release Compilation"]:::pending
    end

    P1 --> P2 --> P3 --> P4 --> P5 --> P6
```

### Phase Milestone Breakdown

| Phase | Focus Area | Key Deliverables | Status |
| :--- | :--- | :--- | :---: |
| **Phase 1** | **Adaptive Shell** | Breakpoints (< 600 dp phone vs. $\ge 840$ dp desktop), Bottom Navigation Bar | `Completed` |
| **Phase 2** | **Mobile Dashboard** | Vertical split view, Hero tiles, thumb zone controls, ISO 1996 markers | `Completed` |
| **Phase 3** | **Frequency Engine** | Portrait condensed histogram, landscape scrubber crosshair, Z/C/A rules | `Completed` |
| **Phase 4** | **Mirrored Console** | 125ms LCD stream, tactile 7-key D-pad, media recording bottom sheets | `Completed` |
| **Phase 5** | **Platform Services** | Scoped storage, share sheet intents, subnet IP discovery, BLE service | `Completed` |
| **Phase 6** | **Verification & APK** | Automated mobile test suite (196 tests passing), APK build setup | `In Progress` |

---

## 2. Detailed Phase Specifications

### Phase 1: Adaptive Navigation Shell & Breakpoints
- **Objective**: Introduce dynamic layout switching so the app automatically selects between the Desktop Navigation Rail (for PC / DEX) and the Mobile Bottom Navigation Bar (for phones).
- **Tasks**:
  - [ ] Implement `AdaptiveNavigationShell` wrapping `LayoutBuilder`.
  - [ ] Breakpoint logic:
    - Width $\ge 600\text{ dp}$: Desktop Navigation Rail with wide multi-pane layout.
    - Width $< 600\text{ dp}$: Mobile Scaffold with Material 3 `NavigationBar` (Dashboard, SLM, Spectrum, More).
  - [ ] Implement the "More" bottom sheet / drawer hub to navigate to Data Table, Device Files, Metadata, and Settings.
- **Verification**: Resize desktop window below 600 dp to verify automatic transition without app restart.

---

### Phase 2: Mobile Dashboard & Vertical Adjustable Split
- **Objective**: Deliver an ergonomic, one-handed field monitoring screen with manually adjustable sections.
- **Tasks**:
  - [ ] Adapt `AdjustableSplitView` to support `Axis.vertical` with an intuitive touch drag handle pill.
  - [ ] Top Section: Giant digital SPL reading ($L_{\text{AF}}$), broadband arc meter, and Leq chips.
  - [ ] Bottom Section: Compact 1/3-octave spectrum preview that expands when dragged up.
  - [ ] Thumb Zone: Pinned Start/Pause measurement button, `Z|C|A` weighting switch, and 4 ISO 1996 event marker buttons.
  - [ ] Implement haptic feedback on marker presses (`HapticFeedback.lightImpact()`).
- **Verification**: Drag the handle up and down smoothly; verify persistent split ratio in `SharedPreferences`.

---

### Phase 3: Mobile Frequency Analysis (Portrait + Landscape Scrubber)
- **Objective**: Ensure comprehensive 1/3-octave spectrum inspection on small screens.
- **Tasks**:
  - [ ] **Portrait Mode**: Render 1/3-octave histogram with automatic horizontal scroll or condensed 33-band grouping.
  - [ ] **Landscape Mode**: Auto-detect orientation ($90^\circ$) to display full-width 36/44 band spectrum with zero label truncation.
  - [ ] **Touch Scrubber**: Add gesture detector over the histogram to show a vertical crosshair line and a floating badge displaying the touched band frequency (e.g. `1.0 kHz = 58.4 dB [Z]`).
  - [ ] Retain all IEC 61672 rules: Z behind $\rightarrow$ C middle $\rightarrow$ A on top, and dynamic reversal highlight at $2-4\text{ kHz}$.
- **Verification**: Rotate device between portrait and landscape; test touch scrubbing across all frequency bands.

---

### Phase 4: Mobile SLM Mirrored Console, Keypad & Media Recording
- **Objective**: Full remote control of the sound level meter's LCD with tactile D-pad keypad console, status light ring, and zero-bloat native video recording.
- **Tasks**:
  - [ ] Implement **Status Light Ring Emulation**: Real-time circular status ring at top of screen (Solid Green = Measuring, Flashing Amber = Ready/Paused, Red/Purple = Overload).
  - [ ] Implement **125ms Display Streaming Pipeline**: Polling `http://<IP>/display/tmp/screenDump.png` at 8 FPS with automatic cache-busting.
  - [ ] Add auto-check for `/WebXi/Applications/SLM/Setup/NetworkWebserverDisplay` with 1-tap enable action if disabled.
  - [ ] Implement **Tactile Hardware D-Pad Keypad Console** (mirroring `/display/` and Noise Partner):
    - Up, Down, Left, Right, Menu/OK center button (`☰`), Stop (`■`), and Start/Pause (`⦿`).
    - Haptic touch vibration on actuation (`HapticFeedback.lightImpact()`).
    - Long-press repeat (`&Argument=1000` after 500ms) for accelerated parameter stepping.
  - [ ] Wrap the mirrored LCD in `InteractiveViewer` for smooth 1x to 4x pinch-to-zoom and pan.
  - [ ] Primary Screen Controls: Screenshot (PNG), Record Video (MP4 toggle) with duration counter.
  - [ ] Implement **Progressive Disclosure Bottom Sheets**:
    - **Media Settings Sheet**: Native MediaCodec / MediaRecorder with Audio choices:
      1. *No Audio / Mute* (Default: video stream only, audio track omitted).
      2. *AAC (Lossy)* — 64 to 320 kbps.
      3. *Opus (Lossy)* — 32 to 192 kbps.
      4. *FLAC (Lossless)* — Linear PCM / FLAC high-fidelity capture.
      5. 10-preset x264 effort slider (`0: Ultrafast` to `9: Placebo`).
    - **Display Settings Sheet**: Fit to View, 1x, 2x, 3x, 4x zoom levels; Interpolation filters; Refresh rates (125ms / 250ms / 500ms); Invert LCD filter.
- **Verification**: Actuate all 7 D-pad buttons on live SLM; verify 125ms screen stream update; test screenshot and video recording sheets.

---

### Phase 5: Android Platform Services, Permissions & Graceful Degradation
- **Objective**: Ensure seamless background measurement, hotspot discovery, and Android 10–15 compatibility.
- **Tasks**:
  - [ ] Update `android/app/src/main/AndroidManifest.xml`:
    - `INTERNET`, `ACCESS_NETWORK_STATE`
    - `ACCESS_FINE_LOCATION` (GPS & Wi-Fi SSID on Android 10–12)
    - `NEARBY_WIFI_DEVICES` (Android 13+)
    - `POST_NOTIFICATIONS` & `FOREGROUND_SERVICE`
    - `WAKE_LOCK`
  - [ ] Implement **Android Version Gating & Notification Toasts**:
    - Material You theming toggle disabled on Android 10–11 with toast: *"Dynamic Color requires Android 12 or newer"*.
    - Nearby Wi-Fi discovery falls back to fine location on Android 10–12 with informative explanation.
  - [ ] Mobile Connectivity Suite:
    - Primary: Subnet scanner for Phone's Mobile Wi-Fi Hotspot (`192.168.43.0/24`).
    - Secondary: Direct AP mode with Android `NetworkRequest` binding to prevent cellular data fallback.
  - [ ] Integrate native Android Share Sheet via `share_plus`:
    - One-tap sharing of exported CSV, JSON, and XLSX reports directly to email, WhatsApp, or Google Drive.
  - [ ] Implement background measurement service with persistent ongoing notification (`flutter_foreground_task`).
  - [ ] Implement screen wake-lock toggle for tripod field monitoring (`wakelock_plus`).
- **Verification**: Start measurement, turn off phone screen for 5 minutes, turn back on and verify zero dropped acoustic samples.

---

### Phase 6: Mobile Table, Metadata & Device Files
- **Objective**: Optimize data intensive screens for compact displays.
- **Tasks**:
  - [ ] Data Table: Replace horizontal multi-column table with responsive vertical acoustic sample cards.
  - [ ] Metadata: Present Web-XI slots 1–9 inside an ergonomic modal bottom sheet with a 1-tap "Get Device GPS" button.
  - [ ] Device Files: Mobile list view for SD card BKC/CSV files with download progress bar.
- **Verification**: Browse device files and download a measurement record to mobile storage.

---

### Phase 7: Verification, Automated Testing & Android Build
- **Objective**: Complete test pass, Android version gating verification, and release APK compilation.
- **Tasks**:
  - [ ] Write responsive widget tests validating `< 600 dp` breakpoint transitions.
  - [ ] Unit tests for Android version gating logic and feature degradation messages.
  - [ ] Run `flutter analyze lib test`.
  - [ ] Run `flutter test`.
  - [ ] Compile production Android APK: `flutter build apk --release`.
  - [ ] Compile Android App Bundle: `flutter build appbundle --release`.
- **Verification**: Inspect generated APK in `build/app/outputs/flutter-apk/app-release.apk`. Verify APK size remains under 25 MB.
