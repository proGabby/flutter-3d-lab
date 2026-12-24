import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class GlassIconButton extends StatelessWidget {
  final bool active;
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const GlassIconButton({
    super.key,
    required this.active,
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: ClipOval(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active
                    ? const Color(0xAD221D14)
                    : const Color(0x8F0F1216),
                border: Border.all(
                  color: active
                      ? const Color(0x6BE6C47A)
                      : const Color(0x1FFFF8EB),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x47000000),
                    blurRadius: 20,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: 17,
                color: active
                    ? const Color(0xFFE6C47A)
                    : const Color(0xFFF6F3EC),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PaletteSwatch extends StatelessWidget {
  final bool active;
  final List<Color> colors;
  final String tooltip;
  final VoidCallback onTap;

  const PaletteSwatch({
    super.key,
    required this.active,
    required this.colors,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 24,
          height: 24,
          transform: Matrix4.diagonal3Values(
            active ? 1.1 : 1.0,
            active ? 1.1 : 1.0,
            1.0,
          ),
          transformAlignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.3, -0.3),
              colors: colors,
              stops: const [0.0, 0.65, 1.0],
            ),
            border: Border.all(
              color: active ? const Color(0xFFFFFAF0) : const Color(0x38FFFFFF),
              width: 1.5,
            ),
            boxShadow: active
                ? const [BoxShadow(color: Color(0x40FFF8EB), spreadRadius: 2)]
                : null,
          ),
        ),
      ),
    );
  }
}

class ModePill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool active;
  final bool compact;
  final VoidCallback onTap;

  const ModePill({
    super.key,
    required this.label,
    this.icon,
    required this.active,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 9 : 11,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: active ? const Color(0x1FFFF8EB) : Colors.transparent,
          border: Border.all(
            color: active ? const Color(0x2EFFF8EB) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: active
                    ? const Color(0xFFF6F3EC)
                    : const Color(0x9EF6F3EC),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: compact ? 11.5 : 12.2,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
                color: active
                    ? const Color(0xFFF6F3EC)
                    : const Color(0x9EF6F3EC),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PrimarySparkleButton extends StatelessWidget {
  final bool compact;
  final VoidCallback onTap;

  const PrimarySparkleButton({
    super.key,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 14,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF3DCA3), Color(0xFFD8AE5E)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x47E0B45C),
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome, size: 14, color: Color(0xFF16130D)),
            const SizedBox(width: 6),
            Text(
              'Sparkle',
              style: TextStyle(
                fontSize: compact ? 11.5 : 12.2,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF16130D),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
