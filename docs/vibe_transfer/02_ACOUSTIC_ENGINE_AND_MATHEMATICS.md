# Acoustic Metrology Engine, Mathematics & Standards

## 1. Acoustic Descriptors & Time Weightings

In compliance with **IEC 61672-1:2013 (Electroacoustics – Sound Level Meters)**, acoustic signals are evaluated using exponential time integration and frequency response curves.

### Exponential Time Weightings
1. **Fast ($F$):** Time constant $\tau = 125\text{ ms}$. Tracks rapid acoustic variations (speech, passing vehicles, animal sounds).
2. **Slow ($S$):** Time constant $\tau = 1000\text{ ms}$ ($1\text{ s}$). Averages fluctuations for steady environmental noise surveys.
3. **Impulse ($I$):** Time constant $\tau_{\text{rise}} = 35\text{ ms}$, $\tau_{\text{decay}} = 1500\text{ ms}$. Detects rapid transient bursts (gunfire, metal stamping, pile driving).
4. **Peak ($peak$):** True unweighted peak instantaneous sound pressure:
   $$L_{\text{peak}} = 20 \log_{10} \left( \frac{|p_{\text{peak}}|}{p_0} \right) \quad \text{where } p_0 = 20\ \mu\text{Pa}$$

### Frequency Weighting Filters
- **A-Weighting ($A$):** Emulates human ear sensitivity at moderate levels ($40\text{ phon}$ equal-loudness contour). Attenuates low frequencies strongly. Mandated for occupational health and environmental nuisance regulations.
- **C-Weighting ($C$):** Nearly flat response with mild low and high frequency roll-off. Used to assess structural vibration potential and peak noise.
- **Z-Weighting ($Z$ - Zero):** Flat frequency response ($10\text{ Hz}$ to $20\text{ kHz} \pm 1.5\text{ dB}$). Represents the true acoustic energy without spectral attenuation.

---

## 2. Equivalent Continuous Sound Level ($L_{\text{eq}}$)

The equivalent continuous sound pressure level $L_{\text{eq}}$ represents the steady decibel level that contains the identical acoustic energy as the fluctuating noise over measurement interval $T$:

$$L_{\text{eq}, T} = 10 \log_{10} \left( \frac{1}{T} \int_0^T \frac{p^2(t)}{p_0^2}\ dt \right)\ \text{dB}$$

### Key Integrating Parameters in HBKG:
- **$L_{\text{Aeq}}$:** Continuous equivalent A-weighted level.
- **$L_{\text{Ceq}}$:** Continuous equivalent C-weighted level.
- **$L_{\text{Zeq}}$:** Continuous equivalent unweighted level.
- **$L_{\text{AFeq}}$:** Fast equivalent continuous level (in integrating meters, mathematically identical to $L_{\text{Aeq}}$).
- **$L_{\text{AIeq}}$:** Impulse equivalent continuous sound level.

---

## 3. Acoustic Differential Descriptors

HBKG Studio continuously computes and displays two prominent acoustic differentials:

### 1. Low-Frequency Noise Descriptor ($L_{\text{Ceq}} - L_{\text{Aeq}}$)
$$\Delta L_{\text{LF}} = L_{\text{Ceq}} - L_{\text{Aeq}}$$
- **Regulatory Foundation:** ISO 1996-2, DIN 45680, UK DEFRA Low Frequency Criteria.
- **Interpretation:**
  - $\Delta L_{\text{LF}} < 10\text{ dB}$ $\rightarrow$ High-frequency or standard broadband noise.
  - $10\text{ dB} \le \Delta L_{\text{LF}} \le 15\text{ dB}$ $\rightarrow$ Moderate low-frequency energy.
  - $\Delta L_{\text{LF}} > 15\text{ dB}$ $\rightarrow$ **Dominant low-frequency content** (transformers, industrial fans, diesel generators, marine engines).

### 2. Impulsiveness Prominence Descriptor ($L_{\text{AIeq}} - L_{\text{AFeq}}$)
$$\Delta L_{\text{Impulse}} = L_{\text{AIeq}} - L_{\text{AFeq}} \quad (\text{where } L_{\text{AFeq}} \equiv L_{\text{Aeq}})$$
- **Regulatory Foundation:** Nordtest ACOU 112, BS 4142, French NF S 31-010.
- **Interpretation:**
  - $\Delta L_{\text{Impulse}} < 2.0\text{ dB}$ $\rightarrow$ Non-impulsive steady sound.
  - $2.0\text{ dB} \le \Delta L_{\text{Impulse}} \le 5.0\text{ dB}$ $\rightarrow$ Moderately impulsive noise.
  - $\Delta L_{\text{Impulse}} > 5.0\text{ dB}$ $\rightarrow$ **Highly impulsive noise** (pneumatic hammers, hammering, explosions). Triggers statutory $K_i$ penalties in legal rating level ($L_r$) calculations.

---

## 4. 1/3-Octave Spectral Analysis & Nominal Frequencies

HBKG Studio adheres to **IEC 61260-1 (Fractional-Octave-Band Filters)** with three configurable bandwidth profiles:

| Profile Mode | Band Count | Frequency Range | Center Frequencies |
| :--- | :---: | :---: | :--- |
| **Extended (Default)** | **36 Bands** | **$6.3\text{ Hz}$ to $20\text{ kHz}$** | `6.3, 8, 10, 12.5, 16, 20, 25, 31.5, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, 800, 1k, 1.25k, 1.6k, 2k, 2.5k, 3.15k, 4k, 5k, 6.3k, 8k, 10k, 12.5k, 16k, 20k` |
| **Normal** | **33 Bands** | **$12.5\text{ Hz}$ to $20\text{ kHz}$** | `12.5 Hz` through `20 kHz` |
| **Infrasound** | **44 Bands** | **$1.0\text{ Hz}$ to $20\text{ kHz}$** | `1 Hz` through `20 kHz` (Captures wind turbine infrasound) |

### IEC 61672 Standard Weighting Tables (36 Bands)

```
Freq [Hz]  |  A-Weighting [dB]  |  C-Weighting [dB]
-----------+--------------------+------------------
6.3        |     -26.2          |       -8.9
8          |     -22.5          |       -6.1
10         |     -19.1          |       -4.4
12.5       |     -16.1          |       -3.0
16         |     -13.4          |       -2.0
20         |     -10.9          |       -1.3
25         |      -8.6          |       -0.8
31.5       |      -6.6          |       -0.5
40         |      -4.8          |       -0.3
50         |      -3.2          |       -0.2
63         |      -1.9          |       -0.1
80         |      -0.8          |        0.0
100        |       0.0          |        0.0
125        |       0.0          |        0.0
160        |       0.0          |        0.0
200        |       0.0          |        0.0
250        |       0.0          |        0.0
315        |       0.0          |        0.0
400        |       0.0          |        0.0
500        |       0.0          |        0.0
630        |       0.0          |        0.0
800        |       0.0          |        0.0
1k         |       0.0          |        0.0
1.25k      |      +0.6          |       -0.1
1.6k       |      +1.0          |       -0.1
2k         |      +1.2          |       -0.2
2.5k       |      +1.3          |       -0.3
3.15k      |      +1.2          |       -0.5
4k         |      +1.0          |       -0.8
5k         |      +0.5          |       -1.3
6.3k       |      -0.1          |       -2.0
8k         |      -1.1          |       -3.0
10k        |      -2.5          |       -4.4
12.5k      |      -4.3          |       -6.2
16k        |      -6.6          |       -8.5
20k        |      -9.3          |      -11.2
```

---

## 5. Spectral Decibel Energetic Summation

To synthesize broadband values ($L_{\text{Aeq}}, L_{\text{Ceq}}, L_{\text{Zeq}}$) from a 1/3-octave spectrum, decibels cannot be added linearly. They must be converted to linear sound powers, summed, and converted back:

$$L_{\text{total}} = 10 \log_{10} \left( \sum_{i=1}^{N} 10^{\frac{L_i + W_i}{10}} \right)\ \text{dB}$$

Where:
- $L_i$ = Raw unweighted decibel level in band $i$.
- $W_i$ = Frequency weighting correction (e.g. $A_i$ or $C_i$) in dB.

---

## 6. ISO Noise Rating (NR) Curves Calculation

Noise Rating (NR) per **ISO R 1996 / ISO 1999** establishes acceptable indoor background sound levels across octave bands from $31.5\text{ Hz}$ to $8\text{ kHz}$.

For each octave band $i$, the Noise Rating number $NR_i$ is evaluated by:
$$NR_i = \frac{L_i - a_i}{b_i}$$

Where constants $(a_i, b_i)$ are defined by ISO:
- $31.5\text{ Hz}$: $a = 55.4, b = 0.681$
- $63\text{ Hz}$: $a = 35.4, b = 0.790$
- $125\text{ Hz}$: $a = 22.0, b = 0.870$
- $250\text{ Hz}$: $a = 12.0, b = 0.930$
- $500\text{ Hz}$: $a = 4.8, b = 0.974$
- $1\text{ kHz}$: $a = 0.0, b = 1.000$
- $2\text{ kHz}$: $a = -3.5, b = 1.015$
- $4\text{ kHz}$: $a = -6.1, b = 1.025$
- $8\text{ kHz}$: $a = -8.0, b = 1.030$

The final **Noise Rating ($NR$)** is determined by the maximum over all bands:
$$NR = \max_{i} (NR_i) \quad \text{and the decisive band is } \arg\max_{i} (NR_i)$$

---

## 7. Residual Sound Subtraction Engine

When surveying a specific target noise source in the presence of continuous background ambient noise, the true specific sound level $L_{\text{spec}}$ is determined via logarithmic subtraction:

$$L_{\text{spec}} = 10 \log_{10} \left( 10^{\frac{L_{\text{total}}}{10}} - 10^{\frac{L_{\text{residual}}}{10}} \right)\ \text{dB}$$

### Three-Tier Compliance Rules (ISO 1996-2 / BS 4142):
1. **$\Delta L = L_{\text{total}} - L_{\text{residual}} > 10\text{ dB}$:** Residual noise has negligible influence. Correction = $0.0\text{ dB}$ (Status: Green / Unaffected).
2. **$3.0\text{ dB} \le \Delta L \le 10.0\text{ dB}$:** Standard correction applied. Logarithmic subtraction is valid (Status: Yellow / Corrected).
3. **$\Delta L < 3.0\text{ dB}$:** Target sound is indistinguishable from ambient noise. Legal standards cap the maximum allowable correction at **$3.0\text{ dB}$** with a statutory warning that the measurement cannot be certified (Status: Red / Unreliable).
