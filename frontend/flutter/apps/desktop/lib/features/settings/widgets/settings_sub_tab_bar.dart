import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

/// Descriptor for a single sub-tab inside a consolidated Settings category.
@immutable
class SettingsSubTabItem<T> {
  const SettingsSubTabItem({
    required this.value,
    required this.label,
    this.icon,
    this.buttonKey,
  });

  final T value;
  final String label;
  final IconData? icon;
  final Key? buttonKey;
}

/// Calm, consistent top sub-tab bar shared across Settings categories.
///
/// Wraps gracefully on narrow viewports or XXL text scales to avoid overflow.
class SettingsSubTabBar<T> extends StatelessWidget {
  const SettingsSubTabBar({
    super.key,
    required this.selected,
    required this.items,
    required this.onChanged,
  });

  final T selected;
  final List<SettingsSubTabItem<T>> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return NeumorphicSurface(
      surfaceType: NeumorphicSurfaceType.recessed,
      borderRadius: CompanionRadius.borderLg,
      padding: const EdgeInsets.all(5),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: items.map((item) {
          final isSelected = item.value == selected;
          final fgColor = isSelected
              ? (ext?.textPrimary ??
                  (isDark
                      ? CompanionColors.darkTextPrimary
                      : CompanionColors.lightTextPrimary))
              : (ext?.textSecondary ??
                  (isDark
                      ? CompanionColors.darkTextSecondary
                      : CompanionColors.lightTextSecondary));

          return Material(
            color: Colors.transparent,
            child: InkWell(
              key: item.buttonKey,
              borderRadius: CompanionRadius.borderMd,
              onTap: () => onChanged(item.value),
              child: AnimatedContainer(
                duration: CompanionMotion.fast,
                curve: CompanionMotion.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: CompanionSpacing.md,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (ext?.surfaceElevated ??
                          (isDark
                              ? CompanionColors.darkSurfaceElevated
                              : CompanionColors.lightSurfaceElevated))
                      : Colors.transparent,
                  borderRadius: CompanionRadius.borderMd,
                  border: Border.all(
                    color: isSelected
                        ? accent.withValues(alpha: 0.45)
                        : Colors.transparent,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.icon != null) ...[
                      Icon(
                        item.icon,
                        size: 14,
                        color: isSelected ? accent : fgColor,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      item.label,
                      style: CompanionTypography.bodySmall.copyWith(
                        color: fgColor,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}
