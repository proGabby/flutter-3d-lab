import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../palettes.dart';
import '../scene/fireworks_scene.dart';
import '../sprite_atlas.dart';
import 'paint_math.dart';

void paintWaterSurfaceAndReflections(
  Canvas canvas,
  double w,
  double h,
  FireworksScene scene,
  SpriteAtlas atlas,
  ProjectFn project,
  LivePalette pal,
  double t,
) {
  final horizonP = project(0.0, 0.0, -18.5);
  final horizonY = (horizonP?.$2 ?? h * 0.65).clamp(h * 0.42, h * 0.85);

  final waterRect = Rect.fromLTRB(0, horizonY, w, h);
  final waterPaint = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        pal.skyHor.toAcesColor(0.95),
        const Color(0xFF040916),
        const Color(0xFF02040B),
      ],
      stops: const [0.0, 0.42, 1.0],
    ).createShader(waterRect);
  canvas.drawRect(waterRect, waterPaint);

  canvas.save();
  canvas.clipRect(waterRect);

  // Reflected skyline silhouettes + lit window shimmer
  final refBuildingPaint = Paint()
    ..color = const Color(0xFF040711).withValues(alpha: 0.60);
  final refWinPaint = Paint();
  for (final b in scene.buildings) {
    final hw = b.width * 0.5;
    final zFront = b.z + b.depth * 0.5;
    final r00 = project(b.x - hw, 0.0, zFront);
    final r10 = project(b.x + hw, 0.0, zFront);
    final r11 = project(b.x + hw, -b.height * 0.85, zFront);
    final r01 = project(b.x - hw, -b.height * 0.85, zFront);
    if (r00 == null || r10 == null || r11 == null || r01 == null) continue;
    canvas.drawPath(
      Path()
        ..moveTo(r00.$1, r00.$2)
        ..lineTo(r10.$1, r10.$2)
        ..lineTo(r11.$1, r11.$2)
        ..lineTo(r01.$1, r01.$2)
        ..close(),
      refBuildingPaint,
    );

    final screenW = (r10.$1 - r00.$1).abs();
    if (screenW > 10) {
      final winW = math.max(1.4, screenW / (b.windowCols * 1.9));
      for (int r = 0; r < b.windowRows; r += 2) {
        final v = (r + 0.6) / (b.windowRows + 0.4);
        final wy = -b.height * v * 0.85;
        for (int c = 0; c < b.windowCols; c++) {
          final hVal = fract(
            math.sin((r * 37.0 + c * 17.0 + b.seed * 913.0)) * 43758.5,
          );
          if (hVal < 0.54) continue;
          final u = (c + 0.5) / b.windowCols;
          final wx = (b.x - hw) + b.width * (0.12 + 0.76 * u);
          final wp = project(wx, wy, zFront + 0.004);
          if (wp == null || wp.$2 < horizonY) continue;
          final rippleX = math.sin(t * 3.8 + wp.$2 * 0.16 + c) * 3.8;
          refWinPaint.color = pal.cityAccent.toAcesColor(0.28);
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(wp.$1 + rippleX, wp.$2),
              width: winW * 1.3,
              height: 2.0,
            ),
            refWinPaint,
          );
        }
      }
    }
  }

  // Reflected slow-moving harbour ships & warm cabin glows
  for (final s in scene.ships) {
    final hl = s.length * 0.5;
    final r00 = project(s.x - hl, 0.0, s.z + s.width * 0.5);
    final r10 = project(s.x + hl, 0.0, s.z + s.width * 0.5);
    final r11 = project(s.x + hl, -s.height * 0.9, s.z + s.width * 0.5);
    final r01 = project(s.x - hl, -s.height * 0.9, s.z + s.width * 0.5);
    if (r00 != null && r10 != null && r11 != null && r01 != null) {
      final ripple = math.sin(t * 3.4 + r11.$2 * 0.16 + s.phase) * 2.8;
      canvas.drawPath(
        Path()
          ..moveTo(r00.$1, r00.$2)
          ..lineTo(r10.$1, r10.$2)
          ..lineTo(r11.$1 + ripple, r11.$2)
          ..lineTo(r01.$1 + ripple, r01.$2)
          ..close(),
        refBuildingPaint,
      );
    }
    final rp = project(s.x, -s.height * 0.65, s.z);
    if (rp != null && rp.$2 >= horizonY) {
      final rippleX = math.sin(t * 3.8 + rp.$2 * 0.16 + s.phase) * 3.2;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(rp.$1 + rippleX, rp.$2), width: 16.0, height: 3.5),
        Paint()
          ..blendMode = BlendMode.plus
          ..color = pal.cityAccent.toAcesColor(0.24),
      );
    }
  }

  // Reflected barge hulls, mortar cannon silhouettes & glowing mouths
  final refBargePaint = Paint()..color = const Color(0xFF0A0E18).withValues(alpha: 0.68);
  for (final b in scene.barges) {
    final h00 = project(b.x - 0.92, 0.0, b.z + 0.46);
    final h10 = project(b.x + 0.92, 0.0, b.z + 0.46);
    final h11 = project(b.x + 0.92, -0.22, b.z + 0.46);
    final h01 = project(b.x - 0.92, -0.22, b.z + 0.46);
    if (h00 != null && h10 != null && h11 != null && h01 != null) {
      final ripple = math.sin(t * 3.6 + h11.$2 * 0.16 + b.idx) * 2.5;
      canvas.drawPath(
        Path()
          ..moveTo(h00.$1, h00.$2)
          ..lineTo(h10.$1, h10.$2)
          ..lineTo(h11.$1 + ripple, h11.$2)
          ..lineTo(h01.$1 + ripple, h01.$2)
          ..close(),
        refBargePaint,
      );
    }
    for (final ox in [-0.42, 0.0, 0.42]) {
      final t0 = project(b.x + ox - 0.11, -0.22, b.z);
      final t1 = project(b.x + ox + 0.11, -0.22, b.z);
      final t2 = project(b.x + ox + 0.11, -0.60, b.z);
      final t3 = project(b.x + ox - 0.11, -0.60, b.z);
      if (t0 != null && t1 != null && t2 != null && t3 != null) {
        final ripple = math.sin(t * 4.2 + t2.$2 * 0.18 + ox * 5.0) * 3.2;
        canvas.drawPath(
          Path()
            ..moveTo(t0.$1, t0.$2)
            ..lineTo(t1.$1, t1.$2)
            ..lineTo(t2.$1 + ripple, t2.$2)
            ..lineTo(t3.$1 + ripple, t3.$2)
            ..close(),
          refBargePaint,
        );
      }
      final rp = project(b.x + ox, -0.62, b.z);
      if (rp == null || rp.$2 < horizonY) continue;
      final rippleX = math.sin(t * 4.2 + rp.$2 * 0.18 + ox * 5.0) * 3.5;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(rp.$1 + rippleX, rp.$2),
          width: 10.0,
          height: 4.5,
        ),
        Paint()
          ..blendMode = BlendMode.plus
          ..color = const Color(0xFFFFD878)
              .withValues(alpha: (0.20 + b.glow * 0.50).clamp(0.0, 0.80)),
      );
    }
  }

  // Animated specular water glints beneath active bursts
  for (final f in scene.flashes) {
    final env = math.pow(1.0 - f.age / f.life, 2.2) * f.intensity;
    if (env <= 0.04) continue;
    final fp = project(f.x, 0.0, f.z);
    if (fp == null) continue;
    final glintCol = Rgb(f.r, f.g, f.b);
    for (int g = 0; g < 10; g++) {
      final v = (g + 0.5) / 10.0;
      final gy = horizonY + v * (h - horizonY) * 0.88;
      final gx = fp.$1 + math.sin(t * 5.5 + g * 2.3 + f.x) * (10.0 + v * 28.0);
      final gw = (14.0 + v * 32.0) * (0.5 + 0.5 * math.sin(t * 8.0 + g * 1.9));
      canvas.drawLine(
        Offset(gx - gw * 0.5, gy),
        Offset(gx + gw * 0.5, gy),
        Paint()
          ..blendMode = BlendMode.plus
          ..strokeWidth = 1.6 + v * 1.4
          ..color = glintCol.toAdditiveColor((env * 0.42 * (1.0 - v * 0.5)).clamp(0.0, 0.65)),
      );
    }
  }

  // Mirrored firework stars & flashes with multi-sine wave-ripple distortion
  final imgSize = atlas.glowImage.width.toDouble();
  final srcRect = Rect.fromLTWH(0, 0, imgSize, imgSize);
  final transforms = <RSTransform>[];
  final rects = <Rect>[];
  final colors = <Color>[];
  final additivePaint = Paint()
    ..blendMode = BlendMode.plus
    ..filterQuality = FilterQuality.low;

  for (final s in scene.stars) {
    if (!s.alive || s.isTrail) continue;
    final p = project(s.x, -s.y, s.z);
    if (p == null || p.$2 < horizonY) continue;

    final u = s.age / s.life;
    final fade = (1.0 - u) * (1.0 - u);
    final rippleX =
        math.sin(t * 4.5 + p.$2 * 0.14 + s.phase) *
        (2.5 + (p.$2 - horizonY) * 0.03);
    final ptSize = ((s.size * 155.0) / math.max(p.$3, 1.0)).clamp(3.0, 42.0);
    final alpha = (fade * 0.34).clamp(0.02, 0.42);
    final cool = math.min(1.0, u * 1.25);
    final cr = s.r + (s.r2 - s.r) * cool;
    final cg = s.g + (s.g2 - s.g) * cool;
    final cb = s.b + (s.b2 - s.b) * cool;

    transforms.add(
      RSTransform.fromComponents(
        rotation: 0.0,
        scale: ptSize / imgSize,
        anchorX: imgSize * 0.5,
        anchorY: imgSize * 0.5,
        translateX: p.$1 + rippleX,
        translateY: p.$2,
      ),
    );
    rects.add(srcRect);
    colors.add(
      Color.fromRGBO(
        ((cr * alpha).clamp(0.0, 1.0) * 255).round(),
        ((cg * alpha).clamp(0.0, 1.0) * 255).round(),
        ((cb * alpha).clamp(0.0, 1.0) * 255).round(),
        1.0,
      ),
    );
  }

  for (final f in scene.flashes) {
    final env = math.pow(1.0 - f.age / f.life, 2.2) * f.intensity;
    if (env <= 0.01) continue;
    final p = project(f.x, -f.y * 0.55, f.z);
    if (p == null || p.$2 < horizonY) continue;
    final rippleX = math.sin(t * 3.8 + p.$2 * 0.1) * 6.0;
    final ptSize = (w * 0.38).clamp(80.0, 320.0);
    final alpha = (env * 0.22).clamp(0.0, 0.30);
    transforms.add(
      RSTransform.fromComponents(
        rotation: 0.0,
        scale: ptSize / imgSize,
        anchorX: imgSize * 0.5,
        anchorY: imgSize * 0.5,
        translateX: p.$1 + rippleX,
        translateY: p.$2,
      ),
    );
    rects.add(srcRect);
    colors.add(
      Color.fromRGBO(
        ((f.r * alpha).clamp(0.0, 1.0) * 255).round(),
        ((f.g * alpha).clamp(0.0, 1.0) * 255).round(),
        ((f.b * alpha).clamp(0.0, 1.0) * 255).round(),
        1.0,
      ),
    );
  }

  if (transforms.isNotEmpty) {
    canvas.drawAtlas(
      atlas.glowImage,
      transforms,
      rects,
      colors,
      BlendMode.modulate,
      null,
      additivePaint,
    );
  }

  // Subtle horizontal water shimmer lines
  final shimmerPaint = Paint()..strokeWidth = 1.0;
  for (int i = 0; i < 24; i++) {
    final v = i / 24.0;
    final y = horizonY + v * v * (h - horizonY);
    final waveOffset = math.sin(t * 1.4 + i * 1.7) * 18.0;
    final len = 24.0 + v * 90.0;
    final x = ((i * 137.5) % w) + waveOffset;
    shimmerPaint.color = const Color(0xFF8AA8D8)
        .withValues(alpha: 0.06 + 0.05 * (1.0 - v));
    canvas.drawLine(
      Offset(x - len * 0.5, y),
      Offset(x + len * 0.5, y),
      shimmerPaint,
    );
  }

  canvas.restore();

  canvas.drawLine(
    Offset(0, horizonY),
    Offset(w, horizonY),
    Paint()
      ..color = pal.cityAccent.toAcesColor(0.28)
      ..strokeWidth = 1.1,
  );
}
