import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show VoidCallback;

import '../fireworks_audio.dart';
import '../math3d.dart';
import '../palettes.dart';
import 'fireworks_models.dart';
import 'skyline_builder.dart';

class FireworksScene {
  static const int maxStars = 2800;
  static const int maxSmoke = 130;

  final Mulberry32 rng = Mulberry32(20270101);
  final math.Random _rand = math.Random();
  final FireworksAudio audio;

  // UI & Camera state
  int targetPaletteIdx = 0;
  InteractMode interactMode = InteractMode.fire;
  bool autoShow = true;
  bool autoOrbit = false;
  bool hintDismissed = false;

  // Hold-to-charge state
  bool chargeActive = false;
  double chargeX = 0.0;
  double chargeY = 0.0;
  double chargeLevel = 0.0;
  DateTime _chargeStartTime = DateTime.now();
  double _chargeSparkTick = 0.0;
  bool _chargeSizzlePlayed = false;

  double camYaw = 0.0;
  double camPitch = -0.075;
  double camDist = 23.0;
  double targetYaw = 0.0;
  double targetPitch = -0.075;
  double targetDist = 23.0;
  final Vec3 targetPos = Vec3(0.0, 5.1, -6.2);

  double time = 0.0;
  double _autoTimer = 2.2;
  double _finaleUntil = -1.0;
  double _finaleTick = 0.0;

  final LivePalette livePal = LivePalette.from(kFireworkPalettes[0]);

  Mat4 lastInvViewProj = Mat4.identity();
  Vec3 lastCamPos = Vec3(0.0, 3.4, 16.8);

  late final List<Barge> barges;
  late final List<HarbourShip> ships;
  late final List<BuildingBox> buildings;
  late final List<SkyStar> skyStars;

  final List<BurningFuse> burningFuses = [];
  final List<CrackerChain> crackerChains = [];
  final List<Rocket> rockets = [];
  final List<BurstFlash> flashes = [];
  final List<Shockwave> shockwaves = [];

  final List<SparkParticle> stars = List.generate(maxStars, (_) => SparkParticle());
  int _starCursor = 0;

  final List<SmokePuff> smokes = List.generate(maxSmoke, (_) => SmokePuff());
  int _smokeCursor = 0;

  final List<Timer> _pendingTimers = [];
  VoidCallback? onHintDismissed;

  static const _digitGlyphs = <String, List<List<double>>>{
    '2': [
      [-0.42, 0.72], [-0.15, 0.95], [0.22, 0.95], [0.46, 0.72],
      [0.44, 0.36], [0.14, 0.02], [-0.20, -0.34], [-0.46, -0.78],
      [-0.46, -0.95], [-0.08, -0.95], [0.22, -0.95], [0.48, -0.95],
    ],
    '0': [
      [0.0, 0.96], [0.30, 0.84], [0.45, 0.48], [0.46, 0.0],
      [0.45, -0.48], [0.30, -0.84], [0.0, -0.96], [-0.30, -0.84],
      [-0.45, -0.48], [-0.46, 0.0], [-0.45, 0.48], [-0.30, 0.84],
    ],
    '7': [
      [-0.46, 0.95], [-0.14, 0.95], [0.18, 0.95], [0.48, 0.95],
      [0.32, 0.56], [0.16, 0.18], [0.02, -0.22], [-0.12, -0.60],
      [-0.24, -0.95],
    ],
  };

  FireworksScene(this.audio) {
    barges = buildBarges();
    ships = buildShips();
    buildings = buildSkyline(rng);
    skyStars = buildSkyStars(rng);

    // Opening 2027 salvo
    _pendingTimers.add(
      Timer(const Duration(milliseconds: 150), () {
        igniteMortarFuse(0, -6.2, 9.8, -6.4, FireworkType.willow, scale: 1.12, fuseDur: 0.34);
        igniteMortarFuse(4, 6.2, 10.2, -6.4, FireworkType.chrysanthemum, scale: 1.10, fuseDur: 0.38);
      }),
    );
    _pendingTimers.add(
      Timer(const Duration(milliseconds: 480), () {
        igniteMortarFuse(2, 0.0, 11.2, -5.8, FireworkType.year2027, scale: 1.08, fuseDur: 0.42);
      }),
    );
  }

  void dismissHint() {
    if (!hintDismissed) {
      hintDismissed = true;
      onHintDismissed?.call();
    }
  }

  void selectPalette(int idx) {
    targetPaletteIdx = idx.clamp(0, kFireworkPalettes.length - 1);
    igniteMortarFuse(
      2,
      (_rand.nextDouble() - 0.5) * 4.0,
      10.2,
      -6.2,
      FireworkType.chrysanthemum,
      scale: 1.12,
      fuseDur: 0.30,
    );
  }

  void resetView() {
    targetYaw = 0.0;
    targetPitch = -0.075;
    targetDist = 23.0;
  }

  (Vec3 origin, Vec3 dir) _pointerRay(double localX, double localY, double width, double height) {
    final nx = (localX / width) * 2.0 - 1.0;
    final ny = 1.0 - (localY / height) * 2.0;
    final pN = lastInvViewProj.transformVec4(nx, ny, -1.0, 1.0);
    final pF = lastInvViewProj.transformVec4(nx, ny, 1.0, 1.0);
    final near = Vec3(pN[0] / pN[3], pN[1] / pN[3], pN[2] / pN[3]);
    final far = Vec3(pF[0] / pF[3], pF[1] / pF[3], pF[2] / pF[3]);
    return (near, (far - near).normalized());
  }

  int pickBarge(double localX, double localY, double width, double height, {double hitRadius = 1.45}) {
    if (width <= 0 || height <= 0) return -1;
    final (origin, dir) = _pointerRay(localX, localY, width, height);
    int bestIdx = -1;
    double bestT = double.infinity;
    for (final b in barges) {
      final ox = origin.x - b.x;
      final oy = origin.y - 0.35;
      final oz = origin.z - b.z;
      final bb = ox * dir.x + oy * dir.y + oz * dir.z;
      final cc = ox * ox + oy * oy + oz * oz - hitRadius * hitRadius;
      final disc = bb * bb - cc;
      if (disc >= 0) {
        final t = -bb - math.sqrt(disc);
        if (t > 0 && t < bestT) {
          bestT = t;
          bestIdx = b.idx;
        }
      }
    }
    return bestIdx;
  }

  Vec3 skyPointFromPointer(double localX, double localY, double width, double height, {double clampMinY = 4.6}) {
    if (width <= 0 || height <= 0) return Vec3(0, 9.5, -6.2);
    final (origin, dir) = _pointerRay(localX, localY, width, height);
    final nxP = math.sin(camYaw);
    final nzP = math.cos(camYaw);
    final denom = dir.x * nxP + dir.z * nzP;
    final t = denom.abs() > 0.05
        ? ((-origin.x * nxP + (-6.2 - origin.z) * nzP) / denom).clamp(8.0, 34.0)
        : 22.0;
    return Vec3(
      (origin.x + dir.x * t).clamp(-13.5, 13.5),
      (origin.y + dir.y * t).clamp(clampMinY, 15.4),
      (origin.z + dir.z * t).clamp(-11.5, -1.5),
    );
  }

  int nearestBargeIndex(double tx) {
    int best = 2;
    double bestD = double.infinity;
    for (final b in barges) {
      final d = (b.x - tx).abs();
      if (d < bestD) {
        bestD = d;
        best = b.idx;
      }
    }
    return best;
  }

  FireworkType randomShellType() {
    final r = _rand.nextDouble();
    if (r < 0.32) return FireworkType.chrysanthemum;
    if (r < 0.56) return FireworkType.willow;
    if (r < 0.74) return FireworkType.crown;
    if (r < 0.90) return FireworkType.ring;
    return FireworkType.crackers;
  }

  void beginCharge(double localX, double localY) {
    chargeActive = true;
    chargeX = localX;
    chargeY = localY;
    chargeLevel = 0.0;
    _chargeStartTime = DateTime.now();
    _chargeSparkTick = 0.0;
    _chargeSizzlePlayed = false;
  }

  void cancelCharge() {
    chargeActive = false;
    chargeLevel = 0.0;
  }

  void releaseSkyTapOrCharge(
    double localX,
    double localY,
    double width,
    double height,
    int heldMs,
  ) {
    final wasCharging = chargeActive;
    final level = chargeLevel;
    chargeActive = false;
    chargeLevel = 0.0;

    final p = skyPointFromPointer(localX, localY, width, height, clampMinY: 5.0);
    final nearB = nearestBargeIndex(p.x);

    if (wasCharging && level >= 0.72) {
      fireMortarImmediate(barges[nearB], p.x, p.y, p.z, FireworkType.chrysanthemum, scale: 1.48);
      fireMortarImmediate(barges[math.max(0, nearB - 1)], p.x - 3.6, p.y - 0.8, p.z - 0.6, FireworkType.willow, scale: 1.25);
      fireMortarImmediate(barges[math.min(4, nearB + 1)], p.x + 3.6, p.y - 0.8, p.z - 0.6, FireworkType.crown, scale: 1.25);
    } else if (wasCharging && level >= 0.25) {
      fireMortarImmediate(
        barges[nearB],
        p.x,
        p.y,
        p.z,
        level > 0.5 ? FireworkType.willow : FireworkType.crown,
        scale: 1.15 + level * 0.45,
      );
    } else if (heldMs < 420) {
      igniteMortarFuse(nearB, p.x, p.y, p.z, randomShellType(), scale: 1.08, fuseDur: 0.34);
    }
    dismissHint();
  }

  void launchFromPad(int bargeIdx) {
    final b = barges[bargeIdx.clamp(0, barges.length - 1)];
    final tx = b.defaultShell == FireworkType.year2027 ? 0.0 : b.x + (_rand.nextDouble() - 0.5) * 2.2;
    final ty = b.defaultShell == FireworkType.year2027
        ? 11.2
        : (b.defaultShell == FireworkType.crackers ? 8.6 : 9.4 + _rand.nextDouble() * 2.6);
    final tz = b.defaultShell == FireworkType.year2027 ? -5.8 : -6.2 + (_rand.nextDouble() - 0.5) * 2.0;
    igniteMortarFuse(b.idx, tx, ty, tz, b.defaultShell, scale: 1.12, fuseDur: 0.44);
    dismissHint();
  }

  void triggerGrandFinale() {
    _finaleUntil = time + 8.5;
    _finaleTick = 0.0;
    igniteMortarFuse(0, -7.2, 9.6, -6.5, FireworkType.willow, scale: 1.18, fuseDur: 0.30);
    igniteMortarFuse(4, 7.2, 9.6, -6.5, FireworkType.willow, scale: 1.18, fuseDur: 0.30);
    igniteMortarFuse(2, 0.0, 11.2, -5.8, FireworkType.year2027, scale: 1.14, fuseDur: 0.52);
    _pendingTimers.add(
      Timer(const Duration(milliseconds: 480), () {
        igniteMortarFuse(1, -4.4, 9.0, -6.2, FireworkType.crackers, scale: 1.1, fuseDur: 0.28);
        igniteMortarFuse(3, 4.4, 10.6, -6.8, FireworkType.ring, scale: 1.1, fuseDur: 0.28);
      }),
    );
    dismissHint();
  }

  void igniteMortarFuse(
    int bargeIdx,
    double tx,
    double ty,
    double tz,
    FireworkType type, {
    double scale = 1.0,
    double fuseDur = 0.38,
  }) {
    burningFuses.add(
      BurningFuse(
        bargeIdx: bargeIdx.clamp(0, barges.length - 1),
        tx: tx,
        ty: ty,
        tz: tz,
        type: type,
        scale: scale,
        dur: fuseDur,
      ),
    );
    audio.playFuseSizzle(volume: 0.26);
  }

  void fireMortarImmediate(
    Barge barge,
    double tx,
    double ty,
    double tz,
    FireworkType type, {
    double scale = 1.0,
  }) {
    final pal = kFireworkPalettes[targetPaletteIdx];
    final col1 = pal.bursts[_rand.nextInt(pal.bursts.length)].copy();
    final col2 = pal.bursts[_rand.nextInt(pal.bursts.length)].copy();
    final dur = 0.58 + math.max(0.0, (ty - 5.0) * 0.036).clamp(0.0, 0.45);
    const grav = 6.2;

    barge.glow = 1.35;
    barge.firedFlash = true;
    _pendingTimers.add(
      Timer(const Duration(milliseconds: 220), () {
        barge.firedFlash = false;
      }),
    );

    _pushFlash(barge.x, barge.y + 0.25, barge.z, Rgb(1.0, 0.78, 0.36), 1.15 * math.min(1.4, scale));
    _spawnSmoke(barge.x, barge.y + 0.25, barge.z, Rgb(0.9, 0.78, 0.58), 1.15, 2);

    for (int k = 0; k < 14; k++) {
      _allocStar(
        barge.x + (_rand.nextDouble() - 0.5) * 0.3,
        barge.y + 0.05,
        barge.z + (_rand.nextDouble() - 0.5) * 0.2,
        (_rand.nextDouble() - 0.5) * 2.6,
        2.2 + _rand.nextDouble() * 3.8,
        (_rand.nextDouble() - 0.5) * 2.0,
        Rgb(1.0, 0.88, 0.48),
        Rgb(1.0, 0.36, 0.10),
        size: 0.20,
        life: 0.32 + _rand.nextDouble() * 0.22,
        drag: 2.0,
        grav: 4.5,
        trailWidth: 0.042,
      );
    }

    final r = Rocket()
      ..alive = true
      ..x = barge.x
      ..y = barge.y
      ..z = barge.z
      ..vx = (tx - barge.x) / dur
      ..vy = (ty - barge.y + 0.5 * grav * dur * dur) / dur
      ..vz = (tz - barge.z) / dur
      ..grav = grav
      ..dur = dur
      ..type = type
      ..col1 = col1
      ..col2 = col2
      ..scale = scale
      ..hCount = 1;
    for (int h = 0; h < Rocket.histLen; h++) {
      r.hx[h] = barge.x;
      r.hy[h] = barge.y;
      r.hz[h] = barge.z;
    }
    rockets.add(r);

    audio.playLaunchSound(power: math.min(1.4, scale));
  }

  void spawnSingleCrackerPop(double x, double y, double z, {double intensity = 1.0}) {
    final pal = kFireworkPalettes[targetPaletteIdx];
    final accent = _rand.nextDouble() < 0.55
        ? Rgb(1.0, 0.20, 0.18)
        : pal.bursts[_rand.nextInt(pal.bursts.length)];
    _pushFlash(x, y, z, Rgb(1.0, 0.92, 0.58), 0.95 * intensity);
    _spawnSmoke(x, y, z, accent, 0.95, 1);
    audio.playCrackerPop(intensity: intensity);

    for (int i = 0; i < 24; i++) {
      final u = _rand.nextDouble() * 2.0 - 1.0;
      final th = _rand.nextDouble() * math.pi * 2;
      final sr = math.sqrt(1.0 - u * u);
      final spd = (2.6 + _rand.nextDouble() * 4.4) * intensity;
      final isE = i % 3 == 0;
      _allocStar(
        x,
        y,
        z,
        math.cos(th) * sr * spd,
        u * spd + 0.4,
        math.sin(th) * sr * spd,
        isE ? accent : Rgb(1.0, 0.98, 0.88),
        isE ? Rgb(0.95, 0.30, 0.10) : Rgb(1.0, 0.72, 0.26),
        size: isE ? 0.26 : 0.34,
        life: 0.28 + _rand.nextDouble() * 0.28,
        drag: 2.6,
        grav: 3.1,
        strobe: 0.95,
        trailWidth: 0.048,
      );
    }
  }

  List<List<double>> _sampleDigitPoints(String ch) {
    final pts = _digitGlyphs[ch]!;
    final out = <List<double>>[];
    final loop = ch == '0';
    final segs = loop ? pts.length : pts.length - 1;
    for (int i = 0; i < segs; i++) {
      final a = pts[i];
      final b = pts[(i + 1) % pts.length];
      for (int s = 0; s < 3; s++) {
        out.add([a[0] + (b[0] - a[0]) * (s / 3.0), a[1] + (b[1] - a[1]) * (s / 3.0)]);
      }
    }
    if (!loop) out.add(pts.last);
    return out;
  }

  void _detonateShell(Rocket r) {
    final x = r.x, y = r.y, z = r.z, scale = r.scale;
    final pal = kFireworkPalettes[targetPaletteIdx];

    if (r.type == FireworkType.crackers) {
      crackerChains.add(
        CrackerChain(
          x: x,
          y: y,
          z: z,
          vx: (_rand.nextDouble() - 0.5) * 2.2,
          vy: -1.4,
          vz: (_rand.nextDouble() - 0.5) * 1.4,
          remaining: (12 * math.max(0.8, scale)).round(),
        ),
      );
      spawnSingleCrackerPop(x, y, z, intensity: 1.15);
      return;
    }

    _pushFlash(x, y, z, r.col1, 1.35 * scale);
    _spawnSmoke(x, y, z, r.col1, 2.2 * scale, 4);
    shockwaves.add(
      Shockwave(
        x: x,
        y: y,
        z: z,
        r: r.col1.r,
        g: r.col1.g,
        b: r.col1.b,
        maxRadius: 3.4 * scale,
      ),
    );
    final distToCam = (Vec3(x, y, z) - lastCamPos).length;
    final boomDelayMs = (distToCam * 5.5).round().clamp(80, 260);

    if (r.type == FireworkType.year2027) {
      audio.playBoomSound(power: 1.25, crackle: true, delayMs: boomDelayMs);
      final cy = math.cos(camYaw), sy = math.sin(camYaw);
      final gs = 1.65 * scale;
      final sp = 2.25 * scale;
      const chars = ['2', '0', '2', '7'];
      for (int ci = 0; ci < chars.length; ci++) {
        final cxOff = (ci - 1.5) * sp;
        for (final pt in _sampleDigitPoints(chars[ci])) {
          final lx = cxOff + pt[0] * gs * 0.92;
          final ly = pt[1] * gs;
          final lz = (_rand.nextDouble() - 0.5) * 0.25;
          _allocStar(
            x,
            y,
            z,
            (lx * cy + lz * sy) * 1.85,
            ly * 1.85 + 0.55,
            (-lx * sy + lz * cy) * 1.85,
            Rgb(1.0, 0.88, 0.44),
            Rgb(1.0, 0.98, 0.82),
            size: 0.48,
            life: 2.9 + _rand.nextDouble() * 0.45,
            drag: 1.82,
            grav: 0.38,
            strobe: 0.72,
            trailWidth: 0.078,
          );
        }
      }
      const haloN = 56;
      for (int i = 0; i < haloN; i++) {
        final a = (i / haloN) * math.pi * 2;
        final rx = math.cos(a) * 6.2 * scale;
        final ry = math.sin(a) * 2.9 * scale;
        _allocStar(
          x,
          y,
          z,
          rx * cy * 1.35,
          ry * 1.35 + 0.5,
          -rx * sy * 1.35,
          r.col1,
          r.col2,
          size: 0.34,
          life: 2.3 + _rand.nextDouble() * 0.4,
          drag: 1.65,
          grav: 1.05,
          strobe: 0.45,
          trailWidth: 0.064,
        );
      }
      return;
    }

    if (r.type == FireworkType.willow) {
      audio.playBoomSound(power: 1.1 * math.min(1.3, scale), crackle: true, delayMs: boomDelayMs);
      final count = (135 * math.min(1.35, scale)).round();
      final gold1 = Rgb(1.0, 0.82, 0.34);
      final gold2 = Rgb(0.98, 0.42, 0.10);
      for (int i = 0; i < count; i++) {
        final u = _rand.nextDouble() * 2.0 - 1.0;
        final th = _rand.nextDouble() * math.pi * 2;
        final sr = math.sqrt(1.0 - u * u);
        final spd = (5.4 + _rand.nextDouble() * 4.2) * scale;
        _allocStar(
          x,
          y,
          z,
          math.cos(th) * sr * spd,
          u * spd + 1.1,
          math.sin(th) * sr * spd,
          _rand.nextDouble() < 0.75 ? gold1 : r.col1,
          gold2,
          size: 0.36 + _rand.nextDouble() * 0.14,
          life: 2.8 + _rand.nextDouble() * 1.1,
          drag: 1.12,
          grav: 2.85,
          strobe: 0.35,
          crackle: _rand.nextDouble() < 0.24,
          trailWidth: 0.098,
        );
      }
      return;
    }

    if (r.type == FireworkType.ring) {
      audio.playBoomSound(power: 1.05 * math.min(1.3, scale), delayMs: boomDelayMs);
      final tx = (_rand.nextDouble() - 0.5) * 1.15;
      final tz = (_rand.nextDouble() - 0.5) * 1.15;
      final cx = math.cos(tx), sx = math.sin(tx), cz = math.cos(tz), sz = math.sin(tz);
      const ringN = 88;
      for (int i = 0; i < ringN; i++) {
        final a = (i / ringN) * math.pi * 2;
        final spd = (7.6 + (_rand.nextDouble() - 0.5) * 0.45) * scale;
        final vx = math.cos(a) * spd;
        final vy = (_rand.nextDouble() - 0.5) * 0.35;
        final vz = math.sin(a) * spd;
        final y1 = vy * cx - vz * sx;
        final z1 = vy * sx + vz * cx;
        _allocStar(
          x,
          y,
          z,
          vx * cz - y1 * sz,
          vx * sz + y1 * cz + 0.6,
          z1,
          r.col1,
          r.col2,
          size: 0.42,
          life: 2.0 + _rand.nextDouble() * 0.45,
          drag: 1.35,
          grav: 1.80,
          strobe: 0.65,
          trailWidth: 0.088,
        );
      }
      for (int i = 0; i < 48; i++) {
        final u = _rand.nextDouble() * 2.0 - 1.0;
        final th = _rand.nextDouble() * math.pi * 2;
        final sr = math.sqrt(1.0 - u * u);
        final spd = (3.2 + _rand.nextDouble() * 1.2) * scale;
        _allocStar(
          x,
          y,
          z,
          math.cos(th) * sr * spd,
          u * spd + 0.5,
          math.sin(th) * sr * spd,
          r.col2,
          Rgb(1.0, 0.94, 0.78),
          size: 0.36,
          life: 1.65 + _rand.nextDouble() * 0.35,
          drag: 1.52,
          grav: 1.90,
          strobe: 0.8,
          trailWidth: 0.072,
        );
      }
      return;
    }

    if (r.type == FireworkType.crown) {
      audio.playBoomSound(power: 1.2 * math.min(1.3, scale), crackle: true, delayMs: boomDelayMs);
      const arms = 22;
      for (int i = 0; i < arms; i++) {
        final phi = math.acos(1.0 - 2.0 * (i + 0.5) / arms);
        final th = i * 2.39996 + _rand.nextDouble() * 0.25;
        final dx = math.sin(phi) * math.cos(th);
        final dy = math.cos(phi);
        final dz = math.sin(phi) * math.sin(th);
        for (int k = 0; k < 4; k++) {
          final spd = (4.5 + k * 1.55 + _rand.nextDouble() * 0.35) * scale;
          _allocStar(
            x,
            y,
            z,
            dx * spd,
            dy * spd + 1.2,
            dz * spd,
            k == 3 ? Rgb(1.0, 0.96, 0.84) : r.col1,
            r.col2,
            size: 0.36 + k * 0.055,
            life: 2.25 + _rand.nextDouble() * 0.65,
            drag: 1.18,
            grav: 2.40,
            strobe: k == 3 ? 0.95 : 0.25,
            crackle: k == 3 && _rand.nextDouble() < 0.45,
            trailWidth: 0.112,
          );
        }
      }
      return;
    }

    // Chrysanthemum (dual-layer)
    audio.playBoomSound(power: 1.1 * math.min(1.35, scale), crackle: _rand.nextDouble() < 0.55 || scale > 1.3, delayMs: boomDelayMs);
    final outerN = (115 * math.min(1.4, scale)).round();
    for (int i = 0; i < outerN; i++) {
      final u = _rand.nextDouble() * 2.0 - 1.0;
      final th = _rand.nextDouble() * math.pi * 2;
      final sr = math.sqrt(1.0 - u * u);
      final spd = (6.8 + (_rand.nextDouble() - 0.5) * 1.6) * scale;
      _allocStar(
        x,
        y,
        z,
        math.cos(th) * sr * spd,
        u * spd + 0.8,
        math.sin(th) * sr * spd,
        r.col1,
        r.col2,
        size: 0.38 + _rand.nextDouble() * 0.12,
        life: 2.0 + _rand.nextDouble() * 0.65,
        drag: 1.38,
        grav: 2.15,
        strobe: _rand.nextDouble() < 0.35 ? 0.9 : 0.25,
        crackle: _rand.nextDouble() < 0.20,
        trailWidth: 0.092,
      );
    }
    final innerCol = pal.bursts[_rand.nextInt(pal.bursts.length)];
    for (int i = 0; i < 48; i++) {
      final u = _rand.nextDouble() * 2.0 - 1.0;
      final th = _rand.nextDouble() * math.pi * 2;
      final sr = math.sqrt(1.0 - u * u);
      final spd = (3.5 + _rand.nextDouble() * 0.9) * scale;
      _allocStar(
        x,
        y,
        z,
        math.cos(th) * sr * spd,
        u * spd + 0.5,
        math.sin(th) * sr * spd,
        innerCol,
        Rgb(1.0, 0.95, 0.82),
        size: 0.32,
        life: 1.45 + _rand.nextDouble() * 0.35,
        drag: 1.50,
        grav: 2.05,
        strobe: 0.7,
        trailWidth: 0.068,
      );
    }
  }

  void _allocStar(
    double x,
    double y,
    double z,
    double vx,
    double vy,
    double vz,
    Rgb col1,
    Rgb col2, {
    double size = 0.36,
    double life = 1.9,
    double drag = 1.4,
    double grav = 2.2,
    double strobe = 0.0,
    bool crackle = false,
    double trailWidth = 0.088,
    bool isTrail = false,
  }) {
    final s = stars[_starCursor];
    _starCursor = (_starCursor + 1) % maxStars;
    s.alive = true;
    s.x = x;
    s.y = y;
    s.z = z;
    s.prevX = x;
    s.prevY = y;
    s.prevZ = z;
    s.vx = vx;
    s.vy = vy;
    s.vz = vz;
    s.r = col1.r;
    s.g = col1.g;
    s.b = col1.b;
    s.r2 = col2.r;
    s.g2 = col2.g;
    s.b2 = col2.b;
    s.size = size;
    s.age = 0.0;
    s.life = life;
    s.drag = drag;
    s.grav = grav;
    s.strobe = strobe;
    s.crackle = crackle;
    s.trailWidth = trailWidth;
    s.phase = _rand.nextDouble() * 20.0;
    s.isTrail = isTrail;
    s.hCount = 1;
    for (int h = 0; h < SparkParticle.histLen; h++) {
      s.hx[h] = x;
      s.hy[h] = y;
      s.hz[h] = z;
    }
  }

  void _spawnSmoke(double x, double y, double z, Rgb col, double size, int count) {
    for (int i = 0; i < count; i++) {
      final m = smokes[_smokeCursor];
      _smokeCursor = (_smokeCursor + 1) % maxSmoke;
      m.alive = true;
      m.x = x + (_rand.nextDouble() - 0.5) * 0.9;
      m.y = y + (_rand.nextDouble() - 0.5) * 0.6;
      m.z = z + (_rand.nextDouble() - 0.5) * 0.9;
      m.vx = (_rand.nextDouble() - 0.5) * 0.45 + 0.16;
      m.vy = 0.30 + _rand.nextDouble() * 0.38;
      m.vz = (_rand.nextDouble() - 0.5) * 0.45;
      m.r = col.r;
      m.g = col.g;
      m.b = col.b;
      m.size = size * (0.8 + _rand.nextDouble() * 0.55);
      m.age = 0.0;
      m.life = 1.6 + _rand.nextDouble() * 1.0;
    }
  }

  void _pushFlash(double x, double y, double z, Rgb col, double intensity) {
    flashes.add(
      BurstFlash(x: x, y: y, z: z, r: col.r, g: col.g, b: col.b, intensity: intensity),
    );
    if (flashes.length > 14) flashes.removeAt(0);
  }

  void update(double dt, bool isPointerDown, double viewW, double viewH) {
    time += dt;
    final pal = kFireworkPalettes[targetPaletteIdx];
    livePal.lerpTo(pal, math.min(1.0, dt * 3.5));

    if (autoOrbit && !isPointerDown) {
      targetYaw = math.sin(time * 0.14) * 0.24;
    }
    final ck = math.min(1.0, dt * 6.5);
    camYaw += (targetYaw - camYaw) * ck;
    camPitch += (targetPitch - camPitch) * ck;
    camDist += (targetDist - camDist) * ck;

    // Hold-to-charge reticle & sparks
    if (chargeActive) {
      final heldSec = DateTime.now().difference(_chargeStartTime).inMilliseconds * 0.001;
      if (heldSec > 0.12) {
        chargeLevel = ((heldSec - 0.12) / 1.15).clamp(0.0, 1.0);
        if (!_chargeSizzlePlayed) {
          _chargeSizzlePlayed = true;
          audio.playFuseSizzle(volume: 0.28);
        }
        _chargeSparkTick += dt;
        if (_chargeSparkTick > 0.03) {
          _chargeSparkTick = 0.0;
          final p = skyPointFromPointer(chargeX, chargeY, viewW, viewH, clampMinY: 2.2);
          final nearB = barges[nearestBargeIndex(p.x)];
          nearB.glow = math.max(nearB.glow, 0.4 + chargeLevel * 0.9);
          for (int k = 0; k < 2; k++) {
            _allocStar(
              p.x,
              p.y,
              p.z,
              (_rand.nextDouble() - 0.5) * 2.8,
              (_rand.nextDouble() - 0.5) * 2.8,
              (_rand.nextDouble() - 0.5) * 2.0,
              Rgb(1.0, 0.90, 0.52),
              Rgb(1.0, 0.42, 0.12),
              size: 0.22 + chargeLevel * 0.14,
              life: 0.22,
              drag: 2.4,
              grav: 2.2,
              trailWidth: 0.038,
              isTrail: true,
            );
            _allocStar(
              nearB.x,
              nearB.y + 0.06,
              nearB.z,
              (_rand.nextDouble() - 0.5) * 2.0,
              1.4 + _rand.nextDouble() * 2.2,
              (_rand.nextDouble() - 0.5) * 1.6,
              Rgb(1.0, 0.84, 0.42),
              Rgb(1.0, 0.35, 0.08),
              size: 0.18,
              life: 0.24,
              drag: 2.2,
              grav: 4.5,
              trailWidth: 0.032,
              isTrail: true,
            );
          }
        }
      }
    }

    // Burning fuses
    for (final b in barges) {
      b.fuseProgress = 0.0;
    }
    for (int i = burningFuses.length - 1; i >= 0; i--) {
      final f = burningFuses[i];
      f.age += dt;
      final b = barges[f.bargeIdx];
      b.fuseProgress = math.max(b.fuseProgress, (f.age / f.dur).clamp(0.0, 1.0));
      b.glow = math.max(b.glow, 0.65 + 0.55 * math.sin(time * 42.0));
      f.sparkTimer += dt;
      if (f.sparkTimer > 0.025) {
        f.sparkTimer = 0.0;
        for (int k = 0; k < 2; k++) {
          _allocStar(
            b.x + (_rand.nextDouble() - 0.5) * 0.35,
            b.y + 0.08,
            b.z + (_rand.nextDouble() - 0.5) * 0.18,
            (_rand.nextDouble() - 0.5) * 2.4,
            1.8 + _rand.nextDouble() * 2.8,
            (_rand.nextDouble() - 0.5) * 1.8,
            Rgb(1.0, 0.92, 0.55),
            Rgb(1.0, 0.38, 0.10),
            size: 0.22,
            life: 0.25 + _rand.nextDouble() * 0.15,
            drag: 2.2,
            grav: 4.8,
            strobe: 0.7,
            trailWidth: 0.038,
            isTrail: true,
          );
        }
      }
      if (f.age >= f.dur) {
        fireMortarImmediate(b, f.tx, f.ty, f.tz, f.type, scale: f.scale);
        burningFuses.removeAt(i);
      }
    }
    for (final b in barges) {
      b.glow = math.max(0.0, b.glow - dt * 2.6);
    }

    // Slow-moving harbour ships
    for (final ship in ships) {
      ship.x += ship.speed * dt;
      if (ship.speed > 0 && ship.x > 24.0) ship.x = -24.0;
      if (ship.speed < 0 && ship.x < -24.0) ship.x = 24.0;
    }

    // Cracker chains
    for (int i = crackerChains.length - 1; i >= 0; i--) {
      final c = crackerChains[i];
      c.tick -= dt;
      c.vy -= 1.8 * dt;
      c.x += c.vx * dt;
      c.y = math.max(2.0, c.y + c.vy * dt);
      c.z += c.vz * dt;
      if (c.tick <= 0.0) {
        c.tick = 0.055 + _rand.nextDouble() * 0.045;
        c.remaining--;
        spawnSingleCrackerPop(
          c.x + (_rand.nextDouble() - 0.5) * 2.2,
          c.y + (_rand.nextDouble() - 0.5) * 1.8,
          c.z + (_rand.nextDouble() - 0.5) * 1.4,
          intensity: 0.85 + _rand.nextDouble() * 0.35,
        );
        if (c.remaining <= 0) {
          crackerChains.removeAt(i);
        }
      }
    }

    // Finale & Auto-show
    if (time < _finaleUntil) {
      _finaleTick -= dt;
      if (_finaleTick <= 0.0) {
        _finaleTick = 0.32 + _rand.nextDouble() * 0.24;
        final bIdx = _rand.nextInt(5);
        const types = [
          FireworkType.willow,
          FireworkType.chrysanthemum,
          FireworkType.crown,
          FireworkType.ring,
          FireworkType.crackers,
        ];
        igniteMortarFuse(
          bIdx,
          barges[bIdx].x + (_rand.nextDouble() - 0.5) * 4.5,
          7.8 + _rand.nextDouble() * 5.4,
          -7.8 + _rand.nextDouble() * 3.2,
          types[_rand.nextInt(types.length)],
          scale: 1.0 + _rand.nextDouble() * 0.3,
          fuseDur: 0.26,
        );
      }
    } else if (autoShow) {
      _autoTimer -= dt;
      if (_autoTimer <= 0.0) {
        _autoTimer = 2.0 + _rand.nextDouble() * 1.4;
        final bIdx = _rand.nextInt(5);
        igniteMortarFuse(
          bIdx,
          barges[bIdx].x + (_rand.nextDouble() - 0.5) * 4.0,
          8.4 + _rand.nextDouble() * 4.4,
          -7.5 + _rand.nextDouble() * 3.0,
          randomShellType(),
          scale: 1.02 + _rand.nextDouble() * 0.22,
          fuseDur: 0.38,
        );
      }
    }

    // Rockets
    for (int i = rockets.length - 1; i >= 0; i--) {
      final r = rockets[i];
      r.age += dt;
      for (int h = Rocket.histLen - 1; h > 0; h--) {
        r.hx[h] = r.hx[h - 1];
        r.hy[h] = r.hy[h - 1];
        r.hz[h] = r.hz[h - 1];
      }
      r.hx[0] = r.x;
      r.hy[0] = r.y;
      r.hz[0] = r.z;
      r.hCount = math.min(Rocket.histLen, r.hCount + 1);

      r.vy -= r.grav * dt;
      r.x += r.vx * dt;
      r.y += r.vy * dt;
      r.z += r.vz * dt;
      r.sparkTimer += dt;
      if (r.sparkTimer > 0.045) {
        r.sparkTimer = 0.0;
        _allocStar(
          r.x,
          r.y,
          r.z,
          (_rand.nextDouble() - 0.5) * 1.2,
          -1.2 - _rand.nextDouble() * 1.4,
          (_rand.nextDouble() - 0.5) * 1.2,
          Rgb(1.0, 0.86, 0.52),
          Rgb(0.95, 0.45, 0.14),
          size: 0.14,
          life: 0.28 + _rand.nextDouble() * 0.18,
          drag: 2.2,
          grav: 2.0,
          trailWidth: 0.028,
          isTrail: true,
        );
      }
      if (r.age >= r.dur) {
        _detonateShell(r);
        rockets.removeAt(i);
      }
    }

    // Stars
    for (int i = 0; i < maxStars; i++) {
      final s = stars[i];
      if (!s.alive) continue;
      s.age += dt;
      if (s.age >= s.life || s.y < 0.05) {
        s.alive = false;
        continue;
      }
      s.prevX = s.x;
      s.prevY = s.y;
      s.prevZ = s.z;
      for (int h = SparkParticle.histLen - 1; h > 0; h--) {
        s.hx[h] = s.hx[h - 1];
        s.hy[h] = s.hy[h - 1];
        s.hz[h] = s.hz[h - 1];
      }
      s.hx[0] = s.x;
      s.hy[0] = s.y;
      s.hz[0] = s.z;
      s.hCount = math.min(SparkParticle.histLen, s.hCount + 1);

      final drag = math.exp(-s.drag * dt);
      s.vx *= drag;
      s.vy = s.vy * drag - s.grav * dt;
      s.vz *= drag;
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.z += s.vz * dt;

      if (s.crackle && s.age > s.life * 0.72) {
        s.crackle = false;
        for (int k = 0; k < 3; k++) {
          _allocStar(
            s.x,
            s.y,
            s.z,
            s.vx * 0.3 + (_rand.nextDouble() - 0.5) * 3.5,
            s.vy * 0.3 + (_rand.nextDouble() - 0.5) * 3.5,
            s.vz * 0.3 + (_rand.nextDouble() - 0.5) * 3.5,
            Rgb(1.0, 0.96, 0.85),
            Rgb(1.0, 0.75, 0.35),
            size: 0.18,
            life: 0.22 + _rand.nextDouble() * 0.15,
            drag: 2.5,
            grav: 2.0,
            strobe: 1.0,
            trailWidth: 0.036,
            isTrail: true,
          );
        }
      }
    }

    // Smoke
    for (int i = 0; i < maxSmoke; i++) {
      final m = smokes[i];
      if (!m.alive) continue;
      m.age += dt;
      if (m.age >= m.life) {
        m.alive = false;
        continue;
      }
      m.x += m.vx * dt;
      m.y += m.vy * dt;
      m.z += m.vz * dt;
      m.size += dt * 0.65;
    }

    // Flashes & Shockwaves
    for (int i = flashes.length - 1; i >= 0; i--) {
      flashes[i].age += dt;
      if (flashes[i].age >= flashes[i].life) {
        flashes.removeAt(i);
      }
    }
    for (int i = shockwaves.length - 1; i >= 0; i--) {
      shockwaves[i].age += dt;
      if (shockwaves[i].age >= shockwaves[i].life) {
        shockwaves.removeAt(i);
      }
    }
  }

  void dispose() {
    for (final t in _pendingTimers) {
      t.cancel();
    }
    _pendingTimers.clear();
  }
}
