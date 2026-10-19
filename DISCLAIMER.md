# HBKG Sound Level Meter Studio - Legal, Safety & Metrological Disclaimer

**USE CAREFULLY, CAUTIOUSLY, AND STRICTLY AT YOUR OWN RISK.**

---

### 1. Developer Liability & Data Safety
**USE CAREFULLY AND AT YOUR OWN RISK.**
The developer and contributors assume no liability and cannot be held responsible for any loss of acoustic data, measurement corruption, instrument firmware/setting alterations, project disruption, or statutory non-compliance resulting from the use of this software.

### 2. Independent Positioning & Trademark Acknowledgment
- **HBKG** is an independent third-party client workstation developed by Gadash (Akila DJ).
- **Not Affiliated**: This software is not affiliated with, sponsored by, or endorsed by Hottinger Brüel & Kjær A/S (HBK).
- **Trademarks**: *HBK*, *Brüel & Kjær*, *HBK 2255*, *B&K 2245*, *Enviro Partner*, and *Noise Partner* are registered trademarks of Hottinger Brüel & Kjær A/S. All other product names and trademarks remain the property of their respective owners.

### 3. Consultation with Hottinger Brüel & Kjær (HBK)
This application communicates with Brüel & Kjær (HBK) 2255 and 2245 Class-1 Sound Level Meters via their open Web-XI RESTful and WebSocket network interfaces. To ensure total measurement validity, compliance with local acoustic standards, and safe operational guidelines, operators are advised to contact Hottinger Brüel & Kjær (HBK) directly to obtain their official documentation, recommendations, and guidance on instrument remote interfacing.

### 4. Metrological Precision & Acoustic Compliance Notice
- **Statutory Noise Surveys**: When conducting legal, environmental, or statutory noise assessments (e.g. ISO 1996, BS 4142, ANSI S1.13, DIN 45645), operators must ensure that the physical sound level meter has valid traceable laboratory calibration certificates.
- **Acoustic Field Calibration**: Operators must verify acoustic calibration with an approved Class-1 sound calibrator (IEC 60942) prior to and following every measurement session directly on the physical instrument.
- **Derived / Calculated Values**: Per IEC 61672 and standard acoustic norms, frequency weightings (Z, C, A) and time weightings (F, S, I) displayed in HBKG are retrieved directly from the meter's active profile whenever available. Any derived weighting is clearly flagged on screen.

### 5. Built-In Safety Controls & Open Verification
To safeguard field instruments and data integrity:
- **Keyguard Interlocks**: Remote keypad actuation and critical actions are guarded against accidental clicks.
- **Non-Destructive Operations**: Telemetry streaming and display mirrored frames use non-destructive read operations.
- **Rate-Limiting & Buffering**: Network requests and WebSocket subscriptions are bounded to prevent instrument resource exhaustion.
- **Verification**: Core protocol logic is verified across automated test suites and open inspection on GitHub.

### 6. Limitation of Liability & Warranty Disclaimer
THIS SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS, CONTRIBUTORS, OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES, LOSS OF DATA, EQUIPMENT INTERRUPTIONS, OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF, OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
