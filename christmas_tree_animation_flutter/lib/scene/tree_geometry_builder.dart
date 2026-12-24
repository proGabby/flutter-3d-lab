import 'dart:math' as math;

import '../chime_audio.dart';
import '../math3d.dart';
import '../palettes.dart';
import 'scene_models.dart';
import 'solid_mesh_builder.dart';

double treeRadiusAt(double y) {
  final t = ((y - 0.50) / 3.32).clamp(0.0, 1.0);
  return 1.38 * math.pow(1.0 - t, 0.92) * (1.0 + 0.08 * math.sin(t * math.pi));
}

List<SolidTri> buildStaticStage() {
  final mb = SolidMeshBuilder();
  // Modern matte obsidian fluted planter
  mb.addCylinder(
    0,
    0.0,
    0,
    0.40,
    0.47,
    0.44,
    32,
    Rgb(0.09, 0.095, 0.11),
    0.58,
    0.12,
    fluted: true,
  );
  // Brushed warm-brass rim collar & base ring (cleanly outside fluted planter)
  mb.addCylinder(
    0,
    0.435,
    0,
    0.484,
    0.488,
    0.042,
    32,
    Rgb(0.80, 0.64, 0.34),
    0.28,
    0.88,
  );
  mb.addCylinder(
    0,
    0.0,
    0,
    0.416,
    0.416,
    0.032,
    32,
    Rgb(0.76, 0.60, 0.32),
    0.32,
    0.85,
  );
  // Dark pine soil / velvet collar inside planter
  mb.addCylinder(
    0,
    0.45,
    0,
    0.44,
    0.44,
    0.015,
    20,
    Rgb(0.06, 0.05, 0.045),
    0.95,
    0.0,
  );
  // Natural dark bark trunk tapering realistically inside the foliage core
  mb.addCylinder(
    0,
    0.42,
    0,
    0.115,
    0.058,
    1.35,
    14,
    Rgb(0.075, 0.048, 0.032),
    0.94,
    0.0,
  );
  mb.addCylinder(
    0,
    1.75,
    0,
    0.058,
    0.014,
    1.98,
    10,
    Rgb(0.068, 0.044, 0.028),
    0.94,
    0.0,
  );
  return mb.tris;
}

List<GiftBox> buildGifts() {
  final configs = [
    (
      x: 0.78,
      z: 0.54,
      sx: 0.44,
      sy: 0.34,
      sz: 0.40,
      yaw: 0.34,
      box: Rgb(0.88, 0.84, 0.76),
      rib: Rgb(0.78, 0.60, 0.28),
      rough: 0.72,
    ),
    (
      x: -0.74,
      z: 0.62,
      sx: 0.52,
      sy: 0.28,
      sz: 0.42,
      yaw: -0.42,
      box: Rgb(0.12, 0.24, 0.19),
      rib: Rgb(0.86, 0.70, 0.36),
      rough: 0.68,
    ),
    (
      x: 0.22,
      z: 0.88,
      sx: 0.34,
      sy: 0.24,
      sz: 0.32,
      yaw: 0.18,
      box: Rgb(0.54, 0.10, 0.13),
      rib: Rgb(0.90, 0.76, 0.44),
      rough: 0.55,
    ),
    (
      x: -0.84,
      z: -0.44,
      sx: 0.46,
      sy: 0.38,
      sz: 0.44,
      yaw: 0.65,
      box: Rgb(0.17, 0.18, 0.22),
      rib: Rgb(0.82, 0.68, 0.40),
      rough: 0.64,
    ),
    (
      x: 0.86,
      z: -0.36,
      sx: 0.40,
      sy: 0.26,
      sz: 0.46,
      yaw: -0.58,
      box: Rgb(0.76, 0.62, 0.44),
      rib: Rgb(0.94, 0.90, 0.82),
      rough: 0.48,
    ),
    (
      x: -0.18,
      z: -0.86,
      sx: 0.48,
      sy: 0.32,
      sz: 0.36,
      yaw: 0.24,
      box: Rgb(0.46, 0.14, 0.16),
      rib: Rgb(0.84, 0.70, 0.38),
      rough: 0.60,
    ),
  ];

  return List.generate(configs.length, (idx) {
    final g = configs[idx];
    final mb = SolidMeshBuilder();
    mb.addBox(0, g.sy * 0.5, 0, g.sx, g.sy, g.sz, 0, g.box, g.rough, 0.05);
    final lidCol = Rgb(g.box.r * 1.04, g.box.g * 1.04, g.box.b * 1.04);
    mb.addBox(
      0,
      g.sy - 0.03,
      0,
      g.sx + 0.022,
      0.065,
      g.sz + 0.022,
      0,
      lidCol,
      g.rough * 0.92,
      0.06,
    );
    const rw = 0.055;
    mb.addBox(
      0,
      g.sy * 0.5 + 0.004,
      0,
      rw,
      g.sy + 0.012,
      g.sz + 0.028,
      0,
      g.rib,
      0.28,
      0.68,
    );
    mb.addBox(
      0,
      g.sy * 0.5 + 0.004,
      0,
      g.sx + 0.028,
      g.sy + 0.012,
      rw,
      0,
      g.rib,
      0.28,
      0.68,
    );
    mb.addBox(
      0.052,
      g.sy + 0.036,
      0,
      0.10,
      0.048,
      0.042,
      0.35,
      g.rib,
      0.26,
      0.72,
    );
    mb.addBox(
      -0.052,
      g.sy + 0.036,
      0,
      0.10,
      0.048,
      0.042,
      -0.35,
      g.rib,
      0.26,
      0.72,
    );
    mb.addBox(0, g.sy + 0.028, 0, 0.046, 0.046, 0.046, 0.4, g.rib, 0.24, 0.76);

    return GiftBox(
      x: g.x,
      z: g.z,
      sx: g.sx,
      sy: g.sy,
      sz: g.sz,
      yaw: g.yaw,
      boxColor: g.box,
      ribColor: g.rib,
      rough: g.rough,
      hitRadius: math.max(g.sx, math.max(g.sy, g.sz)) * 0.72,
      noteIndex: idx % 5,
      localTris: mb.tris,
    );
  });
}

List<SolidTri> buildStar() {
  final mb = SolidMeshBuilder();
  const int points = 8;
  const double depth = 0.058;
  final cFront = Vec3(0, 0, depth);
  final cBack = Vec3(0, 0, -depth);
  final col = Rgb(1.0, 0.90, 0.58);
  final ring = <Vec3>[];
  for (int i = 0; i < points * 2; i++) {
    final a = (i / (points * 2)) * math.pi * 2 + math.pi * 0.5;
    final isOuter = i % 2 == 0;
    final isPrimary = i % 4 == 0;
    final r = isOuter ? (isPrimary ? 0.255 : 0.175) : 0.072;
    ring.add(Vec3(math.cos(a) * r, math.sin(a) * r, 0));
  }
  for (int i = 0; i < ring.length; i++) {
    final a = ring[i];
    final b = ring[(i + 1) % ring.length];
    mb.addTri(cFront, a, b, col, 0.1, 2.0);
    mb.addTri(cBack, b, a, col, 0.1, 2.0);
  }
  return mb.tris;
}

List<SprigInstance> buildFoliage(Mulberry32 rng) {
  final sprigs = <SprigInstance>[];
  int variantCounter = 0;

  void pushSprig(
    double px,
    double py,
    double pz,
    double dx,
    double dy,
    double dz,
    double scale,
    double flex,
    double radialNorm,
    double heightNorm, [
    double? explicitRoll,
  ]) {
    final v = (variantCounter++) & 3;
    final roll = explicitRoll ?? (rng.next() * 0.75 - 0.375);
    sprigs.add(
      SprigInstance(
        pos: Vec3(px, py, pz),
        scale: scale,
        dir: Vec3(dx, dy, dz),
        roll: roll,
        flex: flex,
        radialNorm: radialNorm,
        seed: rng.next(),
        heightNorm: heightNorm,
        variant: v,
      ),
    );
  }

  const int tiers = 17;
  const double scaleBoost = 1.06;
  double goldenAngle = 0.3;

  for (int ti = 0; ti < tiers; ti++) {
    final hNorm = ti / (tiers - 1);
    final tierY = 0.52 + hNorm * 3.24;
    final tierR = treeRadiusAt(tierY);
    final branchCount = math.max(5, (11 - hNorm * 6.0).round());
    goldenAngle += 2.39996;

    for (int bi = 0; bi < branchCount; bi++) {
      final baseAngle =
          goldenAngle +
          (bi / branchCount) * math.pi * 2 +
          (rng.next() - 0.5) * 0.30;
      final bLen = tierR * (0.78 + rng.next() * 0.36);
      final yJitter = (rng.next() - 0.5) * 0.11;
      final droop = (1.0 - hNorm * 0.88) * 0.28;
      final ca = math.cos(baseAngle), sa = math.sin(baseAngle);

      final steps = math.max(3, (4.0 + bLen * 4.4).round());
      for (int si = 1; si <= steps; si++) {
        final s = si / steps;
        final r = 0.05 + s * bLen;
        final y =
            tierY +
            yJitter -
            droop * math.sin(s * math.pi * 0.85) +
            hNorm * 0.16 * s +
            math.pow(s, 3.0) * 0.08;
        final bx = ca * r;
        final bz = sa * r;

        final flex = math.pow(s, 1.35) * (0.35 + 0.65 * (1.0 - hNorm * 0.45));
        final sprigScale =
            (0.72 + (1.0 - hNorm) * 0.40) *
            (0.80 + rng.next() * 0.32) *
            (1.04 - s * 0.18) *
            scaleBoost;

        final fdx = ca + (rng.next() - 0.5) * 0.24;
        final fdy =
            (s > 0.72 ? 0.18 : -0.14 + hNorm * 0.32) +
            (rng.next() - 0.5) * 0.20;
        final fdz = sa + (rng.next() - 0.5) * 0.24;

        final baseRoll = (rng.next() - 0.5) * 0.45;
        pushSprig(
          bx,
          y,
          bz,
          fdx,
          fdy,
          fdz,
          sprigScale,
          flex,
          s,
          hNorm,
          baseRoll,
        );
        if (si % 2 == 1 || si == steps) {
          pushSprig(
            bx,
            y,
            bz,
            fdx,
            fdy,
            fdz,
            sprigScale * 0.92,
            flex,
            s,
            hNorm,
            baseRoll + 1.25,
          );
        }

        if (s > 0.24) {
          for (int side = -1; side <= 1; side += 2) {
            final spread = side * (0.46 + rng.next() * 0.38);
            final la = baseAngle + spread;
            final ldx = math.cos(la);
            final ldz = math.sin(la);
            final ldy = 0.04 + hNorm * 0.24 + (rng.next() - 0.5) * 0.24;
            final lScale = sprigScale * (0.74 + rng.next() * 0.24);
            pushSprig(
              bx + ldx * 0.04,
              y + (rng.next() - 0.5) * 0.03,
              bz + ldz * 0.04,
              ldx,
              ldy,
              ldz,
              lScale,
              flex * 1.08,
              math.min(1.0, s + 0.08),
              hNorm,
            );
          }
        }
      }
    }
  }

  // Inner-core spruce sprigs
  const int coreCount = 95;
  for (int i = 0; i < coreCount; i++) {
    final t = i / coreCount;
    final a = i * 2.39996 + rng.next() * 0.4;
    final y = 0.65 + t * 2.95;
    final r = 0.04 + rng.next() * (treeRadiusAt(y) * 0.24);
    pushSprig(
      math.cos(a) * r,
      y,
      math.sin(a) * r,
      math.cos(a),
      0.10 + t * 0.35 + (rng.next() - 0.5) * 0.25,
      math.sin(a),
      (0.62 + (1.0 - t) * 0.42) * scaleBoost,
      0.14,
      0.18,
      t,
    );
  }

  // Crown spire sprigs
  for (int i = 0; i < 38; i++) {
    final t = i / 38;
    final a = i * 2.39996;
    final y = 3.55 + t * 0.32;
    final r = (1.0 - t) * 0.14 + 0.02;
    pushSprig(
      math.cos(a) * r,
      y,
      math.sin(a) * r,
      math.cos(a) * 0.42,
      0.88,
      math.sin(a) * 0.42,
      0.50 * (1.0 - t * 0.42) * scaleBoost,
      0.22,
      0.8,
      1.0,
    );
  }

  return sprigs;
}

({List<Vec3> wirePoints, List<double> wireFlex, List<FairyBulb> fairyBulbs})
buildFairyGarland(Mulberry32 rng) {
  final wirePoints = <Vec3>[];
  final wireFlex = <double>[];
  final fairyBulbs = <FairyBulb>[];

  const double wraps = 6.25;
  const int wireSegs = 260;
  for (int i = 0; i <= wireSegs; i++) {
    final t = i / wireSegs;
    final y = 0.64 + t * 3.04;
    final ang = t * wraps * math.pi * 2;
    final swag = math.sin(ang * 4.0) * 0.045 * (1.0 - t * 0.6);
    final r = treeRadiusAt(y) * 0.94 + 0.03;
    final x = math.cos(ang) * r;
    final z = math.sin(ang) * r;
    final flex = 0.45 + 0.55 * (1.0 - t * 0.45);
    wirePoints.add(Vec3(x, y - swag.abs(), z));
    wireFlex.add(flex);

    if (i > 3 && i < wireSegs - 2 && i % 2 == 0) {
      final jitterR = 1.0 + (rng.next() - 0.45) * 0.08;
      fairyBulbs.add(
        FairyBulb(
          pos: Vec3(
            x * jitterR,
            y - swag.abs() + (rng.next() - 0.5) * 0.04,
            z * jitterR,
          ),
          phase: rng.next(),
          colorSlot: i % 3,
          flex: flex,
          size: 0.72 + rng.next() * 0.36,
        ),
      );
    }
  }

  for (int i = 0; i < 32; i++) {
    final t = rng.next() * 0.88;
    final y = 0.70 + t * 2.85;
    final ang = rng.next() * math.pi * 2;
    final r = treeRadiusAt(y) * (0.55 + rng.next() * 0.25);
    fairyBulbs.add(
      FairyBulb(
        pos: Vec3(math.cos(ang) * r, y, math.sin(ang) * r),
        phase: rng.next(),
        colorSlot: i % 3,
        flex: 0.35,
        size: 0.65 + rng.next() * 0.32,
      ),
    );
  }

  return (wirePoints: wirePoints, wireFlex: wireFlex, fairyBulbs: fairyBulbs);
}

List<Ornament> buildOrnaments(Mulberry32 rng) {
  final ornaments = <Ornament>[];
  const int total = 46;
  double angle = 0.25;
  for (int i = 0; i < total; i++) {
    final u = (i + 0.5) / total;
    final hNorm = 1.0 - math.sqrt(1.0 - u * 0.94);
    final y = 0.68 + hNorm * 2.86;
    angle += 2.3999632;
    final r = treeRadiusAt(y) * (0.80 + (rng.next() - 0.4) * 0.14) + 0.025;
    final ax = math.cos(angle) * r;
    final az = math.sin(angle) * r;
    final radius = (0.086 + (1.0 - hNorm) * 0.038) * (0.90 + rng.next() * 0.22);
    final flex = 0.45 + 0.55 * (1.0 - hNorm * 0.45);
    ornaments.add(
      Ornament(
        anchor: Vec3(ax, y, az),
        radius: radius,
        flex: flex,
        colorSlot: i % 6,
        finish: i % 3,
        noteIndex: math.min(
          ChimeAudio.chimeScale.length - 1,
          (hNorm * (ChimeAudio.chimeScale.length - 1)).floor(),
        ),
      ),
    );
  }
  return ornaments;
}

List<SnowParticle> buildSnow(Mulberry32 rng) {
  return List.generate(420, (_) {
    final rad = 0.6 + math.sqrt(rng.next()) * 4.8;
    final ang = rng.next() * math.pi * 2;
    return SnowParticle(
      math.cos(ang) * rad,
      rng.next() * 5.8,
      math.sin(ang) * rad,
      0.22 + rng.next() * 0.52,
      0.16 + rng.next() * 0.28,
      rng.next(),
    );
  });
}
