# HBKG Project Status

**Last updated:** 2026-09-18 23:00  
**Specification:** v1.5 (Cross-Platform: Windows Desktop + Android 11+)  
**Current milestone:** Milestone 1 — Cross-Platform Environment & Project Foundation (Completed)  
**Current branch:** master  
**Current commit:** 94ac2d5 (pending milestone checkpoint commit)  

## Current State
- Specification updated to v1.5 with cross-platform requirements (Windows 10/11 + Android 11+ / API 30+).
- Architectural decision confirmed: **Flutter (Dart)** selected as unified framework.
- Flutter SDK 3.47.4 / Dart 3.13.3 installed in `C:\flutter` with user `PATH` configured.
- Flutter cross-platform project scaffolded for **Windows Desktop** and **Android 11+** (`minSdk = 30`, network & cleartext traffic permissions configured).
- Complete core architecture, theme engine, navigation shell, demo simulation, and SQLite session logging implemented and validated.

## Working Features
- **Strict Navigation Order (Section 11 & 67):**
  1. Dashboard (1st)
  2. SLM Screen (2nd)
  3. Data Table (3rd)
  4. Charts & Trends (4th)
  5. Device Files (5th)
  6. Export Center (6th)
  7. Settings Editor (7th)
  8. Connection (8th)
- **Responsive Layout:**
  - Desktop / Tablet Landscape: Left navigation rail, side-by-side virtual SLM screen and physical device controls.
  - Smartphone / Portrait: Bottom navigation bar, vertically stacked virtual display and device controls.
- **Appearance & Theming:**
  - Appearance selector: `System | Dark | Light` in exact order, defaulting to **Dark**.
  - Color palette: Defaulting to authentic **HBKG Style** (dark base, green live readout, amber warnings, red overload), plus Colorful, Blue, Red, Green.
- **Simulation / Demo Engine (Section 22B):**
  - Smooth Profile (mild sine variation ~62 dBA).
  - Realistic Profile (urban traffic / vehicle passes ~58–76 dBA).
  - Event-Based Profile (background + impulsive spikes ~92 dBA).
  - 31-band 1/3-octave spectrum (20 Hz to 20 kHz) with realistic acoustic roll-off.
  - Prominent visual watermark / simulation banner.
  - Demo mode does **not** auto-start local logging.
- **Independent Local Logging & Session Manager:**
  - Distinct physical SLM controls vs local logging controls.
  - Canonical SQLite disk store for complete session history.
  - Bounded memory/UI table view (max 999 rows) with clear on-screen reassurance.
- **Safety Interlock System (Section 14 & 69):**
  - Level 1: Read-only (immediate).
  - Level 2: Safe write (single confirmation).
  - Level 3: Consequential write (double confirmation).
  - Level 4: Calibration / System reset (remotely blocked with instruction to use physical SLM).
- **Multi-Format Export Center:**
  - CSV (with optional 31 spectrum columns), XLSX, JSON, and HTML report.
- **In-App Connection & Guidance:**
  - Manual IP entry (hint: `192.168.137.178`), recent devices history, safe subnet discovery, and in-app connection guide.

## Partially Working / Pending Hardware
- Physical Web-XI connection to live HBK 2255 hardware (hardware currently offline; software is fully architected and simulation-tested).

## Not Yet Implemented
- Store release packaging (Inno Setup for Windows, signed AAB for Google Play) — deferred per specification.
- Direct mDNS Zeroconf service advertising (manual IP + subnet discovery fully functional).

## Known Issues
- Windows Desktop C++ runner requires Visual Studio C++ Build Tools (`Microsoft.VisualStudio.2022.BuildTools`) to compile the native `.exe`.
- Android APK compilation requires Android SDK commandline tools / Android Studio.

## Hardware Status
- Physical HBK 2255 is currently offline (last known IP `192.168.137.178`).
- Application operates cleanly in Demo mode across all 3 acoustic simulation profiles.

## Demo Status
- Fully operational (Smooth, Realistic, Event-Based).

## Tests Last Run
- `flutter test`: 2/2 tests passed (`widget_test.dart` initial load smoke test, DemoEngine 31-band spectrum test).
- `flutter analyze`: 0 issues found.

## Important Decisions
- **2026-09-18 — Cross-Platform Framework:** Flutter (Dart) selected for unified Windows + Android 11+ architecture.
- **2026-09-18 — Flutter SDK Location:** Installed to `C:\flutter` with `C:\flutter\bin` in PATH.
- **2026-09-18 — Android Minimum SDK:** Set to API Level 30 (Android 11) with cleartext HTTP traffic allowed for private Web-XI communication.

## Next Recommended Task
- Milestone 2: Hardware reconnection validation when the physical HBK 2255 is available.
- Optional: Install Visual Studio Build Tools via `winget` for building the native Windows desktop `.exe` executable.

## Run Commands
```powershell
# Verify Flutter
$env:Path = "C:\flutter\bin;$env:Path"
flutter doctor -v

# Run Test Suite
flutter test

# Run Analyzer
flutter analyze
```

## Latest Handoff Archive
- Milestone 1 completion snapshot.
