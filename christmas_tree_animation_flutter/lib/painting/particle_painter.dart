import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../palettes.dart';
import '../sprite_atlas.dart';
import '../tree_scene.dart';
import 'paint_math.dart';

void paintFairyLights(
  Canvas canvas,
  TreeScene scene,
  SpriteAtlas atlas,
  ProjectFn project,
  LivePalette pal,
  double t,
  Paint additivePaint,
) {
  final bulbs = scene.fairyBulbs;
  final imgSize = atlas.fairyGlowImage.width.toDouble();
  final srcRect = Rect.fromLTWH(0, 0, imgSize, imgSize);

  final transforms = <RSTransform>[];
  final rects = <Rect>[];
  final colors = <Color>[];

  final cAge = t - scene.cascadeWave;
  final hasCascade = cAge > 0.0 && cAge < 3.5;
  final wy = 4.05 - cAge * 1.65;

  for (final b in bulbs) {
    final wind = scene.computeWind(b.pos.x, b.pos.y, b.pos.z, b.flex);
    final px = b.pos.x + wind.x;
    final py = b.pos.y + wind.y;
    final pz = b.pos.z + wind.z;

    final p = project(px, py, pz);
    if (p == null) continue;

    double imp = 0.0;
    for (int i = 0; i < TreeScene.maxImpulses; i++) {
      final age = t - scene.impulses[i * 4 + 3];
      if (age > 0.0 && age < 2.4) {
        final dx = px - scene.impulses[i * 4];
        final dy = py - scene.impulses[i * 4 + 1];
        final dz = pz - scene.impulses[i * 4 + 2];
        final d = math.sqrt(dx * dx + dy * dy + dz * dz);
        final ring =
            math.exp(-math.pow(d - age * 1.4, 2.0) * 8.0) *
            math.exp(-age * 1.1);
        imp += ring * 1.4 + math.exp(-d * 2.6) * math.exp(-age * 1.8) * 1.2;
      }
    }

    double cBoost = 0.0;
    if (hasCascade) {
      cBoost =
          math.exp(-math.pow(py - wy, 2.0) * 4.5) *
          math.exp(-cAge * 0.45) *
          1.6;
    }

    final ph = b.phase;
    double pulse = 1.0;
    if (scene.lightMode == 0) {
      final t1 = 0.5 + 0.5 * math.sin(t * (2.4 + fract(ph) * 2.2) + ph * 6.283);
      final t2 = math
          .pow(0.5 + 0.5 * math.sin(t * 5.7 + ph * 19.3), 6.0)
          .toDouble();
      pulse = 0.55 + 0.55 * t1 + 0.75 * t2;
    } else if (scene.lightMode == 1) {
      final wv = 0.5 + 0.5 * math.sin(py * 2.8 + t * 2.6);
      pulse =
          0.35 +
          1.25 * math.pow(wv, 2.4) +
          0.25 * math.sin(t * 4.0 + ph * 12.0);
    } else if (scene.lightMode == 2) {
      final br = smoothstep(
        0.0,
        1.0,
        0.5 + 0.5 * math.sin(t * 1.25 - py * 0.55),
      );
      pulse = 0.42 + 0.92 * br;
    } else {
      final ang = math.atan2(pz, px);
      final sp = 0.5 + 0.5 * math.sin(ang * 2.0 - py * 4.2 + t * 3.4);
      pulse = 0.32 + 1.35 * math.pow(sp, 3.0);
    }

    final intensity = pulse + imp + cBoost;
    final baseRgb = b.colorSlot == 0
        ? pal.fairyA
        : (b.colorSlot == 1 ? pal.fairyB : pal.fairyC);

    final ptSize =
        ((b.size * (0.85 + 0.28 * math.min(intensity, 2.0)) * 52.0) /
                math.max(p.$3, 1.0))
            .clamp(3.5, 28.0);
    final sc = ptSize / imgSize;

    transforms.add(
      RSTransform.fromComponents(
        rotation: 0.0,
        scale: sc,
        anchorX: imgSize * 0.5,
        anchorY: imgSize * 0.5,
        translateX: p.$1,
        translateY: p.$2,
      ),
    );
    rects.add(srcRect);
    colors.add(baseRgb.toAdditiveColor((intensity * 0.48).clamp(0.12, 0.95)));
  }

  if (transforms.isNotEmpty) {
    canvas.drawAtlas(
      atlas.fairyGlowImage,
      transforms,
      rects,
      colors,
      BlendMode.modulate,
      null,
      additivePaint,
    );
  }
}

void paintSparkles(
  Canvas canvas,
  TreeScene scene,
  SpriteAtlas atlas,
  ProjectFn project,
  double t,
  Paint additivePaint,
) {
  final imgSize = atlas.sparkleImage.width.toDouble();
  final srcRect = Rect.fromLTWH(0, 0, imgSize, imgSize);
  final transforms = <RSTransform>[];
  final rects = <Rect>[];
  final colors = <Color>[];

  for (final s in scene.sparkles) {
    if (!s.alive) continue;
    final p = project(s.x, s.y, s.z);
    if (p == null) continue;

    final u = s.age / s.life;
    final tw = 0.62 + 0.38 * math.sin(t * 14.0 + s.phase);
    final alpha =
        (math.sin(math.min(1.0, u * 4.5) * math.pi * 0.5) *
                math.pow(1.0 - u, 1.5) *
                tw)
            .clamp(0.0, 1.0);
    if (alpha <= 0.01) continue;

    final sz = s.size * (0.45 + 0.75 * math.sin(u * math.pi));
    final ptSize = ((sz * 170.0) / math.max(p.$3, 0.8)).clamp(2.0, 76.0);

    transforms.add(
      RSTransform.fromComponents(
        rotation: s.rot,
        scale: ptSize / imgSize,
        anchorX: imgSize * 0.5,
        anchorY: imgSize * 0.5,
        translateX: p.$1,
        translateY: p.$2,
      ),
    );
    rects.add(srcRect);
    colors.add(
      Color.fromRGBO(
        ((s.r * alpha).clamp(0.0, 1.0) * 255).round(),
        ((s.g * alpha).clamp(0.0, 1.0) * 255).round(),
        ((s.b * alpha).clamp(0.0, 1.0) * 255).round(),
        1.0,
      ),
    );
  }

  if (transforms.isNotEmpty) {
    canvas.drawAtlas(
      atlas.sparkleImage,
      transforms,
      rects,
      colors,
      BlendMode.modulate,
      null,
      additivePaint,
    );
  }
}

void paintSnow(
  Canvas canvas,
  TreeScene scene,
  SpriteAtlas atlas,
  ProjectFn project,
  LivePalette pal,
  double t,
  Paint additivePaint,
) {
  final imgSize = atlas.snowImage.width.toDouble();
  final srcRect = Rect.fromLTWH(0, 0, imgSize, imgSize);
  final transforms = <RSTransform>[];
  final rects = <Rect>[];
  final colors = <Color>[];

  for (final s in scene.snowParticles) {
    final y = ((s.y - t * s.speed) % 5.8 + 5.8) % 5.8 - 0.15;
    final driftX =
        math.sin(t * 0.55 + s.phase * 6.283 + y * 0.6) *
        (0.28 + 0.32 * scene.breezeStrength);
    final driftZ =
        math.cos(t * 0.48 + s.phase * 4.712 + y * 0.5) *
        (0.28 + 0.25 * scene.breezeStrength);
    final px = s.x + driftX;
    final pz = s.z + driftZ;

    final p = project(px, y, pz);
    if (p == null) continue;

    final fadeY = smoothstep(-0.1, 0.5, y) * smoothstep(5.6, 4.5, y);
    final alpha =
        fadeY *
        (0.34 + 0.32 * (0.5 + 0.5 * math.sin(t * 1.8 + s.phase * 20.0)));
    if (alpha <= 0.01) continue;

    final distTreeSq = px * px + pz * pz;
    final warmMix =
        math.exp(-distTreeSq * 0.22) * smoothstep(4.2, 0.6, y) * 0.72;
    final tr = 0.76 + (pal.fairyA.r * 0.55 + 0.45 - 0.76) * warmMix;
    final tg = 0.86 + (pal.fairyA.g * 0.55 + 0.43 - 0.86) * warmMix;
    final tb = 0.98 + (pal.fairyA.b * 0.55 + 0.40 - 0.98) * warmMix;

    final ptSize = ((s.size * 75.0) / math.max(p.$3, 1.0)).clamp(2.0, 22.0);
    transforms.add(
      RSTransform.fromComponents(
        rotation: 0.0,
        scale: ptSize / imgSize,
        anchorX: imgSize * 0.5,
        anchorY: imgSize * 0.5,
        translateX: p.$1,
        translateY: p.$2,
      ),
    );
    rects.add(srcRect);
    colors.add(
      Color.fromRGBO(
        ((tr * alpha).clamp(0.0, 1.0) * 255).round(),
        ((tg * alpha).clamp(0.0, 1.0) * 255).round(),
        ((tb * alpha).clamp(0.0, 1.0) * 255).round(),
        1.0,
      ),
    );
  }

  if (transforms.isNotEmpty) {
    canvas.drawAtlas(
      atlas.snowImage,
      transforms,
      rects,
      colors,
      BlendMode.modulate,
      null,
      additivePaint,
    );
  }
}
