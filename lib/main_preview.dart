import 'package:device_preview/device_preview.dart';
import 'package:device_preview/presets.dart';
import 'package:flutter/material.dart';
import 'app.dart';

/// Dedicated entrypoint for mobile device simulation & UI testing.
/// Run with:
///   flutter run -d windows -t lib/main_preview.dart
void main() {
  DevicePreview.enable(
    enabled: true,
  );
  runApp(const HbkgApp());

  // Apply default Android flagship phone preset
  WidgetsBinding.instance.addPostFrameCallback((_) {
    DevicePreview.maybeController?.applyPreset(DevicePresets.galaxyS24);
  });
}
