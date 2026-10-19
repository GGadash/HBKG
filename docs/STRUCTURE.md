# HBKG Studio - Codebase Structure & File Inventory

This document provides a comprehensive structural directory map of HBKG Sound Level Meter Studio.

---

## Root Directory

```text
HBKG/
├── .agent/                    # Agentic workflows and developer guides
├── android/                   # Android native platform runner (SDK 34+)
├── build/                     # Local compilation outputs
├── dist/                      # Packaged release archives
│   ├── HBKG_Studio_v2.0.0_Windows_x64_Portable/     # Unpacked portable distribution folder
│   └── HBKG_Studio_v2.0.0_Windows_x64_Portable.zip # Self-contained portable ZIP archive (14.5 MB)
├── docs/                      # Architectural, metrological, and operational documentation
│   ├── history/               # Historical development task logs and decisions
│   ├── influences/            # Comparative analysis of B&K companion apps
│   ├── mobile_android/        # Android Mobile architecture, UX specs, and blueprints
│   │   ├── 01_ANDROID_MOBILE_REQUIREMENTS_AND_ARCHITECTURE.md
│   │   ├── 02_MOBILE_UX_UI_DESIGN_SPECIFICATION.md
│   │   ├── 03_SCREEN_BY_SCREEN_MOBILE_BLUEPRINTS.md
│   │   ├── 04_ANDROID_IMPLEMENTATION_PLAN_AND_ROADMAP.md
│   │   └── 05_BENCHMARK_ANALYSIS_NOISE_PARTNER_ENVIRO_SLM_WEB.md
│   ├── progress/              # Session milestone logs
│   ├── research/              # Reference acoustic specifications
│   ├── vibe_transfer/         # Comprehensive system blueprints
│   ├── ARCHITECTURE.md        # Technical architectural design
│   ├── DATA_FLOW.md           # Telemetry and state machine diagrams
│   ├── FREQUENCY_ANALYSIS_SPECIFICATION.md # Acoustic rules and histogram spec
│   ├── SECURITY.md            # Security posture and safety boundaries
│   ├── STRUCTURE.md           # This directory structure map
│   └── WIKI.md                # In-depth operator and developer guide
├── lib/                       # Main Flutter / Dart application source code
├── Meas/                      # Raw SLM measurement test fixtures
├── misc/                      # Sample ENP/NP/XLSX project datasets and markers
├── screenshots/               # High-resolution PNG screenshots of all studio views
├── test/                      # Comprehensive unit and integration test suites
├── windows/                   # Windows native runner and C++ entry points
│   └── installer/
│       └── hbkg_setup.iss     # Inno Setup 6 installer compilation script
├── AGENTS.md                  # Permanent agent instructions & engineering rules
├── analysis_options.yaml      # Dart static analysis configuration
├── build_windows.bat          # Windows compilation helper script
├── DISCLAIMER.md              # Legal, acoustic, and metrological disclaimer
├── GEMINI.md                  # Permanent guidelines mirror
├── LICENSE                    # MIT open-source license
├── pubspec.yaml               # Package definition, assets, and dependencies
├── README.md                  # Primary repository guide and showcase
├── SECURITY.md                # Threat model and vulnerability disclosure
└── THIRD_PARTY_NOTICES.md     # Third-party license attributions
```

---

## Library Source Code Layout (`lib/`)

```text
lib/
├── app.dart                   # Root MaterialApp with dark/light themes and routing
├── main.dart                  # Main application entry point (desktop & mobile)
├── screenshot_tour.dart       # Automated 20-screenshot headless tour runner
│
├── core/                      # Core architectural infrastructure
│   ├── app_state.dart         # Global ChangeNotifier state coordinator
│   ├── constants/
│   │   └── app_constants.dart # Brand strings, versioning, network endpoints
│   ├── models/
│   │   ├── acoustic_data.dart            # Multi-weighting spectra and broadband metrics
│   │   ├── acoustic_template_model.dart  # Sound level setup profile configurations
│   │   ├── app_metadata.dart             # Project, site, GPS, and operator metadata
│   │   ├── marker_model.dart             # 4-channel acoustic marker ribbons (ISO 1996)
│   │   ├── saved_octave_measurement.dart # Serialized 1/3-octave measurement model
│   │   ├── slm_file_item.dart            # On-device file catalog model
│   │   └── slm_state.dart                # Hardware state, battery, and measurement status
│   ├── network/
│   │   └── webxi_client.dart  # RESTful HTTP and WebSocket client for Web-XI
│   ├── parsers/
│   │   └── bkc_parser.dart    # Binary BKC parser for on-device spectrum records
│   ├── services/
│   │   ├── file_naming_service.dart     # Formatted file name generation & sanitization
│   │   ├── marker_engine.dart           # Pre-delay/post-delay marker session engine
│   │   ├── storage_service.dart         # Working folder management & persistence
│   │   └── video_encoding_service.dart  # FFmpeg x264/AAC/Opus/FLAC multiplexing
│   ├── simulation/
│   │   └── demo_engine.dart   # Deterministic acoustic generator for offline demo
│   └── utils/
│       └── acoustic_math.dart # Energetic summation, Leq math, and IEC A/C weighting curves
│
├── features/                  # UI Feature Screens & Functional Modules
│   ├── about/
│   │   └── about_dialog.dart            # About Studio, version, author, and legal info
│   ├── charts/
│   │   └── charts_screen.dart           # Historical time-history charts and trends
│   ├── common/
│   │   ├── acoustic_markers_card.dart   # Interactive 4-channel ISO marker panel
│   │   ├── adjustable_split_view.dart   # Resizable side-by-side pane container
│   │   ├── artistic_badges.dart         # Stylized brand badges
│   │   ├── disclaimer_dialog.dart       # First-run modal safety disclaimer
│   │   └── slm_gps_push_card.dart       # GPS satellite lock and Web-XI push widget
│   ├── connection/
│   │   └── connection_screen.dart       # IP configuration, discovery, and ping diagnostics
│   ├── dashboard/
│   │   └── dashboard_screen.dart        # Real-time digital readout, broadband gauges, Leq
│   ├── demo/
│   │   └── demo_studio_screen.dart      # Synthetic acoustic simulation controls
│   ├── export/
│   │   └── export_screen.dart           # Comprehensive CSV, JSON, and XLSX report generator
│   ├── files/
│   │   └── device_files_screen.dart     # Instrument on-device file catalog and downloader
│   ├── frequency/
│   │   ├── frequency_analysis_screen.dart # 1/3-octave multi-weighting analysis screen
│   │   └── widgets/
│   │       └── octave_analysis_report.dart      # Unified 1/3-octave multi-series histograms, custom painter & report table
│   ├── metadata/
│   │   ├── metadata_dialog.dart         # Metadata editor dialog
│   │   └── metadata_screen.dart         # Full-screen project metadata management
│   ├── settings/
│   │   └── settings_screen.dart         # App settings, media defaults, and working folders
│   ├── shell/
│   │   └── main_navigation_shell.dart   # Side navigation rail and master scaffold
│   ├── slm_screen/
│   │   ├── media_recording_dialog.dart  # Unified video/audio encoding settings dialog
│   │   ├── slm_screen_view.dart         # High-FPS remote mirrored display with touch
│   │   └── widgets/
│   │       └── screen_view_controls.dart # Screenshot, video recording, and zoom controls
│   └── table/
│       └── data_table_screen.dart       # Live scrolling tabular acoustic log
│
└── theme/                     # Visual Design System
    ├── app_theme.dart         # Material 3 dark/light ThemeData definitions
    └── hbkg_style.dart        # Acoustic color tokens, ISO palettes, and typography
```
