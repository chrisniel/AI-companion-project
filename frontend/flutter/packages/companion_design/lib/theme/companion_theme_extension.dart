import 'dart:ui';
import 'package:flutter/material.dart';

import '../tokens/appearance_tokens.dart';
import '../tokens/color_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/motion_tokens.dart';

/// ThemeExtension providing semantic color, SoftGlass, and motion tokens via [BuildContext].
@immutable
class CompanionThemeExtension extends ThemeExtension<CompanionThemeExtension> {
  final Color appBg;
  final Color surfacePrimary;
  final Color surfaceSecondary;
  final Color surfaceGlass;
  final Color surfaceGlassBorder;
  final Color surfaceElevated;
  final Color surfaceRecessed;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color borderHighlight;
  final Color borderSubtle;
  final Color accent;
  final Color accentSecondary;
  final Color accentGlow;
  final Color success;
  final Color warning;
  final Color danger;
  final double glassBlur;
  final double glassOpacity;
  final double glassTintStrength;
  final double glassSaturation;
  final EffectIntensity effectIntensity;
  final InterfaceDensity interfaceDensity;
  final AnimationPreference animationPreference;
  final Color? customAccentColor;

  const CompanionThemeExtension({
    required this.appBg,
    required this.surfacePrimary,
    required this.surfaceSecondary,
    required this.surfaceGlass,
    required this.surfaceGlassBorder,
    required this.surfaceElevated,
    required this.surfaceRecessed,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.borderHighlight,
    required this.borderSubtle,
    required this.accent,
    required this.accentSecondary,
    required this.accentGlow,
    required this.success,
    required this.warning,
    required this.danger,
    required this.glassBlur,
    this.glassOpacity = 0.78,
    this.glassTintStrength = 0.80,
    this.glassSaturation = 110.0,
    this.effectIntensity = EffectIntensity.normal,
    this.interfaceDensity = InterfaceDensity.comfortable,
    this.animationPreference = AnimationPreference.fluid,
    this.customAccentColor,
  });

  factory CompanionThemeExtension.light({
    AccentPreset preset = AccentPreset.oceanSky,
    AppearanceConfig? config,
  }) {
    final effectivePreset = config?.accentPreset ?? preset;
    final customAccent = config?.customAccentColor;
    final accent = customAccent ?? effectivePreset.primary;
    final accentSecondary = customAccent ?? effectivePreset.secondary;
    final accentGlow = customAccent != null
        ? CompanionColors.glowForAccent(customAccent)
        : effectivePreset.glow;
    final glass = config?.glassSettings ?? const CompanionGlassSettings();
    final intensity = config?.effectIntensity ?? EffectIntensity.normal;
    final density = config?.interfaceDensity ?? InterfaceDensity.comfortable;
    final anim = config?.animationPreference ?? AnimationPreference.fluid;

    final effectiveOpacity = config != null
        ? (glass.transparency / 100.0).clamp(0.4, 0.95)
        : CompanionColors.glassOpacityLight;
    final effectiveBlur = switch (intensity) {
      EffectIntensity.reduced when glass.preset != GlassPreset.custom => 4.0,
      EffectIntensity.enhanced when glass.preset != GlassPreset.custom => 28.0,
      _ => config != null ? glass.blur.toDouble() : CompanionColors.glassBlur,
    };

    return CompanionThemeExtension(
      appBg: CompanionColors.lightAppBg,
      surfacePrimary: CompanionColors.lightSurfacePrimary,
      surfaceSecondary: CompanionColors.lightSurfaceSecondary,
      surfaceGlass: Color.fromRGBO(255, 255, 255, effectiveOpacity),
      surfaceGlassBorder: CompanionColors.lightSurfaceGlassBorder,
      surfaceElevated: CompanionColors.lightSurfaceElevated,
      surfaceRecessed: CompanionColors.lightSurfaceRecessed,
      textPrimary: CompanionColors.lightTextPrimary,
      textSecondary: CompanionColors.lightTextSecondary,
      textMuted: CompanionColors.lightTextMuted,
      borderHighlight: CompanionColors.lightBorderHighlight,
      borderSubtle: CompanionColors.lightBorderSubtle,
      accent: accent,
      accentSecondary: accentSecondary,
      accentGlow: accentGlow,
      success: CompanionColors.success,
      warning: CompanionColors.warning,
      danger: CompanionColors.danger,
      glassBlur: effectiveBlur,
      glassOpacity: effectiveOpacity,
      glassTintStrength: (glass.tintStrength / 100.0).clamp(0.2, 1.0),
      glassSaturation: glass.saturation.toDouble(),
      effectIntensity: intensity,
      interfaceDensity: density,
      animationPreference: anim,
      customAccentColor: customAccent,
    );
  }

  factory CompanionThemeExtension.dark({
    AccentPreset preset = AccentPreset.oceanSky,
    AppearanceConfig? config,
  }) {
    final effectivePreset = config?.accentPreset ?? preset;
    final customAccent = config?.customAccentColor;
    final accent = customAccent ?? effectivePreset.secondary;
    final accentSecondary = customAccent ?? effectivePreset.primary;
    final accentGlow = customAccent != null
        ? CompanionColors.glowForAccent(customAccent)
        : effectivePreset.glow;
    final glass = config?.glassSettings ?? const CompanionGlassSettings();
    final intensity = config?.effectIntensity ?? EffectIntensity.normal;
    final density = config?.interfaceDensity ?? InterfaceDensity.comfortable;
    final anim = config?.animationPreference ?? AnimationPreference.fluid;

    final effectiveOpacity = config != null
        ? (glass.transparency / 100.0).clamp(0.4, 0.95)
        : CompanionColors.glassOpacityDark;
    final effectiveBlur = switch (intensity) {
      EffectIntensity.reduced when glass.preset != GlassPreset.custom => 4.0,
      EffectIntensity.enhanced when glass.preset != GlassPreset.custom => 28.0,
      _ => config != null ? glass.blur.toDouble() : CompanionColors.glassBlur,
    };

    return CompanionThemeExtension(
      appBg: CompanionColors.darkAppBg,
      surfacePrimary: CompanionColors.darkSurfacePrimary,
      surfaceSecondary: CompanionColors.darkSurfaceSecondary,
      surfaceGlass: Color.fromRGBO(18, 24, 36, effectiveOpacity),
      surfaceGlassBorder: CompanionColors.darkSurfaceGlassBorder,
      surfaceElevated: CompanionColors.darkSurfaceElevated,
      surfaceRecessed: CompanionColors.darkSurfaceRecessed,
      textPrimary: CompanionColors.darkTextPrimary,
      textSecondary: CompanionColors.darkTextSecondary,
      textMuted: CompanionColors.darkTextMuted,
      borderHighlight: CompanionColors.darkBorderHighlight,
      borderSubtle: CompanionColors.darkBorderSubtle,
      accent: accent,
      accentSecondary: accentSecondary,
      accentGlow: accentGlow,
      success: CompanionColors.success,
      warning: CompanionColors.warning,
      danger: CompanionColors.darkDanger,
      glassBlur: effectiveBlur,
      glassOpacity: effectiveOpacity,
      glassTintStrength: (glass.tintStrength / 100.0).clamp(0.2, 1.0),
      glassSaturation: glass.saturation.toDouble(),
      effectIntensity: intensity,
      interfaceDensity: density,
      animationPreference: anim,
      customAccentColor: customAccent,
    );
  }

  List<BoxShadow> get accentGlowShadow => CompanionShadows.glowAccent(
        accentGlow,
        intensity: effectIntensity,
      );

  List<BoxShadow> get accentGlowShadowSm => CompanionShadows.glowAccent(
        accentGlow,
        small: true,
        intensity: effectIntensity,
      );

  Duration motionDuration([Duration base = CompanionMotion.normal]) =>
      CompanionMotion.resolve(base, preference: animationPreference);

  @override
  CompanionThemeExtension copyWith({
    Color? appBg,
    Color? surfacePrimary,
    Color? surfaceSecondary,
    Color? surfaceGlass,
    Color? surfaceGlassBorder,
    Color? surfaceElevated,
    Color? surfaceRecessed,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? borderHighlight,
    Color? borderSubtle,
    Color? accent,
    Color? accentSecondary,
    Color? accentGlow,
    Color? success,
    Color? warning,
    Color? danger,
    double? glassBlur,
    double? glassOpacity,
    double? glassTintStrength,
    double? glassSaturation,
    EffectIntensity? effectIntensity,
    InterfaceDensity? interfaceDensity,
    AnimationPreference? animationPreference,
    Color? customAccentColor,
    bool clearCustomAccentColor = false,
  }) {
    return CompanionThemeExtension(
      appBg: appBg ?? this.appBg,
      surfacePrimary: surfacePrimary ?? this.surfacePrimary,
      surfaceSecondary: surfaceSecondary ?? this.surfaceSecondary,
      surfaceGlass: surfaceGlass ?? this.surfaceGlass,
      surfaceGlassBorder: surfaceGlassBorder ?? this.surfaceGlassBorder,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceRecessed: surfaceRecessed ?? this.surfaceRecessed,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      borderHighlight: borderHighlight ?? this.borderHighlight,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      accent: accent ?? this.accent,
      accentSecondary: accentSecondary ?? this.accentSecondary,
      accentGlow: accentGlow ?? this.accentGlow,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      glassBlur: glassBlur ?? this.glassBlur,
      glassOpacity: glassOpacity ?? this.glassOpacity,
      glassTintStrength: glassTintStrength ?? this.glassTintStrength,
      glassSaturation: glassSaturation ?? this.glassSaturation,
      effectIntensity: effectIntensity ?? this.effectIntensity,
      interfaceDensity: interfaceDensity ?? this.interfaceDensity,
      animationPreference: animationPreference ?? this.animationPreference,
      customAccentColor: clearCustomAccentColor
          ? null
          : (customAccentColor ?? this.customAccentColor),
    );
  }

  @override
  CompanionThemeExtension lerp(
    ThemeExtension<CompanionThemeExtension>? other,
    double t,
  ) {
    if (other is! CompanionThemeExtension) return this;
    return CompanionThemeExtension(
      appBg: Color.lerp(appBg, other.appBg, t) ?? appBg,
      surfacePrimary:
          Color.lerp(surfacePrimary, other.surfacePrimary, t) ?? surfacePrimary,
      surfaceSecondary:
          Color.lerp(surfaceSecondary, other.surfaceSecondary, t) ??
              surfaceSecondary,
      surfaceGlass:
          Color.lerp(surfaceGlass, other.surfaceGlass, t) ?? surfaceGlass,
      surfaceGlassBorder:
          Color.lerp(surfaceGlassBorder, other.surfaceGlassBorder, t) ??
              surfaceGlassBorder,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t) ??
          surfaceElevated,
      surfaceRecessed: Color.lerp(surfaceRecessed, other.surfaceRecessed, t) ??
          surfaceRecessed,
      textPrimary:
          Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      borderHighlight: Color.lerp(borderHighlight, other.borderHighlight, t) ??
          borderHighlight,
      borderSubtle:
          Color.lerp(borderSubtle, other.borderSubtle, t) ?? borderSubtle,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t) ??
          accentSecondary,
      accentGlow: Color.lerp(accentGlow, other.accentGlow, t) ?? accentGlow,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      glassBlur: lerpDouble(glassBlur, other.glassBlur, t) ?? glassBlur,
      glassOpacity:
          lerpDouble(glassOpacity, other.glassOpacity, t) ?? glassOpacity,
      glassTintStrength:
          lerpDouble(glassTintStrength, other.glassTintStrength, t) ??
              glassTintStrength,
      glassSaturation:
          lerpDouble(glassSaturation, other.glassSaturation, t) ??
              glassSaturation,
      effectIntensity: t < 0.5 ? effectIntensity : other.effectIntensity,
      interfaceDensity: t < 0.5 ? interfaceDensity : other.interfaceDensity,
      animationPreference:
          t < 0.5 ? animationPreference : other.animationPreference,
      customAccentColor: Color.lerp(
        customAccentColor,
        other.customAccentColor,
        t,
      ),
    );
  }
}
