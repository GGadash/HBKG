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

## 2026-09-18 — Flutter SDK Installation Location
- **Decision:** Install Flutter to `C:\flutter` and add `C:\flutter\bin` to user/system PATH.
- **Reason:** `C:\Program Files` triggers Windows UAC security blocks and write errors during package fetching (`flutter pub get`), Gradle artifact caching, and SDK upgrades. `C:\flutter` provides full user write permissions while remaining globally accessible.
- **Alternatives considered:** `C:\Program Files\flutter` (blocked due to UAC), `AppData\Local` (hidden from system-wide command line).
- **Impact:** Smooth CLI and tool operation across all developer environments.
