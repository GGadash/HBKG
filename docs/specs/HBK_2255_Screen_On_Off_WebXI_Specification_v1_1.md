# HBK 2255 Screen On / Screen Off Controls — Web-XI Integration Specification

**Version:** 1.1 (clarified independent display controls and firmware compatibility)  
**Date:** 1 November 2026  
**Target:** HBK 2255 sound level meter; adaptable to B&K 2245 only after verification  
**Application:** Custom Dart/Flutter sound-level-meter application using HBK Open Interface (BZ-7400) / Web-XI  
**Feature scope:** Exactly two **new**, separately exposed commands: **Screen Off** and **Screen On**. They control only the *instrument's physical display*, not the app screen or the SLM's main power state.  
**User's current SLM:** Firmware **1.3.0.478**, variant **FW-2255-000** (reference/test baseline only, **not** a required version).  
**Independence:** The custom app's **existing Find/Locate SLM button already works** and is *outside the scope* of these new buttons. Its code and behavior must not be changed or reused.  
**Technical status:** Partially verified. Manufacturer documentation confirms display power-management settings and Web-XI remote control, but an immediate, public display-sleep/wake API command **has not been verified** in the publicly accessible references inspected. **Do not invent an API endpoint.**

> **Developer instruction:** Implement the two new physical-display-only commands, without touching, calling, deriving from, depending on, or changing the existing Find/Locate feature. Preserve measurement control and remote-session behavior. Treat requirements as firm, reported observations as testable, and proposed API ideas as unverified until checked against HBK documentation and actual instruments. **Do not restrict support to firmware 1.3.0.478.**

---

### Changes in v1.1 (relative to v1.0)

- Confirmed that the existing **Find/Locate SLM** feature is already implemented in the **custom application**, with a different purpose; it is **not** to be reused or changed.
- Specified **two independent, display-only actions**, with separate capabilities and no Locate/Identify route, effect or dependency.
- Recorded installed firmware **1.3.0.478**, variant **FW-2255-000** for initial hardware testing.
- Required **version-tolerant, capability-based support**, rather than hardcoding one firmware; documented limitations where a firmware lacks the necessary supported operations.
- Added independence and cross-version regression tests.

---

## 1. Purpose and intended behavior

Add two independent, clearly labelled buttons to the custom app:

1. **Screen Off** — promptly make the *physical SLM display* black/inactive, ideally by entering the same low-power display state that the instrument reaches after its normal inactivity timeout. The SLM itself must remain powered on, connected, and operational.
2. **Screen On** — promptly illuminate the physical SLM display with its ordinary current screen content, at its already configured brightness and colour scheme. It must **not** operate the SLM's location/identify/find feature, intentionally flash the indicator light ring, switch temporarily to a high-brightness light screen, or trigger any measurement/menu action.

The two buttons are **not** power-on/power-off buttons for the instrument. They must not perform a measurement start, pause, stop, reset, menu open, menu close, or shutdown as a side effect.

### 1.1 Strict separation from the existing Find/Locate feature

The custom application **already contains a functioning Find/Locate SLM control**. The user described it **only to explain what the new Screen On button must *not* do**. Find/Locate is intended to help someone physically locate the SLM (for example, in a dark room); it may brightly illuminate the screen and light ring and show a high-visibility screen state. **That behavior is entirely different from simple local display illumination.**

**Mandatory requirements:**

- **Retain the existing Find/Locate button unchanged**, including its current implementation and behavior.
- **Do not call the Find/Locate operation** from Screen On or Screen Off; do not share its action handler, command path, internal request, UI state, or fallback route.
- **Do not inspect or reverse-engineer Find/Locate as a required implementation step.** It is an example of an unwanted effect, not an implementation clue or dependency.
- The Screen On button should only make the currently selected physical SLM display visible, in its **normal currently configured brightness and colour scheme**, without a temporary maximum-brightness/locate presentation or an intentional light-ring identification effect.
- Screen Off should only place the physical display into the same kind of blank/sleep state reached by normal auto-off, without affecting the instrument or the Find/Locate function.
- Existing Start, Pause, Stop and other remote app buttons continue doing **their own normal actions**, including while the physical LCD is off, without first waking it merely because a remote action occurred.

### 1.2 User-observed behavior to preserve

**Essential independence:** Even while the physical SLM screen is off, the custom app's normal remote controls (for example, Start, Pause, Stop, Reset, menus and settings where available) must continue performing their own documented actions **without waking the physical display just because the remote action occurred**. All network/Web-XI sessions and measurement/data streaming must continue as usual.

The following are **user observations**, not verified public Web-XI contracts:

- When the physical display times out, it becomes dark/off while the SLM continues operating.
- Pressing a **physical** key on the SLM (e.g. Menu, Start/Pause or Stop) while its display is asleep wakes the display first, apparently **consuming the first key press without executing the key's ordinary function**. Later presses perform normal actions.
- Using buttons in the custom **remote app**, by contrast, should still execute the requested action while the SLM screen stays off; that behavior is intentional and must be maintained.
- The already implemented **Find/Locate SLM** button in the custom application is intended for *locating* the device and can make it conspicuous (including bright display and ring behavior). It is mentioned solely as a **negative comparison**. The new display-only buttons must remain unrelated and must not imitate it.
- With some vendor mobile-app usage, including the user's experience with **Enviro Noise Partner (ENP) for iOS**, the SLM screen seems to turn off within seconds rather than after its ordinary multi-minute delay. This is an important investigatory clue, **not proof of a publicly documented screen-off endpoint**.

### 1.3 Explicit non-goals

No SLM shutdown or reboot; no camera/display mirroring substitution; no changes to the phone's screen; no fake black overlay in Flutter; no changing the system light/dark theme as a way to simulate OFF; no LED blinking for routine Screen On; no modifying the measurement state; no physical modification of the instrument; no undocumented system/service commands in production without manufacturer approval; and **no edits to the pre-existing Find/Locate feature**.

---

## 2. Instrument baseline and manufacturer documentation

### 2.1 Instrument information and cross-version requirement

| Item | Provided / required value | How developers should use it |
|---|---|---|
| Instrument model | **HBK 2255** | Primary target instrument |
| User's installed firmware version | **1.3.0.478** | First hardware-test baseline; **not** a hardcoded minimum or exact-match prerequisite |
| User's firmware variant | **FW-2255-000** | Initial test variant; the HBK instruction manual identifies it as the **general type-approved firmware** [R1] |
| Other firmware builds / variants | Must be considered wherever compatible Web-XI capabilities exist | Detect available operations and test representative configurations; never assume one firmware build's behavior applies to all |
| Open Interface licence | Not specified by user | Check actual instrument/permission capabilities; do not infer from firmware string alone |

**Cross-version design objective:** Both new buttons must be **firmware-version independent at the application-code level**. Use supported and verified Web-XI operations, capability discovery, and feature-level graceful degradation; **do not hardcode `1.3.0.478` or `FW-2255-000` as a condition for the buttons to work**. If no capability-discovery endpoint exists, use a documented protocol-compatibility strategy, safe probes, and validated device-family rules. Separate *Screen On* and *Screen Off* availability: one may work even if the other does not.

**Honest compatibility boundary:** The application should support older/newer firmware versions **whenever the instrument exposes a compatible, verified display-control capability**, including firmware variants where permitted. No engineer can guarantee that an unsupported firmware version or future firmware change exposes a non-existent operation. Where an operation cannot be verified, show **Unsupported / Not available on this device** rather than silently triggering another feature.


### 2.2 Established capabilities

| Topic | Documented fact | Relevance | Source |
|---|---|---|---|
| Native display timeout | `System settings > Power management > Switch off screen after` provides automatic sleep following physical-button inactivity. A current user guide lists **Never, 2, 5, or 10 minutes**. The instrument continues measuring while its screen is off. | Confirms hardware supports a display-off state independent of measurement. **Not** an instant-off API. | [R1], [R2] |
| Separate instrument shutdown | `Shut down after` is a distinct power-management setting. | Must never confuse display-off with instrument-off. | [R1], [R2] |
| Display brightness/theme | `Display settings > Screen brightness`, `Light ring brightness`, and `Colour scheme (Light/Dark)` are separate settings. A user guide describes **six screen-brightness levels**. | Screen On must leave these unchanged; changing brightness alone may not equal wake/sleep. | [R1], [R3] |
| Web-XI remote interface | HBK's Open Interface uses REST/JSON over HTTP(S) and WebSocket streaming; can control instrument features and receive status/results over Wi-Fi, Ethernet and USB network connections. | Preferred supported integration surface. Actual command paths and permissions must be confirmed. | [R4], [R5] |
| Web server display | Enable `System settings > Network settings > Web server display`; the SLM hosts a browser interface at `http(s)://<instrument-address>/display` according to network configuration. It mirrors the GUI and exposes virtual keys. | Useful test surface for virtual button/wake behavior, but **not evidence** of a physical backlight-control API. | [R1], [R3] |
| Software-license dependence | Open Interface BZ-7400 and installed application licences determine access to the API's functions. | Capability detection must consider licence and firmware. | [R4], [R5] |
| Official examples | HBK maintains an `Open-Interface-for-Sound-Level-Meter` repository with documentation and Python/C# examples. | Primary place to verify exact request paths and supported operations; distinguish from the separate LAN-XI Open API. | [R5] |

**Finding:** As of this document's research, no authoritative, publicly inspected source established an exact Web-XI URI or HTTP method for **immediate physical-screen OFF** or **wake display only**. The document therefore deliberately does **not** include fabricated paths such as `/screen/off`, `/display/wake`, or `/backlight`.

### 2.3 Important distinction: three separate states

- **Instrument powered off:** CPU/API/measurement functions unavailable or shutting down. This is NOT the intended feature.
- **Instrument on; display asleep:** hardware, measurement, network session and application continue, but local LCD/backlight is in its normal screen-off state. This is the intended Screen Off outcome.
- **Instrument on; display awake:** physical screen shows the current SLM content with configured brightness and colour scheme. This is the intended Screen On outcome.

A **black colour scheme**, screen brightness at its lowest available setting, a dark image, or a black app overlay is **not equivalent** to the SLM's display sleeping.

### 2.4 What the vendor ENP observation does and does not prove

**Observed:** User reports SLM display goes dark after seconds when working with ENP iOS. **Possible explanations to investigate:** the app sets a temporary, connection-sensitive display policy; a firmware-private display-idle request exists; entering remote-control mode causes the SLM to shorten its LCD idle timer; the screen last had physical-button inactivity before the app was opened; or the app configuration changes inactivity tracking. No one explanation is established by public evidence. Measure and capture precise timing and state transitions before choosing an implementation.

---

## 3. Functional requirements and acceptance criteria

### 3.1 Button A — Screen Off (FR-OFF)

- **FR-OFF-01:** A tap requests immediate physical-display sleep, ideally within **1–2 seconds** if an authentic supported command exists. The time is a **product target**, not a manufacturer guarantee.
- **FR-OFF-02:** The result should match ordinary SLM auto-sleep (screen unlit/blank; no simulated blackout).
- **FR-OFF-03:** Never modify measurement running/paused/stopped state, active project, logging, recorded data, network configuration, screen theme, brightness, light-ring brightness, calibration, or remote stream subscriptions.
- **FR-OFF-04:** While asleep, ordinary remote actions still operate normally and **must not forcibly turn on the local display** merely because a remote action occurred. If an operation requires waking the LCD on a given firmware, document that limitation and do not mask it.
- **FR-OFF-05:** Repeating the request while already off is harmless. Rapid double taps and concurrent requests are serialized or coalesced.
- **FR-OFF-06:** A failure, unsupported firmware, or uncertain result is visibly reported. Do not show `Off` as confirmed solely because an HTTP request succeeded.
- **FR-OFF-07:** If immediate off is not supported, offer a clearly labelled **fallback** such as `Auto-off in 2 min` instead of falsely claiming success.

### 3.2 Button B — Screen On (FR-ON)

- **FR-ON-01:** A tap requests local display wake only, ideally within **1–2 seconds**, where supported.
- **FR-ON-02:** Restore the *current* display page with user-selected colour scheme and brightness. Do not force light scheme, maximum brightness or a temporary welcome/locate screen.
- **FR-ON-03:** Do not trigger `Find/Identify SLM`, sound, flashing or special LED ring indications. **The existing custom-app Find/Locate button remains completely separate and unchanged.**
- **FR-ON-04:** Do not send a Start/Pause/Stop/Reset/menu navigation action merely to wake the display. If a remote key-event API is evaluated, only use it when verified to provide a **wake-only event** with no functional side effect in **every relevant measurement state**.
- **FR-ON-05:** Do not automatically alter auto-screen-off configuration. After being woken, standard inactivity timeout may resume as configured.
- **FR-ON-06:** Repeated Screen On taps are harmless and do not create queued key events or alter UI navigation.
- **FR-ON-07:** If no display-only API exists, mark Screen On unsupported (or show a separately labeled genuinely supported alternative); **never** invoke or alter the already implemented Find/Locate button.

### 3.3 General app requirements (FR-GEN)

- **FR-GEN-01:** Show both buttons only for the selected, connected instrument; disable gracefully when unavailable. For multiple instruments, show the target nickname/serial and guard against sending to the wrong one.
- **FR-GEN-02:** Preserve normal remote-control commands when display is off; app controls represent instrument actions, not physical wake-first behavior.
- **FR-GEN-03:** Use authenticated network communication as configured; avoid logging passwords or access tokens.
- **FR-GEN-04:** Reflect action status honestly: `Sending`, `Requested (unverified)`, `Confirmed on`, `Confirmed off`, `Unsupported`, `Failed`, `Disconnected`, `Unknown`.
- **FR-GEN-05:** On reconnect, do **not** assume the previously requested display state is still current.
- **FR-GEN-06:** Use physical confirmation for display-state tests until a documented readback property is validated; Web-XI connected/measurement statuses alone cannot establish whether LCD is lit.
- **FR-GEN-07:** UI supports dark/light app themes and touch/keyboard accessibility, and does not confuse local-device display state with app-display state.
- **FR-GEN-08:** The two new buttons have their **own independent command handlers and state**. No calls, side effects, changes, or shared fallback behavior involving the existing Find/Locate button.
- **FR-GEN-09:** Use version-tolerant Web-XI integration. Test on firmware 1.3.0.478 / FW-2255-000 initially, but do not disable functionality on another version solely because its version string differs. Detect actual supported capabilities and report limitations truthfully.
- **FR-GEN-10:** Existing Find/Locate functionality, measurements, logging, status streaming, and current app remote-control actions must pass regression tests after the two new buttons are added.

---

## 4. Candidate implementation routes (ranked)

| Priority | Route | How it might work | Evidence / confidence | Limitations / decision |
|---|---|---|---|---|
| **P1** | **Official documented Web-XI direct display-control command** | Discover a manufacturer-supported read/write or action command for LCD power, backlight wake/sleep, screen-idle state, or display activity. | **Preferred, but not verified to exist** in sources inspected. | Implement **only if** a real API operation is found; record exact method, URI, schema, firmware, licence, errors and readback. |
| **P2** | **Official display/system power-management settings via Web-XI** | Read/write `Switch off screen after` or a distinct documented display policy, possibly setting minimum timeout and restoring after experiment. | Native setting is documented; **API exposure and sub-minute settings not verified**. | Standard UI offers 2/5/10 min/Never; setting 2 minutes is not immediate. Do not silently override the user's choice or repeatedly toggle it. |
| **P3** | **Supported remote display activity / virtual-key event with no action** | Send an officially documented no-op wake, empty key event, or remote-display activity signal if available; compare with web-server-display behavior. | Browser virtual buttons exist; wake-only event **unverified**. | Normal key simulation is unsafe: it may open the menu, change parameters or stop measurements. Only accept after tests confirm no side effects. |
| **P4** | **Vendor remote-session policy / ENP behavior replication** | Observe whether an official ENP connection changes a documented display-policy property or triggers a manufacturer-supported command. | Short idle period is user-reported; mechanism unknown. | Reverse-engineering/proprietary interception is not production authorization. Obtain HBK documentation/permission where needed; verify no firmware/security risk. |
| **P5** | **Manufacturer-assisted feature request** | Ask HBK for supported API exposure of `DisplaySleep`/`DisplayWake` or an official recommended workaround. | Highest-confidence resolution when no public command exists. | Depends on HBK answer / firmware capabilities. Keep capability disabled meanwhile. |

**Rejected false equivalents:** setting app opacity to black; setting the SLM colour scheme to Dark; reducing brightness to lowest supported level; sending measurement Start/Stop to wake; calling the locate/identify operation as Screen On; shutting down or rebooting the instrument; executing Linux shell/service/undocumented system commands on the SLM.

### 4.1 Discovery checklist — official API first

1. Read actual HBK 2255 **hardware revision, firmware build, firmware variant, SLM licence(s)** and Web-XI protocol/API reference version. **Baseline supplied by user: firmware 1.3.0.478, variant FW-2255-000**; report any difference without treating it as an automatic incompatibility.
2. Open official HBK [R5] **Documentation** and example source code. Inspect operation/property definitions and capability discovery (if provided). Search specifically for `display`, `screen`, `lcd`, `backlight`, `brightness`, `idle`, `sleep`, `wake`, `powerManagement`, `inactivity`, `standby`, and `web server display` (spelling/case may differ). **Find/Locate and Identify methods are out of scope.**
3. For each candidate property, establish whether it is **read-only** vs **writeable**, **persistent** vs **session-only**, and whether it affects the physical hardware or only an app/browser view.
4. Document complete request method, real URI, authentication, headers, JSON schema, reply/error codes, supported firmware, allowed operating states and whether display-state readback is available. Do not treat keyword similarity as proof.
5. Test with a harmless GET/read-only call first. Restrict potentially state-changing tests to a stationary, non-critical instrument with a safe measurement configuration.
6. Only accept a candidate after the verification matrix in §9 passes, especially during active logging and with the physical display already asleep.

### 4.2 Hypothesis A — change sleep timer to minimum

The documented **2-minute minimum** is a baseline fallback for unattended operation but **does not meet immediate Screen Off**. If the API exposes this setting, the app may optionally provide a user-approved `Use shortest standard timeout (2 min)` feature, storing the prior value and restoring it when explicitly requested. Never call that setting a successful immediate `Screen Off`.

A trick such as switching from `Never` to `2 min`, sending a large elapsed idle time, or toggling the setting to force sleep is **unverified and must not ship without evidence**. Some instruments may restart idle timing when settings change, giving the opposite result.

### 4.3 Hypothesis B — remote virtual key vs physical key

A physical key's first press while asleep is observed to wake without invoking its normal command. That does **not** establish that a **Web-XI remote key command** shares the same event-handling path. Virtual keys in the browser GUI may feed higher-level navigation/measurement actions directly. Assess it only with explicitly safe keys and verified postconditions. **Do not use Play/Pause, Stop/Reset, or Menu as a synthetic wake workaround in production.**

### 4.4 Excluded route — Find/Locate is not a display-control implementation

The existing **Find/Locate SLM button is a fully separate, already working custom-app feature**. It was discussed **only as an example of unwanted behavior** and is **not a route to implement, reuse, refactor, intercept, reverse-engineer, or test as a dependency**. Do not integrate either of the two new buttons with the existing Find/Locate operation, handler, request, or state. Treat its unchanged behavior only as a regression-test baseline.

### 4.5 Hypothesis C — vendor-app short screen timeout

Do a reproducible experiment under the **same firmware** and configuration:

| Trial | Condition | Record |
|---|---|---|
| T1 | SLM only; screen awake; no app | physical-key-to-sleep latency; configured timeout |
| T2 | Custom Web-XI app connected; no commands | sleep latency |
| T3 | ENP iOS connected, same SLM settings | sleep latency; when change first occurs |
| T4 | ENP disconnected after T3 | whether shortened delay persists |
| T5 | ENP connected, active measurement | whether screen sleeps while remote data continues |
| T6 | ENP connected; remote actions while asleep | whether display remains asleep |
| T7 | ENP connected; physical key pressed while asleep | whether first key only wakes |
| T8 | Compare screen brightness, colour scheme and ring brightness before/after | detect unintended setting changes |

Use a synchronized video and on-screen stopwatch when feasible; note actual **screen/backlight** rather than remote browser image. Determine whether latency is truly a few seconds or whether the screen had already been idle. Capture read-only settings and event summaries; do **not** harvest credentials, break encryption, or send proprietary undisclosed commands without authorization.

---

## 5. Proposed Flutter/Web-XI architecture

```text
Flutter UI (two buttons, capability/status chips)
       |
DisplayControlController / state manager
       |
DisplayControlService (side-effect rules, queue, verify)
       |
DisplayControlAdapter (device-specific and capability-gated)
       |\
       | \-- DocumentedWebXiAdapter --> existing authenticated HBK Web-XI client
       | 
       \---- UnsupportedAdapter --> explicit unsupported result
       |
Device session + existing measurement-control / streaming services
(no interruption, no synthetic measurement/button command)
```

### 5.1 Core models

```dart
enum DisplayState { awake, asleep, unknown }
enum DisplayAction { wake, sleep }
enum DisplayActionStatus {
  idle, sending, requestedUnverified, confirmed,
  unsupported, failed, disconnected,
}

enum DisplayControlMethod {
  documentedDirectApi, documentedSetting, verifiedWakeOnlyEvent,
  unsupported,
}

class DisplayCapability {
  final bool canWake;
  final bool canSleep;
  final bool canReadPhysicalDisplayState;
  final DisplayControlMethod method;
  final String? firmware;
  final String? documentationReference;
  const DisplayCapability({
    required this.canWake,
    required this.canSleep,
    required this.canReadPhysicalDisplayState,
    required this.method,
    this.firmware,
    this.documentationReference,
  });
}

class DisplayActionResult {
  final DisplayAction action;
  final DisplayActionStatus status;
  final DisplayState observedState; // unknown if no reliable readback
  final String? message;
  const DisplayActionResult(this.action, this.status,
      this.observedState, {this.message});
}
```

*These are app-defined data models, not API response classes supplied by HBK.*

### 5.2 Device adapter contract

```dart
abstract interface class SlmDisplayControlAdapter {
  Future<DisplayCapability> inspectCapabilities();
  Future<DisplayState> readPhysicalDisplayState();
  Future<DisplayActionResult> requestScreenOff();
  Future<DisplayActionResult> requestScreenOn();
}

// The production Web-XI adapter must be implemented from a
// REAL, verified HBK API reference. There are deliberately no
// fabricated endpoint paths in this specification.
```

**Dependency rule:** `SlmDisplayControlAdapter` must never call the normal remote `start`, `pause`, `stop`, `reset`, `menu`, or `locate` actions to fake these capabilities. **The existing Find/Locate controller, service, endpoint use, and associated UI must be left untouched.** Both display operations must be implemented without importing or invoking its action handler.

### 5.3 Safe request workflow

```text
On Screen Off / Screen On tap:
  1. Resolve the currently selected instrument/session and serial number.
  2. Check connection and separately discovered ON/OFF capability.
  3. Lock or coalesce only display-control commands for that instrument.
  4. Send the verified manufacturer command, if available.
  5. Keep measurement/WebSocket streams untouched.
  6. If a documented physical-display readback exists, poll briefly
     until desired state or bounded timeout; otherwise report
     "Request sent — display state not verified".
  7. Update UI/log with request ID, instrument ID, command route,
     HTTP result, actual verification provenance and elapsed time.
  8. Release display-command lock; keep ordinary remote buttons live.
```

Do **not** assume that a successful HTTP 200/204 means the screen has physically gone dark/lit. It may only mean the command was accepted.

### 5.4 Firmware-independent adapter selection

- Prefer a **single protocol-based Web-XI adapter** for all firmware builds that demonstrably expose the same documented display-control operation.
- Detect operations by API documentation, available resource metadata or **safe, read-only** capability probes where available. Do not blindly try mutating operations or guess URI patterns on unknown firmware.
- Avoid numeric firmware-version equality checks, ranges or variant exclusions unless an official specification or verified regression demonstrates a material incompatibility. Document each exception and keep it narrowly scoped to the affected operation.
- If a method has changed between firmware families, select an explicitly verified alternative **display-only** adapter. Never fall back to Find/Locate, a key's measurement command, brightness/theme manipulation, or a power-down command.
- Maintain a compatibility table keyed by **operation support and evidence**, not a simple device-version allowlist. Verify Screen On and Screen Off separately, including installed licences and any permission requirements.
- Test with **1.3.0.478 / FW-2255-000** first, then at least one different firmware build or variant if accessible. Do not claim universal support until adequate coverage and vendor evidence exist.

### 5.5 State separation and connection resilience

Keep three independent state records: `(instrumentPowerAndConnectivity)`, `(measurementAndStreaming)`, `(physicalDisplayState)`. Display state should be `Unknown` if the device lacks trustworthy hardware readback, after disconnect/reconnect or after expiry of any validated state freshness window. Log both **requested** and **confirmed** state separately. Do not automatically restore a guessed state on reconnection. Use separate timeouts/retries for display actions; avoid runaway retries that repeatedly wake the screen. Do not reconfigure display settings during reconnection.

---

## 6. UI specification

### 6.1 Primary button presentation

| Element | Text | Icon suggestion | Enabled when | Feedback |
|---|---|---|---|---|
| Button 1 | **Screen Off** | `visibility_off` or `screen_lock_portrait` | Connected + supported display-sleep command | `Sending…`, `Display off (confirmed)`, `Request sent (unverified)`, `Unsupported` |
| Button 2 | **Screen On** | `visibility` or `light_mode` (screen only) | Connected + supported display-wake command | `Sending…`, `Display on (confirmed)`, `Request sent (unverified)`, `Unsupported` |
| Supporting chip | **SLM display: On / Off / Unknown** | screen symbol | Always shown for selected instrument | Only show On/Off when actual readback is trustworthy; otherwise Unknown |
| Supporting help | **What will happen?** | `info_outline` | Always | “Changes the SLM's physical display only. Does not affect measurements.” |

**Important:** The app's own dark/light theme does not govern SLM brightness or colour scheme. Both primary buttons remain distinct; do not automatically replace them with a single toggle if state is unverified.

### 6.2 Optional fallback controls (not substitutes)

If direct Screen Off is unsupported, a settings panel may offer **Standard auto screen-off: Never / 2 / 5 / 10 min** if actual Web-XI read/write access to that setting is confirmed; otherwise show instructions for setting this locally on the instrument. The fallback must carry a label such as **“Automatic after 2 minutes”**, never **“Turn off now.”** Leave the pre-existing **Find/Locate SLM** control **in its current place and completely unchanged**. Neither new button may use it or offer it as a fallback.

### 6.3 UX and safety details

Accessible 44–48 px tap targets, clear button labels (not icons alone), concise toast and details panel, no modal confirmation for a genuine display-only command, neutral icons/colour semantics, retain normal remote measurement button operation while local screen is dark, no repeated spinners for unsupported capabilities. When display on/off are supported unequally, enable the verified button and disable the other with a reason.

---

## 7. Diagnostic implementation / evidence capture

### 7.1 Device capability report

Before coding, create a device-scoped diagnostic report:

```json
{
  "instrumentModel": "HBK 2255",
  "serialNumber": "<from-device>",
  "firmwareVersion": "<from-device; test baseline 1.3.0.478>",
  "firmwareVariant": "<from-device; test baseline FW-2255-000>",
  "openInterfaceLicensed": "<yes/no/unknown>",
  "webXiReferenceVersion": "<document-version>",
  "screenOffOperation": "<exact-verified-operation-or-null>",
  "screenOnOperation": "<exact-verified-operation-or-null>",
  "physicalScreenReadback": "<exact-verified-property-or-null>",
  "nativeAutoOffOptions": ["Never", "2 min", "5 min", "10 min"],
  "notes": "Do not infer full capability from general remote-control support"
}
```

Values in angle brackets are **placeholders**, not returned HBK properties. Do not send this JSON to the SLM.

### 7.2 Prototype logging

For each test record: device serial/firmware/licences; connection type; app version; start screen state; current native timeout; screen and ring brightness; light/dark scheme; action ID/type; exact verified API request **with secrets redacted**; HTTP status and response; measured action-to-illumination delay; ring behavior; whether menu/measurement state changed; continued WebSocket data and measurement file integrity; outcome and observer evidence.

### 7.3 Testing the web-server-display UI

With `Web server display` enabled, connect a browser to `<instrument-address>/display` as described in [R1], [R3]. Compare remote virtual-button presses when the LCD is (a) awake and (b) asleep. Watch whether the *physical* LCD wakes. Check whether the virtual button's normal action executes immediately (particularly dangerous for Start/Stop), as opposed to the physical key's wake-first behavior. This test is **diagnostic only**, not permission to script browser internals or ship a synthetic key wake.

---

## 8. Manufacturer questions / escalation request

Send the following to HBK product/API support (use exact firmware, model and licence information):

1. Does current HBK 2255 firmware expose an **official Web-XI command** to put only the LCD/backlight into its normal automatic screen-off state **immediately**, without shutting down the SLM or altering measurement operations?
2. Does Web-XI expose an **official wake-display-only command** that turns on the LCD at its existing brightness and theme, **without** invoking Find/Identify, LED activation, physical-button simulation, or measurement/menu commands?
3. Is the **physical display asleep/awake** state readable over Web-XI? If so, what are its exact endpoint, values, and update rules?
4. Are there remote key/GUI events that can **wake without executing a key action**? Do they behave like a physical key press on a sleeping SLM?
5. What is the mechanism behind reports that the LCD times out after **seconds** while Enviro Noise Partner iOS is connected? Does ENP enable a short remote-session display policy, and is it **documented and supported** for third-party clients?
6. Which display properties are writable using BZ-7400: `Switch off screen after`, `Screen brightness`, `Colour scheme`, and any special standby/power policy?
7. Are different behaviors expected across hardware revision, **firmware builds (including 1.3.0.478)**, **firmware variants (including FW-2255-000)**, measurement mode, active logging, remote connection, USB charging or a browser display session? Is there a stable, supported API contract for use across firmware versions?
8. Is a product firmware enhancement or supported API extension available if immediate screen wake/sleep does not currently exist?

**Suggested manufacturer feature requirement:** `sleepPhysicalDisplay()` and `wakePhysicalDisplay()` as separate no-side-effect API operations, plus optional `getPhysicalDisplayState()`. These are conceptual **feature names**, not existing endpoints.

---

## 9. Verification matrix and definition of done

| Test | Procedure | Pass criterion |
|---|---|---|
| AC-01 | Start measurement; press Screen Off | LCD sleeps; measurement and logging continue; no data gap attributable to display command. |
| AC-02 | With LCD asleep, press app's Pause/Resume | **Requested operation executes**; LCD remains asleep (unless documented unavoidable firmware limitation). |
| AC-03 | With LCD asleep, press app's Stop/Reset in safe test run | Only requested action executes; LCD behavior unchanged; no duplicate command. |
| AC-04 | With LCD asleep, tap Screen On | Only physical LCD wakes; no LED locate effect; theme and configured brightness preserved. |
| AC-05 | With LCD awake, tap Screen On again | Harmless; no unintended key action, menu navigation or brightness/theme change. |
| AC-06 | With LCD asleep, tap Screen Off again | Harmless, no measurement or network effect. |
| AC-07 | Wake with physical button from sleep | Record observed wake-first consumption behavior; distinguish from app button behavior. |
| AC-08 | Inspect settings before and after 10 cycles | Timeout, colour scheme, brightness, light ring and project settings unchanged. |
| AC-09 | Disconnect Wi-Fi mid-command, then reconnect | No false `Confirmed`; no queued unintended action; display state `Unknown` until verified. |
| AC-10 | Stream spectra/status and log continuously throughout | No WebSocket interruption caused by display controls; measurement data consistency retained. |
| AC-11 | Compare ENP iOS and custom app timeouts | Document actual seconds/minutes and presence/absence of a mode/setting change. |
| AC-12 | Test on battery and USB power, different measurement states | No shutdown, wake/identify flashing or loss of remote controls. |
| AC-13 | Device with no verified ON/OFF API | Clearly show unsupported or accurate timed fallback; never claim success. |
| AC-14 | Dark and light SLM schemes; each screen-brightness setting | Screen On preserves the current choice; no temporary white/high-brightness scene caused by this feature. |
| AC-15 | Run existing Find/Locate button before and after new implementation | Existing Find/Locate operates exactly as before; neither new Screen On nor Screen Off invokes it, flashes its identify effect, or changes its state. |
| AC-16 | Repeat supported direct Screen On / Screen Off tests on 1.3.0.478 / FW-2255-000 | Both operations meet criteria, if supported; record actual capability independently for each. |
| AC-17 | Run against a different supported firmware version/variant where available | No artificial `1.3.0.478` check; available display-only features work via compatible adapter, unavailable features fail transparently. |
| AC-18 | Inspect application code/tests | No implementation dependency, import, route binding, fallback call, or shared action handler to existing Find/Locate; no hardcoded firmware equality gate. |

**Definition of Done for full two-button feature:** Both direct commands have verified official manufacturer authorization/documentation **and** all applicable acceptance tests pass on actual HBK 2255 hardware (initially 1.3.0.478 / FW-2255-000). A version-tolerant design is mandatory; universal support cannot be asserted for firmware whose API capabilities have not been verified. The pre-existing Find/Locate function must be unchanged. Otherwise ship an explicitly marked **partial/fallback implementation**, not an implied direct-sleep/wake capability.

---

## 10. Implementation phases and deliverables for the coding agent

### Phase 0 — Evidence gathering (mandatory)

- Capture SLM model, hardware, firmware build and variant, licence details; use **1.3.0.478 / FW-2255-000** as the initial reference, never as a required app version.
- Inspect actual HBK Web-XI reference and official example code [R5], not LAN-XI API examples.
- Record supported endpoints and test them read-only first.
- Reproduce and measure ENP short screen-off behavior and identify any manufacturer-approved mechanism.
- Produce `display_control_capability_report.md` with **Documented**, **Observed**, **Hypothesized**, **Unsupported** classifications.

### Phase 1 — App integration

- Implement `DisplayCapability`, `SlmDisplayControlAdapter`, `DisplayControlService`, controller/state and two Flutter buttons.
- Add a **documented** command adapter only for functionality proven by Phase 0.
- Otherwise implement `UnsupportedAdapter` and a clearly separated standard 2-minute auto-off option if setting access is confirmed.
- Preserve the rest of the existing measurement-control and WebSocket service unchanged. **Do not modify, connect to, call, or refactor the already working Find/Locate button or its underlying logic.**

### Phase 2 — Test and harden

- Unit tests for capability gating, asynchronous action ordering, idempotence, failures and state-unknown behavior.
- Integration tests using real SLM hardware for actual LCD behavior, no side effects and preserved data streaming.
- Document method/version support and any vendor-provided workaround with an exact source. Run regression coverage for existing Find/Locate, and capability-based tests on other firmware versions where available.

### Coding-agent hard rules

1. **Never invent endpoint paths, method names, JSON keys, power-management values or device status fields.** Only API paths discovered in the actual reference or tested device may be used.
2. **Do not** invoke, reuse, refactor, depend on, or alter the existing custom-app `Find/Locate/Identify` implementation; nor invoke SLM power/shutdown, Start, Pause, Stop, Reset or Menu to implement display-only actions.
3. **Do not** assume web-server-display virtual key events obey physical wake-first semantics.
4. **Do not** treat brightness 1 or a dark theme as physical sleep.
5. **Do not** infer the hardware display state from HTTP success or from the existence of WebSocket data.
6. **Do not** add unsupported firmware hacks or bypass access controls. When needed, escalate to HBK.
7. Keep screen wake and screen sleep independently capability-gated: one may be supported and the other not.
8. Keep UI wording honest and preserve user-configured brightness, theme and measurement behavior.
9. **Do not hardcode firmware 1.3.0.478 or variant FW-2255-000 as a condition for either button.** Use verified firmware-compatible capabilities, with independently handled unsupported cases.
10. The existing Find/Locate button is **out of scope**; no refactoring, command reuse or hidden fallback to it. It must continue working exactly as before.

---

## 11. Implementation decision and current outcome

**Current recommended approach:** Implement the two-button **UI and safe integration layer** now, but enable hardware control **only when an authenticated, documented and instrument-tested Web-XI capability is found**. The manufacturer-documented native setting provides a **2-minute minimum fallback** for inactivity, not an immediate Screen Off. The existing **custom-app Find/Locate** operation is **not part of the new feature and must remain unchanged**; it is expressly excluded from Screen On/Off implementation. If direct operations cannot be verified, request explicit clarification or API extension from HBK.

### Status summary

- Physical screen-off state independent of measurement: **confirmed**.
- Native automatic timeout (Never, 2, 5, 10 minutes): **documented**.
- Separate screen brightness / colour scheme / LED-ring settings: **confirmed**.
- General REST/Web-XI and web-display remote controls: **confirmed**.
- Publicly verified command for immediate physical LCD sleep: **not found / not established**.
- Publicly verified command for LCD-only wake: **not found / not established**.
- Mechanism of ENP iOS's reported seconds-scale sleep: **unknown; requires controlled experiment and/or HBK confirmation**.
- User-observed physical first-key wake semantics: **reported; device testing required**.
- Screen state readback API: **not established**.
- User's firmware **1.3.0.478 / FW-2255-000**: **recorded as the initial test baseline, not a universal dependency**.
- Other firmware-version compatibility: **design requirement; availability of actual display-control commands must be individually verified**.
- Existing custom-app Find/Locate: **already working; must remain separate and unchanged**.

---

## 12. References and research notes

**[R1] HBK 2255 Instruction Manual, BE 1917-15 (September 2023).** See §2.3.3 *Display Settings* (printed page 15/16) and §2.3.4 *System Settings* (printed page 16/17), including Power Management and Web server display (printed page 17/18).  
https://www.bksv.com/downloads/2255/instruction%20manual/be1917.pdf

**[R2] HBK 2255 User Manual, “Power management” (user-guide section).** Lists `Switch screen off after`: Never, 2, 5, 10 minutes and states measurement continues with the display off. The user-guide version may differ by application and firmware.  
https://www.manualslib.com/manual/3557207/Hbk-2255.html?page=120

**[R3] HBK 2255 Building Acoustics Partner User Guide.** Sections *Display settings*, *Power management*, and *Web server display*; describes six brightness levels and the browser-based mirrored GUI/virtual keys.  
https://device.report/m/c93f7f21323426702faf72dc1c88844cf7c5b0fadfda90f63e7b3594a1b23574_optim.pdf

**[R4] HBK, “Open Interface for HBK 2255 and B&K 2245” (BZ-7400 product page).** REST/JSON, HTTP methods, WebSocket streaming, data/control examples, and licence information.  
https://www.bksv.com/en/instruments/handheld/sound-level-meters/2245-series/2245-open-api

**[R5] HBK official `Open-Interface-for-Sound-Level-Meter` repository (maintained organization).** Documentation and Python/C# programming examples for 2245/2255 Web-XI. The publicly browsable repository landing page was verified. A full inspection of the underlying command reference, particularly the `Documentation` directory files, was **not possible through this research environment**; consequently no display command is asserted to exist or be absent in the underlying implementation.  
https://github.com/hbkworld/Open-Interface-for-Sound-Level-Meter

**[R6] HBK, Product Data BP 2635, “Open Interface for B&K 2245 and HBK 2255 Sound Level Meters.”** Official product data describing Web-XI control/data streaming, REST and integration scenarios.  
https://www.bksv.com/-/media/literature/Product-Data/bp2635.ashx

**[R7] HBK Enviro Noise Partner (iOS), application listing.** Confirms ENP is a vendor app compatible with B&K 2245 / HBK 2255 and provides remote measurement control; **does not document a seconds-scale LCD auto-off mechanism**.  
https://apps.apple.com/us/app/enviro-noise-partner/id1440270094

**Evidence standard:** This specification reports only what the referenced sources substantiate, separately from the user's observed behavior and proposed implementation experiments. A documented API path or concrete supported workaround should be appended to this version with source, revision and results once verified.

---

## 13. Optional clarifications for hardware validation

Not required to start the safe software structure, but these answers would narrow direct-hardware testing:

- Firmware baseline is already known: **1.3.0.478**, variant **FW-2255-000**. Confirm only whether **BZ-7400** is licensed and the current API reference/protocol version.
- In ENP iOS, does the LCD go dark **only after the app connects**, or also after a remote action while remaining connected? Approximately how many seconds, measured from the last physical SLM key press?
- **No further clarification about Find/Locate is needed.** It already works in the custom app and must remain untouched; it is not a candidate method for the new screen controls.
- Is the SLM usually on battery, USB power, or a dock, and must these display controls work in each case?

**End of specification — v1.1.**
