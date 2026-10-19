# Brüel & Kjær Web-XI Protocol & OpenAPI Specification

## 1. Web-XI Protocol Fundamentals

Brüel & Kjær Type 2255 and Type 2245 sound level meters run an embedded web server on port **80** (HTTP) implementing **Web-XI (Web eXchange Interface)**. 

Web-XI provides complete remote control, telemetry streaming, configuration management, and file system operations via RESTful JSON endpoints and raw binary/image streams.

### Hardware Addressing & Network Interfaces
- **USB-C Direct Cable:** The instrument acts as a USB RNDIS / CDC-NCM Ethernet gadget, typically assigning itself an address on the Windows host subnet: `192.168.137.x` (e.g. `192.168.137.214` or `192.168.137.178`).
- **Wi-Fi / Ethernet:** When connected to a local access point, the device acquires an IP via DHCP (e.g. `192.168.1.x`).
- **Wi-Fi Hotspot Mode:** The instrument broadcasts its own SSID: `BK2255-<SerialNumber>` with default IP `192.168.0.1`.

> [!IMPORTANT]
> Never hardcode the instrument IP. Use the multi-interface ARP scanner detailed in Section 5 to discover active Web-XI devices automatically.

---

## 2. Comprehensive Endpoint Catalog

| HTTP Method | URL Path | Function / Purpose | Payload / Response |
| :--- | :--- | :--- | :--- |
| `GET` | `/WebXi/Applications/SLM/State` | Returns current measurement state | JSON string: `"Activated"`, `"Running"`, `"Paused"`, `"ResultMeasured"` |
| `GET` | `/WebXi/Applications/SLM/Setup` | Fetches complete hardware configuration dictionary | JSON Object: 100+ keys (Transducer sensitivity, Serial, Network, Metadata 1–9) |
| `PUT` | `/WebXi/Applications/SLM/Setup` | Updates hardware parameters / metadata slots | JSON Object with targeted keys to mutate |
| `POST` | `/WebXi/Applications/SLM/Actions` | Controls measurement state machine | JSON string: `"Start"`, `"Pause"`, `"Continue"`, `"Stop"`, `"Reset"` |
| `POST` | `/WebXi/Applications/SLM/Key` | Emulates physical hardware keypad press | JSON string: `"Up"`, `"Down"`, `"Left"`, `"Right"`, `"Menu"`, `"Back"`, `"Power"` |
| `GET` | `/display/tmp/screenDump.png` | Live lossless snapshot of the physical 240x320 LCD | Binary image: `image/png` (lossless 240x320 px) |
| `GET` | `/WebXi/FileSystem/Internal Storage` | Lists directories and storage partitions | JSON array of file/folder descriptors |
| `GET` | `/WebXi/FileSystem/Internal Storage/BKC` | Lists measurement files (`.bkc`, `.total.bkc`) | JSON array: `[{ "name": "...", "size": 1234, "modified": "..." }]` |
| `GET` | `/WebXi/FileSystem/Internal Storage/.../<file>` | Downloads a raw binary measurement file | Binary file stream (`application/octet-stream`) |
| `DELETE` | `/WebXi/FileSystem/Internal Storage/.../<file>` | Deletes a measurement file permanently | HTTP 200 OK on success (Gated by Safety Level 3) |

---

## 3. Real-Time Telemetry & Scaling Rules

### Measurement State Machine Transitions

```mermaid
stateDiagram-v2
    [*] --> Activated: Instrument Boots
    Activated --> Running: Action = "Start"
    Running --> Paused: Action = "Pause"
    Paused --> Running: Action = "Continue"
    Running --> ResultMeasured: Action = "Stop"
    Paused --> ResultMeasured: Action = "Stop"
    ResultMeasured --> Activated: Action = "Reset"
```

- **`Activated`:** Instrument is idle and ready. UI shows `IDLE / NOT MEASURING`. Cumulative integrating levels ($L_{\text{Aeq}}, L_{\text{Ceq}}, L_{\text{Zeq}}$) are not active.
- **`Running`:** Active integration. Real-time sound pressure levels and cumulative metrics update dynamically. UI shows `MEASURING / RUNNING`.
- **`Paused`:** Measurement paused. Values remain frozen at their last integrated level. UI shows `MEASUREMENT PAUSED`.
- **`ResultMeasured`:** Measurement completed. Integrated values remain permanently frozen for reporting. UI shows `RESULTS MEASURED`.

### The Centibels Quirk ($cB / 100$)
Brüel & Kjær instruments optimize bandwidth by transmitting spectral decibel levels as **16-bit signed integers in centibels**:
```dart
// CRITICAL: Always convert centibels to decibels
double parseCentibels(int rawCentibels) {
  return rawCentibels / 100.0;
}
```

### Missing Metric Synthesis
When physical SLM firmware transmits a packet without explicit $L_{\text{Ceq}}$ or differential channels, HBKG Studio dynamically synthesizes them from the 36-band 1/3-octave spectrum using IEC 61672 standard weighting curves:
```dart
// Synthesizes LCeq from 36-band 1/3-octave spectrum
double synthesizeLceq(List<String> freqs, List<double> spectrumLz) {
  double linearSum = 0.0;
  for (int i = 0; i < min(freqs.length, spectrumLz.length); i++) {
    final lz = spectrumLz[i];
    if (lz > 0) {
      final cOffset = iecCWeighting[freqs[i]] ?? 0.0;
      linearSum += pow(10.0, (lz + cOffset) / 10.0);
    }
  }
  return linearSum > 0 ? 10.0 * (log(linearSum) / ln10) : 0.0;
}
```

---

## 4. Hardware Keypad Remote & Screen Streaming

### Key Injection Mapping
Physical button presses are mirrored over HTTP via `POST /WebXi/Applications/SLM/Key`:
```json
// Example: Press the Up Arrow
"Up"
```
Available Key Identifiers:
- Navigation: `"Up"`, `"Down"`, `"Left"`, `"Right"`
- Confirmation / Back: `"Menu"`, `"Back"`
- Power / Backlight: `"Power"`

### Sub-100ms Display Streaming
The SLM's physical display updates its framebuffer at `/display/tmp/screenDump.png`.
HBKG Studio achieves smooth 4 Hz live screen streaming using a recurring HTTP GET pipeline with an explicit `Cache-Control: no-cache` header:
```dart
Future<Uint8List?> fetchDisplayFrame(String host) async {
  final url = Uri.parse('http://$host/display/tmp/screenDump.png');
  final response = await httpClient.get(url, headers: {'Cache-Control': 'no-cache'});
  if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
    return response.bodyBytes;
  }
  return null;
}
```

---

## 5. Multi-Interface Subnet Discovery Algorithm

General-purpose port scanning triggers enterprise network alarms and can crash embedded network stacks. HBKG Studio uses an intelligent, non-invasive discovery engine:

```mermaid
flowchart TD
    Start["Initiate Scan"] --> IfList["NetworkInterface.list() (IPv4 Only)"]
    IfList --> Subnets["Identify Active Subnets\n(e.g. 192.168.137.x USB-C, 192.168.1.x Wi-Fi)"]
    Subnets --> ARP["Read Windows ARP Table ('arp -a')"]
    ARP --> Gateways{"Is IP a Default Gateway?\n(e.g. x.x.x.1)"}
    Gateways -- Yes --> Skip["Reject / Skip Gateway"]
    Gateways -- No --> ProbePort["Socket.connect(ip, 80, timeout: 300ms)"]
    ProbePort -- Open --> Handshake["GET /WebXi/Applications/SLM/State"]
    Handshake -- Returns 200 --> Verified["SLM Verified! Add to Discovered Devices"]
```

1. **Local IPv4 Interfaces:** Enumerates active adapters (`NetworkInterface.list()`).
2. **ARP Extraction:** Queries active neighbor MAC addresses (`arp -a`) rather than blasting 254 ICMP pings.
3. **Gateway Rejection:** Explicitly filters out `x.x.x.1` to prevent misidentifying routers as sound level meters.
4. **Port 80 Probe & Web-XI Handshake:** Verifies port 80 is listening and confirms `GET /WebXi/Applications/SLM/State` returns a valid state token.
