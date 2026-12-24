import 'dart:math' as math;

import '../math3d.dart';
import 'scene_models.dart';
import 'tree_geometry_builder.dart';

double? _raySphereHit(
  Vec3 origin,
  Vec3 dir,
  double cx,
  double cy,
  double cz,
  double radius,
) {
  final ox = origin.x - cx;
  final oy = origin.y - cy;
  final oz = origin.z - cz;
  final b = ox * dir.x + oy * dir.y + oz * dir.z;
  final c = ox * ox + oy * oy + oz * oz - radius * radius;
  final disc = b * b - c;
  if (disc < 0) return null;
  final t = -b - math.sqrt(disc);
  return t > 0 ? t : null;
}

PickHit? pickScenePoint({
  required double localX,
  required double localY,
  required double width,
  required double height,
  required Mat4 invViewProj,
  required List<Ornament> ornaments,
  required List<GiftBox> gifts,
  double generous = 1.0,
}) {
  if (width <= 0 || height <= 0) return null;
  final nx = (localX / width) * 2.0 - 1.0;
  final ny = 1.0 - (localY / height) * 2.0;
  final pNear = invViewProj.transformVec4(nx, ny, -1.0, 1.0);
  final pFar = invViewProj.transformVec4(nx, ny, 1.0, 1.0);
  final near = Vec3(
    pNear[0] / pNear[3],
    pNear[1] / pNear[3],
    pNear[2] / pNear[3],
  );
  final far = Vec3(pFar[0] / pFar[3], pFar[1] / pFar[3], pFar[2] / pFar[3]);
  final dir = (far - near).normalized();

  double bestT = double.infinity;
  PickHit? hit;

  // 1. Star topper
  final starT = _raySphereHit(near, dir, 0, 3.96, 0, 0.30 * generous);
  if (starT != null && starT < bestT) {
    bestT = starT;
    hit = PickHit('star', Vec3(0, 3.96, 0));
  }

  // 2. Ornaments
  for (int i = 0; i < ornaments.length; i++) {
    final o = ornaments[i];
    final t = _raySphereHit(
      near,
      dir,
      o.worldCenter.x,
      o.worldCenter.y,
      o.worldCenter.z,
      o.radius * 1.48 * generous,
    );
    if (t != null && t < bestT) {
      bestT = t;
      hit = PickHit('ornament', o.worldCenter.copy(), index: i);
    }
  }

  // 3. Gift boxes
  for (int i = 0; i < gifts.length; i++) {
    final g = gifts[i];
    final t = _raySphereHit(
      near,
      dir,
      g.x,
      g.sy * 0.5 + g.bounce,
      g.z,
      g.hitRadius * generous,
    );
    if (t != null && t < bestT) {
      bestT = t;
      hit = PickHit('gift', Vec3(g.x, g.sy + g.bounce, g.z), index: i);
    }
  }

  // 4. Fallback: Tree foliage cone
  if (hit == null) {
    for (double step = 0.5; step < 12.0; step += 0.12) {
      final px = near.x + dir.x * step;
      final py = near.y + dir.y * step;
      final pz = near.z + dir.z * step;
      if (py >= 0.55 && py <= 3.85) {
        final tr = treeRadiusAt(py) * 1.04;
        if (math.sqrt(px * px + pz * pz) <= tr) {
          hit = PickHit('foliage', Vec3(px, py, pz));
          break;
        }
      }
    }
  }

  return hit;
}
