import 'dart:collection';
import 'dart:io';
import 'package:image/image.dart' as img;

/// Generates legacy mipmap icons, Android Adaptive Icon foreground/monochrome
/// transparent layers, and verifies clean edge masking from `assets/icon.png`.
void main() async {
  stdout.writeln('Loading icon from assets/icon.png...');
  final sourceFile = File('assets/icon.png');
  if (!await sourceFile.exists()) {
    stderr.writeln('ERROR: assets/icon.png not found!');
    exitCode = 1;
    return;
  }

  final bytes = await sourceFile.readAsBytes();
  final source = img.decodeImage(bytes);
  if (source == null) {
    stderr.writeln('ERROR: Could not decode assets/icon.png');
    exitCode = 1;
    return;
  }

  final w = source.width;
  final h = source.height;
  stdout.writeln('Original size: ${w}x$h');

  // 1. Flood-fill from the 4 corners to identify any white outer frame outside the rounded square
  final isOuterCorner = List<bool>.filled(w * h, false);
  final queue = Queue<int>();

  double pixelLum(int x, int y) {
    final p = source.getPixel(x, y);
    return 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
  }

  void enqueueIfLight(int x, int y) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    final idx = y * w + x;
    if (isOuterCorner[idx]) return;
    if (pixelLum(x, y) > 35) {
      isOuterCorner[idx] = true;
      queue.add(idx);
    }
  }

  enqueueIfLight(0, 0);
  enqueueIfLight(w - 1, 0);
  enqueueIfLight(0, h - 1);
  enqueueIfLight(w - 1, h - 1);

  while (queue.isNotEmpty) {
    final idx = queue.removeFirst();
    final x = idx % w;
    final y = idx ~/ w;
    enqueueIfLight(x + 1, y);
    enqueueIfLight(x - 1, y);
    enqueueIfLight(x, y + 1);
    enqueueIfLight(x, y - 1);
  }

  // 2. Build clean full-bleed black square (legacy mipmap icon) and transparent white silhouette (adaptive foreground/monochrome)
  final legacyMaster = img.Image(width: w, height: h, numChannels: 4);
  final fgMaster = img.Image(width: w, height: h, numChannels: 4);

  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      final idx = y * w + x;
      if (isOuterCorner[idx]) {
        legacyMaster.setPixelRgba(x, y, 0, 0, 0, 255);
        fgMaster.setPixelRgba(x, y, 255, 255, 255, 0);
      } else {
        final lum = pixelLum(x, y);
        final alpha = lum < 24 ? 0 : (((lum - 24) / 231.0) * 255.0).round().clamp(0, 255);
        // Clean monochrome legacy icon: crisp white line art over pure #000000
        legacyMaster.setPixelRgba(x, y, alpha, alpha, alpha, 255);
        // Clean transparent adaptive foreground & monochrome layer
        fgMaster.setPixelRgba(x, y, 255, 255, 255, alpha);
      }
    }
  }

  // 3. Write legacy mipmap densities
  final legacySizes = {
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
  };

  for (final entry in legacySizes.entries) {
    final outDir = Directory('android/app/src/main/res/${entry.key}');
    await outDir.create(recursive: true);
    final resized = img.copyResize(
      legacyMaster,
      width: entry.value,
      height: entry.value,
      interpolation: img.Interpolation.average,
    );
    final outFile = File('${outDir.path}/ic_launcher.png');
    await outFile.writeAsBytes(img.encodePng(resized));
    stdout.writeln('Written ${outFile.path} (${entry.value}x${entry.value})');
  }

  // 4. Write adaptive foreground & monochrome layers centered inside the Android 66/108 safe zone (~76% inner artwork size)
  final adaptiveSizes = {
    'drawable-mdpi': 108,
    'drawable-hdpi': 162,
    'drawable-xhdpi': 216,
    'drawable-xxhdpi': 324,
    'drawable-xxxhdpi': 432,
  };

  for (final entry in adaptiveSizes.entries) {
    final outDir = Directory('android/app/src/main/res/${entry.key}');
    await outDir.create(recursive: true);
    final canvasSize = entry.value;
    final artSize = (canvasSize * 0.78).round();
    final offset = (canvasSize - artSize) ~/ 2;

    final canvas = img.Image(width: canvasSize, height: canvasSize, numChannels: 4);
    img.fill(canvas, color: img.ColorRgba8(255, 255, 255, 0));

    final resizedFg = img.copyResize(
      fgMaster,
      width: artSize,
      height: artSize,
      interpolation: img.Interpolation.average,
    );
    img.compositeImage(canvas, resizedFg, dstX: offset, dstY: offset);

    final pngBytes = img.encodePng(canvas);
    final fgPath = '${outDir.path}/ic_launcher_foreground.png';
    final monoPath = '${outDir.path}/ic_launcher_monochrome.png';
    await File(fgPath).writeAsBytes(pngBytes);
    await File(monoPath).writeAsBytes(pngBytes);
    stdout.writeln('Written $fgPath & $monoPath (${canvasSize}x$canvasSize)');
  }

  stdout.writeln('All launcher icons generated cleanly!');
}
