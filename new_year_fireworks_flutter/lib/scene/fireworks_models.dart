import 'dart:typed_data';
import '../palettes.dart';

enum FireworkType {
  willow('Willow'),
  crackers('Crackers'),
  year2027('2027'),
  ring('Saturn'),
  crown('Crown'),
  chrysanthemum('Chrysanthemum');

  final String label;
  const FireworkType(this.label);
}

enum InteractMode { fire, orbit }

class Barge {
  final int idx;
  final double x;
  final double y;
  final double z;
  final FireworkType defaultShell;
  double glow = 0.0;
  double fuseProgress = 0.0;
  bool firedFlash = false;

  Barge({
    required this.idx,
    required this.x,
    required this.y,
    required this.z,
    required this.defaultShell,
  });
}

class HarbourShip {
  double x;
  final double z;
  final double speed; // positive = moving +X, negative = moving -X
  final double length;
  final double width;
  final double height;
  final double phase;
  final bool isFerry;

  HarbourShip({
    required this.x,
    required this.z,
    required this.speed,
    required this.length,
    required this.width,
    required this.height,
    required this.phase,
    required this.isFerry,
  });
}

class BuildingBox {
  final double x;
  final double z;
  final double width;
  final double depth;
  final double height;
  final double spireHeight;
  final double shade;
  final int windowCols;
  final int windowRows;
  final double seed;
  final bool hasBeacon;

  const BuildingBox({
    required this.x,
    required this.z,
    required this.width,
    required this.depth,
    required this.height,
    required this.spireHeight,
    required this.shade,
    required this.windowCols,
    required this.windowRows,
    required this.seed,
    required this.hasBeacon,
  });
}

class SkyStar {
  final double x, y, z;
  final double size;
  final double phase;
  const SkyStar(this.x, this.y, this.z, this.size, this.phase);
}

class BurningFuse {
  final int bargeIdx;
  final double tx, ty, tz;
  final FireworkType type;
  final double scale;
  final double dur;
  double age = 0.0;
  double sparkTimer = 0.0;

  BurningFuse({
    required this.bargeIdx,
    required this.tx,
    required this.ty,
    required this.tz,
    required this.type,
    required this.scale,
    required this.dur,
  });
}

class CrackerChain {
  double x, y, z;
  double vx, vy, vz;
  int remaining;
  double tick = 0.0;

  CrackerChain({
    required this.x,
    required this.y,
    required this.z,
    required this.vx,
    required this.vy,
    required this.vz,
    required this.remaining,
  });
}

class Rocket {
  static const int histLen = 7;

  bool alive = false;
  double x = 0, y = 0, z = 0;
  double vx = 0, vy = 0, vz = 0;
  double grav = 6.2;
  double age = 0, dur = 0.8;
  double scale = 1.0;
  FireworkType type = FireworkType.chrysanthemum;
  Rgb col1 = Rgb(1.0, 0.8, 0.3);
  Rgb col2 = Rgb(1.0, 0.95, 0.72);
  double sparkTimer = 0.0;
  final Float64List hx = Float64List(histLen);
  final Float64List hy = Float64List(histLen);
  final Float64List hz = Float64List(histLen);
  int hCount = 0;
}

class SparkParticle {
  static const int histLen = 7;

  bool alive = false;
  double x = 0, y = 0, z = 0;
  double prevX = 0, prevY = 0, prevZ = 0;
  double vx = 0, vy = 0, vz = 0;
  double r = 1, g = 1, b = 1;
  double r2 = 1, g2 = 0.7, b2 = 0.3;
  double size = 0.32;
  double age = 0, life = 1.8;
  double drag = 1.4;
  double grav = 2.2;
  double strobe = 0.0;
  double trailWidth = 0.08;
  double phase = 0.0;
  bool crackle = false;
  bool isTrail = false;
  final Float64List hx = Float64List(histLen);
  final Float64List hy = Float64List(histLen);
  final Float64List hz = Float64List(histLen);
  int hCount = 0;
}

class Shockwave {
  double x, y, z;
  double r, g, b;
  double maxRadius;
  double age = 0.0;
  final double life = 0.34;

  Shockwave({
    required this.x,
    required this.y,
    required this.z,
    required this.r,
    required this.g,
    required this.b,
    required this.maxRadius,
  });
}

class SmokePuff {
  bool alive = false;
  double x = 0, y = 0, z = 0;
  double vx = 0, vy = 0, vz = 0;
  double r = 1, g = 1, b = 1;
  double size = 1.4;
  double age = 0, life = 2.0;
}

class BurstFlash {
  double x, y, z;
  double r, g, b;
  double intensity;
  double age = 0.0;
  final double life = 0.92;

  BurstFlash({
    required this.x,
    required this.y,
    required this.z,
    required this.r,
    required this.g,
    required this.b,
    required this.intensity,
  });
}
