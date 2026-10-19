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
- [ ] **Task 7.1:** Set up Android SDK and compile installable Android APK (`hbkg.apk`).
- [ ] **Task 7.2:** Physical instrument connectivity testing when HBK 2255 hardware is online.
- [ ] **Task 7.3:** Generate Windows desktop installer (Inno Setup / standalone package).
