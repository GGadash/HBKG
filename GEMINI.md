# Project Instructions & Permanent Guidelines

## HBKG Sound Level Meter - Engineering & UI Requirements

### 1. Source of Z, C and A values
In frequency analysis, the Z, C and A values shall be read directly from the SLM. They shall not be calculated or derived from another weighting.
If any value must be calculated or derived, such as obtaining C or A from Z (e.g. if the instrument profile only streams Z-weighted spectrum in a particular mode), clearly identify it as a calculated/derived value. Show this information visibly somewhere on the screen, such as in an information section / banner at the bottom.

### 2. Clearly Distinguish Different Leq and L values
Always clearly distinguish between:
* **Aggregated/cumulative Leq**: Leq over the whole measurement, such as $L_{\text{Aeq}}$, $L_{\text{Ceq}}$ and $L_{\text{Zeq}}$.
* **Current/short-term Leq**: the current short-time-period Leq, such as $L_{\text{Aeq},t}$, $L_{\text{Ceq},t}$ and $L_{\text{Zeq},t}$. This may be approximately 125 ms or another interval provided by the SLM. Check the SLM documentation and use the actual value provided by the instrument. These are not cumulative values.
* **Instantaneous L values**: such as $L_{\text{AF}}$, $L_{\text{CF}}$, $L_{\text{ZF}}$, $L_{\text{AS}}$, $L_{\text{CS}}$, $L_{\text{ZS}}$, $L_{\text{AI}}$, $L_{\text{CI}}$, $L_{\text{ZI}}$.

Use the correct terminology and labels throughout the interface, especially in the 1/3-octave frequency histograms.

### 3. Frequency Analysis - Live Mode
* **Live mode means live display without an active measurement.**
* In Live mode, show **Leq** and **L**.
* When both chosen, Leq shall be in bars, L in caps.
* If only one is selected, it is displayed in bars.
* **Leq (current/short-term)** shall be the default selection and shall show:
  * $L_{\text{Aeq},t}$
  * $L_{\text{Ceq},t}$
  * $L_{\text{Zeq},t}$ (default)
* **L** can be selected using a toggle and shall show the instantaneous/time-weighted levels:
  * $L_{\text{AF}}$, $L_{\text{CF}}$, $L_{\text{ZF}}$ when Fast is selected
  * $L_{\text{AS}}$, $L_{\text{CS}}$, $L_{\text{ZS}}$ when Slow is selected
  * $L_{\text{AI}}$, $L_{\text{CI}}$, $L_{\text{ZI}}$ when Impulse is selected
* Within both Leq and L, A, C and Z shall be selectable using checkboxes, with Z selected by default.
* In Live mode, the displayed Leq values are **current/short-term Leq values**, not aggregated/cumulative Leq, because an aggregated measurement value is not available in this mode.
* Treat these as the current SLM-provided Leq interval, approximately 125 ms or whatever interval is actually specified by the SLM documentation. Verify this from the documentation/API before implementation. Read these values directly from the SLM. Do not calculate them.

### 4. Frequency Analysis - Measuring Mode
In **Measuring mode**, aggregated/cumulative values are available.
* For the frequency-band **Bars**:
  * **Leq (aggregated/cumulative)** shall be the default.
  * Other selectable options (multiple allowed):
    * $L_{10}$
    * $L_{50}$
    * $L_{90}$
* For the frequency-band **Cap / horizontal cap marker**:
  * **Leq (current/short-term)** shall be the default.
  * The other option shall be **L**.
* The same behavior and selections shall apply to **Loaded/Saved measurements**, using the values available in the saved measurement data.

### 5. Frequency Weighting Setting
Frequency weighting shall be one independent setting:
* Z
* C
* A
Use checkboxes so that one or more can be selected. Z shall be selected by default.

### 6. Time Weighting Setting
Provide a separate setting called **Time Selection**:
* Fast (F)
* Slow (S)
* Impulse (I)
Here, **L** means the time-weighted level corresponding to the selected time selection:
* Fast → $L_F$
* Slow → $L_S$
* Impulse → $L_I$
The final displayed parameter depends on both Frequency Weighting and Time Selection. For example:
* A + Fast → $L_{\text{AF}}$
* C + Fast → $L_{\text{CF}}$
* Z + Fast → $L_{\text{ZF}}$
* A + Slow → $L_{\text{AS}}$
* Z + Impulse → $L_{\text{ZI}}$

### 7. Measurement-Type Selection
Provide another independent setting to select:
* **Leq (aggregated/cumulative)**
* **Leq (current/short-term)**
* **L**
**Leq (aggregated/cumulative)** shall be grayed out/inactive in Live mode because cumulative measurement values are not available there.

### 8. Multiple Bars in Histograms
Provide a style setting for how multiple bars are displayed:
* When multiple bars are enabled, the default shall be **overlapping bars**, rather than separately grouped bars.
* Provide an option to switch between overlapping and separately grouped bars.
* For overlapping bars, use this default drawing/overlay order:
  * Z behind
  * C in the middle
  * A on top
  (Z will usually be the highest level, so it should normally be behind the others).
* For percentile levels, use a similar drawing order:
  * $L_{10}$ behind
  * $L_{50}$ in the middle
  * $L_{90}$ on top

### 9. Special Colour Handling When the Normal Order is Reversed
* Use a dynamically changing color palette depending on the requirement of colors. Color contrast shall be there to distinguish.
* If 3 colors chosen, use vivid Blue, Green, Red. When other colors are introduced, make them dynamically distinguishable.
* Each color shall be selectable for each parameter. Include a color palette to choose, that shows basic colors and full spectrum and typable RGB / hex values.
* In an appropriate way, include 2 main color options to toggle: **Colorful** and **Gradient**. Gradient means same color, different levels of it (e.g. shades of blue, where only lightness/luminosity changes).
* Sometimes the normal $Z > C > A$ level order may not apply. For example, at some frequencies around 2–4 kHz, an A-weighted 1/3-octave level may be higher than the C- or Z-weighted level.
* When one bar covers another because the actual level ordering differs from the normal drawing order, use a contrasting colour or other clear visual treatment (e.g. distinct outline, contrasting highlight, or hatched border) so that the overlap remains clearly distinguishable.
* Check the actual relationship between A, C and Z in the relevant frequency bands before implementing special handling.

### 10. SLM Documentation & Direct Hardware Integration
Before implementing SLM-related behavior, carefully check the relevant SLM documentation and live API:
* How current/short-term Leq values are provided and their actual time interval.
* How instantaneous/time-weighted L values are provided.
* How A, C and Z frequency-weighted values are provided.
* How 1/3-octave frequency-band values are provided.
* Which Fast, Slow and Impulse values are available.
* Which values are available in Live mode versus Measuring mode.
* Do not assume, reconstruct, or mathematically derive values that the SLM itself provides. Use actual values supplied by the SLM wherever possible.
* SLM is accessible online with IP `192.168.137.214`.

### 11. Strict Acoustic Logic, No Arbitrary Derivations or Assumptions
* **Acoustic Physics & Standard Norms**: In sound measurement standards (IEC 61672), Z-weighting is flat/unweighted ($0\text{ dB}$ attenuation across audible frequencies), whereas C-weighting rolls off at lower and higher frequencies, and A-weighting heavily attenuates low frequencies. Therefore, $Z$ is almost always higher than or equal to $C$ ($Z \ge C$).
* **Zero Arbitrary Offsets or Synthetic Hacks**: Never arbitrarily add or subtract offsets (such as adding $+2.0\text{ dB}$ to $Z$-bands to synthesize $C$). Such assumptions violate fundamental acoustics and physical sound level meter norms.
* **Missing or Disabled Data Handling**: If a parameter was disabled, unlogged, or not provided by the SLM (e.g., $C$-weighting disabled in a setup template), represent it faithfully as unlogged / `'---'` / `'--- (Disabled)'`.
* **Proactive User Consultation**: Whenever there are questions, doubts, missing data, or ambiguities regarding instrument output or acoustic parameters, **always ask the user directly**, provide well-reasoned suggestions/options, and let the user choose the path forward. Never make ungrounded assumptions.

