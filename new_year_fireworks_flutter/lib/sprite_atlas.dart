import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

class SpriteAtlas {
  final ui.Image glowImage;
  final ui.Image sparkImage;
  final ui.Image smokeImage;

  SpriteAtlas._({
    required this.glowImage,
    required this.sparkImage,
    required this.smokeImage,
  });

  static Future<SpriteAtlas> generate() async {
    final glow = await _createGlowSprite(128);
    final spark = await _createSparkSprite(128);
    final smoke = await _createSmokeSprite(128);
    return SpriteAtlas._(
      glowImage: glow,
      sparkImage: spark,
      smokeImage: smoke,
    );
  }

  static Future<ui.Image> _decodeRgba(Uint8List rgba, int w, int h) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba,
      w,
      h,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    return completer.future;
  }

  static Future<ui.Image> _createGlowSprite(int size) {
    final pixels = Uint8List(size * size * 4);
    final half = size * 0.5;
    for (int y = 0; y < size; y++) {
      for (int x = 0; x < size; x++) {
        final dx = (x - half + 0.5) / half;
        final dy = (y - half + 0.5) / half;
        final d = math.sqrt(dx * dx + dy * dy);
        final core = math.exp(-d * d * 18.0);
        final halo = math.exp(-d * d * 4.2) * 0.65;
        final edge = (1.0 - d).clamp(0.0, 1.0);
        final a = ((core + halo) * edge).clamp(0.0, 1.0);
        final v = (a * 255).round();
        final idx = (y * size + x) * 4;
        pixels[idx] = v;
        pixels[idx + 1] = v;
        pixels[idx + 2] = v;
        pixels[idx + 3] = v;
      }
    }
    return _decodeRgba(pixels, size, size);
  }

  static Future<ui.Image> _createSparkSprite(int size) {
    final pixels = Uint8List(size * size * 4);
    final half = size * 0.5;
    for (int y = 0; y < size; y++) {
      for (int x = 0; x < size; x++) {
        final dx = (x - half + 0.5) / half;
        final dy = (y - half + 0.5) / half;
        final d = math.sqrt(dx * dx + dy * dy);
        final core = math.exp(-d * d * 24.0);
        final rayH = math.exp(-dy.abs() * 18.0) * math.exp(-dx.abs() * 3.8);
        final rayV = math.exp(-dx.abs() * 18.0) * math.exp(-dy.abs() * 3.8);
        final edge = (1.0 - d).clamp(0.0, 1.0);
        final a = ((core + (rayH + rayV) * 0.72) * edge).clamp(0.0, 1.0);
        final v = (a * 255).round();
        final idx = (y * size + x) * 4;
        pixels[idx] = v;
        pixels[idx + 1] = v;
        pixels[idx + 2] = v;
        pixels[idx + 3] = v;
      }
    }
    return _decodeRgba(pixels, size, size);
  }

  static Future<ui.Image> _createSmokeSprite(int size) {
    final pixels = Uint8List(size * size * 4);
    final half = size * 0.5;
    for (int y = 0; y < size; y++) {
      for (int x = 0; x < size; x++) {
        final dx = (x - half + 0.5) / half;
        final dy = (y - half + 0.5) / half;
        final d = math.sqrt(dx * dx + dy * dy);
        // Subtle organic wisp modulation
        final wisp = 0.85 + 0.15 * math.sin(dx * 5.2 + dy * 3.7) * math.cos(dy * 4.4 - dx * 2.9);
        final falloff = math.pow((1.0 - d).clamp(0.0, 1.0), 1.85).toDouble();
        final a = (falloff * wisp * 0.65).clamp(0.0, 1.0);
        final alphaByte = (a * 255).round();
        final idx = (y * size + x) * 4;
        pixels[idx] = 220;
        pixels[idx + 1] = 226;
        pixels[idx + 2] = 238;
        pixels[idx + 3] = alphaByte;
      }
    }
    return _decodeRgba(pixels, size, size);
  }

  void dispose() {
    glowImage.dispose();
    sparkImage.dispose();
    smokeImage.dispose();
  }
}
