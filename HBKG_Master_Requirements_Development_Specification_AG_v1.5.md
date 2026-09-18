# HBKG — Master Requirements & Development Specification
## SLM Remote Desktop Studio for Open API of HBK 2255 & B&K 2245, by Gadash

**Document type:** Authoritative master requirements, architecture, development, safety, handoff and delivery specification  
**Specification version:** 1.5  
**Status:** Requirements updated for Cross-Platform (Windows Desktop & Android 11+); implementation awaits user selection of approach  
**Date:** 2026-09-18  
**Primary target instrument:** HBK 2255 Sound Level Meter  
**Compatibility target:** B&K 2245 Sound Level Meter  
**Project owner / creator:** Gadash (Akila DJ)  
**Development assistance:** Google AI tools including Gemini and Antigravity, plus the open-source/third-party tools listed in this document  
**Target platforms:** Windows Desktop (10/11 64-bit) and Android 11+ (API Level 30+)  
**Implementation approach:** Cross-platform architecture (Primary Options: Flutter/Dart [Recommended], .NET 9 MAUI/Avalonia, Tauri 2.0, Python Hybrid) with modular Web-XI backend  
**Current development-stage output:** Runnable cross-platform source application and complete local project/repository; do **not** spend time on store release packaging yet  
**Future final release outputs:** Windows installer EXE + portable ZIP, and Android APK + signed AAB (Google Play / direct install)  
**Proposed licence for original project code:** MIT License, subject to the third-party/HBK licensing cautions below

> **Authority rule:** This v1.5 document updates and supersedes v1.4 for platform scope and technology stack approaches while retaining all core functional, acoustic, and safety requirements. Preserve all non-conflicting requirements. Do not start implementation until the user reviews and confirms the preferred technology stack approach.

---

# Revision Note — v1.5 (Cross-Platform Update: Windows Desktop + Android 11+)

This revision expands the project scope from a Windows-only desktop tool to a **unified cross-platform studio targeting Windows Desktop (10/11) and Android 11 or higher (API Level 30+)**.

Key updates in v1.5:

- **Target Platforms:** Windows Desktop (10/11 64-bit) AND Android 11+ (API 30+);
- **Touch & Mobile Ergonomics:** UI components, virtual buttons, and parameter tiles must support touch interactions (minimum 48x48 dp touch targets) on Android while retaining full mouse/keyboard fidelity on Windows;
- **Orientation & Responsive Layouts:** Responsive layout adapts across phone portrait, tablet landscape, and desktop windowing:
  - Wide screen / tablet landscape: SLM screen with controls on the right side;
  - Tall / narrow / phone portrait: SLM screen with controls stacked below;
- **Android Storage & File Management:** Android 11+ Scoped Storage compliance (saving exports to app sandbox or public `Downloads` directory, integrating Android Share Sheet `ACTION_SEND` alongside Windows desktop file dialogs);
- **Android Networking & Permissions:** Manifest declarations for `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, and `CHANGE_WIFI_MULTICAST_STATE` (for safe local discovery on Wi-Fi);
- **Revised Technology Stack Approaches:** Section 8 updated with 4 cross-platform candidate approaches:
  1. **Flutter (Dart)** — *Recommended for unified UI/60fps vector graphics/Windows+Android*;
  2. **.NET 9 MAUI or Avalonia UI (C#)** — *Enterprise test & measurement standard*;
  3. **Tauri 2.0 (Rust + Web / TypeScript)** — *Ultra-lightweight web-based UI with native Rust core*;
  4. **Python Core + Cross-Platform Shell (Hybrid)** — *Retains Python calculation ecosystem with web/mobile wrapper*.
- **Release Artifacts:** Windows `.exe` / `.zip` plus Android `.apk` / `.aab`.

---

# Revision Note — v1.4

This revision converts the document from a development brief into the **authoritative detailed project requirements and development specification**.

It retains all non-conflicting v1.3 requirements and adds/overrides them with the newest requirements, especially:

- HBK 2255 is available for later testing but is **not currently available**;
- the 2255 has the required **Web-XI/Open Interface licence installed**, and Web-XI was previously confirmed working;
- the most recently known device IP is `192.168.137.178`, but addresses can change and must never be hard-coded;
- development is local-first, with Git used locally from the beginning and GitHub publication later;
- development must be resilient to Gemini/Antigravity token, usage and credit limits;
- every development session must finish with a clearly updated root `PROJECT_STATUS.md` and a dated progress file;
- the project must support clean transfer between home and office PCs;
- a reproducible **handoff archive** workflow is mandatory;
- the present development stage focuses on a runnable Python application; EXE/installer/portable packaging is deferred;
- the final project must still later provide Python source, installer EXE and portable ZIP;
- SLM connection instructions are required both in documentation and inside the application;
- multiple demo/simulation modes are required while the real SLM is unavailable;
- enabling Demo must never automatically start local logging;
- local PC logging must be controlled separately from actual SLM measurement controls;
- the visible data table must have a bounded row count while the disk log retains the complete session;
- SLM screen/control layout must be responsive, with controls at the side on wide screens and below on tall/narrow screens;
- navigation order must place **Dashboard first** and **SLM Screen second**;
- appearance control must use `System | Dark | Light` in that order, defaulting to **Dark**, with a separate adjacent theme selector;
- the default **HBKG Style** should be inspired by the restrained 2255/2245 display aesthetic: dark/neutral base, grey/white information, green measurement/status accent and limited amber/orange emphasis;
- connection UI must support manual IP/hostname, recent devices and safe user-initiated local discovery;
- device discovery must identify Web-XI devices and must not behave like a general-purpose network scanner.

---

# 1. Final Project Name and Branding

## Exact short name

**HBKG**

The exact normal-text spelling and capitalization are mandatory:

```text
HBKG
```

Use **HBKG** in:

- application title text;
- menus;
- settings;
- About text;
- documentation prose;
- README text;
- repository description;
- installer metadata;
- logs;
- diagnostics;
- export metadata;
- accessibility/alt text;
- filenames where a readable product name is needed.

Do not automatically change the normal-text brand to:

```text
HBK-G
H-B&K-G
HBKG
HBK&G
hbkg
```

The first two variants are reserved for **visual/artistic treatment only**.

## Exact full name

> **HBKG - SLM Remote Desktop Studio for Open API of HBK 2255 & B&K 2245, by Gadash**

Use this exact full title in primary descriptive locations such as:

- About dialog/page;
- README header/subtitle;
- documentation title page;
- project website/repository description;
- installer metadata where space permits;
- release pages;
- legal/about references;
- documentation covers;
- splash/about descriptive text.

For compact UI areas, use:

```text
HBKG
```

For slightly more descriptive compact areas, the app may use:

```text
HBKG Remote Studio
```

but **HBKG** remains the official short name.

## Visual identity concept

In visually important places, the brand may be styled in either of these two principal forms:

```text
HBK-G
```

or:

```text
H-B&K-G
```

These are **visual treatments only**.

They exist to make two naming histories visible:

- **HBK-G** highlights the current **HBK** name;
- **H-B&K-G** highlights the historic/legacy **B&K** name within the design.

The actual textual product name remains:

```text
HBKG
```

## Visual treatment 1 — HBK-G

Use:

```text
HBK-G
```

where the visual design should emphasize the current **HBK** identity.

Design guidance:

- keep the dash visually small/subtle;
- let `HBK` read as one strong unit;
- treat `G` as the independent Gadash/project-side element;
- the dash may act as a connector between the instrument/manufacturer side and the project side;
- suitable for app icon treatments, splash screen, main menu/header art, website hero graphics, installer art, release graphics and About-page visual headers.

Possible visual concepts:

- `HBK` bold + small dash + `G`;
- the dash as a network/data link;
- waveform or Web-XI line crossing the dash;
- `G` differentiated slightly by weight/accent.

## Visual treatment 2 — H-B&K-G

Use:

```text
H-B&K-G
```

where the design should deliberately show the historic **B&K** wording.

Design guidance:

- keep both dashes small/subtle;
- make `B&K` clearly legible as the center element;
- `H` and `G` frame the legacy `B&K` wording;
- the ampersand should remain clearly visible;
- suitable for About artwork, website/banner art, release graphics, special branding panels, documentation cover art and optional alternate logo treatments.

Possible concepts:

- `H` + subtle dash + prominent `B&K` + subtle dash + `G`;
- `B&K` as the visual center with modern technical elements around it;
- use a waveform, SLM display, dB scale, microphone, network line or measurement graph motif;
- the two dashes may visually represent links between legacy, current and independent-project identity.

## Important normal-text rule

In text fields, accessibility labels, application metadata and documentation prose, always write:

```text
HBKG
```

Do **not** write:

```text
HBK-G
```

or:

```text
H-B&K-G
```

unless the context is specifically an artistic/logo/display treatment.

## Where visual variants may be used

Use `HBK-G` and/or `H-B&K-G` in:

```text
App icon / logo
Splash screen
About-page background art
About header artwork
Main menu/header artwork
Website hero section
Wiki/repository banner
Installer artwork
Release graphics
Presentation/marketing screenshots
Documentation cover graphics
Optional loading screen
```

Use exact `HBKG` in:

```text
Window title text
Menu labels
Settings
Connection dialogs
Documentation prose
README prose
File metadata
Installer product name
Logs
Diagnostics
Export metadata
Accessibility/alt text
CLI output
Configuration files
About body text
```

## Accessible text / alt text

Even when the image displays:

```text
HBK-G
```

or:

```text
H-B&K-G
```

the accessible text should identify the application as:

```text
HBKG
```

## Trademark / independence rule

The visual treatments may reference the familiar **HBK** and legacy **B&K** letter forms, but the project must remain clearly independent.

Therefore:

- do not trace/copy the official HBK or Brüel & Kjær logo;
- do not reproduce official proprietary logo artwork without permission;
- do not imitate official trade dress so closely that users could assume endorsement;
- do not claim HBKG is an official HBK/B&K product;
- retain the independent-project disclaimer;
- include `by Gadash` and/or the independent-project wording in important descriptive locations;
- make the overall logo composition original.

The design goal is to acknowledge both **HBK** (current name) and **B&K** (legacy name) visually, while keeping **HBKG** unmistakably an independent application.

## Suggested technical identifiers

For package/module/repository identifiers:

```text
hbkg
hbkg-slm-remote-desktop
hbkg-remote-studio
```

Python package/module:

```text
hbkg
```

Executable display/product name:

```text
HBKG
```

Executable filename:

```text
HBKG.exe
```

Suggested release files:

```text
HBKG-Setup-x.y.z-x64.exe
HBKG-x.y.z-win64-portable.zip
```

Suggested full window title:

```text
HBKG - SLM Remote Desktop Studio for Open API of HBK 2255 & B&K 2245, by Gadash
```

Suggested narrow-window title:

```text
HBKG
```
# 2. Product Vision and Development Scope

Build a modern, efficient cross-platform application for **Windows Desktop (10/11 64-bit)** and **Android (Android 11 or higher / API Level 30+)** for compatible **HBK 2255** and **B&K 2245** sound level meters through the documented **HBK/B&K Open Interface / Web-XI**.

The application makes routine field, laboratory, and remote monitoring work easier by combining:

- live SLM screen viewing (with responsive layout: controls beside screen on wide/landscape displays, stacked below on narrow/phone portrait);
- supported remote SLM measurement controls;
- safe settings editing with PC mouse/keyboard input and mobile touch-friendly controls (minimum 48x48 dp targets);
- convenient entry for supported text/numeric settings;
- selectable live acoustic values;
- large-screen desktop dashboard views as well as compact mobile/tablet views;
- parameter tiers, grouping and ordering;
- trend charts and live acoustic gauges (LAF, LAS, LCpeak, Leq, spectrum bars);
- deliberately controlled local logging (independent of physical SLM logging);
- bounded on-screen data tables with complete local storage history (SQLite);
- session management;
- CSV/XLSX/TXT/TSV/JSON/NDJSON/HTML export with Windows file dialogs and Android Share Sheet / Scoped Storage (`Downloads`) support;
- browsing and downloading older files already saved on the SLM;
- screenshots and optional SLM-screen video recording;
- device diagnostics;
- connection and discovery assistance over local Wi-Fi / Ethernet;
- multiple demo/simulation modes (Smooth, Realistic, Event-based) for development and demonstration without an SLM.

The application is a **complementary independent utility**, not a replacement for official HBK Noise Partner / Enviro Noise Partner software.

## Current development scope

For the progressive-development stage, prioritize:

1. a clean local Git repository;
2. a runnable cross-platform codebase and local development setup;
3. demo/simulation modes (Smooth, Realistic, Event-based);
4. UI structure, navigation, and themes (System | Dark | Light, defaulting to Dark + HBKG Style);
5. parameter/dashboard framework and live gauges;
6. local logging controls and bounded data table with SQLite persistence;
7. connection page and Web-XI architecture with safe local network discovery;
8. responsive SLM screen/control layout supporting desktop, tablet landscape, and phone portrait;
9. documentation and robust progress/handoff workflow.

Do **not** spend time now producing store release installers or signed bundles.

## Platform requirements

### Windows Desktop
- Windows 10 (version 1809+) or Windows 11 (64-bit)
- High-DPI display scaling support
- Full mouse, scroll-wheel, and keyboard navigation

### Android Mobile / Tablet
- Android 11 or higher (API Level 30+)
- Scoped Storage compliance
- Android Permissions: `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_MULTICAST_STATE`
- Fluid touch interaction (minimum 48x48 dp touch targets)
- Adaptive layout for both handheld phones (portrait) and rugged field tablets (landscape)

## Future final release outputs

When the application is mature enough, the expected final release family is:

```text
# Windows Desktop
HBKG-Setup-x.y.z-x64.exe                 # Windows installer
HBKG-x.y.z-win64-portable.zip            # Windows portable build

# Android (API 30+)
HBKG-v-x.y.z-universal.apk               # Direct install / sideload Android APK
HBKG-v-x.y.z.aab                         # Android App Bundle (Google Play compatible)
```

The filenames must clearly identify what each file is. Packaging is a later milestone, not a current-development task.

# 3. Hardware Availability, Licence Status and Known-Working Web-XI Reference

## Current hardware situation

An **HBK 2255 is available for later testing**, but it is **not currently available during this development stage**.

Therefore substantial development must proceed using:

- demo/simulation modes;
- captured/sanitized Web-XI fixtures;
- mock device responses;
- previous known-working endpoint behavior.

The code must remain ready for real-device testing when the 2255 is connected again.

## Web-XI licence

The required **Web-XI / Open Interface licence is installed on the HBK 2255**.

Web-XI was previously tested successfully.

## Most recently known device IP

At the time of this v1.4 update, the most recently used address is:

```text
192.168.137.178
```

This address is **temporary/reference-only**.

The 2255 IP can change, so:

- never hard-code it as a production default;
- make the connection address editable;
- store recent successful addresses;
- support hostname/device-name connection where available;
- support safe user-initiated discovery.

An older previously tested address was:

```text
192.168.132.107
```

This history reinforces that IP changes must be expected.

## Previously confirmed Web-XI behavior

### Read SLM state

```powershell
Invoke-RestMethod -Uri "http://<SLM-IP>/webxi/Applications/SLM/State"
```

An observed response was:

```text
Activated
```

### Start/Pause

```powershell
Invoke-RestMethod -Method Put -Uri "http://<SLM-IP>/WebXi/Applications/SLM?Action=StartPause"
```

### Browser display

```text
http://<SLM-IP>/display
```

### LAF

```text
http://<SLM-IP>/webxi/applications/SLM/Outputs/LAF
```

HBK's current example treats LAF as stored in hundredths of a decibel:

```text
displayed LAF = raw value / 100
```

Production code should prefer metadata/capability-aware conversions and a defined parameter catalogue rather than assuming every output uses the same scaling.

## Real-device reconnection checkpoint

When the 2255 becomes available again, do not immediately make instrument-setting changes.

First perform a read-oriented hardware checkpoint:

1. connect manually using the current IP/hostname;
2. confirm `/display`;
3. confirm `/webxi`;
4. confirm device identity/model;
5. confirm state;
6. read output/setup trees;
7. save sanitized fixtures;
8. test live scalar reads;
9. test ScreenImage stream;
10. only then test already-classified safe SLM control actions.

Consequential settings remain subject to the safety/confirmation framework.

# 4. HBK / B&K / Web-XI Background

Target devices:

- **HBK 2255 Sound Level Meter**
- **B&K 2245 Sound Level Meter**

HBK provides an **Open Interface** for these instruments using the HTTP-based **Web-XI** protocol.

The interface is tree-structured with a root such as:

```text
/webxi
```

Important areas may include, depending on model, firmware, installed licence/application, and configuration:

```text
/webxi/device
/webxi/Applications/SLM
/webxi/Applications/SLM/State
/webxi/Applications/SLM/Setup
/webxi/Applications/SLM/Outputs
/webxi/sequences
/webxi/streams
```

Official HBK materials demonstrate:

- HTTP GET;
- HTTP PUT;
- metadata queries;
- recursive queries;
- device information;
- reading setup;
- changing supported setup values;
- measurement actions;
- live parameter outputs;
- streaming;
- timestamps;
- screen-image streaming;
- audio streams where supported;
- spectrum/CPB data where supported;
- network configuration.

---

# 5. Official HBK Development References

## Product/support pages

HBK 2255:

https://www.hbkworld.com/en/products/instruments/handheld/sound-level-meters/type-2255

B&K 2245:

https://www.hbkworld.com/en/products/instruments/handheld/sound-level-meters/type-2245

2245/2255 manuals:

https://cloud.hbkworld.com/en/products/support-resources/support-bksv/downloads/2245-2255-downloads/2245-2255-manuals

2245/2255 software/apps:

https://www.hbkworld.com/en/products/support-resources/support-bksv/downloads/2245-2255-downloads/2245-2255-software

## Official Web-XI / Open Interface repository

https://github.com/hbkworld/Open-Interface-for-Sound-Level-Meter

Relevant documentation currently includes:

```text
Documentation/
  01-SLM WebXi overview.pdf
  02-SLM WebXi license install.pdf
  03-SLM WebXi connectivity.pdf
  04-SLM network interfaces.pdf
  05-SLM WebXi using Postman.pdf
  06-SLM WebXi Python quick start.pdf
  SLM WebXi protocol specification.pdf
  SLM Network storage.pdf
  SLM the desktop apps.pdf
  SLM how to reboot.pdf
```

Relevant examples include:

```text
Python examples/
  01 - Getting device information.py
  02 - Metadata.py
  03 - Setting Parameters.py
  04 - Setup Parameters.py
  05 - ReadLafPerSecond.py
  06 - Leq.py
  07 - Leq Plot.py
  08 - CPB streaming Plot.py
  09 - Multiple sequences.py
  10 - Streaming with timestamps.py
  11 - Set static IP address.py
  12 - Lock Device.py
  13 - Flac stream.py
  14 - mp3 stream.py
  15 - Stream_FastLAF.py
  16 - screen_recorder.py
```

The official screen recorder example demonstrates a `ScreenImage` stream where received data blocks contain complete PNG images, suitable for an integrated low-frame-rate live SLM screen.

---

## v1.4 research notes for connection and appearance

For connection/discovery design:

- the current official HBK 2245 example demonstrates addressing a device by a hostname/device name such as `BK2245-100091`, so hostname should be a first-class connection target;
- HBK's broader LAN-XI Open API materials describe mDNS/Bonjour discovery for LAN-XI modules, but v1.4 must **not assume** the 2245/2255 advertise the same service until verified on target hardware;
- therefore the baseline is manual IP/hostname + recent devices + safe Web-XI-specific local probing, with mDNS added only after real-device verification.

For HBKG Style:

- HBK 2255 product imagery/manual material shows a restrained instrument display with dark/neutral backgrounds, prominent numeric information and green accenting, and the instrument supports Light/Dark display schemes;
- HBKG should use this only as inspiration, not copy manufacturer artwork or exact trade dress.

# 5A. HBK Terminology and Naming Conventions

Use HBK terminology accurately and consistently in code, documentation, Help/About pages, and technical Settings/Connection pages.

## Web-XI / WebXi

For HBK 2255 and B&K 2245, the principal open programming/control interface used by this project is:

> **Web-XI / WebXi Open Interface**

Preferred UI/documentation wording:

```text
Interface: Web-XI Open Interface
Transport: HTTP-based Web-XI + Web-XI streaming
```

Where HBK source code or endpoint naming uses `WebXi`, preserve that form in code/API identifiers. In prose and UI headings, **Web-XI** may be used for readability unless matching an official source title.

## HBK Open Interface / Open API

Suitable descriptive wording:

```text
HBK Open Interface
HBK Web-XI Open Interface
Open API / Open Interface for HBK 2255 & B&K 2245
```

The product title intentionally uses **Open API**, while technical documentation may also use HBK's own **Open Interface / Web-XI** terminology.

## LAN-XI

**LAN-XI** refers to HBK's LAN-XI data-acquisition platform and related API/software ecosystem. It is related HBK technology, but the application must not present the HBK 2255 or B&K 2245 as though they are LAN-XI modules.

LAN-XI terminology should appear only where technically useful, such as:

- developer/background documentation;
- Help -> Technology / Interface Information;
- comparison/reference notes;
- future interoperability information.

## LAN-XI CI / native software terminology

If **LAN-XI CI** or another HBK-native software/interface term is found in verified HBK documentation, native software or the actual instrument environment, document it with its exact official meaning.

Do not invent or guess an expansion.

A technical information panel may show:

```text
Instrument:        HBK 2255 / B&K 2245
Control Interface: Web-XI Open Interface
Connection:        Wi-Fi / Ethernet / USB networking
Native HBK Apps:   Noise Partner / Enviro Noise Partner, where applicable
Related HBK Tech:  LAN-XI / LAN-XI Open API, reference only
```

Suitable locations:

```text
Settings -> Connection -> Interface Information
Help -> Technology / Web-XI Information
About -> Technology
```

Keep the main dashboard simple; LAN-XI background should not clutter routine use.

---

# 6. Independent-Project Positioning

This project must be clearly described as an **independent third-party application**.

It must not imply that it is:

- official HBK software;
- maintained by HBK;
- supported by HBK;
- endorsed by HBK;
- certified by HBK;
- a replacement for official Noise Partner / Enviro Noise Partner software.

Suggested standard disclaimer:

> **This is an independent third-party application for compatible HBK 2255 and B&K 2245 sound level meters using the documented Web-XI/Open Interface. It is not affiliated with, endorsed by, sponsored by, or supported by Hottinger Brüel & Kjær unless explicitly stated. HBK, Brüel & Kjær, B&K, and related product names and trademarks belong to their respective owners.**

Place in:

- About → Legal & Disclaimer;
- README;
- `LEGAL.md`;
- Wiki;
- installer information;
- project website/repository;
- release notes where appropriate.

Do not copy HBK logos, proprietary fonts, screenshots, artwork or trade dress unless permission is verified.

---

# 7. Device Detection, Connection and Compatibility Strategy

Use one device abstraction rather than separate 2245/2255 programs:

```text
WebXiDevice
 ├── connection
 ├── discovery
 ├── identity
 ├── model
 ├── firmware
 ├── capabilities
 ├── setup
 ├── outputs
 ├── sequences
 ├── streams
 ├── actions
 └── safety
```

## Connection methods — required priority order

### 1. Manual IP / hostname — primary and always available

Provide:

```text
IP address / Hostname: [________________________]
```

Example:

```text
192.168.137.178
```

Buttons:

```text
Test
Connect
Save as Recent
```

Never hard-code the current device IP.

### 2. Recent devices

Maintain a local list of recently successful devices containing, where available:

- display name;
- model;
- serial;
- hostname;
- last-known IP;
- last successful time;
- connection type;
- firmware.

Allow:

```text
Reconnect
Edit
Forget
```

### 3. Hostname/device-name connection

HBK's official 2245 example shows connection by device name/hostname, for example:

```text
BK2245-100091
```

and then uses:

```text
http://<deviceName>
```

Therefore hostnames are first-class connection targets.

For 2255 hostname patterns, do not guess. Read/discover the actual hostname when hardware is available and store it.

### 4. Safe local discovery — user initiated

Provide:

```text
Search Local Network
```

This is a **Web-XI device discovery function**, not a general-purpose port scanner.

Recommended sequence:

1. determine active local IPv4 interface/subnet;
2. collect fast candidate addresses from the system neighbor/ARP table where practical;
3. optionally resolve known/recent hostnames;
4. probe candidates with short timeouts for a recognizable Web-XI endpoint such as `/webxi`, then device identity;
5. stop probing a candidate as soon as it is classified;
6. display only positively identified compatible/possible Web-XI devices;
7. provide progress/cancel;
8. rate-limit/concurrency-limit discovery.

Default search should stay within the directly connected private local subnet.

Do not scan arbitrary public ranges.

### 5. mDNS / Bonjour / Zeroconf — investigate, do not assume

HBK's LAN-XI Open API documentation demonstrates mDNS/Bonjour discovery for LAN-XI modules. This is useful background but does not prove identical behavior for 2245/2255.

If real 2245/2255 testing confirms useful mDNS/Bonjour advertising, add it as a faster discovery mechanism, potentially using a lightweight package such as `zeroconf`.

Otherwise do not make it a dependency or rely on it.

## Connection test sequence

For each candidate:

1. establish HTTP connection;
2. request `/webxi`;
3. request device identity;
4. identify model;
5. identify firmware where available;
6. read SLM state;
7. check Open Interface/Web-XI functionality;
8. inspect available setup/output capabilities;
9. populate connection card.

## Compatibility

### HBK 2255

Primary development and validation target.

### B&K 2245

Support overlapping functions where Web-XI confirms support.

Unsupported functions should be hidden or disabled with a clear reason.

## Search results example

```text
Discovered Web-XI Devices
────────────────────────────────────────────────────────
HBK 2255    192.168.137.178    [hostname]    [Connect]
B&K 2245    192.168.137.52     BK2245-...    [Connect]
```

If none are found:

```text
No compatible HBK 2255 / B&K 2245 Web-XI device was found on this local network.

[Try Again] [Enter IP Manually] [How to Connect SLM]
```

# 8. Technology Stack & Cross-Platform Approach Options

To support both **Windows Desktop (10/11 64-bit)** and **Android 11 or higher (API Level 30+)** with high performance, smooth real-time acoustic metering, and a consistent HBKG Style aesthetic, the following four architectural approaches are evaluated.

---

## Approach 1: Flutter (Dart) — [Primary Recommended Option]

A unified, single-codebase reactive framework compiled to native machine code on both Windows and Android.

### Stack components
- **Core language:** Dart 3.x
- **UI & Graphics:** Flutter Engine (C++ Impeller / Skia vector rendering)
- **Networking:** `http` (persistent HTTP/REST sessions) and `web_socket_channel`
- **Local Storage:** SQLite via `drift` or `sqlite3` / `sqflite` (canonical session store)
- **Live Charts & Meters:** `fl_chart`, custom Canvas painters for 60/120 FPS VU gauges, peak indicators, and 1/3-octave spectrum bars
- **File Exports:** `csv`, `excel`, and native platform file handlers (Windows file dialogs + Android 11+ Scoped Storage `Downloads` / Android Share Sheet `ACTION_SEND`)
- **Discovery:** `network_info_plus`, UDP multicast / TCP probing for safe local Web-XI discovery

### Why Flutter is recommended for HBKG
1. **True Unified Codebase:** 95%+ code sharing between Windows Desktop and Android 11+.
2. **Hardware-Accelerated Acoustic Visuals:** Custom sound level meters (instantaneous needles, peak bars, responsive graphs) run at native display refresh rates with low CPU and battery usage on phones/tablets.
3. **Responsive SLM Layout:** Seamless switching between wide/landscape (controls beside virtual SLM screen) and phone portrait (controls stacked below) using `LayoutBuilder`.
4. **Theme Fidelity:** The exact same dark HBKG Style, custom typography, and status accents render identically on desktop and mobile.
5. **Distribution Outputs:**
   - Windows: Single-folder portable ZIP and Inno Setup installer (`.exe`);
   - Android: Standalone `.apk` (sideloading/field tablets) and signed `.aab` (Google Play Store).

---

## Approach 2: .NET 9 MAUI or Avalonia UI (C#)

Enterprise test & measurement standard leveraging Microsoft's modern cross-platform ecosystem.

### Stack components
- **Core language:** C# 12 / .NET 9
- **UI Framework:** **Avalonia UI** (pixel-consistent cross-platform XAML) or **.NET MAUI** (native controls)
- **Networking:** `HttpClient` with connection pooling and `ClientWebSocket`
- **Data Pipelines:** `System.Threading.Channels` for high-throughput, lock-free acoustic data streaming
- **Local Storage:** `Microsoft.Data.Sqlite`
- **Charts:** `ScottPlot` or `LiveCharts2`
- **File Exports:** `ClosedXML` / `CsvHelper`

### Evaluation
- **Pros:** Extremely robust multi-threading and async I/O; industry standard for instrumentation software (HBK and Keysight frequently build Windows tools in .NET); Ahead-Of-Time (AOT) compilation yields fast startup.
- **Cons:** Android UI styling can require more platform-specific tweaks than Flutter; XAML learning curve.

---

## Approach 3: Tauri 2.0 (Rust backend + Modern Web Frontend: React/Svelte/TypeScript)

Combines low-level system performance in Rust with modern web UI flexibility.

### Stack components
- **Backend Core:** Rust (handles Web-XI HTTP/WS transport, SQLite session persistence, mDNS/UDP probing, file I/O)
- **Frontend / UI:** React 19, Svelte 5, or Vue 3 + Tailwind CSS + Lucide icons
- **Runtime Shell:** Windows WebView2 on Windows 10/11; Android System WebView on Android 11+
- **Charts:** `uPlot`, Chart.js, or WebGL-accelerated canvas visualizers
- **Storage:** `rusqlite` or `sqlx`

### Evaluation
- **Pros:** Ultra-lightweight Windows desktop binary (<25 MB); minimal RAM footprint (~50 MB); styling modern responsive instrument layouts with Tailwind CSS is very rapid.
- **Cons:** Multi-language development (Rust for backend logic, TypeScript/HTML/CSS for frontend); requires configuring Rust Android toolchains (cargo-ndk).

---

## Approach 4: Python Backend + Cross-Platform Mobile Shell (Hybrid)

Retains Python for core data processing while serving a responsive UI to desktop and Android.

### Stack components
- **Core Engine:** Python 3.12 (FastAPI, SQLite, openpyxl, Web-XI client)
- **Desktop UI:** `pywebview` or PySide6
- **Android Support:** Progressive Web App (PWA) accessed over local Wi-Fi, or packaged via Capacitor / Chaquopy
- **Evaluation:** While Python matches HBK's sample scripts, packaging Python natively for Android 11+ results in bulky APKs (>80 MB), slow cold boot, and battery drain compared to compiled native targets like Flutter or .NET.

---

## Cross-Platform Technical Comparison

| Feature / Metric | Option 1: Flutter (Dart) | Option 2: .NET 9 / Avalonia (C#) | Option 3: Tauri 2.0 (Rust + Web) | Option 4: Python Hybrid |
| :--- | :--- | :--- | :--- | :--- |
| **Android 11+ Native Quality** | **Outstanding** (First-class) | Very Good | Good (WebView based) | Moderate to Poor |
| **Windows Desktop Quality** | Very Good (Win32 runner) | **Outstanding** (Native Windows) | **Outstanding** (WebView2) | Good (Qt/PySide6) |
| **Acoustic Meters / 60fps Charts** | **Exceptional** (Impeller vector) | Very Good (`ScottPlot`) | Very Good (Canvas/WebGL) | Moderate (`pyqtgraph`) |
| **Code Sharing (Win + Android)** | **~95%** (Single UI & logic) | ~90% | ~90% (Web UI shared) | ~70% |
| **Binary Footprint** | ~35 MB (Win), ~20 MB (APK) | ~45 MB (AOT) | **<25 MB (Win), ~15 MB (APK)** | >100 MB |
| **Touch / Mobile Ergonomics** | **Native touch & gestures** | Good | Good | Clunky |
| **Recommended Decision** | **PRIMARY CHOICE** | Strong Alternative | Strong Lightweight Choice | Desktop-Focused Fallback |

# 9. Architecture

```text
HBK 2255 / B&K 2245
         │
         │ HTTP REST + Web-XI streams
         ▼
┌─────────────────────────────┐
│ Web-XI Transport            │
│ - Session reuse             │
│ - GET / PUT                 │
│ - Metadata                  │
│ - Stream handling           │
│ - Timeouts / reconnect      │
└──────────────┬──────────────┘
               │
┌──────────────▼──────────────┐
│ Device / Capability Layer   │
│ - Model detection           │
│ - Endpoint map              │
│ - Conversion                │
│ - Settings model            │
│ - Actions                   │
│ - Derived parameters        │
│ - Safety classification     │
└───────────┬────┬────────────┘
            │    │
            │    └─────────────────┐
            ▼                      ▼
┌─────────────────────┐   ┌─────────────────────┐
│ Session/Data Layer  │   │ Screen Stream       │
│ SQLite + RAM cache  │   │ ScreenImage PNG     │
└──────────┬──────────┘   └──────────┬──────────┘
           │                         │
           └────────────┬────────────┘
                        ▼
             ┌──────────────────────┐
             │ PySide6 UI           │
             │ Dashboard            │
             │ Screen               │
             │ Controls             │
             │ Settings             │
             │ Tables               │
             │ Charts               │
             │ Export               │
             │ Recorder             │
             └──────────────────────┘
```

### Mandatory rule

Do not scatter Web-XI URLs through GUI widget code.

All instrument communication must go through reusable protocol/device services.

---

# 10. Efficiency, Low Complexity, Low Token/Credit Use and Resume-Friendly Development

The project should minimize:

- duplicate code;
- unnecessary Web-XI calls;
- unnecessary dependencies;
- CPU/RAM use;
- UI refresh load;
- repeated Antigravity rewrites;
- repeated re-reading of the whole project;
- wasted model context/tokens;
- disruption when Gemini/Antigravity usage/credits are reached.

Prefer:

- metadata/schema-driven settings;
- parameter catalogues;
- reusable widgets;
- one generic parameter tile;
- one generic settings editor;
- one export engine;
- one capability-discovery layer;
- persistent HTTP sessions;
- lazy metadata;
- cached capabilities;
- fixtures from sanitized real responses;
- small focused modules;
- type hints;
- concise comments;
- Conventional Commits;
- milestone-based development;
- short self-contained tasks;
- tests that let a new session understand behavior without hardware.

Avoid:

- one widget per parameter;
- separate 2245/2255 implementations;
- continuously querying `/webxi?recursive`;
- per-parameter polling where batching/streaming is better;
- network work on the UI thread;
- unnecessary cloud dependencies;
- giant all-at-once rewrites.

## Resume principle

A future Antigravity/Gemini session must be able to resume work **without relying on chat history**.

The repository itself must explain:

- what is complete;
- what works;
- what is broken;
- current architecture;
- decisions;
- next tasks;
- hardware status;
- tests;
- dependencies;
- how to run the program.

The required continuity files and handoff workflow are defined later.

# 11. Main Application UI and Navigation Order

Default navigation order is a requirement:

```text
1. Dashboard
2. SLM Screen
3. Parameters
4. Data Table / Local Logging
5. Charts
6. Sessions
7. Device Files / Saved Measurements
8. Export
9. Recorder
10. Settings
11. Connection
12. Help / About
```

**SLM Screen must be second, directly after Dashboard.**

Suggested desktop structure:

```text
┌──────────────────────────────────────────────────────────────────────────────┐
│ HBKG   ● Connected / Demo        Device/Source        [System|Dark|Light]  │
│                                                     [HBKG Style ▼]          │
├───────────────┬────────────────────────────────────────┬─────────────────────┤
│ Navigation    │ Main Workspace                         │ Context / Controls  │
│               │                                        │                     │
│ Dashboard     │ Dashboard / Screen / Table / Charts / │ source-specific     │
│ SLM Screen    │ Settings / Export                      │ actions             │
│ Parameters    │                                        │                     │
│ Data Table    │                                        │                     │
│ Charts        │                                        │                     │
│ Sessions      │                                        │                     │
│ Device Files  │                                        │                     │
│ Export        │                                        │                     │
│ Recorder      │                                        │                     │
│ Settings      │                                        │                     │
│ Connection    │                                        │                     │
│ Help          │                                        │                     │
└───────────────┴────────────────────────────────────────┴─────────────────────┘
```

Support:

- resizable/dockable areas where practical;
- compact mode;
- fullscreen;
- optional always-on-top mini display later;
- remembered geometry;
- high-DPI;
- keyboard navigation;
- responsive rearrangement for narrow/tall windows.

## Keep three action groups visually distinct

1. **SLM Device Controls** — commands sent to the physical SLM.
2. **Local Logging Controls** — PC-side log start/pause/stop.
3. **Demo Controls** — simulation source/mode.

Do not combine them into one ambiguous toolbar.

# 12. SLM Screen — Live View, Device Controls and Responsive Layout

This is the second main navigation page.

## Real-device screen

Preferred method:

1. Web-XI `ScreenImage` stream;
2. fallback/open external browser: `http://<SLM-IP>/display`.

## Wide layout

```text
┌─────────────────────────────────────────┬─────────────────────────┐
│                                         │ SLM Device Controls     │
│              SLM SCREEN                 │ [Start / Pause]         │
│                                         │ [Save]                  │
│                                         │ [Marker]                │
│                                         │ [verified actions...]   │
│                                         │ [How to Connect SLM]    │
└─────────────────────────────────────────┴─────────────────────────┘
```

## Tall/narrow/portrait layout

```text
┌──────────────────────────────┐
│          SLM SCREEN          │
│                              │
├──────────────────────────────┤
│ SLM Device Controls          │
│ [Start/Pause] [Save] [...]   │
│ [How to Connect SLM]         │
└──────────────────────────────┘
```

Switch based on available width/aspect ratio rather than monitor identity.

## Screen toolbar

Include:

- Fit;
- 1×;
- 2×;
- 4×;
- custom zoom;
- fullscreen;
- screenshot;
- copy;
- record screen;
- reconnect;
- How to Connect SLM;
- show/hide device controls.

## Interaction limitation

Do not assume arbitrary mouse-click injection into the actual SLM screen.

Unless a supported API for screen events is confirmed, treat the streamed screen as view-only and implement PC control through explicit controls/settings.

## No-device/demo state

When no physical SLM is connected:

- show `No SLM Connected` or `Demo` clearly;
- keep connection help one click away;
- allow simulated screen content if useful;
- never imply demo data came from hardware.

# 13. Actual SLM Measurement Controls

This section covers controls sent to the **physical HBK 2255 / B&K 2245**.

They are distinct from local PC logging controls.

Known previously tested action:

```text
PUT /WebXi/Applications/SLM?Action=StartPause
```

Potential device controls should be added only after verification:

- Start;
- Pause;
- Save;
- marker/event;
- back-erase/exclusion where supported;
- reset where safe;
- audio recording where supported/licensed;
- measurement/project operations;
- other documented actions.

## Placement

- beside SLM screen on wide layouts;
- below SLM screen on narrow/tall layouts;
- optional compact safe subset in a global toolbar.

## Safety

Every device action uses the safety classification system.

Do not present Level 2/3/4 operations as casual buttons.

## Keyboard shortcuts

Only routine safe actions may receive single-key shortcuts.

Possible:

```text
Space            Device Start/Pause
Ctrl+E           Export
Ctrl+K           Command Palette
Ctrl++           Increase dashboard font
Ctrl+-           Decrease dashboard font
Ctrl+0           Auto-fit dashboard font
F5               Refresh/Reconnect
F11              Fullscreen
Ctrl+Shift+R     Start/Stop screen recording
/                Focus parameter search
```

Avoid destructive/high-impact shortcuts.

# 14. Safety / Confirmation System — Critical Requirement

The app must be **more conservative than the physical instrument** for settings and other consequential changes.

Every writable operation must have a safety level.

## Level 0 — Read Only / Harmless

Examples:

- read device information;
- read parameters;
- read settings;
- view screen;
- inspect metadata;
- export;
- copy.

Behavior:

- no confirmation.

## Level 1 — Routine Reversible Action

Examples:

- Start;
- Pause;
- app-only dashboard/layout/theme changes.

Behavior:

- direct action;
- immediate clear status feedback.

Escalate if unsaved data could be lost.

## Level 2 — Consequential SLM Setting Change

Examples:

- measurement time;
- frequency/time weighting;
- percentile settings;
- logging mode;
- audio mode;
- ordinary instrument-side text/numeric setup.

Behavior: **double confirmation**.

### Confirmation 1 — Preview

```text
Setting: Measurement Time
Current: 00:15:00
New:     01:00:00

This changes the SLM configuration.
```

Buttons:

```text
Cancel
Review & Continue
```

### Confirmation 2 — Final

```text
Apply this change to HBK 2255 [device identifier]?
```

Buttons:

```text
Cancel
Apply
```

After applying:

- GET/read back;
- verify;
- show success/failure;
- log old value;
- log new value;
- log timestamp;
- log verification result.

Batch changes must show a complete before→after diff.

## Level 3 — High-Impact Change

Examples:

- network/static IP changes;
- actions likely to disconnect;
- destructive reset/clear operations;
- large configuration batches;
- actions with potential loss of unsaved instrument/session data.

Behavior: **triple confirmation**.

Recommended:

1. impact preview;
2. second confirmation;
3. deliberate final confirmation requiring one of:
   - typing `APPLY`;
   - typing a model/serial fragment;
   - hold-to-confirm.

Example:

```text
Changing the SLM IP can immediately disconnect this application.

Current IP: 192.168.132.107
New IP:     192.168.132.120

Type APPLY to continue:
[____________]
```

Where possible:

- preserve old value;
- provide recovery instructions;
- verify afterwards.

## Level 4 — Blocked / Physical SLM Required

Some operations must be **blocked**, even if Web-XI technically exposes a writable node.

Treat as blocked unless explicitly reviewed later:

- service mode;
- legal-metrology-sensitive values;
- microphone sensitivity/calibration constants;
- calibration database manipulation;
- factory calibration values;
- factory reset;
- firmware update;
- low-level service/engineering settings;
- security/password reset;
- hardware identity/serial settings;
- destructive storage/service operations;
- undocumented engineering/service endpoints;
- anything that could compromise measurement traceability, calibration integrity or recovery.

Behavior:

- do not send the write request;
- disable/hide edit control;
- show:

> **This setting is intentionally blocked in HBKG. For safety and measurement integrity, make this change directly on the physical SLM or through the manufacturer's supported procedure.**

Buttons may include:

```text
Open Help
Show Setting Path
Close
```

No normal-release bypass.

## Unknown writable endpoints

Default to:

> **Level 4 — Blocked**

until explicitly classified.

## Revert / rollback

For Level 2/3:

- retain old value;
- offer Revert when safe;
- never report rollback successful until read-back verifies.

## Core product principle

> **Use the SLM physically for critical, uncertain, metrology-sensitive or service operations.**

---

# 15. Settings Editor

A major feature.

Use normal PC controls:

- checkboxes;
- switches;
- dropdowns;
- numeric editors;
- text fields;
- date/time editors;
- validated network fields.

Use Web-XI metadata where possible to infer:

- type;
- range;
- allowed values;
- units;
- read/write;
- current value.

Mapping:

```text
Boolean       -> checkbox/switch
Enumeration   -> dropdown
Integer       -> numeric editor
Float         -> numeric editor
Duration      -> time editor
Text          -> text field
IP address    -> validated IP field
```

Features:

- search;
- category filters;
- favorites;
- Changed Only;
- Read Only;
- Advanced;
- export settings;
- compare saved/current;
- apply one;
- apply selected;
- apply all changed;
- revert.

All write paths must go through the safety system.

---

# 16. Parameter Catalogue

The app should combine:

1. dynamically discovered Web-XI outputs;
2. built-in semantic definitions;
3. locally derived parameters.

## Tier 1 — Primary

User-requested main parameters:

1. **LAeq**
2. **L50**
3. **L10**
4. **L90**
5. **LCeq − LAeq**
6. **LAIeq − LAFeq**
7. **LAmax**
8. **LCpeak**
9. **LAmin**

Generic labels such as `LAmax` and `LAmin` must map transparently to the actual metric used by the instrument, e.g. LAFmax/LASmax/etc. Never silently mislabel.

## Tier 2 — Supporting

Suggested:

- LAF
- LAS
- LAI
- LAFeq
- LAIeq
- LCeq
- LZeq
- LAFmax
- LASmax
- LAImax
- LAFmin
- LASmin
- LCpeak
- LZpeak
- LAE / SEL
- elapsed measurement time
- state
- overload/under-range
- active weighting
- active percentile definitions
- logging status.

## Tier 3 — Advanced

Suggested:

- L1
- L5
- L95
- L99
- other configured Ln values
- octave spectra
- 1/3-octave spectra
- logged profiles
- fast logging
- FFT/tone-related values where available
- audio state
- trigger state
- GPS/location if exposed
- calibration/status readouts
- battery
- storage
- other diagnostics;
- other discovered outputs.

## Percentiles

Do not assume every Ln is permanently available.

Detect configured percentile slots/definitions and label them correctly.

---

# 17. Derived Parameters

First-class derived metrics:

```text
LCeq − LAeq
LAIeq − LAFeq
```

Example definition:

```json
{
  "id": "LCeq_minus_LAeq",
  "display_name": "LCeq − LAeq",
  "type": "derived",
  "inputs": ["LCeq", "LAeq"],
  "formula": "LCeq - LAeq",
  "unit": "dB",
  "tier": 1
}
```

Rules:

- calculate only with valid/current inputs;
- otherwise show `N/A`;
- formula visible in tooltip/details;
- mark derived values clearly in exports.

---

# 18. Parameter Selection / Ordering

Suggested hierarchy:

```text
★ Tier 1 — Primary
  ☐ LAeq
  ☐ L10
  ☐ L50
  ☐ L90
  ☐ LCeq − LAeq
  ...

Tier 2 — Supporting
  ...

Tier 3 — Advanced
  ...

Spectra
  ...

Device / Status
  ...
```

Features:

- checkbox show/hide;
- search;
- favorites;
- tier/group filter;
- drag/drop;
- Move Up/Down;
- Reset to Recommended;
- saved layout presets;
- decimals;
- show/hide units;
- custom alias;
- optional accent.

---

# 19. Live Parameter Dashboard

Responsive layout.

For one parameter:

```text
                 LAeq
                63.4
                 dB
```

For multiple:

```text
LAeq                  L90
63.4                  48.1
dB                    dB

LCeq − LAeq           LCpeak
7.2                   108.5
dB                    dB
```

## Font controls

```text
[ − ]   Auto Fit   [ + ]
```

Default Auto Fit should maximize readable font size based on:

- available window size;
- selected parameter count;
- label length;
- tier priority;
- units;
- current value width.

Possible default priority scaling:

```text
Tier 1: 1.15×
Tier 2: 1.00×
Tier 3: 0.90×
```

Modes:

- Cards;
- Minimal;
- Large Numbers;
- Compact;
- Table;
- Presentation/Fullscreen.

---

# 20. Charts / Trends

Suggested windows:

- 30 s;
- 1 min;
- 5 min;
- 15 min;
- 1 h;
- custom.

Features:

- choose parameters;
- pause visual update without pausing SLM;
- cursor values;
- auto/manual axis;
- copy chart;
- export PNG;
- export SVG where practical;
- export chart data.

Use ring buffers and avoid unbounded RAM.

---

# 21. Session Data Layer and Local Logging Semantics

Use **SQLite** plus small in-memory buffers.

Suggested model:

```text
session
device
parameters
samples
events
settings_snapshot
settings_changes
screenshots
recordings
exports
notes
```

Store where available:

- session UUID;
- session/project name;
- source type: `DEVICE` or `DEMO`;
- demo mode if applicable;
- device model/serial/firmware;
- connection IP/hostname;
- start/end/timezone;
- active parameters;
- acquisition/log interval;
- settings snapshot;
- app version;
- Web-XI sources;
- formulas;
- events;
- notes.

## Critical rule: viewing is not logging

Live screen/dashboard updates must **not** automatically create historical table rows or write measurement samples to disk.

Local logging begins only when the user explicitly presses:

```text
[● Start Local Log]   [Ⅱ Pause Local Log]   [■ Stop Local Log]
```

These controls belong to the PC/local data layer, not the physical SLM.

## Start Local Log

1. create local session;
2. create canonical local file/database;
3. store source/device/demo metadata;
4. begin appending samples;
5. begin historical Data Table rows;
6. show a clear `LOCAL LOGGING` indicator.

## Pause

Pause stops appending samples/rows while leaving live screen/dashboard/demo visualization running.

## Stop

Stop:

- finalizes metadata;
- flushes buffers;
- stores end time;
- keeps the session available for review/export.

## Source changes while logging

To prevent mixed datasets:

- turning Demo on/off never starts logging;
- if source changes while local logging is active, **pause and prompt**;
- offer:
  - Continue same session and record source-change event;
  - Start new session;
  - Cancel source change.
- recommended default: **Start new session** between Demo and real Device.

## File naming

Examples:

```text
HBKG_LocalLog_2026-09-18_21-43-12_DEMO-REALISTIC.sqlite
HBKG_LocalLog_2026-09-18_21-43-12_HBK2255.sqlite
HBKG_LocalLog_2026-09-18_21-43-12_HBK2255_SN123456.sqlite
```

Sanitize filenames.

## Optional readable mirror

Canonical store: SQLite.

Later optional:

- incremental CSV mirror; or
- automatic CSV export on session stop.

This is not required in the first MVP.

# 22. Data Acquisition, Display and Local Logging Pipeline

Use both REST polling and Web-XI streaming as appropriate.

## REST polling

For slower scalar values where suitable.

Typical default:

```text
1 Hz
```

## Streaming

Prefer for:

- fast levels;
- spectra;
- ScreenImage;
- timestamped streams;
- audio.

## Separate display from storage

```text
Device/Demo Source
      │
      ├──> Live Display Buffer ──> Dashboard / Screen / Charts
      │
      └──> Local Logger Gate ──> SQLite Session ──> Data Table history
```

The Local Logger Gate is controlled only by:

```text
Start Local Log
Pause Local Log
Stop Local Log
```

Turning Demo on/off is not a logging command.

Connecting/disconnecting an SLM is not a logging command.

Starting/pausing the SLM itself does not automatically start/stop PC logging unless a future user-configurable synchronization option is explicitly enabled.

## Decouple rates

```text
source rate             = native / chosen
local database log rate = configured
dashboard repaint       = limited, e.g. 5–10 Hz
table repaint           = e.g. 1–5 Hz
```

Do not repaint every packet if unnecessary.

Disk logging must retain all selected samples even when the UI table drops older visible rows.

# 22B. Demo / Simulation Modes

Because the real 2255 is not currently available, Demo Mode is a required development feature.

Demo must always be visibly marked:

```text
DEMO — SIMULATED DATA
```

## Demo controls

```text
Demo: [Off / On]
Mode: [Smooth / Realistic / Event-Based / Scripted]
Speed: [1×]
Reset Demo
```

Enabling Demo changes the live source only. It **must not** start local logging.

## Mode 1 — Smooth / Sine / Gradual

Purpose:

- UI development;
- predictable movement;
- chart/font/layout testing.

Behavior:

- smooth sinusoidal or gradual base movement;
- coherent parameter relationships;
- no abrupt random jumps by default.

Example concept:

```text
LAeq baseline ~60 dB
slow ±5 dB variation
L90 below LAeq
L10 above LAeq
LCeq modestly above LAeq
```

## Mode 2 — Realistic / Correlated Random

Purpose:

- natural-looking dashboard/table/chart demonstration.

Behavior:

- bounded correlated random process rather than independent random values;
- slow drift + small short-term fluctuation;
- plausible relationships among parameters;
- occasional moderate events;
- optional deterministic seed for reproducible testing.

Do not claim simulation represents a calibrated real environment.

## Mode 3 — Event-Based / Transient

Purpose:

- test peaks, markers, chart scaling and table behavior.

Behavior:

- stable background;
- occasional rising/falling events;
- transient peaks;
- recovery to baseline;
- LCpeak reacts strongly;
- L10/L50/L90 stay coherently ordered.

Possible scenario labels:

```text
Urban Traffic
Industrial Intermittent
Quiet-to-Busy
```

These are simulation labels only.

## Mode 4 — Scripted Test Pattern

Optional but desirable for automated testing:

- fixed known sequence;
- repeatable expected values;
- validates derived parameters/exports.

## Demo screen

A simulated SLM-screen view may be used, but it must be visibly labelled Demo.

## Demo logging

If user explicitly starts Local Log during Demo:

- log normally;
- store `source=DEMO`;
- store demo mode;
- exports/reports indicate simulation.

Turning Demo off during an active demo log follows the source-change prompt defined above.

# 22A. Device Files / Saved Measurements / Download from SLM

Data handling must include not only the current/live session but also **older measurements/files already saved on the connected SLM**.

Create a dedicated page named:

```text
Device Files
```

with an optional alternate label:

```text
Saved Measurements
```

Implementation must first inspect the documented HBK Web-XI/network-storage mechanisms and the actual supported device-file structure. Do not invent file-list or download endpoints.

## Core workflow

1. Query the connected SLM for stored measurements/files/projects.
2. Build a selectable list/table.
3. Allow manual refresh.
4. Allow single or multiple selection.
5. Download selected original/native files to the PC.
6. Show progress and completion status.
7. Verify file size/checksum where the source/API provides enough information.
8. Preserve the original downloaded file unchanged.
9. Optionally import the downloaded item into the local HBKG session library.
10. Where technically supported, offer separate conversion/export into open formats.

## Suggested table columns

Use available metadata such as:

```text
Select
Name / Measurement
Date / Time
Duration
Size
Type / Project
Storage Location
Device
Status
```

Columns must adapt to what the device actually exposes.

## Main controls

```text
Refresh
Select All
Clear Selection
Download Selected
Download All in Project/Folder
Choose Destination
Open Destination Folder
Import to Local Library
Export/Convert
```

## Download options

Support:

- preserve original filename;
- optional device/date prefix;
- overwrite protection;
- duplicate-safe naming;
- choose destination folder;
- remember last destination;
- download one or many files;
- queued downloads;
- cancel current/queued download where safely possible;
- retry failed downloads;
- show per-file and overall progress;
- open destination folder after completion.

## Native-file preservation

Downloaded native SLM files must not be modified in place.

If HBKG can parse/convert them, create separate derived files such as:

```text
CSV
XLSX
TXT / TSV
JSON
HTML report
```

and retain the original file as the source artifact.

## Source categories in the app

Make the distinction clear:

```text
Live / Current Session
    -> data currently being acquired through Web-XI

Local Sessions
    -> older sessions previously logged by HBKG on the PC

Device Files
    -> older files/measurements saved on the HBK 2255 / B&K 2245

Export Center
    -> export/convert live, local or downloaded data into open formats
```

## Device storage browsing

Where supported by Web-XI/network storage, consider:

- folders/projects;
- breadcrumb navigation;
- search/filter;
- date range;
- file type;
- sort by date/name/size;
- download selected;
- download folder/project;
- storage free/used indicator.

## Safety

Downloading/copying is read-only and should normally require no confirmation.

Deletion from the SLM is **not part of the normal download workflow**. If device-file deletion is ever added:

- classify it at least as Level 3;
- use triple confirmation;
- show the exact files that will be deleted;
- default to no deletion;
- never combine “download” and “delete after download” by default.

---

# 23. Export Center — Major Feature

Create a dedicated **Export Center**.

User chooses:

1. source/session;
2. time range;
3. selected parameters;
4. sampling/resolution;
5. format;
6. metadata level;
7. destination;
8. naming pattern.

## Platform-specific export destinations

### Windows Desktop
- Standard OS Save File Dialog;
- Custom output directory picker;
- "Open containing folder" button after export;
- "Copy data to clipboard" shortcut.

### Android 11+ (API 30+)
- **Scoped Storage Compliance:** Save exports directly to the public `Downloads/HBKG/` directory (or app-specific documents storage) without requiring legacy deprecated storage permissions;
- **Android Share Sheet (`ACTION_SEND`):** Instant option to share exported files (CSV, XLSX, PDF/HTML report, ZIP) via email, chat, Bluetooth, or cloud drives (Google Drive, OneDrive);
- "View File" action using standard Android document viewer intent.

---

# 24. CSV Export

Primary interoperability format.

Example:

```text
Timestamp,Elapsed_s,LAeq_dB,L10_dB,L50_dB,L90_dB,LCeq_dB,LCeq_minus_LAeq_dB
2026-09-17T20:20:10.000+05:30,0,63.4,66.0,58.2,48.1,70.6,7.2
```

Options:

- comma/semicolon;
- UTF-8;
- ISO 8601;
- local time/UTC;
- raw/rounded;
- units in header;
- blank / N/A / custom missing marker;
- optional metadata preamble.

---

# 25. XLSX Export

Suggested workbook:

```text
Summary
Time Series
Parameters
Device
Settings
Events
Statistics
Spectra
Export Info
```

## Summary

Include:

- session;
- device;
- serial;
- firmware;
- start/end;
- duration;
- sample count;
- selected parameters;
- notes.

## Time Series

Simple analysis-friendly table.

## Parameters

Include:

```text
Display name
Web-XI source/endpoint
Native/derived
Unit
Scaling/conversion
Formula
Tier
Description
```

## Settings

Settings snapshot and optionally change history.

## Events

Timestamped:

- Start;
- Pause;
- markers;
- settings changes;
- reconnects;
- errors;
- exports.

Keep formatting practical, not ornamental.

---

# 26. TXT / TSV Export

Provide:

- TSV;
- fixed-width human-readable report;
- metadata header;
- selected/current values.

Example:

```text
HBK 2255 Measurement Session
Start: 2026-09-17T20:20:10+05:30

Timestamp                   LAeq      L90       LCpeak
2026-09-17T20:20:10+05:30   63.4      48.1      108.5
```

---

# 27. JSON / NDJSON Export

Structured JSON:

```json
{
  "session": {},
  "device": {},
  "parameters": [],
  "samples": []
}
```

For large sessions use:

**NDJSON / JSON Lines**

one sample per line.

---

# 28. HTML Report

Optional standalone report with:

- session summary;
- device;
- parameter summary;
- settings;
- events;
- selected charts;
- selected screenshots;
- export time;
- app version;
- disclaimer.

Useful for browser viewing without specialist software.

---

# 29. Full Session Package

Future extension:

```text
.slmsession
```

ZIP-based:

```text
manifest.json
session.sqlite
screenshots/
recordings/
notes/
exports/
```

Use for portable backup/transfer/reproducibility.

---

# 30. Snapshot Export

One-click:

- Copy values;
- Copy TSV;
- one-row CSV;
- current dashboard PNG;
- SLM screen PNG;
- text summary.

Example:

```text
HBK 2255
2026-09-17 20:20:10 +05:30
LAeq: 63.4 dB
L90: 48.1 dB
LCeq − LAeq: 7.2 dB
LCpeak: 108.5 dB
```

---

# 31. Export Presets

Examples:

### Quick CSV
Visible parameters + current/full session.

### Analysis XLSX
Workbook with metadata/settings/events.

### Minimal TXT
Human-readable selected values.

### Full Archive
Session package + screenshots + recording references.

### Custom
Named user preset.

---

# 32. In-App Data Table — Bounded Display, Complete Disk Log

The Data Table is a view over locally logged samples.

It must not become an unlimited in-memory spreadsheet.

## Logging gate

Historical rows are appended only when **Local Logging** is active.

If local logging has not been started:

- Dashboard may update;
- SLM Screen may update;
- live chart preview may update;
- historical Data Table does not accumulate measurement records.

This applies to Demo and real Device sources.

## Maximum displayed rows

Provide a configurable maximum.

Recommended default:

```text
999 rows
```

Suggested choices:

```text
100
250
500
999
2000
Custom
```

When the visible limit is exceeded:

- remove the oldest rows from the **UI model only**;
- keep newest N visible;
- do not delete records from SQLite.

Show:

```text
Showing newest 999 rows — complete session remains saved on disk.
```

## Features

- live newest rows;
- freeze table view without pausing logging;
- column selection;
- sort/filter/search;
- copy cells;
- export selection;
- decimals;
- timestamp/elapsed toggle;
- event markers;
- virtualized/paged loading for old sessions;
- Load Earlier Rows.

Use a bounded deque/model for live view and paged DB queries for large historical sessions.

# 33. Acoustic Calculation Caution

Be technically conservative.

Do not apply generic arithmetic to acoustic quantities if the relevant definition requires logarithmic/instrument-specific treatment.

Prefer:

- instrument-provided values;
- documented formulas;
- clearly identified local calculations.

Never imply regulatory/standard compliance solely because the app calculates or displays a metric.

---

# 34. Screen Recording

Desired button:

```text
[● Record SLM Screen]
```

Use Web-XI ScreenImage frames.

## Scale

- Native / 1×
- 2×
- 4×
- Custom.

## FPS

- Auto / source-like;
- 1;
- 2;
- 5;
- 10;
- custom, limited by real incoming frame rate.

Do not fabricate motion detail.

## Encoding

Preferred optional encoder:

**FFmpeg** as an external process/component.

Possible formats, subject to actual FFmpeg build:

- MP4 H.264/AVC;
- MP4 H.265/HEVC;
- other appropriate codecs.

Simple quality:

```text
High
Balanced
Small File
Advanced
```

Advanced:

- CRF/CQ;
- preset;
- FPS;
- scaling;
- codec.

## FFmpeg licensing caution

Do not bundle an arbitrary FFmpeg binary.

FFmpeg licensing depends on build configuration. Builds including components such as libx264/libx265 may have GPL implications.

Preferred approach:

- core recording can save PNG image sequences;
- detect a user-provided/external FFmpeg;
- show FFmpeg version/build;
- bundle only after reviewing exact licence/config;
- record decision in `THIRD_PARTY_NOTICES.md`.

## Audio

Future/optional only when:

- device supports it;
- required instrument licence exists;
- synchronization is reliable.

Possible:

- FLAC;
- Opus;
- AAC/M4A subject to encoder/licence.

If not implemented:

> **Screen recording is planned for a future release.**

Do not fail silently.

---

# 35. Screenshots

Include:

- Save SLM Screen PNG;
- Copy SLM Screen;
- Save Dashboard PNG;
- Save chart;
- timestamp filename;
- optional metadata JSON sidecar.

---

# 36. Appearance, Mode Selector and Color Themes

The UI should look modern and professional while avoiding the generic over-rounded/over-gradient appearance common in AI-generated mockups.

Aim for a restrained instrument/control-software character:

- clear hierarchy;
- compact but not cramped;
- strong numerical legibility;
- functional borders/separators;
- subtle depth;
- limited decorative gradients;
- purposeful accents;
- authentic technical-control feel.

## Appearance mode selector — required

Place a three-state segmented/toggle control in this exact order:

```text
System | Dark | Light
```

Default:

```text
Dark
```

Dark is the middle state.

`System` follows OS appearance.

## Color theme selector — required

Place an adjacent dropdown/list:

```text
Theme: [HBKG Style ▼]
```

Default:

```text
HBKG Style
```

Appearance and color theme are independent.

## HBKG Style — default

Inspired by, but not copied from, the restrained HBK/B&K SLM display aesthetic.

Desired character:

- dark/black primary background in Dark mode;
- white/light-grey primary values;
- medium/dark greys for panels/secondary data;
- green primary measurement/status accent;
- restrained amber/orange for attention/warnings/status;
- limited additional colors;
- strong readable large numbers;
- thin practical graph/grid lines;
- simple professional control surfaces.

Do not copy proprietary artwork or exact trade dress.

## Initial color themes

```text
HBKG Style
Colorful
Blue
Red
Green
```

Optional later:

```text
Amber
Ocean
Emerald
Vivid
Custom
```

Themes should primarily change:

- text/value accent colors;
- chart colors;
- selected/focus accents;
- status accents;
- subtle borders/highlights.

Do not completely redesign layout per theme.

## Colorful

Use several restrained distinct colors without rainbow overload.

## Fonts

Prefer Segoe UI Variable / Segoe UI fallback.

Do not bundle third-party fonts without licence review.

## Accessibility

- keyboard navigation;
- visible focus;
- high DPI;
- sufficient contrast;
- non-color status indicators;
- large display mode;
- reduced animation option.

## Branding art

Normal text is `HBKG`.

Visual/logo areas may use approved:

```text
HBK-G
H-B&K-G
```

treatments from the Branding section.

# 37. Connection Page and In-App "How to Connect SLM" Guidance

The Connection page must support changing IP addresses and users who may not remember the setup.

Show:

```text
Model
Connection status
IP / hostname
Firmware
Serial
Web-XI availability
Screen availability
Visible capabilities
Last connected time
```

## Main connection controls

```text
IP address / Hostname: [________________________]
[Test] [Connect] [Search Local Network] [Recent Devices ▼]
[How to Connect SLM]
```

## How to Connect SLM popup/dialog

This must exist inside the app and be reproduced in docs.

### Quick connection

1. Power on the HBK 2255 or B&K 2245.
2. Ensure the Open Interface/Web-XI licence is available where required.
3. Connect SLM and PC through a supported path:
   - same Wi-Fi network; or
   - supported wired/USB-Ethernet network connection.
4. Find current SLM IP/network information.
5. Enter IP/hostname in HBKG.
6. Click **Test**.
7. If successful, click **Connect**.
8. Optionally verify browser display:
   ```text
   http://<SLM-IP>/display
   ```
9. If IP is unknown, use **Search Local Network**.

### Troubleshooting

Include:

- verify same network/subnet;
- re-check current IP because it can change;
- try hostname/recent device;
- verify Web Server Display when testing `/display`;
- verify Web-XI/Open Interface availability;
- check Windows firewall/network profile only as needed;
- use `ping` only as a basic diagnostic, not proof of Web-XI;
- test `/webxi` directly;
- reconnect after Wi-Fi/network changes.

## Search explanation

Explain that HBKG searches the local network specifically for compatible Web-XI devices and does not intentionally scan arbitrary internet ranges.

## Current-known IP convenience

During local development developers may use:

```text
192.168.137.178
```

as a temporary test value, but never ship it as a hard-coded default.

## Help availability

Expose connection help from:

- Connection page;
- SLM Screen page;
- Help menu;
- first-run wizard;
- Quick Start docs.

# 38. Quick Setup / Quick Start

Include inside app and documentation.

## Run the Python application

Requirement:

```text
Python 3.12+
```

Check:

```powershell
python --version
```

Typical setup:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python .\HBKG.py
```

Alternative:

```powershell
py -3.12 .\HBKG.py
```

## Connect the SLM

1. Power on 2255/2245.
2. Connect PC and SLM through supported local networking.
3. Find current IP/hostname.
4. Optionally verify `http://<SLM-IP>/display`.
5. Open HBKG.
6. Open Connection or **How to Connect SLM**.
7. Enter IP/hostname or use Search Local Network.
8. Test.
9. Connect.
10. HBKG identifies model/capabilities.
11. Open Dashboard.
12. Open SLM Screen for device view/control.
13. Start **Local Log** only if PC-side recording is wanted.
14. Export later from Export Center.

## Use without SLM

1. Launch HBKG.
2. enable Demo;
3. choose Smooth, Realistic, Event-Based or Scripted;
4. inspect Dashboard/SLM Screen/Charts;
5. start Local Log only if demo data should intentionally be saved.

# 39. First-Run Experience

Page 1 — Welcome.

Page 2 — Independent-project disclaimer + Web-XI explanation.

Page 3 — Discover or enter IP.

Page 4 — Test connection + identify model.

Page 5 — Choose recommended dashboard layout.

No mandatory:

- account;
- cloud;
- telemetry;
- registration.

---

# 40. Help / About Menu

Suggested:

```text
Help
 ├── Quick Start
 ├── User Guide
 ├── Connection Guide
 ├── Parameter Guide
 ├── Settings & Safety
 ├── Data Logging & Export
 ├── Screen Recording
 ├── Web-XI Resources
 ├── Wiki
 ├── Discussions
 ├── Report an Issue
 ├── Sponsor / Support
 ├── Licences
 ├── Legal & Disclaimer
 └── About
```

---

# 41. About Dialog

## Description

> Independent Windows remote-control, live-monitoring and data utility for compatible HBK 2255 and B&K 2245 sound level meters using the documented Web-XI/Open Interface.

## Made by

> **Gadash (Akila DJ)**

## Development statement

> **HBKG - SLM Remote Desktop Studio for Open API of HBK 2255 & B&K 2245, by Gadash. Made by Gadash (Akila DJ) using Google AI tools including Gemini and Antigravity, together with Python and open-source software.**

Google AI tools should not become required runtime dependencies unless a future feature explicitly requires them.

## Version block

```text
Version
Build
Commit
Release channel
```

## Project links

Ask the user during repository setup:

```text
GitHub Repository: [TBD — ask user]
Wiki:              [TBD — ask user]
Issues:            [derive from repo]
Discussions:       [TBD — ask user to enable]
Releases:          [derive from repo]
Sponsor/Support:   [TBD — ask user]
```

---

## Visual brand treatment in About

The About page should use the exact text `HBKG` for normal/accessibility text.

Its visual header/background artwork may use either:

```text
HBK-G
```

to emphasize the current **HBK** name, or:

```text
H-B&K-G
```

to emphasize the historic/legacy **B&K** name.

Both treatments should use small/subtle dashes and remain original in style.

The accompanying descriptive text should still state:

> **HBKG - SLM Remote Desktop Studio for Open API of HBK 2255 & B&K 2245, by Gadash**

Include the independent-project statement near the branded artwork so users understand that HBKG is a third-party application by Gadash.

---


---

# 42. Sponsor / Support

Optional friendly panel:

> **Support the project**
>
> If this tool saves you time in the field or lab, you can help keep development moving.

Cards after real URLs are supplied:

```text
♡ Sponsor development
☕ Support with a small contribution
★ Star on GitHub
💬 Join Discussions
🐞 Report a bug
💡 Suggest a feature
```

Do not invent links.

The app remains fully usable without sponsorship.

---

# 43. GitHub Wiki

When repo exists, ask user to enable/confirm Wiki.

Suggested pages:

```text
Home
Quick-Start
Connecting-a-2255-or-2245
Live-Dashboard
Parameter-Guide
Settings-and-Safety
Data-Logging
Exporting-Data
Screen-Recording
Web-XI-Overview
Troubleshooting
FAQ
Development
Architecture
Licensing
Third-Party-Software
Roadmap
```

Prefer `/docs` Markdown as canonical source where practical.

---

# 44. GitHub Discussions

Ask user to enable.

Suggested categories:

```text
Announcements
General
Q&A
Ideas / Feature Requests
Show and Tell
Hardware / Connectivity
Web-XI / API
Data Export
Development
```

Use Issues for reproducible bugs/tasks; Discussions for open-ended conversation.

---

# 45. Documentation Set — Required Files

Markdown is the canonical source.

Required:

```text
README.md
QUICK_START.md
RUN_HBKG.md
USER_GUIDE.md
CONNECTION_GUIDE.md
PARAMETER_GUIDE.md
SETTINGS_AND_SAFETY.md
DEMO_MODE.md
LOCAL_LOGGING.md
DATA_LOGGING_AND_EXPORT.md
DEVICE_FILES.md
SCREEN_RECORDING.md
TROUBLESHOOTING.md
FAQ.md
DEVELOPMENT.md
ARCHITECTURE.md
BUILDING.md
RELEASING.md
CONTRIBUTING.md
CODE_OF_CONDUCT.md
SECURITY.md
PRIVACY.md
LEGAL.md
LICENSE
THIRD_PARTY_NOTICES.md
CHANGELOG.md
ROADMAP.md

PROJECT_STATUS.md
NEXT_TASKS.md
DECISIONS.md
HANDOFF_README.md

docs/
docs/progress/
docs/reference/
handoff/
wiki/
```

## `PROJECT_STATUS.md` — mandatory root file

Must summarize:

- current version/milestone;
- what works;
- what does not work;
- last completed task;
- current branch/commit;
- last tests/results;
- hardware status;
- demo status;
- known issues;
- next recommended task;
- run commands;
- latest handoff archive.

Update at the **end of every development session**.

## `NEXT_TASKS.md`

Short prioritized actionable list.

## `DECISIONS.md`

Record product/architecture decisions so later sessions do not repeatedly reconsider settled matters.

## `docs/progress/SESSION_YYYY-MM-DD_HHMM.md`

Create at the end of each session and retain history.

Include:

- objective;
- starting state;
- work completed;
- files changed;
- tests/results;
- bugs/limitations;
- decisions;
- pending work;
- recommended next step;
- commit ID;
- handoff archive filename.

## `HANDOFF_README.md`

Explain cross-PC restore/resume.

## Optional later generated user formats

- HTML;
- PDF.

Markdown remains the source.

# 46. README Outline

1. title;
2. screenshot;
3. description;
4. supported instruments;
5. main features;
6. Quick Start;
7. downloads;
8. docs;
9. safety;
10. disclaimer;
11. contribution;
12. licence;
13. support links.

---

# 47. Repository / Project Directory Structure

Suggested:

```text
hbkg/
├── HBKG.py
├── src/
│   └── hbkg/
│       ├── app.py
│       ├── core/
│       │   ├── webxi/
│       │   ├── discovery/
│       │   ├── device/
│       │   ├── demo/
│       │   ├── parameters/
│       │   ├── settings/
│       │   ├── safety/
│       │   ├── sessions/
│       │   ├── export/
│       │   └── recording/
│       ├── ui/
│       │   ├── windows/
│       │   ├── pages/
│       │   ├── widgets/
│       │   ├── dialogs/
│       │   └── themes/
│       ├── resources/
│       └── util/
├── data/
│   ├── sessions/
│   └── exports/
├── tests/
│   ├── fixtures/
│   │   ├── 2255/
│   │   └── 2245/
│   ├── unit/
│   └── integration/
├── docs/
│   ├── progress/
│   └── reference/
├── wiki/
├── handoff/
│   └── .gitkeep
├── packaging/
│   ├── pyinstaller/
│   └── windows-installer/
├── scripts/
│   ├── create_handoff.py
│   └── environment_report.py
├── examples/
├── PROJECT_STATUS.md
├── NEXT_TASKS.md
├── DECISIONS.md
├── HANDOFF_README.md
├── README.md
├── QUICK_START.md
├── RUN_HBKG.md
├── LICENSE
├── THIRD_PARTY_NOTICES.md
├── pyproject.toml
├── requirements.txt
├── requirements.lock
├── .gitignore
└── .github/
    ├── workflows/
    ├── ISSUE_TEMPLATE/
    └── PULL_REQUEST_TEMPLATE.md
```

Exclude local/generated data from Git by default:

```text
data/sessions/*
data/exports/*
handoff/*.zip
handoff/*.bundle
*.log
```

Do not put measurement data or large handoff archives into Git history unless explicitly requested.

# 48. Local Git Workflow, Later GitHub Publication and Checkpointing

Use **Git locally from day one**, before GitHub.

This supports:

- resuming after token/credit/session limits;
- undo/recovery;
- home/office movement;
- later publication;
- stable project history.

## Initial local setup

```powershell
git init
git add .
git commit -m "chore: initialize HBKG project"
```

Use Conventional Commits where practical:

```text
feat:
fix:
docs:
refactor:
test:
build:
chore:
```

## Branching

Keep early workflow simple:

```text
main
feature/...   when useful
fix/...       when useful
```

A permanent `develop` branch is optional.

## End-of-session checkpoint

1. run tests/smoke checks;
2. update `PROJECT_STATUS.md`;
3. update `NEXT_TASKS.md`;
4. update `DECISIONS.md` if needed;
5. create dated progress MD;
6. inspect `git status`;
7. commit coherent checkpoint;
8. create handoff package if stopping/moving work.

If incomplete, a clearly named WIP checkpoint is better than leaving important work only on one PC:

```text
chore: checkpoint session YYYY-MM-DD
```

Do not describe unfinished features as complete.

## GitHub later

When the project is somewhat working, **ask the user before publication** and provide exact steps.

Likely:

```powershell
git remote add origin <USER_REPOSITORY_URL>
git branch -M main
git push -u origin main
```

Before first push:

- review `.gitignore`;
- remove secrets/private measurement data;
- verify licences;
- review README/status;
- decide private/public;
- configure Issues/Wiki/Discussions as desired.

Do not invent repository URL.

# 48A. Home ↔ Office PC Handoff and Transfer Package

The project must support reliable movement between the user's **home PC** and **office PC** before GitHub is used.

## Recommended normal method

Use:

1. local Git repository;
2. checkpoint commit;
3. root continuity files;
4. dated session progress file;
5. generated transfer archive.

## Required archive

Provide:

```text
scripts/create_handoff.py
```

that creates, for example:

```text
HBKG-Handoff-2026-09-18_23-10.zip
```

Suggested contents:

```text
HBKG-Handoff-2026-09-18_23-10/
├── HANDOFF_README.md
├── PROJECT_STATUS.md
├── NEXT_TASKS.md
├── DECISIONS.md
├── ENVIRONMENT.txt
├── FILE_MANIFEST_SHA256.txt
├── GIT_INFO.txt
├── HBKG-repository.bundle
├── project_snapshot/
│   └── ... tracked project files ...
└── latest_progress/
    └── SESSION_2026-09-18_2310.md
```

## Git bundle

Create:

```powershell
git bundle create HBKG-repository.bundle --all
```

A bundle preserves Git history/branches without a server and is preferable to copying a raw `.git` folder.

## Project snapshot

Also include a clean working-tree snapshot for easy inspection/emergency recovery.

Exclude:

- `.venv`;
- Python cache;
- large measurement/session logs;
- previous handoff archives;
- secrets/tokens.

## Environment report

Include:

```text
Date/time
OS
Python version
pip version
Git version
current branch
current commit
working-tree status
dependency/lockfile reference
```

No secrets.

## Checksums

Generate SHA-256 manifest for important contents.

## Resume on another PC

### Snapshot method

1. extract archive;
2. open `project_snapshot`;
3. create Python 3.12+ venv;
4. install dependencies;
5. read `PROJECT_STATUS.md`;
6. run `python HBKG.py`.

### Full Git-history method

```powershell
git clone HBKG-repository.bundle HBKG
cd HBKG
```

Preferred policy: commit/checkpoint meaningful work before creating the bundle so snapshot and history match.

## Transfer medium

Archive can be copied using:

- USB/external drive;
- organization-approved cloud storage;
- secure file share.

Avoid actively editing the same Git working directory inside consumer cloud-sync folders on two PCs at the same time.

## Better alternative — optional private GitHub

A private GitHub repository is operationally easier for synchronization:

```text
Home -> push
Office -> pull
```

and can later be made public.

This is optional and not required by v1.4. Even with GitHub, maintain the progress files because they help AI-session continuity.

# 49. Current Delivery and Future Cross-Platform Packaging (Windows & Android)

## Current development stage

Do **not** spend effort now producing production store packages or signed installers.

Immediate deliverable:

```text
Project source code (clean cross-platform repository)
Runnable development build scripts for Windows Desktop
Debug run / APK build scripts for Android 11+
README / Run guide for both platforms
```

Run docs must clearly state platform prerequisites, SDK requirements, and setup commands.

## Future final artifacts

When the core features and hardware connectivity stabilize, the final delivery artifacts are:

### Windows Desktop (10/11 64-bit)
```text
HBKG-Setup-x.y.z-x64.exe         # Inno Setup Windows installer
HBKG-x.y.z-win64-portable.zip    # Standalone portable directory
```

### Android 11+ (API 30+)
```text
HBKG-v-x.y.z-universal.apk       # Universal standalone APK (field sideload / offline install)
HBKG-v-x.y.z.aab                 # Optimized Android App Bundle (Google Play Store distribution)
```

The filenames must clearly identify each distribution target.

## Future packaging direction

- For Windows: Native binary generation + Inno Setup installer script + portable zip packager.
- For Android: Standard Android Gradle build pipeline, minimum SDK 30 (Android 11), target SDK modern (API 34/35), signed with release keystore.

# 50. Application Licence

## Proposed licence for original code

**MIT License**

Suggested copyright:

```text
Copyright (c) 2026 Gadash (Akila DJ)
```

The project owner does not require prominent visible creator credit in forks/modified GUIs beyond licence compliance.

Suggested explanatory wording:

> **No prominent attribution to the creator is required beyond compliance with the MIT licence notice. Visible credit is appreciated but not required.**

MIT still requires preserving the copyright/permission notice in copies/substantial portions.

---

# 51. HBK Licensing Caution

The official HBK repository should be treated as a **reference implementation/documentation source**, not automatically as MIT-licensed reusable code.

At preparation time, do not assume a permissive licence for HBK's example source unless a clear licence/permission is identified.

Therefore:

- do not assume HBK examples are MIT;
- do not copy large source modules without verifying permission;
- do not re-host HBK manuals/protocol PDFs;
- use official documentation for interoperability;
- independently implement the client;
- reuse only code with verified permission/licensing.

Checklist:

```text
[ ] Verify licence/permission before copying any HBK example source.
```

API interoperability does not automatically grant permission to relicense sample code.

---

# 52. Third-Party Tools / Credits / Licences

Create:

```text
THIRD_PARTY_NOTICES.md
```

and in-app **Licences** page.

Verify exact versions before release.

## Python
Role: language/runtime  
Licence: Python Software Foundation terms  
https://www.python.org/

## PySide6 / Qt for Python
Role: GUI  
Licensing: LGPLv3 / GPLv3 / commercial alternatives  
https://doc.qt.io/qtforpython-6/

Preferred open-source release strategy:

- use LGPL route where applicable;
- dynamic Qt libraries;
- required notices;
- avoid static linking in normal release;
- keep packaging compatible with LGPL obligations.

## Requests
Role: HTTP  
Licence: Apache 2.0  
https://requests.readthedocs.io/

## SQLite
Role: local database  
Status: public domain core  
https://www.sqlite.org/

## openpyxl
Role: XLSX export  
Licence: MIT/Expat  
https://openpyxl.readthedocs.io/

## NumPy
Role: optional numeric/stream processing  
Licence: BSD-style  
https://numpy.org/

## pyqtgraph
Role: live charts  
Licence: MIT/X11  
https://pyqtgraph.readthedocs.io/

## Matplotlib — optional
Role: static/report charts  
Licence: project PSF/BSD-compatible terms  
https://matplotlib.org/

## PyInstaller
Role: packaging/build  
Licence: GPLv2 with special exception for packaged applications; some portions under other compatible licences  
https://pyinstaller.org/

## FFmpeg — optional/external
Role: video/audio encoding  
Licence: LGPL/GPL depending on build  
https://ffmpeg.org/

## Google AI / Gemini / Antigravity
Role: development assistance  
Runtime dependency: No, unless later added deliberately.

Credit:

> **Made by Gadash (Akila DJ) using Google AI tools including Gemini and Antigravity.**

Before public release:

1. inventory dependencies;
2. verify exact licences;
3. update third-party notices;
4. include required licence texts;
5. verify Qt redistribution;
6. verify FFmpeg build separately.

---

# 53. Legal Disclaimer

Suggested:

> **Disclaimer:** This software is provided as a convenience tool for compatible instruments. It is not a substitute for the manufacturer's instructions, calibration procedures, certified measurement methods, professional judgement, or applicable legal/regulatory requirements. Users are responsible for verifying instrument configuration, calibration status, measurement validity, data interpretation, and compliance with applicable standards. The software is provided without warranty to the extent permitted by the applicable licence.

Also state:

> Critical calibration, service and metrology-sensitive settings are intentionally not remotely editable. Use the physical instrument and manufacturer-supported procedures for those operations.

---

# 54. Privacy

Default: local-first/offline.

No telemetry by default.

No measurement-data uploads by default.

No cloud requirement.

Document:

- session storage;
- logs;
- recent IPs;
- crash data if added;
- update checks if added.

Consider:

```text
Privacy / Offline Mode
```

---

# 55. Security

- validate IP/hostname;
- use timeouts;
- controlled retries;
- do not execute arbitrary URLs;
- no exposed local server unless required;
- avoid plaintext credentials;
- sanitize filenames;
- prevent path traversal;
- no untrusted plugin loading in MVP;
- warn if model/serial differs from saved profile;
- never auto-write newly discovered settings.

Create `SECURITY.md`.

---

# 56. Diagnostics

Page:

```text
App version
Device model
Serial
Firmware
IP
HTTP/Web-XI state
Last successful request
Last error
Available setup node count
Available output node count
Stream state
Database state
Recorder/FFmpeg state
```

Actions:

- Copy Diagnostics;
- Save TXT;
- Save JSON;
- anonymize IP/serial for bug reports.

---

# 57. Error Handling

Examples:

```text
SLM not reachable
Web-XI unavailable
SLM application unavailable
Parameter not supported
Setting read-only
Write rejected
Connection lost
Screen stream stopped
Database unavailable
Export failed
```

Recovery:

```text
Retry
Reconnect
Open Connection Settings
Copy Details
```

---

# 58. Command Palette

Optional:

```text
Ctrl+K
```

Actions:

```text
Connect Device
Show LAeq
Start Measurement
Open Export
Open Settings
Screenshot
Record Screen
Switch Theme
```

---

# 59. Presets / Workspaces

Save app layouts:

- dashboard;
- parameter selection;
- font scaling;
- chart selection;
- logging rate;
- export preset.

Examples:

```text
Environmental Noise
Community Noise
Industrial Noise
Quick Field Check
Large Display
Statistics
Spectrum
```

Do **not** auto-apply SLM settings from a preset without safety confirmations.

---

# 60. Local App Preferences

Store locally:

- last/recent device;
- theme;
- window geometry;
- dashboard;
- export folder;
- parameter order;
- font preference;
- chart preference.

Use JSON and/or Qt settings.

Keep app settings separate from SLM settings.

---

# 61. Testing Strategy

## Unit tests

Test:

- URL construction;
- value scaling;
- derived parameters;
- safety classification;
- export formatting;
- timestamps/timezones;
- capability parsing;
- demo relationships;
- bounded Data Table behavior;
- logger Start/Pause/Stop;
- source-change behavior;
- connection candidate classification.

## Fixtures

Create sanitized real-response fixtures when 2255 is available:

```text
tests/fixtures/2255/
tests/fixtures/2245/
```

Fixtures should allow future development without repeated hardware access.

## Demo tests

Use deterministic seeds/patterns.

Validate:

- intended L90 ≤ L50 ≤ L10 relationships;
- derived values;
- event peaks;
- logging gate;
- no logging merely because Demo is enabled;
- max-row behavior.

## Hardware integration

Run separately when 2255 is available.

Tag:

```text
@hardware
@writes_device
```

Never auto-run write tests in CI.

Never write blocked critical settings.

## Hardware unavailable behavior

App must start/use Demo without an SLM.

No hardware is a normal supported state, not an application crash.

# 62. CI / GitHub Actions

Safe CI:

- lint;
- format;
- unit tests;
- build;
- licence inventory;
- documentation link checks.

Do not attempt private-LAN SLM access from CI.

---

# 63. Development Roadmap

## Phase 0 — Confirm v1.4 / Initialize Local Project

- user reviews/confirms v1.4;
- initialize local Git;
- create structure;
- create continuity/handoff files;
- create Python 3.12+ environment;
- create `HBKG.py`;
- basic shell UI.

## Phase 1 — Demo-First UI Foundation

Because 2255 is not currently available:

- Dashboard;
- SLM Screen second;
- appearance selector;
- HBKG Style and color themes;
- Demo badge/source;
- Smooth demo;
- Realistic demo;
- Event-Based demo;
- responsive layout.

## Phase 2 — Local Logging / Data Table

- Start/Pause/Stop Local Log;
- SQLite session;
- timestamped naming;
- source metadata;
- default 999 visible rows;
- complete disk retention;
- basic table;
- CSV/TXT/JSON export.

## Phase 3 — Connection Architecture

- manual IP/hostname;
- Test/Connect;
- recent devices;
- safe local discovery;
- How-to-Connect popup/docs;
- mocked Web-XI transport.

## Phase 4 — Parameter Framework

- tiers;
- derived values;
- ordering;
- Auto Fit;
- charts;
- capability mapping.

## Phase 5 — Real 2255 Read-Only Hardware Checkpoint

When hardware is available:

- current IP;
- `/display`;
- `/webxi`;
- identity/state;
- output/setup reads;
- fixtures;
- LAF;
- ScreenImage;
- discovery/hostname refinement.

## Phase 6 — Safe SLM Controls

- Start/Pause;
- verified Level 1 actions;
- safety UI/read-back.

## Phase 7 — Export / Device Files

- XLSX;
- HTML;
- Device Files browsing/download;
- presets.

## Phase 8 — Settings

- metadata-driven editor;
- safety classes;
- double/triple confirmations;
- Level 4 blocking.

## Phase 9 — Recorder

- ScreenImage capture;
- PNG sequence;
- optional FFmpeg/audio.

## Phase 10 — 2245 Validation

- real/community validation;
- compatibility fixes.

## Phase 11 — Packaging / GitHub Release

Only after Python app is stable:

- GitHub publication;
- documentation polish;
- licence audit;
- installer;
- portable ZIP;
- checksums;
- release workflow.

## Phase 12 — 1.0

- stable hardware-tested release;
- safety audit;
- documentation;
- source/installer/portable;
- project infrastructure.

# 64. Future Features — Do Not Delay MVP

Possible:

- multiple SLMs;
- optional remote web dashboard;
- richer discovery;
- session comparison;
- report designer;
- map/GPS;
- plugin system;
- regulatory templates;
- cloud sync;
- VPN/remote operation.

---

# 65. Antigravity / AI Development Instructions

The project must survive:

- chat/session changes;
- context limits;
- usage/credit limits;
- moving between home/office PCs.

## Authoritative session-start reading order

1. `PROJECT_STATUS.md`
2. `NEXT_TASKS.md`
3. `DECISIONS.md`
4. relevant section of this Master Requirements specification
5. recent progress file only if needed
6. source/tests relevant to current task

Do not re-ingest the entire project for every small task.

## Session-start protocol

1. inspect `git status`;
2. inspect latest commits;
3. read `PROJECT_STATUS.md`;
4. read `NEXT_TASKS.md`;
5. confirm specific task;
6. run smallest relevant tests;
7. continue.

## Session-end protocol — mandatory

1. save code;
2. run relevant tests/smoke checks;
3. update `PROJECT_STATUS.md`;
4. update `NEXT_TASKS.md`;
5. update `DECISIONS.md` if needed;
6. create/update dated `docs/progress/SESSION_YYYY-MM-DD_HHMM.md`;
7. ensure changes are tracked;
8. make Git checkpoint commit;
9. create handoff package if work may resume elsewhere;
10. record handoff filename in `PROJECT_STATUS.md`.

## Development behavior

Antigravity should:

1. use small commits;
2. build protocol/data layers before excess polish;
3. avoid guessed Web-XI endpoints;
4. use Demo/fixtures while hardware unavailable;
5. ask for real-device output only when needed;
6. never change critical settings merely to test;
7. classify every write operation;
8. reuse generic components;
9. keep dependencies modest;
10. update docs with features;
11. maintain changelog/notices;
12. defer installer/portable packaging now;
13. keep later packaging easy.

## Token/credit resilience

For large tasks, split into milestones and update status after each milestone.

If usage may end before completion:

- stop at a coherent point;
- avoid beginning a broad rewrite;
- leave code runnable when possible;
- update status honestly;
- checkpoint commit;
- create handoff info.

The repository, not chat memory, is the continuity source.

# 65A. Progress Files — Required Templates

## `PROJECT_STATUS.md`

Recommended structure:

```markdown
# HBKG Project Status

Last updated:
Specification:
Current milestone:
Current branch:
Current commit:

## Current State
## Working Features
## Partially Working
## Not Yet Implemented
## Known Issues
## Hardware Status
## Demo Status
## Tests Last Run
## Important Decisions
## Next Recommended Task
## Run Commands
## Latest Handoff Archive
```

Keep concise enough to read at every session start.

## Dated session record

Example:

```text
docs/progress/SESSION_2026-09-18_2310.md
```

Template:

```markdown
# HBKG Development Session — YYYY-MM-DD HH:MM

## Objective
## Starting State
## Work Completed
## Files Added/Changed
## Tests / Results
## Bugs / Limitations
## Decisions
## Pending Work
## Recommended Next Step
## Git Commit
## Handoff Archive
```

## `NEXT_TASKS.md`

Short ordered task list with blocked items clearly marked.

## `DECISIONS.md`

Append decision records:

```markdown
## YYYY-MM-DD — Decision title
Decision:
Reason:
Alternatives considered:
Impact:
```

These are project deliverables, not temporary chat notes.

# 66. Questions / Decisions to Confirm Before Development Starts

Branding is settled:

> **HBKG - SLM Remote Desktop Studio for Open API of HBK 2255 & B&K 2245, by Gadash**

Please confirm the following before or early in implementation.

## Q0 — Cross-Platform Technology Stack Choice (Windows Desktop + Android 11+)

The project requires simultaneous support for **Windows Desktop (10/11 64-bit)** and **Android 11 or higher (API Level 30+)**.

The proposed candidate approaches are:
1. **Flutter (Dart) — [PRIMARY RECOMMENDATION]:**
   - Single unified codebase (~95% code sharing);
   - Built-in hardware-accelerated 60/120 FPS vector graphics for acoustic gauges, VU meters, and spectrum plots;
   - Fluid touch ergonomics on Android + full mouse/keyboard fidelity on Windows;
   - Standard SQLite persistence and native HTTP/WebSocket streaming;
   - Clean packaging: Windows installer/portable ZIP + Android standalone APK / signed AAB.
2. **.NET 9 MAUI or Avalonia UI (C#):**
   - High-throughput asynchronous channels and ScottPlot / LiveCharts2;
   - Battle-tested enterprise test & measurement standard;
   - Compiles to native Windows WinUI/WPF and Android API 30+.
3. **Tauri 2.0 (Rust + React/Svelte/TypeScript):**
   - Ultra-small Windows binary (<25 MB) and low RAM footprint;
   - Rust core for Web-XI transport and SQLite;
   - WebView2 on Windows and Android WebView on Android 11+.
4. **Python Backend + Cross-Platform Shell (Hybrid):**
   - Retains Python calculation libraries, but Android packaging is bulky and less touch-optimized.

Confirm your preferred approach (Flutter recommended).

## Q1 — Local logging file strategy

Recommended:

- canonical SQLite file while logging;
- CSV/XLSX/TXT/JSON exports afterward;
- optional CSV live mirror later.

Confirm whether acceptable.

## Q2 — Source change while logging

Recommended:

When switching Demo ↔ real Device while a local log is active:

- automatically pause;
- ask whether to start a new session;
- recommend a new session.

Confirm.

## Q3 — Local network search scope

Recommended:

- user-initiated only;
- directly connected private IPv4 subnet;
- short timeouts;
- Web-XI-specific probing;
- cancel button;
- no arbitrary/public scans.

Confirm.

## Q4 — Cross-PC transfer

Recommended before GitHub:

- local Git;
- checkpoint commit;
- `PROJECT_STATUS.md`;
- dated progress MD;
- generated handoff ZIP with Git bundle + clean snapshot + environment info + checksums.

Confirm whether home ↔ office transfer is usually by USB/external drive, cloud storage, or another method. The handoff archive supports any of these.

## Q5 — Optional private GitHub earlier

A technically simpler alternative is to create a **private GitHub repository** after the first working milestone, synchronize home/office through Git, and make it public later.

Confirm whether the project should stay completely local until later, or whether this optional approach can be considered.

## Q6 — HBKG Style

Proposed default:

- Dark appearance;
- restrained dark/black base;
- grey/white text;
- green measurement/status accent;
- limited amber/orange attention accent;
- authentic technical-instrument feel rather than generic AI-style cards/gradients.

Confirm.

## GitHub details — ask later

When publication is ready, ask for:

```text
GitHub repository URL / owner/name
Private or public
Wiki enabled?
Discussions enabled?
Sponsor/support URLs
Preferred issue/contact method
```

Do not invent values.

# 67. Acceptance Criteria — Cross-Platform Development Milestone (Windows + Android 11+)

Before the initial cross-platform stage is considered successful, it should:

- run cleanly on **Windows Desktop (10/11 64-bit)**;
- build and run in debug/preview mode on **Android 11+ (API Level 30+)** (physical device or emulator);
- provide touch-friendly controls (minimum 48x48 dp) on Android and full mouse/keyboard support on Windows;
- include README/Run instructions for both desktop and Android development environments;
- start without a connected SLM;
- provide Demo mode with all three profiles: Smooth, Realistic, and Event-Based;
- clearly label simulated data;
- show Dashboard first;
- show SLM Screen second;
- provide `System | Dark | Light` in that order;
- default to Dark appearance;
- provide adjacent theme selector defaulting to **HBKG Style**;
- include Colorful/Blue/Red/Green themes;
- show live values without automatically starting local logging;
- provide independent Start/Pause/Stop Local Log controls;
- create timestamped local session file (SQLite);
- keep all logged rows on disk while bounding live table view to 999 rows;
- separate physical SLM controls from local log controls;
- provide responsive SLM screen layout (controls beside screen on desktop/tablet landscape; controls stacked below on phone portrait);
- provide manual IP/hostname connection with Test/Connect;
- provide Recent Devices history;
- provide safe user-initiated local network Web-XI discovery;
- provide in-app "How to Connect SLM" guidance;
- support Android 11+ Scoped Storage (exports to `Downloads/HBKG/`) and Android Share Sheet;
- be architected to connect the physical HBK 2255 / B&K 2245 later without redesign;
- include root `PROJECT_STATUS.md`;
- include `NEXT_TASKS.md`;
- include `DECISIONS.md`;
- include dated progress workflow;
- include handoff/archive workflow;
- keep production store packaging deferred.

Future final release criteria still include installer EXE and portable ZIP after stabilization/hardware testing.

# 68. Success Criteria

A user should be able to:

- connect a compatible 2255/2245;
- see what it is doing;
- monitor important parameters clearly;
- control safe operations;
- edit ordinary supported settings with mouse/keyboard;
- avoid accidental critical changes;
- log measurements;
- view tables/charts;
- export clean data;
- document a session;
- save screenshots;
- optionally record screen;
- work locally/offline;
- understand what comes from the SLM versus what is derived locally.

---

# 69. Product Principle

> **More convenient than the physical SLM for routine work, but more conservative than the physical SLM for critical changes.**

Read broadly.  
Display clearly.  
Export openly.  
Confirm consequential writes.  
Double/triple-confirm high-impact changes.  
Block critical changes and direct the user to the physical SLM.

---

# 70. Immediate Next Step — Review and Confirm v1.4

Do **not** begin implementation yet.

The user should review v1.4 and answer/confirm the questions in Section 66.

After confirmation:

1. create the local Git repository;
2. create root continuity files;
3. create Python 3.12+ environment;
4. create `HBKG.py`;
5. create basic PySide6 shell;
6. implement navigation order;
7. implement Dark + HBKG Style;
8. implement Demo modes;
9. implement Local Logging/Data Table semantics;
10. implement connection UI/How-to-Connect;
11. create tests;
12. update `PROJECT_STATUS.md`;
13. create first session progress record and handoff archive.

Only after a stable local Python milestone should GitHub publication be prepared.

