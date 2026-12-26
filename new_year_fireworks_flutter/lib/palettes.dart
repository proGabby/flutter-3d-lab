import 'dart:math' as math;
import 'dart:ui';

class Rgb {
  double r, g, b;
  Rgb(this.r, this.g, this.b);

  Rgb copy() => Rgb(r, g, b);

  void lerpFrom(Rgb target, double k) {
    r += (target.r - r) * k;
    g += (target.g - g) * k;
    b += (target.b - b) * k;
  }

  static double _aces(double x) {
    final a = x * (2.51 * x + 0.03);
    final b = x * (2.43 * x + 0.59) + 0.14;
    return (a / b).clamp(0.0, 1.0);
  }

  static double _srgb(double c) {
    return math.pow(c.clamp(0.0, 1.0), 1.0 / 2.2).toDouble();
  }

  Color toAcesColor([double alpha = 1.0]) {
    final rr = (_srgb(_aces(r)) * 255.0).round().clamp(0, 255);
    final gg = (_srgb(_aces(g)) * 255.0).round().clamp(0, 255);
    final bb = (_srgb(_aces(b)) * 255.0).round().clamp(0, 255);
    final aa = (alpha.clamp(0.0, 1.0) * 255.0).round().clamp(0, 255);
    return Color.fromARGB(aa, rr, gg, bb);
  }

  Color toAdditiveColor(double intensity) {
    final rr = ((r * intensity).clamp(0.0, 1.0) * 255.0).round();
    final gg = ((g * intensity).clamp(0.0, 1.0) * 255.0).round();
    final bb = ((b * intensity).clamp(0.0, 1.0) * 255.0).round();
    return Color.fromARGB(255, rr, gg, bb);
  }
}

class FireworkPalette {
  final String name;
  final Rgb skyTop;
  final Rgb skyHor;
  final Rgb cityAccent;
  final List<Rgb> bursts;

  const FireworkPalette({
    required this.name,
    required this.skyTop,
    required this.skyHor,
    required this.cityAccent,
    required this.bursts,
  });
}

final List<FireworkPalette> kFireworkPalettes = [
  FireworkPalette(
    name: 'Champagne Gold',
    skyTop: Rgb(0.002, 0.004, 0.014),
    skyHor: Rgb(0.014, 0.022, 0.048),
    cityAccent: Rgb(1.00, 0.78, 0.42),
    bursts: [
      Rgb(1.00, 0.80, 0.30),
      Rgb(1.00, 0.95, 0.72),
      Rgb(1.00, 0.48, 0.16),
      Rgb(1.00, 0.28, 0.38),
      Rgb(0.42, 0.76, 1.00),
    ],
  ),
  FireworkPalette(
    name: 'Midnight Sapphire',
    skyTop: Rgb(0.002, 0.005, 0.020),
    skyHor: Rgb(0.012, 0.026, 0.068),
    cityAccent: Rgb(0.58, 0.82, 1.00),
    bursts: [
      Rgb(0.20, 0.62, 1.00),
      Rgb(0.78, 0.94, 1.00),
      Rgb(1.00, 0.84, 0.38),
      Rgb(0.14, 0.94, 0.96),
      Rgb(0.96, 0.96, 1.00),
    ],
  ),
  FireworkPalette(
    name: 'Crimson Silk',
    skyTop: Rgb(0.007, 0.003, 0.013),
    skyHor: Rgb(0.028, 0.012, 0.032),
    cityAccent: Rgb(1.00, 0.52, 0.42),
    bursts: [
      Rgb(1.00, 0.14, 0.24),
      Rgb(1.00, 0.78, 0.28),
      Rgb(1.00, 0.42, 0.56),
      Rgb(0.28, 0.94, 0.88),
      Rgb(1.00, 0.92, 0.74),
    ],
  ),
  FireworkPalette(
    name: 'Royal Emerald',
    skyTop: Rgb(0.002, 0.009, 0.015),
    skyHor: Rgb(0.010, 0.034, 0.044),
    cityAccent: Rgb(0.46, 0.94, 0.76),
    bursts: [
      Rgb(0.12, 0.98, 0.60),
      Rgb(1.00, 0.82, 0.32),
      Rgb(0.18, 0.82, 1.00),
      Rgb(0.88, 1.00, 0.82),
      Rgb(1.00, 0.62, 0.26),
    ],
  ),
];

class LivePalette {
  final Rgb skyTop;
  final Rgb skyHor;
  final Rgb cityAccent;
  final List<Rgb> bursts;

  LivePalette.from(FireworkPalette p)
    : skyTop = p.skyTop.copy(),
      skyHor = p.skyHor.copy(),
      cityAccent = p.cityAccent.copy(),
      bursts = p.bursts.map((c) => c.copy()).toList();

  void lerpTo(FireworkPalette target, double k) {
    skyTop.lerpFrom(target.skyTop, k);
    skyHor.lerpFrom(target.skyHor, k);
    cityAccent.lerpFrom(target.cityAccent, k);
    for (int i = 0; i < bursts.length; i++) {
      bursts[i].lerpFrom(target.bursts[i], k);
    }
  }
}
