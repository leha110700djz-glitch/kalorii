import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Consistent icon style used across the app instead of emoji.
class AppIconBadge extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final bool withBackground;
  final Color? color;
  final Gradient? gradient;

  const AppIconBadge({
    super.key,
    required this.icon,
    this.size = 40,
    this.iconSize = 20,
    this.withBackground = true,
    this.color,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppTheme.primaryColor;

    final iconWidget = Icon(icon, size: iconSize, color: gradient != null ? Colors.white : fg);

    if (!withBackground) return iconWidget;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null ? fg.withValues(alpha: 0.10) : null,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: gradient == null ? fg.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.18),
        ),
      ),
      child: Center(child: iconWidget),
    );
  }
}


