import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'glass_controls.dart';

class TreeTopHud extends StatelessWidget {
  final bool isCompact;
  final bool soundEnabled;
  final bool autoOrbit;
  final VoidCallback onToggleSound;
  final VoidCallback onToggleAutoOrbit;
  final VoidCallback onResetView;

  const TreeTopHud({
    super.key,
    required this.isCompact,
    required this.soundEnabled,
    required this.autoOrbit,
    required this.onToggleSound,
    required this.onToggleAutoOrbit,
    required this.onResetView,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 16 : 26,
          vertical: isCompact ? 16 : 22,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Row(
              children: [
                GlassIconButton(
                  active: soundEnabled,
                  tooltip: 'Toggle Chime Sound',
                  icon: soundEnabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  onTap: onToggleSound,
                ),
                const SizedBox(width: 8),
                GlassIconButton(
                  active: autoOrbit,
                  tooltip: 'Auto-Rotate',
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
    );
  }
}

class TreeHintBanner extends StatelessWidget {
  final bool isCompact;
  final bool dismissed;

  const TreeHintBanner({
    super.key,
    required this.isCompact,
    required this.dismissed,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: isCompact ? 84 : 96,
      left: 16,
      right: 16,
      child: IgnorePointer(
        child: Center(
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 700),
            opacity: dismissed ? 0.0 : 1.0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 700),
              offset: dismissed ? const Offset(0, 0.25) : Offset.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 13 : 16,
                      vertical: isCompact ? 7 : 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x8A0C0F13),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0x1AFFF8EB)),
                    ),
                    child: Text(
                      'Drag to orbit · Touch any ornament or star to sparkle',
                      style: TextStyle(
                        fontSize: isCompact ? 11.5 : 12.5,
                        letterSpacing: 0.4,
                        color: const Color(0xFFF6F3EC).withValues(alpha: 0.82),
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

class TreeControlDock extends StatelessWidget {
  final bool isCompact;
  final int activePaletteIdx;
  final int lightMode;
  final bool snowEnabled;
  final bool breezeEnabled;
  final ValueChanged<int> onSelectPalette;
  final ValueChanged<int> onSelectLightMode;
  final VoidCallback onToggleSnow;
  final VoidCallback onToggleBreeze;
  final VoidCallback onTriggerSparkle;

  const TreeControlDock({
    super.key,
    required this.isCompact,
    required this.activePaletteIdx,
    required this.lightMode,
    required this.snowEnabled,
    required this.breezeEnabled,
    required this.onSelectPalette,
    required this.onSelectLightMode,
    required this.onToggleSnow,
    required this.onToggleBreeze,
    required this.onTriggerSparkle,
  });

  static const _paletteConfigs = [
    (
      tooltip: 'Warm Champagne',
      colors: [Color(0xFFFFF5D6), Color(0xFFD49B42), Color(0xFF6D4714)],
    ),
    (
      tooltip: 'Nordic Crimson & Gold',
      colors: [Color(0xFFFF8F85), Color(0xFFB8252A), Color(0xFF4A0C12)],
    ),
    (
      tooltip: 'Winter Frost & Silver',
      colors: [Color(0xFFFFFFFF), Color(0xFF9FC9F5), Color(0xFF2B4A73)],
    ),
    (
      tooltip: 'Emerald Aurora',
      colors: [Color(0xFFB5FFDF), Color(0xFF22A878), Color(0xFF0C4438)],
    ),
  ];

  static const _lightModes = ['Twinkle', 'Cascade', 'Breathe', 'Spiral'];

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: isCompact ? 14 : 22,
      left: 12,
      right: 12,
      child: SafeArea(
        top: false,
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(isCompact ? 22 : 999),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 10 : 12,
                  vertical: isCompact ? 7 : 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x8F0F1216),
                  borderRadius: BorderRadius.circular(isCompact ? 22 : 999),
                  border: Border.all(color: const Color(0x1FFFF8EB)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x73000000),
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
                      for (int i = 0; i < _paletteConfigs.length; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        PaletteSwatch(
                          active: activePaletteIdx == i,
                          colors: _paletteConfigs[i].colors,
                          tooltip: _paletteConfigs[i].tooltip,
                          onTap: () => onSelectPalette(i),
                        ),
                      ],
                      _dockDivider(),
                      for (int i = 0; i < _lightModes.length; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        ModePill(
                          label: _lightModes[i],
                          active: lightMode == i,
                          compact: isCompact,
                          onTap: () => onSelectLightMode(i),
                        ),
                      ],
                      _dockDivider(),
                      ModePill(
                        label: 'Snow',
                        icon: Icons.ac_unit_rounded,
                        active: snowEnabled,
                        compact: isCompact,
                        onTap: onToggleSnow,
                      ),
                      const SizedBox(width: 4),
                      ModePill(
                        label: 'Breeze',
                        icon: Icons.air_rounded,
                        active: breezeEnabled,
                        compact: isCompact,
                        onTap: onToggleBreeze,
                      ),
                      const SizedBox(width: 6),
                      PrimarySparkleButton(
                        compact: isCompact,
                        onTap: onTriggerSparkle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dockDivider() {
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 7),
      color: const Color(0x1FFFF8EB),
    );
  }
}
