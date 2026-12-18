import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_icons.dart';
import 'app_text_styles.dart';
import 'tokens.dart';

/// Semantic tone for a [StatusBadge].
enum StatusTone { neutral, info, accent, success, warning, danger }

/// Pill badge combining an icon and a text label (`AGENTS.md` §84).
///
/// Never communicates state by colour alone: both [icon] and [label] are
/// required so screen readers and greyscale users perceive the same meaning.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    required this.icon,
    this.tone = StatusTone.neutral,
    super.key,
  });

  /// Short human-readable state label.
  final String label;

  /// Icon paired with [label].
  final IconData icon;

  /// Visual emphasis derived from [AppColors].
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final Color foreground = switch (tone) {
      StatusTone.neutral => colors.onSurfaceMuted,
      StatusTone.info => colors.primary,
      StatusTone.accent => colors.secondary,
      StatusTone.success => colors.success,
      StatusTone.warning => colors.warning,
      StatusTone.danger => colors.danger,
    };

    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AppIcon(icon, size: 14, color: foreground),
          const SizedBox(width: AppSpacing.xxs + 2),
          Text(
            label,
            style: context.textStyles.labelMedium.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
