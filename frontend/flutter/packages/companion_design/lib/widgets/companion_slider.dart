import 'package:flutter/material.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/color_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/typography.dart';

/// Recessed slider with numeric tabular-figures readout matching Web `Slider.tsx`.
class CompanionSlider extends StatelessWidget {
  const CompanionSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.unit = '',
    this.disabled = false,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final double step;
  final String? label;
  final String unit;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final clamped = value.clamp(min, max);
    final divisions = step > 0 && max > min ? ((max - min) / step).round() : null;
    final displayText = clamped == clamped.roundToDouble()
        ? '${clamped.round()}$unit'
        : '${clamped.toStringAsFixed(1)}$unit';

    return Opacity(
      opacity: disabled ? 0.45 : 1.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null || unit.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: CompanionSpacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (label != null)
                    Flexible(
                      child: Text(
                        label!,
                        style: CompanionTypography.bodySmall.copyWith(
                          color: ext?.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  Text(
                    displayText,
                    style: CompanionTypography.bodySmall.copyWith(
                      color: ext?.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 7,
              activeTrackColor: accent,
              inactiveTrackColor: ext?.surfaceRecessed ??
                  (isDark
                      ? CompanionColors.darkSurfaceRecessed
                      : CompanionColors.lightSurfaceRecessed),
              thumbColor: ext?.surfaceElevated ?? Colors.white,
              overlayColor: accent.withValues(alpha: 0.16),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              trackShape: const RoundedRectSliderTrackShape(),
            ),
            child: Slider(
              value: clamped,
              min: min,
              max: max,
              divisions: divisions != null && divisions > 0 ? divisions : null,
              onChanged: disabled ? null : onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
