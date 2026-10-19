# HBKG Studio - System Architecture & Engineering Design

This document details the software architecture, design patterns, and engineering principles implemented in HBKG Sound Level Meter Studio.

---

## 1. High-Level Architectural Pattern

HBKG follows a reactive, layered architecture with strict separation of concerns:

```mermaid
flowchart TD
    subgraph UI ["User Interface Layer (Flutter / Material 3)"]
        Dashboard["Dashboard View"]
        SlmScreen["SLM Remote Screen (Mirrored Display)"]
        FreqScreen["1/3-Octave Frequency Analysis"]
        DataTable["Data Table & Trends"]
        ExportSettings["Export & Settings Screens"]
    end

    subgraph StateManagement ["State Coordination Layer"]
        AppState["AppState (Global ChangeNotifier)"]
        MarkerEngine["MarkerEngine (ISO 1996 Event Ribbons)"]
    end

    subgraph CoreServices ["Core Services & Domain Logic"]
        WebXi["WebXiClient (HTTP REST & WebSocket)"]
        VideoEnc["VideoEncodingService (FFmpeg Process Wrapper)"]
        FileNaming["FileNamingService (Sanitized Naming)"]
        Storage["StorageService (Working Directory Management)"]
        DemoEng["DemoEngine (Acoustic Simulator)"]
        AcousticMath["AcousticMath (IEC 61672 Weights & Energy Sums)"]
    end

    subgraph Hardware ["Hardware / Network Layer"]
        SLM["HBK 2255 / B&K 2245 (Web-XI OpenAPI)"]
        FileSystem["Local Workstation Filesystem"]
        FFmpegBin["External FFmpeg Binary"]
    end

    UI -->|Reads & Observes| AppState
    UI -->|User Interactions| AppState
    AppState --> CoreServices
    WebXi <-->|REST & WebSocket| SLM
    VideoEnc -->|Process Execution| FFmpegBin
    Storage -->|Read / Write| FileSystem
```

---

## 2. Core Subsystems

### 2.1 Hardware Network Client (`WebXiClient`)
- **Protocol**: Interfaces directly with the open Web-XI OpenAPI specification exposed by HBK 2255 and B&K 2245 sound level meters.
- **RESTful Endpoints**:
  - `GET /WebXI/v1/device`: Hardware metadata, serial number, firmware revision, battery status.
  - `GET /WebXI/v1/measurement`: Real-time measurement state (Logging, Paused, Stopped), elapsed time.
  - `POST /WebXI/v1/measurement/command`: Measurement control (`Start`, `Pause`, `Resume`, `Stop`).
  - `GET /WebXI/v1/display/screen`: High-FPS binary JPEG/PNG mirrored display stream (up to 4 Hz native refresh).
  - `POST /WebXI/v1/display/key`: Actuates physical key inputs with safety confirmation.
  - `GET /WebXI/v1/setup`: Reads instrument template configuration and metadata slots.
- **WebSocket Telemetry**:
  - Subscribes to real-time binary measurement streams for short-term Leq ($L_{\text{Aeq},t}$, $L_{\text{Ceq},t}$, $L_{\text{Zeq},t}$), instantaneous fast/slow levels ($L_{\text{AF}}$, $L_{\text{AS}}$, $L_{\text{CF}}$, $L_{\text{ZF}}$), and 1/3-octave frequency spectra.

---

### 2.2 Acoustic Multi-Weighting Engine (`AcousticData` & `OctBandSpectrumPainter`)
- **IEC 61672-1 Strict Compliance**:
  - Weightings Z, C, and A are read directly from the SLM profile whenever available.
  - No synthetic hacks or arbitrary mathematical offsets.
  - If a weighting is derived (e.g. from Z using IEC standard curves), it is flagged and visually identified on screen.
- **Overlapping Multi-Bar Rendering**:
  - Default visual overlay order: **Z behind $\rightarrow$ C middle $\rightarrow$ A on top**.
  - For percentile statistical levels: **$L_{10}$ behind $\rightarrow$ $L_{50}$ middle $\rightarrow$ $L_{90}$ on top**.
- **Reversal Detection**:
  - At high frequencies ($2\text{ kHz} - 4\text{ kHz}$), A-weighting levels can exceed Z/C levels due to human ear amplification curves ($+1.2\text{ dB}$ at $2.5\text{ kHz}$).
  - When level order reverses, HBKG dynamically renders a contrasting border and distinct luminance highlight so the occluded bar remains identifiable.

---

### 2.3 Media Multiplexing & Recording Engine (`VideoEncodingService`)
- **Discrete 10-Preset x264 Slider**:
  - Provides strict linear access to all 10 x264 presets:
    `0: Ultrafast`, `1: Superfast`, `2: Veryfast`, `3: Faster`, `4: Fast`, `5: Medium`, `6: Slow (Default)`, `7: Slower`, `8: Veryslow`, `9: Placebo`.
  - Tuned with `-tune stillimage` specifically optimized for screen text and spectrum plots.
- **Silent Video Default (`-an`)**:
  - To prevent phantom audio tracks or excessive file sizes, video recording defaults to **No Audio** (`-an`).
- **Studio Audio Multiplexing**:
  - When enabled, supports:
    - **AAC**: Low-complexity standard ($192\text{ kbps}$ default, CBR/VBR/ABR).
    - **Opus**: High-fidelity speech & music ($128\text{ kbps}$ default, VBR, Complexity $0-10$).
    - **FLAC**: Studio lossless compression ($0-8$, default middle **`5`**).
- **Process Security**:
  - Passes discrete tokenized string arrays directly to `Process.run()` without invoking system shell interpreters.

---

### 2.4 Metadata & File Naming Engine (`FileNamingService` & `AppMetadata`)
- **Authoritative Web-XI Slot Mapping**:
  - `Slot 1`: Project Name
  - `Slot 2`: Measurement Point
  - `Slot 3`: Site / Location
  - `Slot 4`: Client
  - `Slot 5`: Operator
  - `Slot 6`: Notes / Comments
  - `Slot 7`: GPS Latitude
  - `Slot 8`: GPS Longitude
  - `Slot 9`: GPS Altitude
- **Deterministic File Naming**:
  - Output files format strictly as:
    `<Prefix>_<Point>_<Site>_<Project>_<Timestamp>.<ext>`
  - Timestamps format strictly as `yyyy-MM-dd_HHhMMsSS`.
  - All tokens are sanitized against illegal filesystem characters.
