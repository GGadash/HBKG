# HBKG Project Status

**Last updated:** 2026-09-18 22:35  
**Specification:** v1.5 (Cross-Platform: Windows Desktop + Android 11+)  
**Current milestone:** Milestone 1 — Cross-Platform Environment & Project Foundation  
**Current branch:** main  
**Current commit:** (pending initial commit)  

## Current State
- Specification updated to v1.5 with cross-platform requirements (Windows 10/11 + Android 11+ / API 30+).
- Architectural decision confirmed: **Flutter (Dart)** selected as unified framework.
- Flutter SDK download and environment configuration in progress (`C:\flutter`).
- Repository continuity documents initialized.

## Working Features
- Specifications and architectural documents consolidated.

## Partially Working
- Toolchain and SDK installation.

## Not Yet Implemented
- Core Flutter project scaffolding (`pubspec.yaml`, `lib/`).
- Web-XI HTTP & WebSocket communication client.
- Safety / Confirmation Classification system.
- Simulation modes (Smooth, Realistic, Event-based).
- Live Parameter Dashboard & acoustic gauges.
- Responsive SLM Screen (controls beside vs below).
- SQLite session logging & bounded data table.
- Multi-format Export Center.
- Appearance manager (`System | Dark | Light` with HBKG Style).

## Known Issues
- None at this setup stage.

## Hardware Status
- Physical HBK 2255 is currently offline (last known IP `192.168.137.178`).
- Initial development and testing will proceed using built-in simulation/demo modes.

## Demo Status
- To be scaffolded in Milestone 2.

## Tests Last Run
- None yet.

## Important Decisions
- **2026-09-18 — Cross-Platform Framework:** Flutter (Dart) selected over Python/PySide6, .NET 9, and Tauri 2.0 to achieve 95%+ code sharing and 60/120 FPS hardware-accelerated acoustic rendering on both Windows Desktop and Android 11+.
- **2026-09-18 — Flutter SDK Location:** Installing to `C:\flutter` with `C:\flutter\bin` in PATH to avoid Windows UAC permission restrictions in `Program Files`.

## Next Recommended Task
- Complete Flutter SDK installation and verify `flutter doctor`.
- Initialize Git repository and make initial checkpoint commit.
- Scaffold the Flutter application runners (`windows`, `android`) and dependency setup in `pubspec.yaml`.

## Run Commands
```powershell
# Verify Flutter
flutter --version
flutter doctor -v

# Run Windows Desktop
flutter run -d windows

# Run Android (Device or Emulator)
flutter run -d android
```

## Latest Handoff Archive
- None yet (Milestone 1 in progress).
