# Binary Parsing, Media Pipelines & Storage Formats

## 1. Pure Dart BKC Container Parser (`.bkc` / `.total.bkc`)

Brüel & Kjær Type 2255 and Type 2245 sound level meters store official measurements in proprietary binary container files (`.bkc` and `.total.bkc`). HBKG Studio implements a **zero-dependency, pure Dart binary parser** that reads and extracts acoustic telemetry directly from raw byte buffers.

### Binary Container Layout

```
Offset 0x0000 ┌────────────────────────────────────────────────────────┐
              │ Magic Signature: 0x72E176FB (4 Bytes, Little-Endian)   │
Offset 0x0004 ├────────────────────────────────────────────────────────┤
              │ Container Version / Part Count Header                  │
              ├────────────────────────────────────────────────────────┤
              │ Part Directory Table                                   │
              │ • Part 1: XML Storage Metadata (Offset & Length)       │
              │ • Part 2: Binary Measurement Table (Offset & Length)   │
              ├────────────────────────────────────────────────────────┤
              │ Part 1: XML Metadata Stream (UTF-8 Encoded)            │
              │ • Project name, Instrument Serial, Transducer ID, GPS  │
              ├────────────────────────────────────────────────────────┤
              │ Part 2: Binary Table Stream                            │
              │ • Table Magic: 0x1A2B3C4D (4 Bytes)                    │
              │ • Column Definitions & Centibel Data Matrix            │
              └────────────────────────────────────────────────────────┘
```

### Parsing Pipeline Implementation

```dart
class BkcParser {
  static const int bkcMagic = 0x72E176FB;
  static const int tableMagic = 0x1A2B3C4D;

  static bool isBkcFile(Uint8List bytes) {
    if (bytes.length < 8) return false;
    final magic = ByteData.sublistView(bytes).getUint32(0, Endian.little);
    return magic == bkcMagic;
  }

  static SavedOctaveMeasurement parse(Uint8List bytes, {required String fileName}) {
    final reader = ByteData.sublistView(bytes);
    
    // 1. Validate Container Magic
    if (reader.getUint32(0, Endian.little) != bkcMagic) {
      throw FormatException('Invalid BKC container signature.');
    }

    // 2. Locate Part 1 (XML Metadata) & Part 2 (Binary Data)
    // Part offsets are decoded from the Part Directory header
    final (xmlOffset, xmlLen, tableOffset, tableLen) = _readPartDirectory(reader);
    
    // 3. Extract Metadata from Part 1
    final xmlBytes = bytes.sublist(xmlOffset, xmlOffset + xmlLen);
    final metadata = _parseStorageXml(utf8.decode(xmlBytes, allowMalformed: true));

    // 4. Decode Centibel Spectrum from Part 2 Table
    final spectrum = _parseCentibelsTable(bytes, tableOffset, tableLen);

    // 5. Synthesize Broadband Totals (LAeq, LCeq, LZeq)
    final laeq = OctaveAnalysisReportWidget.synthesizeLaeq(AcousticData.extendedFrequencies, spectrum);
    final lceq = OctaveAnalysisReportWidget.synthesizeLceq(AcousticData.extendedFrequencies, spectrum);
    final lzeq = OctaveAnalysisReportWidget.synthesizeLzeq(AcousticData.extendedFrequencies, spectrum);

    return SavedOctaveMeasurement(
      fileName: fileName,
      projectName: metadata.projectName,
      timestamp: metadata.timestamp,
      frequencies: AcousticData.extendedFrequencies,
      spectrumEq: spectrum,
      laeq: laeq,
      lceq: lceq,
      lzeq: lzeq,
    );
  }
}
```

---

## 2. Multi-Format Compliance Export Pipelines

HBKG Studio supports 5 standardized export formats:

### 1. PDF Compliance Certificate (`pdf` package)
- Formats an executive legal certificate matching official acoustic compliance bodies.
- Includes instrument serial, calibration date, transducer sensitivity, GPS coordinates, project metadata, and broadband acoustic metrics table.
- Generates high-density vector 1/3-octave bar charts directly in PDF vector canvas.

### 2. Excel Spreadsheet Workbook (`excel` package)
Creates a 3-tab XLSX workbook:
- **Sheet 1: `Summary`** — Test metadata, calibration info, overall $L_{\text{Aeq}}, L_{\text{Ceq}}, L_{\text{Zeq}}$, $L_{\text{Ceq}} - L_{\text{Aeq}}$, and $L_{\text{AIeq}} - L_{\text{AFeq}}$.
- **Sheet 2: `Time_History`** — 1-second interval rows: `Timestamp`, `Elapsed`, `LAF`, `LAS`, `LAeq`, `LCpeak`, `LZpeak`.
- **Sheet 3: `1_3_Octave_Spectrum`** — Full 36-band table with center frequencies as headers ($6.3\text{ Hz}$ to $20\text{ kHz}$) and decibel rows.

### 3. CSV Dataset
Comma-separated text table designed for instant import into MATLAB, Python Pandas, or R:
```csv
Timestamp,Elapsed_s,LAF_dB,LAS_dB,LAeq_dB,LCeq_dB,LZeq_dB,LCpeak_dB,LZpeak_dB,6.3Hz,8Hz,10Hz,...,20kHz
2026-09-22T00:28:46.000,1.0,48.2,47.9,49.04,54.12,56.30,68.4,71.2,32.1,34.5,...,22.4
```

### 4. JSON Acoustic Interchange Schema
```json
{
  "report_info": {
    "title": "Industrial Turbine Survey",
    "timestamp": "2026-09-22T00:28:46.000Z",
    "device": "HBK 2255",
    "serial": "100868",
    "noise_rating_nr": 42,
    "decisive_band": "1 kHz"
  },
  "broadband": {
    "LAeq": 49.04,
    "LCeq": 54.12,
    "LZeq": 56.30,
    "LCeq_minus_LAeq": 5.08,
    "LAIeq_minus_LAFeq": 1.20
  },
  "spectrum_plot": {
    "6.3": 32.1,
    "8": 34.5,
    "1k": 42.33,
    "20k": 22.4
  }
}
```

---

## 3. High-Quality Video Recording Engine (FFmpeg Pipeline)

To document acoustic surveys for legal evidence or training, HBKG Studio records the live SLM screen as a high-definition H.264 MP4 video.

```mermaid
flowchart LR
    SLM["Live SLM Display\n(/display/tmp/screenDump.png)"] --> Buffer["Frame Ingestion Queue\n(4 FPS Native)"]
    Buffer --> Disk["Sequential PNG Cache\n(frame_%05d.png)"]
    Disk --> FFmpeg["FFmpeg Transcoder\n(libx264, CRF 18, +faststart)"]
    FFmpeg --> MP4["Final Output Video\n(HBKG_Project_SLM_TIMESTAMP.mp4)"]
    MP4 --> Toast["5-Second Persistent Toast\n[Open Folder Action Button]"]
```

### Frame Capture Mechanism
1. **Physical Instrument Mode:** Fetches lossless frames directly from `http://<IP>/display/tmp/screenDump.png` at 4 Hz.
2. **Fallback / Demo Mode:** Rasterizes Flutter's `RenderRepaintBoundary` into uncompressed PNG bytes.

### FFmpeg Encoding Command Line
```powershell
ffmpeg.exe -y -framerate 4 -i "temp_dir\frame_%05d.png" -an `
  -c:v libx264 -pix_fmt yuv420p `
  -vf "pad=ceil(iw/2)*2:ceil(ih/2)*2" `
  -preset fast -tune stillimage -crf 18 `
  -movflags +faststart `
  "output_path.mp4"
```
- `-framerate 4`: Matches the physical SLM display refresh rate.
- `-c:v libx264`: Universal H.264 video codec.
- `-pix_fmt yuv420p`: Guarantees compatibility with QuickTime, Windows Media Player, and web browsers.
- `-vf pad=...`: Pads uneven frame dimensions to even numbers, preventing H.264 macroblock crashes.
- `-tune stillimage`: Optimizes compression for sharp text, UI menus, and graphical displays.
- `-movflags +faststart`: Moves the `moov` atom to the beginning of the file for instant web/network streaming.

### Zero-Prompt Direct Saving & Persistent Notification
- Captures save immediately into the default project directory without modal confirmation popups.
- On completion, a 5-second green banner appears with an interactive **"Open Folder"** action button that invokes `explorer.exe /select,<path>` on Windows.
