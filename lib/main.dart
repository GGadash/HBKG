import 'package:device_preview/device_preview.dart';
import 'package:device_preview/presets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Edge-to-edge transparent system bars for Android & modern mobile platforms
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  const enablePreview = bool.fromEnvironment('DEVICE_PREVIEW', defaultValue: false);
  if (enablePreview) {
    DevicePreview.enable(enabled: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DevicePreview.maybeController?.applyPreset(DevicePresets.galaxyS24);
    });
  }
  runApp(const HbkgApp());
}
