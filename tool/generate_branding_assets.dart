// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:math';
import 'package:image/image.dart' as img;

void main() {
  print('Generating HBKG Brand Assets...');

  // Create target directories
  final resDir = Directory('android/app/src/main/res');
  final assetsIconsDir = Directory('assets/icons');
  if (!assetsIconsDir.existsSync()) assetsIconsDir.createSync(recursive: true);

  // 1. Generate Master App Icon (512x512)
  final masterIcon = renderHbkgIcon(512, isAdaptiveForeground: false, isRound: false);
  File('assets/icons/app_icon.png').writeAsBytesSync(img.encodePng(masterIcon));
  File('assets/icons/app_icon_512.png').writeAsBytesSync(img.encodePng(masterIcon));
  File('android/app/src/main/ic_launcher-web.png').writeAsBytesSync(img.encodePng(masterIcon));
  print('Generated Master 512x512 App Icon');

  // 2. Generate Master Round Icon (512x512)
  final roundIcon = renderHbkgIcon(512, isAdaptiveForeground: false, isRound: true);
  File('assets/icons/app_icon_round.png').writeAsBytesSync(img.encodePng(roundIcon));
  print('Generated Round App Icon');

  // 3. Generate Adaptive Foreground Master (512x512)
  final fgIcon = renderHbkgIcon(512, isAdaptiveForeground: true, isRound: false);
  File('assets/icons/app_icon_foreground.png').writeAsBytesSync(img.encodePng(fgIcon));
  print('Generated Adaptive Foreground Icon');

  // 4. Generate Splash Logo (512x512)
  final splashLogo = renderSplashLogo(512);
  File('assets/icons/splash_logo.png').writeAsBytesSync(img.encodePng(splashLogo));
  print('Generated Splash Logo');

  // 5. Generate Android Mipmaps
  // Standard Legacy Icons: mdpi (48), hdpi (72), xhdpi (96), xxhdpi (144), xxxhdpi (192)
  final mipmapSizes = {
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
  };

  for (final entry in mipmapSizes.entries) {
    final dir = Directory('${resDir.path}/${entry.key}');
    if (!dir.existsSync()) dir.createSync(recursive: true);

    final scaledSquare = img.copyResize(masterIcon, width: entry.value, height: entry.value, interpolation: img.Interpolation.linear);
    File('${dir.path}/ic_launcher.png').writeAsBytesSync(img.encodePng(scaledSquare));

    final scaledRound = img.copyResize(roundIcon, width: entry.value, height: entry.value, interpolation: img.Interpolation.linear);
    File('${dir.path}/ic_launcher_round.png').writeAsBytesSync(img.encodePng(scaledRound));
  }
  print('Generated Android Standard & Round Mipmaps');

  // 6. Generate Android Adaptive Foreground Mipmaps:
  // Foreground sizes: mdpi (108), hdpi (162), xhdpi (216), xxhdpi (324), xxxhdpi (432)
  final fgSizes = {
    'mipmap-mdpi': 108,
    'mipmap-hdpi': 162,
    'mipmap-xhdpi': 216,
    'mipmap-xxhdpi': 324,
    'mipmap-xxxhdpi': 432,
  };

  for (final entry in fgSizes.entries) {
    final dir = Directory('${resDir.path}/${entry.key}');
    final scaledFg = img.copyResize(fgIcon, width: entry.value, height: entry.value, interpolation: img.Interpolation.linear);
    File('${dir.path}/ic_launcher_foreground.png').writeAsBytesSync(img.encodePng(scaledFg));
  }
  print('Generated Android Adaptive Foreground Mipmaps');

  // 7. Generate Notification Small Icons:
  // Status bar drawables: mdpi (24), hdpi (36), xhdpi (48), xxhdpi (72), xxxhdpi (96)
  final notifSizes = {
    'drawable-mdpi': 24,
    'drawable-hdpi': 36,
    'drawable-xhdpi': 48,
    'drawable-xxhdpi': 72,
    'drawable-xxxhdpi': 96,
  };

  final notifMaster = renderNotificationIcon(256);
  for (final entry in notifSizes.entries) {
    final dir = Directory('${resDir.path}/${entry.key}');
    if (!dir.existsSync()) dir.createSync(recursive: true);

    final scaledNotif = img.copyResize(notifMaster, width: entry.value, height: entry.value, interpolation: img.Interpolation.linear);
    File('${dir.path}/ic_stat_hbkg.png').writeAsBytesSync(img.encodePng(scaledNotif));
    File('${dir.path}/ic_notification.png').writeAsBytesSync(img.encodePng(scaledNotif));
  }
  print('Generated Android Notification Small Icons');

  print('All branding assets generated successfully!');
}

/// Renders the HBKG Sound Level Meter icon
img.Image renderHbkgIcon(int size, {required bool isAdaptiveForeground, required bool isRound}) {
  final image = img.Image(width: size, height: size, numChannels: 4);
  image.clear(img.ColorRgba8(0, 0, 0, 0));

  final cx = size / 2.0;
  final cy = size / 2.0;

  // Background (if not adaptive foreground)
  if (!isAdaptiveForeground) {
    final bgRadius = isRound ? size * 0.47 : size * 0.45;
    final cornerRadius = isRound ? bgRadius : size * 0.22;

    for (int y = 0; y < size; y++) {
      for (int x = 0; x < size; x++) {
        final dx = x - cx;
        final dy = y - cy;

        bool inside = false;
        double edgeDist = 0.0;

        if (isRound) {
          final dist = sqrt(dx * dx + dy * dy);
          if (dist <= bgRadius) {
            inside = true;
            edgeDist = bgRadius - dist;
          }
        } else {
          // Squircle / Rounded Rectangle
          final qx = (dx.abs() - (cx - cornerRadius)).clamp(0.0, cornerRadius);
          final qy = (dy.abs() - (cy - cornerRadius)).clamp(0.0, cornerRadius);
          final dist = sqrt(qx * qx + qy * qy);
          if (dist <= cornerRadius) {
            inside = true;
            edgeDist = cornerRadius - dist;
          }
        }

        if (inside) {
          // Radial gradient from #1E293B (center) to #0A0F1D (edges)
          final normDist = (sqrt(dx * dx + dy * dy) / (size * 0.5)).clamp(0.0, 1.0);
          final r = (30 * (1 - normDist) + 10 * normDist).round();
          final g = (41 * (1 - normDist) + 15 * normDist).round();
          final b = (59 * (1 - normDist) + 29 * normDist).round();

          // Smooth antialiasing on edges
          final alpha = (edgeDist.clamp(0.0, 1.5) / 1.5 * 255).round();
          image.setPixel(x, y, img.ColorRgba8(r, g, b, alpha));
        }
      }
    }
  }

  // Draw Foreground Acoustic Visuals
  // Scale factor: on adaptive foreground, safe zone is inner 66% circle.
  final scale = isAdaptiveForeground ? 0.72 : 1.0;
  final effectiveCenterY = cy - (isAdaptiveForeground ? 0 : size * 0.02);

  // 1. Stylized Sound Level Meter Preamp & Microphone Grid
  final micWidth = size * 0.22 * scale;
  final micHeight = size * 0.28 * scale;
  final micTop = effectiveCenterY - size * 0.38 * scale;
  final micBottom = micTop + micHeight;

  // Outer Microphone capsule with rounded dome
  for (int y = micTop.round(); y <= micBottom.round(); y++) {
    for (int x = (cx - micWidth / 2).round(); x <= (cx + micWidth / 2).round(); x++) {
      final dx = (x - cx) / (micWidth / 2);
      final dy = (y - micTop) / (micWidth / 2);

      // Dome cap on top
      bool inside = false;
      if (y < micTop + micWidth / 2) {
        if (dx * dx + (dy - 1) * (dy - 1) <= 1.0) inside = true;
      } else {
        if (dx.abs() <= 1.0) inside = true;
      }

      if (inside) {
        // Metallic gradient
        final light = (0.5 + 0.5 * cos(dx * 1.5)).clamp(0.0, 1.0);
        final r = (50 + 80 * light).round();
        final g = (60 + 90 * light).round();
        final b = (80 + 110 * light).round();

        // Mesh grid pattern
        final isMesh = (x % (size > 150 ? 6 : 3) == 0) || (y % (size > 150 ? 6 : 3) == 0);
        final meshFactor = isMesh ? 0.8 : 1.0;

        blendPixel(image, x, y, (r * meshFactor).round(), (g * meshFactor).round(), (b * meshFactor).round(), 255);
      }
    }
  }

  // 2. Glowing HBK Status Light Ring (Iconic Sound Level Meter Feature)
  final ringY = micBottom + size * 0.015 * scale;
  final ringOuterR = size * 0.14 * scale;
  final ringInnerR = size * 0.08 * scale;

  for (int y = (ringY - ringOuterR * 1.5).round(); y <= (ringY + ringOuterR * 1.5).round(); y++) {
    for (int x = (cx - ringOuterR * 1.5).round(); x <= (cx + ringOuterR * 1.5).round(); x++) {
      if (x < 0 || x >= size || y < 0 || y >= size) continue;
      final dist = sqrt((x - cx) * (x - cx) + (y - ringY) * (y - ringY));

      // Glow halo
      if (dist >= ringInnerR * 0.7 && dist <= ringOuterR * 1.4) {
        final halo = 1.0 - (dist - (ringInnerR + ringOuterR) / 2).abs() / (ringOuterR * 0.5);
        if (halo > 0) {
          final alpha = (halo.clamp(0.0, 1.0) * 160).round();
          blendPixel(image, x, y, 34, 197, 94, alpha);
        }
      }

      // Core bright LED ring
      if (dist >= ringInnerR && dist <= ringOuterR) {
        blendPixel(image, x, y, 74, 222, 128, 255);
      }
    }
  }

  // 3. 1/3-Octave Equalizer / Spectrum Bars with Peak Caps
  // 5 standard octave bars: Blue (A), Cyan, Vivid Green (Peak), Amber, Red (Z)
  final barColors = [
    [37, 99, 235],   // Blue (A-weighting)
    [6, 182, 212],   // Cyan
    [34, 197, 94],   // Vivid Green (Peak Leq)
    [245, 158, 11],  // Amber
    [239, 68, 68],   // Red (Z-weighting)
  ];

  final barHeights = [0.18, 0.27, 0.36, 0.24, 0.15];
  final barWidth = size * 0.075 * scale;
  final barGap = size * 0.025 * scale;
  final totalBarsWidth = 5 * barWidth + 4 * barGap;
  final startX = cx - totalBarsWidth / 2.0;
  final baselineY = effectiveCenterY + size * 0.38 * scale;

  for (int i = 0; i < 5; i++) {
    final bx = startX + i * (barWidth + barGap);
    final bHeight = size * barHeights[i] * scale;
    final bTop = baselineY - bHeight;
    final col = barColors[i];

    // Bar body with rounded top
    for (int y = bTop.round(); y <= baselineY.round(); y++) {
      for (int x = bx.round(); x <= (bx + barWidth).round(); x++) {
        if (x < 0 || x >= size || y < 0 || y >= size) continue;
        // Gradient shading
        final normY = (y - bTop) / bHeight;
        final shade = (0.7 + 0.3 * normY).clamp(0.0, 1.0);
        blendPixel(image, x, y, (col[0] * shade).round(), (col[1] * shade).round(), (col[2] * shade).round(), 245);
      }
    }

    // Horizontal Cap Marker (Peak L floating cap)
    final capY = bTop - size * 0.035 * scale;
    final capHeight = (size * 0.015 * scale).clamp(2.0, 6.0);
    for (int y = capY.round(); y <= (capY + capHeight).round(); y++) {
      for (int x = (bx - size * 0.005).round(); x <= (bx + barWidth + size * 0.005).round(); x++) {
        if (x < 0 || x >= size || y < 0 || y >= size) continue;
        blendPixel(image, x, y, 248, 250, 252, 255); // Crisp White/Silver Cap
      }
    }
  }

  // 4. Sleek Sound Waves emitting from the microphone (Acoustic Pressure Waves)
  final waveColor = [56, 189, 248]; // Sky blue
  for (int w = 1; w <= 2; w++) {
    final waveR = micWidth * (1.2 + w * 0.55);
    final waveThickness = (size * 0.018 * scale).clamp(2.0, 5.0);

    for (double angle = -pi * 0.75; angle <= -pi * 0.25; angle += 0.02) {
      final wx = cx + waveR * cos(angle);
      final wy = micTop + micWidth * 0.4 + waveR * sin(angle);

      for (int t = -(waveThickness / 2).round(); t <= (waveThickness / 2).round(); t++) {
        final px = (wx + t * cos(angle)).round();
        final py = (wy + t * sin(angle)).round();
        if (px >= 0 && px < size && py >= 0 && py < size) {
          final alpha = ((1.0 - w * 0.3) * 220).round();
          blendPixel(image, px, py, waveColor[0], waveColor[1], waveColor[2], alpha);
        }
      }
    }
  }

  return image;
}

/// Renders a centered high-contrast splash logo
img.Image renderSplashLogo(int size) {
  return renderHbkgIcon(size, isAdaptiveForeground: true, isRound: false);
}

/// Renders a pure monochrome white notification icon
img.Image renderNotificationIcon(int size) {
  final image = img.Image(width: size, height: size, numChannels: 4);
  image.clear(img.ColorRgba8(0, 0, 0, 0));

  final cx = size / 2.0;
  final cy = size / 2.0;

  // Centered microphone silhouette
  final micW = size * 0.28;
  final micH = size * 0.38;
  final micTop = cy - size * 0.32;
  final micBottom = micTop + micH;

  for (int y = micTop.round(); y <= micBottom.round(); y++) {
    for (int x = (cx - micW / 2).round(); x <= (cx + micW / 2).round(); x++) {
      final dx = (x - cx) / (micW / 2);
      final dy = (y - micTop) / (micW / 2);
      bool inside = false;
      if (y < micTop + micW / 2) {
        if (dx * dx + (dy - 1) * (dy - 1) <= 1.0) inside = true;
      } else {
        if (dx.abs() <= 1.0) inside = true;
      }
      if (inside) image.setPixel(x, y, img.ColorRgba8(255, 255, 255, 255));
    }
  }

  // Preamp stem & stand
  final stemW = size * 0.08;
  final stemBottom = cy + size * 0.25;
  for (int y = micBottom.round(); y <= stemBottom.round(); y++) {
    for (int x = (cx - stemW / 2).round(); x <= (cx + stemW / 2).round(); x++) {
      image.setPixel(x, y, img.ColorRgba8(255, 255, 255, 255));
    }
  }

  // Circular base
  final baseW = size * 0.35;
  final baseH = size * 0.07;
  for (int y = stemBottom.round(); y <= (stemBottom + baseH).round(); y++) {
    for (int x = (cx - baseW / 2).round(); x <= (cx + baseW / 2).round(); x++) {
      final dx = (x - cx) / (baseW / 2);
      if (dx * dx <= 1.0) image.setPixel(x, y, img.ColorRgba8(255, 255, 255, 255));
    }
  }

  // Acoustic Wave Arcs on sides
  for (int side in [-1, 1]) {
    for (int w = 1; w <= 2; w++) {
      final r = size * (0.24 + w * 0.12);
      for (double a = -0.55; a <= 0.55; a += 0.03) {
        final wx = (cx + side * r * cos(a)).round();
        final wy = (cy - size * 0.05 + r * sin(a)).round();
        for (int dx = -1; dx <= 1; dx++) {
          for (int dy = -1; dy <= 1; dy++) {
            final px = wx + dx;
            final py = wy + dy;
            if (px >= 0 && px < size && py >= 0 && py < size) {
              image.setPixel(px, py, img.ColorRgba8(255, 255, 255, 255));
            }
          }
        }
      }
    }
  }

  return image;
}

void blendPixel(img.Image image, int x, int y, int r, int g, int b, int a) {
  if (x < 0 || x >= image.width || y < 0 || y >= image.height) return;
  if (a == 0) return;

  if (a >= 255) {
    image.setPixel(x, y, img.ColorRgba8(r, g, b, 255));
    return;
  }

  final bg = image.getPixel(x, y);
  final bgA = bg.a.toDouble() / 255.0;
  final fgA = a.toDouble() / 255.0;
  final outA = fgA + bgA * (1.0 - fgA);

  if (outA <= 0) return;

  final outR = ((r * fgA + bg.r * bgA * (1.0 - fgA)) / outA).round().clamp(0, 255);
  final outG = ((g * fgA + bg.g * bgA * (1.0 - fgA)) / outA).round().clamp(0, 255);
  final outB = ((b * fgA + bg.b * bgA * (1.0 - fgA)) / outA).round().clamp(0, 255);

  image.setPixel(x, y, img.ColorRgba8(outR, outG, outB, (outA * 255).round().clamp(0, 255)));
}
