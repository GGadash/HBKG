# Security Policy & Operational Safety Model

HBKG Sound Level Meter Studio is designed for professional acoustic engineering, environmental noise monitoring, and laboratory telemetry. Because the application communicates with precision Class-1 measurement hardware over local networks, security, data integrity, and physical instrument safety are core architecture tenets.

---

## 1. Threat Model & Security Posture

### A. Local Network & Web-XI Communication
- **Isolated Telemetry Channel**: Communication with HBK 2255 and B&K 2245 instruments occurs over standard TCP/IP (HTTP REST and WebSocket) on user-specified local subnets (e.g., direct ethernet `192.168.x.x` or private Wi-Fi).
- **Strict Endpoint Scoping**: All network queries strictly target authenticated/open Web-XI endpoints defined in instrument specifications. No arbitrary network traffic is generated.
- **Resilient Timeouts**: All HTTP requests enforce deterministic connection and response timeouts (5 to 10 seconds), preventing thread locking or resource starvation in unstable RF environments.

### B. Command Execution & Process Isolation (FFmpeg)
- **Tokenized Parameter Passing**: Video encoding and audio multiplexing utilize external FFmpeg binaries. All arguments are passed as discrete tokens (`List<String>`) directly to operating system process APIs (`Process.run` / `Process.start`).
- **No Shell Interpolation**: Commands are never executed through shell interpreters (`cmd.exe /c`, `powershell.exe -Command`, or `/bin/sh -c`), completely preventing command injection and shell escape attacks.
- **Path Verification**: FFmpeg binaries are verified for existence and execute permissions prior to dispatch.

### C. File System Integrity & Path Traversal Prevention
- **Filename Sanitization**: Output filenames generated for screenshots, videos, CSV, JSON, and XLSX reports pass through `FileNamingService.sanitizeFileNameToken()`. Characters such as `..`, `/`, `\`, `:`, `*`, `?`, `"`, `<`, `>`, and `|` are systematically stripped or replaced.
- **Confined Working Directories**: Saves occur exclusively within user-configured working folders or platform-standard document paths (`path_provider`).

### D. Zero Telemetry & Air-Gapped Operation
- **No Cloud Exfiltration**: HBKG contains zero analytics SDKs, tracking beacons, advertising identifiers, or cloud synchronizers.
- **Air-Gapped Friendly**: The application operates with 100% functionality on fully air-gapped, isolated networks without requiring Internet access.

### E. Physical Hardware Safety Interlocks
- **Keyguard Protection**: Remote key actions and measurement start/pause/stop commands feature protective confirmation gates to prevent accidental triggering during active compliance logging.
- **Non-Destructive Reads**: All real-time telemetry streaming uses non-destructive polling and WebSocket subscriptions, preventing accidental alteration of the instrument's internal state.

---

## 2. Reporting a Vulnerability

If you discover a security vulnerability or safety-critical bug in HBKG Studio:
1. **Private Reporting**: Open a confidential security advisory or contact the developer directly via GitHub at [github.com/GGadash](https://github.com/GGadash/).
2. **Details to Include**:
   - Description of the issue and affected versions.
   - Operating system and hardware platform (Windows / Android).
   - Step-by-step reproduction instructions or proof-of-concept.
3. **Response Timeline**:
   - Initial acknowledgement within 48 hours.
   - Remediation and patch release dispatched promptly following verification.
