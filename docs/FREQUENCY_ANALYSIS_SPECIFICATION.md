# HBKG Frequency Analysis Master Specification

This document records the exact, binding engineering and UI requirements for Frequency Analysis in HBKG Studio, based on authentic Brüel & Kjær sound level meter operation (HBK 2255 / BKC containers / Web-XI protocol).

---

## 1. Source of Z, C, and A Frequency Weightings
- **Direct Hardware Ingestion**: In Frequency Analysis, all frequency spectrum arrays ($Z$, $C$, and $A$) must be requested and read directly from the Sound Level Meter (SLM) streams.
- **Explicit Calculation Notice**: If the instrument profile streams only a specific weighting (e.g. $Z$-weighted base spectrum) and $A$ or $C$ weightings must be derived, the system **must visibly state** that they are calculated/derived (e.g. via a persistent informational banner/chip at the bottom of the screen: *"Derived from Z-spectrum via IEC 61672:2013 weighting curves"*). If the SLM streams them directly, no derivation notice is shown.

---

## 2. Rigorous Distinction of Acoustic Metrics
The interface must consistently distinguish between three distinct acoustic classes:
1. **Aggregated / Cumulative $L_{\text{eq}}$**:
   - Integrated over the entire active measurement duration ($T_{\text{meas}}$).
   - Symbols: $L_{\text{Aeq}}$, $L_{\text{Ceq}}$, $L_{\text{Zeq}}$.
   - **Only available when the SLM is in Measuring, Paused, or ResultMeasured states, or from loaded files.**
2. **Current / Short-Term $L_{\text{eq}}$ ($L_{\text{eq},t}$)**:
   - High-rate sub-interval $L_{\text{eq}}$ provided by the SLM (typically $t = 125\text{ ms}$ or $1\text{ s}$).
   - Symbols: $L_{\text{Aeq},t}$, $L_{\text{Ceq},t}$, $L_{\text{Zeq},t}$.
   - Available **both** in Live mode and Measuring mode.
3. **Instantaneous Sound Level ($L$)**:
   - Exponentially time-weighted level according to the selected detector:
     - **Fast (F, $\tau = 125\text{ ms}$)**: $L_{\text{AF}}$, $L_{\text{CF}}$, $L_{\text{ZF}}$
     - **Slow (S, $\tau = 1000\text{ ms}$)**: $L_{\text{AS}}$, $L_{\text{CS}}$, $L_{\text{ZS}}$
     - **Impulse (I, $\tau_{\text{rise}} = 35\text{ ms}$, $\tau_{\text{decay}} = 1500\text{ ms}$)**: $L_{\text{AI}}$, $L_{\text{CI}}$, $L_{\text{ZI}}$

---

## 3. Live Mode (Standby / Monitoring without Running Measurement)
- **Bar & Cap Behavior**:
  - If **both** $L_{\text{eq}}$ and $L$ are enabled: $L_{\text{eq}}$ is rendered as solid **Bars**, and $L$ is rendered as floating horizontal **Caps**.
  - If **only one** is selected, that selection is rendered as solid **Bars**.
- **Default Selection**:
  - $L_{\text{eq}}$ (current/short-term, $L_{\text{Zeq},t}$) is enabled by default.
  - $L$ is selectable via a toggle/checkbox.
- **Weightings**:
  - $Z$, $C$, $A$ are individually selectable via checkboxes. $Z$ is selected by default.
  - In Live mode, cumulative/aggregated $L_{\text{eq}}$ is **grayed out / disabled** because cumulative measurement integration is not running on the instrument.

---

## 4. Measuring Mode (Active SLM Measurement)
- **Bar Representation**:
  - Default: Cumulative $L_{\text{eq}}$ ($L_{\text{Aeq}}$, $L_{\text{Ceq}}$, $L_{\text{Zeq}}$).
  - Multi-select statistical percentiles: $L_{10}$, $L_{50}$, $L_{90}$.
- **Cap Representation**:
  - Default: Current / Short-Term $L_{\text{eq}}$ ($L_{\text{eq},t}$).
  - Alternative option: Instantaneous $L$ ($L_F$, $L_S$, $L_I$).
- **Loaded / Saved Files**:
  - Follow the exact same visual hierarchy and options using the data blocks contained within the loaded file (e.g. `.bkc`, `.total.bkc`).

---

## 5. Frequency Weighting Setting
- Independent control group: **$Z$**, **$C$**, **$A$** via checkboxes.
- $Z$ is enabled by default. Multiple weightings can be active simultaneously.

---

## 6. Time Weighting Setting
- Independent control group: **Time Selection**:
  - **Fast ($F$)** (default)
  - **Slow ($S$)**
  - **Impulse ($I$)**
- Determines the instantaneous metric $L$:
  - $A$ + Fast $\rightarrow L_{\text{AF}}$
  - $C$ + Fast $\rightarrow L_{\text{CF}}$
  - $Z$ + Fast $\rightarrow L_{\text{ZF}}$
  - $A$ + Slow $\rightarrow L_{\text{AS}}$
  - $Z$ + Slow $\rightarrow L_{\text{ZS}}$
  - $A$ + Impulse $\rightarrow L_{\text{AI}}$
  - $Z$ + Impulse $\rightarrow L_{\text{ZI}}$

---

## 7. Measurement-Type Setting
- Independent multi-selection:
  - **$L_{\text{eq}}$ (Aggregated/Cumulative)** — *disabled/grayed out in Live Mode*
  - **$L_{\text{eq}}$ (Current/Short-Term, $t=125\text{ ms}$)**
  - **$L$ (Instantaneous Time-Weighted)**

---

## 8. Multiple Bar Rendering Styles & Overlay Order
- **Bar Display Style**:
  - Default: **Overlapping Bars** (translucent / stratified depth).
  - Alternate: **Grouped Bars** (side-by-side per 1/3-octave band).
- **Default Depth Layering Order (Back to Front)**:
  - Weightings: $Z$ (Back) $\rightarrow C$ (Middle) $\rightarrow A$ (Front).
  - Percentiles: $L_{10}$ (Back) $\rightarrow L_{50}$ (Middle) $\rightarrow L_{90}$ (Front).

---

## 9. Color Palette & Dynamic Inversion Handling
- **Color Modes**:
  - **Colorful**: Distinct high-contrast hues (Default 3-color: Vivid Blue for $Z$, Vivid Green for $C$, Vivid Red for $A$).
  - **Gradient**: Monochromatic lightness/luminance ramp (e.g. dark navy $\rightarrow$ royal blue $\rightarrow$ sky blue).
- **Custom Color Picker**:
  - Palette swatches, HSV color wheel / full spectrum, and typable RGB / Hex values for every parameter.
- **Normal Order Reversal Handling**:
  - In certain frequency bands (notably $2\text{ kHz}$ to $4\text{ kHz}$ where the $A$-weighting curve has a $+1.2\text{ dB}$ boost relative to $Z$), $A$ can exceed $Z$ or $C$.
  - When a foreground bar is taller than the background bar, it naturally shows, but when an overlap obscures a lower bar or breaks the expected silhouette, a high-contrast edge border / contour highlight is dynamically rendered so all layers remain distinct.

---

## 10. Hardware Verification on HBK 2255 (192.168.137.214)
- Web-XI endpoint verification:
  - Inspect `/WebXi/v1/hardware` and `/WebXi/v1/software`.
  - Inspect active measurement streams for 1/3-octave spectrum:
    - Broadband SLM measurements ($L_{\text{AF}}$, $L_{\text{AS}}$, $L_{\text{AI}}$, $L_{\text{Aeq}}$, $L_{\text{Ceq}}$, $L_{\text{Zeq}}$, etc.).
    - Spectrum streams (e.g., $L_{\text{ZF},125\text{ms}}$, $L_{\text{Zeq},125\text{ms}}$, $L_{\text{Zeq},T}$).
  - Preserve exact centibel scaling ($cB / 100 \rightarrow\text{dB}$).
