# Strategic Roadmap & B&K Ecosystem Synthesis

This specification synthesizes advanced analytical features from the official Brüel & Kjær companion software ecosystem:
- **Noise Partner Android / iOS** (`com.hbk.remotecontrol`)
- **Enviro Noise Partner iOS** (`com.bksv.environmentalnoise`)
- **Enviro Noise Partner PC Desktop** (`EnviroNoiseOffice.exe` BZ-7401 v2.2.1)

These capabilities are prioritized for subsequent implementation into companion AI projects.

---

## 1. High-Value Analytical Architectural Patterns

### Pattern 1: Non-Destructive Calculation Filter
In legal compliance acoustics, raw measurement telemetry must remain **completely immutable**. When an operator tags an interval as `Exclude` or performs a `Residual Sound Correction`:

$$\text{Raw Physical Measurement} \xrightarrow{\text{immutable}} \text{Marker Filter} \xrightarrow{\text{dynamic}} L_{\text{Aeq, corrected}} \xrightarrow{+ K_t + K_i} L_r$$

- **Implementation Blueprint:** Store raw measurement samples as an immutable time-series array or SQLite table. Markers are defined as interval objects:
  ```dart
  class MarkerInterval {
    final String id;
    final MarkerType type; // m1, m2, m3, exclude
    final DateTime startTime;
    final DateTime endTime;
    final String label;
  }
  ```
  The calculation engine evaluates $L_{\text{Aeq}}$ over the subset of samples where $t \notin [\text{exclude}.\text{start}, \text{exclude}.\text{end}]$ instantaneously without altering recorded files.

---

### Pattern 2: 4-Channel Non-Destructive Marker Ribbon
Field surveyors require multi-class event annotation:
- **Channel 1 (M1):** Specific Target Noise (e.g. Factory compressor, ventilation exhaust).
- **Channel 2 (M2):** Community Activity (e.g. Music, voices, lawnmower).
- **Channel 3 (M3):** Transient Disturbances (e.g. Aircraft flyover, train pass-by).
- **Channel 4 (Exclude):** Extraneous Interferences to be excised from legal $L_{\text{Aeq}}$ (e.g. Operator cough, dog bark, wind gust).

The UI renders these as 4 horizontal color ribbons directly beneath the time-history profile, with click-and-drag creation and edge resizing.

---

### Pattern 3: Retroactive Back-Erase Buffer (5s / 10s Pre-Delay)
Operators cannot anticipate sudden noise events. By the time an operator hears an aircraft or barking dog and taps `Exclude`, the initial peak has already contaminated the measurement:
- **Mechanism:** The application continuously caches the last 10 seconds of raw telemetry in a FIFO ring buffer.
- **Trigger:** When the operator taps `Exclude`, the start timestamp is automatically backdated:
  $$t_{\text{start}} = t_{\text{tap}} - \Delta t_{\text{pre-delay}} \quad (\text{where } \Delta t = 5\text{ s or } 10\text{ s})$$
  This retroactively captures the onset of the unwanted noise event.

---

### Pattern 4: Dual-Split Surveyor Studio (Synchronized Time & Spectrum)
Environmental surveying is significantly enhanced when time-history and spectral distribution are viewed concurrently:
- **Top Half:** High-density 1-second stepped time-history profile ($L_{\text{Aeq}}, L_{\text{AFmax}}, L_{\text{AFmin}}$) spanning the entire survey with interactive scrubbing cursor.
- **Bottom Half:** 36-band 1/3-octave spectrum updating dynamically to display the exact frequency distribution of whichever 1-second time slice the cursor is resting upon.

---

### Pattern 5: Objective Tonality Assessment (ISO 1996-2 / DIN 45681)
Statutory noise regulations impose legal penalties ($K_t = 0\text{ to } 6\text{ dB}$) if a noise source contains audible pure tones (transformer hum, motor whine).
- **Algorithm:**
  1. Scan the 36-band spectrum for local peaks where $L_i - L_{i-1} \ge \Delta L_{\text{threshold}}$ and $L_i - L_{i+1} \ge \Delta L_{\text{threshold}}$.
  2. Compute the arithmetic average level of the masking background bands:
     $$L_{\text{masking}} = \frac{L_{i-2} + L_{i-1} + L_{i+1} + L_{i+2}}{4}$$
  3. Evaluate tonal prominence $\Delta L_{\text{tone}} = L_i - L_{\text{masking}}$.
  4. Assign tone adjustment penalty $K_t$ based on frequency band and regulatory threshold curves.

---

### Pattern 6: Live Wi-Fi Audio Streaming & WSOLA Scrubbing
- **Live Stream:** Connect to SLM uncompressed PCM or compressed stream on port 80/WebSocket to route live audio directly to operator headphones, validating noise sources remotely without standing near the microphone.
- **WSOLA Scrub:** In desktop post-processing, playback audio at accelerated speeds (2x, 4x, 8x, 16x) using **Waveform Similarity Overlap-Add (WSOLA)** pitch-correction, allowing hours of audio surveys to be audited in minutes without the "chipmunk" frequency-shifting effect.

---

## 2. Implementation Checklist for New AI Vibe Coding Builds

```
Phase 1: Foundation & Telemetry Integration
[ ] Configure Web-XI HTTP client with connection recovery and gateway rejection.
[ ] Parse live broadband parameters (LAF, LAS, LCpeak, LZpeak, LAeq, LCeq, LZeq).
[ ] Implement centibels-to-decibels scaling rule (raw / 100.0).
[ ] Enforce monospace tabular numerals across all numeric telemetry displays.

Phase 2: Remote Control & Hardware Display
[ ] Stream live LCD frame dump from /display/tmp/screenDump.png at 4 Hz.
[ ] Build authentic 7-key virtual keypad sending POST /WebXi/Applications/SLM/Key.
[ ] Implement video recording pipeline with sequential PNG capture and FFmpeg x264 muxing.
[ ] Configure zero-prompt direct saving to default working directory.

Phase 3: Frequency Analysis Studio
[ ] Implement 36-band 1/3-octave bar chart with 20–90 dB default and 20–140 dB extension.
[ ] Support Live, Measuring, and Saved plot modes.
[ ] Render multi-weighting bars (A, C, Z) side-by-side with elevated floating LZF cap.
[ ] Freeze Saved mode values completely from loaded file data.
[ ] Integrate pure Dart BKC binary container parser (0x72E176FB).

Phase 4: Advanced Environmental Metrology
[ ] Implement non-destructive 4-channel marker ribbon (M1, M2, M3, Exclude).
[ ] Add 5s / 10s retroactive pre-delay back-erase buffer.
[ ] Build logarithmic residual sound subtraction engine with 3-tier regulatory gating.
[ ] Implement synchronized dual-split time-history and spectrum view.
```
