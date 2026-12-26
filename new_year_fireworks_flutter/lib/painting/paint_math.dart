typedef ProjectFn = (double sx, double sy, double depth)? Function(double x, double y, double z);

double smoothstep(double e0, double e1, double x) {
  final t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
  return t * t * (3.0 - 2.0 * t);
}

double fract(double x) => x - x.floorToDouble();
