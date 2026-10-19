# System Architecture & Core Engineering Patterns

## 1. Architectural Philosophy: Local-First Clean Architecture

HBKG Studio is constructed following a decoupled, layered Clean Architecture tailored for mission-critical industrial test & measurement applications. The system guarantees high-throughput real-time telemetry processing (up to 10 Hz) alongside 60fps UI rendering on desktop and mobile platforms.

```mermaid
flowchart TD
    subgraph UI_Layer ["Presentation & UI Layer (Flutter / Widgets)"]
        Nav["MainNavigationShell (Persistent Sidebar / Responsive Breakpoints)"]
        Screens["10 Feature Screens (Dashboard, SLM, Frequency, Table, Charts, etc.)"]
        Dialogs["Modal Dialogs (Metadata, About, Color Customizer, File Loaders)"]
    end

    subgraph State_Layer ["State Management Layer (Provider & Reactive ChangeNotifiers)"]
        AppState["AppState (Central Coordinator, Hardware Link, Configuration)"]
        SessionMgr["SessionManager (In-Memory Ring Buffer, Disk Logging, Session DB)"]
        ThemeProv["AppThemeProvider (System / Dark / Light Reactive Theme Mode)"]
    end

    subgraph Core_Layer ["Core Domain, Services & Metrology Engine"]
        AcousticModel["AcousticData & SavedOctaveMeasurement (Immutable Value Objects)"]
        WebXi["WebXiClient (HTTP REST & Streaming Protocol Engine)"]
        BkcParse["BkcParser (Pure Container Magic 0x72E176FB Unpacker)"]
        VideoEnc["VideoEncodingService (Lossless Frame Queue & FFmpeg x264 Muxer)"]
        Storage["StorageService (Cross-Platform Scoped & Desktop Path Resolution)"]
        Safety["SafetyInterlock (Command Authorization & Three-Tier Risk Engine)"]
        SimEngine["DemoEngine (Isolated Multi-Profile Noise Synthesis Engine)"]
    end

    subgraph Hardware_Layer ["Physical Layer (Network & OS)"]
        SLM["Brüel & Kjær Type 2255 / 2245 (Port 80 Web-XI Engine)"]
        LocalFS["Local Host File System & SQLite Storage Engine"]
    end

    Screens --> AppState
    Screens --> SessionMgr
    AppState --> WebXi
    AppState --> SimEngine
    AppState --> Storage
    AppState --> Safety
    SessionMgr --> LocalFS
    WebXi --> SLM
    BkcParse --> AcousticModel
    VideoEnc --> LocalFS
```

---

## 2. Directory Structure & Separation of Concerns

```
lib/
├── core/                         <-- Pure business logic, metrology, network & storage
│   ├── constants/
│   │   └── app_constants.dart    <-- App branding, nominal frequencies, network defaults
│   ├── models/
│   │   ├── acoustic_data.dart    <-- Live telemetry sample (LAF, LAS, LAeq, LCeq, LZeq, Spectrum)
│   │   ├── saved_octave_measurement.dart <-- Frozen measurement (BKC, JSON, CSV records)
│   │   ├── slm_file_item.dart    <-- File descriptor for on-device internal storage
│   │   ├── slm_state.dart        <-- Measurement states (Idle, Measuring, Paused, Done)
│   │   └── app_metadata.dart     <-- Project headers, client, operator, GPS coordinates
│   ├── network/
│   │   └── webxi_client.dart     <-- HTTP Client, Web-XI REST caller, WebSocket streaming
│   ├── parsers/
│   │   └── bkc_parser.dart       <-- Pure Dart 16-bit centibel binary table unpacker
│   ├── safety/
│   │   └── safety_interlock.dart <-- 3-tier command gating preventing accidental state corruption
│   ├── services/
│   │   └── video_encoding_service.dart <-- FFmpeg background process orchestration
│   ├── session/
│   │   └── session_manager.dart  <-- Rolling time-history ring buffer & disk session logging
│   ├── simulation/
│   │   └── demo_engine.dart      <-- Isolated synthetic acoustic data generator
│   ├── utils/
│   │   ├── file_naming.dart      <-- Standardized tokens: [PREFIX]_[PROJECT]_[TYPE]_[TIMESTAMP]
│   │   └── storage_service.dart  <-- Platform-agnostic directory & file selector
│   └── app_state.dart            <-- Central application coordinator & state facade
├── features/                     <-- Modular UI screens and encapsulated widgets
│   ├── dashboard/                <-- Broadband Sound Survey & live acoustic summary
│   ├── slm_screen/               <-- Hardware LCD display mirror & authentic keypad remote
│   ├── frequency/                <-- 1/3-octave spectral analysis, modes, and export report
│   ├── table/                    <-- High-density time-history tabular log
│   ├── charts/                   <-- Multi-series acoustic trend visualization
│   ├── files/                    <-- Remote file manager for SLM internal flash memory
│   ├── export/                   <-- Compliance report builder (PDF, XLSX, DOCX, CSV)
│   ├── settings/                 <-- Audio/video encoders, network and display configuration
│   ├── connection/               <-- Multi-subnet IP scanner and hardware handshake status
│   ├── demo/                     <-- Isolated simulation environment
│   ├── metadata/                 <-- Project setup slots 1–9 and GPS inspector modal
│   ├── about/                    <-- Heritage brand story and system diagnostics dialog
│   └── shell/                    <-- Navigation shell, responsive layout & title bar
├── theme/
│   ├── app_theme.dart            <-- Material 3 dark/light themes, color schemes
│   └── hbkg_style.dart           <-- Acoustic color constants, monospace tabular typography
├── app.dart                      <-- MultiProvider tree setup & MaterialApp initialization
└── main.dart                     <-- Desktop / Mobile bootstrap entrypoint
```

---

## 3. Reactive State Management Pattern

The application leverages **Provider** with a centralized `AppState` coordinator acting as the single source of truth for hardware telemetry, and `SessionManager` managing data logging.

### Centralized Hardware Facade (`AppState`)
- Implements `ChangeNotifier`.
- Encapsulates network polling loops, connection heartbeat monitoring, and automatic reconnection.
- Wires callbacks from `WebXiClient`:
  - `onAcousticDataReceived`: Emits validated `AcousticData`.
  - `onDisplayFrameReceived`: Emits raw PNG bytes from SLM framebuffer (`/display/tmp/screenDump.png`).
  - `onStateChanged`: Tracks state transitions (`Activated`, `Running`, `Paused`, `ResultMeasured`).
  - `onConnectionStatusChanged`: Handles connection drops and recovers automatically.

### Session Logging & Ring Buffer (`SessionManager`)
- Separates local telemetry logging from physical SLM internal measurements.
- Enforces an in-memory bounded ring buffer (e.g. 1,000 points) for 60fps UI performance while spooling the complete, unbounded time-history to disk (CSV / SQLite).
- Implements non-destructive marker tagging (`M1`, `M2`, `M3`, `Exclude`) on live and historical data buffers.

---

## 4. Safety Interlock Architecture

To prevent software commands from corrupting physical legal measurements or crashing the instrument during compliance surveys, all hardware operations pass through `SafetyInterlock`:

```
┌────────────────────────────────────────────────────────────────────────┐
│                        SAFETY INTERLOCK GATING                         │
├────────────────────────────────────────────────────────────────────────┤
│ Level 1: Read-Only Operations (No Interlock Required)                  │
│ • Poll live sound pressure levels (GET /WebXi/Applications/SLM/State)  │
│ • Fetch LCD frame dump (GET /display/tmp/screenDump.png)               │
│ • Query directory catalog (GET /WebXi/FileSystem/Internal Storage)     │
├────────────────────────────────────────────────────────────────────────┤
│ Level 2: Safe Write Operations (State-Gated / User-Initiated)         │
│ • Start / Pause measurement (POST /WebXi/Applications/SLM/Actions)     │
│ • Inject virtual key press (POST /WebXi/Applications/SLM/Key)          │
│ • Download measurement file to PC                                      │
├────────────────────────────────────────────────────────────────────────┤
│ Level 3: Consequential Operations (Two-Step Modal Confirmation)       │
│ • Delete measurement from SLM flash memory                             │
│ • Overwrite SLM hardware setup dictionary                              │
│ • Format SLM internal mass storage                                     │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 5. Cross-Platform Scalability (Desktop & Mobile)

The application adapts dynamically across form factors:
1. **Desktop (Windows 10/11 64-bit):**
   - Expanded dual-pane sidebars and persistent navigation.
   - High-density data tables and synchronized spectrum/time-history dual views.
   - Native OS integration: Direct Windows file associations, hardware keyboard shortcuts (Space to Start/Pause, Esc to Stop, Arrow keys for D-pad navigation).
2. **Mobile / Tablet (Android 11+ API 30+):**
   - Touch ergonomics: All interactive targets conform to a minimum $48 \times 48\text{ dp}$ touch bounding box.
   - Responsive `LayoutBuilder` breakpoints:
     - Wide screens ($>950\text{px}$): Sidebar navigation + side-by-side controls.
     - Narrow / portrait screens ($<750\text{px}$): Stacked controls beneath the SLM virtual display.
   - Android Scoped Storage compliance (saving files via MediaStore / Storage Access Framework and triggering `ACTION_SEND` share sheet).
