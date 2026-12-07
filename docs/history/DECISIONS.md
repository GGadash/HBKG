# HBKG Architectural Decision Records (ADR)

## 2026-09-18 — Cross-Platform Framework Selection (Windows Desktop + Android 11+)
- **Decision:** Use Flutter (Dart) as the unified cross-platform framework for HBKG.
- **Reason:** Provides ~95% shared code across Windows Desktop and Android 11+, native hardware-accelerated 60/120 FPS vector graphics for acoustic meters and spectrum analyzers, seamless responsive layout adapting between desktop and mobile portrait/landscape, and direct output of Windows `.exe` and Android `.apk`/`.aab`.
- **Alternatives considered:**
  - *Python + PySide6 (Qt):* Good on desktop, but very poor/cumbersome on Android (bulky APKs, touch lag).
  - *.NET 9 / Avalonia (C#):* Excellent on Windows, but requires more boilerplate and platform-specific code for Android touch ergonomics.
  - *Tauri 2.0 (Rust + Web):* Lightweight, but multi-language complexity (Rust + TypeScript) and complex Android NDK build pipelines.
- **Impact:** Unified codebase in `lib/`, clean build outputs for both target platforms.

---

---

## 2026-11-15 — Time History Rolling Window Trace Jitter & Peak Bouncing Resolution
- **Decision:** 
  1. Bypass downsampling entirely for short and medium observation spans ($\le 300\text{ s}$ / 5 minutes), plotting 100% of raw telemetry samples.
  2. For larger spans ($> 300\text{ s}$), anchor decimation bucket indices to absolute session elapsed time (`point.elapsedSeconds / bucketSec`) rather than relative window start (`(point.elapsedSeconds - windowStart) / bucketSec`).
  3. Lock `LineChart` animation duration strictly to `Duration.zero` and enforce `FlClipData.all()` on viewport boundaries.
- **Root Cause of the Jitter:**
  - In a rolling time window (e.g. 1-minute span after $t > 60\text{ s}$), `windowStart` ($t_{\text{min}}$) advances continuously on every frame.
  - When bucket boundaries were calculated relative to `windowStart`, the bucket slots constantly slid across the fixed sampled points.
  - A peak sound pressure sample near a bucket boundary hopped into an adjacent bucket from one frame to the next, causing the downsampled bucket average/peak to be calculated with differing neighboring samples, visually jumping up and down by 2–4 dB.
- **Result:** Trace curves and peak sound levels remain completely stable, continuous, and jitter-free at 1-minute and 5-minute spans as time rolls forward.

---

## 2026-11-16 — Field Survey Annotations & Physical SLM Web-XI OpenAPI AppData Architecture
- **Decision:**
  1. Place the Field Annotations card at the very top of the Metadata Editor (both desktop and mobile), keeping the 9 hardware template slots intact below.
  2. Use dual-target Web-XI OpenAPI paths:
     - `/WebXi/Applications/SLM/AppData/Attached/<Date>/<MeasurementTimestamp>` when an active or selected measurement is targeted.
     - `/WebXi/Applications/SLM/AppData/UnAttached` when the sound level meter is idle/standby.
  3. Upload pairs of files for each text note:
     - A UTF-8 `.txt` text note payload (`hbkg_note_<timestamp>.txt`).
     - A companion XML metadata descriptor (`hbkg_note_<timestamp>Metadata.dat`) conforming to B&K `ArrayOfAnnotationMetadata` schema with GPS coordinates, uncertainty, creation timestamp, and destination URI.
  4. Overlaid history timeline pins:
     - Rather than creating an intrusive, separate vertical ribbon for annotations, render circular point-in-time pins directly along the same horizontal timeline strip as acoustic event markers with index badges and hover tooltips.
  5. CSV & Report Integration:
     - Attach survey notes to the CSV header comments (`# --- Field Survey Annotations & Notes ---`) and standalone HTML acoustic reports with SVG timeline pins and detailed data tables.
- **Reason:** Conforms to Brüel & Kjær Enviro Noise Partner (ENP) convention while guaranteeing zero corruption of instrument internal measurement records. Tested live against physical HBK 2255 hardware (`192.168.137.214`) with verified HTTP 200 upload and byte-for-byte readback.

---

## 2026-11-18 / 2026-11-19 — Multimedia Field Annotations, Hardware SLM Synchronization & Stale Image Preview Resolution
- **Decision:**
  1. **Multimedia Support & File Naming**:
     - Expand survey annotations to all 4 standard B&K types: **Text** (`.txt`), **Voice** (`.m4a`), **Photo** (`.jpg`), and **Video** (`.mp4`).
     - Enforce standard 2-digit sequential naming for local captures: `voice_mic_01.m4a`, `photo_cam_01.jpg`, `photo_screen_01.jpg`, `video_cam_01.mp4`, `video_screen_01.mp4`, `attach_01.jpg`.
  2. **EnviroNoise Partner (ENP) Schema & Gallery Compatibility**:
     - Use `<Type>Image</Type>` in the XML descriptor for photos (ENP does not recognize `<Type>Photo</Type>`).
     - Voice memos and videos must include `<DurationString>hh:mm:ss.ffffff</DurationString>`.
     - `<DestinationOnSxu />` must be empty self-closing (`<DestinationOnSxu />`).
     - `<ProfileTime>` must be `0001-01-01T00:00:00`.
  3. **Local Clock Numeral Preservation & Sub-Second Timeline Offset Synchronization**:
     - **Root Cause**: Dart's `DateTime.parse()` automatically converts strings ending with `+05:30` or `Z` to UTC, modifying the `.hour` and `.day` properties.
     - **Resolution**: Strip timezone indicators before parsing so `DateTime(y, m, d, h, min, s)` strictly preserves literal SLM clock numerals. This ensures the timeline offset in ENP ($\Delta t = \text{CreationDate} - \text{StartTime}$) matches the exact elapsed seconds from the start of the measurement.
  4. **Single Local Measurement Folder Alignment**:
     - In `pushAcousticAnnotation`, unconditionally resolve `resolvedMeasurementId` and `resolvedStartTime` from the active measurement on the SLM to prevent split folders between `.bkc` files and attached annotations.
  5. **Image Attachment Stale Preview Resolution (Flutter ImageCache Trap)**:
     - **Root Cause**: When a user picked a second image in `PhotoAnnotationDialog`, the generated base filename remained identical (`attach_01.jpg`). Flutter's `Image.file(File(path))` checked its internal `ImageCache` by file path key and returned the previous image's cached texture without re-reading the modified file from disk.
     - **Resolution**: Store `Uint8List? _previewBytes` in memory, render with `Image.memory(_previewBytes!, key: ValueKey(_previewBytes.hashCode), gaplessPlayback: true)`, and evict file paths from cache via `FileImage(File(path)).evict()`.
  6. **Acoustic Presets Toolbar**:
     - Add 10 one-tap acoustic presets (`[Traffic / Road Noise]`, `[Nocturnal Creature Noise]`, `[Bird Noise]`, `[Dog Barking Noise]`, `[Wind Noise]`, `[Noise from other industry(s)]`, `[Construction Noise]`, `[Household Noises]`, `[Animal Noise]`, `[Calibration Check Measurement]`).
     - Split marker bar in History Tab with dedicated Annotation button on the right.
- **Verification:** Verified live on physical HBK 2255 (`192.168.137.214`) under measurement `2026_11_19_02_44_26`. All 4 annotation types (Text at +6.0s, Voice at +12.0s, Photo at +18.0s, Video at +24.0s) uploaded and saved with 100% verified offsets and zero split folders.
