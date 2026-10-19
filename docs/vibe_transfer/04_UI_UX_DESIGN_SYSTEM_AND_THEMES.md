# UI/UX Design System, Color Metrology & Typography

## 1. Brüel & Kjær Heritage Design Language

HBKG Studio adopts the restrained, functional, high-contrast industrial aesthetic of classic Brüel & Kjær instrumentation. It avoids unnecessary decorative flair in favor of razor-sharp data readability under harsh laboratory or outdoor field lighting conditions.

```
┌────────────────────────────────────────────────────────────────────────┐
│                        CORE COLOR TOKEN PALETTE                        │
├────────────────────────────────────────────────────────────────────────┤
│ Dark Canvas Base:        #0F172A (Deep Slate Navy)                     │
│ SLM Bezel Enclosure:     #1E293B (Matte Instrument Bezel)              │
│ Surface Cards:           #1E293B (Border: rgba(255,255,255,0.08))     │
│ Light Mode Canvas:       #F8FAFC (Soft Light Grey)                     │
│ Light Mode Surface:      #FFFFFF (Border: #CBD5E1)                     │
├────────────────────────────────────────────────────────────────────────┤
│ Measuring Active Accent: #10B981 (Emerald Green Pulse)                 │
│ Paused Status Accent:    #F59E0B (Amber Warning)                       │
│ Results Measured Accent: #2563EB (Royal Blue Confirmation)             │
│ Overload / Peak Accent:  #EF4444 (Crimson Danger)                      │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Standardized Frequency Weighting Color Codes

To eliminate cognitive load when inspecting complex multi-channel frequency plots, HBKG Studio standardizes color coding across charts, checkboxes, and tables:

| Weighting Series | Token Name | Hex Code | Visual Character |
| :--- | :--- | :--- | :--- |
| **A-Weighting** ($L_{\text{AF}}, L_{\text{Aeq}}$) | `_colorA` | `#2563EB` | **Vibrant Royal Blue** |
| **C-Weighting** ($L_{\text{CF}}, L_{\text{Ceq}}$) | `_colorC` | `#16A34A` | **Vibrant Emerald Green** |
| **Z-Weighting** ($L_{\text{ZF}}, L_{\text{Zeq}}$) | `_colorZ` | `#DC2626` | **Vibrant Crimson Red** |
| **Peak Cap** ($L_{\text{ZF}}\text{ Floating Cap}$) | `_colorCap` | `#CBD5E1` | **Elevated Light Slate / Grey** |

### In-App Color Customization Dialog
The Frequency tab includes an interactive color customizer allowing users to modify A, C, Z, and Cap colors dynamically. It includes built-in presets:
- **HBK Classic:** Blue (`#2563EB`), Green (`#16A34A`), Red (`#DC2626`), Cap (`#CBD5E1`).
- **High Contrast:** Cyan (`#06B6D4`), Lime (`#84CC16`), Magenta (`#D946EF`), Cap (`#F8FAFC`).
- **Monochrome Dark:** Sky (`#38BDF8`), Mint (`#34D399`), Rose (`#FB7185`), Cap (`#E2E8F0`).
- **Reset Button:** Instantly restores factory standard palette.

---

## 3. Dynamic Decibel Scaling Bar (20–90 dB vs 20–140 dB)

The vertical decibel scale across the Dashboard and Frequency Analysis defaults to **$20\text{--}90\text{ dB}$**, optimized for 95% of occupational, indoor, and environmental surveys:

```
20–90 dB Standard Scale (8 Horizontal Gridlines, 10 dB Steps):
[ 90 dB ] ─────────────────────────────────────────────────────────────
[ 80 dB ] ─────────────────────────────────────────────────────────────
[ 70 dB ] ─────────────────────────────────────────────────────────────
[ 60 dB ] ─────────────────────────────────────────────────────────────
[ 50 dB ] ─────────────────────────────────────────────────────────────
[ 40 dB ] ─────────────────────────────────────────────────────────────
[ 30 dB ] ─────────────────────────────────────────────────────────────
[ 20 dB ] ─────────────────────────────────────────────────────────────

Extend Range Checkbox Toggled (7 Horizontal Gridlines, 20 dB Steps):
[ 140 dB ] ────────────────────────────────────────────────────────────
[ 120 dB ] ────────────────────────────────────────────────────────────
[ 100 dB ] ────────────────────────────────────────────────────────────
[  80 dB ] ────────────────────────────────────────────────────────────
[  60 dB ] ────────────────────────────────────────────────────────────
[  40 dB ] ────────────────────────────────────────────────────────────
[  20 dB ] ────────────────────────────────────────────────────────────
```

---

## 4. Typography & Monospace Tabular Numeral Enforcement

Sound level readings fluctuate multiple times per second. Proportional fonts cause numeric cards to shake horizontally because digits like `1` are thinner than digits like `8`.

### Core Typography Rules:
1. **Numeric Parameter Displays:**
   - Parameter titles: `19pt`, `FontWeight.bold`.
   - Numeric values: `34pt`, `FontWeight.w900`, `fontFamily: 'monospace'`.
   - Decibel units: `15pt`, `FontWeight.w600`.
   - Font feature: Enforce `fontFeatures: [FontFeature.tabularFigures()]`.
2. **Card Aspect Ratio:** Fixed to `1.18` to guarantee ample breathing room and prevent numeric text truncation across all window dimensions.

---

## 5. Multi-Theme Switching Architecture

HBKG Studio supports three theme modes: **System**, **Dark**, and **Light**, with equal-width segmented controls positioned in the top window header:

```mermaid
flowchart LR
    Header["Window Header Selector"] --> Toggle["System | Dark | Light"]
    Toggle --> Provider["AppThemeProvider"]
    Provider --> Notify["notifyListeners()"]
    Notify --> MaterialApp["MaterialApp.theme / darkTheme / themeMode"]
    MaterialApp --> Shell["MainNavigationShell Repaint"]
```

- **Default Theme:** **Dark** mode is the authoritative application default.
- **Adaptive Helpers:** All widgets use `HbkgColors.adaptiveTextPrimary(context)` and `HbkgColors.adaptiveTextSecondary(context)` to resolve contrast dynamically based on the active brightness.
