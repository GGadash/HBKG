# Master Guide: AI Vibe-Coding Knowledge Transfer for HBK Sound Level Meter Studio

> **Target Audience:** Any Modern AI Model / LLM (GPT-4o, Claude 3.5 Sonnet, Gemini 1.5/2.0 Pro, DeepSeek V3/R1, Llama 3) operating inside an agentic or vibe-coding IDE (Cursor, Windsurf, Copilot, Antigravity, Cline, Aider).  
> **Source System:** **HBKG Studio** (Acoustic Engineering Remote Studio for HBK 2255 & B&K 2245 Sound Level Meters).  
> **Goal:** Enable the recipient AI coding system to seamlessly understand, replicate, and integrate all architectural patterns, acoustic algorithms, communication protocols, file parsers, and UI/UX design paradigms into a companion codebase without regressions.

---

## 1. Executive Context & Domain Overview

**HBKG Studio** is an industrial-grade desktop and mobile acoustic engineering application designed to interface with Brüel & Kjær (HBK) Type 2255 and Type 2245 Sound Level Meters (SLMs). 

In acoustic metrology, sound level meters are precision measurement instruments compliant with **IEC 61672-1 (Class 1)** standards. They measure dynamic sound pressure fluctuations, perform frequency analysis (1/3-octave band filtering per IEC 61260-1), evaluate environmental and occupational noise descriptors, and log data.

Brüel & Kjær instruments expose a high-performance HTTP REST and WebSocket interface named **Web-XI (Web eXchange Interface)**. HBKG Studio communicates over Web-XI via USB-C or Wi-Fi to provide:
1. **Real-Time Telemetry & Monitoring:** Live sound pressure levels ($L_{\text{AF}}, L_{\text{AS}}, L_{\text{Cpeak}}, L_{\text{Zpeak}}, L_{\text{Aeq}}, L_{\text{Ceq}}, L_{\text{Zeq}}$) at 4 Hz to 10 Hz refresh rates.
2. **Acoustic Differential Analysis:** Continuous evaluation of low-frequency content ($L_{\text{Ceq}} - L_{\text{Aeq}}$) and impulsiveness indicators ($L_{\text{AIeq}} - L_{\text{AFeq}}$).
3. **Hardware Keypad & LCD Remote Control:** Sub-100ms bidirectional keypad command injection and live lossless LCD frame streaming.
4. **1/3-Octave Spectral Analysis:** 36-band extended frequency spectrum ($6.3\text{ Hz}$ to $20\text{ kHz}$) with side-by-side multi-weighting bars and floating $L_{\text{ZF}}$ peak caps.
5. **Pure Binary Parsing (`.bkc` container):** Native, zero-dependency unpacking and decoding of proprietary Brüel & Kjær binary measurement containers.
6. **Lossless Media Recording:** Frame-accurate MP4 video recording of instrument display telemetry and high-resolution PNG snapshot capture.
7. **Multi-Format Compliance Exporting:** Automated generation of PDF reports, Excel spreadsheets (.xlsx), Word documents (.docx), CSV, and JSON datasets.

---

## 2. Directory Structure of Documentation Packages

The knowledge transfer package is organized into dedicated, modular specifications located in `docs/vibe_transfer/`:

```
docs/vibe_transfer/
├── README_AI_VIBE_CODING.md                  <-- [You are here] Master Guide & AI prompt primer
├── 00_SYSTEM_ARCHITECTURE_AND_PATTERNS.md    <-- Clean architecture, state management & safety interlocks
├── 01_WEBXI_OPENAPI_HARDWARE_PROTOCOL.md     <-- Complete Web-XI REST API, WebSocket & hardware quirks
├── 02_ACOUSTIC_ENGINE_AND_MATHEMATICS.md     <-- Metrological formulas, IEC weightings & spectral math
├── 03_BINARY_AND_STORAGE_FORMATS.md          <-- Pure Dart BKC parser (0x72E176FB) & media pipelines
├── 04_UI_UX_DESIGN_SYSTEM_AND_THEMES.md      <-- B&K heritage design, color tokens & typography
├── 05_SCREEN_BY_SCREEN_BLUEPRINTS.md         <-- Exact Frontend/Backend blueprints for all 10 tabs & dialogs
└── 06_PLANNED_ROADMAP_AND_INFLUENCE_SYNTHESIS.md <-- 4-channel marker ribbons, back-erase & advanced features
```

In addition, the `screenshots/` directory contains pixel-perfect reference screenshots of every screen, mode, and modal dialog captured while connected live to physical hardware:

```
screenshots/
├── 01_dashboard_measuring_live.png
├── 02_dashboard_extended_range.png
├── 03_slm_screen_live_remote.png
├── 04_slm_screen_save_image_options.png
├── 05_slm_screen_save_video_options.png
├── 06_frequency_analysis_live.png
├── 07_frequency_analysis_measuring.png
├── 08_frequency_analysis_saved_mode.png
├── 09_frequency_analysis_extended_range.png
├── 10_frequency_analysis_color_customizer.png
├── 11_frequency_analysis_open_slm_dialog.png
├── 12_data_table_screen.png
├── 13_charts_trends_screen.png
├── 14_device_files_catalog.png
├── 15_export_center_screen.png
├── 16_settings_editor_screen.png
├── 17_connection_hardware_screen.png
├── 18_demo_studio_screen.png
├── 19_metadata_project_dialog.png
└── 20_about_hbk_heritage_dialog.png
```

---

## 3. High-Priority Implementation Rules for the Receiving AI

When generating code to adapt these features into your project, adhere strictly to these engineering tenets:

### Rule 1: Non-Destructive Data Flow
Never overwrite, mutate, or decimate raw measurement telemetry. Store raw decibel / centibel readings in their original state. All filters, frequency weighting synthesis, marker exclusions, and residual noise subtractions must operate as dynamic, non-destructive calculation layers.

### Rule 2: Centibels to Decibels Scaling
Brüel & Kjær Web-XI payloads and `.bkc` binary files encode spectral acoustic levels as **signed 16-bit integers in centibels (cB)**, where:
$$\text{Level (dB)} = \frac{\text{Value (cB)}}{100.0}$$
Failing to divide by $100.0$ will result in values like $6520\text{ dB}$ instead of $65.20\text{ dB}$.

### Rule 3: Separation of Simulation and Live Telemetry
Under no circumstances should simulated demo data leak into production measurement logs or main dashboard views when the physical instrument is disconnected. When offline, views must truthfully display disconnected status badges (`IDLE / NOT MEASURING` or `OFFLINE`), reserving synthetic data exclusively for the isolated **Demo Studio**.

### Rule 4: Visual Stability via Monospace Tabular Figures
Acoustic sound levels fluctuate continuously at 4 Hz to 10 Hz. When rendering numeric indicators in UI cards and tables, always enforce monospace tabular numerals (e.g. `fontFamily: 'monospace'` or `FontFeature.tabularFigures()`). This prevents jarring horizontal jitter as numbers oscillate between narrower digits like `1` and wider digits like `8`.

### Rule 5: Fail-Safe Safety Interlocks
Categorize all commands sent to the instrument into three safety tiers:
- **Tier 1 (Read-Only):** Telemetry polling, LCD screenshot dumping, file listing. Safe to poll continuously.
- **Tier 2 (Safe Write):** Measurement Start/Pause, Marker tagging. Requires user confirmation or dedicated action trigger.
- **Tier 3 (Consequential Write):** Instrument format, file deletion, firmware upgrade. Requires explicit two-step modal confirmation.
