# HBKG Android Mobile — System Requirements & Architecture Blueprint

## 1. Executive Summary & Vision

This document establishes the architectural framework, system requirements, and platform strategies for expanding **HBKG Sound Level Meter Studio** to mobile Android devices.

The goal is to deliver a dedicated, handheld sound measurement studio tailored for field acousticians, environmental inspectors, and test engineers carrying Android phones and tablets, maintaining **100% feature parity** with the PC workstation version while adhering to mobile-first ergonomics.

---

## 2. Platform Targets & Hardware Baseline

### 2.1 OS & SDK Targets
- **Minimum SDK**: `minSdkVersion 29` (Android 10.0, Q).
  - Guarantees modern TLS 1.3, Wi-Fi Direct APIs, background location access controls, and dark theme system support.
- **Target SDK**: `targetSdkVersion 34` / `35` (Android 14 / 15).
  - Ensures compliance with Google Play standards and modern Android runtime permission models.
- **Architectures**: `arm64-v8a` (primary 64-bit modern mobile), `armeabi-v7a` (32-bit legacy fallback), `x86_64` (emulators & Chromebooks).

### 2.2 Screen Resolutions & Universal Orientation Handling
- **Orientation Strategy (Option A - Free Dynamic Auto-Rotation)**:
  - **Portrait (Handheld / Walking Survey)**: Optimized for single-handed operation with bottom-pinned Thumb Zone triggers, start/pause buttons, and quick ISO marker stamps.
  - **Landscape (Tripod Mounted / Laboratory Bench)**: Rotates automatically to provide a side-by-side inspection view: compact broadband gauge on the left and an ultra-wide 36-band 1/3-octave spectrum on the right with full touch-scrubbing.
- **Common Mobile Aspect Ratios**:
  - `20:9` (e.g. $1080 \times 2400$, $1440 \times 3200$) — Modern tall Android flagships/mid-rangers.
  - `19.5:9` (e.g. $1080 \times 2340$) — Standard mainstream form factor.
  - `19:9` / `18.5:9` / `18:9` ($1080 \times 2160$) — Universal standard.
  - `16:9` ($1080 \times 1920$, $720 \times 1280$) — Legacy and ruggedized field tablets.
- **Adaptive Breakpoints** (per Material Design 3 guidelines):
  - **Compact (`< 600 dp` width)**: Android smartphones in portrait orientation. Uses Bottom Navigation Bar, single-column vertical flows, and draggable modal sheets.
  - **Medium (`600 dp - 840 dp` width)**: Foldables unfolded, small 7"-8" tablets, and phones in landscape orientation. Uses dual-pane master-detail or adaptive sidebar.
  - **Expanded (`> 840 dp` width)**: 10"+ Android tablets and desktop DEX environments. Uses full desktop-style Navigation Rail with side-by-side adjustable panes.

---

## 3. Architecture: Codebase Sharing Strategy

To prevent divergence, code duplication, and synchronization lag, HBKG follows a **Unified Codebase, Adaptive Presentation** architecture:

```mermaid
flowchart TD
    subgraph SharedCore ["Shared Core Domain & Data Layer (100% Shared)"]
        Models["Models: AcousticData, AppMetadata, MarkerModel, SlmState"]
        Network["Network: WebXiClient (REST & WebSocket Protocol)"]
        Services["Services: MarkerEngine, StorageService, FileNamingService"]
        AcousticMath["AcousticMath: IEC 61672 Weights & Leq Energetic Sums"]
        Parsers["Parsers: BkcParser (Binary SLM Spectrum Decoder)"]
        Simulation["Simulation: DemoEngine (Acoustic Generator)"]
    end

    subgraph PlatformAdapter ["Platform Adaptive Shell"]
        AdaptiveShell["AdaptiveNavigationShell (LayoutBuilder + MediaQuery)"]
    end

    subgraph DesktopUI ["Desktop Presentation (PC / macOS / Linux / DEX)"]
        NavRail["Side Navigation Rail"]
        DesktopPanes["Side-by-Side Wide Panes"]
        DesktopDialogs["Multi-Column Setup Modals"]
    end

    subgraph MobileUI ["Mobile Presentation (Android 10+)"]
        BottomNav["Bottom Navigation Bar (4 Primary Tabs)"]
        DraggableSheets["Manually Adjustable Vertical Splits & Bottom Sheets"]
        CollapsibleCards["Collapsible Parameter Tiles (Progressive Disclosure)"]
        OrientationAdapter["Portrait (Overview) & Landscape (Full Spectrum Scrubber)"]
    end

    SharedCore --> AdaptiveShell
    AdaptiveShell -->|Width >= 600dp| DesktopUI
    AdaptiveShell -->|Width < 600dp| MobileUI
```

### Key Architectural Tenet:
- **Zero Duplication of Business Logic**: All sound level computations, Leq integrations, 1/3-octave multi-weighting derivations, Web-XI HTTP/WebSocket parsing, and ISO 1996 marker engine logic remain identical and centralized in `lib/core/`.
- **Presentation Decoupling**: Screens adapt their layout based on parent constraints (`LayoutBuilder`), utilizing tailored mobile sub-widgets without breaking desktop features.

### 3.2 Remote Display Stream & Hardware Keypad Protocol (per `/display/`)
To achieve authentic digital-twin control matching the physical instrument and official companion apps:
- **Mirrored Display Pipeline**:
  - Polling Endpoint: `http://<IP>/display/tmp/screenDump.png?rand=<nonce>` at **125 ms (8 FPS)**, exactly matching the instrument's internal refresh loop.
  - Verification Hook: `GET /WebXi/Applications/SLM/Setup/NetworkWebserverDisplay` to verify display output is active on the meter before rendering.
- **Remote D-Pad & Control Protocol**:
  - Directional & Menu actions: `PUT /WebXi/Applications/SLM?Action=key<Name>` (`keyUp`, `keyDown`, `keyleft`, `keyRight`, `keyMenu`).
  - Transport actions: `PUT /WebXi/Applications/SLM?Action=StartPause` and `PUT /WebXi/Applications/SLM?Action=Stop`.
  - Accelerated repeat: Appends `&Argument=1000` when a key is continuously held down $>500\text{ ms}$.
  - Tactile feedback: Invokes `HapticFeedback.lightImpact()` on every actuation.

---

## 4. Android System-Specific Services & Permissions

### 4.1 Storage Architecture (Scoped Storage)
- Starting with Android 10 (API 29), Android enforces Scoped Storage:
  - **App-Specific Directory**: `Context.getExternalFilesDir(null)` (e.g. `/Android/data/com.gadash.hbkg/files/`) is used for local database logs, cached display frames, and temporary recordings without requiring broad storage permissions.
  - **Export to User Storage**: When saving CSV, XLSX, JSON reports, screenshots, or MP4 recordings, use the Android **Storage Access Framework (SAF)** / `path_provider` downloads folder, or trigger the native **Android Share Intent** (`share_plus`) so users can directly send records via WhatsApp, Email, Google Drive, or Slack.

### 4.2 Foreground Service & Power Management
In field noise measurement, surveys often run continuously for minutes or hours:
- **Android Background Kill Prevention**: Android aggressively throttles or terminates background apps when the screen is turned off.
- **Foreground Service with Persistent Notification**:
  - Implement a lightweight Android Foreground Service (`flutter_foreground_task` or native service) that activates when a measurement or local logging session begins.
  - Displays a persistent notification: *"HBKG Studio: Logging sound levels (LAeq: 64.2 dB)..."* with quick Pause/Stop action buttons.
  - Allows unattended monitoring with the phone in a pocket or screen locked.
- **WakeLock Management**:
  - Provide a toggle in settings: *"Keep Screen On during Measurement"*. Uses `wakelock_plus` to keep the display active when propped on a tripod.

### 4.3 Permissions Matrix

| Permission | Android API | Purpose in HBKG Studio |
| :--- | :---: | :--- |
| `INTERNET` | All | Direct TCP/IP communication with SLM Web-XI server over Wi-Fi / LAN. |
| `ACCESS_NETWORK_STATE` | All | Detects network connection status, active Wi-Fi adapters, and subnet transitions. |
| `ACCESS_FINE_LOCATION` | 29+ | Required on Android 10–12 to read active Wi-Fi SSID and capture field GPS coordinates for metadata slots. |
| `NEARBY_WIFI_DEVICES` | 33+ (Android 13+) | Allows local Wi-Fi discovery of sound level meters without requiring continuous GPS location tracking. |
| `POST_NOTIFICATIONS` | 33+ (Android 13+) | Displays active measurement notifications from the Foreground Service. |
| `FOREGROUND_SERVICE_DATA_SYNC` | 34+ (Android 14+) | Declares foreground service type for continuous telemetry data synchronization. |
| `WAKE_LOCK` | All | Prevents device CPU sleep during long acoustic measurement runs. |

---

## 5. Android Version Compatibility & Graceful Feature Degradation (Android 10 - 15)

The app targets Android 10.0 (API Level 29) as its strict minimum baseline. Whenever a specific capability requires a newer Android API level, that feature is **gracefully grayed out** on older Android versions with a clear user-facing toast / snackbar notification:

```mermaid
flowchart TD
    UserAction["User Taps / Toggles Feature"] --> CheckAPI{"Check Android API Level\n(Build.VERSION.SDK_INT)"}
    CheckAPI -->|Meets Required API| ExecFeature["Execute Feature Normally"]
    CheckAPI -->|Below Required API| GrayedOut["Grayed Out / Disabled"]
    GrayedOut --> ShowToast["Show Notification / Toast:\n'Feature requires Android X or newer'"]
```

### Feature Degradation Matrix:

| Feature | Min API Required | Fallback on Older Android (API 29–30 / 31–32) | User Notification Message |
| :--- | :---: | :--- | :--- |
| **Material You Dynamic Theming** | API 31 (Android 12) | Gray out dynamic palette toggle; enforce standard HBKG high-contrast dark/light palette. | *"Dynamic Color theming requires Android 12 or newer."* |
| **Nearby Wi-Fi Discovery (No GPS)** | API 33 (Android 13) | Fall back to standard Wi-Fi scanning with `ACCESS_FINE_LOCATION` permission. | *"Meter discovery on Android 10–12 uses Location permission (Android 13+ supports Nearby Wi-Fi without GPS)."* |
| **Per-App Language Selection** | API 33 (Android 13) | Handled internally within the app's settings screen via custom locale switcher. | *"System per-app language settings require Android 13+. Using in-app switcher."* |
| **Granular Photo/Media Access** | API 34 (Android 14) | Use standard Android Storage Access Framework (SAF) system document picker. | *"Granular photo permissions require Android 14+. Using standard storage picker."* |
| **Foreground Service Data Sync Type** | API 34 (Android 14) | Manifest declarations include `dataSync` service type; handled transparently on older versions. | Transparent (no user action required). |

---

## 6. Network Connectivity Scenarios on Mobile (Prioritized)

Field engineers connect to sound level meters in several distinct network topologies. In order of real-world field priority:

```mermaid
graph TD
    subgraph Topology1 ["1. Primary: Phone's Mobile Wi-Fi Hotspot"]
        PhoneHotspot["Android Phone (Hotspot Gateway: 192.168.43.1)\nMaintains 4G/5G Internet + GPS"]
        SLM_Client["HBK 2255 / B&K 2245 (Wi-Fi Client)\nAssigned IP: 192.168.43.x"]
        PhoneHotspot <-->|Local Wi-Fi Subnet| SLM_Client
    end

    subgraph Topology2 ["2. Secondary: SLM Built-in Access Point"]
        SLM_AP["HBK 2255 / B&K 2245 (AP Mode)\nBroadcasting SSID: HBK2255-xxxxxx\nIP: 192.168.1.1"]
        Phone_Client["Android Phone (Wi-Fi Client)\nRequires NetworkCallback to prevent drop"]
        SLM_AP <-->|Direct Wi-Fi Link| Phone_Client
    end

    subgraph Topology3 ["3. Tertiary: Wired USB-C to Ethernet (OTG)"]
        Phone_OTG["Android Phone with USB-C OTG"]
        Ethernet_Adapter["USB-C to Gigabit Ethernet Adapter"]
        SLM_Wired["SLM RJ45 / Lemo Interface (IP: 192.168.137.214)"]
        Phone_OTG --- Ethernet_Adapter --- SLM_Wired
    end
```

### 1. Primary: Android Phone's Mobile Wi-Fi Hotspot
- **Workflow**:
  1. The field engineer enables **Personal Hotspot / Mobile Hotspot** on their Android phone.
  2. The sound level meter (configured via its Wi-Fi setup menu or template) joins the phone's SSID.
  3. The Android phone acts as the DHCP server (typically subnet `192.168.43.0/24`).
  4. The meter receives an IP lease (e.g. `192.168.43.145`).
  5. The mobile app scans the local `/24` subnet or resolves `BK2255-100868.local` via mDNS.
- **Key Advantage**: The phone retains its 4G/5G cellular internet connection for cloud sync, live GPS tagging, and report sharing while simultaneously communicating with the meter with zero RF conflict.

### 2. Secondary: SLM Built-in Wi-Fi Access Point (AP Mode)
- **Workflow**:
  1. The meter broadcasts its own localized Wi-Fi network (e.g., `HBK2255-100868`).
  2. The Android phone connects directly to the meter's SSID.
  3. Default meter IP is typically `192.168.1.1` or `192.168.137.1`.
- **Android System Handling**: Android automatically detects "No Internet Access" on this Wi-Fi network and may try to drop it or route traffic through cellular data. The app implements `ConnectivityManager.requestNetwork` with `NetworkCapabilities.TRANSPORT_WIFI` to explicitly bind the Web-XI HTTP and WebSocket sockets to the meter's Wi-Fi interface.

### 3. Tertiary: Wired USB-C to Ethernet Adapter (OTG)
- **Workflow**:
  1. High-RF interference industrial areas (e.g. substation transformers, radar facilities).
  2. A standard USB-C to RJ-45 Ethernet dongle connects the Android phone directly to the meter's Ethernet dock.
  3. Android 10+ automatically recognizes standard USB Ethernet adapters (`eth0`), communicating with the meter on `192.168.137.214`.

---

## 7. Video & Screen Recording Architecture (Lightweight Alternative Approach)

On desktop workstations, HBKG utilizes FFmpeg binaries (`ffmpeg.exe`, `ffprobe.exe`) for video encoding. However, bundling desktop FFmpeg shared libraries (`.so` files for `arm64-v8a`, `armeabi-v7a`, `x86_64`) into an Android APK adds **25–40 MB of bloat** per architecture, creating large download footprints and heavy CPU/thermal load.

Per architectural decision **1 (Alternative Approach)**, HBKG Mobile utilizes **Android Native Hardware MediaRecorder & MediaCodec**:

```mermaid
flowchart LR
    ScreenCapture["Flutter RepaintBoundary /\nAndroid MediaProjection API"] --> HardwareCodec["Android Hardware MediaCodec\n(Qualcomm / MediaTek / Exynos HW x264/AVC)"]
    AudioSource["Native AudioRecord API /\nDevice Microphone or Line-In"] --> AudioCodec["Native Audio Encoders\n(AAC-LC / Opus / PCM Lossless)"]
    HardwareCodec --> MP4Muxer["Android MediaMuxer\n(Zero external binary dependency)"]
    AudioCodec --> MP4Muxer
    MP4Muxer --> SAFExport["Scoped Storage / Downloads\nInstant MP4 Video File"]
```

### Core Benefits of Native Mobile Approach:
1. **Zero APK Bloat**: Keeps the base APK size compact (~15–20 MB) instead of 60–80 MB.
2. **Hardware Acceleration**: Encoding executes directly on the device's hardware DSP/GPU (Snapdragon Adreno / Mali), drawing less than 5% CPU and preventing meter communication drops.
3. **Audio Selection Parity**:
   - **1st Option (Default)**: *No Audio / Mute* (audio track completely omitted from MP4 container).
   - **2nd Option**: *AAC (Lossy)* — Native hardware AAC-LC encoder at 64–320 kbps.
   - **3rd Option**: *Opus (Lossy)* — Low-latency, high-fidelity acoustic speech/ambient capture.
   - **4th Option**: *FLAC / Linear PCM (Lossless)* — High-fidelity acoustic analysis track.
4. **Instant PNG Screenshots**: Captured with zero latency via Flutter's `RenderRepaintBoundary.toImage()` at 2x/3x display pixel density, saving directly to the Android gallery or Scoped Storage.

