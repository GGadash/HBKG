# Influence 1: HBK Noise Partner (Android) – Architecture, Features & Implementation Guide

> **Document Identifier:** `Influence_1_noise-partner_Android.md`  
> **Source Application:** [Noise Partner on Google Play Store](https://play.google.com/store/apps/details?id=com.hbk.remotecontrol&hl=en)  
> **Package ID:** `com.hbk.remotecontrol`  
> **Developer:** Hottinger Brüel & Kjær A/S (Virum, Denmark)  
> **Target Hardware:** B&K 2245 & HBK 2255 Class 1 Sound Level Meters  
> **Target SLM Verification Endpoint:** `http://192.168.137.214/WebXi/`  
> **Companion Software:** BZ-7300 Noise Partner License, BZ-7400 PC Software  

---

## 1. Executive Summary & Application Philosophy

The **Noise Partner** Android application (`com.hbk.remotecontrol`) is the official frontline mobile tool created by Hottinger Brüel & Kjær (HBK) for acoustic technicians, environmental officers, and sound consultants operating B&K 2245 and HBK 2255 sound level meters.

### Core Philosophy
1. **Operator Acoustic De-coupling:** Measuring sound in close proximity to the human body causes sound reflections and diffractions (body-shielding effect), distorting high-frequency sound waves by up to 3–6 dB. Noise Partner allows the technician to place the SLM on a tripod and control the measurement from 5 to 30 meters away over Wi-Fi, ensuring pure, undisturbed acoustic field measurements.
2. **True Hardware Mirroring:** Instead of displaying an abstract mobile view, the app renders a pixel-accurate or layout-correlated mirror of the physical SLM screen, accompanied by an ergonomic remote control keypad that replicates the instrument's physical buttons.
3. **Structured Field Context (Metadata & Annotations):** Acoustic data without context is vulnerable to legal dispute. Noise Partner embeds photos, voice memos, GPS locations, and standardized building acoustics/environmental metadata directly into the measurement container on the instrument.
4. **Zero-Configuration Handshake:** The app utilizes Bluetooth Low Energy (BLE) for effortless local discovery and credential exchange, seamlessly transitioning to high-bandwidth Wi-Fi for low-latency telemetry streaming.

---

## 2. Screen-by-Screen Visual & Architectural Analysis

Based on direct examination of the application binaries, visual assets, and Google Play Store interfaces, the Android application is structured around five primary screens:

```
┌────────────────────────────────────────────────────────────────────────┐
│                        NOISE PARTNER NAVIGATION                        │
├────────────────────────────────────────────────────────────────────────┤
│                                                                        │
│   [Screen 1: Instruments] ──────► [Screen 2: Remote Viewport]          │
│   (Discovery & Connection)        ├── [Screen 3: Metadata]             │
│                                   ├── [Screen 4: Setup Templates]      │
│                                   └── [Screen 5: Measurement Settings] │
│                                                                        │
└────────────────────────────────────────────────────────────────────────┘
```

---

### Screen 1: Instrument Discovery & Connection Hub (`Instruments`)

#### Visual Layout & Elements
* **Top App Bar:**
  * Left: `+` (Plus icon) for manually adding an instrument via static IP address or hostname.
  * Center: Screen title `Instruments` in clean sans-serif typography.
  * Right: Application brand icon (`N` enclosed in a dark slate-green badge, identifying the *Noise Partner* task profile).
* **Instrument List Cards:**
  * **Device Silhouette Avatar:** Graphical representation of the physical sound level meter (identifying whether it is a B&K 2245 or HBK 2255).
  * **Custom User Nickname:** e.g., *"Michael's instrument"*, *"John's Instrument"*, configured in the instrument's network setup.
  * **Model & Serial Identifier:** e.g., `Type 2245 - SN 000529`, `Type 2255 - SN 000403`.
  * **Dual Radio Status Indicators:**
    * **Bluetooth Icon (`ᛒ`):** Indicates active Bluetooth Low Energy (BLE) proximity detection.
    * **Wi-Fi Icon (`📶`):** Indicates active IP connectivity (either via Wi-Fi Infrastructure or instrument Hotspot `BK2255-XXXXXX`).
* **Connection Workflow:**
  * Tapping a discovered instrument card initiates an automated WebSocket/HTTP handshake to `/WebXi/Applications/SLM`.
  * Once authenticated, the app navigates immediately to Screen 2 (Remote Viewport).

---

### Screen 2: Live Remote Viewport & Hardware D-Pad Controller

This is the primary operational dashboard of the application. It splits the phone screen into three functional zones:

```
┌────────────────────────────────────────────────────────────────────────┐
│ [John's Instrument]                              [Instrument Icon] [N] │
├──────────────────────────────────┬─────────────────────────────────────┤
│   [ 📄 No active template ]      │       [ 🏷️ No active template ]     │
├──────────────────────────────────┴─────────────────────────────────────┤
│                                                                        │
│   ┌────────────────────────────────────────────────────────────────┐   │
│   │ Started 🕒 13:40:17        ⦿ 1              Elapsed 00:00:08   │   │
│   ├────────────────────────────────────────────────────────────────┤   │
│   │ LAF                                                    32.2 dB │   │
│   │ [█████████|                                                  ] │   │
│   │  20   40   60   80   100   120   140                           │   │
│   │                                                                │   │
│   │ LAF                                                    32.2 dB │   │
│   │ LCpeak                                                 68.0 dB │   │
│   │ LAFmax                                                 45.4 dB │   │
│   │                                                                │   │
│   │ 🔋 7 h                     📶                                📱 │   │
│   └────────────────────────────────────────────────────────────────┘   │
│                                                                        │
├────────────────────────────────────────────────────────────────────────┤
│                                   ▲                                    │
│                              ◄  ( ☰ )  ►                               │
│                                   ▼                                    │
│             [ ■ Stop ]                       [ ⦿ Start/Pause ]         │
└────────────────────────────────────────────────────────────────────────┘
```

#### Detailed Breakdown of Screen 2 Components:
1. **Header & Context Bar:**
   * Displays the connected instrument's nickname (e.g., `John's Instrument`).
   * Battery level and connection status badge.
2. **Dual Template Quick-Action Pills:**
   * **Left Pill (`[ 📄 No active template ]`):** Opens Screen 4 (Setup Templates) to quickly switch measurement configurations (e.g., Room Background vs. Reverberation Time).
   * **Right Pill (`[ 🏷️ No active template ]`):** Opens Screen 3 (Metadata Templates) to assign active tags, project names, room numbers, or measurement location indices.
3. **Live Mirrored SLM Viewport:**
   * **Operational State Top Ribbon:**
     * **Green background:** Instrument is actively running / integrating. Displays `Started <time>`, Measurement Index (`⦿ 1`), and `Elapsed <hh:mm:ss>`.
     * **Yellow/Amber background:** Instrument is paused. Displays `Paused <time>` and frozen elapsed time.
     * **Red/Dark background:** Instrument is stopped or has experienced an overload condition.
   * **Analog Fast Bar Graph:**
     * High-speed visual bar graph representing instantaneous $L_{AF}$ (centibel resolution).
     * Scaled dynamically (typically 20 dB to 140 dB).
     * Features a vertical red limit line indicator denoting peak or threshold warnings.
   * **Primary Digital Telemetry:**
     * Rendered in large, bold numbers with right-aligned units (`dB`):
       * $L_{AF}$ (Instantaneous Fast A-weighted Sound Pressure Level)
       * $L_{Cpeak}$ (Peak C-weighted Sound Level)
       * $L_{AFmax}$ (Maximum Fast A-weighted Level recorded during the run)
   * **Status Tray:**
     * Remaining battery runtime expressed in **hours** (e.g., `🔋 7 h`), calculated from the internal battery gauge rather than just a percentage.
     * Active Wi-Fi signal strength icon.
     * Remote client connected icon.
4. **Ergonomic Hardware D-Pad & Control Keypad:**
   * Located at the bottom thumb zone for one-handed operation.
   * **5-Way Navigation Pad:** Up, Down, Left, Right arrows and center `Menu / Power` button. These send physical key simulation events to the SLM, allowing the operator to navigate menus remotely.
   * **Dedicated Stop Button (Left):** Square button icon (`■`). Terminates the active measurement and triggers the result save cycle.
   * **Dedicated Start / Pause Button (Right):** Large concentric ring button icon (`⦿`). Starts a new measurement or toggles between running and paused states.

---

### Screen 3: Metadata & Project Taxonomy Editor (`Metadata`)

#### Visual Layout & Elements
* **Header:** `Metadata` title with a `Done` confirmation button.
* **Segmented Mode Switcher:** `[ Metadata | Templates ]`.
* **Standard Field List with Drill-Down Selectors (`>`):**
  * `Project` $\rightarrow$ Target project name (e.g., `Project Name`).
  * `Source Room` $\rightarrow$ Description or room identifier (e.g., `Living Room`, `Plant Room`).
  * `Receiving Room` $\rightarrow$ Target receiving room identifier (e.g., `Bedroom 1`).
  * `Test Type` $\rightarrow$ Categorization (e.g., `Airborne`, `Impact`, `Facade`, `Environmental`).
  * `Measurement Type` $\rightarrow$ Standard ISO acoustic measurement classification (e.g., `L1`, `L2`, `B1`, `B2`).
  * `Source Number` $\rightarrow$ Acoustic source identifier (e.g., `S1`, `S2`).
  * `Position` $\rightarrow$ Microphone position number (e.g., `1`, `2`, `3`).
  * `Decay Number` $\rightarrow$ Reverberation decay measurement index (e.g., `1`, `2`).
  * `Serial Band` $\rightarrow$ Band sequence counter.
* **Functionality:**
  * When populated, these metadata attributes are transmitted to the instrument via Web-XI (`/WebXi/Applications/SLM/Setup`) and written into the `.total.bkc` and `.bkz` measurement headers.

---

### Screen 4: Setup Templates Management (`Setup template`)

#### Visual Layout & Elements
* **Header:** `Setup template` with `Done` button.
* **Pre-Configured Template List:**
  * `BA Room Background` – Configured for quiet room background noise measurements (low noise threshold, A/C/Z broadband, 1/3-octave logging).
  * `BA Reverberation Time` – Configured for impulse or interrupted noise decay measurements ($T_20$, $T_30$, high-speed 10 ms/100 ms logging).
  * `BA Level` – Configured for standard airborne sound insulation source/receiving level measurements.
* **Bottom Action Button:**
  * `Add setup template` – Launches custom template creation wizard where integration time, weighting curves, and logging intervals can be customized and saved under a user-defined name.

---

### Screen 5: Comprehensive Measurement Settings (`Measurement settings`)

#### Visual Layout & Elements
* **Header:** `Back` button, `Measurement settings` title, `Done` button.
* **Top Mode Selector:** `Setup mode` $\rightarrow$ `SLM >` (Sound Level Meter mode).
* **Hierarchical Setting Categories:**
  1. **`Input >`**:
     * Microphone selection, transducer serial number, nominal sensitivity verification.
     * Sound Field: Free-field (`0`) vs. Diffuse-field (`1`).
     * Windscreen auto-detection (`InputWindscreenDetect`) and windscreen correction type.
  2. **`Measurement control >`**:
     * Preset measurement time (e.g., Manual, 1 min, 5 min, 15 min, 1 hour).
     * Automatic start timer, manual pause enablement.
     * Back-erase duration (e.g., erase last 5 seconds upon detecting unexpected transient noise like a dog barking).
  3. **`Broadband parameters >`**:
     * Time weightings: Fast ($F$), Slow ($S$), Impulse ($I$).
     * Frequency weightings: $A$, $C$, $Z$ (simultaneous multi-weighting).
     * Peak detectors ($L_{Apeak}$, $L_{Cpeak}$, $L_{Zpeak}$).
  4. **`Spectrum parameters >`**:
     * Bandwidth: 1/1 Octave vs. 1/3 Octave (`FrequencyCPBBandwidth`).
     * Frequency range: Infrasound (1 Hz to 20 kHz), Extended (6.3 Hz to 20 kHz), Normal (12.5 Hz to 20 kHz).
     * Spectral weighting: $Z$ (linear), $A$, or $C$.
  5. **`Fast logging >`**:
     * Logging period: 100 ms, 250 ms, 1 s, or custom $\Delta t$.
     * Profile parameters: $L_{Aeq}$, $L_{AFmax}$, $L_{AFmin}$, $L_{Cpeak}$, $L_{Zeq}$.
  6. **`Statistical parameters >`**:
     * User-defined percentile sound levels: $L_{N1}$, $L_{N2}$, $L_{N3}$, $L_{N4}$, $L_{N5}$ (typically $L_{10}$, $L_{50}$, $L_{90}$, $L_{95}$, $L_{99}$).
  7. **`Audio recording >`**:
     * Trigger modes: Manual, continuous, level-exceedance triggered.
     * Audio quality: High resolution (24-bit / 48 kHz FLAC/WAV) or compressed voice memo.
     * Pre-trigger buffer time (e.g., 5 seconds before trigger).

---

## 3. Web-XI REST API Mapping to Physical Instrument (`192.168.137.214`)

Every UI element observed in the Noise Partner Android application maps 1:1 to the native Web-XI REST interface running on the B&K 2245 / HBK 2255 hardware.

| Noise Partner Feature | Physical SLM Web-XI Endpoint | Method | JSON Key / Parameter |
| :--- | :--- | :--- | :--- |
| **Instrument State** | `/WebXi/Applications/SLM/State` | `GET` | `"State"` (`"Activated"`, `"Running"`, `"Paused"`, `"ResultMeasured"`) |
| **Start / Pause Key** | `/WebXi/Applications/SLM/Action` | `POST` | `{"Action": "StartPause"}` |
| **Stop Key** | `/WebXi/Applications/SLM/Action` | `POST` | `{"Action": "Stop"}` |
| **Remote D-Pad Navigation** | `/WebXi/Applications/SLM/Action` | `POST` | `{"Action": "Up"}`, `"Down"`, `"Left"`, `"Right"`, `"Menu"` |
| **Live Instantaneous $L_{AF}$** | `/WebXi/Applications/SLM/Outputs` | `GET` | `"LAF250ms"` (divide by 100 to get dB) |
| **Peak Level $L_{Cpeak}$** | `/WebXi/Applications/SLM/Outputs` | `GET` | `"LCpeak1s"` |
| **Integrated Equivalent $L_{Aeq}$** | `/WebXi/Applications/SLM/Outputs` | `GET` | `"LAeq"` |
| **1/3-Octave Fast Spectrum** | `/WebXi/Applications/SLM/Outputs` | `GET` | `"CPBLZF250ms"` (36-band array, 6.3 Hz to 20 kHz) |
| **1/3-Octave Integrated Spectrum**| `/WebXi/Applications/SLM/Outputs` | `GET` | `"CPBLZeq"` (36-band array, cumulative) |
| **Battery Runtime Remaining** | `/WebXi/Applications/SLM/Setup` | `GET` | Calculated from internal battery gauge (`BatteryRemainingMinutes`) |
| **Instrument Nickname** | `/WebXi/Applications/SLM/Setup` | `GET`/`PUT`| `"NetworkNickname"` (e.g. `"Hbk"`, `"John's Instrument"`) |
| **Metadata Slots 1–9** | `/WebXi/Applications/SLM/Setup` | `PUT` | `"Metadata1Name"`, `"Metadata1Text"`, ..., `"Metadata9Name"`, `"Metadata9Text"` |
| **Sound Field Correction** | `/WebXi/Applications/SLM/Setup` | `PUT` | `"InputSoundField"` (`0` = Free-field, `1` = Diffuse-field) |
| **Frequency Range Mode** | `/WebXi/Applications/SLM/Setup` | `PUT` | `"FrequencyRange"` (`0` = Infrasound, `1` = Extended, `2` = Normal) |
| **Physical Files & Projects** | `/WebXi/Applications/SLM/Data` | `GET` | Traversal: `/<Date>/<Measurement>/<File>.total.bkc` |

---

## 4. Key Strengths of Noise Partner (Android)

1. **Focused Simplicity:** The app does not attempt to be a full desktop analysis suite on a small phone screen; it focuses on **clean, rock-solid remote control, immediate visibility, and rapid annotation**.
2. **Ergonomic Remote Pad:** Technicians wearing gloves or operating with one hand can easily trigger Start/Pause or adjust settings via the large D-pad without having to touch delicate UI sliders.
3. **Template-Driven Efficiency:** Having **Setup Templates** and **Metadata Templates** visible as top-level action pills ensures that the technician never forgets to tag measurements with the correct project name or room code before hitting Start.
4. **Accurate Battery Gauge:** Reporting battery in **hours of remaining measurement time** (e.g. `7 h`) gives the operator immediate confidence in whether they can complete a full workday survey without needing to guess from a volatile percentage bar.

---

## 5. Implementation Roadmap for HBKG Studio

To incorporate the strongest aspects of Noise Partner (Android) into **HBKG Studio** while preserving all existing capabilities:

### Feature A: Dual Template Action Pills on SLM Screen
* **Location:** Directly above the SLM viewport on [`slm_screen_view.dart`](file:///e:/AI/Antigravity/HBKG/lib/features/slm_screen/slm_screen_view.dart).
* **Implementation:**
  * Add two stylish pill buttons: `[ 📄 Setup: Standard SLM ]` and `[ 🏷️ Project: <Name> ]`.
  * Tapping `[ 📄 Setup ]` opens a modal allowing quick switching between preset measurement modes (e.g., General Survey, Room Acoustics, Environmental Logging).
  * Tapping `[ 🏷️ Project ]` opens the existing Metadata Dialog with one tap.

### Feature B: Enhanced Hardware Remote Keypad
* **Location:** Bottom of [`slm_screen_view.dart`](file:///e:/AI/Antigravity/HBKG/lib/features/slm_screen/slm_screen_view.dart).
* **Implementation:**
  * Add an optional "Remote Controller" expander beneath the SLM screen featuring the authentic circular 5-way D-pad, large square Stop button, and concentric ring Start/Pause button.
  * Wire each button directly to `webXiClient.sendKeyAction()`, allowing technicians on touch-screen Windows tablets or field laptops to navigate SLM menus effortlessly.

### Feature C: Remaining Operational Hours Gauge
* **Location:** Header status bar and battery badge across all screens.
* **Implementation:**
  * Read the battery voltage / discharge rate from `/WebXi/Applications/SLM/Setup` and display the estimated operational runtime in hours (e.g. `🔋 85% (approx. 7.2 h)`).

### Feature D: Discovered Instrument Cards with Nickname & Radios
* **Location:** [`connection_screen.dart`](file:///e:/AI/Antigravity/HBKG/lib/features/connection/connection_screen.dart).
* **Implementation:**
  * Display discovered devices with their custom `NetworkNickname`, hardware silhouette, serial number, and active connection badges (Ethernet, Wi-Fi, Hotspot).

---

*End of Influence 1 (Noise Partner Android). Next document in sequence: `Influence_2_enviro_noise-partner_iOS.md`.*
