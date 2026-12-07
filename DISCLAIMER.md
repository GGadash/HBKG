# HBKG Sound Level Meter Studio - Legal, Safety & Metrological Disclaimer

**USE CAREFULLY, CAUTIOUSLY, AND STRICTLY AT YOUR OWN RISK.**

---

### 1. Developer Liability, Misinformation & Data Safety Notice
**USE CAREFULLY AND AT YOUR OWN RISK.**
The developer and contributors assume **NO LIABILITY OR RESPONSIBILITY** for:
- Any inaccurate, misleading, or mislabeled acoustic parameters or metrics.
- Discrepancies between displayed text labels and actual instrument firmware registers.
- Loss, corruption, or unintentional modification of acoustic data, projects, or settings.
- Instrument firmware, hardware, or transducer setting alterations.
- Project disruption, financial loss, structural damage, or regulatory non-compliance resulting from the use of this software.

---

### 2. Parameter Labeling & Operational Context Notice
- **Potential Nomenclature Differences**: Certain acoustic parameters in HBKG may occasionally feature simplified, abbreviated, or alternative nomenclature compared to specific HBK instrument firmware revisions.
- **Short-Term vs. Cumulative Distinction**: In sound level meter operations, short-term levels ($L_{\text{Aeq},t}$, $L_{AF}$, etc.) and cumulative aggregate levels ($L_{\text{Aeq}}$, $L_{10}$, $L_{90}$, etc.) serve distinct metrological purposes. Users must carefully review on-screen indicators and cross-check with the physical instrument screen before interpreting values.
- **Always Cross-Check with SLM**: Always verify displayed values against the physical sound level meter display before relying on them for reporting or compliance.

---

### 3. Auxiliary Aid Status & Official Verification Mandate
- **Auxiliary Tool Only**: HBKG is designed as an auxiliary workflow companion, remote monitor, and parameter configuration tool to assist acoustic engineers in the field and laboratory.
- **Authoritative Data Source**: The **final, authoritative, and legally binding values** must always be obtained directly from the physical Sound Level Meter (HBK 2255 / B&K 2245) and official manufacturer applications (including **Enviro Noise Partner**, **Noise Partner**, and **Measurement Partner Suite**).
- **Statutory Noise Assessments**: Never submit statutory or legal environmental compliance reports based solely on unverified third-party remote screen telemetry.

---

### 4. Independent Positioning & Trademark Acknowledgment
- **HBKG** is an independent third-party client workstation developed by Gadash (Akila DJ).
- **Not Affiliated**: This software is not affiliated with, sponsored by, or endorsed by Hottinger Brüel & Kjær A/S (HBK).
- **Trademarks**: *HBK*, *Brüel & Kjær*, *HBK 2255*, *B&K 2245*, *Enviro Partner*, *Noise Partner*, and *Measurement Partner Suite* are registered trademarks of Hottinger Brüel & Kjær A/S. All other product names and trademarks remain the property of their respective owners.

---

### 5. Consultation with Hottinger Brüel & Kjær (HBK)
This application communicates with Brüel & Kjær (HBK) 2255 and 2245 Class-1 Sound Level Meters via their open Web-XI RESTful and WebSocket network interfaces. To ensure total measurement validity, compliance with local acoustic standards, and safe operational guidelines, operators are advised to contact Hottinger Brüel & Kjær (HBK) directly to obtain official documentation, recommendations, and guidance on instrument remote interfacing.

---

### 6. Metrological Precision & Acoustic Compliance Notice
- **Traceable Calibration**: When conducting official noise assessments (e.g. ISO 1996, BS 4142, ANSI S1.13, DIN 45645), operators must ensure that the physical sound level meter has valid traceable laboratory calibration certificates.
- **Field Calibration**: Operators must verify acoustic calibration with an approved Class-1 sound calibrator (IEC 60942) prior to and following every measurement session directly on the physical instrument.
- **Direct Hardware Weighting**: Per IEC 61672 and standard acoustic norms, frequency weightings (Z, C, A) and time weightings (F, S, I) displayed in HBKG are retrieved directly from the meter's active profile whenever available. Any derived weighting is clearly flagged on screen.

---

### 7. Built-In Safety Controls & First-Run Agreement Gate
To safeguard field instruments and data integrity:
- **Agreement Requirement**: First-time application launch requires explicit user review and agreement. If declined, the application operates in a restricted **Preview Mode Only** (displaying only live evaluation telemetry with remote control commands and keypad arming disabled).
- **Keyguard Interlocks**: Remote keypad actuation and critical actions are guarded against accidental taps.
- **Non-Destructive Operations**: Telemetry streaming and display mirrored frames use non-destructive read operations.
- **Rate-Limiting & Buffering**: Network requests and WebSocket subscriptions are bounded to prevent instrument resource exhaustion.

---

### 8. Limitation of Liability & Warranty Disclaimer
THIS SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS, CONTRIBUTORS, OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES, LOSS OF DATA, EQUIPMENT INTERRUPTIONS, ACCURACY DISCREPANCIES, OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF, OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

---

### 9. Experimental Features, Proprietary Container Export & Marker Notice (.enp, .bkc)
- **Active Development Status**: HBKG Sound Level Meter Studio is actively evolving. Several experimental features—including proprietary binary serialization, hardware attachment synchronization, and reverse-engineered Web-XI endpoints—are under continuous development. Some features may not work at all, may function partially, or may behave unexpectedly in certain environments.
- **Acoustic Markers & Project Containers**: Acoustic marker generation, `.enp` / `.np` project archive export, and Web-XI SLM hardware marker push are experimental reverse-engineered implementations. Due to undocumented Brüel & Kjær internal schemas, .NET serialization constraints, and proprietary XML schemas, generated project files (.enp) and pushed hardware markers may fail to open, trigger parsing exceptions, or fail to display marker streams in official Brüel & Kjær desktop applications (such as Enviro Noise Partner for Windows).
- **Authoritative Ingest**: For mission-critical noise audits, statutory assessments, and permanent legal compliance, operators must rely on standard open formats (IEEE CSV, Excel XLSX, SQLite database logs) or utilize official manufacturer applications (iOS / Android Enviro Noise Partner) for project creation and archiving.

---

### 10. Demo Audio Assets & Simulation Audio Routing Notice
- **Simulation and Non-Calibrated Output**: Audio playback and noise generation in Demo Studio are provided strictly for offline software evaluation, user interface testing, and acoustic algorithm demonstration.
- **Uncalibrated Speaker Levels**: Sound played through personal computer or mobile phone loudspeakers is uncalibrated and does not correspond to actual physical decibel sound pressure levels (SPL). Never use device speaker output as an acoustic calibration reference or reference tone for field instruments.
- **Asset Attribution**: Sample audio files distributed in the `audio/` directory are credited under open Creative Commons licenses (CC0 / CC-BY) from the Freesound.org community. See `audio/LICENSE.md` for full attribution and codec licensing details.
