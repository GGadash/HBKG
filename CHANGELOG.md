# Changelog

All notable changes to **HBKG Studio** are documented in this file.

## [2.0.0] - 2026-12-07

### Added
- **Cross-Platform Mobile & Desktop UI**: Unified responsive experience for Windows x64 and Android 10+ (API 29+), featuring a 5-destination mobile bottom navigation bar (`Dashboard`, `SLM`, `Spectrum`, `Connection`, `More`) and wide desktop workspace rail.
- **Time History / Log Screen**: Real-time and logged multi-trace waveforms (`LAeq`, `LAeq,1s`, `LAF`, `LAS`, `LAI`, `LCpeak`, `C-A`), dual `Total (SLM)` vs `Total (Calc)` horizontal benchmarks, pause-gap disconnection handling, customizable trace styles, and interactive standalone HTML + PNG/CSV exports.
- **ISO 1996 Acoustic Markers & Multimedia Field Annotations**:
  - 4-channel acoustic event markers (`M1–M4`) with pre-delay/post-delay buffering, scoped session lifecycle, and JSON/CSV/`markers.bkc` export.
  - Field survey annotations supporting **Text Notes**, **Voice Memos**, **Photos**, and **Videos**, 10 acoustic source quick-presets, millisecond-accurate timeline placement, and Web-XI `/AppData` synchronization.
- **Tonal Detection Engine**: Real-time ISO 1996-2 / DIN 45681 prominence evaluation in 1/3-octave Frequency Analysis.
- **SLM Hardware GPS, BLE & Wi-Fi Provisioning**: Internal SLM GPS telemetry (`Sequence 141/142`), BLE discovery, Assisted-GPS push, Wi-Fi provisioning, optional in-place `.bkc` geotagging, and experimental `.enp`/`.np` project export.
- **Demo Audio Playback Studio**: Multi-format audio playback and dynamic 1/3-octave modeling (`Opus`, `MP3`, `AAC`, `WAV`, `FLAC`) with drag-reorder playlist, loop modes, speaker routing toggle, and transparent Windows FFmpeg Opus-to-WAV caching.
- **Display Mirroring & Video Studio**: Live 240x320 instrument LCD streaming (`25%`–`400%` zoom, Lanczos/Nearest-Neighbor/Bilinear scaling), safe remote keypad, and x264/AAC/Opus/FLAC recording.

### Changed
- Cleaned repository paths to resolve relative to executable/working directory without machine-specific assumptions.
- Updated `.gitignore` to exclude temporary captures, reverse-engineering scratch tools, and compiled distribution binaries.

### Fixed
- Resolved Windows Media Foundation `.opus` playback failure via transparent background FFmpeg WAV transcoding and caching in `DemoAudioService`.
- Fixed stale image preview rendering when replacing photo annotations and ensured accurate local timestamp preservation on the SLM timeline.
