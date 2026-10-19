---
name: frequency-analysis-requirements
description: Strict guidelines and hardware requirements for Frequency Analysis, SLM stream ingestion, time/frequency weightings, and visual representations.
always_on: true
---

# Frequency Analysis Requirements & Hardware Principles

### 1. Source of Z, C and A values
In frequency analysis, the Z, C and A values shall be read directly from the SLM. They shall not be calculated or derived from another weighting.
If any value must be calculated or derived, such as obtaining C or A from Z (e.g. if the instrument profile only streams Z-weighted spectrum in a particular mode), clearly identify it as a calculated/derived value. Show this information visibly somewhere on the screen, such as in an information section / banner at the bottom.

### 2. Clearly Distinguish Different Leq and L values
Always clearly distinguish between:
* **Aggregated/cumulative Leq**: Leq over the whole measurement, such as LAeq, LCeq and LZeq.
* **Current/short-term Leq**: the current short-time-period Leq, such as LAeq,t, LCeq,t and LZeq,t (approximately 125 ms or instrument-provided interval). These are not cumulative values.
* **Instantaneous L values**: such as LAF, LCF, LZF, LAS, LCS, LZS, LAI, LCI, LZI.

Use the correct terminology and labels throughout the interface, especially in the 1/3-octave frequency histograms.

### 3. Frequency Analysis - Live Mode
* Live mode means live display without an active measurement.
* In Live mode, show **Leq** and **L**.
* When both chosen, Leq shall be in bars, L in caps. If only one is selected, it is in bars.
* **Leq (current/short-term)** shall be default: LAeq,t, LCeq,t, LZeq,t (LZeq,t default).
* **L** can be selected using a toggle:
  * Fast: LAF, LCF, LZF
  * Slow: LAS, LCS, LZS
  * Impulse: LAI, LCI, LZI
* Within both Leq and L, A, C and Z shall be selectable via checkboxes (Z default).
* In Live mode, Leq values are short-term (not cumulative). Read directly from SLM.

### 4. Frequency Analysis - Measuring Mode
* In Measuring mode, aggregated/cumulative values are available.
* For Bars:
  * Leq (aggregated/cumulative) default.
  * Other selectable options (multiple allowed): L10, L50, L90.
* For Cap / marker:
  * Leq (current/short-term) default.
  * Other option: L.
* Same applies to Loaded/Saved measurements using saved data.

### 5. Frequency Weighting Setting
* Independent setting: Z, C, A via checkboxes (Z default).

### 6. Time Weighting Setting
* Separate setting "Time Selection": Fast (F), Slow (S), Impulse (I).
* Parameter = Weighting + Time (e.g., A+Fast -> LAF, Z+Slow -> LZS, Z+Impulse -> LZI).

### 7. Measurement-Type Selection
* Independent setting: Leq (aggregated/cumulative), Leq (current/short-term), L.
* Leq (aggregated/cumulative) is disabled/grayed out in Live mode.

### 8. Multiple Bars in Histograms
* Default: overlapping bars (not grouped). Option provided to switch between overlapping and grouped.
* Default drawing/overlay order: Z behind, C middle, A on top.
* Percentiles: L10 behind, L50 middle, L90 on top.

### 9. Special Colour Handling When Order is Reversed
* Dynamic color palette. Vivid Blue, Green, Red for 3 default colors.
* Color palette chooser with basic colors, full spectrum, RGB/hex.
* Two modes: Colorful and Gradient (shades/lightness of same hue).
* Contrast/highlight handling when A > Z or A > C (e.g. 2-4 kHz inverted order).

### 10. Direct Hardware Integration
* Query real SLM at 192.168.137.214 for available streams and endpoints. Never assume or synthesize if SLM provides it.
