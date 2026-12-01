import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/appearance_tokens.dart';
import '../tokens/color_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/motion_tokens.dart';
import 'companion_mica_scope.dart';

/// Distinct semantic neumorphic and glass surface types matching the web specification.
enum NeumorphicSurfaceType {
  flat,
  raised,
  recessed,
  pressed,
  glass,
  glassElevated,
}

class _InnerShadowPainter extends CustomPainter {
  final BorderRadius borderRadius;
  final List<CompanionInnerShadow> shadows;

  _InnerShadowPainter({
    required this.borderRadius,
    required this.shadows,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (shadows.isEmpty || size.isEmpty) return;

    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);

    for (final shadow in shadows) {
      if (shadow.color.a == 0.0) continue;

      canvas.save();
      canvas.clipRRect(rrect);

      final sigma = shadow.blurRadius > 0
          ? shadow.blurRadius * 0.57735 + 0.5
          : 0.0;

      final paint = Paint()
        ..color = shadow.color
        ..style = PaintingStyle.fill;

      if (sigma > 0) {
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
      }

      final extra = shadow.blurRadius * 2 + shadow.offset.distance + 40.0;
      final outerRect = rect.inflate(extra);

      var holeRRect = rrect;
      if (shadow.spreadRadius != 0.0) {
        holeRRect = RRect.fromRectAndCorners(
          rect.deflate(shadow.spreadRadius),
          topLeft: Radius.circular(
            (borderRadius.topLeft.x - shadow.spreadRadius).clamp(0.0, double.infinity),
          ),
          topRight: Radius.circular(
            (borderRadius.topRight.x - shadow.spreadRadius).clamp(0.0, double.infinity),
          ),
          bottomLeft: Radius.circular(
            (borderRadius.bottomLeft.x - shadow.spreadRadius).clamp(0.0, double.infinity),
          ),
          bottomRight: Radius.circular(
            (borderRadius.bottomRight.x - shadow.spreadRadius).clamp(0.0, double.infinity),
          ),
        );
      }
      final shiftedHole = holeRRect.shift(shadow.offset);

      final path = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(outerRect)
        ..addRRect(shiftedHole);

      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_InnerShadowPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.shadows != shadows;
  }
}

/// Physical surface container providing directional outer/inner depth,
/// translucent glass backdrop blur + saturation, and smooth finite transitions.
class NeumorphicSurface extends StatelessWidget {
  const NeumorphicSurface({
    super.key,
    this.surfaceType = NeumorphicSurfaceType.raised,
    this.child,
    this.padding,
    this.margin,
    this.borderRadius,
    this.blur,
    this.saturation,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.outerShadows,
    this.innerShadows,
    this.width,
    this.height,
    this.lowImpactYield = false,
    this.useLiveBackdropFilter = false,
  });

  final NeumorphicSurfaceType surfaceType;
  final Widget? child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final double? blur;
  final double? saturation;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? outerShadows;
  final List<CompanionInnerShadow>? innerShadows;
  final double? width;
  final double? height;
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
    final effectiveBorderWidth = borderWidth;
    final effectiveSaturation = saturation ?? ext?.glassSaturation ?? 110.0;

    Color effectiveBg;
    Color effectiveBorderColor;
    List<BoxShadow> effectiveOuterShadows;
    List<CompanionInnerShadow> effectiveInnerShadows;
    double effectiveBlur;

    switch (surfaceType) {
      case NeumorphicSurfaceType.raised:
        effectiveBg = backgroundColor ??
            ext?.surfaceElevated ??
            (isDark ? CompanionColors.darkSurfaceElevated : CompanionColors.lightSurfaceElevated);
        effectiveBorderColor = borderColor ??
            ext?.borderSubtle ??
            (isDark ? CompanionColors.darkBorderSubtle : CompanionColors.lightBorderSubtle);
        effectiveOuterShadows = outerShadows ??
            CompanionShadows.resolveRaised(isDark: isDark, intensity: intensity);
        effectiveInnerShadows = innerShadows ?? const [];
        effectiveBlur = lowImpactYield ? 0.0 : (blur ?? 0.0);
        break;

      case NeumorphicSurfaceType.recessed:
        effectiveBg = backgroundColor ??
            ext?.surfaceRecessed ??
            (isDark ? CompanionColors.darkSurfaceRecessed : CompanionColors.lightSurfaceRecessed);
        effectiveBorderColor = borderColor ??
            ext?.borderSubtle ??
            (isDark ? CompanionColors.darkBorderSubtle : CompanionColors.lightBorderSubtle);
        effectiveOuterShadows = outerShadows ?? const [];
        effectiveInnerShadows = innerShadows ??
            (isDark ? CompanionInnerShadows.darkRecessed : CompanionInnerShadows.lightRecessed);
        effectiveBlur = lowImpactYield ? 0.0 : (blur ?? 0.0);
        break;

      case NeumorphicSurfaceType.pressed:
        effectiveBg = backgroundColor ??
            ext?.surfaceRecessed ??
            (isDark ? CompanionColors.darkSurfaceRecessed : CompanionColors.lightSurfaceRecessed);
        effectiveBorderColor = borderColor ??
            ext?.borderSubtle ??
            (isDark ? CompanionColors.darkBorderSubtle : CompanionColors.lightBorderSubtle);
        effectiveOuterShadows = outerShadows ?? const [];
        effectiveInnerShadows = innerShadows ??
            (isDark ? CompanionInnerShadows.darkPressed : CompanionInnerShadows.lightPressed);
        effectiveBlur = lowImpactYield ? 0.0 : (blur ?? 0.0);
        break;

      case NeumorphicSurfaceType.glass:
        effectiveBg = backgroundColor ??
            ext?.surfaceGlass ??
            (isDark ? CompanionColors.darkSurfaceGlass : CompanionColors.lightSurfaceGlass);
        effectiveBorderColor = borderColor ??
            ext?.surfaceGlassBorder ??
            (isDark
                ? CompanionColors.darkSurfaceGlassBorder
                : CompanionColors.lightSurfaceGlassBorder);
        effectiveOuterShadows = outerShadows ??
            CompanionShadows.resolveGlass(isDark: isDark, intensity: intensity);
        effectiveInnerShadows = innerShadows ?? const [];
        effectiveBlur = lowImpactYield
            ? 0.0
            : (blur ?? ext?.glassBlur ?? CompanionColors.glassBlur);
        break;

      case NeumorphicSurfaceType.glassElevated:
        effectiveBg = backgroundColor ??
            ext?.surfaceGlass ??
            (isDark ? CompanionColors.darkSurfaceGlass : CompanionColors.lightSurfaceGlass);
        effectiveBorderColor = borderColor ??
            ext?.surfaceGlassBorder ??
            (isDark
                ? CompanionColors.darkSurfaceGlassBorder
                : CompanionColors.lightSurfaceGlassBorder);
        effectiveOuterShadows = outerShadows ??
            CompanionShadows.resolveGlass(
              isDark: isDark,
              intensity: intensity,
              elevated: true,
            );
        effectiveInnerShadows = innerShadows ?? const [];
        effectiveBlur = lowImpactYield
            ? 0.0
            : (blur ?? (ext != null ? ext.glassBlur * 1.25 : 20.0));
        break;

      case NeumorphicSurfaceType.flat:
        effectiveBg = backgroundColor ??
            ext?.surfacePrimary ??
            (isDark ? CompanionColors.darkSurfacePrimary : CompanionColors.lightSurfacePrimary);
        effectiveBorderColor = borderColor ??
            ext?.borderSubtle ??
            (isDark ? CompanionColors.darkBorderSubtle : CompanionColors.lightBorderSubtle);
        effectiveOuterShadows = outerShadows ?? const [];
        effectiveInnerShadows = innerShadows ?? const [];
        effectiveBlur = lowImpactYield ? 0.0 : (blur ?? 0.0);
        break;
    }

    Widget content = Container(
      width: width,
      height: height,
      padding: padding,
      child: child,
    );

    if (effectiveInnerShadows.isNotEmpty) {
      content = CustomPaint(
        painter: _InnerShadowPainter(
          borderRadius: effectiveRadius,
          shadows: effectiveInnerShadows,
        ),
        child: content,
      );
    }

    content = _AnimatedDecoratedBox(
      duration: duration,
      curve: CompanionMotion.easeOut,
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: effectiveRadius,
        border: effectiveBorderWidth > 0
            ? Border.all(
                color: effectiveBorderColor,
                width: effectiveBorderWidth,
              )
            : null,
      ),
      child: content,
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
        final filter = effectiveSaturation != 100.0
            ? ImageFilter.compose(
                outer: CompanionColorFilters.saturationFilter(
                  effectiveSaturation,
                ),
                inner: blurFilter,
              )
            : blurFilter;
        glassLayer = BackdropFilter(
          filter: filter,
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

    if (effectiveOuterShadows.isNotEmpty) {
      content = _AnimatedDecoratedBox(
        duration: duration,
        curve: CompanionMotion.easeOut,
        decoration: BoxDecoration(
          borderRadius: effectiveRadius,
          boxShadow: effectiveOuterShadows,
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

/// Animates [BoxDecoration] cleanly without inserting Flutter `Container`'s
/// automatic `decoration.padding` offset so inner border widths never alter layout height.
class _AnimatedDecoratedBox extends ImplicitlyAnimatedWidget {
  const _AnimatedDecoratedBox({
    required super.duration,
    super.curve,
    required this.decoration,
    required this.child,
  });

  final Decoration decoration;
  final Widget child;

  @override
  AnimatedWidgetBaseState<_AnimatedDecoratedBox> createState() =>
      _AnimatedDecoratedBoxState();
}

class _AnimatedDecoratedBoxState
    extends AnimatedWidgetBaseState<_AnimatedDecoratedBox> {
  DecorationTween? _decoration;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _decoration = visitor(
      _decoration,
      widget.decoration,
      (dynamic value) => DecorationTween(begin: value as Decoration),
    ) as DecorationTween?;
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _decoration?.evaluate(animation) ?? widget.decoration,
      child: widget.child,
    );
  }
}
