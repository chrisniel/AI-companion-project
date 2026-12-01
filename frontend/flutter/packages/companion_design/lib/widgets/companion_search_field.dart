import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/color_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/typography.dart';
import 'neumorphic_surface.dart';

/// Recessed search input with Lucide icon, optional shortcut chip, and clear button.
class CompanionSearchField extends StatelessWidget {
  const CompanionSearchField({
    super.key,
    required this.controller,
    this.hintText = 'Search settings or items...',
    this.shortcutHint,
    this.onChanged,
    this.onClear,
    this.focusNode,
    this.dense = false,
  });

  final TextEditingController controller;
  final String hintText;
  final String? shortcutHint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final FocusNode? focusNode;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final hasText = controller.text.isNotEmpty;

    return NeumorphicSurface(
      surfaceType: NeumorphicSurfaceType.recessed,
      borderRadius: CompanionRadius.borderMd,
      padding: EdgeInsets.symmetric(
        horizontal: CompanionSpacing.md,
        vertical: dense ? 2 : 4,
      ),
      child: Row(
        children: [
          Icon(
            LucideIcons.search,
            size: 16,
            color: ext?.textMuted ?? CompanionColors.lightTextMuted,
          ),
          const SizedBox(width: CompanionSpacing.sm),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              style: (dense ? CompanionTypography.bodySmall : CompanionTypography.bodyMedium)
                  .copyWith(color: ext?.textPrimary),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: (dense ? CompanionTypography.bodySmall : CompanionTypography.bodyMedium)
                    .copyWith(color: ext?.textMuted),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: dense ? 6 : 8),
              ),
            ),
          ),
          if (hasText && onClear != null)
            IconButton(
              icon: Icon(
                LucideIcons.x,
                size: 14,
                color: ext?.textMuted ?? CompanionColors.lightTextMuted,
              ),
              tooltip: 'Clear search',
              onPressed: onClear,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
              splashRadius: 14,
            )
          else if (!hasText && shortcutHint != null && shortcutHint!.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: ext?.surfaceElevated,
                borderRadius: CompanionRadius.borderSm,
                border: Border.all(
                  color: ext?.borderSubtle ?? CompanionColors.lightBorderSubtle,
                ),
              ),
              child: Text(
                shortcutHint!,
                style: CompanionTypography.caption.copyWith(
                  color: ext?.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
