# Acoustic Parameters & Sound Level Meter Metrology Knowledge Base

> **Single Source of Truth for Acoustic Metrology, Parameter Nomenclature, and Instrument Semantics in HBKG Studio**  
> *Applies to Brüel & Kjær / HBK 2255 and B&K 2245 Sound Level Meters, Web-XI Open Interface, Mobile Apps (Noise Partner, Enviro Noise Partner), Desktop PC Software (Enviro Noise Partner PC, Measurement Partner Suite), and HBKG Studio.*

---

## Table of Contents
1. [Executive Summary & Purpose](#1-executive-summary--purpose)
2. [Fundamental Acoustic Metrology & Standards](#2-fundamental-acoustic-metrology--standards)
   - [2.1 Frequency Weightings (A, C, Z)](#21-frequency-weightings-a-c-z)
   - [2.2 Exponential Time Weightings (Fast, Slow, Impulse)](#22-exponential-time-weightings-fast-slow-impulse)
   - [2.3 Time Weighting ($\tau$) vs. Linear Energy Integration ($T$)](#23-time-weighting-tau-vs-linear-energy-integration-t)
   - [2.4 Peak Sound Pressure Level ($L_{\text{peak}}$)](#24-peak-sound-pressure-level-l_textpeak)
   - [2.5 Statistical Percentile Levels ($L_N$)](#25-statistical-percentile-levels-l_n)
   - [2.6 Acoustic Differential Descriptors](#26-acoustic-differential-descriptors)
3. [The Three Temporal Acoustic Scopes](#3-the-three-temporal-acoustic-scopes)
   - [Scope A: Total / Cumulative / Integrating (Whole Measurement)](#scope-a-total--cumulative--integrating-whole-measurement)
   - [Scope B: Short-Term / Rolling Sub-Interval ($L_{\text{eq},t}$, $L_{\text{peak},t}$)](#scope-b-short-term--rolling-sub-interval-l_texteqt-l_textpeakt)
   - [Scope C: Instantaneous Time-Weighted ($L_{\text{AF}}, L_{\text{AS}}, L_{\text{AI}}, \dots$)](#scope-c-instantaneous-time-weighted-l_textaf-l_textas-l_textai-dots)
4. [Brüel & Kjær / HBK Hardware & Web-XI Architecture](#4-brüel--kjær--hbk-hardware--web-xi-architecture)
   - [4.1 Physical Instrument Displays & LCD Screen Modes](#41-physical-instrument-displays--lcd-screen-modes)
   - [4.2 Web-XI Open Interface Protocol Endpoints](#42-web-xi-open-interface-protocol-endpoints)
   - [4.3 Scale, Offset, and Sentinel Error Handling](#43-scale-offset-and-sentinel-error-handling)
5. [Master Cross-Platform Nomenclature & Mapping Matrix](#5-master-cross-platform-nomenclature--mapping-matrix)
6. [Screen-by-Screen Acoustic UI Rules & Anti-Patterns](#6-screen-by-screen-acoustic-ui-rules--anti-patterns)
   - [6.1 Dashboard Screen](#61-dashboard-screen)
   - [6.2 Frequency Analysis Screen (1/3-Octave)](#62-frequency-analysis-screen-13-octave)
   - [6.3 Time History / Log Screen (The $L_{\text{Cpeak}}$ & $L_{\text{eq},t}$ Distinction)](#63-time-history--log-screen-the-l_textcpeak--l_texteqt-distinction)
   - [6.4 Data Table & CSV Export](#64-data-table--csv-export)
7. [Glossary of Acoustic Abbreviations](#7-glossary-of-acoustic-abbreviations)

---

## 1. Executive Summary & Purpose

Sound Level Meters (SLMs) measure physical sound pressure fluctuations in air and convert them into standardized logarithmic decibel ($\text{dB}$) quantities. While casual audio software frequently conflates instantaneous signal levels with energy-integrated averages or peak holds, precision acoustic engineering governed by **IEC 61672-1:2013** strictly differentiates:
1. **How the signal is filtered in frequency** ($A$, $C$, or $Z$).
2. **How the detector averages in time** (exponential $\tau$ vs. true linear energy integration $T$).
3. **The temporal lifecycle of the measurement** (live instantaneous, short-term sub-interval, or cumulative whole-measurement).

### Why This Knowledge Base Exists
In HBKG Studio development, mislabeling a parameter or mixing up a short-term rolling value with a cumulative measurement metric compromises scientific integrity. For example:
- Displaying **`LCpeak`** in a summary statistics panel without qualification misleads the acoustician into believing it represents the *maximum peak hold reached over the entire measurement*, when it might only be the *live rolling 1-second peak*.
- Treating **`LAF`** (Fast-weighted level, $\tau = 125\text{ ms}$) as identical to a **`125 ms Leq`** violates mathematical acoustics: Fast is an exponential memory filter, whereas Leq is a linear boxcar energy integration.
- Displaying cumulative metrics (like $L_{\text{Aeq}}$, $L_{\text{AFmax}}$, or $L_{90}$) when the instrument is in **Live Idle Standby** (no active measurement running) is acoustically impossible; the instrument itself outputs the sentinel value `-32768` (`'---'`).

This document serves as the mandatory reference for all current and future developers, AI agents, and code reviews across HBKG Studio.

---

## 2. Fundamental Acoustic Metrology & Standards

HBKG Studio complies with the following international standards:
- **IEC 61672-1:2013**: *Electroacoustics – Sound level meters – Part 1: Specifications*.
- **IEC 61260-1:2014**: *Electroacoustics – Octave-band and fractional-octave-band filters*.
- **ISO 1996-1:2016 / ISO 1996-2:2017**: *Acoustics – Description, measurement and assessment of environmental noise*.
- **DIN 45681:2005**: *Acoustics – Determination of tonal components of noise and determination of a tone adjustment*.

```
+---------------------------------------------------------------------------------------------------+
|                                  PHYSICAL SOUND PRESSURE p(t) [Pa]                                |
+-------------------------------------------------+-------------------------------------------------+
                                                  |
                         +------------------------+------------------------+
                         |                                                 |
             [Frequency Weighting]                               [Direct / Peak]
                         |                                                 |
         +---------------+---------------+                                 |
         |               |               |                                 |
     A-Weighting    C-Weighting     Z-Weighting                       True Peak Detector
     (Ear curve)   (Mild roll-off)  (Flat unweighted)                 (Rise time < 50 µs)
         |               |               |                                 |
         +---------------+---------------+                                 |
                         |                                                 v
           +-------------+-------------+                            Lpeak [dB]
           |                           |                    (e.g., LCpeak, LZpeak, LApeak)
           v                           v
   [Time Weighting]           [Linear Energy Integration]
(Exponential RC Detector)            (True Leq)
           |                           |
  +--------+--------+                  v
  |        |        |               Leq,T [dB]
Fast     Slow    Impulse      (Linear average of p^2)
125 ms   1000 ms  35/1500 ms   - Short-term: Leq,t (100ms, 1s)
  |        |        |          - Cumulative: Leq,Total (Whole Meas)
  v        v        v
 LAF      LAS      LAI
 LCF      LCS      LCI
 LZF      LZS      LZI
```

### 2.1 Frequency Weightings (A, C, Z)
All sound level meters use frequency weighting curves defined by IEC 61672-1 to evaluate acoustic energy:

1. **A-Weighting ($A$)**:
   - Emulates the human ear's frequency sensitivity at moderate sound levels (corresponding to the $40\text{ phon}$ equal-loudness contour).
   - Heavily attenuates low frequencies (e.g., $-50.5\text{ dB}$ at $20\text{ Hz}$, $-16.1\text{ dB}$ at $125\text{ Hz}$).
   - Mandated by virtually all worldwide environmental noise legislation, industrial hygiene (OSHA, EU Physical Agents Directive), and community disturbance standards.

2. **C-Weighting ($C$)**:
   - Nearly flat response across audible frequencies with mild roll-off at low and high frequencies ($-3.0\text{ dB}$ at $31.5\text{ Hz}$ and $8\text{ kHz}$).
   - Emulates human ear response at high sound levels ($100\text{ phon}$).
   - Primarily used to assess structural vibration potential, engine exhaust, blast noise, and peak acoustic pressure.

3. **Z-Weighting ($Z$ - Zero / Flat)**:
   - Flat, unweighted frequency response ($10\text{ Hz}$ to $20\text{ kHz} \pm 1.5\text{ dB}$).
   - Represents the true, unaltered acoustic sound pressure without spectral shaping.
   - Crucial for 1/3-octave frequency analysis, engineering diagnostics, and acoustic source identification.

#### The Fundamental Acoustic Inversion Rule ($Z \ge C$)
In sound physics, because $Z$-weighting has zero attenuation ($0\text{ dB}$) across all audible frequencies while $C$-weighting has mild roll-off and $A$-weighting has heavy low-frequency attenuation:
- **Broadband Rule**: $Z$ is almost always greater than or equal to $C$ ($L_{\text{Z}} \ge L_{\text{C}}$), and $C$ is usually greater than or equal to $A$ for standard environmental and industrial noise.
- **Exceptions (The 2–4 kHz Resonance Band)**: Around $2.5\text{ kHz}$ to $4\text{ kHz}$, human ear canal resonance causes $A$-weighting to exhibit slight positive gain (up to $+1.3\text{ dB}$ at $2.5\text{ kHz}$). In narrow frequency bands dominated by pure tones in this region, $L_{\text{A}}$ can slightly exceed $L_{\text{Z}}$ or $L_{\text{C}}$.
- **Development Directive**: Never apply arbitrary synthetic offsets (e.g., adding $+2.0\text{ dB}$ to $Z$ to synthesize $C$). If an instrument profile does not log or stream a particular weighting, represent it faithfully as unavailable (`'---'`).

---

### 2.2 Exponential Time Weightings (Fast, Slow, Impulse)

Sound pressure fluctuates millions of times per second. To display a readable decibel value, sound level meters pass the squared sound pressure $p^2(t)$ through a continuous exponential low-pass filter (detector) with time constant $\tau$:

$$L_\tau(t) = 10 \log_{10} \left( \frac{1}{\tau} \int_{-\infty}^t \frac{p^2(\xi)}{p_0^2} e^{-(t - \xi)/\tau}\ d\xi \right)\ \text{dB}$$

where $p_0 = 20\ \mu\text{Pa}$ (the threshold of human hearing at $1\text{ kHz}$).

| Time Weighting | Time Constant ($\tau$) | Cadence / Display Update | Primary Acoustic Application |
| :--- | :---: | :---: | :--- |
| **Fast ($F$)** | **$\tau = 125\text{ ms}$** | Streamed at $250\text{ ms}$ ($4\text{ Hz}$) | Rapidly fluctuating noise: traffic drive-bys, aircraft flyovers, speech, animal sounds. |
| **Slow ($S$)** | **$\tau = 1000\text{ ms}$ ($1\text{ s}$)** | Streamed at $250\text{ ms}$ ($4\text{ Hz}$) | Steady environmental background noise, industrial plant surveys, HVAC monitoring. |
| **Impulse ($I$)** | **$\tau_{\text{rise}} = 35\text{ ms}$<br>$\tau_{\text{decay}} = 1500\text{ ms}$** | Streamed at $250\text{ ms}$ ($4\text{ Hz}$) | Transient, rapid-onset impact sounds: pile drivers, punch presses, gunshots, metal drops. |

*Note on Impulse ($I$)*: The impulse detector has an asymmetrical dynamic response: it rises very rapidly ($35\text{ ms}$) to capture transient spikes, but decays very slowly ($1.5\text{ s}$) so the human eye and analog meter needles can register the peak.

---

### 2.3 Time Weighting ($\tau$) vs. Linear Energy Integration ($T$)

The most frequent source of confusion in sound level meter software is the difference between an **Exponential Time-Weighted Level ($L_{\text{F}}$)** and an **Equivalent Continuous Sound Level ($L_{\text{eq}}$)**.

#### Equivalent Continuous Sound Level ($L_{\text{eq}}$)
$L_{\text{eq}}$ represents the continuous steady sound pressure level that contains the **exact same total acoustic energy** as the actual fluctuating sound over a defined integration interval $T$:

$$L_{\text{eq},T} = 10 \log_{10} \left( \frac{1}{T} \int_0^T \frac{p^2(t)}{p_0^2}\ dt \right)\ \text{dB}$$

```
====================================================================================================
                        EXPONENTIAL (LAF) vs. LINEAR INTEGRATION (LAeq)
====================================================================================================

EXPONENTIAL FILTER (LAF, tau = 125 ms):
Memory fades exponentially into the past.
Weight:  e^-(t - xi)/tau  ======================>  Recent sound dominates; past sound forgotten.
                [t - 500ms]        [t - 250ms]        [t (NOW)]
Weight:           ~1.8%              ~13.5%             100%

LINEAR ENERGY INTEGRATION (LAeq, interval T = 1s):
Boxcar window: Every sound event inside [0, T] has EXACT EQUAL WEIGHT (1/T).
Weight:  [==============================================================] (Uniform 100%)
         0.0s                                                    1.0s
====================================================================================================
```

#### Key Metrological Takeaway
- **Fast's $125\text{ ms}$ time constant is NOT a $125\text{ ms}$ $L_{\text{eq}}$ interval.**
- For perfectly steady pink noise, $L_{\text{AF}}$ and short-term $L_{\text{Aeq}}$ are mathematically close.
- But for transient noise (e.g., a door slam or drop test), an exponential filter responds according to its continuous decay, whereas a linear $L_{\text{eq},T}$ integrates total acoustic energy strictly bounded by interval boundaries.
- **Never label a Fast reading ($L_{\text{AF}}$) as $L_{\text{Aeq},125\text{ms}}$**, and never calculate one from the other. Always read the exact parameter provided by the SLM.

---

### 2.4 Peak Sound Pressure Level ($L_{\text{peak}}$)

**Peak Sound Pressure Level ($L_{\text{peak}}$)** is the highest absolute instantaneous sound pressure reached by the acoustic waveform, evaluated with a rise time of less than $50\ \mu\text{s}$ (IEC 61672-1):

$$L_{\text{peak}} = 20 \log_{10} \left( \frac{|p_{\text{inst, max}}|}{p_0} \right)\ \text{dB}$$

#### $L_{\text{peak}}$ vs. $L_{\text{max}}$ (Critical Distinction!)
| Feature | $L_{\text{max}}$ (e.g., $L_{\text{AFmax}}$, $L_{\text{ASmax}}$) | $L_{\text{peak}}$ (e.g., $L_{\text{Cpeak}}$, $L_{\text{Zpeak}}$) |
| :--- | :--- | :--- |
| **Detector** | RMS detector with time constant ($F = 125\text{ ms}$, $S = 1\text{ s}$). | Instantaneous peak detector with rise time $< 50\ \mu\text{s}$. |
| **Waveform Evaluation** | Time-averaged root-mean-square of the signal. | Absolute maximum amplitude of individual pressure wave cycle. |
| **Typical Difference** | For impulsive noise (hammer strike), $L_{\text{max}}$ averages out the burst. | **$10\text{ to }25\text{ dB}$ higher than $L_{\text{max}}$**! |
| **Primary Standard** | Occupational daily exposure limits ($L_{\text{EX},8\text{h}}$). | Hearing damage risk criteria (OSHA $140\text{ dB}$, EU $137\text{ dB}$ limit). |

---

### 2.5 Statistical Percentile Levels ($L_N$)

Statistical percentile levels $L_N$ (or $L_{AF,N}$) represent the sound level that was **exceeded for $N\%$ of the measurement duration**:
- **$L_{10}$ / $L_{\text{AF10}}$**: Level exceeded for $10\%$ of the measurement. Represents intermittent peaks, traffic noise, and intrusive noise events.
- **$L_{50}$ / $L_{\text{AF50}}$**: Median sound level exceeded for $50\%$ of the measurement.
- **$L_{90}$ / $L_{\text{AF90}}$**: Level exceeded for $90\%$ of the measurement. Represents the **ambient background noise floor** in environmental assessments (BS 4142, ISO 1996-2), as it ignores short-duration transient events like passing cars.
- **$L_1$ and $L_{99}$**: Extreme statistical boundaries (99th percentile peak events and 1st percentile quietest background).

#### Metrological Rule for Percentiles
Percentiles require a statistical distribution table (histogram of level occurrences) compiled over a finite time period. **Percentiles cannot exist for an instantaneous reading.** They are available only during an active cumulative measurement, a completed measurement, or over a logged profile interval.

---

### 2.6 Acoustic Differential Descriptors

HBKG Studio continuously evaluates two standardized acoustic differentials:

1. **Low-Frequency Noise Indicator ($\Delta L_{\text{LF}} = L_{\text{Ceq}} - L_{\text{Aeq}}$)**:
   - Evaluates whether sound energy is concentrated in low-frequency bands.
   - $\Delta L_{\text{LF}} < 10\text{ dB}$: Normal broadband acoustic spectrum.
   - $\Delta L_{\text{LF}} \ge 15\text{ dB}$: **Dominant low-frequency content** (diesel generators, exhaust stacks, marine engines, chillers). Triggers statutory low-frequency environmental investigations under DIN 45680 and DEFRA guidelines.

2. **Impulsive Prominence Indicator ($K_I = L_{\text{AIeq}} - L_{\text{AFeq}}$)**:
   - Evaluates whether noise contains prominent impulsive characteristics.
   - $K_I < 2.0\text{ dB}$: Non-impulsive steady sound.
   - $2.0\text{ dB} \le K_I \le 5.0\text{ dB}$: Moderately impulsive sound.
   - $K_I > 5.0\text{ dB}$: **Highly impulsive noise** (metal presses, pile driving). Mandates statutory penalty adjustments ($+3\text{ to }+6\text{ dB}$) to the rating level $L_{\text{Ar}}$ under ISO 1996-2.

---

### 2.7 Standard Acoustic Averaging, Accumulation & Differential Mathematics (App Real-Time Energy Integration)

When an active measurement is running on the hardware SLM or an SLM `.bkc` project file is loaded, all cumulative parameters are derived directly from the physical instrument's DSP coprocessors. However, when the instrument is in **Live Idle Standby** and the user operates **App Real-Time Logging**, HBKG Studio can compute internal running energy accumulations to provide continuous real-time reference values.

#### 1. True Linear Energy Averaging ($L_{\text{eq}}$)
Decibels represent logarithmic sound pressure ratios ($L = 10 \log_{10}(p^2 / p_0^2)$). **Arithmetic averaging of decibel levels is mathematically invalid in acoustics** (e.g., the average of $80\text{ dB}$ and $90\text{ dB}$ is NOT $85\text{ dB}$, but $87.4\text{ dB}$). 

To compute the equivalent continuous sound level $L_{\text{eq}}$ over $N$ discrete interval blocks (each of duration $\Delta t_i = 1\text{ s}$), linear acoustic energy must be accumulated:

$$E_{\text{accum}} = \sum_{i=1}^N 10^{L_i / 10} \times \Delta t_i$$

$$L_{\text{eq,accum}} = 10 \log_{10} \left( \frac{E_{\text{accum}}}{T_{\text{total}}} \right)\quad \text{where } T_{\text{total}} = \sum_{i=1}^N \Delta t_i$$

For uniform 1-second sample streams ($\Delta t_i = 1.0\text{ s}$, $T_{\text{total}} = N$ seconds):
$$L_{\text{eq,total}} = 10 \log_{10} \left( \frac{1}{N} \sum_{i=1}^N 10^{L_i / 10} \right)\ \text{dB}$$

*Computational Efficiency*:
Each incoming point requires only 1 conversion to linear energy ($10^{L_i / 10}$), 1 addition to the accumulator, and 1 logarithmic evaluation ($10 \log_{10}(\dots)$). On modern mobile devices (ARM64), this consumes less than $1\ \mu\text{s}$ per second ($< 0.01\%$ CPU).

#### 2. Running Maximum and Minimum Watermarks ($L_{\text{AFmax}}$, $L_{\text{AFmin}}$)
Evaluated dynamically across the duration of the logging session:
$$L_{\text{AFmax,calc}} = \max_{1 \le i \le N} (L_{\text{AF}, i})$$
$$L_{\text{AFmin,calc}} = \min_{1 \le i \le N} (L_{\text{AF}, i})$$
*Condition*: Disregard invalid sentinel readings ($L_{\text{AF}} \le -300.0\text{ dB}$ or $\le 0.0\text{ dB}$).

#### 3. Cumulative Peak Hold ($L_{\text{Cpeak}}(\text{Total})$)
Tracks the single highest peak sound pressure captured during the run:
$$L_{\text{Cpeak,calc}} = \max_{1 \le i \le N} (L_{\text{Cpeak}, 1\text{s}, i})$$

#### 4. Low-Frequency Noise Differential ($C - A$)
- **Short Label**: `C-A` (or `C - A`)
- **Long Label**: `LCFeq,1s - LAFeq,1s` (or `LCeq,1s - LAeq,1s`)
- **Mathematical Formula**:
  $$\Delta L_{\text{LF}} = L_{\text{Ceq},1\text{s}} - L_{\text{Aeq},1\text{s}}$$
- **Significance**: Assesses low-frequency rumble according to DIN 45680 and DEFRA guidelines. Values $\ge 15\text{ dB}$ indicate dominant structural low-frequency sound.

#### 5. Mode-Dependent State Badging: `(SLM)` vs. `(Calc)`
To uphold strict scientific integrity and legal compliance:
- **Certified Mode (`(SLM)`)**: Active when an official measurement is running on the hardware meter or loaded from a saved `.bkc` project. Labeled as `LAeq (Total)` or `LAeq (Total - SLM)`.
- **Internal Approximation Mode (`(Calc)`)**: Active during App Real-Time Logging in Live Standby. Labeled as `LAeq (Total - Calc)`.
- **Mandatory User Advisory (Tooltip & Settings)**:
  > *"Calculated internally by app from streamed live telemetry. Because Wi-Fi transmission latency or packet loss can occur, internally calculated values are approximate and provided for guidance only. They must not be taken as certified/legal sound measurement values. Use the SLM's official measurement mode for certified data."*

---

## 3. The Three Temporal Acoustic Scopes

To prevent mislabeling and erroneous UI representations, every sound parameter in HBKG Studio belongs to exactly one of three temporal scopes:

```
+-------------------------------------------------------------------------------------------------------+
|                                  THE THREE TEMPORAL ACOUSTIC SCOPES                                   |
+-------------------------------------------------------------------------------------------------------+

SCOPE A: TOTAL / CUMULATIVE / INTEGRATING (Whole Measurement)
---------------------------------------------------------------------------------------------------------
- Definition:  Evaluated continuously from Measurement Start (t = 0) to Measurement Stop.
- Parameters:  LAeq, LCeq, LZeq, LAFmax, LAFmin, LASmax, LCpeak(Total), L10, L50, L90, LAE.
- Availability: ONLY while an active measurement is Running, Paused, Stopped (ResultMeasured), or Loaded.
- Idle State:   DOES NOT EXIST in Live Standby. Hardware outputs sentinel -32768 -> Display '---'.

SCOPE B: SHORT-TERM / ROLLING SUB-INTERVAL (Profile Log & Dynamic Live Interval)
---------------------------------------------------------------------------------------------------------
- Definition:  Energy integration or peak capture over a bounded short sub-interval (e.g., 100ms, 1s, t).
- Parameters:  LAeq,t (Interval Avg), LCeq,t, LZeq,t, LCpeak,1s (Live Rolling Peak), LAeq,mov.
- Availability: Continuously active in both Live Standby and during active Measurement.
- Idle State:   Active! Shows the short-term Leq or rolling peak of the current live sound field.

SCOPE C: INSTANTANEOUS TIME-WEIGHTED LEVEL (Live Fluctuating Meter)
---------------------------------------------------------------------------------------------------------
- Definition:  Continuous exponential detector level updated at the instrument's display cadence (250 ms).
- Parameters:  LAF, LAS, LAI, LCF, LCS, LCI, LZF, LZS, LZI.
- Availability: Continuously active across all instrument states (Live Standby, Measuring, Paused).
- Idle State:   Active! Represents the current live needle/bar reading.
=========================================================================================================
```

---

## 4. Brüel & Kjær / HBK Hardware & Web-XI Architecture

### 4.1 Physical Instrument Displays & LCD Screen Modes

On the physical B&K 2245 and HBK 2255 sound level meters:
1. **SLM View (Single Screen)**:
   - Primary large-digit display shows the instantaneous level ($L_{\text{AF}}$ or $L_{\text{AS}}$) or the cumulative $L_{\text{Aeq}}$.
   - Small secondary fields show elapsed time ($T$), $L_{\text{Cpeak}}$, and $L_{\text{AFmax}}$.
   - Status header displays instrument state: **`LIVE`** (idle standby, light ring green/off), **`MEASURING`** (active run, light ring flashing green), **`PAUSED`** (light ring flashing yellow), or **`STOPPED`** (measurement completed).
2. **1/1-Octave and 1/3-Octave Views**:
   - Live Mode: Spectrum bars display short-term spectrum ($L_{\text{Zeq},t}$ or $L_{\text{ZF}}$).
   - Measuring Mode: Spectrum bars display cumulative $L_{\text{Zeq}}$, with top horizontal markers representing current short-term levels.

---

### 4.2 Web-XI Open Interface Protocol Endpoints

The HBK 2255 / B&K 2245 exposes its data model through a RESTful JSON hierarchy known as **Web-XI**:

#### Root Hierarchy Endpoints
- `GET /webxi`: Root discovery node.
- `GET /webxi/device?recursive`: Device serial number, model (HBK 2255 vs B&K 2245), firmware version, hardware revisions.
- `GET /webxi/Applications/SLM/State`: Current measurement engine state (`Idle`, `Running`, `Paused`, `Stopped`, `ResultMeasured`).
- `GET /webxi/Applications/SLM/Outputs`: Complete dictionary of all instantaneous, cumulative, and peak values.
- `GET /webxi/Sequences/SLM/Instantaneous`: Channel stream descriptors for 4 Hz ($250\text{ ms}$) live levels.
- `GET /webxi/Sequences/SLM/Logged`: Profile logging descriptors for periodic interval data.

#### Key Web-XI Nodes and Their Exact Meanings
| Web-XI Node Path | Physical Acoustic Meaning | Temporal Scope | Scale | Sentinel |
| :--- | :--- | :---: | :---: | :---: |
| `/Applications/SLM/Outputs/LAeq` | Total Cumulative $L_{\text{Aeq}}$ over whole measurement | Scope A (Total) | 0.01 | -32768 |
| `/Applications/SLM/Outputs/LCeq` | Total Cumulative $L_{\text{Ceq}}$ over whole measurement | Scope A (Total) | 0.01 | -32768 |
| `/Applications/SLM/Outputs/LZeq` | Total Cumulative $L_{\text{Zeq}}$ over whole measurement | Scope A (Total) | 0.01 | -32768 |
| `/Applications/SLM/Outputs/LAF` | Live Fast A-weighted sound level | Scope C (Instant) | 0.01 | -32768 |
| `/Applications/SLM/Outputs/LAS` | Live Slow A-weighted sound level | Scope C (Instant) | 0.01 | -32768 |
| `/Applications/SLM/Outputs/LCpeak` | **Total Maximum Peak Hold over entire measurement** | **Scope A (Total)** | **0.01** | **-32768** |
| `/Applications/SLM/Outputs/LAFmax` | Highest Fast level reached during measurement | Scope A (Total) | 0.01 | -32768 |
| `/Applications/SLM/Outputs/LAFmin` | Lowest Fast level reached during measurement | Scope A (Total) | 0.01 | -32768 |
| `/Applications/SLM/Outputs/CPBLZeq` | 36-band 1/3-octave cumulative $L_{\text{Zeq}}$ spectrum | Scope A (Total) | 0.01 | -32768 |
| `/Sequences/SLM/Instantaneous/68` | Instantaneous $L_{\text{AF}}$ stream (250 ms cadence) | Scope C (Instant) | 0.01 | -32768 |
| `/Sequences/SLM/Instantaneous/70` | Instantaneous $L_{\text{ZF}}$ stream (250 ms cadence) | Scope C (Instant) | 0.01 | -32768 |
| `/Sequences/SLM/Instantaneous/78` | Instantaneous 36-band $CPBLZF$ (250 ms cadence) | Scope C (Instant) | 0.01 | -32768 |
| `/Sequences/SLM/Logged/LCpeak,1s` | Rolling 1-second interval Peak | Scope B (Short-term) | 0.01 | -32768 |
| `/Sequences/SLM/Logged/LAeq,1s` | Rolling 1-second interval Leq | Scope B (Short-term) | 0.01 | -32768 |

---

### 4.3 Scale, Offset, and Sentinel Error Handling

1. **Fixed-Point Scaling Factor (`Scale = 0.01`)**:
   - The Web-XI hardware streams raw acoustic values as 16-bit or 32-bit signed integers to optimize embedded throughput.
   - The scaling multiplier is `0.01`.
   - Formula:
     $$\text{Value in dB} = \text{Raw Integer} \times 0.01$$
     *Example*: Raw `6542` corresponds to $65.42\text{ dB}$.
2. **Sentinel Invalid Code (`-32768` / `0x8000`)**:
   - When a parameter is unavailable (e.g., $L_{\text{Aeq}}$ while the meter is in Live Idle standby), unlogged by the current template, or clipped by an underrange condition, the instrument returns the signed 16-bit minimum: `-32768`.
   - In raw decibels, this equates to $-327.68\text{ dB}$.
   - **Crucial UI Rule**: Any value $\le -300.0\text{ dB}$ (or exactly $-32768$) must be rendered as `'---'` or `'--- (Disabled)'`. It must **never** be displayed as `0.0 dB` or `-327.7 dB`!

---

### 4.4 Physical SLM Logging Architecture & Interval Hierarchy

The Brüel & Kjær / HBK 2255 and B&K 2245 hardware instruments feature a multi-tiered internal profile logging engine configured through `/WebXi/Applications/SLM/Setup`:

#### 1. Standard Profile Logging (`ControlLoggingInterval`)
- **Web-XI Setup Node**: `/WebXi/Applications/SLM/Setup/ControlLoggingInterval`
- **Control Logging Toggle**: `/WebXi/Applications/SLM/Setup/ControlLoggingMode` (`0 = Disabled`, `1 = Enabled`)
- **Interval Range**: **$1\text{ s}$ to $1\text{ hour}$** (Standard options: $1\text{ s}, 2\text{ s}, 5\text{ s}, 10\text{ s}, 1\text{ min}, \dots$).
- **Default Value**: **$1\text{ s}$**.
- **Logged Channels**: Bounded interval energy averages ($L_{\text{Aeq}}, L_{\text{Ceq}}, L_{\text{Zeq}}$), interval peak holds ($L_{\text{Cpeak}}$), and interval extrema ($L_{\text{AFmax}}, L_{\text{AFmin}}, L_{\text{ASmax}}, L_{\text{ASmin}}$).

#### 2. Broadband (BB) Fast Logging (`ControlBBFastLoggingInterval`)
- **Web-XI Setup Node**: `/WebXi/Applications/SLM/Setup/ControlBBFastLoggingInterval`
- **Interval Range**: **$1\text{ ms}$ to $1000\text{ ms}$** (e.g., $1\text{ ms}, 2\text{ ms}, 4\text{ ms}, 8\text{ ms}, 16\text{ ms}, \dots$).
- **Default Value**: **$16\text{ ms}$** (or $12.5\text{ ms}$ depending on standard grid).
- **Logged Channels**: High-speed broadband Fast time-weighted levels ($L_{\text{AF}}, L_{\text{CF}}, L_{\text{ZF}}$) for ballistic, impulse, and transient event analysis.

#### 3. Spectrum (CPB) Fast Logging (`ControlCPBFastLoggingInterval`)
- **Web-XI Setup Node**: `/WebXi/Applications/SLM/Setup/ControlCPBFastLoggingInterval`
- **Interval Range**: **$4\text{ ms}$ to $1000\text{ ms}$** (e.g., $4\text{ ms}, 8\text{ ms}, 16\text{ ms}, 31.25\text{ ms}, 62.5\text{ ms}, \dots$).
- **Default Value**: **$63\text{ ms}$** (approx. $16\text{ spectra/second}$).
- **Logged Channels**: Full 36-band 1/3-octave frequency spectra logged at high acquisition rates.

#### App Real-Time Logging vs. SLM Hardware Profile Logging
- **SLM Hardware Logging**: Uses the instrument's internal non-volatile memory or SD card (`Sequences/SLM/Logging`). The instrument records directly to binary `.bkc` storage even if Wi-Fi or network disconnects.
- **App Real-Time Logging**: The app subscribes to the live Web-XI 4 Hz ($250\text{ ms}$) stream, recording points into workstation memory with dual timestamps (`deviceTimestamp` and `slmTimestamp`). In this mode, intervals are streamed at the physical meter's $250\text{ ms}$ live cadence with a rolling $1\text{ s}$ energy integration ($L_{\text{Aeq},1\text{s}}$).

---

## 5. Master Cross-Platform Nomenclature & Mapping Matrix

The table below maps acoustic quantities across the instrument LCD, official manufacturer software, and HBKG Studio:

| Standard Notation (IEC 61672) | Physical SLM LCD | B&K Mobile App (Noise Partner) | B&K PC App (Enviro Noise Partner) | HBKG Studio Desktop Label | HBKG Studio Mobile Label | Temporal Scope | Live Idle Standby Value | Active Measurement Value |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :---: | :---: |
| **$L_{\text{AF}}$** | `LAF` | `LAF` | `LAF` | `Fast LAF Level (250ms)` | `Fast LAF` | Scope C | Live reading | Live reading |
| **$L_{\text{AS}}$** | `LAS` | `LAS` | `LAS` | `Slow LAS Level (250ms)` | `Slow LAS` | Scope C | Live reading | Live reading |
| **$L_{\text{AI}}$** | `LAI` | `LAI` | `LAI` | `Impulse LAI Level (250ms)` | `Impulse LAI` | Scope C | Live reading | Live reading |
| **$L_{\text{CF}}$** | `LCF` | `LCF` | `LCF` | `Fast LCF Level (250ms)` | `Fast LCF` | Scope C | Live reading | Live reading |
| **$L_{\text{ZF}}$** | `LZF` | `LZF` | `LZF` | `Fast LZF Level (250ms)` | `Fast LZF` | Scope C | Live reading | Live reading |
| **$L_{\text{Aeq}}$** | `LAeq` | `LAeq` | `LAeq (Total)` | `Total (Cumulative) LAFeq` | `Total LAFeq` | Scope A | `'---'` | Integrating $L_{\text{Aeq}}$ |
| **$L_{\text{Ceq}}$** | `LCeq` | `LCeq` | `LCeq (Total)` | `Total (Cumulative) LCFeq` | `Total LCFeq` | Scope A | `'---'` | Integrating $L_{\text{Ceq}}$ |
| **$L_{\text{Zeq}}$** | `LZeq` | `LZeq` | `LZeq (Total)` | `Total (Cumulative) LZFeq` | `Total LZFeq` | Scope A | `'---'` | Integrating $L_{\text{Zeq}}$ |
| **$L_{\text{Aeq},t}$** | `LAeq,1s` | `LAeq,t` | `LAeq,1s` | `1-Second Live LAFeq` | `1s LAFeq` | Scope B | Live interval | Logged interval |
| **$L_{\text{Cpeak}}$ (Total)** | `LCpeak` | `LCpeak` | `LCpeak (Total)` | `Total (Cumulative) LCpeak` | `Total LCpeak` | Scope A | `'---'` | Whole-meas peak hold |
| **$L_{\text{Cpeak},t}$ (Live)** | `LCpeak,1s` | `LCpeak (Live)` | `LCpeak,1s` | `1-Second Live LCpeak` | `1s LCpeak` | Scope B | Live rolling peak | Live rolling peak |
| **$L_{\text{Zpeak}}$ (Total)** | `LZpeak` | `LZpeak` | `LZpeak (Total)` | `Total (Cumulative) LZpeak` | `Total LZpeak` | Scope A | `'---'` | Whole-meas peak hold |
| **$L_{\text{AFmax}}$** | `LAFmax` | `LAFmax` | `LAFmax` | `Total (Cumulative) LAFmax` | `Total LAFmax` | Scope A | `'---'` | Max hold watermark |
| **$L_{\text{AFmin}}$** | `LAFmin` | `LAFmin` | `LAFmin` | `Total (Cumulative) LAFmin` | `Total LAFmin` | Scope A | `'---'` | Min hold watermark |
| **$L_{\text{10}}$** | `L10` | `LAF10` | `L10` | `Total Percentile LAF10` | `Total LAF10` | Scope A | `'---'` | Cumulative 10th percentile |
| **$L_{\text{50}}$** | `L50` | `LAF50` | `L50` | `Total Percentile LAF50` | `Total LAF50` | Scope A | `'---'` | Cumulative median |
| **$L_{\text{90}}$** | `L90` | `LAF90` | `L90` | `Total Percentile LAF90` | `Total LAF90` | Scope A | `'---'` | Cumulative background floor |
| **$L_{\text{AE}}$ ($L_{\text{AX}}$)** | `LAE` | `LAE` | `SEL (LAE)` | `Sound Exposure Level (LAE)` | `Total LAE` | Scope A | `'---'` | Integrating sound exposure |

---

## 6. Screen-by-Screen Acoustic UI Rules & Anti-Patterns

### 6.1 Dashboard Screen
1. **Live Hero Card vs. Cumulative Parameters**:
   - The large numerical readout on the Dashboard must show the primary live indicator ($L_{\text{AF}}$) with its frequency and time detector clearly annotated (`LAF`).
   - Cumulative parameters (like Total $L_{\text{Aeq}}$, $L_{\text{AFmax}}$, or $L_{\text{Cpeak}}$) must display `'---'` with a muted grey state when no measurement is running.
2. **Horizontal Meter Bar**:
   - The horizontal dB meter represents instantaneous $L_{\text{AF}}$.
   - Standard range is $10\text{ to }90\text{ dB}$; extended range is $0\text{ to }140\text{ dB}$.

---

### 6.2 Frequency Analysis Screen (1/3-Octave)
1. **Live Mode (No Active Measurement)**:
   - Cumulative measurement metrics do NOT exist in Live mode.
   - **Bars**: Must default to short-term interval spectrum: **$L_{\text{Zeq},t}$** (or $L_{\text{Ceq},t}, L_{\text{Aeq},t}$).
   - **Caps (Markers)**: Display instantaneous levels ($L_{\text{ZF}}, L_{\text{CF}}, L_{\text{AF}}$).
   - The user can toggle between Leq and L, but cumulative Leq ($L_{\text{Zeq}}$) must be grayed out and disabled.
2. **Measuring Mode (Active Run or Loaded Saved File)**:
   - **Bars**: Default to cumulative whole-measurement **$L_{\text{eq}}$** ($L_{\text{Zeq}}, L_{\text{Ceq}}, L_{\text{Aeq}}$).
   - Additional selectable bar overlays: Statistical percentiles ($L_{10}, L_{50}, L_{90}$).
   - **Caps**: Default to short-term interval Leq ($L_{\text{eq},t}$) or instantaneous levels ($L$).
3. **Overlapping Bar Drawing Order**:
   - Standard order: **Z behind** (widest/tallest baseline), **C in middle**, **A on top**.
   - If level inversion occurs ($L_{\text{A}} > L_{\text{Z}}$ at $2.5\text{–}4\text{ kHz}$), render contrasting outlines or hatched borders so overlapping bars remain visually distinguishable.

---

### 6.3 Time History / Log Screen (The $L_{\text{Cpeak}}$, $L_{\text{eq},1\text{s}}$ & Detector Distinction)

This section addresses the exact issue flagged in user feedback:

```
+---------------------------------------------------------------------------------------------------+
|                           TIME HISTORY SCREEN: THE ACOUSTIC DISTINCTION                           |
+---------------------------------------------------------------------------------------------------+

1. IN THE CONTINUOUS WAVEFORM PLOT:
   - The waveform plot traces values over elapsed time.
   - Trace toggles:
     * 'LAeq,1s': Linear energy equivalent over active rolling 1s sub-interval.
     * 'LAF' / 'LAS' / 'LAI': Exponential time-weighted detectors (Fast, Slow, Impulse).
     * 'LCpeak': Rolling short-term peak of each logged interval.
   - FAST vs. SLOW VISUAL BEHAVIOR:
     * Fast (tau = 125 ms): Rapidly fluctuating curve tracking sudden transients and jagged spikes.
     * Slow (tau = 1000 ms): Heavily dampened, smoothed curve lagging behind Fast with true physical inertia.
     * Impulse (tau = 35/1500 ms): Sharp immediate peak followed by long slow decay.

2. IN THE SUMMARY STATISTICS VALUE BAR (Above the Controls & Plot):
   - The Summary Statistics Bar displays numeric tiles.
   - In acoustics, seeing a tile labeled simply "LCpeak" leads the user to assume it is the CUMULATIVE
     PEAK HOLD (the single highest peak recorded across the entire session).
   - In reality, the live stream feeds the rolling short-term peak (LCpeak,1s)!
   - MANDATORY UI RULE:
     * Display BOTH Cumulative Peak and Live Peak as separate, distinct tiles:
       - 'LCpeak (Total)': Whole-measurement peak hold watermark ('---' when idle).
       - 'LCpeak,1s': Live rolling 1-second peak level.
     * Display Cumulative Leq and Interval Leq distinctly:
       - 'LAeq (Total)': Cumulative Leq over whole elapsed session ('---' when idle).
       - 'LAeq,1s': Current 1-second energy equivalent level.
     * Display Max and Min watermarks:
       - 'LAFmax (Total)' & 'LAFmin (Total)'.
=====================================================================================================
```

#### Summary Statistics Bar Labels in Time History
| Tile Metric | Correct UI Label | Underlying Parameter | Acoustic Meaning |
| :--- | :--- | :--- | :--- |
| Cumulative Leq | **`LAeq (Total)`** | Whole-session $L_{\text{Aeq}}$ | Energy equivalent over entire elapsed session run |
| Short-term Leq | **`LAeq,1s`** | Current $L_{\text{Aeq},1\text{s}}$ | Energy equivalent over active 1-second time slice |
| Max Hold | **`LAFmax (Total)`** | Session $L_{\text{AFmax}}$ watermark | Highest Fast RMS level reached during session |
| Min Hold | **`LAFmin (Total)`** | Session $L_{\text{AFmin}}$ watermark | Lowest Fast RMS level reached (background floor) |
| Cumulative Peak | **`LCpeak (Total)`** | Session $L_{\text{Cpeak}}$ watermark | Single highest peak sound pressure of whole run |
| Live Peak | **`LCpeak,1s`** | Rolling $L_{\text{Cpeak},1\text{s}}$ | Greatest instantaneous peak in latest 1-second window |

---

### 6.4 Data Table & CSV Export
1. **CSV Header Metadata**:
   - Every exported CSV must document instrument identity, serial number, firmware, calibration date, transducer type, and logging time interval ($100\text{ ms}$ to $1\text{ min}$).
2. **Column Naming Conventions**:
   - Follow standard B&K naming: `LAeq_t`, `LCeq_t`, `LZeq_t`, `LAF`, `LAS`, `LAI`, `LCF`, `LCS`, `LCI`, `LZF`, `LZS`, `LZI`, `LCpeak_1s`, `Cumulative_LAeq`.
   - Never use space-delimited column headers.
   - Timestamp columns must record ISO 8601 strings for both `Device_Time` and `SLM_Time`.

---

### 6.5 Pause Gap Handling & Acoustic Energy Integration Rigor
1. **Pause Gap Waveform Bridging**:
   - **Keep Blank / Disconnected (Default)**: During paused logging intervals, the acoustic time history chart must **not connect the line ends across the pause gap**. The pause duration is left completely empty/blank, preserving visual timeline truth.
   - **Connect Line Across Gap (Settings Option)**: For continuous appearance, an option in `HistorySettingsDialog` allows drawing a bridging line across pause breaks.
2. **Active Time Acoustic Energy Summation**:
   - Total logged duration strictly counts active logging time ($T_{\text{active}} = N_{\text{samples}} \cdot \Delta t$), excluding paused intervals.
   - Workstation/App energy averaging accumulates sound energy strictly over active samples:
     $$L_{\text{eq}} = 10 \log_{10}\left( \frac{1}{N_{\text{active}}} \sum_{i=1}^{N_{\text{active}}} 10^{L_i / 10} \right)$$
   - Pauses never distort or corrupt equivalent energy integration.

---

### 6.6 Dual Total Parameter Architecture: Total (SLM) vs Total (Calc)
1. **Section 1: Total (SLM)**:
   - Direct DSP integration from the HBK 2255 / 2245 instrument hardware. Certified by manufacturer type approval.
   - Available exclusively during active hardware measurement or when loading a saved instrument project (`.bkc`).
   - Default channel: `LAeq` (dashed red line).
2. **Section 2: Total (Calc)**:
   - Workstation/device linear energy integration over streamed telemetry.
   - Available during App Logging in Live Standby.
   - Default channel: `LAeq` (dotted violet line).
3. **Auto-Coordination**:
   - When SLM measuring begins, `Total (Calc)` is automatically unticked so only certified `Total (SLM)` is active by default.
   - Users may manually tick both simultaneously for direct side-by-side comparison on the plot canvas.
4. **Mobile Collapsible Ribbon**:
   - On compact screens ($< 750\text{ px}$), the parameter ribbon defaults to a sleek single-row collapsed summary bar displaying active channel chips with line swatches and an edit button.
   - Touching the summary bar expands full parameter controls. Tapping the collapse button or tapping the chart canvas collapses it back.

---

### 6.7 Interactive HTML Acoustic Reports, CSV Active Markers & Event Lifecycle Management

1. **Acoustic Event Marker Report (`<baseName>.markers.html`)**:
   - Conforms strictly to IEC 61672 and ISO 1996 event logging standards.
   - 9-Column Event Table: `Marker`, `Label`, `Offset (s)`, `Duration (s)`, `% of Total`, `Start Time (Local)`, `End Time (Local)`, `Start Time (UTC / ISO 8601)`, `End Time (UTC / ISO 8601)`.
   - Inverted Multi-Track Timeline: Lane 4 (M4: Exclude) rendered at the top, down to Lane 1 (M1: Ambient) at the bottom.
   - Dynamic Vertical Time Grid: Interactive scale toggles (`[Major + Minor]`, `[Major Only]`, `[Off]`) and scale interval selectors (`[2s]`, `[12 Divs]`, `[5s]`).
   - Compact Hardware Profile summary card and open-source metrology footer linking to `https://github.com/gadash/HBKG`.

2. **Time History & Marker Visual Report (`<baseName>.history_plot.html`)**:
   - Standalone, self-contained SVG time-series visualizer embedding the full acoustic history profile.
   - Grouped Interactive Legend:
     - `Total (SLM):` Certified hardware integration channels (`LAeq`, `LCeq`, `LZeq`).
     - `Total (Calc):` Workstation energy integration channels (dynamically omitted if empty).
     - `Live:` Real-time instantaneous and rolling channels (`LAF`, `LAS`, `LAI`, `LCpeak,1s`, `LAeq,1s`).
     - `Markers:` Interactive $M_1 \dots M_4$ track toggles.
   - Exact Metrology Parameter Casing: `LAeq`, `LCpeak`, `LAF`, `LAS`, `LAI`, `LZpeak` strictly preserved (never transformed to all-caps).
   - Marker Display Modes: `Top Line (Default)`, `Bottom Line`, and `Full Area` (with acoustic exclusion boundary lines).
   - Horizontal dB Grid: 2 dB minor gridlines, 10 dB major gridlines with toggleable visibility.

3. **High-Contrast Monochrome Mode (`🎨 Color / 🔲 Mono`)**:
   - Embedded top action bar toggle across all HTML reports.
   - When active in Light Mode: generates print-friendly reports with solid `#000000` text on `#FFFFFF` backgrounds for crisp black-ink printing while preserving color coding on acoustic marker bars and plot traces.

4. **CSV Export Active Markers Column (`Active_Markers`)**:
   - Session CSV exports (`saveSessionCsv`) append an `# --- Acoustic Event Markers ---` metadata block in the header comments and an `Active_Markers` column to every sample row.
   - Evaluates active marker intervals ($t_{\text{start}} \le t \le t_{\text{end}}$) and outputs semicolon-separated codes (e.g. `M1;M2` or empty string `""`).

5. **Marker Lifecycle & Auto-Clearing Workflow**:
   - Configurable in Settings (`marker_clearing_workflow`):
     - `Prompt after Export / Save (Default)`: Prompts the operator to clear active markers immediately following export or plot saving to prevent cross-run pollution.
     - `Double-tap Stop button when idle`: Clears session markers if the Stop button is pressed twice consecutively while the meter is stopped.
     - `Prompt on New Measurement Start`: Prompts to clear previous markers when starting a new measurement run.
     - `Manual Only (Clear Button)`: Retains markers until explicitly cleared with the enlarged high-contrast Clear button.

---

## 7. Glossary of Acoustic Abbreviations

- **dB**: Decibel (logarithmic ratio of sound pressure relative to $20\ \mu\text{Pa}$).
- **dBA / dBC / dBZ**: Decibels evaluated with A, C, or Z frequency weighting.
- **$L_{\text{eq}}$**: Equivalent Continuous Sound Level (energy-averaged steady sound level).
- **$L_{\text{eq},t}$**: Short-term equivalent continuous sound level integrated over interval $t$.
- **$L_{\text{F}}$ / $L_{\text{S}}$ / $L_{\text{I}}$**: Fast ($125\text{ ms}$), Slow ($1000\text{ ms}$), or Impulse ($35/1500\text{ ms}$) time-weighted sound level.
- **$L_{\text{peak}}$**: True unweighted or C-weighted peak sound pressure level ($< 50\ \mu\text{s}$ rise time).
- **$L_{\text{max}}$ / $L_{\text{min}}$**: Maximum or minimum RMS sound level recorded over a measurement duration.
- **$L_{10}, L_{50}, L_{90}$**: Statistical percentile levels exceeded for $10\%$, $50\%$, or $90\%$ of the measurement duration.
- **$L_{\text{E}}$ ($L_{\text{AX}}$ / SEL)**: Sound Exposure Level ($L_{\text{eq}}$ normalized to a reference duration of $1\text{ second}$).
- **Web-XI**: XML/JSON-over-HTTP Open Interface protocol developed by Brüel & Kjær / HBK.
- **CPB**: Constant Percentage Bandwidth (fractional octave filters, e.g., 1/1-octave or 1/3-octave).
- **$p_0$**: Reference sound pressure in air: $20\ \mu\text{Pa}$ ($2 \times 10^{-5}\ \text{N/m}^2$), representing the threshold of normal human hearing at $1000\text{ Hz}$.

---

## 8. Field Survey Annotations & EnviroNoise Partner (ENP) Multi-Media Integration Architecture

### 8.1 Dual-File Pairing Protocol on Physical SLM
Field annotations uploaded to the physical Brüel & Kjær / HBK 2255 sound level meter are placed in the instrument internal AppData storage hierarchy:
* **Target Path**: `/WebXi/Applications/SLM/AppData/Attached/<YYYY_MM_DD>/<YYYY_MM_DD_HH_MM_SS>/`
* **File Pairing Convention**: Each annotation consists of exactly two companion files:
  1. **Binary Payload File**: `<GUID>.<ext>` (e.g. `b806e80e-0030-4000-8000-000000000003.jpg`)
  2. **XML Descriptor File**: `<GUID>Metadata.dat` (e.g. `b806e80e-0030-4000-8000-000000000003Metadata.dat`)

### 8.2 Supported Annotation Types & Media Formats

| Type | `<Type>` XML Tag | Payload Extension | Format Specifications & Encodings | ENP Compatibility |
|---|---|---|---|---|
| **Text Note** | `<Type>Text</Type>` | `.txt` | UTF-8 encoded plain text file | Displayed as notepad icon on timeline; text visible on click |
| **Voice Memo** | `<Type>Voice</Type>` | `.m4a` | AAC audio stream in MP4 container (`audio/mp4`); requires `<DurationString>` | Speaker icon on timeline; playable in ENP media player |
| **Field Photo** | `<Type>Image</Type>` | `.jpg` | Baseline JPEG image (`image/jpeg`); 720p or 1080p, quality 80-95% | Camera icon on timeline; displayed in ENP Gallery & Map View |
| **Site Video** | `<Type>Video</Type>` | `.mp4` | H.264/AVC baseline/main profile video + AAC audio (`video/mp4`); requires `<DurationString>` | Video recorder icon on timeline; playable in ENP Gallery |

> [!IMPORTANT]
> **XML `<Type>` Naming Convention**: B&K / EnviroNoise Partner uses `<Type>Image</Type>` for photos (NOT `<Type>Photo</Type>`). Using `<Type>Photo</Type>` will prevent ENP from indexing the image into the measurement Gallery.

### 8.3 XML Descriptor (`Metadata.dat`) Strict Schema
The companion XML metadata descriptor must conform strictly to the B&K `ArrayOfAnnotationMetadata` serialization schema:

```xml
<?xml version="1.0" encoding="utf-8"?>
<ArrayOfAnnotationMetadata xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
  <AnnotationMetadata>
    <Version>0</Version>
    <Latitude>6.889000</Latitude>
    <Longitude>79.955900</Longitude>
    <Uncertainty>5.0</Uncertainty>
    <Type>Image</Type>
    <File>b806e80e-0030-4000-8000-000000000003.jpg</File>
    <CreationDate>2026-11-19T02:44:44.000000Z</CreationDate>
    <ProfileTime>0001-01-01T00:00:00</ProfileTime>
    <DestinationOnSxu />
  </AnnotationMetadata>
</ArrayOfAnnotationMetadata>
```

#### Mandatory Tag Rules:
1. **`<CreationDate>` Local Numeral Rule**:
   - Must match the local time numerals of the SLM measurement clock (`YYYY-MM-DDTHH:MM:SS.ffffffZ`).
   - In ENP, the annotation timeline offset is calculated as $\Delta t = \text{CreationDate} - \text{MeasurementStartTime}$.
   - If timezone offsets (such as `+05:30`) are converted to UTC, $\Delta t$ will shift by $-5.5\text{ hours}$ (producing negative offsets or pinning annotations to $t = 0\text{ s}$).
   - **HBKG Rule**: Always strip UTC/timezone suffixes when resolving SLM clock times so that literal clock numerals are preserved.
2. **`<DestinationOnSxu />` Empty Self-Closing Rule**:
   - Must remain empty self-closing (`<DestinationOnSxu />`). Do not populate with URLs or local filesystem paths.
3. **`<ProfileTime>` Sentinel Rule**:
   - Must contain the literal string `0001-01-01T00:00:00`.
4. **`<DurationString>` Rule for Time-Based Media**:
   - Voice memos and videos must include `<DurationString>hh:mm:ss.ffffff</DurationString>` (e.g. `00:00:06.0000000`). Text notes and still photos must omit this tag.

### 8.4 UI Image Preview & Flutter ImageCache Architecture
* When choosing or retaking photos in `PhotoAnnotationDialog`, generating sequential filenames on disk causes the file path to remain static (e.g. `attach_01.jpg`).
* Because Flutter caches raster textures by `FileImage(File(path))`, modifying file bytes on disk without changing the path causes Flutter to re-render the stale cached image texture from memory.
* **HBKG Implementation Solution**:
  1. Hold raw image bytes in memory: `Uint8List? _previewBytes`.
  2. Render the thumbnail using `Image.memory(_previewBytes!, key: ValueKey(_previewBytes.hashCode), gaplessPlayback: true)`.
  3. Proactively evict file paths from cache: `FileImage(File(path)).evict()`.
  4. Reactively re-process the picked source image whenever compression or resolution dropdowns change.

### 8.5 10 Standard Acoustic Survey Presets
HBKG provides a 1-tap quickparts acoustic preset toolbar for instant environmental tagging:
1. `[Traffic / Road Noise]`
2. `[Nocturnal Creature Noise]`
3. `[Bird Noise]`
4. `[Dog Barking Noise]`
5. `[Wind Noise]`
6. `[Noise from other industry(s)]`
7. `[Construction Noise]`
8. `[Household Noises]`
9. `[Animal Noise]`
10. `[Calibration Check Measurement]`
