import 'dart:math' as math;
import 'dart:ui';

class Rgb {
  double r, g, b;
  Rgb(this.r, this.g, this.b);

  Rgb copy() => Rgb(r, g, b);

  void lerpTo(Rgb target, double k) {
    r += (target.r - r) * k;
    g += (target.g - g) * k;
    b += (target.b - b) * k;
  }

  /// Convert linear-space HDR-ish RGB to sRGB Color with ACES Filmic tone mapping.
  Color toAcesColor([double alpha = 1.0, double exposure = 1.18]) {
    double map(double x) {
      final v = x * exposure;
      final mapped = ((v * (2.51 * v + 0.03)) / (v * (2.43 * v + 0.59) + 0.14))
          .clamp(0.0, 1.0);
      return math.pow(mapped, 1.0 / 2.2).toDouble();
    }

    return Color.fromRGBO(
      (map(r) * 255).round().clamp(0, 255),
      (map(g) * 255).round().clamp(0, 255),
      (map(b) * 255).round().clamp(0, 255),
      alpha.clamp(0.0, 1.0),
    );
  }

  Color toAdditiveColor([double alpha = 1.0]) {
    final a = alpha.clamp(0.0, 1.0);
    return Color.fromRGBO(
      ((r * a).clamp(0.0, 1.0) * 255).round(),
      ((g * a).clamp(0.0, 1.0) * 255).round(),
      ((b * a).clamp(0.0, 1.0) * 255).round(),
      1.0,
    );
  }
}

class TreePalette {
  final String name;
  final Rgb bgTop;
  final Rgb bgMid;
  final Rgb bgBot;
  final Rgb fairyA;
  final Rgb fairyB;
  final Rgb fairyC;
  final Rgb starColor;
  final double frostAmount;
  final List<Rgb> ornaments;

  TreePalette({
    required this.name,
    required this.bgTop,
    required this.bgMid,
    required this.bgBot,
    required this.fairyA,
    required this.fairyB,
    required this.fairyC,
    required this.starColor,
    required this.frostAmount,
    required this.ornaments,
  });
}

final List<TreePalette> kPalettes = [
  TreePalette(
    name: 'Warm Champagne',
    bgTop: Rgb(0.038, 0.030, 0.020),
    bgMid: Rgb(0.072, 0.058, 0.038),
    bgBot: Rgb(0.026, 0.021, 0.015),
    fairyA: Rgb(1.00, 0.82, 0.48),
    fairyB: Rgb(1.00, 0.94, 0.78),
    fairyC: Rgb(0.98, 0.66, 0.34),
    starColor: Rgb(1.00, 0.92, 0.72),
    frostAmount: 0.08,
    ornaments: [
      Rgb(0.72, 0.56, 0.24),
      Rgb(0.52, 0.045, 0.055), // deep cranberry red
      Rgb(0.78, 0.75, 0.70), // frosted pearl white
      Rgb(0.66, 0.30, 0.18), // warm rose copper
      Rgb(0.035, 0.28, 0.18), // deep forest emerald
      Rgb(0.76, 0.64, 0.34), // warm pale brass
    ],
  ),
  TreePalette(
    name: 'Nordic Crimson',
    bgTop: Rgb(0.036, 0.018, 0.020),
    bgMid: Rgb(0.068, 0.032, 0.034),
    bgBot: Rgb(0.024, 0.012, 0.014),
    fairyA: Rgb(1.00, 0.72, 0.36),
    fairyB: Rgb(1.00, 0.30, 0.22),
    fairyC: Rgb(1.00, 0.88, 0.60),
    starColor: Rgb(1.00, 0.84, 0.48),
    frostAmount: 0.05,
    ornaments: [
      Rgb(0.58, 0.030, 0.042),
      Rgb(0.72, 0.52, 0.18),
      Rgb(0.38, 0.020, 0.038),
      Rgb(0.80, 0.76, 0.70),
      Rgb(0.64, 0.26, 0.12),
      Rgb(0.040, 0.28, 0.14),
    ],
  ),
  TreePalette(
    name: 'Winter Frost',
    bgTop: Rgb(0.018, 0.028, 0.052),
    bgMid: Rgb(0.036, 0.056, 0.095),
    bgBot: Rgb(0.014, 0.022, 0.038),
    fairyA: Rgb(0.70, 0.88, 1.00),
    fairyB: Rgb(0.98, 0.98, 0.95),
    fairyC: Rgb(0.42, 0.72, 1.00),
    starColor: Rgb(0.92, 0.97, 1.00),
    frostAmount: 0.55,
    ornaments: [
      Rgb(0.68, 0.74, 0.82),
      Rgb(0.055, 0.22, 0.58),
      Rgb(0.38, 0.60, 0.86),
      Rgb(0.82, 0.84, 0.88),
      Rgb(0.52, 0.56, 0.66),
      Rgb(0.18, 0.42, 0.78),
    ],
  ),
  TreePalette(
    name: 'Emerald Aurora',
    bgTop: Rgb(0.014, 0.034, 0.036),
    bgMid: Rgb(0.026, 0.064, 0.062),
    bgBot: Rgb(0.010, 0.024, 0.024),
    fairyA: Rgb(0.38, 0.96, 0.72),
    fairyB: Rgb(1.00, 0.86, 0.50),
    fairyC: Rgb(0.28, 0.76, 0.96),
    starColor: Rgb(0.94, 0.98, 0.76),
    frostAmount: 0.18,
    ornaments: [
      Rgb(0.040, 0.40, 0.26),
      Rgb(0.70, 0.54, 0.20),
      Rgb(0.075, 0.42, 0.50),
      Rgb(0.78, 0.80, 0.74),
      Rgb(0.040, 0.26, 0.20),
      Rgb(0.32, 0.68, 0.56),
    ],
  ),
];

class LivePalette {
  final Rgb bgTop;
  final Rgb bgMid;
  final Rgb bgBot;
  final Rgb fairyA;
  final Rgb fairyB;
  final Rgb fairyC;
  final Rgb starColor;
  double frostAmount;
  final List<Rgb> ornaments;

  LivePalette.from(TreePalette p)
    : bgTop = p.bgTop.copy(),
      bgMid = p.bgMid.copy(),
      bgBot = p.bgBot.copy(),
      fairyA = p.fairyA.copy(),
      fairyB = p.fairyB.copy(),
      fairyC = p.fairyC.copy(),
      starColor = p.starColor.copy(),
      frostAmount = p.frostAmount,
      ornaments = p.ornaments.map((o) => o.copy()).toList();

  void lerpTo(TreePalette tp, double k) {
    bgTop.lerpTo(tp.bgTop, k);
    bgMid.lerpTo(tp.bgMid, k);
    bgBot.lerpTo(tp.bgBot, k);
    fairyA.lerpTo(tp.fairyA, k);
    fairyB.lerpTo(tp.fairyB, k);
    fairyC.lerpTo(tp.fairyC, k);
    starColor.lerpTo(tp.starColor, k);
    frostAmount += (tp.frostAmount - frostAmount) * k;
    for (int i = 0; i < ornaments.length; i++) {
      ornaments[i].lerpTo(tp.ornaments[i], k);
    }
  }
}
