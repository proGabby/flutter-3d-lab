import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'math3d.dart';
import 'painting/atmosphere_painter.dart';
import 'painting/foliage_painter.dart';
import 'painting/paint_math.dart';
import 'painting/particle_painter.dart';
import 'painting/solid_mesh_painter.dart';
import 'sprite_atlas.dart';
import 'tree_scene.dart';

class TreePainter extends CustomPainter {
  final TreeScene scene;
  final SpriteAtlas atlas;
  late final Paint _frondPaint;
  late final Paint _solidPaint;
  late final Paint _additivePaint;

  TreePainter({required this.scene, required this.atlas}) {
    _frondPaint = Paint()
      ..shader = ImageShader(
        atlas.frondImage,
        TileMode.clamp,
        TileMode.clamp,
        Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
      )
      ..isAntiAlias = false;

    _solidPaint = Paint()..isAntiAlias = true;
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

    // 1. Camera matrices (auto-fit tree width on portrait viewports)
    final aspect = w / h;
    final effectiveDist =
        scene.camDist *
        (aspect < 0.85 ? (0.85 / aspect).clamp(1.0, 1.38) : 1.0);
    final proj = Mat4.perspective(39.0 * math.pi / 180.0, aspect, 0.1, 40.0);
    final cp = math.cos(scene.camPitch);
    final sp = math.sin(scene.camPitch);
    final camPos = Vec3(
      math.sin(scene.camYaw) * cp * effectiveDist,
      scene.camTargetY + sp * effectiveDist,
      math.cos(scene.camYaw) * cp * effectiveDist,
    );
    scene.lastCamPos = camPos;
    final view = Mat4.lookAt(
      camPos,
      Vec3(0, scene.camTargetY, 0),
      Vec3(0, 1, 0),
    );
    final viewProj = proj.multiply(view);
    scene.lastViewProj = viewProj;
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

    // 2. Background & Reflective Floor
    paintBackground(canvas, w, h, pal, t);
    paintFloor(canvas, scene, project, pal, t);

    // 3. Solid Meshes: Planter, Trunk, and Gift Boxes
    paintStaticAndGifts(canvas, scene, project, camPos, pal, _solidPaint);

    // 4. Depth-sorted Foliage Sprigs + Garland Wire + Ornaments + Star Topper
    final depthItems = <DepthItem>[];

    for (int i = 0; i < scene.sprigs.length; i++) {
      final spInst = scene.sprigs[i];
      final wind = scene.computeWind(
        spInst.pos.x,
        spInst.pos.y,
        spInst.pos.z,
        spInst.flex,
      );
      final p = project(
        spInst.pos.x + wind.x,
        spInst.pos.y + wind.y,
        spInst.pos.z + wind.z,
      );
      if (p != null) {
        depthItems.add(DepthItem(p.$3, 0, i));
      }
    }

    for (int i = 0; i < scene.ornaments.length; i++) {
      final o = scene.ornaments[i];
      final p = project(o.worldCenter.x, o.worldCenter.y, o.worldCenter.z);
      if (p != null) {
        depthItems.add(DepthItem(p.$3, 1, i));
      }
    }

    final starY = 3.96 + math.sin(t * 1.5) * 0.012;
    final starP = project(0, starY, 0);
    if (starP != null) {
      depthItems.add(DepthItem(starP.$3, 2, 0));
    }

    depthItems.sort((a, b) => b.depth.compareTo(a.depth));
    paintGarlandWire(canvas, scene, project);

    final sprigBatch = <int>[];
    for (final item in depthItems) {
      if (item.kind == 0) {
        sprigBatch.add(item.index);
      } else {
        if (sprigBatch.isNotEmpty) {
          flushSprigBatch(
            canvas,
            scene,
            atlas,
            sprigBatch,
            project,
            pal,
            t,
            _frondPaint,
          );
          sprigBatch.clear();
        }
        if (item.kind == 1) {
          paintOrnament(
            canvas,
            h,
            scene.ornaments[item.index],
            project,
            pal,
            t,
          );
        } else {
          paintStarTopper(canvas, scene, project, pal, t, starY, _solidPaint);
        }
      }
    }
    if (sprigBatch.isNotEmpty) {
      flushSprigBatch(
        canvas,
        scene,
        atlas,
        sprigBatch,
        project,
        pal,
        t,
        _frondPaint,
      );
      sprigBatch.clear();
    }

    // 5. Additive Optical Elements & Vignette
    paintFairyLights(canvas, scene, atlas, project, pal, t, _additivePaint);
    paintSparkles(canvas, scene, atlas, project, t, _additivePaint);
    if (scene.snowEnabled) {
      paintSnow(canvas, scene, atlas, project, pal, t, _additivePaint);
    }
    paintVignette(canvas, w, h);
  }

  @override
  bool shouldRepaint(covariant TreePainter oldDelegate) => true;
}
