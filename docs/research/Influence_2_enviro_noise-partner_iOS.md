# Influence 2: HBK Enviro Noise Partner (iOS) – Architecture, Features & Implementation Guide

> **Document Identifier:** `Influence_2_enviro_noise-partner_iOS.md`  
> **Source Application:** [Enviro Noise Partner on Apple App Store](https://apps.apple.com/us/app/enviro-noise-partner/id1440270094)  
> **Bundle Identifier:** `com.bksv.environmentalnoise`  
> **Developer:** Hottinger Brüel & Kjær A/S (Virum, Denmark)  
> **Target Hardware:** B&K 2245 & HBK 2255 Class 1 Sound Level Meters  
> **Target SLM Verification Endpoint:** `http://192.168.137.214/WebXi/`  
> **Companion Software:** BZ-7301 Enviro Noise Partner License, BZ-7401 PC Desktop Software  
> **Primary Standards Supported:** ISO 1996-1/2 (Environmental Noise Assessment), DIN 45681 (Tonality), IEC 61672-1 Class 1, IEC 61260-1 Class 1 (CPB Octave Filters)

---

## 1. Executive Summary & Application Philosophy

The **Enviro Noise Partner** iOS application (`com.bksv.environmentalnoise`) is Hottinger Brüel & Kjær's specialized mobile flagship for environmental noise surveys, boundary noise monitoring, industrial complaint investigation, and legal compliance reporting.

While **Noise Partner** focuses on general remote control and hardware mirroring, **Enviro Noise Partner** transforms the sound level meter into a comprehensive **time-history logger, spectral investigator, and acoustic evidence collector**.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    NOISE PARTNER vs. ENVIRO NOISE PARTNER                   │
├──────────────────────────────────────┬──────────────────────────────────────┤
│ Noise Partner (BZ-7300)              │ Enviro Noise Partner (BZ-7301)       │
├──────────────────────────────────────┼──────────────────────────────────────┤
│ • General acoustic remote control    │ • Environmental compliance & survey  │
│ • SLM screen mirroring & D-pad       │ • Interactive time-history logging   │
│ • Point measurements (broadband)     │ • Multi-marker event tagging & scrub │
│ • Static building acoustics metadata │ • 1/3-octave profile & live cursor   │
│ • Single instrument focus            │ • FFT & 1/3-octave tonality analysis │
│ • Basic voice/photo notes            │ • Multi-meter synchronous survey     │
│ • Local storage trigger              │ • Live audio streaming & back-erase  │
└──────────────────────────────────────┴──────────────────────────────────────┘
```

### Core Design Principles

1. **Continuous Time-History Logging (Stepped Profiles):**  
   Environmental noise is never a single number. Noise levels fluctuate based on wind, passing traffic, industrial cycles, and wildlife. The application prioritizes continuous time-history profile plots ($L_{\text{Aeq}}$, $L_{\text{AFmax}}$, $L_{\text{AFmin}}$, $L_{N}$ percentiles) recorded at 1-second and fast (100 ms) intervals.

2. **Non-Destructive Event Isolation (Markers & Exclusions):**  
   A critical requirement in environmental noise consulting is isolating the specific offending sound (e.g., factory chiller) from intrusive extraneous events (e.g., a barking dog, passing motorcycle, sirens, or gusting wind). Enviro Noise Partner provides a 4-channel marker ribbon (`Marker 1`, `Marker 2`, `Marker 3`, and `Exclude`) that allows retroactive or real-time event tagging. When marked as `Exclude`, the math automatically subtracts that interval from the overall legal rating level ($L_r$).

3. **Retroactive Tagging via Pre-delay (Back-Erase):**  
   Transient noise events occur without warning. An operator cannot react before an airplane flies overhead or a dog barks. The app implements a configurable pre-delay buffer (e.g., 5 s, 10 s), enabling the surveyor to tap `Exclude` *after* hearing the sound, with the marker automatically extending backward in time to encapsulate the start of the event.

4. **Synchronized Spectral Investigation (Time-Profile + 1/3-Octave Split):**  
   In industrial noise complaints, low-frequency hums or high-frequency whines dictate community annoyance. The app seamlessly binds the time-history profile with the instantaneous 1/3-octave CPB spectrum. Selecting any time cursor or frequency bin highlights the exact band level across time.

5. **Acoustic Evidence Chain (Live Audio Streaming & Radial Dome Annotations):**  
   The operator can stream live calibrated microphone audio straight to Bluetooth headphones or smartphone speakers to verify distant noise sources while standing indoors or in a vehicle. A radial dome attachment menu embeds geo-tagged photos, video clips, voice memos, and checklists directly into the measurement file container.

---

## 2. Screen-by-Screen Visual & Architectural Analysis

Direct decompilation and inspection of the official iOS package, UI layouts, and simulator captures (`enviro_ios_screen1.png` to `enviro_ios_screen4.png`) reveal an intuitive, high-density environmental surveying interface.

```
┌────────────────────────────────────────────────────────────────────────┐
│                     ENVIRO NOISE PARTNER NAVIGATION                    │
├────────────────────────────────────────────────────────────────────────┤
│                                                                        │
│   [Screen 1: Instruments] ──────► [Screen 2: Survey Dashboard]         │
│   (Discovery & Multi-SLM)         ├── Tab A: [Total View]              │
│                                   ├── Tab B: [Profile View] (Stepped)  │
│                                   │   └── Sub-View: Profile + Spectrum │
│                                   ├── Tab C: [Annotations View]       │
│                                   └── [Modal: Radial Dome Menu]        │
│                                                                        │
└────────────────────────────────────────────────────────────────────────┘
```

---

### Screen 1: Instrument Discovery & Multi-Meter Management Hub (`Instruments`)

```
┌────────────────────────────────────────────────────────────────────────┐
│                                                                        │
│                              Instruments                           [E] │
│                                                                        │
│   ┌──────┐                                                             │
│   │ (..) │   Michael's instrument                       📶         >   │
│   │ (::) │   Type 2245 - SN 000310                                     │
│   └──────┘                                                             │
│   ──────────────────────────────────────────────────────────────────   │
│   ┌──────┐                                                             │
│   │ (..) │   John's instrument                          📶         >   │
│   │ (::) │   Type 2245 - SN 000531                                     │
│   └──────┘                                                             │
│   ──────────────────────────────────────────────────────────────────   │
│                                                                        │
│                                                                        │
│                 [      Add instrument manually.      ]                 │
│                                                                        │
└────────────────────────────────────────────────────────────────────────┘
```

#### Visual Elements & Layout Specs
* **Header:**
  * Title: `Instruments` centered in clean slate typography.
  * Right: Application brand pill `[E]` (Enviro Noise Partner brand icon, environmental leaf-green `#77A624`).
* **Instrument List Cards:**
  * **Hardware Silhouette Avatar:** High-contrast graphic depicting the physical sound level meter.
  * **Nickname:** Custom user-defined name configured on the instrument (e.g., `Michael's instrument`, `John's instrument`).
  * **Hardware Classification:** `Type 2245 - SN 000310` or `Type 2255 - SN 100868`.
  * **Connection Status:** Wi-Fi signal icon (`📶`) and chevron `>` indicating live reachability.
  * **Multi-Instrument Selection:** Supports simultaneous connection to multiple SLMs for synchronized boundary surveying (e.g., reference vs. property boundary).
* **Bottom Action Button:**
  * Pill button `Add instrument manually.` with solid environmental green fill `#77A624`, opening static IP / hostname entry dialog.

---

### Screen 2: Real-Time Logging Profile & Event Marking View (`Profile` Tab)

This is the primary surveying screen shown in `enviro_ios_screen1.png`.

```
┌────────────────────────────────────────────────────────────────────────┐
│ ⦿ 01                                                   🍾   🔋       [E] │
├───────────────────┬────────────────────────────────┬───────────────────┤
│       Total       │            Profile             │    Annotations    │
├───────────────────┴────────────────────────────────┴───────────────────┤
│ ◲ 12:03:30                                                 ⏱ 00:00:48  │
│                                                                        │
│ 120 ┼─────────────────────────────────────────────[█████]───────────── │
│     │                                             ░░░░░░░              │
│ 100 ┼─────────────────────────────────────────────░░░░░░░───────────── │
│     │                                             ░░░░░░░              │
│  80 ┼─────────────────────────────────────────────░█───█░───────────── │
│     │                                             ░█   █░   ┌─┐        │
│  60 ┼─────────────────────────────────────────────░█───█░───│ │─────── │
│     │         ┌─┐       ┌─┐                       ░█   █░ ┌─┤ │        │
│  40 ┼─────────│ ├───────┤ │───┌─┐                 ░█   █░ │ │ │        │
│     │ ┌───┐┌──┘ └──┐┌───┘ └───┘ └───┌──┐┌─┐       ░█   █░─┘ └─┘ ┌─┐    │
│  20 ┴─┘   └┘       └┘               └──┘└───┌─────░█───█░       └─┘─── │
│     12:03:40       12:03:50       12:04:00  │    12:04:10              │
│                                             └─ EXCLUDED                │
│                                                                        │
│ LAeq                                                           32.3 dB │
│                                  ● ○ ○                                 │
├───────────────┬────────────────┬───────────────┬───────────────────────┤
│   Marker 1    │    Marker 2    │   Marker 3    │        Exclude        │
│   (Beige)     │   (Sky Blue)   │ (Light Green) │      (Light Red)      │
├───────────────┴────────────────┴───────────────┴───────────────────────┤
│                                                                        │
│        ( ■ )                         ( 📎 )                    ( ⏸ )   │
│        Stop                       Attachment                   Pause   │
│                                                                        │
└────────────────────────────────────────────────────────────────────────┘
```

#### Detailed Breakdown of Screen 2 Components:
1. **Top Status & Header Bar:**
   * Left: Active measurement index `⦿ 01` (green indicator when running).
   * Center-Right: Instrument connection icon and battery status indicator.
   * Far-Right: App badge `[E]`.
2. **Three-Way Segmented Tab Bar:**
   * `[ Total ]`: Overall integrated values ($L_{\text{Aeq}}$, $L_{\text{AFmax}}$, $L_{\text{AFmin}}$, percentiles $L_{10}$, $L_{50}$, $L_{90}$, $L_{95}$, Peak).
   * `[ Profile ]`: (Active) Real-time logging time-history graph.
   * `[ Annotations ]`: Gallery of attached photos, audio memos, and notes.
3. **Survey Timing Sub-Header:**
   * Left: Measurement start timestamp (e.g., `◲ 12:03:30`).
   * Right: Elapsed measurement duration clock (e.g., `⏱ 00:00:48`).
4. **Interactive Stepped Time-History Plot:**
   * **Stepped Curve (Staircase Line):** Represents discrete 1-second Leq integration periods without linear interpolation artifacts, preserving exact legal measurement intervals.
   * **Dynamic Y-Axis:** 20 dB to 120 dB with light grid lines at 20 dB intervals.
   * **X-Axis:** Absolute wall-clock time ticks (`12:03:40`, `12:03:50`, `12:04:00`, `12:04:10`).
   * **Active Exclude Shading:** A vertical peach/light-red column marks an excluded noise event. The top boundary displays an orange-red highlight bar (`#C84228`), showing the precise bounds of the excluded epoch.
5. **Primary Metric Readout & Pagination Dots:**
   * Bold parameter label: `LAeq` (left).
   * High-contrast digital level: `32.3 dB` (right, large typographic weight).
   * Pagination dots `● ○ ○`: Swipe left/right toggles between Profile View 1 (Broadband time-history), Profile View 2 (Multi-parameter), and Profile View 3 (Profile + 1/3-Octave Spectrum).
6. **Continuous 4-Channel Marker Ribbon:**
   * Four contiguous full-width buttons for instant one-tap tagging:
     * `Marker 1` (Warm Beige `#E8D8A7`): Used for primary target noise (e.g., Factory Plant).
     * `Marker 2` (Sky Blue `#98D2EB`): Used for secondary noise (e.g., Road Traffic).
     * `Marker 3` (Light Leaf Green `#C2E2A3`): Used for ambient background (e.g., Wind/Vegetation).
     * `Exclude` (Light Red `#F4B8B8` with red header): Used to reject invalid noise events (e.g., Dog bark, Horn, Operator cough).
7. **Bottom Hardware Control Zone:**
   * Environmental green background `#6E9C23`.
   * Three oversized circular buttons:
     * **Stop `( ■ )`:** White circle with square icon for ending the survey.
     * **Attachment `( 📎 )`:** White circle with paperclip glyph, triggers the radial annotation dome.
     * **Pause/Play `( ⏸ )`:** White circle with dual vertical bars to halt acoustic integration.

---

### Screen 3: Dual Split Profile & 1/3-Octave CPB Spectrum View (`Profile` Tab – Page 3)

This is the high-density diagnostic view shown in `enviro_ios_screen2.png`. It gives the surveyor instantaneous correlation between temporal fluctuations and spectral peaks.

```
┌────────────────────────────────────────────────────────────────────────┐
│ ⦿ 02                                                   🍾   🔋       [E] │
├───────────────────┬────────────────────────────────┬───────────────────┤
│       Total       │            Profile             │    Annotations    │
├───────────────────┴────────────────────────────────┴───────────────────┤
│ ◲ 12:05:25                                                 ⏱ 00:01:37  │
│                                                                        │
│ 100 ┼                                                  ┌────────────── │
│  80 ┼                                            ┌─────┘               │
│  60 ┼                       ┌─────┐              │                     │
│  40 ┼             ┌───┐     │     │        ┌─────┘                     │
│  20 ┼───────┌─┐   │   │ ┌───┘     └───┌─┐┌─┘                           │
│     └───┬───┘ └───┘   └─┘             └─┘┘                             │
│     12:06:20       12:06:30       12:06:40       12:06:50     12:07:00 │
│                                                                        │
│ LAeq                             1 kHz                         90.4 dB │
│                                                                        │
│ 120 ┼                                                                  │
│ 100 ┼                                                                  │
│  80 ┼                                      █                      █ █  │
│  60 ┼                                    █ █                      █ █  │
│  40 ┼                                  █ █ █ █                    █ █  │
│  20 ┼                           █ █    █ █ █ █ █ █ █              █ █  │
│   0 ┼                 █ █ █ █ █ █ █    █ █ █ █ █ █ █ █ █          █ █  │
│ -20 ┼───────█ █ █ █ █ █ █ █ █ █ █ █    █ █ █ █ █ █ █ █ █ █ █ █───█ █── │
│      12.5      63       250       1k       4k       20k           A B  │
│                                                                        │
│                                  ○ ○ ●                                 │
├───────────────┬────────────────┬───────────────┬───────────────────────┤
│   Marker 1    │    Marker 2    │   Marker 3    │        Exclude        │
├───────────────┴────────────────┴───────────────┴───────────────────────┤
│        ( ■ )                         ( 📎 )                    ( ⏸ )   │
└────────────────────────────────────────────────────────────────────────┘
```

#### Detailed Breakdown of Screen 3 Components:
1. **Synchronized Dual Plots:**
   * **Top Half:** Stepped time-history profile showing sound level jump from ~20 dB up to 90.4 dB.
   * **Bottom Half:** Real-time 36-band 1/3-octave CPB spectrum histogram (Class 1 compliant).
2. **Three-Part Readout Ribbon:**
   * **Left:** Active broadband parameter (`LAeq`).
   * **Center:** Selected frequency bin cursor (`1 kHz` in bold).
   * **Right:** Level of the selected band (`90.4 dB`).
3. **Spectrum Cursor Interactivity:**
   * The histogram bars are slate-gray (`#4A5568`).
   * Tapping or dragging across the spectrum highlights the active band in **vivid orange (`#F59E0B`)**.
   * The readout immediately displays the exact level of that frequency bin.
   * On the far right, two dedicated broadband total bars (`A` for A-weighted total, `B` or Total for linear $Z$-total) allow instant ratio comparison between tonal content and overall broadband noise.

---

### Screen 4: Radial Multimedia Annotation Dome (`Annotations` Modal)

Triggered by tapping the center paperclip button `( 📎 )`, shown in `enviro_ios_screen3.png`.

```
┌────────────────────────────────────────────────────────────────────────┐
│                                                                        │
│                                                                        │
│                       [ Active Logging Profile ]                       │
│                                                                        │
│                                                                        │
│                  ╭──────────────────────────────────╮                  │
│             ╭────╯                                  ╰────╮             │
│        ╭────╯                                            ╰────╮        │
│       │                      GREEN HILL                       │        │
│       │                                                       │        │
│    ╭─────╮         ╭─────╮              ╭─────╮         ╭─────╮│       │
│    │  📷  │         │  📹  │              │  ✏️  │         │  🎙️  ││       │
│    │Camera│        │Video│              │Notes│         │Voice││       │
│    ╰─────╯         ╰─────╯              ╰─────╯         ╰─────╯│       │
│       │                                                       │        │
│       │                                                       │        │
│       │    ( ■ )                     ( 📎 )           ( ⏸ )   │        │
│       ╰───────────────────────────────────────────────────────╯        │
└────────────────────────────────────────────────────────────────────────┘
```

#### Annotation Types & Mechanics:
1. **`[ 📷 Photo ]`:** Opens the device camera to photograph the noise source (e.g., construction generator, rooftop HVAC unit, exhaust fan) or the microphone setup on its tripod. The photo is automatically tagged with the current measurement timestamp, GPS coordinates, and SLM serial number.
2. **`[ 📹 Video ]`:** Records a short video clip with synchronized sound to prove operational state (e.g., heavy truck passing, pile driver operating).
3. **`[ ✏️ Text Note / Memo ]`:** Standardized field notes, weather notes, site status, or tenant complaint observations.
4. **`[ 🎙️ Voice Memo ]`:** Quick spoken observation recorded via the phone's microphone, saving surveyor time during high-activity field operations.

---

## 3. Deep Dive: Core Environmental Acoustic Capabilities

### A. Event Markers & Non-Destructive Exclusion

Environmental noise regulations (e.g., UK BS 4142, US ANSI S12.9, European END Directive) mandate assessing the specific sound from an industrial or commercial installation while excluding extraneous non-target noise.

```
Time ──►  [00:00]                [00:45]            [01:10]              [02:00]
Signal:  ─── Baseline Residual ───┬── Extraneous ────┬── Specific Source ───
                                  │   (Dog Bark)     │   (Chiller ON)
Action:                           ▼                  ▼
Marker:                         [ EXCLUDE ]        [ MARKER 1 ]
Math:                          (Subtracted)       (Included in Lr)
```

1. **Pre-Delay (Back-Erase Buffer):**
   * Configurable between 1 and 30 seconds (typically set to 5 or 10 s).
   * When an operator hears a siren, plane, or bark, they press `Exclude`.
   * The marker start time is calculated as:
     $$T_{\text{start}} = T_{\text{press}} - T_{\text{pre-delay}}$$
   * This guarantees that the entire attack phase of the intrusive sound is captured without requiring lightning-fast operator reflexes.
2. **Fast Resolution Markers:**
   * Markers are recorded at 100 ms (fast) resolution, ensuring sharp cutoffs without clipping non-offending data.
3. **Post-Processing Re-calculation:**
   * In the desktop companion (BZ-7401), markers are entirely non-destructive. They can be lengthened, shortened, renamed, or toggled on/off to see the instantaneous impact on $L_{\text{Aeq}}$ and rating level $L_r$.

---

### B. Objective Tonal Noise Assessment (ISO 1996-2 & DIN 45681)

Prominent discrete tones (whines, hums, squeals) cause substantially greater annoyance to human residents than broadband noise of the same decibel level. Regulatory codes impose a **tonal penalty** ($K_t$) between 0 and 6 dB on the measured $L_{\text{Aeq}}$.

```
Level (dB)
  ▲
  │              TONE PEAK (Lt)
  │                   ▲
  │                  ╱ ╲                  ΔLta = Lt - Lpn
  │                 ╱   ╲                 Tone-to-Noise Ratio
  │     ───────────╱─────╲───────────
  │    ~ ~ ~ ~ ~ ╱ ~ ~ ~ ~ ╲ ~ ~ ~ ~ ~   Masking Noise Level (Lpn)
  │   ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
  └───────────────────────────────────────► Frequency (Hz)
```

Enviro Noise Partner implements two tonal evaluation methods:
1. **1/3-Octave Band Method (Simplified ISO 1996-2 Annex D):**
   * A band is identified as tonal if its level exceeds the arithmetic average of its two adjacent neighboring bands by:
     * **15 dB** in low-frequency bands (25 Hz to 125 Hz).
     * **8 dB** in mid-frequency bands (160 Hz to 400 Hz).
     * **5 dB** in high-frequency bands (500 Hz to 10 kHz).
2. **Reference FFT Tone Assessment (ISO 1996-2:2007 Annex C / DIN 45681):**
   * Uses fine-resolution FFT spectra (up to 6400 lines) transferred from the instrument.
   * Automatically detects tonal peaks, determines the critical masking band ($CB$), calculates the tonal audibility ($\Delta L_{ta}$), and derives the exact penalty:
     $$K_t = \begin{cases} 0 \text{ dB}, & \Delta L_{ta} < \Delta L_{ts} \\ \text{linear ramp}, & \Delta L_{ts} \le \Delta L_{ta} \le \Delta L_{ts} + 6 \\ 6 \text{ dB}, & \Delta L_{ta} > \Delta L_{ts} + 6 \end{cases}$$

---

### C. Live Audio Streaming & Audio Recording

1. **Remote Audio Auditioning:**
   * Real-time audio is digitized at the SLM's Class 1 preamplifier and streamed over Wi-Fi to the iOS device.
   * This allows the surveyor to sit inside a heated vehicle or control room up to 30 meters away and listen to the acoustic field with headphones to confirm what source is triggering level spikes.
2. **Event Audio WAV Recording:**
   * Audio can be recorded continuously or triggered manually via the app.
   * Recorded audio is synchronized sample-accurately with the time-history profile.
   * When reviewing data, the operator can **scrub along the time-history profile** to listen to the exact audio recorded at that cursor point.

---

### D. Multi-Instrument Synchronous Surveying

Enviro Noise Partner supports connecting to multiple instruments simultaneously (both B&K 2245 and HBK 2255):
* **Boundary vs. Reference Monitoring:** Place SLM 1 at the site perimeter (receiver) and SLM 2 directly adjacent to the industrial chiller (source).
* **Instantaneous Multi-Meter Bar:** Displays live SPL bars for all connected units simultaneously.
* **Synchronized Run/Stop:** One tap on the mobile app starts, pauses, and stops all instruments in unison, guaranteeing synchronized logging epochs.

---

### E. Weather & Environmental Compliance Integration

* Measurement validity in environmental surveys requires documenting that wind speed did not exceed regulatory limits (typically 5 m/s or 10 mph for wind-induced microphone turbulence).
* The app logs wind speed, wind direction, ambient temperature, relative humidity, and rainfall from attached weather sensors or manual inputs.
* Automatic warning markers flag periods where wind exceeds threshold limits.

---

## 4. Comprehensive Web-XI REST API & Telemetry Mapping

The target physical instrument (`192.168.137.214`) runs the Brüel & Kjær Web-XI server. The table below maps Enviro Noise Partner features to exact Web-XI REST endpoints and JSON contracts:

| Feature in Enviro Noise Partner | Web-XI REST Endpoint | HTTP Method & Payload | Description |
|---|---|---|---|
| **Instrument Discovery** | `mDNS / Bonjour` or `/WebXi/` | `GET /WebXi/` | Returns device model, serial number, firmware, and installed licenses (`BZ-7301`). |
| **Start / Pause Measurement** | `/WebXi/Applications/SLM/Action` | `POST {"Action": "StartPause"}` | Toggles measurement state between Running and Paused. |
| **Stop Measurement** | `/WebXi/Applications/SLM/Action` | `POST {"Action": "Stop"}` | Stops active measurement and finalizes project container. |
| **Time-History Stepped Profile** | `/WebXi/Applications/SLM/Outputs/Profile` | `GET` (streamed or polled) | Returns discrete 1-second $L_{\text{Aeq}}$, $L_{\text{AFmax}}$, $L_{\text{AFmin}}$, and $L_{N}$ samples with start timestamps. |
| **1/3-Octave CPB Spectrum** | `/WebXi/Applications/SLM/Outputs/CPBLZF250ms` | `GET` | Returns 36-band instantaneous spectrum (6.3 Hz to 20 kHz) in centibels. |
| **Integrated Spectrum** | `/WebXi/Applications/SLM/Outputs/CPBLZeq` | `GET` | Returns integrated 36-band spectrum over the measurement duration. |
| **Add Marker Epoch** | `/WebXi/Applications/SLM/Markers` | `POST {"Type": "Exclude", "Start": "2026-09-22T00:04:00.000Z", "Stop": "2026-09-22T00:04:15.000Z"}` | Creates a marker span in the instrument's measurement file. |
| **Attach Photo / Note** | `/WebXi/Applications/SLM/Annotations` | `POST multipart/form-data` | Uploads JPEG photo, WAV audio memo, or text string into the active measurement container. |
| **Audio Stream Output** | `/WebXi/Applications/SLM/Outputs/AudioStream` | `RTSP / WebSocket / HTTP GET` | Streams real-time audio from the microphone ADC. |
| **Trigger WAV Audio Recording** | `/WebXi/Applications/SLM/Setup` | `PUT {"AudioRecording": "Enabled", "Quality": "High"}` | Configures instrument to record 16-bit / 24-bit WAV file during measurement. |

---

## 5. Architectural Comparison: Noise Partner vs. Enviro Noise Partner

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           ARCHITECTURAL LAYOUT MATRIX                       │
├────────────────────────────┬───────────────────────┬────────────────────────┤
│ ARCHITECTURAL LAYER        │ NOISE PARTNER (NP)    │ ENVIRO NOISE (ENP)     │
├────────────────────────────┼───────────────────────┼────────────────────────┤
│ Target Audience            │ Field Technicians,    │ Environmental Acoustic │
│                            │ Building Acousticians │ Consultants, Officers  │
├────────────────────────────┼───────────────────────┼────────────────────────┤
│ Primary Display            │ Virtual SLM Screen    │ Continuous Stepped     │
│                            │ with D-Pad controller │ Time-History Profile   │
├────────────────────────────┼───────────────────────┼────────────────────────┤
│ Spectral Representation    │ Mirrored SLM screen   │ Interactive Dual-Split │
│                            │ switchable via D-Pad  │ Profile + 1/3 Octave   │
├────────────────────────────┼───────────────────────┼────────────────────────┤
│ Marker System              │ None (single run)     │ 4-Channel Ribbon with  │
│                            │                       │ Pre-Delay Back-Erase   │
├────────────────────────────┼───────────────────────┼────────────────────────┤
│ Data Post-Processing       │ Raw project view      │ Marker exclusion math, │
│                            │                       │ Tonality K_t penalty   │
├────────────────────────────┼───────────────────────┼────────────────────────┤
│ Audio Capabilities         │ Voice memos           │ Live Audio Streaming + │
│                            │                       │ Synchronized WAV scrub │
├────────────────────────────┼───────────────────────┼────────────────────────┤
│ Multi-Instrument           │ Single device         │ Multi-meter synchronous│
│                            │ connection            │ parallel surveying     │
└────────────────────────────┴───────────────────────┴────────────────────────┘
```

---

## 6. Concrete Adoption Roadmap & High-Value Ideas for HBKG Studio

The current HBKG Studio Windows application has a clean dashboard, 36-band frequency analysis with live cursor, and physical Web-XI connectivity to `192.168.137.214`.

By adopting the architectural concepts of **Enviro Noise Partner**, HBKG Studio can expand into a Class 1 environmental noise workstation **without losing or altering any existing working feature**:

### 1. Dual Split: Profile (Time-History) + 1/3-Octave Spectrum
* **What to adopt:** A dedicated sub-view in the Frequency / Analysis tab that splits the view into a **Top Time-History Plot** ($L_{\text{Aeq}}$ stepped staircase line over elapsed seconds) and a **Bottom 1/3-Octave Spectrum**.
* **Interactivity:** Clicking any frequency band (e.g., `1 kHz`) highlights it in orange and plots that specific band's time evolution in the top plot.

### 2. 4-Channel Event Marker Ribbon (`Marker 1`, `Marker 2`, `Marker 3`, `Exclude`)
* **What to adopt:** A persistent marker bar along the bottom of the measurement plot.
* **Pre-Delay (Back-Erase):** Allow the user to configure a 5-second or 10-second pre-delay. Tapping `Exclude` retroactively marks the preceding 5 seconds as excluded from calculations.
* **Visual Presentation:** Render excluded zones as shaded peach/red vertical regions with an orange-red marker bar across the top.

### 3. Objective Tonality Detection (ISO 1996-2 / 1/3-Octave Rule)
* **What to adopt:** An automated tonality banner above the 1/3-octave spectrum. If any band exceeds its neighbors by 15 dB (low), 8 dB (mid), or 5 dB (high), automatically display a badge:  
  `[ ⚠️ Tone Detected: 1 kHz (+9.2 dB) — Penalty Kt = +3.0 dB ]`.

### 4. Radial Multimedia Annotation Hub
* **What to adopt:** A clean attachment modal or drawer allowing the user to attach photos, voice recordings, and inspection checklists to the saved HBKG measurement session.

### 5. Multi-Instrument Discovery Grid
* **What to adopt:** In the Connection / Dashboard panel, display discovered instruments as rich cards showing model, serial, battery runtime hours (`🔋 7 h`), and connection latency.

---

*End of Document `Influence_2_enviro_noise-partner_iOS.md`.*
