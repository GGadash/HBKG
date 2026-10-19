# Third-Party Notices & Open Source Attributions

HBKG Sound Level Meter Studio incorporates and interacts with the following open-source libraries, frameworks, codecs, and acoustic standards. We gratefully acknowledge the authors and open-source communities responsible for these works.

---

## 1. Flutter Framework & Dart SDK
- **Copyright**: Google LLC and Flutter Authors
- **License**: BSD 3-Clause License
- **URL**: https://flutter.dev / https://dart.dev

```text
Copyright 2014 The Flutter Authors. All rights reserved.

Redistribution and use in source and binary forms, with or without modification,
are permitted provided that the following conditions are met:
    * Redistributions of source code must retain the above copyright notice,
      this list of conditions and the following disclaimer.
    * Redistributions in binary form must reproduce the above copyright notice,
      this list of conditions and the following disclaimer in the documentation
      and/or other materials provided with the distribution.
    * Neither the name of Google Inc. nor the names of its contributors may be
      used to endorse or promote products derived from this software without
      specific prior written permission.
```

---

## 2. Core Flutter Packages & Dependencies

### `provider`
- **Copyright**: 2019 Remi Rousselet
- **License**: MIT License
- **URL**: https://pub.dev/packages/provider

### `http` & `web_socket_channel`
- **Copyright**: The Dart project authors
- **License**: BSD 3-Clause License
- **URL**: https://pub.dev/packages/http

### `intl` & `path` & `path_provider`
- **Copyright**: The Flutter / Dart Authors
- **License**: BSD 3-Clause License
- **URL**: https://pub.dev/packages/intl

### `shared_preferences` & `url_launcher`
- **Copyright**: The Flutter Authors
- **License**: BSD 3-Clause License
- **URL**: https://pub.dev/packages/shared_preferences

### `fl_chart`
- **Copyright**: 2019 Iman Khoshabi
- **License**: MIT License
- **URL**: https://pub.dev/packages/fl_chart

### `csv`
- **Copyright**: 2014 Daniel M.
- **License**: MIT License
- **URL**: https://pub.dev/packages/csv

### `excel`
- **Copyright**: 2020 Harsh Verma
- **License**: Apache License 2.0 / MIT
- **URL**: https://pub.dev/packages/excel

### `sqflite_common_ffi` & `sqlite3_flutter_libs`
- **Copyright**: 2019 Alexandre Roux / Simon Binder
- **License**: MIT License
- **URL**: https://pub.dev/packages/sqflite_common_ffi

---

## 3. External Media Pipeline: FFmpeg & Codecs

HBKG Studio interfaces with FFmpeg as an independent external process (`ffmpeg.exe`) to execute high-efficiency H.264 video encoding and audio multiplexing (AAC, Opus, FLAC).

- **FFmpeg**: Licensed under LGPL v2.1+ / GPL v2+ (https://ffmpeg.org).
- **x264 (libx264)**: H.264 / MPEG-4 AVC video encoder (GPL).
- **libopus**: IETF RFC 6716 / Xiph.Org Foundation (BSD License).
- **FLAC (libflac)**: Xiph.Org Foundation lossless audio format (BSD / GPL).

*Note: HBKG does not link statically or dynamically against proprietary binaries of FFmpeg; it issues command-line arguments to the system-installed or user-specified FFmpeg utility without modifying the underlying codecs.*

---

## 4. Acoustic Specifications & Standards

HBKG implements acoustic algorithms, filter center frequencies, and weighting curves in compliance with international metrology standards:
- **IEC 61672-1:2013**: *Electroacoustics - Sound level meters - Part 1: Specifications* (Frequency weightings A, C, Z; Time weightings F, S, I).
- **IEC 61260-1:2014**: *Electroacoustics - Octave-band and fractional-octave-band filters - Part 1: Specifications* (1/1-octave and 1/3-octave nominal center frequencies from 1 Hz to 20 kHz).
- **ISO 1996-1:2016 / ISO 1996-2:2017**: *Acoustics - Description, measurement and assessment of environmental noise* (Percentile statistical noise levels $L_{10}$, $L_{50}$, $L_{90}$; acoustic event marker categorization and ISO color palettes).

---

## 5. Trademark & Proprietary Interface Notice

- **Hottinger Brüel & Kjær (HBK)**, **Brüel & Kjær**, **HBK 2255**, **B&K 2245**, **Enviro Partner**, **Noise Partner**, and **Work Partner** are trademarks or registered trademarks of Hottinger Brüel & Kjær A/S.
- **HBKG** is an independent third-party client developed by Gadash (Akila DJ) utilizing the open, public Web-XI RESTful and WebSocket API exposed by the instruments.
- This software is not manufactured, distributed, sponsored, or certified by Hottinger Brüel & Kjær A/S.
