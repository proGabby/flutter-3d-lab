import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

import '../palettes.dart';
import '../scene/fireworks_models.dart';
import '../scene/fireworks_scene.dart';
import '../sprite_atlas.dart';
import 'paint_math.dart';

void paintSmokeTrails(
  Canvas canvas,
  FireworksScene scene,
  SpriteAtlas atlas,
  ProjectFn project,
) {
  final imgSize = atlas.smokeImage.width.toDouble();
  final srcRect = Rect.fromLTWH(0, 0, imgSize, imgSize);
  final transforms = <RSTransform>[];
  final rects = <Rect>[];
  final colors = <Color>[];

  for (final m in scene.smokes) {
    if (!m.alive) continue;
    final proj = project(m.x, m.y, m.z);
    if (proj == null) continue;

    final u = m.age / m.life;
    final fade = smoothstep(0.0, 0.25, u) * math.pow(1.0 - u, 1.8);
    final alpha = (fade * 0.18).clamp(0.0, 0.25);
    if (alpha <= 0.004) continue;

    // Illuminate smoke puff from nearby active burst flashes
    double litR = m.r * 0.35 + 0.14;
    double litG = m.g * 0.35 + 0.14;
    double litB = m.b * 0.35 + 0.17;
    for (final f in scene.flashes) {
      final env = math.pow(1.0 - f.age / f.life, 2.2) * f.intensity;
      if (env <= 0.01) continue;
      final dx = f.x - m.x, dy = f.y - m.y, dz = f.z - m.z;
      final atten = env / (1.0 + (dx * dx + dy * dy + dz * dz) * 0.12);
      litR += f.r * atten * 0.65;
      litG += f.g * atten * 0.65;
      litB += f.b * atten * 0.65;
    }

    final ptSize = ((m.size * 240.0) / math.max(proj.$3, 1.0)).clamp(6.0, 128.0);
    transforms.add(RSTransform.fromComponents(
      rotation: 0.0,
      scale: ptSize / imgSize,
      anchorX: imgSize * 0.5,
      anchorY: imgSize * 0.5,
      translateX: proj.$1,
      translateY: proj.$2,
    ));
    rects.add(srcRect);
    colors.add(Color.fromRGBO(
      (litR.clamp(0.0, 1.0) * 255).round(),
      (litG.clamp(0.0, 1.0) * 255).round(),
      (litB.clamp(0.0, 1.0) * 255).round(),
      alpha,
    ));
  }

  if (transforms.isNotEmpty) {
    canvas.drawAtlas(
      atlas.smokeImage,
      transforms,
      rects,
      colors,
      BlendMode.modulate,
      null,
      Paint()..filterQuality = FilterQuality.low,
    );
  }
}

void paintRocketsAndStars(
  Canvas canvas,
  FireworksScene scene,
  SpriteAtlas atlas,
  ProjectFn project,
  double t,
  Paint additivePaint,
) {
  final glowSize = atlas.glowImage.width.toDouble();
  final glowRect = Rect.fromLTWH(0, 0, glowSize, glowSize);
  final sparkSize = atlas.sparkImage.width.toDouble();
  final sparkRect = Rect.fromLTWH(0, 0, sparkSize, sparkSize);

  final glowTransforms = <RSTransform>[];
  final glowRects = <Rect>[];
  final glowColors = <Color>[];

  final sparkTransforms = <RSTransform>[];
  final sparkRects = <Rect>[];
  final sparkColors = <Color>[];

  // Collect multi-segment tapered ribbon triangles
  final trailCoords = <double>[];
  final trailCols = <int>[];

  void pushRibbonSeg(
    double x0,
    double y0,
    double x1,
    double y1,
    double w0,
    double w1,
    int col0,
    int col1,
  ) {
    final dx = x1 - x0;
    final dy = y1 - y0;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 0.25) return;
    final nx = -dy / len;
    final ny = dx / len;

    final ax = x0 + nx * w0, ay = y0 + ny * w0;
    final bx = x0 - nx * w0, by = y0 - ny * w0;
    final cx = x1 + nx * w1, cy = y1 + ny * w1;
    final ex = x1 - nx * w1, ey = y1 - ny * w1;

    trailCoords.addAll([ax, ay, bx, by, cx, cy, bx, by, ex, ey, cx, cy]);
    trailCols.addAll([col0, col0, col1, col0, col1, col1]);
  }

  // Expanding detonation shockwaves
  for (final sw in scene.shockwaves) {
    final u = sw.age / sw.life;
    final p = project(sw.x, sw.y, sw.z);
    if (p == null) continue;
    final worldR = sw.maxRadius * math.pow(u, 0.55);
    final screenR = (worldR * 460.0 / math.max(p.$3, 1.0)).clamp(6.0, 220.0);
    final alpha = math.pow(1.0 - u, 1.8) * 0.42;
    canvas.drawCircle(
      Offset(p.$1, p.$2),
      screenR,
      Paint()
        ..blendMode = BlendMode.plus
        ..style = PaintingStyle.stroke
        ..strokeWidth = (5.0 * (1.0 - u)).clamp(1.0, 5.0)
        ..color = Rgb(sw.r, sw.g, sw.b).toAdditiveColor(alpha),
    );
  }

  // Burning fuse sparks on barges
  for (final f in scene.burningFuses) {
    final b = scene.barges[f.bargeIdx];
    final p = project(b.x, b.y + 0.10, b.z);
    if (p == null) continue;
    final sz = ((0.45 + 0.18 * math.sin(t * 48.0)) * 220.0 / math.max(p.$3, 1.0)).clamp(6.0, 34.0);
    sparkTransforms.add(RSTransform.fromComponents(
      rotation: t * 8.0,
      scale: sz / sparkSize,
      anchorX: sparkSize * 0.5,
      anchorY: sparkSize * 0.5,
      translateX: p.$1,
      translateY: p.$2,
    ));
    sparkRects.add(sparkRect);
    sparkColors.add(const Color(0xFFFFD878));
  }

  // Ascending rockets + tapered golden tails
  for (final r in scene.rockets) {
    if (!r.alive) continue;
    final p = project(r.x, r.y, r.z);
    if (p == null) continue;
    final ptSize = (185.0 / math.max(p.$3, 1.0)).clamp(6.0, 28.0);
    glowTransforms.add(RSTransform.fromComponents(
      rotation: 0.0,
      scale: ptSize / glowSize,
      anchorX: glowSize * 0.5,
      anchorY: glowSize * 0.5,
      translateX: p.$1,
      translateY: p.$2,
    ));
    glowRects.add(glowRect);
    glowColors.add(const Color(0xFFFFE89E));

    for (int h = 0; h < r.hCount - 1; h++) {
      final p0 = h == 0 ? p : project(r.hx[h - 1], r.hy[h - 1], r.hz[h - 1]);
      final p1 = project(r.hx[h], r.hy[h], r.hz[h]);
      if (p0 == null || p1 == null) continue;
      final f0 = 1.0 - h / Rocket.histLen;
      final f1 = 1.0 - (h + 1) / Rocket.histLen;
      final wBase = (28.0 / math.max(p0.$3, 1.0)).clamp(1.0, 4.0);
      final c0 = Rgb(1.0, 0.84, 0.48).toAdditiveColor(0.85 * f0).toARGB32();
      final c1 = Rgb(1.0, 0.65, 0.25).toAdditiveColor(0.85 * f1).toARGB32();
      pushRibbonSeg(p0.$1, p0.$2, p1.$1, p1.$2, wBase * f0, wBase * f1, c0, c1);
    }
  }

  // Burst stars + multi-segment tapered ribbon trails
  for (int i = 0; i < scene.stars.length; i++) {
    final s = scene.stars[i];
    if (!s.alive) continue;
    final p = project(s.x, s.y, s.z);
    if (p == null) continue;

    final u = s.age / s.life;
    final cool = math.min(1.0, u * 1.25);
    final cr = s.r + (s.r2 - s.r) * cool;
    final cg = s.g + (s.g2 - s.g) * cool;
    final cb = s.b + (s.b2 - s.b) * cool;

    double alpha = math.pow(1.0 - u, 1.45).toDouble();
    if (s.strobe > 0.1 && u > 0.22) {
      alpha *= (1.0 - s.strobe * 0.72) +
          s.strobe * 1.15 * math.pow(0.5 + 0.5 * math.sin(t * 28.0 + i * 7.3), 3.0);
    }
    if (alpha <= 0.015) continue;

    if (!s.isTrail && s.hCount > 1) {
      final maxH = math.min(s.hCount, SparkParticle.histLen) - 1;
      final wBase = (s.trailWidth * 36.0 / math.max(p.$3, 1.0)).clamp(0.7, 3.2);
      for (int h = 0; h < maxH; h++) {
        final p0 = h == 0 ? p : project(s.hx[h - 1], s.hy[h - 1], s.hz[h - 1]);
        final p1 = project(s.hx[h], s.hy[h], s.hz[h]);
        if (p0 == null || p1 == null) continue;
        final f0 = 1.0 - h / SparkParticle.histLen;
        final f1 = 1.0 - (h + 1) / SparkParticle.histLen;
        final c0 = Rgb(cr, cg, cb).toAdditiveColor((alpha * 0.85 * f0).clamp(0.0, 1.0)).toARGB32();
        final c1 = Rgb(cr, cg, cb).toAdditiveColor((alpha * 0.85 * f1).clamp(0.0, 1.0)).toARGB32();
        pushRibbonSeg(p0.$1, p0.$2, p1.$1, p1.$2, wBase * f0, wBase * f1, c0, c1);
      }
    }

    final ptSize = ((s.size * (0.65 + 0.45 * (1.0 - u)) * 260.0) / math.max(p.$3, 1.0)).clamp(2.5, 44.0);
    final col = Color.fromRGBO(
      ((cr * alpha).clamp(0.0, 1.0) * 255).round(),
      ((cg * alpha).clamp(0.0, 1.0) * 255).round(),
      ((cb * alpha).clamp(0.0, 1.0) * 255).round(),
      1.0,
    );

    if (s.strobe > 0.45) {
      sparkTransforms.add(RSTransform.fromComponents(
        rotation: s.phase + t * 2.5,
        scale: (ptSize * 1.2) / sparkSize,
        anchorX: sparkSize * 0.5,
        anchorY: sparkSize * 0.5,
        translateX: p.$1,
        translateY: p.$2,
      ));
      sparkRects.add(sparkRect);
      sparkColors.add(col);
    } else {
      glowTransforms.add(RSTransform.fromComponents(
        rotation: 0.0,
        scale: ptSize / glowSize,
        anchorX: glowSize * 0.5,
        anchorY: glowSize * 0.5,
        translateX: p.$1,
        translateY: p.$2,
      ));
      glowRects.add(glowRect);
      glowColors.add(col);
    }
  }

  if (trailCoords.isNotEmpty) {
    final verts = ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.fromList(trailCoords),
      colors: Int32List.fromList(trailCols),
    );
    canvas.drawVertices(verts, BlendMode.srcOver, additivePaint);
  }
  if (glowTransforms.isNotEmpty) {
    canvas.drawAtlas(atlas.glowImage, glowTransforms, glowRects, glowColors, BlendMode.modulate, null, additivePaint);
  }
  if (sparkTransforms.isNotEmpty) {
    canvas.drawAtlas(atlas.sparkImage, sparkTransforms, sparkRects, sparkColors, BlendMode.modulate, null, additivePaint);
  }
}
