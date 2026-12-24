import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

typedef ProjectFn = (double sx, double sy, double depth)? Function(
  double x,
  double y,
  double z,
);

class DepthItem {
  final double depth; // larger = further away (drawn first)
  final int kind; // 0 = sprig, 1 = ornament, 2 = star
  final int index;
  DepthItem(this.depth, this.kind, this.index);
}

class SolidDepthTri {
  final double depth;
  final double x0, y0, x1, y1, x2, y2;
  final int color32;
  SolidDepthTri(
    this.depth,
    this.x0,
    this.y0,
    this.x1,
    this.y1,
    this.x2,
    this.y2,
    this.color32,
  );
}

double smoothstep(double e0, double e1, double x) {
  final t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
  return t * t * (3.0 - 2.0 * t);
}

double fract(double x) => x - x.floorToDouble();

void drawSortedSolidTris(Canvas canvas, List<SolidDepthTri> tris, Paint paint) {
  if (tris.isEmpty) return;
  tris.sort((a, b) => b.depth.compareTo(a.depth));
  final pos = Float32List(tris.length * 6);
  final cols = Int32List(tris.length * 3);
  for (int i = 0; i < tris.length; i++) {
    final tr = tris[i];
    pos[i * 6] = tr.x0;
    pos[i * 6 + 1] = tr.y0;
    pos[i * 6 + 2] = tr.x1;
    pos[i * 6 + 3] = tr.y1;
    pos[i * 6 + 4] = tr.x2;
    pos[i * 6 + 5] = tr.y2;
    cols[i * 3] = tr.color32;
    cols[i * 3 + 1] = tr.color32;
    cols[i * 3 + 2] = tr.color32;
  }
  final vertices = ui.Vertices.raw(ui.VertexMode.triangles, pos, colors: cols);
  canvas.drawVertices(vertices, BlendMode.srcOver, paint);
}
