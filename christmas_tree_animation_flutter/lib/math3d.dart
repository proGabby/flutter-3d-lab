import 'dart:math' as math;
import 'dart:typed_data';

/// Deterministic PRNG matching the Mulberry32 generator in the reference.
class Mulberry32 {
  int _a;

  Mulberry32(int seed) : _a = seed & 0xFFFFFFFF;

  double next() {
    _a = (_a + 0x6D2B79F5) & 0xFFFFFFFF;
    int t = _imul(_a ^ (_a >>> 15), 1 | _a);
    t = (t + _imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) & 0xFFFFFFFF) / 4294967296.0;
  }

  static int _imul(int a, int b) {
    final ah = (a >> 16) & 0xFFFF;
    final al = a & 0xFFFF;
    final bh = (b >> 16) & 0xFFFF;
    final bl = b & 0xFFFF;
    return ((al * bl) + (((ah * bl + al * bh) << 16) & 0xFFFFFFFF)) &
        0xFFFFFFFF;
  }
}

class Vec3 {
  double x, y, z;
  Vec3(this.x, this.y, this.z);

  Vec3 copy() => Vec3(x, y, z);

  double get length => math.sqrt(x * x + y * y + z * z);

  Vec3 normalized() {
    final l = length;
    if (l < 1e-8) return Vec3(0, 1, 0);
    return Vec3(x / l, y / l, z / l);
  }

  double dot(Vec3 o) => x * o.x + y * o.y + z * o.z;

  Vec3 cross(Vec3 o) =>
      Vec3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  Vec3 operator +(Vec3 o) => Vec3(x + o.x, y + o.y, z + o.z);
  Vec3 operator -(Vec3 o) => Vec3(x - o.x, y - o.y, z - o.z);
  Vec3 operator *(double s) => Vec3(x * s, y * s, z * s);
}

class Mat4 {
  final Float64List m;

  Mat4() : m = Float64List(16);
  Mat4.fromList(List<double> values) : m = Float64List.fromList(values);

  static Mat4 identity() {
    final o = Mat4();
    o.m[0] = o.m[5] = o.m[10] = o.m[15] = 1.0;
    return o;
  }

  static Mat4 perspective(double fovY, double aspect, double near, double far) {
    final f = 1.0 / math.tan(fovY * 0.5);
    final nf = 1.0 / (near - far);
    final o = Mat4();
    o.m[0] = f / aspect;
    o.m[5] = f;
    o.m[10] = (far + near) * nf;
    o.m[11] = -1.0;
    o.m[14] = (2.0 * far * near) * nf;
    return o;
  }

  static Mat4 lookAt(Vec3 eye, Vec3 target, Vec3 up) {
    double zx = eye.x - target.x;
    double zy = eye.y - target.y;
    double zz = eye.z - target.z;
    final zl = math.sqrt(zx * zx + zy * zy + zz * zz);
    if (zl > 1e-8) {
      zx /= zl;
      zy /= zl;
      zz /= zl;
    }

    double xx = up.y * zz - up.z * zy;
    double xy = up.z * zx - up.x * zz;
    double xz = up.x * zy - up.y * zx;
    final xl = math.sqrt(xx * xx + xy * xy + xz * xz);
    if (xl > 1e-8) {
      xx /= xl;
      xy /= xl;
      xz /= xl;
    }

    final yx = zy * xz - zz * xy;
    final yy = zz * xx - zx * xz;
    final yz = zx * xy - zy * xx;

    final o = Mat4();
    o.m[0] = xx;
    o.m[1] = yx;
    o.m[2] = zx;
    o.m[3] = 0;
    o.m[4] = xy;
    o.m[5] = yy;
    o.m[6] = zy;
    o.m[7] = 0;
    o.m[8] = xz;
    o.m[9] = yz;
    o.m[10] = zz;
    o.m[11] = 0;
    o.m[12] = -(xx * eye.x + xy * eye.y + xz * eye.z);
    o.m[13] = -(yx * eye.x + yy * eye.y + yz * eye.z);
    o.m[14] = -(zx * eye.x + zy * eye.y + zz * eye.z);
    o.m[15] = 1.0;
    return o;
  }

  Mat4 multiply(Mat4 b) {
    final o = Mat4();
    final a = m;
    final bm = b.m;
    for (int c = 0; c < 4; c++) {
      final b0 = bm[c * 4];
      final b1 = bm[c * 4 + 1];
      final b2 = bm[c * 4 + 2];
      final b3 = bm[c * 4 + 3];
      o.m[c * 4] = a[0] * b0 + a[4] * b1 + a[8] * b2 + a[12] * b3;
      o.m[c * 4 + 1] = a[1] * b0 + a[5] * b1 + a[9] * b2 + a[13] * b3;
      o.m[c * 4 + 2] = a[2] * b0 + a[6] * b1 + a[10] * b2 + a[14] * b3;
      o.m[c * 4 + 3] = a[3] * b0 + a[7] * b1 + a[11] * b2 + a[15] * b3;
    }
    return o;
  }

  Mat4 invert() {
    final inv = Float64List(16);
    inv[0] =
        m[5] * m[10] * m[15] -
        m[5] * m[11] * m[14] -
        m[9] * m[6] * m[15] +
        m[9] * m[7] * m[14] +
        m[13] * m[6] * m[11] -
        m[13] * m[7] * m[10];
    inv[4] =
        -m[4] * m[10] * m[15] +
        m[4] * m[11] * m[14] +
        m[8] * m[6] * m[15] -
        m[8] * m[7] * m[14] -
        m[12] * m[6] * m[11] +
        m[12] * m[7] * m[10];
    inv[8] =
        m[4] * m[9] * m[15] -
        m[4] * m[11] * m[13] -
        m[8] * m[5] * m[15] +
        m[8] * m[7] * m[13] +
        m[12] * m[5] * m[11] -
        m[12] * m[7] * m[9];
    inv[12] =
        -m[4] * m[9] * m[14] +
        m[4] * m[10] * m[13] +
        m[8] * m[5] * m[14] -
        m[8] * m[6] * m[13] -
        m[12] * m[5] * m[10] +
        m[12] * m[6] * m[9];
    inv[1] =
        -m[1] * m[10] * m[15] +
        m[1] * m[11] * m[14] +
        m[9] * m[2] * m[15] -
        m[9] * m[3] * m[14] -
        m[13] * m[2] * m[11] +
        m[13] * m[3] * m[10];
    inv[5] =
        m[0] * m[10] * m[15] -
        m[0] * m[11] * m[14] -
        m[8] * m[2] * m[15] +
        m[8] * m[3] * m[14] +
        m[12] * m[2] * m[11] -
        m[12] * m[3] * m[10];
    inv[9] =
        -m[0] * m[9] * m[15] +
        m[0] * m[11] * m[13] +
        m[8] * m[1] * m[15] -
        m[8] * m[3] * m[13] -
        m[12] * m[1] * m[11] +
        m[12] * m[3] * m[9];
    inv[13] =
        m[0] * m[9] * m[14] -
        m[0] * m[10] * m[13] -
        m[8] * m[1] * m[14] +
        m[8] * m[2] * m[13] +
        m[12] * m[1] * m[10] -
        m[12] * m[2] * m[9];
    inv[2] =
        m[1] * m[6] * m[15] -
        m[1] * m[7] * m[14] -
        m[5] * m[2] * m[15] +
        m[5] * m[3] * m[14] +
        m[13] * m[2] * m[7] -
        m[13] * m[3] * m[6];
    inv[6] =
        -m[0] * m[6] * m[15] +
        m[0] * m[7] * m[14] +
        m[4] * m[2] * m[15] -
        m[4] * m[3] * m[14] -
        m[12] * m[2] * m[7] +
        m[12] * m[3] * m[6];
    inv[10] =
        m[0] * m[5] * m[15] -
        m[0] * m[7] * m[13] -
        m[4] * m[1] * m[15] +
        m[4] * m[3] * m[13] +
        m[12] * m[1] * m[7] -
        m[12] * m[3] * m[5];
    inv[14] =
        -m[0] * m[5] * m[14] +
        m[0] * m[6] * m[13] +
        m[4] * m[1] * m[14] -
        m[4] * m[2] * m[13] -
        m[12] * m[1] * m[6] +
        m[12] * m[2] * m[5];
    inv[3] =
        -m[1] * m[6] * m[11] +
        m[1] * m[7] * m[10] +
        m[5] * m[2] * m[11] -
        m[5] * m[3] * m[10] -
        m[9] * m[2] * m[7] +
        m[9] * m[3] * m[6];
    inv[7] =
        m[0] * m[6] * m[11] -
        m[0] * m[7] * m[10] -
        m[4] * m[2] * m[11] +
        m[4] * m[3] * m[10] +
        m[8] * m[2] * m[7] -
        m[8] * m[3] * m[6];
    inv[11] =
        -m[0] * m[5] * m[11] +
        m[0] * m[7] * m[9] +
        m[4] * m[1] * m[11] -
        m[4] * m[3] * m[9] -
        m[8] * m[1] * m[7] +
        m[8] * m[3] * m[5];
    inv[15] =
        m[0] * m[5] * m[10] -
        m[0] * m[6] * m[9] -
        m[4] * m[1] * m[10] +
        m[4] * m[2] * m[9] +
        m[8] * m[1] * m[6] -
        m[8] * m[2] * m[5];
    double det = m[0] * inv[0] + m[1] * inv[4] + m[2] * inv[8] + m[3] * inv[12];
    if (det.abs() < 1e-12) return Mat4.identity();
    det = 1.0 / det;
    for (int i = 0; i < 16; i++) {
      inv[i] *= det;
    }
    return Mat4()..m.setAll(0, inv);
  }

  List<double> transformVec4(double x, double y, double z, double w) {
    return [
      m[0] * x + m[4] * y + m[8] * z + m[12] * w,
      m[1] * x + m[5] * y + m[9] * z + m[13] * w,
      m[2] * x + m[6] * y + m[10] * z + m[14] * w,
      m[3] * x + m[7] * y + m[11] * z + m[15] * w,
    ];
  }
}
