import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../palettes.dart';
import '../scene/fireworks_scene.dart';
import 'paint_math.dart';

void paintSkyAndStars(
  Canvas canvas,
  double w,
  double h,
  FireworksScene scene,
  ProjectFn project,
  LivePalette pal,
  double t,
) {
  final rect = Rect.fromLTWH(0, 0, w, h);
  final skyPaint = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        pal.skyTop.toAcesColor(),
        pal.skyHor.toAcesColor(),
      ],
      stops: const [0.0, 0.72],
    ).createShader(rect);
  canvas.drawRect(rect, skyPaint);

  // Ambient sky glow from active bursts
  for (final f in scene.flashes) {
    final env = math.pow(1.0 - f.age / f.life, 2.2) * f.intensity;
    if (env <= 0.01) continue;
    final p = project(f.x, f.y, f.z);
    if (p == null) continue;
    final r = h * 0.44;
    final col = Rgb(f.r, f.g, f.b).toAdditiveColor((env * 0.14).clamp(0.0, 0.24));
    canvas.drawCircle(
      Offset(p.$1, p.$2),
      r,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(colors: [col, Colors.transparent]).createShader(
          Rect.fromCircle(center: Offset(p.$1, p.$2), radius: r),
        ),
    );
  }

  // Drifting high-altitude cloud wisps illuminated by nearby bursts
  for (int i = 0; i < 6; i++) {
    final cx = ((0.12 + i * 0.16 + t * 0.004) % 1.12 - 0.06) * w;
    final cy = (0.14 + (i % 3) * 0.09) * h;
    final cw = w * (0.28 + (i % 2) * 0.10);
    final ch = h * 0.075;
    double rBoost = 0.0, gBoost = 0.0, bBoost = 0.0;
    for (final f in scene.flashes) {
      final env = math.pow(1.0 - f.age / f.life, 2.2) * f.intensity;
      if (env <= 0.01) continue;
      final fp = project(f.x, f.y, f.z);
      if (fp == null) continue;
      final dx = (fp.$1 - cx) / w;
      final dy = (fp.$2 - cy) / h;
      final atten = env * math.exp(-(dx * dx + dy * dy) * 7.5);
      rBoost += f.r * atten * 0.18;
      gBoost += f.g * atten * 0.18;
      bBoost += f.b * atten * 0.18;
    }
    final cloudCol = Rgb(
      pal.skyHor.r * 1.45 + rBoost,
      pal.skyHor.g * 1.45 + gBoost,
      pal.skyHor.b * 1.55 + bBoost,
    ).toAcesColor(0.28);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: cw, height: ch),
      Paint()
        ..shader = RadialGradient(
          colors: [cloudCol, Colors.transparent],
        ).createShader(Rect.fromCenter(center: Offset(cx, cy), width: cw, height: ch)),
    );
  }

  // Twinkling night stars
  final starPaint = Paint();
  for (final s in scene.skyStars) {
    final p = project(s.x, s.y, s.z);
    if (p == null) continue;
    final tw = 0.45 + 0.55 * math.sin(t * 2.2 + s.phase);
    starPaint.color = const Color(0xFFEAF2FF).withValues(alpha: (0.24 + 0.44 * tw).clamp(0.0, 0.85));
    canvas.drawCircle(Offset(p.$1, p.$2), s.size * 1.25, starPaint);
  }
}

void paintSkyline(
  Canvas canvas,
  FireworksScene scene,
  ProjectFn project,
  LivePalette pal,
  double t,
) {
  final facePaint = Paint()..isAntiAlias = true;
  final windowPaint = Paint()..isAntiAlias = false;

  // Harbour seawall along z = -16.5..-20.5 + promenade lamps
  final sw0 = project(-31.0, 0.0, -16.5);
  final sw1 = project(31.0, 0.0, -16.5);
  final sw2 = project(31.0, 0.36, -16.5);
  final sw3 = project(-31.0, 0.36, -16.5);
  if (sw0 != null && sw1 != null && sw2 != null && sw3 != null) {
    facePaint.color = const Color(0xFF0A0D16);
    canvas.drawPath(
      Path()
        ..moveTo(sw0.$1, sw0.$2)
        ..lineTo(sw1.$1, sw1.$2)
        ..lineTo(sw2.$1, sw2.$2)
        ..lineTo(sw3.$1, sw3.$2)
        ..close(),
      facePaint,
    );
  }
  for (double lx = -24.0; lx <= 24.0; lx += 3.0) {
    final lp = project(lx, 0.44, -16.6);
    if (lp != null) {
      canvas.drawCircle(
        Offset(lp.$1, lp.$2),
        2.2,
        Paint()..color = pal.cityAccent.toAcesColor(0.92),
      );
    }
  }

  for (final b in scene.buildings) {
    final hw = b.width * 0.5;
    final hd = b.depth * 0.5;
    final x0 = b.x - hw;
    final x1 = b.x + hw;
    final zFront = b.z + hd;
    final zBack = b.z - hd;

    double flashR = 0.0, flashG = 0.0, flashB = 0.0;
    for (final f in scene.flashes) {
      final env = math.pow(1.0 - f.age / f.life, 2.2) * f.intensity;
      if (env <= 0.01) continue;
      final dx = f.x - b.x;
      final dy = f.y - b.height * 0.7;
      final dz = f.z - zFront;
      final distSq = dx * dx + dy * dy + dz * dz;
      final atten = env / (1.0 + distSq * 0.0075);
      flashR += f.r * atten * 0.065;
      flashG += f.g * atten * 0.065;
      flashB += f.b * atten * 0.065;
    }

    final f00 = project(x0, 0.0, zFront);
    final f10 = project(x1, 0.0, zFront);
    final f11 = project(x1, b.height, zFront);
    final f01 = project(x0, b.height, zFront);
    if (f00 == null || f10 == null || f11 == null || f01 == null) continue;

    facePaint.color = Rgb(
      0.010 * b.shade + flashR,
      0.014 * b.shade + flashG,
      0.026 * b.shade + flashB,
    ).toAcesColor();
    canvas.drawPath(
      Path()
        ..moveTo(f00.$1, f00.$2)
        ..lineTo(f10.$1, f10.$2)
        ..lineTo(f11.$1, f11.$2)
        ..lineTo(f01.$1, f01.$2)
        ..close(),
      facePaint,
    );

    final camX = scene.lastCamPos.x;
    if (camX < x0) {
      final b00 = project(x0, 0.0, zBack);
      final b01 = project(x0, b.height, zBack);
      if (b00 != null && b01 != null) {
        facePaint.color = Rgb(
          0.007 * b.shade + flashR * 0.55,
          0.010 * b.shade + flashG * 0.55,
          0.020 * b.shade + flashB * 0.55,
        ).toAcesColor();
        canvas.drawPath(
          Path()
            ..moveTo(b00.$1, b00.$2)
            ..lineTo(f00.$1, f00.$2)
            ..lineTo(f01.$1, f01.$2)
            ..lineTo(b01.$1, b01.$2)
            ..close(),
          facePaint,
        );
      }
    } else if (camX > x1) {
      final b10 = project(x1, 0.0, zBack);
      final b11 = project(x1, b.height, zBack);
      if (b10 != null && b11 != null) {
        facePaint.color = Rgb(
          0.007 * b.shade + flashR * 0.55,
          0.010 * b.shade + flashG * 0.55,
          0.020 * b.shade + flashB * 0.55,
        ).toAcesColor();
        canvas.drawPath(
          Path()
            ..moveTo(f10.$1, f10.$2)
            ..lineTo(b10.$1, b10.$2)
            ..lineTo(b11.$1, b11.$2)
            ..lineTo(f11.$1, f11.$2)
            ..close(),
          facePaint,
        );
      }
    }

    // Lit window grid
    final screenW = (f10.$1 - f00.$1).abs();
    final screenH = (f00.$2 - f01.$2).abs();
    if (screenW > 8 && screenH > 12) {
      final winW = math.max(1.2, screenW / (b.windowCols * 2.1));
      final winH = math.max(1.2, screenH / (b.windowRows * 2.3));
      for (int r = 0; r < b.windowRows; r++) {
        final v = (r + 0.6) / (b.windowRows + 0.4);
        final wy = b.height * v;
        for (int c = 0; c < b.windowCols; c++) {
          final hVal = fract(math.sin((r * 37.0 + c * 17.0 + b.seed * 913.0)) * 43758.5);
          if (hVal < 0.48) continue;
          final u = (c + 0.5) / b.windowCols;
          final wx = x0 + b.width * (0.12 + 0.76 * u);
          final wp = project(wx, wy, zFront + 0.004);
          if (wp == null) continue;
          final isCool = fract(hVal * 13.7) > 0.75;
          final col = isCool
              ? const Color(0xFF9ECCFF).withValues(alpha: 0.72)
              : pal.cityAccent.toAcesColor(0.76);
          windowPaint.color = col;
          canvas.drawRect(
            Rect.fromCenter(center: Offset(wp.$1, wp.$2), width: winW, height: winH),
            windowPaint,
          );
        }
      }
    }

    // Spire & beacon
    if (b.spireHeight > 0.0) {
      final base = project(b.x, b.height, b.z);
      final tip = project(b.x, b.height + b.spireHeight, b.z);
      if (base != null && tip != null) {
        canvas.drawLine(
          Offset(base.$1, base.$2),
          Offset(tip.$1, tip.$2),
          Paint()
            ..color = const Color(0xFF394258)
            ..strokeWidth = 1.4,
        );
        if (b.hasBeacon) {
          final pulse = 0.25 + 0.75 * math.pow(0.5 + 0.5 * math.sin(t * 2.4 + b.seed * 18.0), 4.0);
          canvas.drawCircle(
            Offset(tip.$1, tip.$2),
            2.4,
            Paint()..color = const Color(0xFFFF3832).withValues(alpha: pulse.clamp(0.18, 0.95)),
          );
        }
      }
    }
  }
}

void paintShips(
  Canvas canvas,
  FireworksScene scene,
  ProjectFn project,
  LivePalette pal,
  double t,
) {
  final facePaint = Paint()..isAntiAlias = true;

  for (final s in scene.ships) {
    final dir = s.speed >= 0 ? 1.0 : -1.0;
    final bob = math.sin(t * 1.4 + s.phase) * 0.025;
    final y0 = bob.clamp(-0.02, 0.04);
    final hullTop = y0 + s.height * 0.65;
    final hl = s.length * 0.5;
    final hw = s.width * 0.5;
    final zF = s.z + hw;
    final zB = s.z - hw;

    // Gentle V-wake trailing behind stern
    final sternX = s.x - dir * hl;
    final wakeEnd1 = project(sternX - dir * 1.8, 0.01, s.z - 0.55);
    final wakeEnd2 = project(sternX - dir * 1.8, 0.01, s.z + 0.55);
    final wakeStart = project(sternX, 0.01, s.z);
    if (wakeStart != null && wakeEnd1 != null && wakeEnd2 != null) {
      final wakePaint = Paint()
        ..color = const Color(0xFF9BB4DC).withValues(alpha: 0.14)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(wakeStart.$1, wakeStart.$2), Offset(wakeEnd1.$1, wakeEnd1.$2), wakePaint);
      canvas.drawLine(Offset(wakeStart.$1, wakeStart.$2), Offset(wakeEnd2.$1, wakeEnd2.$2), wakePaint);
    }

    // Tapered 3D ship hull (bow slightly angled forward)
    final bowTip = s.x + dir * (hl + 0.25);
    final stern = s.x - dir * hl;
    final h00 = project(stern, y0, zF);
    final h10 = project(s.x + dir * (hl * 0.72), y0, zF);
    final hBow = project(bowTip, y0 + s.height * 0.35, s.z);
    final h11 = project(s.x + dir * (hl * 0.85), hullTop, zF);
    final h01 = project(stern, hullTop, zF);
    final hBackTop = project(stern, hullTop, zB);
    if (h00 == null || h10 == null || h11 == null || h01 == null) continue;

    // Hull deck top
    if (hBackTop != null && hBow != null) {
      facePaint.color = const Color(0xFF202736);
      canvas.drawPath(
        Path()
          ..moveTo(h01.$1, h01.$2)
          ..lineTo(h11.$1, h11.$2)
          ..lineTo(hBow.$1, hBow.$2)
          ..lineTo(hBackTop.$1, hBackTop.$2)
          ..close(),
        facePaint,
      );
    }

    // Hull side
    facePaint.color = const Color(0xFF131824);
    final hullPath = Path()
      ..moveTo(h00.$1, h00.$2)
      ..lineTo(h10.$1, h10.$2);
    if (hBow != null) hullPath.lineTo(hBow.$1, hBow.$2);
    hullPath
      ..lineTo(h11.$1, h11.$2)
      ..lineTo(h01.$1, h01.$2)
      ..close();
    canvas.drawPath(hullPath, facePaint);

    // Superstructure / Lit Cabin
    final cabStart = s.isFerry ? s.x - dir * hl * 0.55 : s.x - dir * hl * 0.75;
    final cabEnd = s.isFerry ? s.x + dir * hl * 0.55 : s.x - dir * hl * 0.15;
    final cabTop = hullTop + s.height * (s.isFerry ? 0.65 : 0.95);
    final c00 = project(cabStart, hullTop, zF - 0.08);
    final c10 = project(cabEnd, hullTop, zF - 0.08);
    final c11 = project(cabEnd, cabTop, zF - 0.08);
    final c01 = project(cabStart, cabTop, zF - 0.08);
    if (c00 != null && c10 != null && c11 != null && c01 != null) {
      facePaint.color = const Color(0xFF262E40);
      canvas.drawPath(
        Path()
          ..moveTo(c00.$1, c00.$2)
          ..lineTo(c10.$1, c10.$2)
          ..lineTo(c11.$1, c11.$2)
          ..lineTo(c01.$1, c01.$2)
          ..close(),
        facePaint,
      );

      // Warm glowing cabin windows
      final winCount = s.isFerry ? 6 : 3;
      final winPaint = Paint()..color = pal.cityAccent.toAcesColor(0.88);
      for (int wIdx = 0; wIdx < winCount; wIdx++) {
        final u = (wIdx + 0.5) / winCount;
        final wx = cabStart + (cabEnd - cabStart) * u;
        final wp = project(wx, (hullTop + cabTop) * 0.5, zF - 0.07);
        if (wp != null) {
          canvas.drawRect(
            Rect.fromCenter(center: Offset(wp.$1, wp.$2), width: 2.6, height: 1.8),
            winPaint,
          );
        }
      }
    }

    // Navigation lights (stern white, bow green/red)
    final bowLight = project(bowTip, y0 + s.height * 0.45, s.z);
    if (bowLight != null) {
      canvas.drawCircle(
        Offset(bowLight.$1, bowLight.$2),
        1.9,
        Paint()..color = dir > 0 ? const Color(0xFF5CFF9B) : const Color(0xFFFF5252),
      );
    }
    final sternLight = project(stern, hullTop + 0.08, s.z);
    if (sternLight != null) {
      canvas.drawCircle(
        Offset(sternLight.$1, sternLight.$2),
        1.7,
        Paint()..color = const Color(0xFFFFF0C8),
      );
    }
  }
}

void paintBarges(
  Canvas canvas,
  FireworksScene scene,
  ProjectFn project,
  LivePalette pal,
  double t,
) {
  final facePaint = Paint()..isAntiAlias = true;
  final camX = scene.lastCamPos.x;

  void drawBox3D(
    double cx,
    double y0,
    double cz,
    double sx,
    double sy,
    double sz,
    Color frontCol,
    Color sideCol,
    Color topCol,
  ) {
    final hx = sx * 0.5, hz = sz * 0.5, y1 = y0 + sy;
    final x0 = cx - hx, x1 = cx + hx, zF = cz + hz, zB = cz - hz;
    final f00 = project(x0, y0, zF), f10 = project(x1, y0, zF);
    final f11 = project(x1, y1, zF), f01 = project(x0, y1, zF);
    final b01 = project(x0, y1, zB), b11 = project(x1, y1, zB);
    if (f00 == null || f10 == null || f11 == null || f01 == null) return;

    // Top face
    if (b01 != null && b11 != null) {
      facePaint.color = topCol;
      canvas.drawPath(
        Path()
          ..moveTo(f01.$1, f01.$2)
          ..lineTo(f11.$1, f11.$2)
          ..lineTo(b11.$1, b11.$2)
          ..lineTo(b01.$1, b01.$2)
          ..close(),
        facePaint,
      );
    }

    // Side face
    if (camX < x0) {
      final b00 = project(x0, y0, zB);
      if (b00 != null && b01 != null) {
        facePaint.color = sideCol;
        canvas.drawPath(
          Path()
            ..moveTo(b00.$1, b00.$2)
            ..lineTo(f00.$1, f00.$2)
            ..lineTo(f01.$1, f01.$2)
            ..lineTo(b01.$1, b01.$2)
            ..close(),
          facePaint,
        );
      }
    } else if (camX > x1) {
      final b10 = project(x1, y0, zB);
      if (b10 != null && b11 != null) {
        facePaint.color = sideCol;
        canvas.drawPath(
          Path()
            ..moveTo(f10.$1, f10.$2)
            ..lineTo(b10.$1, b10.$2)
            ..lineTo(b11.$1, b11.$2)
            ..lineTo(f11.$1, f11.$2)
            ..close(),
          facePaint,
        );
      }
    }

    // Front face
    facePaint.color = frontCol;
    canvas.drawPath(
      Path()
        ..moveTo(f00.$1, f00.$2)
        ..lineTo(f10.$1, f10.$2)
        ..lineTo(f11.$1, f11.$2)
        ..lineTo(f01.$1, f01.$2)
        ..close(),
      facePaint,
    );
  }

  for (final b in scene.barges) {
    final bob = math.sin(t * 1.6 + b.idx * 1.3) * 0.018;
    final yBase = bob;

    // Waterline foam / ripple hugging the boat hull
    final wL = project(b.x - 1.15, 0.01, b.z + 0.50);
    final wR = project(b.x + 1.15, 0.01, b.z + 0.50);
    if (wL != null && wR != null) {
      canvas.drawLine(
        Offset(wL.$1, wL.$2),
        Offset(wR.$1, wR.$2),
        Paint()
          ..color = const Color(0xFF9BB8E6).withValues(alpha: 0.24)
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    }

    // Tapered 3D launch boat hull (wider deck, angled bow/stern)
    final keelL = project(b.x - 0.92, yBase, b.z + 0.42);
    final keelR = project(b.x + 0.92, yBase, b.z + 0.42);
    final deckL = project(b.x - 1.12, yBase + 0.24, b.z + 0.48);
    final deckR = project(b.x + 1.12, yBase + 0.24, b.z + 0.48);
    final deckBL = project(b.x - 1.08, yBase + 0.24, b.z - 0.46);
    final deckBR = project(b.x + 1.08, yBase + 0.24, b.z - 0.46);

    if (keelL != null && keelR != null && deckL != null && deckR != null) {
      // Hull top deck
      if (deckBL != null && deckBR != null) {
        facePaint.color = const Color(0xFF2E364A);
        canvas.drawPath(
          Path()
            ..moveTo(deckL.$1, deckL.$2)
            ..lineTo(deckR.$1, deckR.$2)
            ..lineTo(deckBR.$1, deckBR.$2)
            ..lineTo(deckBL.$1, deckBL.$2)
            ..close(),
          facePaint,
        );
      }

      // Hull front wall
      facePaint.color = const Color(0xFF1F2636);
      canvas.drawPath(
        Path()
          ..moveTo(keelL.$1, keelL.$2)
          ..lineTo(keelR.$1, keelR.$2)
          ..lineTo(deckR.$1, deckR.$2)
          ..lineTo(deckL.$1, deckL.$2)
          ..close(),
        facePaint,
      );

      // Contrasting warm-gold / steel deck gunwale trim line
      canvas.drawLine(
        Offset(deckL.$1, deckL.$2),
        Offset(deckR.$1, deckR.$2),
        Paint()
          ..color = pal.cityAccent.toAcesColor(0.55)
          ..strokeWidth = 1.6,
      );
    }

    // Small lit control wheelhouse on the left end of the boat
    drawBox3D(
      b.x - 0.72,
      yBase + 0.24,
      b.z - 0.05,
      0.34,
      0.24,
      0.36,
      const Color(0xFF2C3448),
      const Color(0xFF1D2332),
      const Color(0xFF3A445C),
    );
    final cabWin = project(b.x - 0.72, yBase + 0.37, b.z + 0.14);
    if (cabWin != null) {
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cabWin.$1, cabWin.$2), width: 4.0, height: 2.2),
        Paint()..color = pal.cityAccent.toAcesColor(0.92),
      );
    }

    // Raised mortar rack platform
    drawBox3D(
      b.x + 0.14,
      yBase + 0.24,
      b.z,
      1.18,
      0.08,
      0.42,
      const Color(0xFF252C3D),
      const Color(0xFF181D29),
      const Color(0xFF343D52),
    );

    // Corner navigation lights
    for (final ox in [-1.02, 1.02]) {
      final np = project(b.x + ox, yBase + 0.29, b.z + 0.36);
      if (np != null) {
        canvas.drawCircle(
          Offset(np.$1, np.$2),
          7.0,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFFFF2C8).withValues(alpha: 0.75),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: Offset(np.$1, np.$2), radius: 7.0)),
        );
        canvas.drawCircle(
          Offset(np.$1, np.$2),
          2.2,
          Paint()..color = const Color(0xFFFFF8E2),
        );
      }
    }

    // 3 Vertical 3D Mortar Cannon Tubes + Glowing Brass Mouths on the rack
    final glowBoost = 0.28 + b.glow * 2.8;
    final mouthFront = Rgb(0.18 + 1.0 * glowBoost, 0.14 + 0.72 * glowBoost, 0.06 + 0.28 * glowBoost).toAcesColor();
    final mouthTop = Rgb(0.26 + 1.15 * glowBoost, 0.20 + 0.85 * glowBoost, 0.08 + 0.35 * glowBoost).toAcesColor();

    for (final ox in [-0.24, 0.14, 0.52]) {
      drawBox3D(
        b.x + ox,
        yBase + 0.32,
        b.z,
        0.20,
        0.34,
        0.20,
        const Color(0xFF2D3548),
        const Color(0xFF1C2230),
        const Color(0xFF3C465E),
      );
      drawBox3D(
        b.x + ox,
        yBase + 0.66,
        b.z,
        0.22,
        0.07,
        0.22,
        mouthFront,
        mouthFront,
        mouthTop,
      );

      if (b.glow > 0.08) {
        final mp = project(b.x + ox, yBase + 0.70, b.z);
        if (mp != null) {
          final r = (18.0 + b.glow * 14.0).clamp(10.0, 36.0);
          canvas.drawCircle(
            Offset(mp.$1, mp.$2),
            r,
            Paint()
              ..blendMode = BlendMode.plus
              ..shader = RadialGradient(
                colors: [
                  const Color(0xFFFFD878).withValues(alpha: (b.glow * 0.55).clamp(0.0, 0.85)),
                  Colors.transparent,
                ],
              ).createShader(Rect.fromCircle(center: Offset(mp.$1, mp.$2), radius: r)),
          );
        }
      }
    }
  }
}
