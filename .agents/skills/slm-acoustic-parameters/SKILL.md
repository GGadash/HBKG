---
name: slm-acoustic-parameters
description: >-
  Sound and noise measurement parameter knowledge base and metrology reference
  for Brüel & Kjær / HBK 2255 and B&K 2245 sound level meters. Use whenever
  working on acoustic parameters, sound level nomenclature, Leq, Lmax, Lmin,
  LCpeak, time weightings (Fast, Slow, Impulse), frequency weightings (A, C, Z),
  statistical percentiles (L10, L50, L90), Web-XI streams, or Time History /
  Frequency Analysis labels.
---

# Sound & Noise Measurement Parameter Knowledge & Metrology Guide

This skill provides expert guidance on acoustic metrology, sound level meter (SLM) parameter semantics, and Brüel & Kjær / HBK hardware data models.

Refer to the primary master knowledge document in the repository:
[ACOUSTIC_PARAMETERS_AND_SLM_KNOWLEDGE_BASE.md](file:///e:/AI/Antigravity/HBKG/docs/ACOUSTIC_PARAMETERS_AND_SLM_KNOWLEDGE_BASE.md)

---

## 1. Quick Decision Rules

### Rule 1: Always Distinguish the Three Temporal Scopes
1. **Total / Cumulative / Integrating (Scope A)**:
   - $L_{\text{eq}}$ ($L_{\text{Aeq}}, L_{\text{Ceq}}, L_{\text{Zeq}}$) over whole measurement run.
   - Max/Min hold watermarks ($L_{\text{AFmax}}, L_{\text{AFmin}}, L_{\text{ASmax}}, \dots$).
   - Peak hold ($L_{\text{Cpeak}}(\text{Total}), L_{\text{Zpeak}}(\text{Total})$).
   - Statistical percentiles ($L_{10}, L_{50}, L_{90}$).
   - **Crucial Lifecycle**: Only exist when an active measurement is Running, Paused, Stopped (`ResultMeasured`), or loaded from a saved file. In Live Idle Standby, these values **DO NOT EXIST** (SLM outputs sentinel `-32768` $\to$ display as `'---'`).
2. **Short-Term / Rolling Interval (Scope B)**:
   - Sub-interval Leq: $L_{\text{Aeq},t}$, $L_{\text{Ceq},t}$, $L_{\text{Zeq},t}$ ($100\text{ ms}$, $125\text{ ms}$, $1\text{ s}$).
   - Rolling peak: $L_{\text{Cpeak},1\text{s}}$, $L_{\text{Cpeak},t}$.
   - Continuously active in both live standby and measuring mode.
3. **Instantaneous Time-Weighted (Scope C)**:
   - Exponential detector levels: $L_{\text{AF}}, L_{\text{AS}}, L_{\text{AI}}, L_{\text{CF}}, L_{\text{CS}}, L_{\text{CI}}, L_{\text{ZF}}, L_{\text{ZS}}, L_{\text{ZI}}$.
   - Always live and active at instrument cadence ($250\text{ ms}$).

### Rule 2: Fast (125 ms) is NOT 125 ms Leq
- Fast ($\tau = 125\text{ ms}$) is an exponential memory filter.
- $L_{\text{eq}}$ is a linear boxcar energy integration over interval $T$.
- Never label $L_{\text{AF}}$ as $L_{\text{Aeq},125\text{ms}}$ and never synthesize one from the other.

### Rule 3: LCpeak Distinction in UI Displays
- In a continuous waveform chart, labeling a trace as `LCpeak` is acceptable because the line clearly depicts continuous time-series fluctuations.
- In a static numerical value tile (such as the Summary Statistics Bar above controls), labeling a metric simply as `LCpeak` is **misleading**, because acousticians assume it is the whole-measurement peak hold watermark.
- **Mandatory Labeling**: In summary/overview bars, label short-term live peaks as **`LCpeak (Live)`**, **`LCpeak (Current)`**, or **`LCpeak,t`** to clearly distinguish from whole-measurement peak holds.

### Rule 4: Physical Sound Physics ($Z \ge C$)
- In physical acoustics (IEC 61672), $Z$-weighting is completely unweighted ($0\text{ dB}$ across all frequencies), while $C$ rolls off extremes and $A$ heavily attenuates below $1\text{ kHz}$.
- Therefore, $Z \ge C$ almost universally (with slight exceptions around $2.5\text{–}4\text{ kHz}$ where ear resonance gives $A$ slight positive gain).
- Never add arbitrary synthetic offsets (e.g. $+2\text{ dB}$) to derive one weighting from another.

### Rule 5: Web-XI Value Scaling & Sentinels
- Physical SLM streams integer values with `Scale = 0.01`. Value in dB = raw integer $\times 0.01$.
- Sentinel `-32768` (`0x8000`) = invalid, unavailable, or unlogged $\to$ render as `'---'`. Never display as `0.0 dB` or `-327.7 dB`.

### Rule 6: SLM Logging Hierarchy
- **Standard Profile Logging** (`ControlLoggingInterval`): $\ge 1\text{ s}$ (default $1\text{ s}$).
- **Broadband Fast Logging** (`ControlBBFastLoggingInterval`): $1\text{ ms}$ to $1000\text{ ms}$ (default $16\text{ ms}$).
- **Spectrum Fast Logging** (`ControlCPBFastLoggingInterval`): $4\text{ ms}$ to $1000\text{ ms}$ (default $63\text{ ms}$).
- **App Real-Time Logging**: Fixed $250\text{ ms}$ live Web-XI telemetry stream with rolling $1\text{ s}$ energy integration ($L_{\text{Aeq},1\text{s}}$).

### Rule 7: Decibel Averaging & State Badging ((SLM) vs (Calc))
- **Linear Energy Averaging**: Decibels must never be averaged arithmetically ($L_{\text{eq}} = 10 \log_{10}(\frac{1}{N} \sum 10^{L_i / 10})$).
- **Mode-Dependent Badging**:
  - `(SLM)`: Certified measurement directly from hardware DSP or `.bkc` file.
  - `(Calc)`: Internal app approximation during Live Standby App Logging, accompanied by an explicit guidance notice advising that internally calculated values are approximate and recommending official SLM measurement runs for certified legal data.

### Rule 8: Pause Gap Handling & Dual Total Parameter Ribbon Architecture
- **Pause Gap Disconnection**: By default, logged waveform traces must **leave pause duration areas empty/blank** without drawing connecting lines across the gap. An option in Settings allows toggling between *Keep Blank / Disconnected (Default)* and *Connect Line Across Gap*.
- **Active Time Acoustic Energy Integrity**: Pauses must never be counted as zero-energy attenuation or elapsed measurement time ($T_{\text{active}} = N_{\text{samples}} \cdot \Delta t$). Linear energy averaging strictly integrates over active logged time only.
- **Dual Total Ribbons**:
  - `Total (SLM)`: Hardware DSP certified whole-measurement metrics (`LAeq`, `LCeq`, `LZeq`, `LAFmax`, `LCFmax`, `LZFmax`, `LCpeak`). Default: `LAeq` (dashed red).
  - `Total (Calc)`: Workstation/App linear energy integration metrics. Default: `LAeq` (dotted violet).
  - When SLM measuring begins, `Total (Calc)` auto-unticks so only `Total (SLM)` is active by default; users can manually re-tick both for live visual cross-comparison.
- **Mobile Collapsible Ribbon**: On narrow screens ($< 750\text{ px}$), parameter ribbons collapse by default into a single-row summary bar of active chips with line swatches and an edit button, expanding on tap and collapsing when done or when tapping the chart canvas.

### Rule 9: Field Survey Annotations & ENP Compatibility
- **Target Folder**: `/WebXi/Applications/SLM/AppData/Attached/<YYYY_MM_DD>/<YYYY_MM_DD_HH_MM_SS>/`.
- **Dual-File Pairing**: Every note uploads `<GUID>.<ext>` and companion `<GUID>Metadata.dat`.
- **Supported Types & Extensions**:
  - Text: `<Type>Text</Type>` (`.txt`, UTF-8).
  - Voice: `<Type>Voice</Type>` (`.m4a`, AAC in MP4, requires `<DurationString>`).
  - Photo: `<Type>Image</Type>` (`.jpg`, JPEG, required for ENP Gallery).
  - Video: `<Type>Video</Type>` (`.mp4`, H.264/AVC + AAC, requires `<DurationString>`).
- **Exact Clock Numeral Rule**: Always strip timezone strings before parsing SLM start time so that literal clock numerals are preserved without UTC conversion (`YYYY-MM-DDTHH:MM:SS.ffffffZ`).
- **Descriptor Elements**: `<DestinationOnSxu />` must be empty self-closing; `<ProfileTime>0001-01-01T00:00:00</ProfileTime>` is required.
- **Image Preview Caching Trap**: Never rely solely on `Image.file(File(path))` across multiple picks with unchanged paths; keep in-memory `Uint8List? _previewBytes`, use `Image.memory(...)`, and call `FileImage(File(path)).evict()`.

---

## 2. Common SLM Web-XI Endpoints
- `/webxi/Applications/SLM/Outputs`: Total cumulative parameters and live snapshot.
- `/webxi/Sequences/SLM/Instantaneous`: 4 Hz ($250\text{ ms}$) stream IDs.
- `/webxi/Sequences/SLM/Logged`: Periodic logging stream IDs.

See [ACOUSTIC_PARAMETERS_AND_SLM_KNOWLEDGE_BASE.md](file:///e:/AI/Antigravity/HBKG/docs/ACOUSTIC_PARAMETERS_AND_SLM_KNOWLEDGE_BASE.md) for full mapping matrix.
