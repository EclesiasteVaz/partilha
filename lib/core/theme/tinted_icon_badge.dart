import 'package:flutter/material.dart';

import 'app_icons.dart';
import 'tokens.dart';

/// Rounded square emblem pairing a tinted surface with a foreground [AppIcon].
///
/// Used across empty, loading, error and result states so every screen shares
/// one visual geometry instead of repeating container boilerplate.
class TintedIconBadge extends StatelessWidget {
  const TintedIconBadge({
    required this.icon,
    required this.color,
    this.size = 72,
    this.iconSize = AppIconSizes.lg,
    this.radius = AppRadii.md,
    this.borderColor,
    super.key,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double radius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? color),
      ),
      child: Center(
        child: AppIcon(icon, size: iconSize, color: color),
      ),
    );
  }
}
