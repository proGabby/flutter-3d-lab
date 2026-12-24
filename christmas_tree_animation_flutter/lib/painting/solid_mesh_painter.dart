import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../math3d.dart';
import '../palettes.dart';
import '../tree_scene.dart';
import 'paint_math.dart';

int _shadeSolidTri(
  SolidTri tri,
  Vec3 worldPos,
  Vec3 worldN,
  Vec3 camPos,
  LivePalette pal,
) {
  final v = (camPos - worldPos).normalized();
  final rough = tri.rough.clamp(0.08, 1.0);
  final metal = tri.metal.clamp(0.0, 1.0);

  final l1 = (Vec3(2.4, 4.2, 3.0) - worldPos).normalized();
  final l2 = (Vec3(-3.0, 2.5, -2.2) - worldPos).normalized();
  final lTree = (Vec3(0.0, 1.8, 0.0) - worldPos).normalized();

  final diff1 = math.max(0.0, worldN.dot(l1));
  final diff2 = math.max(0.0, worldN.dot(l2));
  final diffT = math.max(0.0, worldN.dot(lTree));

  final h1 = (l1 + v).normalized();
  final h2 = (l2 + v).normalized();
  final specPow = 96.0 + (8.0 - 96.0) * rough;
  final spec1 = math.pow(math.max(0.0, worldN.dot(h1)), specPow).toDouble();
  final spec2 = math.pow(math.max(0.0, worldN.dot(h2)), specPow).toDouble();
  final fresnel = math.pow(1.0 - math.max(0.0, worldN.dot(v)), 4.0).toDouble();

  final warm = pal.fairyA;
  const coolR = 0.42, coolG = 0.56, coolB = 0.78;
  final dScale = 1.0 - metal * 0.82;

  double r =
      tri.color.r *
      dScale *
      (0.10 + warm.r * (diff1 * 0.72 + diffT * 0.45) + coolR * diff2 * 0.38);
  double g =
      tri.color.g *
      dScale *
      (0.11 + warm.g * (diff1 * 0.72 + diffT * 0.45) + coolG * diff2 * 0.38);
  double b =
      tri.color.b *
      dScale *
      (0.13 + warm.b * (diff1 * 0.72 + diffT * 0.45) + coolB * diff2 * 0.38);

  final sr = 0.08 + (tri.color.r - 0.08) * metal;
  final sg = 0.08 + (tri.color.g - 0.08) * metal;
  final sb = 0.08 + (tri.color.b - 0.08) * metal;

  r += sr * (warm.r * spec1 * (1.4 - rough) + coolR * spec2 * 0.55);
  g += sg * (warm.g * spec1 * (1.4 - rough) + coolG * spec2 * 0.55);
  b += sb * (warm.b * spec1 * (1.4 - rough) + coolB * spec2 * 0.55);

  final fScale = fresnel * (0.08 + (0.45 - 0.08) * metal);
  r += (warm.r * 0.65 + coolR * 0.35) * fScale;
  g += (warm.g * 0.65 + coolG * 0.35) * fScale;
  b += (warm.b * 0.65 + coolB * 0.35) * fScale;

  final contact = 0.65 + 0.35 * smoothstep(0.0, 0.18, worldPos.y);
  return Rgb(r * contact, g * contact, b * contact).toAcesColor().toARGB32();
}

void paintStaticAndGifts(
  Canvas canvas,
  TreeScene scene,
  ProjectFn project,
  Vec3 camPos,
  LivePalette pal,
  Paint solidPaint,
) {
  final tris = <SolidDepthTri>[];

  // Static stage (planter + trunk)
  for (final tri in scene.staticStageTris) {
    final p0 = project(tri.p0.x, tri.p0.y, tri.p0.z);
    final p1 = project(tri.p1.x, tri.p1.y, tri.p1.z);
    final p2 = project(tri.p2.x, tri.p2.y, tri.p2.z);
    if (p0 == null || p1 == null || p2 == null) continue;
    final cross2d =
        (p1.$1 - p0.$1) * (p2.$2 - p0.$2) - (p1.$2 - p0.$2) * (p2.$1 - p0.$1);
    if (cross2d > 0) continue;
    final cx = (tri.p0.x + tri.p1.x + tri.p2.x) / 3.0;
    final cy = (tri.p0.y + tri.p1.y + tri.p2.y) / 3.0;
    final cz = (tri.p0.z + tri.p1.z + tri.p2.z) / 3.0;
    final col = _shadeSolidTri(tri, Vec3(cx, cy, cz), tri.normal, camPos, pal);
    tris.add(
      SolidDepthTri(
        (p0.$3 + p1.$3 + p2.$3) / 3.0,
        p0.$1,
        p0.$2,
        p1.$1,
        p1.$2,
        p2.$1,
        p2.$2,
        col,
      ),
    );
  }

  // Gift boxes
  for (final g in scene.gifts) {
    final cy = math.cos(g.yaw);
    final sy = math.sin(g.yaw);
    Vec3 xform(Vec3 p) => Vec3(
      g.x + p.x * cy - p.z * sy,
      g.bounce + p.y,
      g.z + p.x * sy + p.z * cy,
    );
    Vec3 xformN(Vec3 n) => Vec3(n.x * cy - n.z * sy, n.y, n.x * sy + n.z * cy);

    for (final tri in g.localTris) {
      final w0 = xform(tri.p0);
      final w1 = xform(tri.p1);
      final w2 = xform(tri.p2);
      final p0 = project(w0.x, w0.y, w0.z);
      final p1 = project(w1.x, w1.y, w1.z);
      final p2 = project(w2.x, w2.y, w2.z);
      if (p0 == null || p1 == null || p2 == null) continue;
      final cross2d =
          (p1.$1 - p0.$1) * (p2.$2 - p0.$2) - (p1.$2 - p0.$2) * (p2.$1 - p0.$1);
      if (cross2d > 0) continue;
      final center = Vec3(
        (w0.x + w1.x + w2.x) / 3.0,
        (w0.y + w1.y + w2.y) / 3.0,
        (w0.z + w1.z + w2.z) / 3.0,
      );
      final wn = xformN(tri.normal);
      final col = _shadeSolidTri(tri, center, wn, camPos, pal);
      tris.add(
        SolidDepthTri(
          (p0.$3 + p1.$3 + p2.$3) / 3.0,
          p0.$1,
          p0.$2,
          p1.$1,
          p1.$2,
          p2.$1,
          p2.$2,
          col,
        ),
      );
    }
  }

  drawSortedSolidTris(canvas, tris, solidPaint);
}

void paintStarTopper(
  Canvas canvas,
  TreeScene scene,
  ProjectFn project,
  LivePalette pal,
  double t,
  double starY,
  Paint solidPaint,
) {
  final starYaw = t * 0.42;
  final sc = math.cos(starYaw);
  final ss = math.sin(starYaw);
  final sScale =
      1.0 + (scene.hoveredStar ? 0.12 : 0.0) + scene.starEnergy * 0.16;
  final boost = scene.starEnergy + (scene.hoveredStar ? 0.45 : 0.0);
  final pulse = 0.92 + 0.08 * math.sin(t * 2.6);

  final tris = <SolidDepthTri>[];
  for (final tri in scene.starTris) {
    Vec3 xf(Vec3 p) => Vec3(
      (p.x * sc - p.z * ss) * sScale,
      p.y * sScale + starY,
      (p.x * ss + p.z * sc) * sScale,
    );
    final w0 = xf(tri.p0);
    final w1 = xf(tri.p1);
    final w2 = xf(tri.p2);
    final p0 = project(w0.x, w0.y, w0.z);
    final p1 = project(w1.x, w1.y, w1.z);
    final p2 = project(w2.x, w2.y, w2.z);
    if (p0 == null || p1 == null || p2 == null) continue;

    final wn = Vec3(
      tri.normal.x * sc - tri.normal.z * ss,
      tri.normal.y,
      tri.normal.x * ss + tri.normal.z * sc,
    ).normalized();
    final facet = 0.55 + 0.45 * wn.dot(Vec3(0.4, 0.85, 0.5).normalized()).abs();
    final intensity = (1.25 + boost * 1.8) * facet * pulse;
    final col = Rgb(
      pal.starColor.r * intensity + math.pow(facet, 6.0) * 0.75,
      pal.starColor.g * intensity + math.pow(facet, 6.0) * 0.72,
      pal.starColor.b * intensity + math.pow(facet, 6.0) * 0.65,
    ).toAcesColor().toARGB32();

    tris.add(
      SolidDepthTri(
        (p0.$3 + p1.$3 + p2.$3) / 3.0,
        p0.$1,
        p0.$2,
        p1.$1,
        p1.$2,
        p2.$1,
        p2.$2,
        col,
      ),
    );
  }

  drawSortedSolidTris(canvas, tris, solidPaint);
}
