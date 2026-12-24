import 'dart:math' as math;

import '../math3d.dart';
import '../palettes.dart';

class SolidTri {
  final Vec3 p0, p1, p2;
  final Vec3 normal;
  final Rgb color;
  final double rough;
  final double metal;

  SolidTri({
    required this.p0,
    required this.p1,
    required this.p2,
    required this.normal,
    required this.color,
    required this.rough,
    required this.metal,
  });
}

class GiftBox {
  final double x, z;
  final double sx, sy, sz;
  final double yaw;
  final Rgb boxColor;
  final Rgb ribColor;
  final double rough;
  final double hitRadius;
  final int noteIndex;
  final List<SolidTri> localTris;

  double bounce = 0.0;
  double bounceVel = 0.0;

  GiftBox({
    required this.x,
    required this.z,
    required this.sx,
    required this.sy,
    required this.sz,
    required this.yaw,
    required this.boxColor,
    required this.ribColor,
    required this.rough,
    required this.hitRadius,
    required this.noteIndex,
    required this.localTris,
  });
}

class SprigInstance {
  final Vec3 pos;
  final double scale;
  final Vec3 dir;
  final double roll;
  final double flex;
  final double radialNorm;
  final double seed;
  final double heightNorm;
  final int variant;

  // Precomputed local axes (right, up, fwd)
  late final Vec3 rRot;
  late final Vec3 uRot;
  late final Vec3 fwd;

  SprigInstance({
    required this.pos,
    required this.scale,
    required Vec3 dir,
    required this.roll,
    required this.flex,
    required this.radialNorm,
    required this.seed,
    required this.heightNorm,
    required this.variant,
  }) : dir = dir.normalized() {
    fwd = this.dir;
    final refUp = fwd.y.abs() > 0.92 ? Vec3(1, 0, 0) : Vec3(0, 1, 0);
    final right = refUp.cross(fwd).normalized();
    final up = fwd.cross(right);
    final cr = math.cos(roll);
    final sr = math.sin(roll);
    rRot = right * cr + up * sr;
    uRot = right * (-sr) + up * cr;
  }
}

class FairyBulb {
  final Vec3 pos;
  final double phase;
  final int colorSlot;
  final double flex;
  final double size;

  FairyBulb({
    required this.pos,
    required this.phase,
    required this.colorSlot,
    required this.flex,
    required this.size,
  });
}

class Ornament {
  final Vec3 anchor;
  final Vec3 worldCenter;
  final double radius;
  final double flex;
  final int colorSlot;
  final int finish; // 0 glossy glass, 1 brushed satin, 2 frosted sparkle
  final int noteIndex;

  double swingX = 0.0;
  double swingZ = 0.0;
  double velX = 0.0;
  double velZ = 0.0;
  double energy = 0.0;
  double hover = 0.0;

  Ornament({
    required this.anchor,
    required this.radius,
    required this.flex,
    required this.colorSlot,
    required this.finish,
    required this.noteIndex,
  }) : worldCenter = anchor.copy();
}

class SnowParticle {
  final double x, y, z, size;
  final double speed, phase;
  SnowParticle(this.x, this.y, this.z, this.size, this.speed, this.phase);
}

class SparkleParticle {
  bool alive = false;
  double x = 0, y = 0, z = 0;
  double vx = 0, vy = 0, vz = 0;
  double r = 1, g = 1, b = 1;
  double size = 0.2, age = 0, life = 1;
  double rot = 0, rotSpeed = 0, phase = 0;
}

class PickHit {
  final String type; // 'star', 'ornament', 'gift', 'foliage'
  final int index;
  final Vec3 point;
  PickHit(this.type, this.point, {this.index = -1});
}
