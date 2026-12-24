import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Pre-rendered procedural sprites with fine botanical fir needles and optical glows.
class SpriteAtlas {
  final ui.Image frondImage;
  final ui.Image fairyGlowImage;
  final ui.Image sparkleImage;
  final ui.Image snowImage;

  SpriteAtlas({
    required this.frondImage,
    required this.fairyGlowImage,
    required this.sparkleImage,
    required this.snowImage,
  });

  static Future<SpriteAtlas> generate() async {
    final results = await Future.wait([
      _buildFrondAtlas(256, 256), // 2x2 grid of 128x128 distinct fir shoot variants
      _buildFairyGlowImage(96),
      _buildSparkleImage(96),
      _buildSnowImage(48),
    ]);
    return SpriteAtlas(
      frondImage: results[0],
      fairyGlowImage: results[1],
      sparkleImage: results[2],
      snowImage: results[3],
    );
  }

  static Future<ui.Image> _decodeRgba(int width, int height, Uint8List pixels) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      width,
      height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    return completer.future;
  }

  static double _smoothstep(double e0, double e1, double x) {
    final t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  static double _fract(double x) => x - x.floorToDouble();

  /// Generates a 2x2 atlas of 4 distinct, crisp botanical fir shoots with fine individual needles.
  static Future<ui.Image> _buildFrondAtlas(int w, int h) {
    final pixels = Uint8List(w * h * 4);
    final cellW = w ~/ 2;
    final cellH = h ~/ 2;

    for (int variant = 0; variant < 4; variant++) {
      final ox = (variant % 2) * cellW;
      final oy = (variant ~/ 2) * cellH;
      final seedOffset = variant * 137.7;
      final curveBias = (variant == 1 ? 0.08 : (variant == 2 ? -0.08 : 0.0));
      final freq = 26.0 + (variant % 2) * 3.0;

      for (int py = 0; py < cellH; py++) {
        final y = 1.0 - (py + 0.5) / cellH; // 0 = root, 1 = tip
        final env = (0.94 + (0.16 - 0.94) * math.pow(y, 1.28)) * _smoothstep(0.0, 0.06, y);

        for (int px = 0; px < cellW; px++) {
          final u = (px + 0.5) / cellW;
          final x = (u - 0.5) * 2.0 + curveBias * y * y;
          final ax = x.abs();

          // Fine individual needles sweeping forward
          final slant = 6.2;
          final phase = y * freq - ax * slant;
          final row = _fract(phase);
          final rowId = phase.floorToDouble();
          final randLen = 0.72 + 0.28 * _fract(math.sin(rowId * 91.7 + seedOffset) * 43758.5453);
          final sideHash = _fract(math.sin((rowId + (x > 0 ? 17.0 : 53.0)) * 63.1 + seedOffset) * 29173.1);

          final stemHalf = 0.048 * (1.0 - y * 0.55);
          final isStem = ax <= stemHalf && y < 0.96;

          final ratio = (ax / math.max(env, 0.01)).clamp(0.0, 1.0);
          final needleHalfWidth = 0.25 + (0.09 - 0.25) * ratio;
          final distToNeedleCenter = (row - 0.5).abs();

          // Soft anti-aliased needle edge
          final needleEdge = 1.0 - _smoothstep(needleHalfWidth * 0.72, needleHalfWidth * 1.15, distToNeedleCenter);
          final lenEdge = 1.0 - _smoothstep(env * randLen * 0.88, env * randLen * 1.02, ax);
          final needleAlpha = (needleEdge * lenEdge).clamp(0.0, 1.0);

          // Also add a secondary slightly offset needle layer for 3D depth within each shoot
          final phase2 = (y + 0.022) * (freq * 0.88) - ax * (slant * 0.78) + 0.35;
          final row2 = _fract(phase2);
          final rowId2 = phase2.floorToDouble();
          final randLen2 = 0.68 + 0.26 * _fract(math.sin(rowId2 * 71.3 + seedOffset + 41.0) * 19283.4);
          final needleAlpha2 = ((1.0 - _smoothstep(0.14, 0.24, (row2 - 0.5).abs())) *
                  (1.0 - _smoothstep(env * randLen2 * 0.85, env * randLen2, ax)))
              .clamp(0.0, 1.0);

          final combinedAlpha = isStem ? 1.0 : math.max(needleAlpha, needleAlpha2 * 0.85);
          final idx = ((oy + py) * w + (ox + px)) * 4;

          if (combinedAlpha <= 0.02) {
            pixels[idx] = 0;
            pixels[idx + 1] = 0;
            pixels[idx + 2] = 0;
            pixels[idx + 3] = 0;
            continue;
          }

          if (isStem && needleAlpha < 0.35) {
            // Warm woody twig stem
            pixels[idx] = 132;
            pixels[idx + 1] = 104;
            pixels[idx + 2] = 76;
            pixels[idx + 3] = 255;
          } else {
            // Needle shading: brighter along center rib & outer tip, deeper in underside layer
            final ribShade = 0.76 + 0.24 * (1.0 - (distToNeedleCenter / math.max(needleHalfWidth, 0.01)).clamp(0.0, 1.0));
            final layerShade = needleAlpha >= needleAlpha2 ? 1.0 : 0.76;
            final nVar = 0.84 + 0.16 * sideHash;
            final tipBright = 0.80 + 0.20 * _smoothstep(0.20, 0.96, y);
            final lum = (ribShade * layerShade * nVar * tipBright * 255.0).round().clamp(0, 255);
            pixels[idx] = lum;
            pixels[idx + 1] = lum;
            pixels[idx + 2] = lum;
            pixels[idx + 3] = (combinedAlpha * 255.0).round().clamp(0, 255);
          }
        }
      }
    }
    return _decodeRgba(w, h, pixels);
  }

  /// Hot pinpoint filament core + silky fast-fading optical halo (zero hard edge).
  static Future<ui.Image> _buildFairyGlowImage(int size) {
    final pixels = Uint8List(size * size * 4);
    for (int py = 0; py < size; py++) {
      final v = ((py + 0.5) / size) * 2.0 - 1.0;
      for (int px = 0; px < size; px++) {
        final u = ((px + 0.5) / size) * 2.0 - 1.0;
        final r = math.sqrt(u * u + v * v);
        final idx = (py * size + px) * 4;
        if (r >= 1.0) {
          pixels[idx] = pixels[idx + 1] = pixels[idx + 2] = pixels[idx + 3] = 0;
          continue;
        }
        final edgeFade = math.pow(1.0 - r * r, 2.2).toDouble();
        final core = math.exp(-r * r * 52.0);
        final halo = math.exp(-r * r * 11.5) * 0.48 * edgeFade;
        final alpha = (core + halo).clamp(0.0, 1.0);
        final whiteMix = (core * 0.92).clamp(0.0, 1.0);
        final lum = (255 * (0.80 + 0.20 * whiteMix)).round().clamp(0, 255);
        pixels[idx] = lum;
        pixels[idx + 1] = lum;
        pixels[idx + 2] = lum;
        pixels[idx + 3] = (alpha * 255).round().clamp(0, 255);
      }
    }
    return _decodeRgba(size, size, pixels);
  }

  /// Sharp 4-point star + rotated secondary 4-point diffraction glint.
  static Future<ui.Image> _buildSparkleImage(int size) {
    final pixels = Uint8List(size * size * 4);
    for (int py = 0; py < size; py++) {
      final v = ((py + 0.5) / size) * 2.0 - 1.0;
      for (int px = 0; px < size; px++) {
        final u = ((px + 0.5) / size) * 2.0 - 1.0;
        final r = math.sqrt(u * u + v * v);
        final idx = (py * size + px) * 4;
        if (r > 1.0) {
          pixels[idx] = pixels[idx + 1] = pixels[idx + 2] = pixels[idx + 3] = 0;
          continue;
        }
        final rayA = math.exp(-u.abs() * 14.0) * math.exp(-v.abs() * 2.8);
        final rayB = math.exp(-v.abs() * 14.0) * math.exp(-u.abs() * 2.8);
        final d45x = (u + v) * 0.7071;
        final d45y = (u - v) * 0.7071;
        final rayC = (math.exp(-d45x.abs() * 18.0) * math.exp(-d45y.abs() * 4.8) +
                math.exp(-d45y.abs() * 18.0) * math.exp(-d45x.abs() * 4.8)) *
            0.55;
        final core = math.exp(-r * r * 22.0);
        final halo = math.exp(-r * r * 4.5) * 0.35;
        final shape = ((core * 1.4 + rayA + rayB + rayC + halo) * _smoothstep(1.0, 0.7, r)).clamp(0.0, 1.0);
        pixels[idx] = 255;
        pixels[idx + 1] = 255;
        pixels[idx + 2] = 255;
        pixels[idx + 3] = (shape * 255).round().clamp(0, 255);
      }
    }
    return _decodeRgba(size, size, pixels);
  }

  /// Soft radial snow / bokeh mote.
  static Future<ui.Image> _buildSnowImage(int size) {
    final pixels = Uint8List(size * size * 4);
    for (int py = 0; py < size; py++) {
      final v = ((py + 0.5) / size) * 2.0 - 1.0;
      for (int px = 0; px < size; px++) {
        final u = ((px + 0.5) / size) * 2.0 - 1.0;
        final r = math.sqrt(u * u + v * v);
        final idx = (py * size + px) * 4;
        if (r > 1.0) {
          pixels[idx] = pixels[idx + 1] = pixels[idx + 2] = pixels[idx + 3] = 0;
          continue;
        }
        final soft = _smoothstep(1.0, 0.12, r);
        final core = math.exp(-r * r * 5.0);
        final val = ((soft * 0.65 + core * 0.55)).clamp(0.0, 1.0);
        pixels[idx] = 255;
        pixels[idx + 1] = 255;
        pixels[idx + 2] = 255;
        pixels[idx + 3] = (val * 255).round().clamp(0, 255);
      }
    }
    return _decodeRgba(size, size, pixels);
  }

  void dispose() {
    frondImage.dispose();
    fairyGlowImage.dispose();
    sparkleImage.dispose();
    snowImage.dispose();
  }
}
