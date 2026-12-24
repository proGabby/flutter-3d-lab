import 'dart:math' as math;

import '../math3d.dart';
import '../palettes.dart';
import 'scene_models.dart';

class SolidMeshBuilder {
  final List<SolidTri> tris = [];

  void addTri(
    Vec3 p0,
    Vec3 p1,
    Vec3 p2,
    Rgb c,
    double rough,
    double metal, [
    Vec3? explicitN,
  ]) {
    final Vec3 n;
    if (explicitN != null) {
      n = explicitN.normalized();
    } else {
      final u = p1 - p0;
      final v = p2 - p0;
      n = u.cross(v).normalized();
    }
    tris.add(
      SolidTri(
        p0: p0,
        p1: p1,
        p2: p2,
        normal: n,
        color: c,
        rough: rough,
        metal: metal,
      ),
    );
  }

  void addQuad(
    Vec3 p0,
    Vec3 p1,
    Vec3 p2,
    Vec3 p3,
    Vec3 n,
    Rgb c,
    double rough,
    double metal,
  ) {
    addTri(p0, p1, p2, c, rough, metal, n);
    addTri(p0, p2, p3, c, rough, metal, n);
  }

  void addCylinder(
    double cx,
    double y0,
    double cz,
    double r0,
    double r1,
    double h,
    int segs,
    Rgb c,
    double rough,
    double metal, {
    bool fluted = false,
  }) {
    final ny = (r0 - r1) / math.max(h, 0.001);
    for (int i = 0; i < segs; i++) {
      final a0 = (i / segs) * math.pi * 2;
      final a1 = ((i + 1) / segs) * math.pi * 2;
      final fl0 = fluted ? (1.0 + 0.022 * math.cos(a0 * 28.0)) : 1.0;
      final fl1 = fluted ? (1.0 + 0.022 * math.cos(a1 * 28.0)) : 1.0;

      final ca0 = math.cos(a0), sa0 = math.sin(a0);
      final ca1 = math.cos(a1), sa1 = math.sin(a1);

      final p00 = Vec3(cx + ca0 * r0 * fl0, y0, cz + sa0 * r0 * fl0);
      final p10 = Vec3(cx + ca1 * r0 * fl1, y0, cz + sa1 * r0 * fl1);
      final p11 = Vec3(cx + ca1 * r1 * fl1, y0 + h, cz + sa1 * r1 * fl1);
      final p01 = Vec3(cx + ca0 * r1 * fl0, y0 + h, cz + sa0 * r1 * fl0);
      final n = Vec3((ca0 + ca1) * 0.5, ny, (sa0 + sa1) * 0.5).normalized();
      addQuad(p00, p10, p11, p01, n, c, rough, metal);
    }

    // Top cap
    final topCenter = Vec3(cx, y0 + h, cz);
    final capCol = Rgb(c.r * 0.7, c.g * 0.7, c.b * 0.7);
    final upN = Vec3(0, 1, 0);
    for (int i = 0; i < segs; i++) {
      final a0 = (i / segs) * math.pi * 2;
      final a1 = ((i + 1) / segs) * math.pi * 2;
      final p0 = Vec3(cx + math.cos(a0) * r1, y0 + h, cz + math.sin(a0) * r1);
      final p1 = Vec3(cx + math.cos(a1) * r1, y0 + h, cz + math.sin(a1) * r1);
      addTri(topCenter, p1, p0, capCol, rough, metal, upN);
    }
  }

  void addBox(
    double cx,
    double cy,
    double cz,
    double sx,
    double sy,
    double sz,
    double yaw,
    Rgb c,
    double rough,
    double metal,
  ) {
    final co = math.cos(yaw), si = math.sin(yaw);
    Vec3 rot(double x, double y, double z) =>
        Vec3(cx + x * co - z * si, cy + y, cz + x * si + z * co);
    Vec3 rotN(double x, double y, double z) =>
        Vec3(x * co - z * si, y, x * si + z * co);
    final hx = sx * 0.5, hy = sy * 0.5, hz = sz * 0.5;
    final faces = [
      (
        n: [0.0, 0.0, 1.0],
        p: [
          [-hx, -hy, hz],
          [hx, -hy, hz],
          [hx, hy, hz],
          [-hx, hy, hz],
        ],
      ),
      (
        n: [0.0, 0.0, -1.0],
        p: [
          [hx, -hy, -hz],
          [-hx, -hy, -hz],
          [-hx, hy, -hz],
          [hx, hy, -hz],
        ],
      ),
      (
        n: [1.0, 0.0, 0.0],
        p: [
          [hx, -hy, hz],
          [hx, -hy, -hz],
          [hx, hy, -hz],
          [hx, hy, hz],
        ],
      ),
      (
        n: [-1.0, 0.0, 0.0],
        p: [
          [-hx, -hy, -hz],
          [-hx, -hy, hz],
          [-hx, hy, hz],
          [-hx, hy, -hz],
        ],
      ),
      (
        n: [0.0, 1.0, 0.0],
        p: [
          [-hx, hy, hz],
          [hx, hy, hz],
          [hx, hy, -hz],
          [-hx, hy, -hz],
        ],
      ),
      (
        n: [0.0, -1.0, 0.0],
        p: [
          [-hx, -hy, -hz],
          [hx, -hy, -hz],
          [hx, -hy, hz],
          [-hx, -hy, hz],
        ],
      ),
    ];
    for (final f in faces) {
      addQuad(
        rot(f.p[0][0], f.p[0][1], f.p[0][2]),
        rot(f.p[1][0], f.p[1][1], f.p[1][2]),
        rot(f.p[2][0], f.p[2][1], f.p[2][2]),
        rot(f.p[3][0], f.p[3][1], f.p[3][2]),
        rotN(f.n[0], f.n[1], f.n[2]),
        c,
        rough,
        metal,
      );
    }
  }
}
