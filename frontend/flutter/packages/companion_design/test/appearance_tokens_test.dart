import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppearanceConfig & Presets', () {
    test('JSON round-trip preserves all fields including Flutter ThemeMode', () {
      const config = AppearanceConfig(
        themeMode: ThemeMode.dark,
        accentPreset: AccentPreset.emeraldTeal,
        customAccentColor: Color(0xFFE11D48),
        effectIntensity: EffectIntensity.enhanced,
        interfaceDensity: InterfaceDensity.compact,
        textSize: TextSizePreset.xl,
        animationPreference: AnimationPreference.reduced,
        glassSettings: CompanionGlassSettings(
          preset: GlassPreset.custom,
          transparency: 62,
          blur: 22,
          tintStrength: 75,
          saturation: 125,
        ),
        backgroundSettings: CompanionBackgroundSettings(
          type: BackgroundType.gradient,
          builtinId: BuiltinBackgroundPreset.deepViolet,
          lightPresetId: BuiltinBackgroundPreset.pearlBloom,
          darkPresetId: BuiltinBackgroundPreset.deepViolet,
          customImagePath: null,
          customSampleId: SampleBackgroundPreset.fluidCyanWaves,
          customFit: BackgroundFit.contain,
          customPosition: BackgroundPosition.top,
          gradientPrimary: Color(0xFF0F172A),
          gradientSecondary: Color(0xFF1E293B),
          gradientTertiary: Color(0xFF38BDF8),
          hasTertiaryGradient: true,
          gradientDirection: GradientDirection.radial,
          solidColor: Color(0xFF131E33),
          brightness: 95,
          saturation: 115,
          blur: 8,
          overlayOpacity: 30,
        ),
      );

      final roundTripped = AppearanceConfig.fromJson(config.toJson());
      expect(roundTripped, equals(config));
      expect(roundTripped.themeMode, equals(ThemeMode.dark));
      expect(roundTripped.customAccentColor, equals(const Color(0xFFE11D48)));
      expect(roundTripped.glassSettings.preset, equals(GlassPreset.custom));
      expect(
        roundTripped.backgroundSettings.customSampleId,
        equals(SampleBackgroundPreset.fluidCyanWaves),
      );
      expect(
        roundTripped.backgroundSettings.gradientDirection,
        equals(GradientDirection.radial),
      );
    });

    test('EffectIntensity couples with GlassPreset and sliders switch to custom', () {
      const initial = AppearanceConfig();
      final reduced = initial.withEffectIntensity(EffectIntensity.reduced);
      expect(reduced.effectIntensity, equals(EffectIntensity.reduced));
      expect(reduced.glassSettings.preset, equals(GlassPreset.reduced));
      expect(reduced.glassSettings.transparency, equals(85));
      expect(reduced.glassSettings.blur, equals(6));

      final enhanced = initial.withEffectIntensity(EffectIntensity.enhanced);
      expect(enhanced.glassSettings.preset, equals(GlassPreset.enhanced));
      expect(enhanced.glassSettings.transparency, equals(58));
      expect(enhanced.glassSettings.blur, equals(24));
      expect(enhanced.glassSettings.saturation, equals(120));

      final customized = enhanced.withGlassValue(blur: 14);
      expect(customized.glassSettings.preset, equals(GlassPreset.custom));
      expect(customized.glassSettings.blur, equals(14));
      expect(customized.glassSettings.transparency, equals(58));
    });

    test('exposes 8 built-in presets, 3 samples, and 8 solid swatches', () {
      expect(BuiltinBackgroundPreset.lightPresets.length, equals(4));
      expect(BuiltinBackgroundPreset.darkPresets.length, equals(4));
      expect(BuiltinBackgroundPreset.values.length, equals(8));
      expect(
        BuiltinBackgroundPreset.values.map((e) => e.label),
        containsAll([
          'Aurora Mist',
          'Pearl Bloom',
          'Cloud Glass',
          'Lavender Flow',
          'Midnight Aurora',
          'Graphite Waves',
          'Deep Violet',
          'Blue Ember',
        ]),
      );

      expect(SampleBackgroundPreset.values.length, equals(3));
      expect(
        SampleBackgroundPreset.values.map((e) => e.label),
        containsAll([
          'Architectural Frosted Glass',
          'Fluid Cyan Waves',
          'Cosmic Mist',
        ]),
      );

      expect(CompanionBackgroundSwatches.solidPresets.length, equals(8));
    });
  });

  group('CompanionThemeExtension & Scrollbar', () {
    test('supports updated fields in copyWith, lerp, and CompanionTheme with AppearanceConfig', () {
      final base = CompanionThemeExtension.light(preset: AccentPreset.oceanSky);
      final target = CompanionThemeExtension.dark(preset: AccentPreset.amethystViolet).copyWith(
        effectIntensity: EffectIntensity.enhanced,
        interfaceDensity: InterfaceDensity.compact,
        animationPreference: AnimationPreference.reduced,
        glassOpacity: 0.58,
        glassSaturation: 120,
      );

      final lerped = base.lerp(target, 0.5);
      expect(lerped.glassOpacity, closeTo((base.glassOpacity + 0.58) / 2, 0.01));
      expect(lerped.effectIntensity, equals(EffectIntensity.enhanced));
      expect(lerped.interfaceDensity, equals(InterfaceDensity.compact));

      final theme = CompanionTheme.dark(
        config: const AppearanceConfig(
          themeMode: ThemeMode.dark,
          effectIntensity: EffectIntensity.enhanced,
          interfaceDensity: InterfaceDensity.compact,
        ),
      );
      expect(theme.scrollbarTheme.thickness?.resolve({}), equals(6.0));
      expect(
        theme.extension<CompanionThemeExtension>()?.effectIntensity,
        equals(EffectIntensity.enhanced),
      );
    });

    test('primary onPrimary contrast adapts to light or bright custom accent colors', () {
      final brightTheme = CompanionTheme.light(
        config: const AppearanceConfig(
          themeMode: ThemeMode.light,
          customAccentColor: Color(0xFFFACC15),
        ),
      );
      expect(
        brightTheme.colorScheme.onPrimary,
        equals(CompanionColors.lightTextPrimary),
      );

      final darkAccentTheme = CompanionTheme.light(
        config: const AppearanceConfig(
          themeMode: ThemeMode.light,
          customAccentColor: Color(0xFF1E40AF),
        ),
      );
      expect(darkAccentTheme.colorScheme.onPrimary, equals(Colors.white));
    });

    test('TextSizePreset exposes 5 presets anchored on Medium = 1.05x and safe JSON fallback', () {
      expect(const AppearanceConfig().textSize, equals(TextSizePreset.medium));
      expect(TextSizePreset.small.scaleFactor, equals(0.95));
      expect(TextSizePreset.medium.scaleFactor, equals(1.05));
      expect(TextSizePreset.large.scaleFactor, equals(1.18));
      expect(TextSizePreset.xl.scaleFactor, equals(1.32));
      expect(TextSizePreset.xxl.scaleFactor, equals(1.46));
      expect(TextSizePreset.fromString(null), equals(TextSizePreset.medium));
      expect(TextSizePreset.fromString('invalid'), equals(TextSizePreset.medium));
      expect(
        AppearanceConfig.fromJson(const {'themeMode': 'dark'}).textSize,
        equals(TextSizePreset.medium),
      );
    });
  });
}
