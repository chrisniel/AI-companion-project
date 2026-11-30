import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/appearance_tokens.dart';
import '../tokens/color_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/motion_tokens.dart';
import 'companion_mica_scope.dart';

/// Reusable SoftGlass panel applying backdrop blur, saturation boost, and physical styling.
class SoftGlassPanel extends StatelessWidget {
  const SoftGlassPanel({
    super.key,
    this.child,
    this.padding,
    this.margin,
    this.borderRadius,
    this.blur,
    this.saturation,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.shadows,
    this.width,
    this.height,
    this.elevated = false,
    this.lowImpactYield = false,
    this.useLiveBackdropFilter = false,
  });

  final Widget? child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final double? blur;
  final double? saturation;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? shadows;
  final double? width;
  final double? height;
  final bool elevated;
  final bool lowImpactYield;
  final bool useLiveBackdropFilter;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final intensity = ext?.effectIntensity ?? EffectIntensity.normal;
    final duration = lowImpactYield
        ? Duration.zero
        : CompanionMotion.resolve(
            CompanionMotion.normal,
            preference: ext?.animationPreference ?? AnimationPreference.fluid,
            disableAnimations: disableAnimations,
          );

    final effectiveRadius = borderRadius ?? CompanionRadius.borderLg;
    final rawBlur = blur ?? ext?.glassBlur ?? CompanionColors.glassBlur;
    final effectiveBlur = lowImpactYield
        ? 0.0
        : (elevated && blur == null ? rawBlur * 1.25 : rawBlur);
    final effectiveSaturation =
        saturation ?? ext?.glassSaturation ?? 110.0;

    final effectiveBg = backgroundColor ??
        ext?.surfaceGlass ??
        (isDark ? CompanionColors.darkSurfaceGlass : CompanionColors.lightSurfaceGlass);
    final effectiveBorderColor = borderColor ??
        ext?.surfaceGlassBorder ??
        (isDark
            ? CompanionColors.darkSurfaceGlassBorder
            : CompanionColors.lightSurfaceGlassBorder);
    final effectiveShadows = shadows ??
        CompanionShadows.resolveGlass(
          isDark: isDark,
          intensity: intensity,
          elevated: elevated,
        );

    Widget content = AnimatedContainer(
      duration: duration,
      curve: CompanionMotion.easeOut,
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: effectiveRadius,
        border: borderWidth > 0
            ? Border.all(
                color: effectiveBorderColor,
                width: borderWidth,
              )
            : null,
      ),
      child: child,
    );

    if (effectiveBlur > 0) {
      final mica = !useLiveBackdropFilter
          ? CompanionMicaScope.maybeOf(context)
          : null;
      final Widget glassLayer;
      if (mica != null && !mica.lowImpactYield && mica.blurredImage != null) {
        glassLayer = CompanionMicaBackdrop(data: mica, child: content);
      } else {
        final blurFilter = ImageFilter.blur(
          sigmaX: effectiveBlur,
          sigmaY: effectiveBlur,
          tileMode: TileMode.clamp,
        );
        final imageFilter = effectiveSaturation != 100.0
            ? ImageFilter.compose(
                outer: CompanionColorFilters.saturationFilter(
                  effectiveSaturation,
                ),
                inner: blurFilter,
              )
            : blurFilter;

        glassLayer = BackdropFilter(
          filter: imageFilter,
          child: content,
        );
      }
      content = effectiveRadius == BorderRadius.zero
          ? ClipRect(child: glassLayer)
          : ClipRRect(
              borderRadius: effectiveRadius,
              child: glassLayer,
            );
    }

    if (effectiveShadows.isNotEmpty) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: effectiveRadius,
          boxShadow: effectiveShadows,
        ),
        child: content,
      );
    }

    if (margin != null) {
      content = Padding(padding: margin!, child: content);
    }

    return content;
  }
}
