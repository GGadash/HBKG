import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

void main() {
  final logoFile = File('misc/HBKG.png');
  if (!logoFile.existsSync()) {
    print('Error: misc/HBKG.png does not exist.');
    return;
  }

  final rawBytes = logoFile.readAsBytesSync();
  final original = img.decodeImage(rawBytes);
  if (original == null) {
    print('Error: Failed to decode misc/HBKG.png.');
    return;
  }

  print('Original image: ${original.width}x${original.height}');

  // 1. Ensure directories exist
  final dirs = [
    'assets/images',
    'assets/icons',
    'windows/runner/resources',
    'android/app/src/main/res/mipmap-mdpi',
    'android/app/src/main/res/mipmap-hdpi',
    'android/app/src/main/res/mipmap-xhdpi',
    'android/app/src/main/res/mipmap-xxhdpi',
    'android/app/src/main/res/mipmap-xxxhdpi',
    'web',
    'web/icons',
  ];
  for (final dir in dirs) {
    Directory(dir).createSync(recursive: true);
  }

  // 2. Save raw high-res logo in assets/images and assets/icons
  File('assets/images/hbkg_logo.png').writeAsBytesSync(rawBytes);
  File('assets/icons/hbkg_logo.png').writeAsBytesSync(rawBytes);
  print('Saved assets/images/hbkg_logo.png and assets/icons/hbkg_logo.png');

  // Background color from top-left pixel
  final cornerPixel = original.getPixel(0, 0);
  final bgColor = img.ColorRgba8(cornerPixel.r.toInt(), cornerPixel.g.toInt(), cornerPixel.b.toInt(), 255);

  // Helper to create a centered square image
  img.Image makeSquareIcon(int size, {double logoScale = 0.88, bool rounded = false}) {
    final canvas = img.Image(width: size, height: size);
    img.fill(canvas, color: bgColor);

    final targetW = (size * logoScale).round();
    final targetH = (targetW * (original.height / original.width)).round();

    final resizedLogo = img.copyResize(original, width: targetW, height: targetH, interpolation: img.Interpolation.linear);
    final x = (size - targetW) ~/ 2;
    final y = (size - targetH) ~/ 2;

    img.compositeImage(canvas, resizedLogo, dstX: x, dstY: y);

    if (rounded) {
      // Create rounded circular mask
      final radius = size / 2.0;
      for (int py = 0; py < size; py++) {
        for (int px = 0; px < size; px++) {
          final dx = px - radius + 0.5;
          final dy = py - radius + 0.5;
          if (dx * dx + dy * dy > radius * radius) {
            canvas.setPixel(px, py, img.ColorRgba8(0, 0, 0, 0));
          }
        }
      }
    }

    return canvas;
  }

  // 3. Save standard asset icons
  final icon512 = makeSquareIcon(512);
  final icon512Round = makeSquareIcon(512, rounded: true);
  File('assets/icons/app_icon.png').writeAsBytesSync(img.encodePng(icon512));
  File('assets/icons/app_icon_512.png').writeAsBytesSync(img.encodePng(icon512));
  File('assets/icons/splash_logo.png').writeAsBytesSync(img.encodePng(icon512));
  File('assets/icons/app_icon_round.png').writeAsBytesSync(img.encodePng(icon512Round));
  File('assets/icons/app_icon_foreground.png').writeAsBytesSync(img.encodePng(makeSquareIcon(432, logoScale: 0.70)));
  print('Saved assets/icons/* (512x512 square and round)');

  // 4. Generate Windows multi-resolution .ico (16, 32, 48, 64, 128, 256)
  final primaryIco = makeSquareIcon(256);
  for (final s in [128, 64, 48, 32, 16]) {
    primaryIco.addFrame(makeSquareIcon(s));
  }
  final icoBytes = Uint8List.fromList(img.encodeIco(primaryIco, singleFrame: false));
  final icoData = ByteData.sublistView(icoBytes);
  final count = icoData.getUint16(4, Endian.little);
  for (int i = 0; i < count; i++) {
    icoData.setUint16(6 + i * 16 + 4, 1, Endian.little); // planes = 1 for Win32 RC compiler
  }
  File('windows/runner/resources/app_icon.ico').writeAsBytesSync(icoBytes);
  print('Generated windows/runner/resources/app_icon.ico with 6 multi-resolutions');

  // 5. Generate Android mipmap icons
  final androidMipmaps = {
    'mipmap-mdpi': (48, 108),
    'mipmap-hdpi': (72, 162),
    'mipmap-xhdpi': (96, 216),
    'mipmap-xxhdpi': (144, 324),
    'mipmap-xxxhdpi': (192, 432),
  };

  for (final entry in androidMipmaps.entries) {
    final folder = 'android/app/src/main/res/${entry.key}';
    final standardSize = entry.value.$1;
    final fgSize = entry.value.$2;

    final stdIcon = makeSquareIcon(standardSize);
    final roundIcon = makeSquareIcon(standardSize, rounded: true);
    final fgIcon = makeSquareIcon(fgSize, logoScale: 0.70);

    File('$folder/ic_launcher.png').writeAsBytesSync(img.encodePng(stdIcon));
    File('$folder/ic_launcher_round.png').writeAsBytesSync(img.encodePng(roundIcon));
    File('$folder/ic_launcher_foreground.png').writeAsBytesSync(img.encodePng(fgIcon));
    print('Generated $folder (std: ${standardSize}x${standardSize}, fg: ${fgSize}x${fgSize})');
  }

  // 6. Web icons
  File('web/favicon.png').writeAsBytesSync(img.encodePng(makeSquareIcon(32)));
  File('web/icons/Icon-192.png').writeAsBytesSync(img.encodePng(makeSquareIcon(192)));
  File('web/icons/Icon-512.png').writeAsBytesSync(img.encodePng(makeSquareIcon(512)));
  File('web/icons/Icon-maskable-192.png').writeAsBytesSync(img.encodePng(makeSquareIcon(192)));
  File('web/icons/Icon-maskable-512.png').writeAsBytesSync(img.encodePng(makeSquareIcon(512)));
  print('Generated web/favicon.png and web/icons/*');

  print('Branding assets generated successfully!');
}
