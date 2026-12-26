import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../scene/fireworks_models.dart';
import 'glass_controls.dart';

class FireworksTopHud extends StatelessWidget {
  final bool isCompact;
  final bool isExtraCompact;
  final bool isLandscapeCompact;
  final bool soundEnabled;
  final bool autoOrbit;
  final VoidCallback onToggleSound;
  final VoidCallback onToggleAutoOrbit;
  final VoidCallback onResetView;

  const FireworksTopHud({
    super.key,
    required this.isCompact,
    required this.isExtraCompact,
    required this.isLandscapeCompact,
    required this.soundEnabled,
    required this.autoOrbit,
    required this.onToggleSound,
    required this.onToggleAutoOrbit,
    required this.onResetView,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 14 : 24,
          vertical: isLandscapeCompact ? 8 : (isCompact ? 12 : 18),
        ),
        child: Row(
          crossAxisAlignment: isCompact
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '2027',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: isLandscapeCompact ? 16 : (isCompact ? 18 : 22),
                      letterSpacing: isCompact ? 4.2 : 6.0,
                      color: const Color(0xFFF7F4ED),
                      height: 1.1,
                      shadows: const [
                        Shadow(
                          color: Color(0xB8000000),
                          blurRadius: 18,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  if (!isExtraCompact && !isLandscapeCompact) ...[
                    const SizedBox(height: 3),
                    Text(
                      isCompact
                          ? 'LUMIÈRE · LAUNCH DECK'
                          : 'LUMIÈRE · INTERACTIVE LAUNCH DECK',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isCompact ? 9.5 : 11.0,
                        letterSpacing: isCompact ? 1.4 : 2.0,
                        color: const Color(0x9EF7F4ED),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              children: [
                GlassIconButton(
                  active: soundEnabled,
                  tooltip: 'Toggle Sound',
                  icon: soundEnabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  onTap: onToggleSound,
                ),
                const SizedBox(width: 8),
                GlassIconButton(
                  active: autoOrbit,
                  tooltip: 'Toggle Gentle Auto-Orbit',
                  icon: Icons.refresh_rounded,
                  onTap: onToggleAutoOrbit,
                ),
                const SizedBox(width: 8),
                GlassIconButton(
                  active: false,
                  tooltip: 'Reset View',
                  icon: Icons.center_focus_strong_outlined,
                  onTap: onResetView,
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class ChargeReticle extends StatelessWidget {
  final bool visible;
  final double x;
  final double y;
  final double level;

  const ChargeReticle({
    super.key,
    required this.visible,
    required this.x,
    required this.y,
    required this.level,
  });

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    final label = level >= 0.72
        ? 'SUPERNOVA SALVO'
        : (level >= 0.30 ? 'MEGA SHELL' : 'IGNITING FUSE');

    return Positioned(
      left: x - 72,
      top: y - 48,
      child: IgnorePointer(
        child: SizedBox(
          width: 144,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: CustomPaint(painter: _ChargeRingPainter(level)),
              ),
              Text(
                label,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 10.2,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.6,
                  color: Color(0xFFFAE0A2),
                  shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChargeRingPainter extends CustomPainter {
  final double level;
  _ChargeRingPainter(this.level);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    const radius = 40.0;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0x29FFF5DC),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi * 0.5,
      math.pi * 2 * level.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFF6CF73),
    );
  }

  @override
  bool shouldRepaint(covariant _ChargeRingPainter oldDelegate) =>
      oldDelegate.level != level;
}

class FireworksHintBanner extends StatelessWidget {
  final bool isCompact;
  final bool dismissed;

  const FireworksHintBanner({
    super.key,
    required this.isCompact,
    required this.dismissed,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: isCompact ? 130 : 138,
      left: 14,
      right: 14,
      child: IgnorePointer(
        child: Center(
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 650),
            opacity: dismissed ? 0.0 : 1.0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 650),
              offset: dismissed ? const Offset(0, 0.25) : Offset.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(isCompact ? 16 : 999),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 14 : 15,
                      vertical: isCompact ? 7 : 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x990A0D14),
                      borderRadius: BorderRadius.circular(isCompact ? 16 : 999),
                      border: Border.all(color: const Color(0x1FFFF8EB)),
                    ),
                    child: Text(
                      isCompact
                          ? 'Tap sky to fire · Hold for Mega Shell · Swipe for crackers · Pinch to zoom'
                          : 'Tap to fire · Hold to charge mega-shell · Swipe for crackers · Click any barge or pad 1–5',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isCompact ? 11.0 : 12.2,
                        letterSpacing: 0.3,
                        color: const Color(0xDBF7F4ED),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FireworksConsole extends StatelessWidget {
  final bool isCompact;
  final bool isExtraCompact;
  final bool isLandscapeCompact;
  final List<Barge> barges;
  final InteractMode interactMode;
  final int activePaletteIdx;
  final bool autoShow;
  final ValueChanged<int> onLaunchPad;
  final ValueChanged<InteractMode> onSelectInteractMode;
  final ValueChanged<int> onSelectPalette;
  final VoidCallback onToggleAutoShow;
  final VoidCallback onTriggerFinale;

  const FireworksConsole({
    super.key,
    required this.isCompact,
    required this.isExtraCompact,
    required this.isLandscapeCompact,
    required this.barges,
    required this.interactMode,
    required this.activePaletteIdx,
    required this.autoShow,
    required this.onLaunchPad,
    required this.onSelectInteractMode,
    required this.onSelectPalette,
    required this.onToggleAutoShow,
    required this.onTriggerFinale,
  });

  static const _paletteConfigs = [
    (
      tooltip: 'Champagne Gold',
      colors: [Color(0xFFFFF8DC), Color(0xFFE2AC49), Color(0xFF6B4310)],
    ),
    (
      tooltip: 'Midnight Sapphire',
      colors: [Color(0xFFE3F4FF), Color(0xFF3888FF), Color(0xFF102A66)],
    ),
    (
      tooltip: 'Crimson Silk',
      colors: [Color(0xFFFFC4BE), Color(0xFFE63950), Color(0xFF5E0D1D)],
    ),
    (
      tooltip: 'Royal Emerald',
      colors: [Color(0xFFC9FFE9), Color(0xFF1EC98F), Color(0xFF084A38)],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final mortarStrip = ClipRRect(
      borderRadius: BorderRadius.circular(
        isLandscapeCompact ? 999 : (isCompact ? 16 : 18),
      ),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 5 : 8,
            vertical: isCompact ? 5 : 6,
          ),
          decoration: BoxDecoration(
            color: const Color(0xA3090C13),
            borderRadius: BorderRadius.circular(
              isLandscapeCompact ? 999 : (isCompact ? 16 : 18),
            ),
            border: Border.all(color: const Color(0x21FFF8EB)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x73000000),
                blurRadius: 32,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: isCompact && !isLandscapeCompact
              ? Row(
                  children: [
                    for (int i = 0; i < barges.length; i++) ...[
                      if (i > 0) const SizedBox(width: 5),
                      Expanded(
                        child: _MortarPad(
                          index: i + 1,
                          label: barges[i].defaultShell.label,
                          fuseProgress: barges[i].fuseProgress,
                          fired: barges[i].firedFlash,
                          compact: true,
                          extraCompact: isExtraCompact,
                          onTap: () => onLaunchPad(i),
                        ),
                      ),
                    ],
                  ],
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < barges.length; i++) ...[
                        if (i > 0) const SizedBox(width: 7),
                        _MortarPad(
                          index: i + 1,
                          label: barges[i].defaultShell.label,
                          fuseProgress: barges[i].fuseProgress,
                          fired: barges[i].firedFlash,
                          compact: isCompact || isLandscapeCompact,
                          extraCompact: isExtraCompact,
                          onTap: () => onLaunchPad(i),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );

    final mainDock = ClipRRect(
      borderRadius: BorderRadius.circular(
        isLandscapeCompact ? 999 : (isCompact ? 18 : 999),
      ),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 8 : 11,
            vertical: isLandscapeCompact ? 4 : (isCompact ? 6 : 7),
          ),
          decoration: BoxDecoration(
            color: const Color(0x9E0A0D15),
            borderRadius: BorderRadius.circular(
              isLandscapeCompact ? 999 : (isCompact ? 18 : 999),
            ),
            border: Border.all(color: const Color(0x21FFF8EB)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x8F000000),
                blurRadius: 48,
                offset: Offset(0, 18),
              ),
            ],
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ModePill(
                  label: 'Fire',
                  icon: isExtraCompact
                      ? null
                      : Icons.local_fire_department_rounded,
                  active: interactMode == InteractMode.fire,
                  compact: isCompact || isLandscapeCompact,
                  onTap: () => onSelectInteractMode(InteractMode.fire),
                ),
                const SizedBox(width: 4),
                ModePill(
                  label: 'Orbit',
                  icon: isExtraCompact ? null : Icons.public_rounded,
                  active: interactMode == InteractMode.orbit,
                  compact: isCompact || isLandscapeCompact,
                  onTap: () => onSelectInteractMode(InteractMode.orbit),
                ),
                if (!isCompact) _dockDivider(),
                if (isCompact) const SizedBox(width: 6),
                for (int i = 0; i < _paletteConfigs.length; i++) ...[
                  if (i > 0) SizedBox(width: isExtraCompact ? 4 : 5),
                  PaletteSwatch(
                    active: activePaletteIdx == i,
                    colors: _paletteConfigs[i].colors,
                    tooltip: _paletteConfigs[i].tooltip,
                    onTap: () => onSelectPalette(i),
                  ),
                ],
                if (!isCompact) _dockDivider(),
                if (isCompact) const SizedBox(width: 6),
                ModePill(
                  label: 'Auto',
                  icon: isExtraCompact ? null : Icons.play_arrow_rounded,
                  active: autoShow,
                  compact: isCompact || isLandscapeCompact,
                  onTap: onToggleAutoShow,
                ),
                const SizedBox(width: 5),
                PrimaryFinaleButton(
                  compact: isCompact || isLandscapeCompact,
                  onTap: onTriggerFinale,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Positioned(
      bottom: isLandscapeCompact ? 8 : (isCompact ? 10 : 18),
      left: 8,
      right: 8,
      child: SafeArea(
        top: false,
        child: isLandscapeCompact
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [mortarStrip, const SizedBox(width: 8), mainDock],
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  mortarStrip,
                  SizedBox(height: isCompact ? 7 : 8),
                  mainDock,
                ],
              ),
      ),
    );
  }

  Widget _dockDivider() {
    return Container(
      width: 1,
      height: 20,
      margin: const EdgeInsets.symmetric(horizontal: 7),
      color: const Color(0x21FFF8EB),
    );
  }
}

class _MortarPad extends StatelessWidget {
  final int index;
  final String label;
  final double fuseProgress;
  final bool fired;
  final bool compact;
  final bool extraCompact;
  final VoidCallback onTap;

  const _MortarPad({
    required this.index,
    required this.label,
    required this.fuseProgress,
    required this.fired,
    required this.compact,
    required this.extraCompact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final igniting = fuseProgress > 0.0;
    return Listener(
      onPointerDown: (_) => onTap(),
      behavior: HitTestBehavior.opaque,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 42 : 34),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            color: fired
                ? const Color(0x8C704E18)
                : (igniting
                      ? const Color(0x8540220C)
                      : const Color(0x09FFFFFF)),
            border: Border.all(
              color: fired
                  ? const Color(0xD9FFECAC)
                  : (igniting
                        ? const Color(0xADFFAE48)
                        : const Color(0x1CFFF8EB)),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: extraCompact ? 2 : (compact ? 6 : 12),
                  vertical: compact ? 8 : 7,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!compact) ...[
                      Container(
                        width: 18,
                        height: 18,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0x17FFF8EB),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: const Color(0x24FFF8EB)),
                        ),
                        child: Text(
                          '$index',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFECC97B),
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: extraCompact
                              ? 10.4
                              : (compact ? 11.0 : 11.8),
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFFF7F4ED),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (igniting)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: fuseProgress.clamp(0.0, 1.0),
                    child: Container(
                      height: 2.5,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFFF7426), Color(0xFFFFE394)],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
