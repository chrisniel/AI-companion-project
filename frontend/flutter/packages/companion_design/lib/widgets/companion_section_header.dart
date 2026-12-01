import 'package:flutter/material.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/color_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/typography.dart';

/// Consistent section heading row with optional badge and trailing action (`SectionHeader.tsx`).
class CompanionSectionHeader extends StatelessWidget {
  const CompanionSectionHeader({
    super.key,
    required this.title,
    this.description,
    this.icon,
    this.badge,
    this.action,
    this.showDivider = true,
  });

  final String title;
  final String? description;
  final Widget? icon;
  final Widget? badge;
  final Widget? action;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    return Container(
      padding: const EdgeInsets.only(bottom: CompanionSpacing.md),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: ext?.borderSubtle ?? CompanionColors.lightBorderSubtle,
                ),
              ),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            IconTheme(
              data: IconThemeData(size: 20, color: accent),
              child: icon!,
            ),
            const SizedBox(width: CompanionSpacing.sm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: CompanionSpacing.sm,
                  runSpacing: CompanionSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: CompanionTypography.titleMedium.copyWith(
                        color: ext?.textPrimary,
                      ),
                    ),
                    if (badge != null) badge!,
                  ],
                ),
                if (description != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    description!,
                    style: CompanionTypography.bodySmall.copyWith(
                      color: ext?.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: CompanionSpacing.md),
            action!,
          ],
        ],
      ),
    );
  }
}
