# HBKG Studio - Data Flow & Lifecycle Diagrams

This document charts the primary telemetry pipelines, state machines, and data lifecycle flows in HBKG Sound Level Meter Studio.

---

## 1. Real-Time Telemetry & Mirrored Display Stream

```mermaid
sequenceDiagram
    autonumber
    actor Operator
    participant UI as SlmScreenView / Dashboard
    participant State as AppState
    participant WebXi as WebXiClient
    participant SLM as HBK 2255 / B&K 2245 (Hardware)

    Operator->>State: Connect (IP: 192.168.137.214)
    State->>WebXi: initialize(ipAddress)
    WebXi->>SLM: GET /WebXI/v1/device
    SLM-->>WebXi: 200 OK (Device Info, Model, Serial, Battery)
    WebXi-->>State: updateDeviceStatus(online)

    loop Polling & Stream Loop (~250 ms / 4 Hz)
        par Display Frame
            WebXi->>SLM: GET /WebXI/v1/display/screen
            SLM-->>WebXi: Image Bytes (JPEG/PNG)
            WebXi-->>State: updateMirroredScreen(bytes)
            State-->>UI: Repaint Mirrored Screen Canvas
        and Acoustic Broadband & Spectra
            WebXi->>SLM: GET /WebXI/v1/measurement
            SLM-->>WebXi: Telemetry JSON (LAeq,t, LCeq,t, LZeq,t, Spectra)
            WebXi-->>State: updateLiveAcoustics(AcousticData)
            State-->>UI: Notify Listeners (Dashboard & Frequency Histograms)
        end
    end
```

---

## 2. Measurement Session & ISO 1996 Marker Recording Flow

```mermaid
sequenceDiagram
    autonumber
    actor Operator
    participant UI as AcousticMarkersCard
    participant MarkerEng as MarkerEngine
    participant State as AppState
    participant WebXi as WebXiClient
    participant SLM as Sound Level Meter

    Operator->>UI: Start Measurement
    UI->>State: startMeasurement()
    State->>WebXi: POST /WebXI/v1/measurement/command (Start)
    WebXi->>SLM: Start Command
    SLM-->>WebXi: Status: Measuring

    Note over UI,MarkerEng: Acoustic Event Occurs (e.g. Aircraft Overflight)
    Operator->>UI: Press Marker 1 ("Community Noise / Aircraft")
    UI->>MarkerEng: toggleMarker("Aircraft", color, preDelay: 5s)
    MarkerEng->>MarkerEng: Mark Start Time with -5s Buffer
    MarkerEng-->>UI: Display Active Ribbon Pulsing

    Note over UI,MarkerEng: Event Concludes
    Operator->>UI: Press Marker 1 (Stop)
    MarkerEng->>MarkerEng: Mark End Time (+ post-delay buffer)
    MarkerEng-->>UI: Freeze Segment Ribbon

    Operator->>State: Save Measurement & Sidecars
    State->>MarkerEng: saveSidecarFiles(baseFilePath)
    MarkerEng->>MarkerEng: Write <base>.markers.json & <base>.markers.csv
```

---

## 3. Video Recording & Multiplexing Pipeline

```mermaid
sequenceDiagram
    autonumber
    actor Operator
    participant UI as SlmScreenView
    participant State as AppState
    participant Ffmpeg as VideoEncodingService
    participant OS as Local File System (ffmpeg.exe)

    Operator->>UI: Click Record Video (MP4)
    UI->>State: isRecordingVideo = true
    Note over UI,State: Capture loop records sequential display frames to temp dir
    loop 4 FPS Display Capture
        UI->>UI: Save frame_%05d.png to Temp Directory
    end

    Operator->>UI: Click Stop Video Recording
    UI->>State: isRecordingVideo = false
    UI->>Ffmpeg: encodeFramesToVideo(tempDir, outFile, fps: 4, preset: "Slow", crf: 18, enableAudio: false)
    Note over Ffmpeg,OS: Dispatches tokenized FFmpeg process with -an (no audio)
    Ffmpeg->>OS: Process.run(ffmpegPath, ["-r", "4", "-i", "frame_%05d.png", "-an", "-c:v", "libx264", "-preset", "slow", "-crf", "18", ...])
    OS-->>Ffmpeg: Exit Code 0 (Success)
    Ffmpeg-->>UI: EncodingComplete (File Size, Duration)
    UI-->>Operator: SnackBar Notification with Path
```

---

## 4. On-Device File Catalog & Saved Octave Analysis Flow

```mermaid
sequenceDiagram
    autonumber
    actor Operator
    participant UI as DeviceFilesScreen / FrequencyScreen
    participant State as AppState
    participant WebXi as WebXiClient
    participant SLM as Sound Level Meter

    Operator->>UI: Open Device Files Tab
    UI->>State: refreshSlmFiles()
    State->>WebXi: GET /WebXI/v1/files/catalog
    SLM-->>WebXi: List of BKC / CSV / WAV files on SD card
    WebXi-->>State: updateFileList(List<SlmFileItem>)
    State-->>UI: Render Data Grid

    Operator->>UI: Select Measurement File (.bkc) -> Load for Frequency Analysis
    UI->>WebXi: GET /WebXI/v1/files/download?path=<filePath>
    SLM-->>WebXi: Binary BKC file payload
    WebXi->>State: parseBkc(bytes)
    State->>State: SavedOctaveMeasurement.fromBkc(bytes)
    State-->>UI: Switch to Frequency Analysis (Saved Mode)
    UI->>UI: Render Cumulative Leq & Percentiles (L10, L50, L90)
```
