import 'package:flutter/material.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/typography.dart';
import 'companion_button.dart';
import 'neumorphic_surface.dart';

/// Clean consumer empty state matching Web `EmptyState.tsx`.
class CompanionEmptyState extends StatelessWidget {
  const CompanionEmptyState({
    super.key,
    required this.title,
    required this.description,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  final String title;
  final String description;
  final Widget? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? Theme.of(context).colorScheme.primary;

    return NeumorphicSurface(
      surfaceType: NeumorphicSurfaceType.recessed,
      borderRadius: CompanionRadius.borderXl,
      padding: const EdgeInsets.all(CompanionSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            NeumorphicSurface(
              surfaceType: NeumorphicSurfaceType.raised,
              width: 52,
              height: 52,
              borderRadius: CompanionRadius.borderLg,
              child: Center(
                child: IconTheme(
                  data: IconThemeData(size: 24, color: accent),
                  child: icon!,
                ),
              ),
            ),
            const SizedBox(height: CompanionSpacing.md),
          ],
          Text(
            title,
            style: CompanionTypography.titleSmall.copyWith(
              color: ext?.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: CompanionSpacing.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Text(
              description,
              style: CompanionTypography.bodySmall.copyWith(
                color: ext?.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          if (actionLabel != null || secondaryActionLabel != null) ...[
            const SizedBox(height: CompanionSpacing.lg),
            Wrap(
              spacing: CompanionSpacing.sm,
              runSpacing: CompanionSpacing.sm,
              alignment: WrapAlignment.center,
              children: [
                if (secondaryActionLabel != null && onSecondaryAction != null)
                  CompanionButton(
                    variant: CompanionButtonVariant.secondary,
                    size: CompanionButtonSize.sm,
                    onPressed: onSecondaryAction,
                    child: Text(secondaryActionLabel!),
                  ),
                if (actionLabel != null && onAction != null)
                  CompanionButton(
                    variant: CompanionButtonVariant.primary,
                    size: CompanionButtonSize.sm,
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
