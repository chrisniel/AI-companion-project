import 'package:flutter/material.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/color_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/typography.dart';

enum CompanionBadgeVariant {
  defaultStyle,
  accent,
  success,
  warning,
  danger,
  glass,
  neutral,
}

enum CompanionBadgeSize {
  sm,
  md,
}

/// Compact pill status badge matching Web `Badge.tsx` (strictly free of infinite tickers).
class CompanionBadge extends StatelessWidget {
  const CompanionBadge({
    super.key,
    required this.label,
    this.variant = CompanionBadgeVariant.defaultStyle,
    this.size = CompanionBadgeSize.md,
    this.dot = false,
    this.icon,
  });

  final String label;
  final CompanionBadgeVariant variant;
  final CompanionBadgeSize size;
  final bool dot;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final success = ext?.success ?? CompanionColors.success;
    final warning = ext?.warning ?? CompanionColors.warning;
    final danger = ext?.danger ?? CompanionColors.danger;

    late final Color bgColor;
    late final Color borderColor;
    late final Color fgColor;
    late final Color dotColor;

    switch (variant) {
      case CompanionBadgeVariant.defaultStyle:
        bgColor = ext?.surfaceSecondary ??
            (isDark
                ? CompanionColors.darkSurfaceSecondary
                : CompanionColors.lightSurfaceSecondary);
        borderColor = ext?.borderSubtle ?? CompanionColors.lightBorderSubtle;
        fgColor = ext?.textSecondary ?? CompanionColors.lightTextSecondary;
        dotColor = fgColor;
        break;
      case CompanionBadgeVariant.accent:
        bgColor = accent.withValues(alpha: 0.14);
        borderColor = accent.withValues(alpha: 0.30);
        fgColor = accent;
        dotColor = accent;
        break;
      case CompanionBadgeVariant.success:
        bgColor = success.withValues(alpha: 0.14);
        borderColor = success.withValues(alpha: 0.30);
        fgColor = isDark ? const Color(0xFF34D399) : const Color(0xFF047857);
        dotColor = success;
        break;
      case CompanionBadgeVariant.warning:
        bgColor = warning.withValues(alpha: 0.14);
        borderColor = warning.withValues(alpha: 0.30);
        fgColor = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
        dotColor = warning;
        break;
      case CompanionBadgeVariant.danger:
        bgColor = danger.withValues(alpha: 0.14);
        borderColor = danger.withValues(alpha: 0.30);
        fgColor = isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C);
        dotColor = danger;
        break;
      case CompanionBadgeVariant.glass:
        bgColor = ext?.surfaceGlass ??
            (isDark
                ? CompanionColors.darkSurfaceGlass
                : CompanionColors.lightSurfaceGlass);
        borderColor = ext?.surfaceGlassBorder ??
            CompanionColors.lightSurfaceGlassBorder;
        fgColor = ext?.textPrimary ?? CompanionColors.lightTextPrimary;
        dotColor = accent;
        break;
      case CompanionBadgeVariant.neutral:
        bgColor = ext?.surfaceElevated ??
            (isDark
                ? CompanionColors.darkSurfaceElevated
                : CompanionColors.lightSurfaceElevated);
        borderColor = ext?.borderSubtle ?? CompanionColors.lightBorderSubtle;
        fgColor = ext?.textSecondary ?? CompanionColors.lightTextSecondary;
        dotColor = ext?.textMuted ?? CompanionColors.lightTextMuted;
        break;
    }

    final horizontalPad = size == CompanionBadgeSize.sm ? 8.0 : 10.0;
    final verticalPad = size == CompanionBadgeSize.sm ? 2.5 : 4.0;
    final gap = size == CompanionBadgeSize.sm ? 5.0 : 6.0;
    final style = (size == CompanionBadgeSize.sm
            ? CompanionTypography.caption.copyWith(fontSize: 10.5)
            : CompanionTypography.bodySmall)
        .copyWith(
      color: fgColor,
      fontWeight: FontWeight.w600,
      height: 1.2,
    );

    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: verticalPad),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: CompanionRadius.borderFull,
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: gap),
          ],
          if (icon != null) ...[
            IconTheme(
              data: IconThemeData(size: size == CompanionBadgeSize.sm ? 12 : 14, color: fgColor),
              child: icon!,
            ),
            SizedBox(width: gap),
          ],
          Text(label, style: style),
        ],
      ),
    );
  }
}
