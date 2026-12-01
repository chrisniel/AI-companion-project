import 'package:flutter/material.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/color_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/typography.dart';

/// Soft recessed text input aligned with Web form controls and visible focus rings.
class CompanionTextField extends StatelessWidget {
  const CompanionTextField({
    super.key,
    required this.controller,
    this.labelText,
    this.hintText,
    this.errorText,
    this.prefixIcon,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.enabled = true,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String? labelText;
  final String? hintText;
  final String? errorText;
  final Widget? prefixIcon;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final bool enabled;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final danger = ext?.danger ?? CompanionColors.danger;
    final fillColor = ext?.surfaceRecessed ??
        (isDark
            ? CompanionColors.darkSurfaceRecessed
            : CompanionColors.lightSurfaceRecessed);
    final borderColor =
        ext?.borderSubtle ?? CompanionColors.lightBorderSubtle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (labelText != null) ...[
          Text(
            labelText!,
            style: CompanionTypography.bodySmall.copyWith(
              color: ext?.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: CompanionSpacing.xs),
        ],
        TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          maxLines: maxLines,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: CompanionTypography.bodyMedium.copyWith(color: ext?.textPrimary),
          decoration: InputDecoration(
            hintText: hintText,
            errorText: errorText,
            hintStyle:
                CompanionTypography.bodyMedium.copyWith(color: ext?.textMuted),
            prefixIcon: prefixIcon,
            suffixIcon: suffix,
            filled: true,
            fillColor: fillColor,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: CompanionSpacing.md,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: CompanionRadius.borderMd,
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: CompanionRadius.borderMd,
              borderSide: BorderSide(color: accent, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: CompanionRadius.borderMd,
              borderSide: BorderSide(color: danger),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: CompanionRadius.borderMd,
              borderSide: BorderSide(color: danger, width: 1.5),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: CompanionRadius.borderMd,
              borderSide: BorderSide(
                color: borderColor.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
