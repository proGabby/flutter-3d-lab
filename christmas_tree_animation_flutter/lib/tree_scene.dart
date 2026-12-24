import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show VoidCallback;

import 'chime_audio.dart';
import 'math3d.dart';
import 'palettes.dart';
import 'scene/scene_models.dart';
import 'scene/scene_raycaster.dart';
import 'scene/tree_geometry_builder.dart' as geom;

export 'scene/scene_models.dart';

class TreeScene {
  static const int maxImpulses = 8;
  static const int maxSparkles = 1600;

  final Mulberry32 rng = Mulberry32(20261225);
  final math.Random _rand = math.Random();
  final ChimeAudio audio;

  // UI & Camera state
  int targetPaletteIdx = 0;
  int lightMode = 0; // 0 Twinkle, 1 Cascade, 2 Breathe, 3 Spiral
  bool snowEnabled = true;
  bool breezeEnabled = true;
  double breezeStrength = 1.0;
  bool autoOrbit = true;
  bool hintDismissed = false;

  double camYaw = 0.38;
  double camPitch = 0.13;
  double camDist = 7.85;
  double targetYaw = 0.38;
  double targetPitch = 0.13;
  double targetDist = 7.85;
  final double camTargetY = 1.88;

  double starEnergy = 0.0;
  double cascadeWave = -10.0;
  double time = 0.0;

  final LivePalette livePal = LivePalette.from(kPalettes[0]);

  // Touch impulses (x, y, z, startTime)
  final Float64List impulses = Float64List(maxImpulses * 4);
  int _impulseCursor = 0;

  // Hover state
  int hoveredOrnament = -1;
  int hoveredGift = -1;
  bool hoveredStar = false;

  // Camera matrices cached per frame for raycasting
  Mat4 lastViewProj = Mat4.identity();
  Mat4 lastInvViewProj = Mat4.identity();
  Vec3 lastCamPos = Vec3(0, 2, 6);

  // Scene objects
  late final List<SolidTri> staticStageTris;
  late final List<GiftBox> gifts;
  late final List<SolidTri> starTris;
  late final List<SprigInstance> sprigs;
  late final List<Vec3> wirePoints;
  late final List<double> wireFlex;
  late final List<FairyBulb> fairyBulbs;
  late final List<Ornament> ornaments;
  late final List<SnowParticle> snowParticles;
  final List<SparkleParticle> sparkles = List.generate(
    maxSparkles,
    (_) => SparkleParticle(),
  );
  int _sparkleCursor = 0;

  double _ambientSparkleTimer = 0.0;
  final List<Timer> _pendingTimers = [];

  VoidCallback? onHintDismissed;

  TreeScene(this.audio) {
    for (int i = 0; i < maxImpulses; i++) {
      impulses[i * 4 + 3] = -99.0;
    }
    staticStageTris = geom.buildStaticStage();
    gifts = geom.buildGifts();
    starTris = geom.buildStar();
    sprigs = geom.buildFoliage(rng);
    final garland = geom.buildFairyGarland(rng);
    wirePoints = garland.wirePoints;
    wireFlex = garland.wireFlex;
    fairyBulbs = garland.fairyBulbs;
    ornaments = geom.buildOrnaments(rng);
    snowParticles = geom.buildSnow(rng);

    // Gentle welcome shimmer on load
    _pendingTimers.add(
      Timer(const Duration(milliseconds: 350), () {
        spawnSparkleBurst(
          0,
          3.96,
          0,
          livePal.starColor,
          count: 48,
          speedScale: 0.95,
        );
      }),
    );
  }

  static double treeRadiusAt(double y) => geom.treeRadiusAt(y);

  Vec3 computeWind(double x, double y, double z, double flex) {
    final w = breezeStrength * flex;
    final t = time;
    final sx =
        math.sin(t * 1.15 + y * 1.35 + z * 0.9) * 0.042 +
        math.sin(t * 2.65 + x * 2.4 + y * 2.1) * 0.011;
    final sz =
        math.cos(t * 0.95 + y * 1.15 + x * 0.85) * 0.036 +
        math.cos(t * 2.35 + z * 2.2 - y * 1.8) * 0.010;
    final sy = math.sin(t * 1.7 + x * 1.9 + z * 1.9) * 0.008;
    return Vec3(sx * w, sy * w, sz * w);
  }

  void pushImpulse(double x, double y, double z) {
    final idx = _impulseCursor;
    _impulseCursor = (_impulseCursor + 1) % maxImpulses;
    impulses[idx * 4] = x;
    impulses[idx * 4 + 1] = y;
    impulses[idx * 4 + 2] = z;
    impulses[idx * 4 + 3] = time;
  }

  void spawnSparkleBurst(
    double cx,
    double cy,
    double cz,
    Rgb baseColor, {
    int count = 55,
    double speedScale = 1.0,
  }) {
    for (int i = 0; i < count; i++) {
      final s = sparkles[_sparkleCursor];
      _sparkleCursor = (_sparkleCursor + 1) % maxSparkles;
      final theta = _rand.nextDouble() * math.pi * 2;
      final phi = math.acos(2 * _rand.nextDouble() - 1);
      final spd = (0.35 + math.pow(_rand.nextDouble(), 0.7) * 1.35) * speedScale;
      final sp = math.sin(phi);
      s.alive = true;
      s.x = cx + (_rand.nextDouble() - 0.5) * 0.06;
      s.y = cy + (_rand.nextDouble() - 0.5) * 0.06;
      s.z = cz + (_rand.nextDouble() - 0.5) * 0.06;
      s.vx = math.cos(theta) * sp * spd;
      s.vy = math.cos(phi) * spd + 0.35 * speedScale;
      s.vz = math.sin(theta) * sp * spd;

      final m = _rand.nextDouble();
      if (m < 0.42) {
        s.r = math.min(1.0, baseColor.r * 1.15 + 0.25);
        s.g = math.min(1.0, baseColor.g * 1.15 + 0.25);
        s.b = math.min(1.0, baseColor.b * 1.15 + 0.25);
      } else if (m < 0.78) {
        s.r = 1.0;
        s.g = 0.88;
        s.b = 0.55;
      } else {
        s.r = 1.0;
        s.g = 0.99;
        s.b = 0.94;
      }
      s.size = 0.14 + _rand.nextDouble() * 0.28;
      s.age = 0.0;
      s.life = 0.75 + _rand.nextDouble() * 1.15;
      s.rot = _rand.nextDouble() * math.pi * 2;
      s.rotSpeed = (_rand.nextDouble() - 0.5) * 3.8;
      s.phase = _rand.nextDouble() * 20.0;
    }
  }

  void dismissHint() {
    if (!hintDismissed) {
      hintDismissed = true;
      onHintDismissed?.call();
    }
  }

  void selectPalette(int idx) {
    targetPaletteIdx = idx.clamp(0, kPalettes.length - 1);
    spawnSparkleBurst(
      0,
      2.3,
      0,
      kPalettes[targetPaletteIdx].fairyA,
      count: 36,
      speedScale: 1.15,
    );
    audio.playChime(6 + targetPaletteIdx, gainScale: 0.55);
  }

  void resetView() {
    targetYaw = 0.38;
    targetPitch = 0.13;
    targetDist = 7.85;
  }

  void update(double dt, bool isPointerDown) {
    time += dt;

    final tp = kPalettes[targetPaletteIdx];
    livePal.lerpTo(tp, math.min(1.0, dt * 4.5));

    final targetBreeze = breezeEnabled ? 1.0 : 0.08;
    breezeStrength += (targetBreeze - breezeStrength) * math.min(1.0, dt * 3.0);

    if (autoOrbit && !isPointerDown) {
      targetYaw += dt * 0.16;
    }
    final ck = math.min(1.0, dt * 7.5);
    camYaw += (targetYaw - camYaw) * ck;
    camPitch += (targetPitch - camPitch) * ck;
    camDist += (targetDist - camDist) * ck;

    starEnergy = math.max(0.0, starEnergy - dt * 0.65);

    for (int i = 0; i < ornaments.length; i++) {
      final o = ornaments[i];
      const double kSpring = 24.0;
      const double kDamp = 2.6;
      o.velX += (-kSpring * o.swingX - kDamp * o.velX) * dt;
      o.velZ += (-kSpring * o.swingZ - kDamp * o.velZ) * dt;
      o.swingX += o.velX * dt;
      o.swingZ += o.velZ * dt;

      o.energy = math.max(0.0, o.energy - dt * 0.52);
      final targetHover = (i == hoveredOrnament) ? 1.0 : 0.0;
      o.hover += (targetHover - o.hover) * math.min(1.0, dt * 12.0);

      final w = computeWind(o.anchor.x, o.anchor.y, o.anchor.z, o.flex);
      o.worldCenter.x = o.anchor.x + w.x;
      o.worldCenter.y = o.anchor.y + w.y;
      o.worldCenter.z = o.anchor.z + w.z;
    }

    for (final g in gifts) {
      if (g.bounce > 0 || g.bounceVel != 0) {
        g.bounceVel -= 14.0 * dt;
        g.bounce += g.bounceVel * dt;
        if (g.bounce <= 0) {
          g.bounce = 0;
          g.bounceVel = g.bounceVel.abs() > 0.35 ? -g.bounceVel * 0.38 : 0.0;
        }
      }
    }

    _ambientSparkleTimer += dt;
    if (_ambientSparkleTimer > 0.18) {
      _ambientSparkleTimer = 0.0;
      spawnSparkleBurst(
        (_rand.nextDouble() - 0.5) * 0.14,
        3.96 + (_rand.nextDouble() - 0.5) * 0.12,
        (_rand.nextDouble() - 0.5) * 0.14,
        livePal.starColor,
        count: 1,
        speedScale: 0.22,
      );
    }

    for (int i = 0; i < maxSparkles; i++) {
      final s = sparkles[i];
      if (!s.alive) continue;
      s.age += dt;
      if (s.age >= s.life) {
        s.alive = false;
        continue;
      }
      final drag = math.exp(-1.55 * dt);
      s.vx *= drag;
      s.vy = s.vy * drag - 0.42 * dt;
      s.vz *= drag;
      final swirl = 0.25 * dt;
      s.x += s.vx * dt + math.sin(time * 3.0 + s.phase) * swirl * 0.35;
      s.y += s.vy * dt;
      s.z += s.vz * dt + math.cos(time * 2.7 + s.phase) * swirl * 0.35;
      s.rot += s.rotSpeed * dt;
    }
  }

  PickHit? pickScene(
    double localX,
    double localY,
    double width,
    double height, {
    double generous = 1.0,
  }) {
    return pickScenePoint(
      localX: localX,
      localY: localY,
      width: width,
      height: height,
      invViewProj: lastInvViewProj,
      ornaments: ornaments,
      gifts: gifts,
      generous: generous,
    );
  }

  void handleTap(
    double localX,
    double localY,
    double width,
    double height, {
    bool isTouch = false,
  }) {
    final hit = pickScene(
      localX,
      localY,
      width,
      height,
      generous: isTouch ? 1.35 : 1.08,
    );
    if (hit == null) return;

    if (hit.type == 'ornament') {
      triggerOrnament(hit.index);
    } else if (hit.type == 'star') {
      triggerGrandCascade();
    } else if (hit.type == 'gift') {
      triggerGift(hit.index);
    } else if (hit.type == 'foliage') {
      spawnSparkleBurst(
        hit.point.x,
        hit.point.y,
        hit.point.z,
        livePal.fairyA,
        count: 32,
        speedScale: 0.72,
      );
      pushImpulse(hit.point.x, hit.point.y, hit.point.z);
      final nIdx = (((hit.point.y - 0.5) / 3.3) * ChimeAudio.chimeScale.length)
          .floor()
          .clamp(0, ChimeAudio.chimeScale.length - 1);
      audio.playChime(nIdx, gainScale: 0.52);
      dismissHint();
    }
  }

  void triggerOrnament(int index) {
    final o = ornaments[index];
    final col = livePal.ornaments[o.colorSlot];
    o.energy = 1.0;

    final kickAngle = math.atan2(
      o.worldCenter.z - lastCamPos.z,
      o.worldCenter.x - lastCamPos.x,
    );
    o.velX += math.sin(kickAngle) * 2.2 + (_rand.nextDouble() - 0.5) * 1.8;
    o.velZ += -math.cos(kickAngle) * 2.2 + (_rand.nextDouble() - 0.5) * 1.8;

    spawnSparkleBurst(
      o.worldCenter.x,
      o.worldCenter.y,
      o.worldCenter.z,
      col,
      count: 64,
      speedScale: 1.05,
    );
    pushImpulse(o.worldCenter.x, o.worldCenter.y, o.worldCenter.z);
    audio.playChime(o.noteIndex, gainScale: 1.0);

    for (int j = 0; j < ornaments.length; j++) {
      if (j == index) continue;
      final n = ornaments[j];
      final d = (n.worldCenter - o.worldCenter).length;
      if (d < 1.05) {
        final k = 1.0 - d / 1.05;
        n.energy = math.min(1.0, math.max(n.energy, k * 0.65));
        n.velX += (_rand.nextDouble() - 0.5) * k * 1.6;
        n.velZ += (_rand.nextDouble() - 0.5) * k * 1.6;
        if (k > 0.45) {
          spawnSparkleBurst(
            n.worldCenter.x,
            n.worldCenter.y,
            n.worldCenter.z,
            livePal.ornaments[n.colorSlot],
            count: 12,
            speedScale: 0.55,
          );
        }
      }
    }
    dismissHint();
  }

  void triggerGrandCascade() {
    starEnergy = 1.25;
    cascadeWave = time;
    spawnSparkleBurst(
      0,
      3.96,
      0,
      livePal.starColor,
      count: 110,
      speedScale: 1.45,
    );
    pushImpulse(0, 3.96, 0);
    audio.playCascadeArpeggio();

    for (final o in ornaments) {
      final delayMs = math.max(0, ((3.85 - o.anchor.y) * 420).round());
      _pendingTimers.add(
        Timer(Duration(milliseconds: delayMs), () {
          o.energy = math.max(o.energy, 0.88);
          o.velX += (_rand.nextDouble() - 0.5) * 2.4;
          o.velZ += (_rand.nextDouble() - 0.5) * 2.4;
          spawnSparkleBurst(
            o.worldCenter.x,
            o.worldCenter.y,
            o.worldCenter.z,
            livePal.ornaments[o.colorSlot],
            count: 14,
            speedScale: 0.72,
          );
        }),
      );
    }
    dismissHint();
  }

  void triggerGift(int index) {
    final g = gifts[index];
    g.bounceVel = 2.1;
    spawnSparkleBurst(
      g.x,
      g.sy + 0.08,
      g.z,
      g.ribColor,
      count: 42,
      speedScale: 0.88,
    );
    audio.playChime(g.noteIndex + 2, gainScale: 0.78);
    dismissHint();
  }

  void dispose() {
    for (final t in _pendingTimers) {
      t.cancel();
    }
    _pendingTimers.clear();
  }
}
