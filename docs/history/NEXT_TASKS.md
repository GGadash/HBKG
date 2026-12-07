# HBKG Next Tasks

Priority list of active and upcoming development tasks:

- [x] **Task 1.1:** Complete Flutter SDK setup in `C:\flutter` and configure PATH.
- [x] **Task 1.2:** Initialize Git repository and make initial checkpoint commit.
- [x] **Task 1.3:** Create Flutter cross-platform project structure supporting Windows Desktop and Android (API 30+).
- [x] **Task 1.4:** Configure `pubspec.yaml` with required dependencies (`http`, `web_socket_channel`, `pdf`, `archive`, `fl_chart`, `csv`, `excel`, `shared_preferences`, etc.).
- [x] **Task 2.1:** Implement theme framework (`System | Dark | Light`) defaulting to Dark + authentic **HBKG Style**, dynamically updating all UI components.
- [x] **Task 2.2:** Build navigation shell with mandated order (Dashboard 1st, SLM Screen 2nd, Frequency Analysis 3rd, etc.) and responsive layout.
- [x] **Task 2.3:** Implement Offline Demo / Simulation engine with Realistic default profile, dynamic 1/3-octave spectrum, and clear simulated badges.
- [x] **Task 3.1:** Implement responsive SLM virtual screen layout with authentic 7 hardware buttons (D-Pad Up/Down/Left/Right, Menu, Stop square, Record bullseye circle) and quick shortcuts.
- [x] **Task 3.2:** Implement Live Parameter Dashboard tiles with `LAIeq - LAFeq` prominence metric and real-time acoustic level meters.
- [x] **Task 3.3:** Implement dedicated Frequency Analysis Screen with 3 modes (Infra-sound 1 Hz, Extended 6.3 Hz default, Normal 12.5 Hz), responsive layout, and broadband LAeq/LZeq comparisons.
- [x] **Task 4.1:** Implement Web-XI transport layer abstractions.
- [x] **Task 4.2:** Implement safety interlocking classification system (Levels 1–3) and remove dangerous/destructive operations like factory reset.
- [x] **Task 5.1:** Implement SQLite session persistence and bounded 999-row live data table.
- [x] **Task 5.2:** Implement Export Center with CSV, XLSX, JSON, PDF Report, Word (.docx), and HTML.
- [x] **Task 5.3:** Implement About Dialog with dual branding (`HBK-G` and `H-B&K-G`), prominent AppBar button, and Ko-Fi creator/project sponsor links.
- [x] **Task 6.1:** Add automated unit and widget test suite (5/5 tests passing).
- [x] **Task 6.2:** Set up Visual Studio 2022 C++ Build Tools & Windows SDK toolchain.
- [x] **Task 6.3:** Compile native 64-bit Windows release executable: `build\windows\x64\runner\Release\hbkg.exe`.
- [x] **Task 7.1:** Set up Android SDK and compile installable Android APK (`dist/HBKG_Studio_v2.0.0_Android_Release.apk`).
- [ ] **Task 7.2:** Physical instrument connectivity testing when HBK 2255 hardware is online.
- [ ] **Task 7.3:** Generate Windows desktop installer (Inno Setup / standalone package).

---

## Milestone 11: Time History / Log, UI Height Stabilization, Measurement Date Labels & Mobile Controls

- [x] **Task 11.1: Mobile Dashboard Marker Controls:**
  - Add `Auto Push (ON/OFF)` toggle switch and manual `Push to SLM` action button to `MobileDashboardView` (`_buildAcousticMarkersSection`).
  - Surface active measurement badge and sync feedback (identical to desktop and mobile SLM views).

- [x] **Task 11.2: Frequency Tab Graph Height Stabilization:**
  - Eliminate vertical layout jumping in 1/3-octave bar chart when tones are detected or bands selected.
  - Dedicate a fixed-height reserved container (165px) for readout info boxes.
  - Provide user-selectable layout setting in Frequency options:
    - Option A: **Two-Column (Side-by-Side)** (Manual card left, Auto tone card right).
    - Option B: **Two-Row (Stacked)** (Compact stacked strips).

- [x] **Task 11.3: SLM Files Screen Default Collapsed Folders:**
  - Update `device_files_screen.dart` and `mobile_device_files_view.dart` so all date folders start collapsed by default (`initiallyExpanded: false`).
  - Auto-expand matching folders on search query.

- [x] **Task 11.4: Measurement Display Labels with Date:**
  - Update active measurement and file display labels across all UI locations to include the measurement date: `2255-SN 01 (YYYY-MM-DD)`.
  - **Negative Constraint**: Strict clean file naming on disk/export (`YYYY_MM_DD_HH_MM_SS.total.bkc`, `ProjectName.enp`) — never use concatenated synthetic descriptors like `SLM-SN_2026-11-12_01_textdescriptior.bkc`.

- [x] **Task 11.5: 4th Navigation Tab ("Time History / Log" / "History"):**
  - Section / Tab Title in docs and headers: **"Time History / Log"**.
  - Button / Navigation Label: **"History"**.
  - Positioned as the **4th tab** (index 3).
  - Responsive Mobile Bottom Navigation Bar: fit all first 5 tabs + More (total 6 buttons) with narrower button padding and scaled labels without overflow.

---

## Milestone 11 Enhancements: Advanced Time History Controls, Custom Styling, Auto Scaling & Log Management

- [x] **Task 11.6: Time History Reordered Ergonomic Layout:**
  - Header Toolbar (Title, Mode picker, Start/Pause/Stop/Clear, Saved Logs, ⚙ Settings).
  - Noise Value Bar (Acoustic Summary Statistics: `LAeq (Total)`, `LAeq,1s`, `LAFmax (Total)`, `LAFmin (Total)`, `LCpeak (Total)`, `LCpeak,1s`) relocated above the plot and above the controls.
  - Controls Bar (A/C/Z weightings, F/S/I time selection, Traces, Span dropdown; redundant log interval button removed per acoustic standard).
  - Main Plot Card (with dB scale selector 10–90 / 0–150 / Auto, [📷 Save Plot ▾], Clip indicators, Zero-jitter waveform, timeline marker ribbons).
  - Add Marker Bar (AcousticMarkersCard thumb-zone buttons placed directly beneath plot).

- [x] **Task 11.7: Session Transport Controls (Start / Pause / Stop / Clear):**
  - Idle/stopped by default on screen load with background LineChart always mounted.
  - Centered floating overlay card with title `Time History Logging Idle`, subtitle instructions, and compact Start Logging button.
  - Start initializes logging session; Pause temporarily holds incoming data; Stop finalizes and prompts `Discard & Do Not Save` vs `Save`.
  - Clear Session button with safety prompt: `Save & Clear` (default) vs `Discard & Clear`.
  - Dual timestamps on each point: `deviceTimestamp` (local phone/PC) and `slmTimestamp` (SLM clock).

- [x] **Task 11.8: Zero-Jitter Downsampling & Viewport Span Scaling:**
  - Anchor downsampling buckets to fixed elapsed time ($\lfloor t / \Delta t \rfloor$) eliminating waveform jumping/jitter.
  - Proportional partial fill for fixed spans (e.g. 15m on 1h span fills 25%).
  - New "Auto" Span as default: starts at 1 min, expanding dynamically in 1 min increments ($\lceil t / 60 \rceil \times 60$).

- [x] **Task 11.9: Vertical dB Scale Selector (Default | Extended | Auto):**
  - `Default`: 10–90 dB with visual clipping indicator badge (`▲ CLIP >90 dB`) and lower badge (`▼ CLIP <10 dB`).
  - `Extended`: 0–150 dB with `▲ CLIP >150 dB` alert badge.
  - `Auto`: 20–80 dB baseline, dynamically expanding/contracting in discrete 10 dB steps based on visible window.

- [x] **Task 11.10: Direct Acoustic Values & Dynamic Trace Labels:**
  - Read $L_{\text{eq},t}$ directly from SLM; labeled as `LAeq,1s` (or user interval).
  - True exponential detectors for Fast ($\tau = 125\text{ ms}$), Slow ($\tau = 1000\text{ ms}$), and Impulse in simulation.
  - Wire `lci` and `lzi` in `TimeHistoryPoint` and `AcousticData` for accurate Impulse (I) detector modeling across all weightings.

- [x] **Task 11.11: Pause Gap Handling & "History Settings" Dialog:**
  - Pause behavior options: `Show Timeline Gap` vs. `Continuous (Exclude Pause Duration)`.
  - Pause break vertical dashed line toggle (`ON / OFF`).
  - `⚙ History Settings` dialog to configure and persist all defaults (Weightings, Time Selection, Span, dB Scale, Ribbon Placement, Auto-save).

- [x] **Task 11.12: Trace Visual Customization (Color, Thickness, Style, Smoothness):**
  - Inside History Settings, per-trace styling options:
    - **Color**: Custom color picker / palette presets.
    - **Thickness**: 3 levels (Thin: 1.2px, Medium: 2.2px, Thick: 3.5px).
    - **Style**: Solid, Dashed (`[6, 4]`), Dotted (`[2, 3]`).
    - **Smoothness**: Normal/Sharp (`isCurved: false`), Smooth (`curveSmoothness: 0.2`), Spline (`curveSmoothness: 0.35`).
  - Persisted in `SharedPreferences`.

- [x] **Task 11.13: Save Plot & Data Feature:**
  - Compact `[📷 Save Plot ▾]` button in chart toolbar.
  - Smart PNG snapshot (captures header info, configuration strip, summary noise levels, chart canvas, and legend via `RepaintBoundary`).
  - CSV time-series log export.
  - "Save Both" one-click bundle into `<defaultWorkingFolder>/history-saved/`.
  - 5-second SnackBar notification with an "Open Folder" action button upon save, matching existing app save facilities.

- [x] **Task 11.14: "Saved Logs" Archive Manager & Mode Change Guard:**
  - Dedicated storage folder: `<defaultWorkingFolder>/history-saved/`.
  - Modal sheet with date-grouped logs, multi-select, Select All, Load into Plot, Export, Delete, Open Folder.
  - Warning alert dialog when changing mode during an active session, auto-archiving the current log and resetting cleanly.

- [x] **Task 11.15: Responsive Verification & Full Test Suite:**
  - Mobile (touch-friendly, no RenderFlex overflows) and Desktop (spacious, wide aspect).
  - Full `flutter test` execution (all 229 tests passing) and Windows release build verification (`hbkg.exe` built cleanly).

---

## Milestone 12: SLM Hardware Log Roadmap, Scoped Marker Lifecycle & Acoustic Knowledge Base

- [x] **Task 12.1: SLM Log Disabled State & Info Dialog:**
  - Styled `SLM Log` button as grayed out / disabled (`opacity: 0.5`, lock icon, tooltip `SLM Hardware Log Direct Import (Planned for future release)`).
  - On hover / tap: displays educational roadmap dialog explaining future Web-XI sequence streaming (`/WebXi/Sequences/SLM/Logging/`) and `.bkc` binary project import, recommending active App Log.

- [x] **Task 12.2: App Log Empty Chart Background & Floating Action Overlay:**
  - The `LineChart` is always mounted in the background with full coordinate grid, dB scale (10–90 / 0–150 / Auto), and time axis visible prior to starting logging.
  - Centered floating overlay card with title `Time History Logging Idle`, subtitle instructions, and compact `Start Logging` button.
  - Non-blocking offline guidance SnackBar notifying user when disconnected without preventing recording state initialization.

- [x] **Task 12.3: Scoped Marker Lifecycle & Automatic Archiving:**
  - Markers recorded in any screen/tab are scoped strictly to the measurement during which they were active.
  - Starting a new measurement automatically finalizes durations, saves the markers session (`.json` and `.csv`) to `<defaultWorkingFolder>/markers-saved/`, and resets active memory without data loss.
  - SLM buffer reset (Stop button pressed twice / reset button, transitioning from `resultMeasured` to `activated`) automatically archives and clears active markers.
  - Manual Clear button prompts confirmation with `Save & Clear` vs `Discard & Clear`.
  - "Saved Markers" archive dialog allows inspecting previous marker sessions and opening the storage folder.

- [x] **Task 12.4: Acoustic Parameters & Metrology Knowledge Base:**
  - Master documentation created in `docs/ACOUSTIC_PARAMETERS_AND_SLM_KNOWLEDGE_BASE.md`.
  - Antigravity agent skill configured in `.agents/skills/slm-acoustic-parameters/SKILL.md`.
  - Metrological naming strictly aligned across the app (`LAeq (Total)`, `LAeq,1s`, `LCpeak (Total)`, `LCpeak,1s`, `LAFmax (Total)`, `LAFmin (Total)`).

---

## Milestone 13: Concrete Parameter Combinations, Visual Line Legends, Internal App Energy Integration & Screenshot Export

- [x] **Task 13.1: Concrete Parameter Combination Checkboxes (Total vs. Live):**
  - Replace grouped frequency/time/type dropdowns with individual checkboxes for each parameter combination (multiple selections allowed).
  - **Total / Cumulative Group** (Scope A — horizontal reference lines): `LAeq`, `LCeq`, `LZeq`, `LAFmax`, `LCFmax`, `LZFmax`, `LCpeak (Total)`. Default: only `LAeq` checked.
  - **Live / Real-Time Group** (Scope B & C — continuous waveform curves):
    - Fast: `LAF`, `LCF`, `LZF`
    - Slow: `LAS`, `LCS`, `LZS`
    - Impulse: `LAI`, `LCI`, `LZI`
    - Short Leq (1s): `LAeq,1s` (Default: checked), `LCeq,1s`, `LZeq,1s`
    - Peak & Differentials: `LCpeak,1s`, `C-A` (Short: `C-A`, Long: `LCFeq,1s - LAFeq,1s`)
  - **Responsive Layout**: Single organized ribbon on desktop ($\ge 900\text{ px}$); auto-wrapping into 2–3 categorized rows on mobile ($< 900\text{ px}$).

- [x] **Task 13.2: Line Style & Color Indicators Under/Beside Checkboxes:**
  - Render a miniature visual trace swatch directly under or beside each parameter checkbox:
    - Dedicated color accent dot/bar.
    - Active line thickness preview (Thin, Medium, Thick).
    - Active line style representation (Solid `───`, Dashed `‒ ‒ ‒`, Dotted `· · ·`).
  - Gives acousticians instant visual cross-referencing between checkbox controls and plotted lines.

- [x] **Task 13.3: Self-Contained Screenshot Export with Parameter Strip Legend:**
  - In `[📷 Save Plot ▾]` smart screenshot capture (`RepaintBoundary`), include the active parameter controls strip with line swatches, noise summary bar, and plot canvas.
  - Exported PNG graphic is completely self-describing for engineering reports without requiring separate chart legends.

- [x] **Task 13.4: Internal Acoustic Accumulation Engine with Mode-Dependent Badging (`SLM` vs. `Calc`):**
  - Implement low-overhead real-time acoustic linear energy integration:
    - Running $L_{\text{eq}}$ via logarithmic energy summation: $L_{\text{eq}} = 10 \log_{10}(\frac{1}{N} \sum 10^{L_i / 10})$.
    - Running $L_{\text{AFmax}}$ and $L_{\text{AFmin}}$ tracking.
    - Running $L_{\text{Cpeak}}$ peak hold.
  - **Dynamic State Badging**:
    - When SLM is in Measuring mode or loaded file: label displays `(SLM)` or certified default without disclaimer.
    - When in App Log without SLM measurement (Live Standby): Total checkboxes activate with `(Calc)` indicator (e.g. `LAeq (Total - Calc)`).
    - Clear educational disclaimer tooltip & settings notice: *"Calculated internally by app from streamed live telemetry. Approximate and provided for guidance only; use SLM measurement mode for official/certified readings."*

- [x] **Task 13.5: Hover Tooltips (Desktop) & Extended Parameters in Settings (Mobile & Desktop):**
  - Desktop: Rich hover tooltips for all parameters showing full acoustic definitions and standards (e.g. `C-A` $\to$ `LCFeq,1s - LAFeq,1s: Low-Frequency Noise Differential (DIN 45680 / ISO 1996)`).
  - Mobile & Settings: Dedicated "Parameter Information & Extended Channels" section in `HistorySettingsDialog` listing detailed long labels, metrology explanations, and optional deselected channels (`LAFmax,1s`, `LAFmin,1s`, `LCFmax,1s`, `LZFmax,1s`, `LAIeq,1s - LAFeq,1s`).

- [x] **Task 13.6: Metrological Mathematics Documentation:**
  - Document all decibel averaging formulas, peak hold algorithms, and differential indices in `docs/ACOUSTIC_PARAMETERS_AND_SLM_KNOWLEDGE_BASE.md`.

- [x] **Task 13.7: Automated Verification & Packaging:**
  - Update `test/time_history_screen_test.dart` and run complete test suite (`flutter test` $\to$ 229+ passing).
  - Compile native Windows release binary (`flutter build windows --release`).

---

## Milestone 14: Time History Pause Gap Disconnection, Dual Total Ribbons (SLM & Calc), and Mobile Collapsible Parameter UX

- [x] **Task 14.1: Pause Gap Disconnected Waveform Segments vs Connected Line:**
  - Plotted waveform traces do not connect line ends across pause periods by default; pause intervals remain completely empty/blank on the canvas.
  - Added `timeHistoryConnectPauseGap` setting (default `false`) with persistence in `SharedPreferences`.
  - Added dedicated configuration toggle in `HistorySettingsDialog` (`Pause & Display` tab): *Keep Blank / Disconnected (Default)* vs. *Connect Line Across Gap*.
  - Handled in `_buildConfiguredSeries` by splitting contiguous points at `isPauseBreak == true` into independent `LineChartBarData` segments.

- [x] **Task 14.2: Strict Acoustic Active-Time Energy Integration over Pauses:**
  - Total active logged duration strictly accumulates over active measurement points: $T_{\text{active}} = N_{\text{samples}} \cdot \Delta t$.
  - Workstation linear energy averaging $L_{\text{eq}} = 10 \log_{10}(\frac{1}{N_{\text{active}}} \sum 10^{L_i / 10})$ strictly integrates active points, guaranteeing that pauses do not distort or dilute cumulative metrics.
  - Added `totalActiveLoggedSeconds` and `energyCount` accessors to `TimeHistoryRingBuffer`.

- [x] **Task 14.3: Dual Total Parameter Ribbons: Total (SLM) vs Total (Calc):**
  - Section 1: **Total (SLM)**: Certified whole-measurement parameters from hardware DSP (`LAeq`, `LCeq`, `LZeq`, `LAFmax`, `LCFmax`, `LZFmax`, `LCpeak`). Default: `LAeq` (dashed red line). Active during SLM measuring mode or loaded project file.
  - Section 2: **Total (Calc)**: Internal workstation/app linear energy integration (`LAeq`, `LCeq`, `LZeq`, `LAFmax`, `LCFmax`, `LZFmax`, `LCpeak`). Default: `LAeq` (dotted violet line). Sourced from real-time ring buffer.
  - **Auto-Coordination**: When SLM measuring begins, `Total (Calc)` automatically unticks so only certified SLM metrics are active by default, while allowing users to manually re-tick both for live visual cross-comparison.

- [x] **Task 14.4: Mobile Collapsible Parameter Summary Card with Outside-Tap Dismiss:**
  - In mobile view ($< 750\text{ px}$), parameter ribbon is collapsed by default into a sleek single-row card displaying active parameter badges (`[SLM: LAeq]`, `[Calc: LAeq]`, `[Live: LAeq,1s]`) with line swatches and a `▾ Edit (N)` button.
  - Touching the card expands the full parameter sets (`Total (SLM)`, `Total (Calc)`, `Live`, `Span`).
  - Tapping the `▲ Collapse` button or tapping anywhere on the chart canvas collapses it back.

- [x] **Task 14.5: Self-Describing Plot Image Capture with Integrated Acoustic Legend:**
  - High-resolution PNG captures via `_chartCaptureKey` include the acoustic summary noise bar, active channel legend with miniature swatches, and the chart canvas.

- [x] **Task 14.6: Automated Verification & Native Release Build:**
  - 232 / 232 unit and widget tests passing cleanly across the entire application (`flutter test`).
  - Native Windows x64 release executable verified (`build/windows/x64/runner/Release/hbkg.exe`).

---

## Milestone 15: History Marker Timeline Synchronization, Non-Occluding Multi-Lane Visuals & Interactive Standalone HTML Reports

- [x] **Task 15.1: Marker Timing & Pre/Post Delay Alignment in App Log Mode:**
  - Synchronized `currentSessionElapsedSeconds` from `AppState` with `MarkerEngine.contextProvider` synchronously at startup.
  - Corrected start and end offset math: markers placed during active logging anchor to current elapsed seconds with `preDelaySeconds` (retroactive buffer) and `postDelaySeconds` (extension buffer).
  - Dynamic real-time extension: active markers automatically stretch from start offset to current session elapsed time on the ribbon.

- [x] **Task 15.2: Multi-Lane Non-Occluding Marker Visualization:**
  - Implemented 4-lane dedicated layout (Lane 4 `M4: Exclude` at top down to Lane 1 `M1: Ambient` at bottom) in both the Flutter time history ribbon and HTML SVG plots.
  - Overlapping markers never collide or occlude each other vertically.
  - Subtle translucent borders and distinct styling preserve full visual clarity.
  - Clear markers options: support double-tap on stop button to reset markers, and prompt to clear markers after saving/exporting.

- [x] **Task 15.3: Interactive Standalone HTML Report Generation:**
  - Standalone, zero-dependency HTML reports for Acoustic Event Markers and Time History Plots.
  - Interactive Dark/Light mode toggle and high-contrast / print-friendly mode toggle.
  - Interactive SVG plot trace toggling with grouped legend sections (`Total (SLM)`, `Total (Calc)`, `Live Waveforms`).
  - Fixed horizontal benchmark reference lines across the chart width: dashed for certified SLM (`Total (SLM)`), dotted for workstation calculation (`Total (Calc)`).
  - Exact dB values dynamically rendered on clickable legend chips.
  - Standardized marker record tables with microsecond/ISO-8601 UTC and local timestamps.
  - Professional footer attribution with HBKG branding, GitHub repository link, and metrological notes.

- [x] **Task 15.4: Test Suite Verification & Portable Windows Release Deployment:**
  - Full automated test suite passing (235+ tests).
  - Native Windows x64 release executable compiled at `build\windows\x64\runner\Release\hbkg.exe`.
  - Up-to-date portable distribution bundle packaged at `dist/HBKG_Studio_v2.0.0_Windows_x64_Portable` and `dist/HBKG_Studio_v2.0.0_Windows_x64_Portable.zip`.

---

## Milestone 16: Field Survey Annotations & Acoustic Observations (ENP / Web-XI OpenAPI & History/Metadata Integration)

- [x] **Task 16.1: Physical SLM Hardware Web-XI OpenAPI Transport Validation:**
  - Verified live dual-endpoint uploads on physical HBK 2255 (`192.168.137.214`): `/WebXi/Applications/SLM/AppData/Attached/<Date>/<Timestamp>` and `/UnAttached`.
  - Confirmed byte-for-byte readback of text notes and XML companion descriptors (`ArrayOfAnnotationMetadata`).
- [x] **Task 16.2: Core Data Architecture & Persistence:**
  - Implemented `AcousticAnnotation` and `AnnotationType` enum (`text`, `voice`, `photo`, `video`) with emojis, colors, and XML/CSV/JSON serialization.
  - Wired `AppState` methods: `addAnnotation`, `updateAnnotationText`, `deleteAnnotation`, `clearAllAnnotations`, `pushAnnotationToSlm`, `pushAllUnsyncedAnnotations`, and SharedPreferences persistence.
- [x] **Task 16.3: Metadata Screen Section (Top of Metadata Tab):**
  - Designed and mounted `FieldAnnotationsCard` at the top of `MetadataEditorScreen` (desktop) and `MobileMetadataView` (mobile).
  - Included summary counters by type, recent 2-3 notes preview, Auto-Push toggle, Push Unsynced button, and `AllAnnotationsDialog` with filtering and search.
  - Added v2.1 placeholder dialogs for Voice, Photo, and Video annotations.
- [x] **Task 16.4: Time History Timeline Pins & Quick Note Action:**
  - Integrated point-in-time annotation pins (`📝 #1`, `#2`) along the exact same horizontal timeline strip as acoustic markers in `_buildMarkerRibbon`.
  - Added interactive tooltips and preview dialog with tap-to-edit capability.
  - Added compact `[+ Note]` button in acoustic markers card and thumb-zone strip for fast event logging during surveys.
- [x] **Task 16.5: Export Center & Acoustic Reporting:**
  - Appended `# --- Field Survey Annotations & Notes ---` block in `TimeHistoryService.saveSessionCsv` comments header.
  - Rendered SVG annotation pins and detailed observation data table in `HtmlReportService` (`generateTimeHistoryPlotHtmlReport` and `generateMarkerHtmlReport`).
- [x] **Task 16.6: Comprehensive Test Coverage & Build Verification:**
  - Created `test/annotations_workflow_test.dart` validating model, AppState, CSV, and HTML report rendering (100% passing).
  - Re-verified all existing tests and re-compiled native Windows binaries.

---

## Milestone 17–18: Multimedia Annotations Polish, Demo Audio Playback Studio & Opus Windows Fix

- [x] **Task 17.1:** Multimedia Annotations (Photo, Video, Voice Recording, Text Notes) with 2-digit naming, H.264 presets, GPS metadata, image preview cache invalidation, and accurate timeline placement.
- [x] **Task 18.1:** Demo Studio custom audio file playlist with reorder handles, shuffle, loop modes (Loop Playlist default), volume/SPL gain control, physical speaker output toggle, and `audio/` sample bundle with CC0/CC-BY attributions.
- [x] **Task 18.2:** Transparent FFmpeg Opus-to-WAV transcoding & caching pipeline on Windows + bundled `ffmpeg.exe` in Windows portable zip (`dist/HBKG_Studio_v2.0.0_Windows_x64_Portable.zip`).
- [x] **Task 18.3:** Compiled universal Android release APK (`dist/HBKG_Studio_v2.0.0_Android_Release.apk`).



