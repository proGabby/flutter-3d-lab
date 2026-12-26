import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'math3d.dart';
import 'painting/fireworks_particle_painter.dart';
import 'painting/skyline_painter.dart';
import 'painting/water_reflection_painter.dart';
import 'scene/fireworks_scene.dart';
import 'sprite_atlas.dart';

class FireworksPainter extends CustomPainter {
  final FireworksScene scene;
  final SpriteAtlas atlas;
  late final Paint _additivePaint;

  FireworksPainter({required this.scene, required this.atlas}) {
    _additivePaint = Paint()
      ..blendMode = BlendMode.plus
      ..filterQuality = FilterQuality.low;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    final pal = scene.livePal;
    final t = scene.time;

    final aspect = w / h;
    final portrait = ((1.0 - aspect) / 0.56).clamp(0.0, 1.0);
    final effectiveDist = scene.camDist + portrait * 8.4;
    final fovDeg = 46.0 + portrait * 12.0;
    final targetY = scene.targetPos.y - portrait * 0.55;
    final proj = Mat4.perspective(fovDeg * math.pi / 180.0, aspect, 0.2, 160.0);
    final cp = math.cos(scene.camPitch - portrait * 0.022);
    final sp = math.sin(scene.camPitch - portrait * 0.022);
    final camPos = Vec3(
      scene.targetPos.x + math.sin(scene.camYaw) * cp * effectiveDist,
      math.max(2.9, targetY + sp * effectiveDist),
      scene.targetPos.z + math.cos(scene.camYaw) * cp * effectiveDist,
    );
    scene.lastCamPos = camPos;
    final view = Mat4.lookAt(
      camPos,
      Vec3(scene.targetPos.x, targetY, scene.targetPos.z),
      Vec3(0, 1, 0),
    );
    final viewProj = proj.multiply(view);
    scene.lastInvViewProj = viewProj.invert();

    (double sx, double sy, double depth)? project(
      double x,
      double y,
      double z,
    ) {
      final m = viewProj.m;
      final cw = m[3] * x + m[7] * y + m[11] * z + m[15];
      if (cw <= 0.1) return null;
      final cx = (m[0] * x + m[4] * y + m[8] * z + m[12]) / cw;
      final cy = (m[1] * x + m[5] * y + m[9] * z + m[13]) / cw;
      return ((cx * 0.5 + 0.5) * w, (0.5 - cy * 0.5) * h, cw);
    }

    // 1. Night Sky & Stars
    paintSkyAndStars(canvas, w, h, scene, project, pal, t);

    // 2. Smoke Trails
    paintSmokeTrails(canvas, scene, atlas, project);

    // 3. 3D City Skyline
    paintSkyline(canvas, scene, project, pal, t);

    // 4. Water Surface & Mirrored Reflections
    paintWaterSurfaceAndReflections(
      canvas,
      w,
      h,
      scene,
      atlas,
      project,
      pal,
      t,
    );

    // 5. Slow-moving Harbour Ships (behind barges) & 5 Launch Barges (foreground)
    paintShips(canvas, scene, project, pal, t);
    paintBarges(canvas, scene, project, pal, t);

    // 5. Additive Rockets, Fuses, Star Streaks & Blooms
    paintRocketsAndStars(canvas, scene, atlas, project, t, _additivePaint);

    // 6. Subtle Vignette
    final vigPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.95,
        colors: [Colors.transparent, Colors.black.withValues(alpha: 0.38)],
        stops: const [0.58, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), vigPaint);
  }

  @override
  bool shouldRepaint(covariant FireworksPainter oldDelegate) => true;
}
