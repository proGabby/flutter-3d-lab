import 'dart:math' as math;

import '../math3d.dart';
import 'fireworks_models.dart';

List<Barge> buildBarges() {
  const xs = [-9.2, -4.6, 0.0, 4.6, 9.2];
  const shells = [
    FireworkType.willow,
    FireworkType.crackers,
    FireworkType.year2027,
    FireworkType.ring,
    FireworkType.crown,
  ];
  return List.generate(
    5,
    (i) => Barge(idx: i, x: xs[i], y: 0.62, z: -4.8, defaultShell: shells[i]),
  );
}

List<HarbourShip> buildShips() {
  return [
    HarbourShip(
      x: -11.0,
      z: -10.5,
      speed: 0.42,
      length: 2.8,
      width: 0.68,
      height: 0.34,
      phase: 0.4,
      isFerry: true,
    ),
    HarbourShip(
      x: 9.5,
      z: -13.8,
      speed: -0.34,
      length: 3.4,
      width: 0.80,
      height: 0.40,
      phase: 2.1,
      isFerry: false,
    ),
    HarbourShip(
      x: 2.0,
      z: -8.6,
      speed: 0.56,
      length: 1.7,
      width: 0.48,
      height: 0.24,
      phase: 4.0,
      isFerry: true,
    ),
  ];
}

List<BuildingBox> buildSkyline(Mulberry32 rng) {
  final buildings = <BuildingBox>[];

  // Hero skyline towers matching the harbour layout
  const heroTowers = [
    (x: 5.8, z: -22.5, w: 2.3, d: 2.3, h: 6.4, spire: 0.0),
    (x: 5.8, z: -22.5, w: 1.5, d: 1.5, h: 8.6, spire: 1.6),
    (x: -5.4, z: -23.0, w: 1.9, d: 1.9, h: 7.4, spire: 0.0),
    (x: -3.0, z: -24.0, w: 1.8, d: 1.8, h: 6.9, spire: 0.0),
    (x: 0.2, z: -23.5, w: 2.6, d: 2.0, h: 4.9, spire: 0.0),
    (x: 2.7, z: -21.5, w: 1.7, d: 1.7, h: 4.2, spire: 0.0),
    (x: -0.9, z: -20.8, w: 1.9, d: 1.5, h: 3.4, spire: 0.0),
    (x: 9.2, z: -21.8, w: 2.2, d: 2.0, h: 5.5, spire: 0.0),
    (x: 12.0, z: -23.2, w: 2.4, d: 2.2, h: 7.1, spire: 0.0),
    (x: 15.2, z: -22.0, w: 2.1, d: 1.8, h: 4.7, spire: 0.0),
    (x: 18.6, z: -24.2, w: 2.6, d: 2.2, h: 6.0, spire: 0.0),
    (x: 22.5, z: -23.0, w: 2.8, d: 2.0, h: 4.2, spire: 0.0),
    (x: -8.6, z: -21.5, w: 2.1, d: 1.9, h: 5.1, spire: 0.0),
    (x: -11.6, z: -23.2, w: 2.4, d: 2.1, h: 6.5, spire: 0.0),
    (x: -14.8, z: -22.0, w: 2.2, d: 2.0, h: 4.4, spire: 0.0),
    (x: -18.4, z: -24.0, w: 2.5, d: 2.0, h: 5.6, spire: 0.0),
    (x: -22.2, z: -23.0, w: 2.8, d: 2.2, h: 3.9, spire: 0.0),
  ];

  for (final t in heroTowers) {
    buildings.add(
      BuildingBox(
        x: t.x,
        z: t.z,
        width: t.w,
        depth: t.d,
        height: t.h,
        spireHeight: t.spire,
        shade: 0.75 + rng.next() * 0.35,
        windowCols: math.max(3, (t.w * 3.8).round()),
        windowRows: math.max(5, (t.h * 3.1).round()),
        seed: rng.next(),
        hasBeacon: t.h > 6.6 || t.spire > 0,
      ),
    );
  }

  // Background skyline silhouette row
  for (int i = 0; i < 24; i++) {
    final x = -25.0 + (i / 23.0) * 50.0 + (rng.next() - 0.5) * 1.4;
    final z = -26.5 - rng.next() * 6.5;
    final w = 1.6 + rng.next() * 1.6;
    final d = 1.5 + rng.next() * 1.4;
    final h = 2.0 + rng.next() * 4.2;
    buildings.add(
      BuildingBox(
        x: x,
        z: z,
        width: w,
        depth: d,
        height: h,
        spireHeight: 0.0,
        shade: 0.48 + rng.next() * 0.25,
        windowCols: math.max(3, (w * 3.4).round()),
        windowRows: math.max(4, (h * 2.8).round()),
        seed: rng.next(),
        hasBeacon: false,
      ),
    );
  }

  buildings.sort((a, b) => a.z.compareTo(b.z));
  return buildings;
}

List<SkyStar> buildSkyStars(Mulberry32 rng) {
  return List.generate(140, (_) {
    final x = (rng.next() - 0.5) * 46.0;
    final y = 2.2 + rng.next() * 16.0;
    final z = -34.0 - rng.next() * 14.0;
    return SkyStar(
      x,
      y,
      z,
      0.35 + rng.next() * 0.85,
      rng.next() * math.pi * 2,
    );
  });
}
