import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../math3d.dart';
import '../palettes.dart';
import '../sprite_atlas.dart';
import '../tree_scene.dart';
import 'paint_math.dart';

void paintGarlandWire(Canvas canvas, TreeScene scene, ProjectFn project) {
  final path = Path();
  bool started = false;
  for (int i = 0; i < scene.wirePoints.length; i += 2) {
    final wp = scene.wirePoints[i];
    final w = scene.computeWind(wp.x, wp.y, wp.z, scene.wireFlex[i]);
    final p = project(wp.x + w.x, wp.y + w.y, wp.z + w.z);
    if (p == null) {
      started = false;
      continue;
    }
    if (!started) {
      path.moveTo(p.$1, p.$2);
      started = true;
    } else {
      path.lineTo(p.$1, p.$2);
    }
  }
  canvas.drawPath(
    path,
    Paint()
      ..color = const Color(0xFF0B140C).withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1,
  );
}

void flushSprigBatch(
  Canvas canvas,
  TreeScene scene,
  SpriteAtlas atlas,
  List<int> indices,
  ProjectFn project,
  LivePalette pal,
  double t,
  Paint frondPaint,
) {
  final n = indices.length;
  final pos = Float32List(n * 8);
  final uvs = Float32List(n * 8);
  final cols = Int32List(n * 4);
  final idx = Uint16List(n * 6);

  final texW = atlas.frondImage.width.toDouble();
  final texH = atlas.frondImage.height.toDouble();

  const double len = 0.37;
  const double halfW = 0.132;
  const double endHalfW = halfW * 0.82;

  int count = 0;
  for (final sIdx in indices) {
    final s = scene.sprigs[sIdx];
    final sc = s.scale;
    final flutter =
        math.sin(t * 3.8 + s.seed * 23.0 + 1.5) *
        0.016 *
        scene.breezeStrength *
        s.flex;
    final wind = scene.computeWind(s.pos.x, s.pos.y, s.pos.z, s.flex * 0.9);

    // Impulse tremble & flash
    double flash = 0.0;
    double pushX = 0.0, pushY = 0.0, pushZ = 0.0;
    for (int i = 0; i < TreeScene.maxImpulses; i++) {
      final age = t - scene.impulses[i * 4 + 3];
      if (age > 0.0 && age < 2.2) {
        final dx = s.pos.x - scene.impulses[i * 4];
        final dy = s.pos.y - scene.impulses[i * 4 + 1];
        final dz = s.pos.z - scene.impulses[i * 4 + 2];
        final dist = math.sqrt(dx * dx + dy * dy + dz * dz);
        if (dist < 1.35) {
          final wave =
              math.sin(age * 11.0 - dist * 6.0) *
              math.exp(-age * 2.4) *
              math.exp(-dist * 1.9);
          if (dist > 0.001) {
            pushX += (dx / dist) * wave * 0.065;
            pushY += (dy / dist) * wave * 0.065;
            pushZ += (dz / dist) * wave * 0.065;
          }
          final ring =
              math.exp(-math.pow(dist - age * 1.35, 2.0) * 9.0) *
              math.exp(-age * 1.3);
          flash += ring + math.exp(-dist * 2.5) * math.exp(-age * 2.2) * 0.8;
        }
      }
    }
    flash = math.min(flash, 1.8);

    final rx = s.pos.x + wind.x + pushX;
    final ry = s.pos.y + wind.y + pushY;
    final rz = s.pos.z + wind.z + pushZ;

    final tipX =
        rx +
        s.fwd.x * len * sc +
        s.rRot.x * flutter * sc +
        s.uRot.x * 0.036 * sc;
    final tipY =
        ry +
        s.fwd.y * len * sc +
        s.rRot.y * flutter * sc +
        s.uRot.y * 0.036 * sc;
    final tipZ =
        rz +
        s.fwd.z * len * sc +
        s.rRot.z * flutter * sc +
        s.uRot.z * 0.036 * sc;

    final p00 = project(
      rx - s.rRot.x * halfW * sc,
      ry - s.rRot.y * halfW * sc,
      rz - s.rRot.z * halfW * sc,
    );
    final p10 = project(
      rx + s.rRot.x * halfW * sc,
      ry + s.rRot.y * halfW * sc,
      rz + s.rRot.z * halfW * sc,
    );
    final p01 = project(
      tipX - s.rRot.x * endHalfW * sc,
      tipY - s.rRot.y * endHalfW * sc,
      tipZ - s.rRot.z * endHalfW * sc,
    );
    final p11 = project(
      tipX + s.rRot.x * endHalfW * sc,
      tipY + s.rRot.y * endHalfW * sc,
      tipZ + s.rRot.z * endHalfW * sc,
    );

    if (p00 == null || p10 == null || p01 == null || p11 == null) continue;

    final midX = (rx + tipX) * 0.5;
    final midY = (ry + tipY) * 0.5;
    final midZ = (rz + tipZ) * 0.5;

    final mixR = s.radialNorm;
    double baseR = 0.024 + (0.088 - 0.024) * (mixR * 0.88 + 0.12);
    double baseG = 0.052 + (0.148 - 0.052) * (mixR * 0.88 + 0.12);
    double baseB = 0.028 + (0.070 - 0.028) * (mixR * 0.88 + 0.12);

    final tipMix = (0.30 + mixR * 0.55).clamp(0.0, 1.0);
    baseR += (0.135 - baseR) * tipMix * 0.62;
    baseG += (0.195 - baseG) * tipMix * 0.62;
    baseB += (0.095 - baseB) * tipMix * 0.62;

    final hueVar = 0.90 + 0.20 * s.seed;
    baseR *= hueVar;
    baseG *= hueVar;
    baseB *= hueVar;

    final frostMask =
        smoothstep(0.52, 0.95, mixR) * smoothstep(0.05, 0.80, s.uRot.y.abs());
    final frostK = frostMask * pal.frostAmount * 0.72;
    baseR += (0.48 - baseR) * frostK;
    baseG += (0.56 - baseG) * frostK;
    baseB += (0.68 - baseB) * frostK;

    final coreAO = 0.22 + 0.78 * smoothstep(0.04, 0.80, mixR);
    final nDotL = ((s.uRot.dot(Vec3(0.45, 0.75, 0.48)) + 0.55) / 1.55).clamp(
      0.0,
      1.0,
    );

    final ang = math.atan2(midZ, midX);
    final spiralPos = midY * 3.15 + ang * 0.52;
    final lightBand = 0.5 + 0.5 * math.cos(spiralPos * 3.2);
    final lightDot = math
        .pow(0.5 + 0.5 * math.sin(ang * 7.0 + midY * 5.2), 2.0)
        .toDouble();

    double modePulse = 0.85 + 0.15 * math.sin(t * 2.1 + midY * 2.5 + ang * 2.0);
    if (scene.lightMode == 1) {
      modePulse =
          0.55 +
          0.65 * math.pow(0.5 + 0.5 * math.sin(midY * 2.4 + t * 2.4), 2.0);
    } else if (scene.lightMode == 2) {
      modePulse = 0.65 + 0.45 * math.sin(t * 1.15 - midY * 0.7);
    } else if (scene.lightMode == 3) {
      modePulse =
          0.55 +
          0.65 *
              math.pow(
                0.5 + 0.5 * math.sin(ang * 2.0 - midY * 3.8 + t * 3.0),
                2.0,
              );
    }

    final wR = pal.fairyA.r + (pal.fairyB.r - pal.fairyA.r) * lightDot;
    final wG = pal.fairyA.g + (pal.fairyB.g - pal.fairyA.g) * lightDot;
    final wB = pal.fairyA.b + (pal.fairyB.b - pal.fairyA.b) * lightDot;

    final crownGlow =
        math.exp(-math.pow(math.max(3.92 - midY, 0.0), 2.0) * 1.6) * 0.45;
    final cAge = t - scene.cascadeWave;
    double cSweep = 0.0;
    if (cAge > 0.0 && cAge < 3.4) {
      final waveY = 4.05 - cAge * 1.65;
      cSweep =
          math.exp(-math.pow(midY - waveY, 2.0) * 3.2) * math.exp(-cAge * 0.55);
    }

    final lightFactor =
        (0.35 + 0.58 * lightBand * lightDot) * modePulse * (0.40 + 0.60 * mixR);
    final flashBoost = flash * 0.55 + cSweep * 0.85;

    final studioKey = 0.36 + 0.82 * nDotL;
    final litR =
        baseR * coreAO * studioKey +
        baseR * wR * lightFactor +
        pal.fairyB.r * baseR * crownGlow * 1.45 +
        wR * flashBoost * (0.35 + 1.2 * baseR);
    final litG =
        baseG * coreAO * studioKey +
        baseG * wG * lightFactor +
        pal.fairyB.g * baseG * crownGlow * 1.45 +
        wG * flashBoost * (0.35 + 1.2 * baseG);
    final litB =
        baseB * coreAO * (studioKey * 0.96) +
        baseB * wB * lightFactor +
        pal.fairyB.b * baseB * crownGlow * 1.45 +
        wB * flashBoost * (0.35 + 1.2 * baseB);

    final col32 = Rgb(litR, litG, litB).toAcesColor().toARGB32();

    final halfWTex = texW * 0.5;
    final halfHTex = texH * 0.5;
    final u0 = (s.variant % 2) * halfWTex + 1.0;
    final u1 = u0 + halfWTex - 2.0;
    final v0 = (s.variant ~/ 2) * halfHTex + 1.0;
    final v1 = v0 + halfHTex - 2.0;

    final vBase = count * 4;
    final pOff = count * 8;
    pos[pOff] = p00.$1;
    pos[pOff + 1] = p00.$2;
    pos[pOff + 2] = p10.$1;
    pos[pOff + 3] = p10.$2;
    pos[pOff + 4] = p11.$1;
    pos[pOff + 5] = p11.$2;
    pos[pOff + 6] = p01.$1;
    pos[pOff + 7] = p01.$2;

    uvs[pOff] = u0;
    uvs[pOff + 1] = v1;
    uvs[pOff + 2] = u1;
    uvs[pOff + 3] = v1;
    uvs[pOff + 4] = u1;
    uvs[pOff + 5] = v0;
    uvs[pOff + 6] = u0;
    uvs[pOff + 7] = v0;

    cols[vBase] = col32;
    cols[vBase + 1] = col32;
    cols[vBase + 2] = col32;
    cols[vBase + 3] = col32;

    final iOff = count * 6;
    idx[iOff] = vBase;
    idx[iOff + 1] = vBase + 1;
    idx[iOff + 2] = vBase + 2;
    idx[iOff + 3] = vBase;
    idx[iOff + 4] = vBase + 2;
    idx[iOff + 5] = vBase + 3;
    count++;
  }

  if (count == 0) return;
  final vertices = ui.Vertices.raw(
    ui.VertexMode.triangles,
    Float32List.sublistView(pos, 0, count * 8),
    textureCoordinates: Float32List.sublistView(uvs, 0, count * 8),
    colors: Int32List.sublistView(cols, 0, count * 4),
    indices: Uint16List.sublistView(idx, 0, count * 6),
  );
  canvas.drawVertices(vertices, BlendMode.modulate, frondPaint);
}

void paintOrnament(
  Canvas canvas,
  double h,
  Ornament o,
  ProjectFn project,
  LivePalette pal,
  double t,
) {
  final scale = o.radius * (1.0 + o.hover * 0.09 + o.energy * 0.08);
  final pivotY = o.worldCenter.y + scale * 1.15;
  final sx = o.worldCenter.x + math.sin(o.swingZ) * scale * 1.15;
  final sy = pivotY - math.cos(o.swingX) * math.cos(o.swingZ) * scale * 1.15;
  final sz = o.worldCenter.z - math.sin(o.swingX) * scale * 1.15;

  final pCenter = project(sx, sy, sz);
  if (pCenter == null) return;

  const fovRad = 39.0 * math.pi / 180.0;
  final screenR = (scale * h) / (2.0 * pCenter.$3 * math.tan(fovRad * 0.5));
  if (screenR < 1.2) return;

  final baseCol = pal.ornaments[o.colorSlot];
  final center = Offset(pCenter.$1, pCenter.$2);
  final rect = Rect.fromCircle(center: center, radius: screenR);

  final capCenter = project(
    sx - math.sin(o.swingZ) * scale * 1.05,
    sy + math.cos(o.swingX) * scale * 1.05,
    sz + math.sin(o.swingX) * scale * 1.05,
  );
  if (capCenter != null) {
    final capW = screenR * 0.52;
    final capH = screenR * 0.28;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(capCenter.$1, capCenter.$2),
          width: capW,
          height: capH,
        ),
        Radius.circular(capW * 0.2),
      ),
      Paint()
        ..shader =
            const LinearGradient(
              colors: [Color(0xFF8C6B2D), Color(0xFFF3DCA3), Color(0xFF70531F)],
            ).createShader(
              Rect.fromCenter(
                center: Offset(capCenter.$1, capCenter.$2),
                width: capW,
                height: capH,
              ),
            ),
    );
  }

  final energyBoost = 1.0 + o.energy * 1.4 + o.hover * 0.45;
  final darkCol = Rgb(
    baseCol.r * 0.14,
    baseCol.g * 0.14,
    baseCol.b * 0.14,
  ).toAcesColor();
  final midCol = Rgb(
    baseCol.r * 0.65 * energyBoost,
    baseCol.g * 0.65 * energyBoost,
    baseCol.b * 0.65 * energyBoost,
  ).toAcesColor();
  final brightCol = Rgb(
    (baseCol.r * 1.25 + 0.18) * energyBoost,
    (baseCol.g * 1.25 + 0.18) * energyBoost,
    (baseCol.b * 1.25 + 0.18) * energyBoost,
  ).toAcesColor();

  final spherePaint = Paint()
    ..shader = RadialGradient(
      center: const Alignment(-0.32, -0.35),
      radius: 0.95,
      colors: [brightCol, midCol, darkCol],
      stops: const [0.0, 0.48, 1.0],
    ).createShader(rect);
  canvas.drawCircle(center, screenR, spherePaint);

  final specCenter = Offset(
    center.dx - screenR * 0.34,
    center.dy - screenR * 0.36,
  );
  final specR = o.finish == 0 ? screenR * 0.26 : screenR * 0.42;
  canvas.drawCircle(
    specCenter,
    specR,
    Paint()
      ..blendMode = BlendMode.plus
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: o.finish == 0 ? 0.88 : 0.48),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: specCenter, radius: specR)),
  );

  if (o.finish == 2 && screenR > 7.0) {
    final glitterPaint = Paint()..color = Colors.white.withValues(alpha: 0.65);
    for (int g = 0; g < 8; g++) {
      final ga = o.anchor.y * 5.0 + g * 2.39996 + t * 0.4;
      final gr =
          screenR *
          (0.25 + 0.52 * fract(math.sin(g * 31.7 + o.anchor.x * 17.0) * 913.1));
      final gx = center.dx + math.cos(ga) * gr;
      final gy = center.dy + math.sin(ga) * gr;
      canvas.drawCircle(
        Offset(gx, gy),
        math.max(0.8, screenR * 0.045),
        glitterPaint,
      );
    }
  }

  if (o.hover > 0.02 || o.energy > 0.02) {
    final rimAlpha = (o.hover * 0.55 + o.energy * 0.85).clamp(0.0, 1.0);
    canvas.drawCircle(
      center,
      screenR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, screenR * 0.14)
        ..blendMode = BlendMode.plus
        ..color = pal.fairyB.toAdditiveColor(rimAlpha),
    );
  }
}
