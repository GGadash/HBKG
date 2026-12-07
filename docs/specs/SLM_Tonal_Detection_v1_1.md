# Sound Level Meter App — Real-Time 1/3-Octave Tonal Detection Module

**Product requirements, method definitions, calculations, user interface and AI coding-agent implementation instructions**  
**Version:** 1.1 (revised low-frequency profiles and mandatory real-time response)  
**Prepared:** 30 October 2026  
**Target platforms:** Generic SLM application; compatible architectural guidance for Dart/Flutter and HBK 2255 / B&K 2245 Open Interface (Web-XI) integrations  
**Scope:** 1/3-octave-band tonal *screening and detection*. This document does not specify FFT-based DIN 45681 or ISO/TS 20065 analysis.

> **Important classification:** The **CEA-style**, **Cirrus-inspired**, and **all custom/modified profiles** described below are application-designed procedures, **not official CEA-approved standards and not certified vendor algorithms**. Standard-referenced presets are intended to reflect the cited survey/one-third-octave rules; a claim of formal conformity requires checking the full licensed standards, instrument configuration, measurement conditions and applicable regulations. “Detected” means a spectral prominence has been flagged; it does not itself establish the source, subjective audibility, nuisance, or legal non-compliance.

---

## 1. Purpose and expected behavior

Implement a **Tonal Detection** module in the application’s existing live **1/3-octave spectrum** view. Users can choose one of **five methods**. **Method 1** offers **Balanced Low-Frequency (Recommended)**, **Cirrus-Benchmarked Low-Frequency**, **Sensitive Low-Frequency**, **High-Selectivity Low-Frequency**, and **Custom Rule Set** (editable). **Methods 2–5** offer **Reference Preset** (locked) and **Custom Rules** (editable). The **application-wide default** is **Method 1: CEA-Style Extended ISO (Custom) + Balanced Low-Frequency (Recommended)**. No Method 1 profile is an official standard, legal criterion or CEA-approved procedure.

When a candidate tone is detected, the module must:

1. Evaluate all eligible bands in the same spectrum, **not stop at the first hit**. Find and retain two or more independent tones simultaneously.
2. **Select and highlight each detected band on the app’s live 1/3-octave graph**, with an approximately **3 px contrasting bar-column outline**: **white in dark theme**, **black in light theme**.
3. Set **keyboard/accessibility focus and graph focus** to a detected band in the custom app, without repeatedly stealing focus or moving the scroll position on every frame. Details for multiple detections appear simultaneously in a list; one stable “primary” band is expanded in a detail panel.
4. Show the tone’s band centre frequency, level, applicable threshold, each neighbouring band and level, every numerical dB difference, pass/fail or not-assessable status, detection rule, measurement weighting and time interval.
5. **Update immediately on receipt of each new valid coherent spectrum frame** (subject only to actual stream rate and normal UI render scheduling). **No fixed 10 s hold, debounce, persistence or delayed confirmation may prevent live graph highlighting or tone-detail updates by default.** For any shorter-than-representative observation, label the result **Live / preliminary**. A separate validated interval outcome may run in parallel.
6. Preserve method/profile settings and include them with every saved result or export.

**Important:** “Focus/select the band” means on the **custom app display**, not physically moving a cursor on the HBK instrument itself. Do not assume Web-XI exposes a command that selects a column on the SLM hardware screen.

---

## 2. Method-selection menu and labels

| # | Recommended display label | Expanded/full description | Default profile | Classification |
|---|---|---|---|---|
| **1** | **CEA-Style Extended ISO (Custom)** | Custom ISO 1996-2:2017 Annex K–influenced one-third-octave tonal screening, extended to available 1–25 Hz and endpoint bands | **Balanced Low-Frequency (Recommended)** | Custom CEA-style / **not** an official CEA standard |
| **2** | **ISO 1996-2:2017 — Annex K** | ISO 1996-2:2017, *Acoustics — Description, measurement and assessment of environmental noise — Part 2: Determination of sound pressure levels*, Annex K (informative survey method) | **Reference Preset** | ISO-informed survey method |
| **3** | **Enhanced ISO (Cirrus-Inspired)** | ISO 1996-2 adjacent-band approach enhanced with two-band peak detection; design influenced by Cirrus Research Optimus improved tonal detection | **Reference Preset** | Application-designed; **not** a verified copy of the proprietary Cirrus implementation |
| **4** | **BS 4142:2014+A1:2019 — Annex C** | *Methods for rating and assessing industrial and commercial sound*, Annex C, objective one-third-octave method | **Reference Preset** | British Standard one-third-octave screening |
| **5** | **French Marked Tonality (NF S 31-010)** | French *tonalité marquée*: four-neighbour one-third-octave comparison associated with **NF S 31-010** and French environmental-noise regulatory provisions | **Reference Preset** | French standard/regulatory screening rule |

**Method selector default:** `cea_extended_iso`.  
**Profile selector:** Method 1: `Balanced Low-Frequency (Recommended)` (default) / `Cirrus-Benchmarked Low-Frequency` / `Sensitive Low-Frequency` / `High-Selectivity Low-Frequency` / `Custom Rule Set`. Methods 2–5: `Reference Preset` (default) / `Custom Rules`. Built-in presets are locked; custom settings are editable clones of any starting profile.  
Use **“Custom Rules — Modified”** as a visibly persistent badge whenever custom settings differ. Do **not** describe a modified standard preset as “fully ISO compliant”, “BS compliant”, or “French compliant”.

Recommended settings hierarchy:

```text
Tonal Detection                         [ON/OFF]
  Method                               [1 ... 5]  (default: 1)
  Rule Profile                         [Method 1: Balanced LF | Cirrus-Benchmarked LF |
                                         Sensitive LF | High-Selectivity LF | Custom Rule Set]
                                       [Methods 2–5: Reference Preset | Custom Rules]
  Analysis Source                      [Z-weighted Leq spectrum | ...]
  Live Display                         [REAL-TIME — mandatory, enabled by default]
  Validated Analysis Window            [10 s | 30 s | 60 s | custom]
  Result Quality                       [Live / preliminary | Validated interval]
  Method Details                       [Explanation | Band thresholds | Example]
  Custom Rules (only when selected)
     Frequency groups / band assignment
     Thresholds (dB)
     Candidate-band inclusion
     Edge handling / required neighbours
     Special two-band rule (Method 3 only)
     Validation window and optional persistence
     [Restore Selected Built-In / Reference Preset] [Save as Named Profile]
```

Method 1 **must also have** `Custom Rule Set`, including editable assignment of **every nominal third-octave band** to a group. Its four built-in profiles are documented engineering choices, not standardized reference profiles. No other method’s Reference Preset is altered by these Method 1 changes.

---

## 3. Shared data model and spectral prerequisites

### 3.1 Required input

A *SpectrumFrame* shall contain:

- `instrumentId`, `measurementId`, `timestampUtc`, stream sequence number and/or monotonic sequence index;
- bandwidth `oneThirdOctave` (**not** one-octave or FFT);
- `weighting` such as `Z` (preferred for reference assessments), `A` (only if method/source explicitly permits), etc.;
- `metric`: e.g. **LZeq,Δt** / `Leq` with a declared integration interval, or a clearly labelled instantaneous F/S spectrum for exploratory screening;
- interval start/end and/or valid interval duration; do not confuse instrument cumulative Leq with disjoint interval Leq;
- ordered measured band centres in Hz and each band's level in dB;
- per-band flags: available/missing, overload, under-range, below noise floor, invalid, calibration/measurement quality if exposed;
- `source` (live instrument / file / simulator) and data provenance; optional device firmware, microphone, licence/capability metadata.

Each frame must have a coherent **single time interval and identical weighting for all compared bands**. Never compare Z-weighted central band values with A-weighted adjacent bands or combine frames from different intervals.

### 3.2 Centre frequencies and low-frequency support

Support standard nominal 1/3-octave centres, when **actually supplied** by the instrument, including:

`0.8 (optional), 1, 1.25, 1.6, 2, 2.5, 3.15, 4, 5, 6.3, 8, 10, 12.5, 16, 20, 25, 31.5, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000, 2500, 3150, 4000, 5000, 6300, 8000, 10000, 12500, 16000, 20000 Hz`.

Store a normalized **nominal-band identifier** for comparisons, but retain the device's actual or exact centre-frequency metadata. Do **not** compare frequency floats by exact equality or derive adjacency by simplistic additions. Use the known ordered nominal-band sequence (or manufacturer-supplied exact sequence) and ensure adjacent bands are **one band apart** in that sequence. If a middle band is missing or invalid, **do not jump across the gap** and call it adjacent.

**Exact low-frequency band mapping for Method 1:** Group A **1.0, 1.25, 1.6, 2.0, 2.5, 3.15, 4.0, 5.0 Hz**; Group B **6.3, 8.0, 10.0, 12.5, 16.0, 20.0 Hz**; Group C begins at **25.0 Hz**. The standard nominal third-octave sequence includes **20 Hz and 25 Hz**, but **not 22 Hz**. A separate break at 12.5 Hz is *not* warranted for the default: Cirrus groups 6.3–20 Hz together. Frequencies are **band centres**, not continuous passband edges. See [NTi Audio fractional-octave reference](https://old25.nti-audio.com/en/support/know-how/fractional-octave-band-filter) and [Cirrus Technical Note 32, p. 5](https://cirrusresearch.com/wp-content/uploads/2023/07/Optimus-Tonal-Noise-Detection-Technical-Paper-32-English.pdf).

**HBK 2255 capability note:** Published HBK user documentation lists 1/3-octave frequency ranges of **12.5 Hz–20 kHz (normal)**, **6.3 Hz–20 kHz (extended)** and **0.8 Hz–20 kHz (very low)** depending on setup/licences. The *Infrasound* setup with suitable microphone (e.g. Type 4964) and BZ-7452 licensing is separately documented. **0.8–25 Hz must never be fabricated if unavailable on the current instrument.** Low-frequency validity is limited by the microphone's usable response, noise floor, wind/vibration susceptibility, filter performance, licences and actual setup.

### 3.3 Frequency weighting and averaging

- **Reference ISO/BS/French analysis:** prefer appropriate **Z/linear, time-averaged one-third-octave levels**, consistently measured. For BS Annex C, use **LZeq,T** averaged over the period **when the relevant tone is present** for the formal Annex C assessment. Exact conditions should be checked against the controlled standards copy.
- Method 1 **built-in profiles** default to `Z`, with `A` allowed **only in Custom Rule Set** as exploratory output labelled “A-weighted custom screening”.
- Method 3 supports Z in the app's baseline. Cirrus documents an A- and Z-spectrum enhanced method; any use of A or dual-weighting is an explicitly identified configuration rather than an assumption that A and Z results are interchangeable.
- Method 5 uses **non-frequency-weighted (Z/linear)** one-third-octave spectra for the French reference rule.
- A running Leq accumulated since measurement start must not be re-averaged as if successive snapshots were independent periods. Prefer actual short-interval Leq from the SLM, original energy integrals, or properly delimited recorded intervals.
- If needed, combine independent **interval Leq** levels using energy averaging, **not** arithmetic dB averaging:

  `L_eq,combined = 10*log10( Σ(Δt_k * 10^(L_k/10)) / ΣΔt_k )`

- **Live presentation (mandatory):** On **every valid incoming spectrum snapshot**, immediately evaluate bands and repaint highlighting/details, regardless of whether 10 s has elapsed. Do not wait to fill a default window. Display the source metric, stream update time, and **`LIVE — PRELIMINARY`** when results have not met the method's representative/required observation criteria. For sparse/late frames, show their true freshness; never fabricate a faster live update rate.
- **Validated interval (parallel, optional for most methods):** `10 s` is the app's initial choice for a completed interval, configurable to 30/60 s or a project-specific period. Under the French reference rule, do **not** label the result validated without ≥10 s of valid acquisition. For other reference methods, select a representative interval according to the intended assessment; 10 s is not a universal ISO/BS minimum. An incomplete validated window **must not block** live highlights.
- **Use the newest legitimate available measurement metric:** Prefer a completed short-interval Leq spectral frame as it arrives; if only LZF/LZS is available, mark **Exploratory live screening** (not a formal time-averaged result). If only cumulative Leq is available, recompute each new snapshot but label **Cumulative Leq — slow to reflect changes**; never claim that such a snapshot yields instantaneous detection or independent sliding windows.
- **Very low frequencies:** At 1 Hz, short windows can contain few cycles; do not equate a fast rendered update with a metrologically stable result. Optionally show a quality hint of about 10 cycles of the lowest assessed frequency for *stable interval review* (project guidance, **not a standard's mandated minimum**). The live result still updates without delay whenever a valid vendor frame is present.

### 3.4 Validity and output states

Return one of:

- `DETECTED`: at least one eligible candidate passed the selected rule;
- `NOT_DETECTED`: assessment completed across all eligible candidates with sufficient valid data and none passed;
- `INSUFFICIENT_DATA`: absent/invalid required neighbour(s), no usable candidate, or missing spectral content;
- `PENDING_WINDOW`: minimum configured integration not yet accumulated;
- `DATA_UNRELIABLE`: overload, under-range, unsupported microphone response, inconsistent interval/weighting or other critical quality problem;
- `DISCONNECTED` / `STALE`: recent valid frame no longer available.

**Do not convert an unevaluable candidate into `NOT_DETECTED`.** Maintain candidate-level status separately, so a spectrum can show `DETECTED` for some bands and `NOT_ASSESSED` for others. If no tone is found but any eligible candidate could not be assessed, report **“No tone detected in assessed bands — incomplete coverage”**, not an unqualified negative.

---

## 4. Common mathematical rules

For eligible candidate band `i` with level `L[i]` (dB), define its **true adjacent** bands `i-1` and `i+1`, if valid and present:

- `D_left  = L[i] - L[i-1]`
- `D_right = L[i] - L[i+1]`
- `T(i) = threshold in dB assigned to the candidate nominal centre frequency`

**Two-neighbour pass:** `D_left >= T(i)` **AND** `D_right >= T(i)`; equivalently `min(D_left, D_right) >= T(i)`.

**One-neighbour pass (Method 1, and only other modes explicitly configured):** require the **one physically adjacent available neighbour**, then `D_available >= T(i)`. This is a custom endpoint rule and is **not** a substitute for the two-neighbour ISO/BS test.

A band is a *tone candidate* only if `L[i]` is valid, its frequency is enabled for that method and the prescribed comparison set is available. Preserve unrounded floating-point values for calculations; **round only for the UI**. Equality to threshold **passes**. Store both individual differences and the limiting/minimum difference `margin = min(checked differences) - T(i)`.

If two separate peaks pass, emit **two ToneDetection objects** (or more). Do not implement `firstWhere`, `break` after first detection, or collapse independent detections into a single highlighted band. A **two-band peak** (Method 3) is **one tonal event** supported by two adjacent spectral bands, not necessarily two independent tones.

**Frequency-group configuration:** Groups assign thresholds to **candidate bands**; comparison neighbours can come from a **different group** or outside the **eligible candidate range**, provided their measured data are valid. An excluded candidate can still serve as a comparison neighbour. Do not treat the boundary between frequency groups as a physical gap in the 1/3-octave spectrum.

---

## 5. Method 1 — CEA-Style Extended ISO (Custom) — **APPLICATION DEFAULT**

**Full name:** *CEA-Style Extended ISO 1996-2:2017 Annex K–Influenced One-Third-Octave Tonal Screening (Custom Application Method)*.

**Default selection on first launch:** `Method 1 → Balanced Low-Frequency (Recommended)`. This internal **CEA-style** label does not imply endorsement or publication by Sri Lanka's Central Environmental Authority. The low-frequency thresholds below are **application-designed screening thresholds**, not CEA, Cirrus or ISO standards below 25 Hz.

### 5.1 Low-frequency centre bands and recommended group boundaries

The application **must support every available nominal 1/3-octave centre frequency from 1 to 25 Hz**, with candidate thresholds grouped as follows:

| Group | Nominal centre-frequency bands actually included | Purpose / evidence |
|---|---|---|
| **Infrasound A — 1–5 Hz** | **1, 1.25, 1.6, 2, 2.5, 3.15, 4, 5 Hz** | Novel *engineering* extension below Cirrus's published lower limit of 6.3 Hz. Higher gap thresholds reduce casual flags and call attention to low-frequency measurement uncertainty. |
| **Infrasound B — 6.3–20 Hz** | **6.3, 8, 10, 12.5, 16, 20 Hz** | Based on the published **6.3–20 Hz / 18 dB** group of Cirrus's improved method; custom presets adjust this threshold. |
| **Low frequency — 25–125 Hz** | **25, 31.5, 40, 50, 63, 80, 100, 125 Hz** | ISO Annex K suggested **15 dB** comparison choice. |
| **Middle frequency — 160–400 Hz** | **160, 200, 250, 315, 400 Hz** | ISO Annex K suggested **8 dB** comparison choice. |
| **Higher frequency — 500 Hz–10 kHz** | **500 through 10,000 Hz** (canonical 1/3-octave sequence) | ISO Annex K suggested **5 dB** choice. |
| **Extended high — 12.5–20 kHz** | **12,500, 16,000, 20,000 Hz** | **5 dB is the project's extension** of ISO's high-frequency threshold; it is not the Cirrus improved method's published **6 dB** value. |

No arbitrary break at **12.5 Hz**: it is an ordinary **nominal band centre** inside 6.3–20 Hz. There is **no nominal 22 Hz third-octave centre**; the sequence moves from 20 to 25 Hz. The 25 Hz band belongs to the **25–125 Hz ISO-derived group**; thus **1–25 Hz is supported without ambiguity**. The 0.8 Hz band is **optional and not part of the requested 1–25 Hz default candidate range**; where the user explicitly enables it and hardware reports valid measurements, assign it an explicit threshold (default 25 dB in Method 1's Custom Rule Set), never silently treat it as 1 Hz.

### 5.2 Locked built-in rule profiles (five selectable entries)

**Recommended UI label:** **Detection Sensitivity / Rule Profile**. Use the following built-in entries, in this order. The final `Custom Rule Set` starts as an editable copy of the currently selected built-in profile. Built-in profile values are immutable.

| # | Profile label (UI) | **1–5 Hz** | **6.3–20 Hz** | **25–125 Hz** | **160–400 Hz** | **500 Hz–10 kHz** | **12.5–20 kHz** | Design purpose |
|---|---|---:|---:|---:|---:|---:|---:|---|
| **1 (default)** | **Balanced Low-Frequency (Recommended)** | **25 dB** | **20 dB** | 15 dB | 8 dB | 5 dB | 5 dB* | Moderate filtering of potentially spurious very-low-frequency peaks without using thresholds as strict as the high-selectivity profile. |
| **2** | **Cirrus-Benchmarked Low-Frequency** | **25 dB** | **18 dB** | 15 dB | 8 dB | 5 dB | 5 dB* | Matches Cirrus's **published 18 dB** low-frequency group from 6.3 to 20 Hz; **1–5 Hz remains a custom extension**. |
| **3** | **Sensitive Low-Frequency Screening** | **20 dB** | **18 dB** | 15 dB | 8 dB | 5 dB | 5 dB* | More inclusive early-warning detection; greater risk of false positives at 1–5 Hz. |
| **4** | **High-Selectivity Low-Frequency** | **30 dB** | **25 dB** | 15 dB | 8 dB | 5 dB | 5 dB* | Flags only stronger low-band peaks; more missed real low-frequency components are possible. |
| **5** | **Custom Rule Set** | Editable | Editable | Editable | Editable | Editable | Editable | Arbitrary threshold and nominal-band group assignment, including custom group splits or merges. |

`*` Above 10 kHz is **project extension** in Method 1; Cirrus documents **6 dB** at 12.5–20 kHz for **its** improved method. Do not automatically substitute Cirrus's 6 dB in this ISO-derived custom method. All four built-in profiles use **Z-weighted** third-octave spectra as the default application source; if an A-weighted exploratory source is chosen via Custom Rule Set, label it accordingly.

**The first profile above is the actual default**, not merely an example. Store distinct stable profile IDs, for example `cea_balanced_lf`, `cea_cirrus_benchmarked_lf`, `cea_sensitive_lf`, `cea_high_selectivity_lf`, `cea_custom`.

### 5.3 Threshold source, reasoning and limitations — mandatory user-facing help

1. **ISO 1996-2:2017 Annex K, 25–125 Hz = 15 dB; 160–400 Hz = 8 dB; 500 Hz–10 kHz = 5 dB.** These are documented **possible survey-method choices**, not mandatory limits. The default preserves them **unchanged** where applicable. Source: [ISO official standard record](https://www.iso.org/standard/59766.html); [Arup Strutt Annex K implementation](https://strutt.arup.com/help/Environmental_Noise/TonalityISO1996.htm).
2. **Cirrus Research Technical Note No. 32 (v1.4, 20 September 2017), §2.2.2, p. 5: 6.3–20 Hz = 18 dB.** This is the **published manufacturer benchmark** for the expanded low group. Its algorithm also adds 2-band peak handling. Source: [Cirrus Technical Note 32, p. 5](https://cirrusresearch.com/wp-content/uploads/2023/07/Optimus-Tonal-Noise-Detection-Technical-Paper-32-English.pdf); [Cirrus manufacturer explanation](https://cirrusresearch.com/tonal-noise-analysis-with-the-optimus-green-sound-level-meters/).
3. **Why the recommended 6.3–20 Hz threshold is 20 dB instead of 18 dB:** **20 dB = manufacturer benchmark (18 dB) + an application-selected 2 dB safety/selectivity margin**. This is a design judgment that lowers the number of marginal flags; **no cited standard or manufacturer specifically prescribes 20 dB** for this band group. Use the 18 dB `Cirrus-Benchmarked` profile if direct comparison to that published low-band threshold is desired.
4. **Why the recommended 1–5 Hz threshold is 25 dB:** Cirrus's published improved thresholds **do not extend below 6.3 Hz**, and ISO Annex K starts at 25 Hz. **25 dB is not sourced to a normatively specified formula.** It is a *provisional engineering heuristic*, set **5 dB above the selected 6.3–20 Hz default**, to avoid highly sensitive flagging in the infrasound range. It must be field-validated against noise floor, wind, mounting vibration, correct microphone, known simulated tones and representative field recordings. Source for the **measurement-risk rationale**, not for the numerical 25 dB rule: [HBK guidance on wind effects in extended low-frequency Z-weighted measurements](https://www.hbkworld.com/en/knowledge/resource-center/articles/tips-sound-measurement); [UK Health Protection Agency infrasound assessment](https://assets.publishing.service.gov.uk/government/uploads/system/uploads/attachment_data/file/335014/RCE-14_for_web_with_security.pdf). **Never misattribute 25 dB to Cirrus or ISO.**
5. **Why the other low-band presets are 20/18, 25/18 or 30/25 dB:** 18 dB is the **Cirrus published value only for 6.3–20 Hz**; 20, 25, and 30 dB choices outside that range and other pairings are deliberately distinct **application-defined sensitivity levels**, not externally validated thresholds. Lower values catch more potential candidates (greater false-positive risk); higher values demand stronger peaks (greater false-negative risk). The app must show this trade-off for the selected preset.
6. **Band centres and capabilities:** [NTi Audio's IEC 61260 fractional-octave frequency table](https://old25.nti-audio.com/en/support/know-how/fractional-octave-band-filter) documents the centres, and [HBK Enviro Noise Partner guide](https://www.bksv.com/downloads/2245/user%20guide%20-%20enviro%20noise%20partner/bn2375.pdf) documents hardware-dependent availability as low as **0.8 Hz** in the HBK 2255 infrasound configuration. These sources establish **bands and capability, not the app's 1–5 Hz thresholds**.

**Metrological warning shown for all findings below 25 Hz:** `Custom infrasound peak screening (not ISO tonal audibility). Check sensor response, wind and vibration. Thresholds 1–20 Hz are application choices.` This warning must be in the details and export; it should not obscure the graph.

**A tonal *spectral peak* below 20 Hz must not automatically be described as an *audible tone*.** A low-frequency component can be physically present without being perceived as an ordinary audible tone. Tonal screening does not itself establish a noise nuisance or legal breach.

### 5.4 Exact decision logic (all four built-in profiles and Custom Rule Set)

1. Normalize the actual coherent measured spectrum and use the selected profile's **per-band effective threshold**. Include all valid, enabled candidate bands from **1 Hz upward** as made available by the device. Do **not** synthesize missing bands. Optional 0.8 Hz requires explicit user enablement and a documented threshold.
2. **Interior candidate:** require the true immediately lower and immediately higher *measured* third-octave band. Compute `gapLower = L(candidate) - L(lower)` and `gapUpper = L(candidate) - L(upper)`. Detect iff **both** gaps are `>= threshold(candidate)`.
3. **First/last physical spectrum band:** compare against **only its one truly adjacent measured band**; detect iff `gap >= threshold(candidate)`. Do not infer endpoints from zoom/cropped charts, candidate-frequency-group boundaries or disabled eligibility. Mark **`ENDPOINT — ONE NEIGHBOUR (CUSTOM)`**.
4. **No skips:** missing/invalid bands in the middle must never be bypassed to create a fake one-neighbour rule. If a required neighbour is absent or invalid, mark **not assessable**, with reason. Only actual outer measured-spectrum endpoints can use the endpoint exception.
5. **All simultaneous detections:** evaluate every eligible candidate independently within every incoming frame. If two or more separate tones pass, return **all**; outline all corresponding bars and list them all. If both ends pass, both must be included.
6. **No persistence delay for live UI:** update the app's live graph, tone badges and numerical neighbour gaps immediately for each valid incoming spectrum frame. Maintain a separate completed-window assessment, if available, without gating the live view.
7. Preserve exact gaps and thresholds for export, together with one-sided/two-sided check, selected profile ID, band-group ID, snapshot timestamp, weighting, metric and warnings.

**Worked examples under the default Balanced profile:**

- **1 Hz measured first-band:** `L(1)=68`, `L(1.25)=40` dB → only gap **28 dB**; threshold **25 dB** → **DETECTED**, custom one-neighbour endpoint flag.
- **3.15 Hz interior:** `L(2.5)=46`, `L(3.15)=74`, `L(4)=48` dB → gaps **28/26 dB**; threshold **25 dB** → **DETECTED**.
- **8 Hz interior:** `L(6.3)=49`, `L(8)=70`, `L(10)=48` dB → gaps **21/22 dB**; threshold **20 dB** → **DETECTED**.
- **20 Hz near grouping boundary:** `L(16)=56`, `L(20)=77`, `L(25)=60` dB → gaps **21/17 dB**; threshold **20 dB** (because the candidate is 20 Hz) → **NOT DETECTED**. The 25 Hz comparison band is used even though its own group threshold is 15 dB.
- **25 Hz:** `L(20)=56`, `L(25)=73`, `L(31.5)=56` dB → gaps **17/17 dB**; candidate threshold **15 dB** → **DETECTED**.
- **Cirrus-Benchmarked alternate:** identical 20 Hz example has gaps **21/17 dB**; threshold **18 dB** → **NOT DETECTED**. If upper band becomes 58 dB, its 19 dB gap makes that preset pass, while the Balanced 20 dB preset remains negative.

### 5.5 Custom Rule Set — band-group editor and validation

- Start from **any** of the four built-in presets (`Duplicate as Custom`). The app must support an editable 1/3-octave checkbox/multi-select band map, group labels, group thresholds, optional per-band overrides, group split/merge, candidate exclusion and threshold preview.
- In Custom, the user can freely separate e.g. **6.3, 8, 10 Hz** from **12.5, 16, 20 Hz**, or split at any nominal centre. This **does not** create a new ISO/Cirrus rule; clearly mark it `Custom Rule Set — Modified`.
- Both first/last actual measured-spectrum endpoint single-neighbour checks default to ON; allow disabling them **in Custom only**.
- Each enabled candidate frequency must map to exactly **one** effective threshold (group or explicit override). Reject overlapping incompatible assignments and missing assignments. Neighbour bands remain usable as comparators even if not enabled as candidates.
- Changing profile must **recompute current live spectrum immediately** from the cached last coherent frame, without waiting for reconnect or a new 10 s window. Persist the chosen custom profile and exact grouped band-centre list, not just textual `start/end` descriptions.
- In source capabilities view, show **supported / available / missing / unreliable** separately for each of the 1–25 Hz bands. A 2255 with a 12.5 Hz cutoff must still support the UI and engine's 1–25 Hz mapping, but cannot assess missing bands as though measured.

> **User-facing baseline summary:** `Balanced LF (Recommended): 1–5 Hz 25 dB; 6.3–20 Hz 20 dB; 25–125 Hz 15 dB; 160–400 Hz 8 dB; 500 Hz–20 kHz 5 dB (above 10 kHz custom). Endpoint: one available neighbour. Live: immediate.`

## 6. Method 2 — ISO 1996-2:2017, Annex K

**Full name:** *ISO 1996-2:2017 — Acoustics — Description, measurement and assessment of environmental noise — Part 2: Determination of sound pressure levels; Annex K (informative), survey method for detecting tones*.

**Purpose:** Identify discrete tonal prominence by comparing a candidate's time-averaged one-third-octave level with the two immediately adjacent measured levels. Annex K is **informative**, and its 15/8/5 dB differences are **possible suggested choices**, not mandatory universal legal limits.

### 6.1 Reference Preset

| Candidate nominal centre frequencies | Threshold | Neighbour requirement |
|---|---:|---|
| 25–125 Hz | 15 dB | Both adjacent bands |
| 160–400 Hz | 8 dB | Both adjacent bands |
| 500–10,000 Hz | 5 dB | Both adjacent bands |

Only assess candidate bands **25 Hz to 10 kHz** under this reference configuration. A measured **20 Hz** band may serve as the lower neighbour of **25 Hz**; a measured **12.5 kHz** band may serve as the upper neighbour of **10 kHz**. If an adjacent band is absent, the candidate is **not assessable**; do not quietly apply a one-sided edge test. Use compatible time-averaged spectral data, preferably Z/linear according to the measurement procedure.

### 6.2 Custom Rules

Allow group threshold changes, band selection, a wider frequency range, optional one-neighbour handling and a configurable analysis window. If the user edits anything affecting the method's rule or input weighting, identify results as **“ISO-inspired — Custom Rules”**, not “ISO 1996-2 Annex K reference result”.

**Example:** At `800 Hz = 51 dB`, `1000 Hz = 63 dB`, `1250 Hz = 53 dB`, the 1000 Hz gaps are **12 dB** and **10 dB**; the **5 dB** threshold is met on both sides, so **1000 Hz is flagged**.

---

## 7. Method 3 — Enhanced ISO (Cirrus-Inspired)

**Full name:** *Enhanced ISO 1996-2 Adjacent-Band Tonal Screening with Cirrus Research Optimus–Inspired Two-Band Peak Detection (Custom Application Method)*.

**Purpose:** Improve single-band detection when a narrow tone's energy is split between two adjacent 1/3-octave filters. Cirrus Technical Note 32 describes comparing adjacent bands within **3 dB** and detecting the pair when both exceed their **outer neighbours** by thresholds. The description below makes the app's rule deterministic; **it is not presented as a byte-for-byte, validated reproduction of Cirrus proprietary software**.

### 7.1 Reference Preset (Cirrus-inspired baseline)

| Candidate centre frequencies | Threshold |
|---|---:|
| 6.3–20 Hz | 18 dB |
| 25–125 Hz | 15 dB |
| 160–400 Hz | 8 dB |
| 500–10,000 Hz | 6 dB |
| 12,500–20,000 Hz | 6 dB |

**Default pair equality tolerance:** `3.0 dB` (inclusive). The **6 dB** high-frequency values follow the older Cirrus Technical Note 32 baseline, **not** the ISO 1996-2:2017 Annex K 5 dB choice. Actual available range can be narrower than 6.3 Hz–20 kHz. Default weighting in this app: Z; support A **as a separate labelled analysis setting** if available.

### 7.2 Detection paths

**Path A — Isolated-band peak:** Evaluate each candidate using the two-neighbour rule and the table above. For the first/last physically available band, this app-design baseline allows **one-neighbour screening**, clearly tagged `customEdgeRule` (Cirrus documentation is not sufficiently detailed to claim identical endpoint implementation).

**Path B — Two-band shared peak:** For adjacent bands `i` and `i+1`, require:

1. Both measured centre frequencies are consecutive 1/3-octave bands.
2. Both levels are valid and `abs(L[i] - L[i+1]) <= 3.0 dB`.
3. The **outer lower** neighbour `i-1` and **outer upper** neighbour `i+2` are both present, truly adjacent and valid.
4. `L[i] - L[i-1] >= T(i)` **AND** `L[i+1] - L[i+2] >= T(i+1)` (evaluate the threshold for **each member's own frequency group**, especially across a group boundary).
5. Emit **one** `pairedPeak` detection, with both bands recorded. The **higher level** of the pair is its **primary frequency-band label**; if exactly tied, use the lower-frequency band for stability. Mark **both bars** as part of that tonal feature, and distinguish primary from supporting band in the info panel.
6. If a candidate also passes Path A, **deduplicate** overlapping representations of the same feature. Preserve independent non-overlapping peaks. For overlapping pair candidates, choose the valid pairing with the largest limiting threshold margin; tie-break by larger primary dB level, then lower frequency.

Do not misdescribe a `pairedPeak` detection as **two independent tones**. Conversely, if two **separate** peaks pass elsewhere, return both independent detections and highlight all relevant bars.

### 7.3 Custom Rules

Editable group ranges and thresholds, `pairDifferenceMaxDb` (default 3), enable/disable Path A, enable/disable Path B, edge handling, weighting, window, optional persistence and explicit band eligibility. Show **“Cirrus-inspired (custom)”**, not “Cirrus validated”.

**Example:** `800 Hz=50`, `1000 Hz=62`, `1250 Hz=61`, `1600 Hz=49` dB. The middle two differ by **1 dB**; outer gaps are **12 dB** and **12 dB**; both exceed the **6 dB** rule. Emit **one two-band tone feature**, primary at **1000 Hz**, supporting band **1250 Hz**.

---

## 8. Method 4 — BS 4142:2014+A1:2019, Annex C

**Full name:** *BS 4142:2014+A1:2019 — Methods for rating and assessing industrial and commercial sound, Annex C (informative): Objective method for assessing the audibility of tones in sound — One-third octave method*.

**Purpose:** Identify a prominent discrete tone in industrial/commercial sound using time-averaged Z-weighted one-third-octave spectra. The complete BS 4142 assessment also considers source-specific sound, background sound and context; this module implements the **Annex C tonal-detection component only**.

### 8.1 Reference Preset

| Candidate nominal centres | Threshold | Required neighbours |
|---|---:|---|
| 25–125 Hz | 15 dB | Two |
| 160–400 Hz | 8 dB | Two |
| 500–10,000 Hz | 5 dB | Two |

- Use **LZeq,T**, averaged over the **time the tone is present** for the Annex C comparison. Maintain the correct observation/time basis.
- Do **not** assess a candidate with only one adjacent band under Reference Preset.
- In the BS 4142 framework, when the Annex C one-third-octave method identifies tonal character, the prescribed **character correction is +6 dB** in the relevant **rating-level assessment** (BS 4142 section 9.3.2); this is **not** an instruction to add 6 dB to measured spectrum bars or to multiply +6 for each tone.
- Display: `Annex C tone detected: Yes/No` and, where appropriate, **“Potential BS 4142 tonal correction: +6 dB; apply only within a complete, applicable BS 4142 rating assessment.”** If the source-specific/receptor assessment is not available, label it as advisory, **not an automatically determined rating level**.

### 8.2 Custom Rules

Allow custom frequency groups/thresholds, band range, analysis window, weighting and edge behavior, but mark all modified results **“BS 4142-inspired custom screening — not Annex C Reference Preset”**. Never automatically assign the BS standard's +6 dB correction to modified custom detection as if it were a standard result.

---

## 9. Method 5 — French Marked Tonality (NF S 31-010)

**Full name:** *NF S 31-010 — Acoustics: Characterization and Measurement of Environmental Noise; French “Tonalité marquée” (marked tonality) one-third-octave screening as referenced in French environmental-noise regulations*.

**Purpose:** Identify a frequency band that rises above **each of its four nearest 1/3-octave neighbours**: two lower and two higher frequency bands.

### 9.1 Reference Preset

| Candidate nominal centres | Required difference versus **each** of four neighbours |
|---|---:|
| 50–315 Hz | 10 dB |
| 400–1,250 Hz | 5 dB |
| 1,600–8,000 Hz | 5 dB |

Use **unweighted/Z one-third-octave data** with **at least 10 seconds valid acquisition**. For candidate `i`, check physical neighbours `i-2`, `i-1`, `i+1`, `i+2`. Each must be present and valid:

`D_-2=L[i]-L[i-2]`, `D_-1=L[i]-L[i-1]`, `D_+1=L[i]-L[i+1]`, `D_+2=L[i]-L[i+2]`.

**Reference pass:** `min(D_-2, D_-1, D_+1, D_+2) >= T(i)`.

- **Not** an arithmetic average of the four neighbour levels.
- Do not silently reduce this to only two neighbours at the first/last available band.
- Bands **outside** the candidate frequency range can still be required as comparison neighbours; for example, assessing **50 Hz** requires 31.5 and 40 Hz below it, plus 63 and 80 Hz above it.
- The rule above detects *marked tonality in the chosen spectrum*. Whether a detected tone must persist for **30% of the operation/reference duration** is a **separate regulatory application question**; expose optional persistence reporting but do not bake one universal 30% compliance conclusion into every assessment.

### 9.2 Custom Rules

Offer editable threshold groups, candidate-band ranges, minimum integration time, comparator count and optional persistence criterion. If neighbour count is changed from 4 or the acquisition condition is relaxed, clearly label **“French-inspired custom screening”** and **never** call it a reference French marked-tonality result.

**Example:** `630=49`, `800=51`, `1000=63`, `1250=53`, `1600=50` dB. The differences from 1000 Hz are **14, 12, 10 and 13 dB**, all at least **5 dB**. With at least **10 s** valid data, flag **1000 Hz**.

---

## 10. Shared Custom Rules editor and defaults

### 10.1 Required controls

1. **Profile type:** Method 1: **four immutable named built-in presets** (default `Balanced Low-Frequency (Recommended)`) plus **Custom Rule Set** (editable clone of any preset). Methods 2–5: `Reference Preset` / `Custom Rules`.
2. **Band groups:** Add/delete/rename groups; select **individual nominal 1/3-octave bands** and/or continuous start/end intervals; drag ranges if convenient.
3. **Threshold:** Numeric dB per group; default valid input **0–40 dB** as a UI safety range, with broader engineering values permitted only via validated advanced mode; step 0.5 dB (editable precision at least 0.1 dB).
4. **Candidate eligibility:** Enable/disable bands, with a visible **assessed / excluded / unavailable** map. An excluded band remains available for comparison if measured.
5. **Neighbour policy:** `Two adjacent bands` (standard-style), `One neighbour at measured spectrum endpoints only` (Method 1 default), and `Four neighbours` (French reference). Changing a standard's policy switches it to custom.
6. **Data source:** `Z-weighted Leq` preferred. Do not offer unsupported metrics as if they were equivalent; invalid source switches produce an explanation.
7. **Analysis interval:** **Live display runs immediately on each incoming valid frame**; 10 s is a default **validated analysis interval**, not a prerequisite to drawing detections. Configurable if mode permits; French reference needs ≥10 s for a validated outcome.
8. **Optional persistence/debounce:** live detections are **always computed and shown immediately** (no delay by default). Any optional debounced/stable state is a **separate badge/event history layer**, never a filter that hides the raw live result unless a user explicitly opts in to an alternative view.
9. **Method 3 extra:** paired-band rule toggle, 3.0 dB maximum difference, pair overlap/deduplication policy.
10. **Actions:** `Restore Built-In Preset` (Method 1) / `Restore Reference Preset` (Methods 2–5), `Duplicate as Custom`, `Save Profile`, `Export/Import Config`, `Show Rules`, `Run Test Vector`.

### 10.2 Validation principles

- Reject **NaN**, infinities, unreasonable numeric values, invalid group range order, overlapping contradictory assignments, duplicate nominal bands and inconsistent source weighting/interval.
- Do not allow `Reference Preset` fields to be edited in place.
- If a band is unassigned in custom mode, either require explicit `Excluded` assignment or block saving. **Never silently invent thresholds**.
- Distinguish **measured bands** vs **bands selected for assessment** vs **comparison-only neighbour bands**.
- Configuration changes should recompute the current available spectrum **without instrument reconnection**, if existing data suffice.
- Save a **config version** and stable hash/ID with exported results, in addition to method ID and human-readable label.

### 10.3 Suggested internal profile keys

The Method 1 recommended default is shown below. **Do not ship the previous 15 dB threshold across 1–20 Hz**. Use explicit canonical nominal band assignment, and serialize IDs in addition to labels.

```json
{
  "schemaVersion": 2,
  "methodId": "cea_extended_iso",
  "profileId": "cea_balanced_lf",
  "profileLabel": "Balanced Low-Frequency (Recommended)",
  "profileCategory": "builtin_custom_method",
  "customized": false,
  "spectrum": {"bandwidth": "oneThirdOctave", "weighting": "Z", "metric": "LeqOrTaggedLiveMetric"},
  "analysis": {
    "updateOnEveryValidSpectrumFrame": true,
    "liveHighlightDelayMs": 0,
    "validatedWindowSeconds": 10,
    "liveResultsAreProvisionalUntilValidated": true
  },
  "neighborPolicy": {"interiorRequired": 2, "endpointRequired": 1, "allowSkippingMissingBands": false},
  "thresholdGroups": [
    {"id": "infra_1_5", "nominalBandsHz": [1, 1.25, 1.6, 2, 2.5, 3.15, 4, 5], "thresholdDb": 25},
    {"id": "infra_6p3_20", "nominalBandsHz": [6.3, 8, 10, 12.5, 16, 20], "thresholdDb": 20},
    {"id": "low_25_125", "nominalBandsHz": [25, 31.5, 40, 50, 63, 80, 100, 125], "thresholdDb": 15},
    {"id": "mid_160_400", "nominalBandsHz": [160, 200, 250, 315, 400], "thresholdDb": 8},
    {"id": "high_500_10k", "startNominalHz": 500, "endNominalHz": 10000, "thresholdDb": 5},
    {"id": "extended_high", "nominalBandsHz": [12500, 16000, 20000], "thresholdDb": 5}
  ],
  "optionalBand": {"nominalHz": 0.8, "enabled": false, "customThresholdDbWhenEnabled": 25},
  "candidateBandOverrides": {},
  "presentation": {"focusMode": "stablePrimary", "outlineWidthLogicalPx": 3},
  "metadata": {
    "isOfficialCeaRule": false,
    "lowFrequencyThresholdsBelow25HzAreProjectChoices": true,
    "sourceBenchmarks": ["ISO1996-2:2017 Annex K", "Cirrus TN32 v1.4 section 2.2.2"]
  }
}
```

The example is an **internal app schema**, not an actual HBK Web-XI request body. A parser must canonicalize the `high_500_10k` range into each individual nominal centre band when evaluating, validating or exporting a profile. The 0.8 Hz option must **not** become automatically enabled merely because hardware can measure it.

## 11. Live user interface and visual interaction requirements

### 11.1 Main spectrum

**Hard real-time display requirement:** The live chart, detected-band bar borders, selected/focused band and tone information fields must be derived from the **same newest coherent spectrum frame**. Schedule one coordinated UI state transaction per accepted spectrum update; neither a 10 s analysis window nor a persistence timer may defer the live response. The app can only update as fast as usable frames are actually provided by the instrument. Show `Updated <relative time>` and `Live · preliminary` as needed; if frames cease, show `Stale` rather than maintaining an apparently active detection.

- Reuse the app’s existing spectrum chart widget; **do not render a second competing graph**. Add a tonal-analysis overlay or semantic selection layer to the existing columns.
- For **every detected tone band**, draw a **3 logical-pixel outer border** (approx. 3 physical pixels if the chart renderer uses physical pixels; standardize in Flutter logical pixels and account for screen DPI). Use **white** in dark theme and **black** in light theme. Ensure borders are visible above the bar fill and do not change bar widths/axis positions.
- For Method 3 `pairedPeak`, outline **both** contributing bands and display a small linking indication/paired label; mark one as the primary band. Do not display it as two independent detections.
- Use an accessible **tone badge/icon**, screen-reader text and a second non-colour signal; selection must remain visible for colour-vision deficiencies.
- When two or more separate tones exist, **all** their corresponding columns must have simultaneous outlines; a separate **primary focus state** may accent one bar without hiding any other selection. Numerical info must update on **each received frame** even if the primary selection stays pinned.

### 11.2 Focus and scroll management

- **On first valid detection** or a meaningful change in the set of detections, bring the **primary** band into view **within the custom app spectrum**, and set detail-panel focus.
- Choose primary deterministically: a user-pinned tone first; otherwise maximum `margin` above threshold; tie-break by higher level, then lower frequency. Keep the same primary while it remains detected to prevent focus jumping.
- **Never auto-pan/scroll on every incoming frame**; auto-focus only when first detected, primary disappears, user taps `Next tone`, or the user requests `Focus detected tones`.
- Manual graph selection or user-pinned band must remain in control until unpinned; do not steal input focus from a text field or editor.
- Buttons: `Focus all tones`, `Previous tone`, `Next tone`, `Pin/Unpin focus`, `Show neighbours`, `Pause display` and `Export`. Where graph viewport is narrow, keep selected tones in a horizontal scrollable strip, or allow `Focus all` zoom.

### 11.3 Tone detail info panel (required fields)

For each detection, show:

| Display field | Example |
|---|---|
| Method / profile | CEA-Style Extended ISO / Balanced Low-Frequency (Recommended) |
| Analysis mode | LIVE · preliminary — Z-weighted, 1/3-octave short Leq |
| Date/time and window | Last coherent spectrum timestamp and actual source integration window (e.g., 1 s; validated interval: pending) |
| Tone feature | Single band or paired-band peak |
| Primary centre frequency | 1,000 Hz |
| Primary band level | 63.0 dB |
| Lower neighbour(s) | 800 Hz: 51.0 dB |
| Upper neighbour(s) | 1,250 Hz: 53.0 dB |
| Individual gaps | 1000−800 = +12.0 dB; 1000−1250 = +10.0 dB |
| Applicable threshold | 5.0 dB (500–20,000 Hz group) |
| Limiting gap / headroom | 10.0 dB / **+5.0 dB** above threshold |
| Result | **DETECTED** |
| Special rule, if applied | Extended range / endpoint comparison / paired-band rule |
| Source and quality | HBK 2255 / complete frame / no overload; low-frequency caution if <25 Hz |

Allow expansion into a **Neighbour Comparison** table with `Frequency`, `Measured level`, `Difference from candidate`, `Required difference` and `Pass?`. Show the **actual measured centre frequency** if exact metadata differs from nominal, and make nominal/exact frequency distinction available in details. For French method show **all four** gaps. For pair detection show **both member levels and both outer neighbour gaps**.

**No tones:** `No tonal peaks detected in assessable bands [and any limitation notice]`.  
**Incomplete:** `Cannot assess some/all bands: missing neighbour / unsupported window / frequency weighting / invalid data`.  
**Disconnection:** keep last result optionally greyed with **“Stale — last updated ...”**, not as a fresh detection.

### 11.3a Synchronous live event/update flow

```text
onIncomingSpectrum(frame):
  if stale/out-of-order/invalid -> show explicit quality or stale state; do not draw false tones
  normalize frame and resolve selected method + selected built-in/custom profile
  compute all live candidate results directly from newest coherent frame
  publish one atomic UI state:
     current spectrum columns
     detected-band IDs / 3 px outlines
     primary selected-band focus (stable selection policy)
     live details (source and neighbour levels, both dB gaps, threshold, margin)
     live/preliminary badge, timestamp, data-quality notices
  if independently accumulated completed validated window is ready:
     compute and publish distinct validated result without hiding live result
```

Implement with the app's existing state-management/reactive infrastructure (e.g. Flutter `Stream`, Bloc, Riverpod, ChangeNotifier, ValueNotifier) as appropriate. State changes should update the *existing* graph rather than creating a second instrument graph. Avoid double subscription and expensive rescanning on widget build; compare canonical band keys and memoize the threshold map. Recompute immediately when the user changes a preset, weighting or method, using the latest suitable cached frame.

### 11.4 Multi-tone status and history

- Header: `Tones detected: N` where **N counts distinct features**, not highlighted bars. For paired features, optionally show `N features / M marked bands`.
- Display a scrollable tone list sorted by frequency (allow prominence sort), select any entry to focus its bar.
- Optional event history: frequency, onset/offset, duration, percentage of **valid observed** interval that the rule passed, configured method/profile and band levels. Do not infer a 30% French regulatory compliance condition unless the applicable measurement/reference duration is provided.
- On `Pause display`, freeze chart **and** tone-selection display while the acquisition service may continue collecting; `Resume` should update coherently.

---

## 12. Language-neutral processing design for a coding agent

### 12.1 Separation of concerns

```text
HBK Web-XI / other SLM / test fixtures
      ↓
Transport adapter (REST setup + WebSocket/bin stream decoding as documented)
      ↓
Normalized SpectrumFrame + instrument capability/quality metadata
      ↓
Spectral validator and canonical 1/3-octave band mapper
      ↓
Time-window aggregator (valid disjoint Leq intervals, energy average)
      ↓
Method engine (pure calculations; no widgets/network code)
      ↓
ToneAnalysisResult (all detections, per-band statuses, reasons)
      ↓
App state / event timeline / exporter
      ↓
Existing spectrum chart overlay + tone info panel + controls
```

### 12.2 Core types

```text
enum MethodId { ceaExtendedIso, isoAnnexK, enhancedIsoCirrusInspired,
                bs4142AnnexC, frenchMarkedTonality }
enum ProfileMode { builtinPreset, referencePreset, customRules }
# Method 1 built-in preset IDs: cea_balanced_lf, cea_cirrus_benchmarked_lf,
# cea_sensitive_lf, cea_high_selectivity_lf; plus cea_custom.
enum AnalysisStatus { detected, notDetected, insufficientData,
                      pendingWindow, dataUnreliable, stale, disconnected }
enum FeatureType { singleBand, pairedPeak }

SpectrumBand {
  nominalCenterHz, exactCenterHz?, levelDb, isValid,
  overload?, underRange?, qualityFlags[]
}
SpectrumFrame {
  instrumentId, measurementId, timestampUtc, intervalStart, intervalEnd,
  sequence, bandwidth, weighting, metric, bands[], metadata
}
MethodConfig {
  methodId, profileMode, thresholdGroups[], candidateBandOverrides,
  allowedFrequencyBands, neighborPolicy, weighting, validatedWindowSeconds,
  liveUpdateOnEveryValidFrame, pairedPeakSettings?, displayPersistence?, configVersion
}
ToneDetection {
  detectionId, featureType, primaryBandHz, supportingBandHz[],
  sourceBandLevelsDb[], comparisonBands[], comparisonsDb[],
  thresholdDbPerComparison[], minMarginDb, passed, specialRules[],
  windowStart, windowEnd, qualityFlags[]
}
ToneAnalysisResult {
  methodId, profileId, profileFingerprint, frameTimestamp,
  status, detections[], candidateStatuses[], warningMessages[],
  assessedBands[], unassessedBands[], evidenceMetadata
}
```

### 12.3 Reference algorithm (pseudocode)

```text
function analyze(frame, config):
    validate profile and frame format
    bands = normalizeAndSortByCanonicalThirdOctaveIndex(frame.bands)
    verify frame weighting/metric/interval and per-band quality
    if frame itself is unusable: return DATA_UNRELIABLE
    # Live engine always runs immediately; validated-window engine separately returns PENDING_WINDOW.

    findings = []
    candidateStatuses = []
    for each band b in bands:
        if !eligibleCandidate(b, config): continue
        threshold = effectiveThresholdForBand(b, config)
        if no threshold: mark NOT_ASSESSED; continue

        neighbors = actualAdjacentBands(b, countAccordingToMethod)
        # Must be consecutive physical 1/3-octave bands, not simply the
        # nearest available index in a sparse/filtered array.
        if missing required neighbors:
            mark NOT_ASSESSED with reason
            continue
        gaps = [b.levelDb - n.levelDb for n in neighbors]
        passed = every(gap >= applicableThreshold for gap in gaps)
        record candidate evidence and reason
        if passed: findings.add(singleBandDetection(b, neighbors, gaps))

    if config.methodId == enhancedIsoCirrusInspired and pairRuleEnabled:
        for each consecutive pair (left, right):
            if !both eligible or abs(left.db-right.db)>pairTolerance: continue
            outerLeft = bandOneStepBelow(left)
            outerRight = bandOneStepAbove(right)
            if missing/invalid either outer neighbour: continue
            d1 = left.db - outerLeft.db
            d2 = right.db - outerRight.db
            if d1 >= threshold(left) and d2 >= threshold(right):
                findings.add(pairedPeak(left,right,outerLeft,outerRight,d1,d2))
        findings = deduplicateOverlappingFindingsDeterministically(findings)

    return aggregateAllFindingsPlusCoverageAndQuality(findings, candidateStatuses)
```

**Required French adjustment:** For Method 5, `countAccordingToMethod = 4`, with exactly **two** on either side; not arbitrary four nearest by absolute frequency. For Method 1 and Method 3 custom edge handling, `countAccordingToMethod` is two for interior bands, one only for the actual measured outer endpoints. For ISO/BS reference modes, always two even if at endpoint.

**Important precedence for quality checks:** Never emit a detected result from overload, untrusted below-range or insufficiently integrated data simply because a numerical comparison passes. To preserve responsiveness, live *provisional* detections may be shown **only when clearly marked** and must remain distinct from a validated interval result.

### 12.4 Multi-tone and deduplication rules

- `singleBand` A and `singleBand` B at **different isolated frequencies** both pass → return A **and** B.
- `pairedPeak` covering `[i,i+1]` and `singleBand` at `i` or `i+1` → prefer the strongest corresponding paired feature **only when clearly the same spectral feature**; do not remove a genuinely separate detectable peak farther away.
- Two overlapping pairs, e.g. `[i,i+1]` and `[i+1,i+2]` → select deterministic highest-margin representation; retain discarded pair evidence as a debug trace if needed.
- Do not let the chart’s single `focusedBand` be confused with the multi-valued `detectedBandIds` set.

---

## 13. HBK Open API / Web-XI integration guidance

**Vendor facts:** HBK's Open Interface for **HBK 2255 and B&K 2245** uses **Web-XI** with REST/JSON for settings and commands, and WebSocket/binary streams for time-stamped live measurement data, including spectra. Frequency analysis, fast logging and low-frequency data depend on instrument mode, device firmware, installed software licences, microphone and selected parameters.

**Integration instructions — do not invent endpoints:**

1. Start with the **actual Web-XI protocol specification and the HBK example repository** linked in §17. Verify stream IDs, subscriptions, message format, units, parameter naming, available spectrum formats and device capabilities from that documentation and from a real device.
2. Discover and cache device capabilities: available 1/3-octave levels, frequency range, Z-weighted spectrum support, integration periods, setup modes, licences, microphone identity/response and data-quality flags.
3. Subscribe to a documented live third-octave stream or fetch recorded short-interval spectra using supported APIs. Implement connection retry, reconnect resubscription, timeouts, stale-data detection, monotonic sequence checking, out-of-order frame handling and session reset.
4. Normalize **actual** spectrum bins; never populate nonexistent low bands with zero or extrapolated levels. Make any unavailable frequency band visible as `Unavailable` and omit it from candidate evaluation.
5. Run the tonal engine on incoming normalized spectra **client-side**. Method changes and UI focus updates should ordinarily **not** modify the instrument's physical measuring state.
6. If the desired stream requires changing instrument measurement configuration, use **only documented Web-XI setup commands**, seek explicit user approval if a measurement will be interrupted, and preserve/restore configuration as appropriate.
7. Avoid reusing cumulative Leq snapshots as independent subintervals. Confirm precisely which measure the stream supplies (instantaneous LF/LS vs short Leq vs cumulative Leq).
8. Preserve time-stamped analysis evidence alongside source instrument readings. Distinguish `simulated`, `live` and `replayed` datasets.

**Do not guarantee** that all HBK devices can stream 1 Hz bands, that all licences expose frequency analysis, or that the SLM **hardware** can be commanded to select a spectrum bar. Those are capability checks, not assumptions.

### Dart / Flutter implementation notes (optional, not prescriptive)

- Keep the detection engine as a **pure Dart package/module** (or equivalent language-agnostic library), independent of Flutter widgets. Use immutable typed models and explicit null/invalid states.
- Use a repository/adapter for Web-XI binary decoding, a spectrum-normalization layer, and a separate state-management layer (Riverpod, Bloc, ChangeNotifier or existing project pattern).
- Process frame comparisons at input rate if required, but throttle **UI repaint**, e.g. 5–10 fps as a starting performance target while recording every source interval needed for accurate logs.
- Avoid running expensive chart logic in the high-rate WebSocket callback; isolate or background worker for any heavy aggregation on supported platforms. Correctness is more important than a fixed refresh rate.
- In a custom-painted chart, draw 3-logical-pixel strokes at **column bounds** with contrast determined by `ThemeData.brightness`; account for device pixel ratio and clipping. Expose semantic labels and tap targets independent of thin bar widths.
- Keep a `Set<BandId> detectedBandIds` plus `BandId? primaryFocusedBand`; **do not** model tones as a single selected index.
- In Flutter widget tests, test theme changes, tap/keyboard navigation, chart scroll, focus stability, multiple simultaneous outlines and information-panel updates.

---

## 14. Verification tests and acceptance criteria

**Use deterministic fixture spectra, not screenshots, as the calculation oracle.** All unspecified bands in a test must have deliberately valid levels or be marked unavailable; tests shall not infer unseen data. For the numerical test vectors below, use nominal 1/3-octave sequence, valid Z-weighted time-averaged bands and a sufficient completed analysis interval unless otherwise indicated.

| Test ID | Test input / condition | Expected result |
|---|---|---|
| **T01** | App fresh install | Method **1** / **Balanced Low-Frequency (Recommended)**, immediate live-update mode enabled |
| **T02** | Method 1 default: `1 Hz=68`, `1.25 Hz=40`; 1 Hz is lowest available | Detect **1 Hz**, one-neighbour gap **28 dB**, threshold **25 dB**, endpoint and infrasound notices |
| **T03** | Method 1: `20 kHz=71`, `16 kHz=65`; 20 kHz is last available | Detect **20 kHz** with **6 dB** difference vs **5 dB** project-extension threshold; mark extended high range |
| **T04** | Method 1: isolated 100 Hz and 1000 Hz peaks each pass | Return **two separate detections** and outline **both** graph bars |
| **T05** | Method 1: only one valid measured band | `INSUFFICIENT_DATA`, no false positive |
| **T06** | ISO Reference: `800=51`, `1000=63`, `1250=53` | Detect 1000 Hz; gaps **12/10 dB**, threshold **5 dB** |
| **T07** | ISO Reference: 25 Hz candidate measured but its required 20 Hz neighbour missing | 25 Hz **NOT_ASSESSED**; **do not** use one-sided pass |
| **T08** | ISO Reference: candidate at 12.5 kHz is high compared with neighbours | **Do not evaluate** as an ISO Reference candidate (>10 kHz) |
| **T09** | Cirrus-inspired: `800=50`, `1000=62`, `1250=61`, `1600=49` | **One paired-peak feature**; two outlined bars; primary 1000 Hz; both outer gaps **12 dB**; pair difference **1 dB** |
| **T10** | Cirrus-inspired: pair levels differ **3.0 dB** and outer comparisons pass | Inclusive pair detection succeeds |
| **T11** | Cirrus-inspired: pair differ **3.1 dB** | Paired rule fails; single-band path evaluated separately |
| **T12** | BS Reference: 1000 Hz passes Annex C, measured on relevant LZeq interval | Tone detected; display **potential +6 dB BS rating correction**, **not** modify measured bar levels |
| **T13** | French: `630=49, 800=51, 1000=63, 1250=53, 1600=50`, valid ≥10 s | Detect 1000 Hz; four gaps **14/12/10/13 dB**, threshold **5 dB** |
| **T14** | Same French spectrum but only **8 s** valid data | `PENDING_WINDOW`; **not** a completed reference detection |
| **T15** | French: a required second neighbour missing | Candidate **NOT_ASSESSED**, not two-neighbour fallback |
| **T16** | A middle band missing in otherwise complete sequence | Do **not** skip the missing physical neighbour to test a peak |
| **T17** | One valid level exactly at required dB difference | Pass (`>=`, not `>`) |
| **T18** | User attempts to edit built-in (Method 1) or reference (Methods 2–5) profile | Locked presets remain unchanged; user duplicates into **Custom Rules** and edits the clone |
| **T19** | CEA Custom: move 20 Hz from 20 dB group to a 12 dB group | Updated effective threshold applies **only to designated bands**, comparison neighbours remain physical |
| **T20** | CEA Custom: conflicting/overlapping band groups | Validation error; do not save or silently resolve |
| **T21** | Two independent detections in dark theme | Both outlined **white ~3 px**, detail list shows two features, stable focus |
| **T22** | Two independent detections in light theme | Both outlined **black ~3 px**, detail list shows two features |
| **T23** | User manually focuses band or opens editor | Auto-focus does not repeatedly steal focus on each frame |
| **T24** | Stream disconnects | Last detections labelled **stale**; not represented as current |
| **T25** | Instrument lacks <12.5 Hz bands | No synthesized 1–10 Hz readings; unavailable status and limited method coverage |
| **T26** | A- and Z-weighted levels present simultaneously | No cross-weight comparisons; results carry selected weighting |
| **T27** | Cumulative Leq stream sampled repeatedly | No invalid energy averaging of overlapping cumulative intervals |
| **T28** | Method/profile switched without live hardware reconfiguration | Engine recomputes against same compatible normalized snapshot; selected label updates |
| **T29** | Candidate level invalid due to overload or under-range | Candidate `NOT_ASSESSED` or `DATA_UNRELIABLE` depending on scope; never an unqualified detection |
| **T30** | 1/3 octave chart zoom changes | Physical endpoints remain actual data endpoints, not new viewport edges |


| **T31** | Balanced default at 3.15 Hz: `2.5=46,3.15=74,4=48` | Detect 3.15 Hz, gaps 28/26 dB, threshold **25 dB** |
| **T32** | Balanced default at 8 Hz: `6.3=49,8=70,10=48` | Detect 8 Hz, gaps 21/22 dB, threshold **20 dB** |
| **T33** | Balanced default at 20 Hz: `16=56,20=77,25=60` | **NOT DETECTED** because 17 dB < 20 dB; group boundary uses real 25 Hz neighbour |
| **T34** | Balanced default at 25 Hz: `20=56,25=73,31.5=56` | Detect 25 Hz, gaps 17/17 dB, threshold **15 dB** |
| **T35** | 1–25 Hz canonical-band coverage | Exactly all **15 nominal centres** 1,1.25,1.6,2,2.5,3.15,4,5,6.3,8,10,12.5,16,20,25 supported; no fake 22 Hz group |
| **T36** | Compare all Method 1 locked profiles | Balanced **25/20**, Cirrus-Benchmarked **25/18**, Sensitive **20/18**, High-Selectivity **30/25** dB at 1–5/6.3–20 respectively; high groups unchanged |
| **T37** | Switch Method 1 profile with cached valid frame, no fresh data | Immediately recompute and repaint from cached frame, without reconnect or window hold |
| **T38** | Change live tone gaps from one incoming coherent frame to the next | 3 px outlines and **all** displayed differences/threshold margins update together on receipt, without 10 s delay |
| **T39** | Only 1 s valid snapshot available, method normally reviews 10 s | Show **LIVE · preliminary** detection now; completed validated interval remains pending |
| **T40** | Method 1 0.8 Hz present in device but not enabled | No candidate result at 0.8 Hz by default; if enabled as custom, demand explicitly defined threshold |
| **T41** | Very-low band unreliable (wind/under-range/mic response) | Flag quality/omit invalid data; do not treat a numerical peak as confirmed tonal audibility |
| **T42** | Custom split at 12.5 Hz and alternative profile selection | Custom group applies to chosen nominal bands, reference profiles unmodified, and profile ID/threshold source exported |

**Release gate:** Unit tests for **T01–T42**, all method calculators and boundary cases, one device-stream integration test, one disconnected/replay test, and UI/widget tests verifying simultaneous outlines, colour contrast and stable focus. Confirm any standard-referenced method against authoritative worked examples and the licensed text before claiming formal methodological conformity.

---

## 15. AI coding agent — required implementation instructions

> **Implement the following in the EXISTING SLM app; do not replace unrelated measurement features or redesign the existing spectrum module. Treat this document as a functional specification.**

### Phase A — inspect, plan and isolate changes

1. **Inspect the repository first.** Find existing live 1/3-octave chart, SLM/Web-XI connection and stream decoder, band mapping, measurements, settings persistence, theme handling, selection/focus state, status indicators, export, and automated tests.
2. Identify exact incoming spectrum metric(s), frequency weighting, centre-frequency metadata, licence/capability gating and whether data represent short Leq intervals, cumulative Leq or F/S displays. Document verified findings; **do not guess Web-XI method names or binary field layouts**.
3. Provide a brief change plan identifying files/components/modules to reuse and any unresolved transport limitations. Preserve existing visual style and platform conventions.

### Phase B — build the independent domain engine

4. Add immutable/canonical models for spectral frames, method definitions, frequency-group threshold maps, profile settings, per-band assessment results and detected features.
5. Create separate strategies/functions for the five methods with **one shared adjacency/validation engine**. Ship Method 1 with **four immutable named presets + editable Custom Rule Set**, and Methods 2–5 with an immutable Reference Preset plus editable Custom Rules. Version presets and persist stable IDs.
6. Apply correct input/interval/quality checks and physical 1/3-octave neighbours. Implement frequency-group editing, disjoint threshold assignment and clear not-assessed reasons.
7. Implement Method 1 **full 1–25 Hz band coverage**, exact 25/20/15/8/5 dB Balanced default grouping, three alternative named LF presets, first/last-band one-neighbour rules, Method 3 paired-peak logic, French four-neighbour logic and BS correction **as explanatory rating metadata only**. Include source-attribution caveats for nonstandard thresholds.
8. Produce **all** detections with complete traceable comparison evidence. Do not stop at the strongest tone.

### Phase C — connect data and build UI

9. Connect the engine to **existing live spectral data**. Avoid introducing an unnecessary second stream if current data suffice. Reject unsupported/invalid source configurations clearly.
10. Add method/profile menus, custom-rules frequency groups editor and per-band threshold preview. Initialize first use to **Method 1 + Balanced Low-Frequency (Recommended)**; changing profile recomputes cached spectrum immediately.
11. Overlay **white (dark theme) / black (light theme), ~3 px** selected-bar borders on the current 1/3-octave plot. Multi-select all tone bars; focus one primary bar without clearing others. Add distinct paired-peak indication.
12. Add a responsive details panel showing measured dB, all neighbour values/differences, threshold, decision, method, profile, metric/weighting, window and quality. Provide tone list and keyboard/touch navigation.
13. On **every incoming valid coherent frame**, publish synchronized live graph outlines and numerical tone details **without mandatory averaging delay**. Make primary-focus changes event-driven/stable; do not repeatedly auto-scroll or steal user input focus. Keep validated-window output distinct from preliminary live detections.
14. Add robust settings persistence, reproducible exports, capability warnings, stream disconnection/stale handling, optional replay, no fabricated low-frequency bands.

### Phase D — test, document and review

15. Write unit tests and fixture datasets for **T01–T42**. Run existing app tests and fix regressions.
16. Verify real device access and sample Web-XI message interpretation where available; do not block offline module tests on a device.
17. Add user-facing explanatory help and caution that custom rules are not official standards. Include sources and assumptions in developer docs.
18. Report files changed, design decisions, default settings, tests passed/failed, device-dependent unknowns, and any departure from this document.

### Non-negotiable constraints

- **Do not** invent HBK API routes, protocol semantics, data capabilities or legal compliance claims.
- **Do not** compare non-adjacent bands to compensate for missing data.
- **Do not** overwrite the measured dB levels with tonal penalties.
- **Do not** present a 1/3-octave **band centre** as a precisely measured pure-tone frequency.
- **Do not** change reference profiles to match altered custom profiles.
- **Do not** lose the **second/third simultaneous tone** through a single-selection UI model.
- **Do not** represent a short-period live preview as a verified formal assessment.
- **Do not** silently apply low-frequency assessments outside the tested microphone/device response.

---

## 16. Implementation questions / decisions to confirm

The module can be built with the defaults above **without waiting for these answers**; they identify decisions worth confirming before final acceptance.

1. **CEA name:** Does “CEA” specifically mean the **Central Environmental Authority of Sri Lanka**? Is “CEA-Style” an approved internal UI label, or should it be shown as **“Extended ISO — Custom”** to avoid implying endorsement?
2. **Target hardware:** Is the first supported instrument **HBK 2255 only**, or also **B&K 2245 / HBK 2225 / RION / another SLM**?
3. **Web-XI data:** Does the existing app currently receive **Z-weighted 1/3-octave Leq** spectra, **LZF/LZS** real-time spectra, or both? At what intervals? Are time stamps and band centres available?
4. **Hardware configuration (nonblocking deployment check):** The **application must support 1–25 Hz**, independent of the currently attached device. At runtime, query the **actual** HBK 2255 low-frequency setup, BZ-7452/Infrasound options, microphone response, validity and availability. Show unavailable bands rather than requesting the user to redefine the app design. Actual device-specific supported range remains a capability check, not an open design question.
5. **CEA low-frequency rule — DECIDED:** Support every nominal **1–25 Hz** band. Use **25 dB at 1–5 Hz** and **20 dB at 6.3–20 Hz** for the recommended default, plus the three alternative named profiles and editable custom grouping in §5. Only the optional **0.8 Hz** band remains a selectable advanced option.
6. **Live response — DECIDED:** Update **highlighting, focus and detailed numerical information immediately** from the newest valid coherent spectrum. No 10 s hold/debounce by default. Validated-window results are separate; never present a preliminary update as a completed standards assessment.
7. **Weighting:** Is **Z-only** acceptable in reference modes, and should **A-weighted exploratory/custom screening** be supported for Methods 1–3?
8. **Cumulative vs short interval:** Does the app have **independent short-period Leq spectra** or only a running Leq since measurement start? This determines whether an accurate rolling window can be reconstructed.
9. **Method 3 pairing:** Should **both bars** of a two-band shared peak be outlined while reporting one tonal feature (recommended), or only the higher primary band?
10. **Focus behavior:** If three tones are detected, should **strongest threshold margin** be focused first (recommended), or highest absolute SPL? Should focus change only on new detection events?
11. **French regulatory conditions:** Are the French methods intended for **screening only**, or is a specific French decree with a **30% tonal-presence rule** applicable to your reports?
12. **Persistence/events:** Are time history, onset/offset events, a tone-presence percentage, screenshots, CSV and JSON exports needed in the initial release or a later phase?
13. **UI framework:** Is the graph built with **Flutter CustomPainter**, `fl_chart`, Syncfusion, another Dart library, or a web chart? Is there already a selectable-band cursor mechanism?
14. **Configuration scope:** Are rule profiles saved per user, per SLM, per measurement project or per app installation? Should named profiles be shareable between devices?
15. **Metrological validity:** What rule should be applied when a band is below the microphone's rated response, below instrument noise floor or flagged under-range? The recommended default is **not assessed** plus warning.

---

## 17. Verified references and developer reading

*These links are reference materials, not a substitute for the licensed full text of applicable standards. All nonstandard extensions and configuration defaults are explicitly project choices.*

1. **ISO:** ISO 1996-2:2017 official publication record, *Acoustics — Description, measurement and assessment of environmental noise — Part 2: Determination of sound pressure levels* — https://www.iso.org/standard/59766.html
2. **ISO Annex K implementation note:** Arup Strutt, ISO 1996-2:2017 Annex K survey comparison and 15/8/5 dB choices — https://strutt.arup.com/help/Environmental_Noise/TonalityISO1996.htm
3. **BS:** BS 4142:2014+A1:2019, Annex C and section 9.3.2 (access controlled/licensed standard for authoritative adoption). British Standards Institution catalogue: https://knowledge.bsigroup.com/ (search **BS 4142:2014+A1:2019**).
4. **French legal source:** Légifrance, French regulatory *tonalité marquée* four-neighbour comparison, 10/5/5 dB thresholds, ≥10 s — https://www.legifrance.gouv.fr/loda/article_lc/LEGIARTI000024493981
5. **Cirrus manufacturer technical note:** *Tonal noise detection with the optimus sound level meters*, Technical Note No. 32, **v1.4, 20 September 2017**, §§2.2.1–2.2.2 (p. 5): pair ≤3 dB; **18 dB at 6.3–20 Hz**; 15/8/6/6 dB above — https://cirrusresearch.com/wp-content/uploads/2023/07/Optimus-Tonal-Noise-Detection-Technical-Paper-32-English.pdf
6. **HBK Web-XI manufacturer overview:** *Open Interface for HBK 2255 and B&K 2245* — https://www.bksv.com/en/instruments/handheld/sound-level-meters/2245-series/2245-open-api
7. **HBK Web-XI documentation/examples:** Official GitHub repository — https://github.com/hbkworld/Open-Interface-for-Sound-Level-Meter
8. **HBK 2255 product capabilities:** Frequency analysis, licences, open-interface support — https://www.bksv.com/en/instruments/handheld/sound-level-meters/2255-series
9. **HBK frequency ranges:** *Enviro Noise Partner User Guide* / instrument setup documentation: 12.5 / 6.3 / 0.8 Hz low-end options depending on mode/licensing and microphone response — https://www.bksv.com/downloads/2245/user%20guide%20-%20enviro%20noise%20partner/bn2375.pdf

10. **Fractional-octave preferred centre frequencies:** NTi Audio, *Fractional Octave Band Filter*; IEC 61260-1:2014 base-10 1/3-octave nominal centres, including **1, 1.25, 1.6, 2, 2.5, 3.15, 4, 5, 6.3, 8, 10, 12.5, 16, 20, 25 Hz** — https://old25.nti-audio.com/en/support/know-how/fractional-octave-band-filter
11. **Low-frequency wind susceptibility:** HBK, *Tips for Sound Measurement*, explicitly cautions that Z-weighted extended low-frequency measurements are susceptible to wind-induced noise — https://www.hbkworld.com/en/knowledge/resource-center/articles/tips-sound-measurement
12. **Infrasound metrology and wind noise:** UK Health Protection Agency, *Health Effects of Exposure to Ultrasound and Infrasound* (RCE-14), notes wind management as a major practical limitation on infrasound measurement — https://assets.publishing.service.gov.uk/government/uploads/system/uploads/attachment_data/file/335014/RCE-14_for_web_with_security.pdf

**Known interpretation difference:** Cirrus's cited 2017 technical note uses **6 dB** for its high-frequency group, while the ISO 1996-2:2017 Annex K survey implementation used here uses **5 dB**. These are **deliberately different** reference presets; do not replace one with the other accidentally.

---

## 18. Delivery checklist

- [ ] Exactly **five methods** in the specified order; **Method 1** application default.
- [ ] **Method 1:** four locked named LF presets + `Custom Rule Set`; **Methods 2–5:** locked `Reference Preset` + `Custom Rules`.
- [ ] CEA-style explicit **15-band coverage 1–25 Hz**, with default **25 dB at 1–5 Hz**, **20 dB at 6.3–20 Hz**, **15 dB from 25–125 Hz**; optional **0.8 Hz** only by explicit configuration; first/last one-neighbour rule; multiple simultaneous detections.
- [ ] Accurate ISO and BS two-neighbour rules; French four-neighbour and 10 s minimum; Cirrus-inspired two-band paired feature.
- [ ] Frequency groups editable by individual bands with validated assignments; separate comparison-only bands.
- [ ] Full neighbour dB-gap evidence, method/profile/window/quality metadata and statuses.
- [ ] **Every valid new spectrum frame** triggers immediate synchronized graph highlighting and tone-detail refresh. Bars outlined **white on dark / black on light**, **~3 px**; all detections selected simultaneously.
- [ ] Stable primary focus, no per-frame focus theft, manual multi-tone navigation.
- [ ] Transport adapter based on **verified** Web-XI documentation; no manufactured bands or APIs.
- [ ] Unit/stream/UI tests and reproducible configuration export.
- [ ] Clear caution on screening vs standard assessment, and modified vs reference rules.

**End of specification.**
