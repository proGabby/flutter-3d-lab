import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../palettes.dart';
import '../tree_scene.dart';
import 'paint_math.dart';

void paintBackground(
  Canvas canvas,
  double w,
  double h,
  LivePalette pal,
  double t,
) {
  final bgRect = Rect.fromLTWH(0, 0, w, h);
  final bgPaint = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        pal.bgTop.toAcesColor(),
        pal.bgMid.toAcesColor(),
        pal.bgBot.toAcesColor(),
      ],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(bgRect);
  canvas.drawRect(bgRect, bgPaint);

  // Soft architectural studio halo behind tree
  final haloStrength = 0.14 + 0.018 * math.sin(t * 0.7);
  final haloColor = Rgb(
    pal.fairyA.r * haloStrength * 1.4,
    pal.fairyA.g * haloStrength * 1.4,
    pal.fairyA.b * haloStrength * 1.4,
  ).toAdditiveColor(0.32);

  final haloPaint = Paint()
    ..blendMode = BlendMode.plus
    ..shader = RadialGradient(
      center: const Alignment(0.0, -0.06),
      radius: 0.62,
      colors: [haloColor, Colors.transparent],
    ).createShader(bgRect);
  canvas.drawRect(bgRect, haloPaint);

  // 6 subtle distant bokeh orbs
  for (int i = 0; i < 6; i++) {
    final fi = i.toDouble();
    final bx = (0.12 + 0.76 * fract(math.sin(fi * 73.13 + 1.4) * 43758.5)) * w;
    final byNorm =
        0.22 +
        0.58 * fract(math.sin(fi * 191.7 + 2.9) * 28471.3) +
        math.sin(t * 0.25 + fi * 1.9) * 0.012;
    final by = (1.0 - byNorm) * h;
    final r = h * 0.055;
    final pulse = 0.65 + 0.35 * math.sin(t * 0.8 + fi * 2.4);
    final col = pal.fairyA.toAdditiveColor(0.045 * pulse);
    final bPaint = Paint()
      ..blendMode = BlendMode.plus
      ..shader = RadialGradient(colors: [col, Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(bx, by), radius: r));
    canvas.drawCircle(Offset(bx, by), r, bPaint);
  }
}

void paintFloor(
  Canvas canvas,
  TreeScene scene,
  ProjectFn project,
  LivePalette pal,
  double t,
) {
  final center = project(0, 0, 0);
  if (center == null) return;

  const int rings = 36;
  final pts = <Offset>[];
  for (int i = 0; i <= rings; i++) {
    final a = (i / rings) * math.pi * 2;
    final p = project(math.cos(a) * 3.6, 0, math.sin(a) * 3.6);
    if (p != null) {
      pts.add(Offset(p.$1, p.$2));
    }
  }
  if (pts.length < 3) return;

  final path = Path()..addPolygon(pts, true);
  final bounds = path.getBounds();

  final cAge = t - scene.cascadeWave;
  final cBoost = (cAge > 0.0 && cAge < 3.5)
      ? math.exp(-math.pow(cAge - 1.4, 2) * 1.4) * 0.55
      : 0.0;
  final poolStrength = 0.48 + cBoost;
  final poolCenterCol = Rgb(
    (pal.fairyA.r * 0.55 + pal.fairyB.r * 0.45) * poolStrength,
    (pal.fairyA.g * 0.55 + pal.fairyB.g * 0.45) * poolStrength,
    (pal.fairyA.b * 0.55 + pal.fairyB.b * 0.45) * poolStrength,
  ).toAcesColor(0.62);
  final poolMidCol = Rgb(
    (pal.fairyA.r * 0.55 + pal.fairyB.r * 0.45) * poolStrength * 0.36,
    (pal.fairyA.g * 0.55 + pal.fairyB.g * 0.45) * poolStrength * 0.36,
    (pal.fairyA.b * 0.55 + pal.fairyB.b * 0.45) * poolStrength * 0.36,
  ).toAcesColor(0.32);

  final floorPaint = Paint()
    ..shader = RadialGradient(
      colors: [poolCenterCol, poolMidCol, Colors.transparent],
      stops: const [0.0, 0.42, 1.0],
    ).createShader(bounds);
  canvas.drawPath(path, floorPaint);

  void drawContactShadow(
    double cx,
    double cz,
    double rx,
    double rz,
    double alpha,
  ) {
    final sPts = <Offset>[];
    for (int i = 0; i <= 18; i++) {
      final a = (i / 18) * math.pi * 2;
      final p = project(cx + math.cos(a) * rx, 0.002, cz + math.sin(a) * rz);
      if (p != null) sPts.add(Offset(p.$1, p.$2));
    }
    if (sPts.length >= 3) {
      final sPath = Path()..addPolygon(sPts, true);
      canvas.drawPath(
        sPath,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.black.withValues(alpha: alpha),
              Colors.transparent,
            ],
          ).createShader(sPath.getBounds()),
      );
    }
  }

  drawContactShadow(0, 0, 0.68, 0.68, 0.72);
  for (final g in scene.gifts) {
    drawContactShadow(g.x, g.z, g.sx * 0.72, g.sz * 0.72, 0.55);
  }
}

void paintVignette(Canvas canvas, double w, double h) {
  final vigPaint = Paint()
    ..shader = RadialGradient(
      center: Alignment.center,
      radius: 0.92,
      colors: [Colors.transparent, Colors.black.withValues(alpha: 0.42)],
      stops: const [0.55, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, w, h));
  canvas.drawRect(Rect.fromLTWH(0, 0, w, h), vigPaint);
}
