import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/appearance_tokens.dart';
import '../tokens/color_tokens.dart';
import '../tokens/motion_tokens.dart';

/// Paints the atmospheric wallpaper canvas (built-in mesh, procedural sample,
/// resolved custom image, gradient, or solid wash) plus optical brightness/saturation,
/// optional wallpaper blur, contrast scrim, and optional outer glass blur/saturation.
///
/// Strictly free of `dart:io`; callers inject decoded custom [ui.Image] instances.
void paintCompanionWallpaperCanvas(
  Canvas canvas,
  Size size, {
  required CompanionBackgroundSettings settings,
  required bool isDark,
  ui.Image? resolvedCustomImage,
  bool lowImpactYield = false,
  double extraGlassBlur = 0.0,
  double extraGlassSaturation = 100.0,
  double blurScale = 1.0,
}) {
  if (size.isEmpty) return;
  final rect = Offset.zero & size;

  final bool applyOuterGlass =
      extraGlassBlur > 0 || (extraGlassSaturation - 100.0).abs() >= 0.5;
  if (applyOuterGlass) {
    final scaledGlassSigma = (extraGlassBlur * blurScale).clamp(0.0, 40.0);
    final glassBlurFilter = scaledGlassSigma > 0
        ? ui.ImageFilter.blur(
            sigmaX: scaledGlassSigma,
            sigmaY: scaledGlassSigma,
            tileMode: ui.TileMode.clamp,
          )
        : null;
    final ui.ImageFilter glassFilter;
    if (glassBlurFilter != null &&
        (extraGlassSaturation - 100.0).abs() >= 0.5) {
      glassFilter = ui.ImageFilter.compose(
        outer: CompanionColorFilters.saturationFilter(extraGlassSaturation),
        inner: glassBlurFilter,
      );
    } else if (glassBlurFilter != null) {
      glassFilter = glassBlurFilter;
    } else {
      glassFilter = CompanionColorFilters.saturationFilter(
        extraGlassSaturation,
      );
    }
    canvas.saveLayer(rect, Paint()..imageFilter = glassFilter);
  }

  final double wallpaperBlur = lowImpactYield ? 0.0 : settings.blur.toDouble();
  final bool hasColorAdjust =
      settings.brightness != 100 || settings.saturation != 100;
  final bool hasWallpaperBlur = wallpaperBlur > 0;

  if (hasColorAdjust || hasWallpaperBlur) {
    final wallpaperPaint = Paint();
    if (hasColorAdjust) {
      wallpaperPaint.colorFilter = CompanionColorFilters.brightnessAndSaturation(
        brightnessPercent: settings.brightness.toDouble(),
        saturationPercent: settings.saturation.toDouble(),
      );
    }
    if (hasWallpaperBlur) {
      final sigma = (wallpaperBlur * blurScale).clamp(0.0, 40.0);
      wallpaperPaint.imageFilter = ui.ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: ui.TileMode.clamp,
      );
    }
    canvas.saveLayer(rect, wallpaperPaint);
    if (hasWallpaperBlur) {
      canvas.save();
      canvas.translate(size.width * 0.5, size.height * 0.5);
      canvas.scale(1.04);
      canvas.translate(-size.width * 0.5, -size.height * 0.5);
      _paintWallpaperBase(
        canvas,
        size,
        settings: settings,
        isDark: isDark,
        resolvedCustomImage: resolvedCustomImage,
      );
      canvas.restore();
    } else {
      _paintWallpaperBase(
        canvas,
        size,
        settings: settings,
        isDark: isDark,
        resolvedCustomImage: resolvedCustomImage,
      );
    }
    canvas.restore();
  } else {
    _paintWallpaperBase(
      canvas,
      size,
      settings: settings,
      isDark: isDark,
      resolvedCustomImage: resolvedCustomImage,
    );
  }

  final scrimColor =
      isDark ? CompanionColors.darkAppBg : const Color(0xFFEAF0F8);
  final scrimOpacity = (settings.overlayOpacity / 100.0).clamp(0.0, 0.8);
  if (scrimOpacity > 0) {
    canvas.drawRect(
      rect,
      Paint()..color = scrimColor.withValues(alpha: scrimOpacity),
    );
  }

  if (applyOuterGlass) {
    canvas.restore();
  }
}

void _paintWallpaperBase(
  Canvas canvas,
  Size size, {
  required CompanionBackgroundSettings settings,
  required bool isDark,
  ui.Image? resolvedCustomImage,
}) {
  final rect = Offset.zero & size;
  switch (settings.type) {
    case BackgroundType.builtin:
      _paintMeshPreset(canvas, size, settings.activeBuiltinFor(isDark: isDark));
      return;

    case BackgroundType.custom:
      if (resolvedCustomImage != null) {
        paintImage(
          canvas: canvas,
          rect: rect,
          image: resolvedCustomImage,
          fit: settings.customFit.boxFit,
          alignment: settings.customPosition.alignment,
          repeat: settings.customFit == BackgroundFit.contain
              ? ImageRepeat.repeat
              : ImageRepeat.noRepeat,
          filterQuality: FilterQuality.medium,
        );
        return;
      }
      if (settings.customSampleId != null) {
        SampleWallpaperPainter(settings.customSampleId!).paint(canvas, size);
        return;
      }
      _paintMeshPreset(canvas, size, settings.activeBuiltinFor(isDark: isDark));
      return;

    case BackgroundType.gradient:
      final colors = settings.hasTertiaryGradient
          ? [
              settings.gradientPrimary,
              settings.gradientSecondary,
              settings.gradientTertiary,
            ]
          : [settings.gradientPrimary, settings.gradientSecondary];

      final Gradient gradient = switch (settings.gradientDirection) {
        GradientDirection.radial => RadialGradient(
            center: Alignment.center,
            radius: 0.9,
            colors: colors,
          ),
        GradientDirection.toBottomRight => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        GradientDirection.toRight => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: colors,
          ),
        GradientDirection.toBottom => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ),
        GradientDirection.toTopRight => LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: colors,
          ),
      };
      canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
      return;

    case BackgroundType.solid:
      canvas.drawRect(rect, Paint()..color = settings.solidColor);
      return;
  }
}

void _paintMeshPreset(
  Canvas canvas,
  Size size,
  BuiltinBackgroundPreset preset,
) {
  if (size.isEmpty) return;
  final rect = Offset.zero & size;

  final basePaint = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: preset.baseGradient,
    ).createShader(rect);
  canvas.drawRect(rect, basePaint);

  for (final orb in preset.orbs) {
    final center = orb.alignment.withinRect(rect);
    final radius = size.longestSide * orb.radiusFraction;
    final orbPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          orb.color,
          orb.color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawRect(rect, orbPaint);
  }
}

/// Platform-neutral atmospheric wallpaper engine aligned with Web `GlobalBackground.tsx`.
///
/// Supports built-in Light/Dark mesh presets, 3 procedural sample wallpapers,
/// custom uploaded images (injected via [customImageProvider] so this package stays
/// free of `dart:io`), multi-stop gradients, and solid color washes with
/// brightness/saturation filtering, pre-blur, and contrast scrim.
class CompanionBackgroundLayer extends StatelessWidget {
  const CompanionBackgroundLayer({
    super.key,
    required this.settings,
    this.customImageProvider,
    this.lowImpactYield = false,
  });

  final CompanionBackgroundSettings settings;
  final ImageProvider? customImageProvider;
  final bool lowImpactYield;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = lowImpactYield
        ? Duration.zero
        : CompanionMotion.resolve(
            CompanionMotion.slow,
            preference: ext?.animationPreference ?? AnimationPreference.fluid,
            disableAnimations: disableAnimations,
          );

    Widget wallpaper = _buildBaseWallpaper(isDark: isDark);

    // Brightness / saturation color adjustment (matches Web CSS filter)
    if (settings.brightness != 100 || settings.saturation != 100) {
      wallpaper = ColorFiltered(
        colorFilter: CompanionColorFilters.brightnessAndSaturation(
          brightnessPercent: settings.brightness.toDouble(),
          saturationPercent: settings.saturation.toDouble(),
        ),
        child: wallpaper,
      );
    }

    // Optional wallpaper pre-blur (yielded during Low-Impact / Gaming Mode)
    final effectiveBlur = lowImpactYield ? 0.0 : settings.blur.toDouble();
    if (effectiveBlur > 0) {
      wallpaper = Transform.scale(
        scale: 1.04,
        child: ImageFiltered(
          imageFilter: ui.ImageFilter.blur(
            sigmaX: effectiveBlur,
            sigmaY: effectiveBlur,
            tileMode: ui.TileMode.clamp,
          ),
          child: wallpaper,
        ),
      );
    }

    final scrimColor =
        isDark ? CompanionColors.darkAppBg : const Color(0xFFEAF0F8);
    final scrimOpacity = (settings.overlayOpacity / 100.0).clamp(0.0, 0.8);

    return IgnorePointer(
      child: RepaintBoundary(
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(child: wallpaper),
              Positioned.fill(
                child: AnimatedContainer(
                  duration: duration,
                  curve: CompanionMotion.easeOut,
                  color: scrimColor.withValues(alpha: scrimOpacity),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBaseWallpaper({required bool isDark}) {
    switch (settings.type) {
      case BackgroundType.builtin:
        final preset = settings.activeBuiltinFor(isDark: isDark);
        return CustomPaint(
          painter: _MeshPresetPainter(preset),
          isComplex: true,
        );

      case BackgroundType.custom:
        if (customImageProvider != null) {
          return Image(
            image: customImageProvider!,
            fit: settings.customFit.boxFit,
            alignment: settings.customPosition.alignment,
            repeat: settings.customFit == BackgroundFit.contain
                ? ImageRepeat.repeat
                : ImageRepeat.noRepeat,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, error, stackTrace) {
              return CustomPaint(
                painter: _MeshPresetPainter(
                  settings.activeBuiltinFor(isDark: isDark),
                ),
                isComplex: true,
              );
            },
          );
        }
        if (settings.customSampleId != null) {
          return CustomPaint(
            painter: SampleWallpaperPainter(settings.customSampleId!),
            isComplex: true,
          );
        }
        return CustomPaint(
          painter: _MeshPresetPainter(settings.activeBuiltinFor(isDark: isDark)),
          isComplex: true,
        );

      case BackgroundType.gradient:
        final colors = settings.hasTertiaryGradient
            ? [
                settings.gradientPrimary,
                settings.gradientSecondary,
                settings.gradientTertiary,
              ]
            : [settings.gradientPrimary, settings.gradientSecondary];

        final Gradient gradient = switch (settings.gradientDirection) {
          GradientDirection.radial => RadialGradient(
              center: Alignment.center,
              radius: 0.9,
              colors: colors,
            ),
          GradientDirection.toBottomRight => LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
          GradientDirection.toRight => LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: colors,
            ),
          GradientDirection.toBottom => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: colors,
            ),
          GradientDirection.toTopRight => LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: colors,
            ),
        };
        return DecoratedBox(
          decoration: BoxDecoration(gradient: gradient),
        );

      case BackgroundType.solid:
        return ColoredBox(color: settings.solidColor);
    }
  }
}

class _MeshPresetPainter extends CustomPainter {
  final BuiltinBackgroundPreset preset;

  const _MeshPresetPainter(this.preset);

  @override
  void paint(Canvas canvas, Size size) => _paintMeshPreset(canvas, size, preset);

  @override
  bool shouldRepaint(_MeshPresetPainter oldDelegate) {
    return oldDelegate.preset != preset;
  }
}

/// Pure-Dart procedural painter for the 3 curated sample wallpapers (`sample-1..3`).
///
/// Exposed publicly so Settings thumbnail cards can preview samples directly without SVG dependencies.
class SampleWallpaperPainter extends CustomPainter {
  final SampleBackgroundPreset sample;

  const SampleWallpaperPainter(this.sample);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    switch (sample) {
      case SampleBackgroundPreset.architecturalFrostedGlass:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E293B), Color(0xFF0F172A), Color(0xFF020617)],
            ).createShader(rect),
        );
        final wave = Path()
          ..moveTo(0, size.height * 0.50)
          ..cubicTo(
            size.width * 0.25,
            size.height * 0.33,
            size.width * 0.50,
            size.height * 0.67,
            size.width,
            size.height * 0.42,
          )
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(
          wave,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: [
                const Color(0xFF0284C7).withValues(alpha: 0.30),
                const Color(0xFF6366F1).withValues(alpha: 0.15),
              ],
            ).createShader(rect),
        );
        _paintGlow(
          canvas,
          rect,
          Offset(size.width * 0.81, size.height * 0.25),
          size.longestSide * 0.32,
          const Color(0xFF38BDF8).withValues(alpha: 0.16),
        );
        _paintGlow(
          canvas,
          rect,
          Offset(size.width * 0.19, size.height * 0.75),
          size.longestSide * 0.38,
          const Color(0xFF4F46E5).withValues(alpha: 0.18),
        );

      case SampleBackgroundPreset.fluidCyanWaves:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F172A), Color(0xFF030712)],
            ).createShader(rect),
        );
        final upperWave = Path()
          ..moveTo(0, size.height * 0.34)
          ..quadraticBezierTo(
            size.width * 0.28,
            size.height * 0.16,
            size.width * 0.56,
            size.height * 0.46,
          )
          ..quadraticBezierTo(
            size.width * 0.78,
            size.height * 0.64,
            size.width,
            size.height * 0.36,
          )
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(
          upperWave,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                const Color(0xFF06B6D4).withValues(alpha: 0.25),
                const Color(0xFF3B82F6).withValues(alpha: 0.20),
                const Color(0xFF06B6D4).withValues(alpha: 0.10),
              ],
            ).createShader(rect),
        );
        final lowerWave = Path()
          ..moveTo(0, size.height * 0.63)
          ..quadraticBezierTo(
            size.width * 0.38,
            size.height * 0.44,
            size.width * 0.64,
            size.height * 0.70,
          )
          ..quadraticBezierTo(
            size.width * 0.85,
            size.height * 0.84,
            size.width,
            size.height * 0.60,
          )
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(
          lowerWave,
          Paint()..color = const Color(0xFF0284C7).withValues(alpha: 0.14),
        );

      case SampleBackgroundPreset.cosmicMist:
        canvas.drawRect(rect, Paint()..color = const Color(0xFF080B12));
        _paintGlow(
          canvas,
          rect,
          Offset(size.width * 0.30, size.height * 0.35),
          size.longestSide * 0.55,
          const Color(0xFF4338CA).withValues(alpha: 0.34),
        );
        _paintGlow(
          canvas,
          rect,
          Offset(size.width * 0.75, size.height * 0.65),
          size.longestSide * 0.48,
          const Color(0xFF0369A1).withValues(alpha: 0.28),
        );
    }
  }

  void _paintGlow(
    Canvas canvas,
    Rect bounds,
    Offset center,
    double radius,
    Color color,
  ) {
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(SampleWallpaperPainter oldDelegate) {
    return oldDelegate.sample != sample;
  }
}
