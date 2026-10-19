# HBKG Android Mobile — UX/UI Design Specification & Ergonomic Guidelines

## 1. Mobile Ergonomic Philosophy: Field-First Acoustic Testing

Field noise measurement presents harsh, unpredictable physical environments:
- Acousticians often hold a heavy sound level meter or microphone mast in one hand, while operating the smartphone in the other hand.
- Ambient sunlight outdoors requires **high-contrast, glare-resistant typography** and vivid color weighting cues.
- Measurements must never be accidentally disrupted by loose grip or inadvertent palm touches.

Therefore, HBKG Mobile is designed around **Three Foundational UX Laws**:
1. **The Thumb Zone Priority**: All primary mission-critical controls (Measurement Start/Pause, Weighting Selectors, and ISO Event Markers) are positioned within the lower 40% of the screen.
2. **Progressive Disclosure**: Keep 100% of advanced acoustic and encoding options accessible, but declutter the primary view using expandable panels, contextual chips, and draggable modal sheets.
3. **Manual Adaptability**: Allow the operator to freely drag dividing handles between visual sections (e.g. digital dB gauge vs. 1/3-octave histogram) based on current inspection tasks.

---

## 2. Thumb Zone & Reachability Architecture

```text
┌──────────────────────────────────────────────┐  ▲
│ Top App Bar: Status, Battery, Gear Menu      │  │ Top Zone (Hard to Reach)
│ (Instrument IP Pill, Sync Status, Help)      │  │ Display & Low-Frequency Actions
├──────────────────────────────────────────────┤  ▼
│                                              │  ▲
│ Primary Visual Display Area:                 │  │
│ - Giant Digital Sound Level (e.g. 64.2 dB)   │  │ Mid Zone (Natural Viewing)
│ - Dynamic Broadband Arc Gauge / Bargraph     │  │ High Visual Contrast
│                                              │  │
├══════════════════════════════════════════════┤  ▼  ◄── DRAGGABLE DIVIDER HANDLE
│ Resizable Section (Manually Adjustable):     │  ▲
│ - 1/3-Octave Real-Time Spectrum Histogram    │  │ Lower-Mid Zone
│ - Touch scrubber to inspect single band dB   │  │
├──────────────────────────────────────────────┤  ▼
│ Primary Mission Control Bar:                 │  ▲
│ [ START / PAUSE ]    [ A / C / Z ]   [ F / S ]│  │
├──────────────────────────────────────────────┤  │ THUMB ZONE (Optimal Reach)
│ 4-Channel ISO 1996 Event Marker Bar          │  │ Immediate One-Handed Actuation
│ [M1: Community] [M2: Indust] [M3: Traffic]   │  │
├──────────────────────────────────────────────┤  │
│ Bottom Navigation Bar (4 Primary Tabs)       │  │
│ [Dashboard] [SLM Screen] [Spectrum] [More...]│  │
└──────────────────────────────────────────────┘  ▼
```

---

## 3. Manually Size-Adjustable Sections

On mobile screens, screen real estate is at a premium. Different testing tasks prioritize different data:
- **Broadband Survey**: The engineer needs huge digital text for $L_{\text{AF}}$ and cumulative $L_{\text{Aeq}}$ while monitoring from a distance.
- **Frequency Analysis**: The engineer needs a tall, readable 1/3-octave bar chart to locate pure tones or low-frequency rumble.

### Implementation: Vertical Adjustable Split (`AdjustableSplitView` in Vertical Mode)
1. **The Grip Divider**: A subtle horizontal divider bar with a rounded pill grip indicator.
2. **Touch Dragging**:
   - Dragging **UP** collapses the digital broadband section and expands the 1/3-octave spectrum to full height.
   - Dragging **DOWN** expands the digital broadband meter to full height and minimizes the spectrum to a compact sparkline.
3. **Snap Targets**: Three intuitive haptic snap positions:
   - `50 / 50` (Balanced Default).
   - `75 / 25` (Broadband Focus).
   - `25 / 75` (Frequency Spectrum Focus).
4. **State Persistence**: The user's chosen split position is remembered across app launches via `SharedPreferences`.

---

## 4. Progressive Disclosure: Decluttering Without Sacrificing Options

HBKG contains dozens of deep acoustic parameters (e.g. x264 presets, AAC bitrates, FLAC bit depths, GPS offsets, Web-XI slots, percentile choices, interpolation filters, refresh rates). On a mobile screen, presenting all options simultaneously creates visual clutter and decision fatigue.

### The 3-Tier Disclosure System:

| Tier | UI Component | Content & Controls |
| :---: | :--- | :--- |
| **Tier 1: Live Primary** | Always visible on main screens | **Dashboard**: Current dB level, Start/Pause/Stop, A/C/Z toggle, Fast/Slow toggle, 4 ISO marker buttons.<br>**SLM Screen**: Mirrored LCD (8 FPS / 125ms), Status Light Ring (Green/Amber/Purple), Tactile D-Pad Keypad (`▲`, `▼`, `◀`, `▶`, `☰`), Transport (`■`, `⦿`), Quick Screenshot (PNG) & Record Video (MP4). |
| **Tier 2: Contextual Expanders** | Collapsible cards & expansion tiles | GPS coordinates & OpenStreetMap link, active template name, battery voltage & memory remaining, Leq interval ($125\text{ ms}$), summary percentile chips ($L_{10}, L_{50}, L_{90}$). |
| **Tier 3: Draggable Modal Sheets** | Pull-up bottom sheets & dialogs | **Media Settings**: x264 10-preset slider, audio selector (1st: No Audio/Mute [Default], 2nd: AAC, 3rd: Opus, 4th: FLAC), bitrates, sample rates.<br>**Display Settings**: Zoom levels (Fit, 1x, 2x, 3x, 4x), interpolation filters, refresh intervals (125ms/250ms/500ms), LCD color inversion.<br>**Hub**: Metadata slot editor, device file catalog & SD card downloader. |

---

## 5. SLM Screen Digital Twin Console Ergonomics (Inspired by /display/ & Noise Partner)

The SLM Screen on mobile functions as a remote **hardware digital twin**:
1. **Status Light Ring Emulation**: Positioned at the top of the viewport, the circular LED ring dynamically transitions between Solid Green (measuring), Slow Amber (idle), Fast Amber (paused), and Purple/Red (overload), providing immediate visual confirmation from 20 meters away.
2. **Tactile Hardware D-Pad Console**: Mirrors the physical 7-button layout and `/display/` endpoints (`keyUp`, `keyDown`, `keyleft`, `keyRight`, `keyMenu`, `Stop`, `StartPause`).
   - Sized for comfortable one-handed thumb interaction with drop-shadow tactile styling.
   - Haptic vibration confirms every tap.
   - Long-press repeat (`Argument=1000`) enables rapid parameter stepping.
3. **Primary vs. Collapsible Options**:
   - The primary display and keypad occupy the visible canvas.
   - Advanced options (video/audio codecs, zoom factors, stream refresh rates, digitizer mode) slide up seamlessly in modal bottom sheets upon tapping the respective gear/fit icons, ensuring zero screen occlusion during live operation.

---

## 6. Orientation Transitions: Portrait vs. Landscape

### 6.1 Portrait Mode (Default Walking & Handheld)
- **Primary Use**: Routine monitoring, spot measurements, quick marker tagging, remote D-pad navigation.
- **Layout**: Stacked vertical flow. Digital sound level or mirrored screen at top, resizable spectrum or D-pad in the middle/bottom, primary controls and markers pinned firmly to the bottom thumb zone.

### 6.2 Landscape Mode (Tripod & Spectral Investigation)
- When rotated horizontally ($90^\circ$):
  - **Left Pane (35% width)**: Compact digital sound level meter, elapsed measurement time, start/stop button, and weighting toggles.
  - **Right Pane (65% width)**: Full-width, ultra-wide 1/3-octave frequency histogram displaying all 36 extended bands ($6.3\text{ Hz} - 20\text{ kHz}$) with zero label truncation.
  - **Touch Scrubber**: Sliding a finger across the histogram snaps an acoustic crosshair to any individual band, displaying its exact nominal frequency and dB level in an floating indicator.

---

## 7. Color Schemes, Glare Protection & Accessibility

- **Outdoor Sunlight High-Contrast Palette**:
  - Pure black background (`#0B0F19`) in Dark Mode to maximize OLED power efficiency and eliminate screen glare.
  - High-luminance fluorescent accents:
    - Live Green (`#10B981`) for active measurement and Class-1 compliance.
    - Signal Amber (`#F59E0B`) for paused status and warning thresholds.
    - Electric Blue (`#0284C7`) for secondary metrics and connection status.
- **Touch Target Dimensions**:
  - All interactive buttons conform to Android Material 3 minimum tap target guidelines: **$\ge 48 \times 48\text{ dp}$**.
  - Critical buttons (Start/Pause, Markers) feature **$\ge 56\text{ dp}$** height with distinct haptic vibration feedback (`HapticFeedback.lightImpact()`).
