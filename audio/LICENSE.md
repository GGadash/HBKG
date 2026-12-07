# HBKG Demo Studio Audio Playback & Codec Licensing

This document provides licensing details, copyright notices, and format specifications for audio assets and decoders used in **HBKG Sound Level Meter Studio** Demo Mode.

---

## 1. Supported Audio Codecs & Standards

HBKG Demo Studio supports five primary audio formats for acoustic simulation, spectral modeling, and hardware speaker streaming:

| Format / Codec | Extension(s) | Specification / Authority | Licensing & Royalty Status |
| :--- | :--- | :--- | :--- |
| **Opus** | `.opus` | IETF RFC 6716 (Xiph.Org / Mozilla / Skype) | **Royalty-Free Open Standard** (3-Clause BSD License). Fully unencumbered. |
| **MP3** | `.mp3` | ISO/IEC 11172-3 / ISO/IEC 13818-3 | **Public Domain**. All patents expired worldwide in April 2017 (Fraunhofer IIS & Technicolor announcement). |
| **AAC** | `.aac`, `.m4a` | ISO/IEC 13818-7 / ISO/IEC 14496-3 | Decoded via native OS platform media frameworks (Windows Media Foundation / Android MediaPlayer). |
| **WAV (PCM)** | `.wav` | Microsoft / IBM RIFF Specification | **Public Domain Open Container** for uncompressed linear PCM audio. |
| **FLAC** | `.flac` | Xiph.Org Foundation | **Free Lossless Audio Codec** (BSD License). Completely open and royalty-free. |

---

## 2. Bundled Demo Audio Samples Attribution

All sample audio files included in the default `audio/` directory are provided under permissive, non-commercial and open Creative Commons licenses from the [Freesound.org](https://freesound.org/) community:

### 2.1 Environmental & Industrial Acoustics
* **`Birds-chirping_LQ_by_capaholiczsfx.opus`**:
  * Author: `capaholiczsfx` (Freesound)
  * License: Creative Commons Attribution 3.0 Unported ([CC-BY 3.0](https://creativecommons.org/licenses/by/3.0/))
  * Usage: High-frequency transient and biophonic tonal noise simulation (2 kHz - 8 kHz).

* **`Compressor_LQ_by_freesound_community.opus`**:
  * Author: Freesound Community
  * License: Creative Commons 0 1.0 Universal ([CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/))
  * Usage: Steady-state mechanical motor hum and broadband compressor noise simulation.

* **`Impulse_dropping_LQ_by_freesound_community.opus`**:
  * Author: Freesound Community
  * License: Creative Commons 0 1.0 Universal ([CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/))
  * Usage: Impulse detector verification ($L_{\text{AI}}, L_{\text{peak}}$ dynamic overshoot).

* **`Impulse_hitting-thumping_LQ_by_freesound_community.opus`**:
  * Author: Freesound Community
  * License: Creative Commons 0 1.0 Universal ([CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/))
  * Usage: Heavy structural thump and percussive shock wave verification.

* **`Industrial_factory-1_LQ_by_freesound_community.opus`**:
  * Author: Freesound Community
  * License: Creative Commons 0 1.0 Universal ([CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/))
  * Usage: Industrial manufacturing plant acoustic simulation.

* **`Industrial_factory-2_LQ_by_freesound_community.opus`**:
  * Author: Freesound Community
  * License: Creative Commons 0 1.0 Universal ([CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/))
  * Usage: Heavy machinery and mechanical ventilation noise simulation.

* **`Industrial_groaning-metal_MQ_by_dragon-studio.opus`**:
  * Author: `dragon-studio` (Freesound)
  * License: Creative Commons Attribution 3.0 Unported ([CC-BY 3.0](https://creativecommons.org/licenses/by/3.0/))
  * Usage: Resonant metal stress and low-frequency tonal drone simulation.

* **`Traffic_city-traffic_LQ_by_soul_serenity_sounds.opus`**:
  * Author: `soul_serenity_sounds` (Freesound)
  * License: Creative Commons Attribution 4.0 International ([CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/))
  * Usage: Urban road traffic noise simulation with tyre-road interaction (63 Hz - 500 Hz).

### 2.2 Musical & Acoustic Instruments
* **`Music_dizi-flute_by_freesound_community.mp3`**:
  * Author: Freesound Community
  * License: Creative Commons 0 1.0 Universal ([CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/))
  * Usage: Tonal harmonic frequency analysis testing.

* **`Music_melodica-loop-80-bpm_by_freesound_community.mp3`**:
  * Author: Freesound Community
  * License: Creative Commons 0 1.0 Universal ([CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/))
  * Usage: Mid-frequency multi-tone acoustic validation.

* **`Music_techno-loop_by_idoberg-melodic.mp3`**:
  * Author: `idoberg` (Freesound)
  * License: Creative Commons Attribution 3.0 Unported ([CC-BY 3.0](https://creativecommons.org/licenses/by/3.0/))
  * Usage: Periodic rhythmic beats, bass transients, and dynamic range testing.

---

## 3. Distribution & Packaging Notice

The sample audio files are non-commercial demonstration assets bundled exclusively with HBKG Studio portable packages for educational, testing, and offline algorithm verification purposes. Users can introduce their own audio files in Opus, MP3, AAC, WAV, or FLAC formats by selecting any local folder in Demo Studio or Settings.
