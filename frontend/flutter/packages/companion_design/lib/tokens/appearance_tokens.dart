import 'package:flutter/material.dart';

import 'color_tokens.dart';
import 'motion_tokens.dart';

/// Overall surface depth, blur, and glow intensity matching Web `EffectIntensity`.
enum EffectIntensity {
  reduced('Reduced', 'Light 4-6px frost and minimal shadows'),
  normal('Normal', 'Balanced SoftGlass refraction and gentle depth'),
  enhanced('Enhanced', 'Deep 24-28px studio glass and stronger elevation');

  final String label;
  final String description;

  const EffectIntensity(this.label, this.description);

  static EffectIntensity fromString(String? value) {
    return EffectIntensity.values.firstWhere(
      (e) => e.name == value,
      orElse: () => EffectIntensity.normal,
    );
  }
}

/// Workspace spacing scale matching Web `InterfaceDensity`.
enum InterfaceDensity {
  comfortable('Comfortable', 'Spacious layout padding and relaxed breathing room'),
  compact('Compact', 'Denser controls and tighter vertical spacing');

  final String label;
  final String description;

  const InterfaceDensity(this.label, this.description);

  double get paddingScale => this == InterfaceDensity.compact ? 0.85 : 1.0;

  static InterfaceDensity fromString(String? value) {
    return InterfaceDensity.values.firstWhere(
      (e) => e.name == value,
      orElse: () => InterfaceDensity.comfortable,
    );
  }
}

/// Global preset-only text size scaling anchored at `Medium = 1.05x`.
enum TextSizePreset {
  small('Small', 0.95),
  medium('Medium', 1.05),
  large('Large', 1.18),
  xl('XL', 1.32),
  xxl('XXL', 1.46);

  final String label;
  final double scaleFactor;

  const TextSizePreset(this.label, this.scaleFactor);

  static TextSizePreset fromString(String? value) {
    return TextSizePreset.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TextSizePreset.medium,
    );
  }
}

/// Glass refraction preset tier matching Web `GlassPreset`.
enum GlassPreset {
  reduced('Reduced'),
  normal('Normal'),
  enhanced('Enhanced'),
  custom('Custom');

  final String label;

  const GlassPreset(this.label);

  static GlassPreset fromString(String? value) {
    return GlassPreset.values.firstWhere(
      (e) => e.name == value,
      orElse: () => GlassPreset.normal,
    );
  }
}

/// Fine-grained frosted glass panel settings matching Web `GlassSettings`.
@immutable
class CompanionGlassSettings {
  final GlassPreset preset;

  /// Surface opacity percentage (`40..95`, where `70` = `0.70` alpha).
  final int transparency;

  /// Backdrop blur sigma/px (`0..32`).
  final int blur;

  /// Surface tint fill strength percentage (`20..100`).
  final int tintStrength;

  /// Backdrop color saturation boost percentage (`100..150`).
  final int saturation;

  const CompanionGlassSettings({
    this.preset = GlassPreset.normal,
    this.transparency = 70,
    this.blur = 16,
    this.tintStrength = 80,
    this.saturation = 110,
  });

  factory CompanionGlassSettings.forPreset(GlassPreset preset) {
    return switch (preset) {
      GlassPreset.reduced => const CompanionGlassSettings(
          preset: GlassPreset.reduced,
          transparency: 85,
          blur: 6,
          tintStrength: 90,
          saturation: 100,
        ),
      GlassPreset.normal => const CompanionGlassSettings(),
      GlassPreset.enhanced => const CompanionGlassSettings(
          preset: GlassPreset.enhanced,
          transparency: 58,
          blur: 24,
          tintStrength: 70,
          saturation: 120,
        ),
      GlassPreset.custom => const CompanionGlassSettings(
          preset: GlassPreset.custom,
        ),
    };
  }

  factory CompanionGlassSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const CompanionGlassSettings();
    return CompanionGlassSettings(
      preset: GlassPreset.fromString(json['preset'] as String?),
      transparency: (json['transparency'] as num?)?.round().clamp(40, 95) ?? 70,
      blur: (json['blur'] as num?)?.round().clamp(0, 32) ?? 16,
      tintStrength: (json['tintStrength'] as num?)?.round().clamp(20, 100) ?? 80,
      saturation: (json['saturation'] as num?)?.round().clamp(100, 150) ?? 110,
    );
  }

  Map<String, dynamic> toJson() => {
        'preset': preset.name,
        'transparency': transparency,
        'blur': blur,
        'tintStrength': tintStrength,
        'saturation': saturation,
      };

  CompanionGlassSettings copyWith({
    GlassPreset? preset,
    int? transparency,
    int? blur,
    int? tintStrength,
    int? saturation,
  }) {
    return CompanionGlassSettings(
      preset: preset ?? this.preset,
      transparency: (transparency ?? this.transparency).clamp(40, 95),
      blur: (blur ?? this.blur).clamp(0, 32),
      tintStrength: (tintStrength ?? this.tintStrength).clamp(20, 100),
      saturation: (saturation ?? this.saturation).clamp(100, 150),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompanionGlassSettings &&
          runtimeType == other.runtimeType &&
          preset == other.preset &&
          transparency == other.transparency &&
          blur == other.blur &&
          tintStrength == other.tintStrength &&
          saturation == other.saturation;

  @override
  int get hashCode =>
      Object.hash(preset, transparency, blur, tintStrength, saturation);
}

/// Atmospheric background source mode matching Web `BackgroundType`.
enum BackgroundType {
  builtin('Built-in Presets'),
  custom('Custom Image'),
  gradient('Gradient Studio'),
  solid('Solid Tone');

  final String label;

  const BackgroundType(this.label);

  static BackgroundType fromString(String? value) {
    return BackgroundType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => BackgroundType.builtin,
    );
  }
}

/// Custom image scaling mode matching Web `customFit`.
enum BackgroundFit {
  cover('Cover', BoxFit.cover),
  contain('Contain', BoxFit.contain),
  fill('Stretch', BoxFit.fill);

  final String label;
  final BoxFit boxFit;

  const BackgroundFit(this.label, this.boxFit);

  static BackgroundFit fromString(String? value) {
    return BackgroundFit.values.firstWhere(
      (e) => e.name == value,
      orElse: () => BackgroundFit.cover,
    );
  }
}

/// Custom image focal alignment matching Web `customPosition`.
enum BackgroundPosition {
  center('Center', Alignment.center),
  top('Top', Alignment.topCenter),
  bottom('Bottom', Alignment.bottomCenter),
  left('Left', Alignment.centerLeft),
  right('Right', Alignment.centerRight);

  final String label;
  final Alignment alignment;

  const BackgroundPosition(this.label, this.alignment);

  static BackgroundPosition fromString(String? value) {
    return BackgroundPosition.values.firstWhere(
      (e) => e.name == value,
      orElse: () => BackgroundPosition.center,
    );
  }
}

/// Custom gradient geometry matching Web `gradientDirection`.
enum GradientDirection {
  toBottomRight('Diagonal ↘'),
  toRight('Horizontal →'),
  toBottom('Vertical ↓'),
  toTopRight('Diagonal ↗'),
  radial('Radial Burst');

  final String label;

  const GradientDirection(this.label);

  static GradientDirection fromString(String? value) {
    return GradientDirection.values.firstWhere(
      (e) => e.name == value,
      orElse: () => GradientDirection.toBottomRight,
    );
  }
}

/// Specification for a single radial mesh layer inside a built-in wallpaper.
@immutable
class MeshOrbSpec {
  final Alignment alignment;
  final Color color;
  final double radiusFraction;

  const MeshOrbSpec({
    required this.alignment,
    required this.color,
    required this.radiusFraction,
  });
}

/// 8 built-in atmospheric mesh wallpapers matching `frontend/web/src/context/backgroundPresets.ts`.
enum BuiltinBackgroundPreset {
  // Light Presets
  auroraMist(
    id: 'aurora_mist',
    label: 'Aurora Mist',
    description: 'Pearl white, pale lavender, cool cyan, and subtle violet mist',
    isDark: false,
    swatchColors: [
      Color(0xFFF4F7FB),
      Color(0xFFECE8F7),
      Color(0xFFE0F2FE),
      Color(0xFFEDE9FE),
    ],
    baseGradient: [Color(0xFFF8FAFC), Color(0xFFEAF0F8)],
    orbs: [
      MeshOrbSpec(
        alignment: Alignment(-0.70, -0.70),
        color: Color.fromRGBO(224, 242, 254, 0.85),
        radiusFraction: 0.65,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.70, -0.60),
        color: Color.fromRGBO(237, 233, 254, 0.80),
        radiusFraction: 0.65,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.0, 0.60),
        color: Color.fromRGBO(236, 232, 247, 0.90),
        radiusFraction: 0.72,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.80, 0.70),
        color: Color.fromRGBO(224, 242, 254, 0.70),
        radiusFraction: 0.62,
      ),
    ],
  ),
  pearlBloom(
    id: 'pearl_bloom',
    label: 'Pearl Bloom',
    description: 'Luminous pearl with soft blush rose and whisper silver notes',
    isDark: false,
    swatchColors: [
      Color(0xFFFAFBFC),
      Color(0xFFFCE7F3),
      Color(0xFFF1F5F9),
      Color(0xFFF3E8FF),
    ],
    baseGradient: [Color(0xFFFFFFFF), Color(0xFFEDF2F9)],
    orbs: [
      MeshOrbSpec(
        alignment: Alignment(-0.60, -0.50),
        color: Color.fromRGBO(252, 231, 243, 0.75),
        radiusFraction: 0.65,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.50, -0.70),
        color: Color.fromRGBO(243, 232, 255, 0.70),
        radiusFraction: 0.68,
      ),
      MeshOrbSpec(
        alignment: Alignment(-0.20, 0.70),
        color: Color.fromRGBO(241, 245, 249, 0.85),
        radiusFraction: 0.70,
      ),
    ],
  ),
  cloudGlass(
    id: 'cloud_glass',
    label: 'Cloud Glass',
    description: 'Clean airy sky blue, pale cyan, and frosted white atmosphere',
    isDark: false,
    swatchColors: [
      Color(0xFFF0F9FF),
      Color(0xFFE0F2FE),
      Color(0xFFCFFAFE),
      Color(0xFFF8FAFC),
    ],
    baseGradient: [Color(0xFFF1F5F9), Color(0xFFE2E8F0)],
    orbs: [
      MeshOrbSpec(
        alignment: Alignment(-0.80, -0.60),
        color: Color.fromRGBO(207, 250, 254, 0.80),
        radiusFraction: 0.68,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.60, -0.40),
        color: Color.fromRGBO(224, 242, 254, 0.85),
        radiusFraction: 0.68,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.20, 0.70),
        color: Color.fromRGBO(240, 249, 255, 0.90),
        radiusFraction: 0.70,
      ),
    ],
  ),
  lavenderFlow(
    id: 'lavender_flow',
    label: 'Lavender Flow',
    description: 'Soft lavender mist with cool violet and delicate pearl layers',
    isDark: false,
    swatchColors: [
      Color(0xFFF5F3FF),
      Color(0xFFEDE9FE),
      Color(0xFFDDD6FE),
      Color(0xFFF8FAFC),
    ],
    baseGradient: [Color(0xFFF8FAFC), Color(0xFFECE8F7)],
    orbs: [
      MeshOrbSpec(
        alignment: Alignment(-0.50, -0.60),
        color: Color.fromRGBO(221, 214, 254, 0.75),
        radiusFraction: 0.66,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.70, -0.30),
        color: Color.fromRGBO(237, 233, 254, 0.80),
        radiusFraction: 0.68,
      ),
      MeshOrbSpec(
        alignment: Alignment(-0.30, 0.60),
        color: Color.fromRGBO(245, 243, 255, 0.85),
        radiusFraction: 0.70,
      ),
    ],
  ),

  // Dark Presets
  midnightAurora(
    id: 'midnight_aurora',
    label: 'Midnight Aurora',
    description: 'Charcoal and dark navy with restrained cyan and indigo highlights',
    isDark: true,
    swatchColors: [
      Color(0xFF0B0F17),
      Color(0xFF0F172A),
      Color(0xFF0E7490),
      Color(0xFF1E1B4B),
    ],
    baseGradient: [Color(0xFF070A0F), Color(0xFF0D131F)],
    orbs: [
      MeshOrbSpec(
        alignment: Alignment(-0.70, -0.70),
        color: Color.fromRGBO(14, 116, 144, 0.28),
        radiusFraction: 0.66,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.70, -0.60),
        color: Color.fromRGBO(30, 27, 75, 0.50),
        radiusFraction: 0.72,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.0, 0.60),
        color: Color.fromRGBO(15, 23, 42, 0.80),
        radiusFraction: 0.66,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.60, 0.70),
        color: Color.fromRGBO(6, 78, 59, 0.20),
        radiusFraction: 0.60,
      ),
    ],
  ),
  graphiteWaves(
    id: 'graphite_waves',
    label: 'Graphite Waves',
    description: 'Deep graphite, textured charcoal, and subtle steel blue accents',
    isDark: true,
    swatchColors: [
      Color(0xFF090D14),
      Color(0xFF0F172A),
      Color(0xFF1E293B),
      Color(0xFF334155),
    ],
    baseGradient: [Color(0xFF05070A), Color(0xFF0F1520)],
    orbs: [
      MeshOrbSpec(
        alignment: Alignment(-0.60, -0.50),
        color: Color.fromRGBO(30, 41, 59, 0.45),
        radiusFraction: 0.68,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.50, -0.60),
        color: Color.fromRGBO(15, 23, 42, 0.60),
        radiusFraction: 0.68,
      ),
      MeshOrbSpec(
        alignment: Alignment(-0.20, 0.60),
        color: Color.fromRGBO(51, 65, 85, 0.30),
        radiusFraction: 0.68,
      ),
    ],
  ),
  deepViolet(
    id: 'deep_violet',
    label: 'Deep Violet',
    description: 'Obsidian navy infused with dark amethyst and subtle plum glow',
    isDark: true,
    swatchColors: [
      Color(0xFF0A0814),
      Color(0xFF170F2C),
      Color(0xFF2E1065),
      Color(0xFF4C1D95),
    ],
    baseGradient: [Color(0xFF06040B), Color(0xFF0D0B17)],
    orbs: [
      MeshOrbSpec(
        alignment: Alignment(-0.60, -0.60),
        color: Color.fromRGBO(76, 29, 149, 0.32),
        radiusFraction: 0.66,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.60, -0.40),
        color: Color.fromRGBO(46, 16, 101, 0.40),
        radiusFraction: 0.72,
      ),
      MeshOrbSpec(
        alignment: Alignment(-0.10, 0.70),
        color: Color.fromRGBO(23, 15, 44, 0.70),
        radiusFraction: 0.66,
      ),
    ],
  ),
  blueEmber(
    id: 'blue_ember',
    label: 'Blue Ember',
    description: 'Midnight slate and muted cobalt with restrained neon cyan depth',
    isDark: true,
    swatchColors: [
      Color(0xFF070D18),
      Color(0xFF0F1D36),
      Color(0xFF1E3A8A),
      Color(0xFF0284C7),
    ],
    baseGradient: [Color(0xFF040810), Color(0xFF091222)],
    orbs: [
      MeshOrbSpec(
        alignment: Alignment(-0.70, -0.50),
        color: Color.fromRGBO(2, 132, 199, 0.28),
        radiusFraction: 0.66,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.60, -0.60),
        color: Color.fromRGBO(30, 58, 138, 0.45),
        radiusFraction: 0.66,
      ),
      MeshOrbSpec(
        alignment: Alignment(0.0, 0.70),
        color: Color.fromRGBO(15, 29, 54, 0.70),
        radiusFraction: 0.66,
      ),
    ],
  );

  final String id;
  final String label;
  final String description;
  final bool isDark;
  final List<Color> swatchColors;
  final List<Color> baseGradient;
  final List<MeshOrbSpec> orbs;

  const BuiltinBackgroundPreset({
    required this.id,
    required this.label,
    required this.description,
    required this.isDark,
    required this.swatchColors,
    required this.baseGradient,
    required this.orbs,
  });

  static List<BuiltinBackgroundPreset> get lightPresets =>
      values.where((p) => !p.isDark).toList(growable: false);

  static List<BuiltinBackgroundPreset> get darkPresets =>
      values.where((p) => p.isDark).toList(growable: false);

  static BuiltinBackgroundPreset fromId(
    String? id, {
    BuiltinBackgroundPreset fallback = BuiltinBackgroundPreset.midnightAurora,
  }) {
    return values.firstWhere(
      (e) => e.id == id || e.name == id,
      orElse: () => fallback,
    );
  }
}

/// Three curated procedural sample wallpapers matching `SAMPLE_CUSTOM_IMAGES`.
enum SampleBackgroundPreset {
  architecturalFrostedGlass(
    id: 'sample-1',
    label: 'Architectural Frosted Glass',
    description: 'Curved glass facade with delicate translucent refraction lines',
    previewColors: [Color(0xFF1E293B), Color(0xFF0F172A), Color(0xFF38BDF8)],
  ),
  fluidCyanWaves(
    id: 'sample-2',
    label: 'Fluid Cyan Waves',
    description: 'Organic flowing wave contours with restrained sky highlights',
    previewColors: [Color(0xFF0F172A), Color(0xFF06B6D4), Color(0xFF3B82F6)],
  ),
  cosmicMist(
    id: 'sample-3',
    label: 'Cosmic Mist',
    description: 'Subdued interstellar gradient dust with dark obsidian backdrop',
    previewColors: [Color(0xFF080B12), Color(0xFF4338CA), Color(0xFF0369A1)],
  );

  final String id;
  final String label;
  final String description;
  final List<Color> previewColors;

  const SampleBackgroundPreset({
    required this.id,
    required this.label,
    required this.description,
    required this.previewColors,
  });

  static SampleBackgroundPreset? fromId(String? id) {
    if (id == null) return null;
    for (final sample in values) {
      if (sample.id == id || sample.name == id) return sample;
    }
    return null;
  }
}

/// Curated solid tone swatches matching `SOLID_COLOR_PRESETS`.
@immutable
class CompanionColorSwatch {
  final String name;
  final Color color;

  const CompanionColorSwatch(this.name, this.color);
}

abstract final class CompanionBackgroundSwatches {
  static const List<CompanionColorSwatch> solidPresets = [
    CompanionColorSwatch('Midnight Charcoal', Color(0xFF0B0F17)),
    CompanionColorSwatch('Deep Slate', Color(0xFF0F172A)),
    CompanionColorSwatch('Steel Navy', Color(0xFF131E33)),
    CompanionColorSwatch('Obsidian Violet', Color(0xFF120D24)),
    CompanionColorSwatch('Crisp Cloud (Light)', Color(0xFFEAF0F8)),
    CompanionColorSwatch('Pale Frost (Light)', Color(0xFFF1F5F9)),
    CompanionColorSwatch('Whisper Sky (Light)', Color(0xFFE0F2FE)),
    CompanionColorSwatch('Soft Pearl (Light)', Color(0xFFF8FAFC)),
  ];

  static const List<Color> customAccentSwatches = [
    Color(0xFF0284C7),
    Color(0xFF1D4ED8),
    Color(0xFF047857),
    Color(0xFF6D28D9),
    Color(0xFFE11D48),
    Color(0xFFD97706),
    Color(0xFF0D9488),
    Color(0xFF4F46E5),
  ];
}

/// Atmospheric wallpaper & optical adjustment settings matching Web `BackgroundSettings`.
@immutable
class CompanionBackgroundSettings {
  final BackgroundType type;
  final BuiltinBackgroundPreset builtinId;
  final BuiltinBackgroundPreset lightPresetId;
  final BuiltinBackgroundPreset darkPresetId;

  /// Purely an opaque path/identifier string; decoded in `apps/desktop`, never in `companion_design`.
  final String? customImagePath;
  final SampleBackgroundPreset? customSampleId;
  final BackgroundFit customFit;
  final BackgroundPosition customPosition;

  final Color gradientPrimary;
  final Color gradientSecondary;
  final Color gradientTertiary;
  final bool hasTertiaryGradient;
  final GradientDirection gradientDirection;

  final Color solidColor;

  /// Wallpaper brightness percentage (`50..130`).
  final int brightness;

  /// Wallpaper saturation percentage (`0..150`).
  final int saturation;

  /// Wallpaper pre-blur radius (`0..24`).
  final int blur;

  /// Contrast scrim opacity percentage (`0..80`).
  final int overlayOpacity;

  const CompanionBackgroundSettings({
    this.type = BackgroundType.builtin,
    this.builtinId = BuiltinBackgroundPreset.midnightAurora,
    this.lightPresetId = BuiltinBackgroundPreset.auroraMist,
    this.darkPresetId = BuiltinBackgroundPreset.midnightAurora,
    this.customImagePath,
    this.customSampleId,
    this.customFit = BackgroundFit.cover,
    this.customPosition = BackgroundPosition.center,
    this.gradientPrimary = const Color(0xFF0F172A),
    this.gradientSecondary = const Color(0xFF1E293B),
    this.gradientTertiary = const Color(0xFF0284C7),
    this.hasTertiaryGradient = true,
    this.gradientDirection = GradientDirection.toBottomRight,
    this.solidColor = const Color(0xFF0B0F17),
    this.brightness = 100,
    this.saturation = 100,
    this.blur = 0,
    this.overlayOpacity = 25,
  });

  BuiltinBackgroundPreset activeBuiltinFor({required bool isDark}) {
    return isDark ? darkPresetId : lightPresetId;
  }

  factory CompanionBackgroundSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const CompanionBackgroundSettings();
    final lightPreset = BuiltinBackgroundPreset.fromId(
      json['lightPresetId'] as String?,
      fallback: BuiltinBackgroundPreset.auroraMist,
    );
    final darkPreset = BuiltinBackgroundPreset.fromId(
      json['darkPresetId'] as String?,
      fallback: BuiltinBackgroundPreset.midnightAurora,
    );
    return CompanionBackgroundSettings(
      type: BackgroundType.fromString(json['type'] as String?),
      builtinId: BuiltinBackgroundPreset.fromId(
        json['builtinId'] as String?,
        fallback: darkPreset,
      ),
      lightPresetId: lightPreset.isDark
          ? BuiltinBackgroundPreset.auroraMist
          : lightPreset,
      darkPresetId: !darkPreset.isDark
          ? BuiltinBackgroundPreset.midnightAurora
          : darkPreset,
      customImagePath: json['customImagePath'] as String?,
      customSampleId:
          SampleBackgroundPreset.fromId(json['customSampleId'] as String?),
      customFit: BackgroundFit.fromString(json['customFit'] as String?),
      customPosition:
          BackgroundPosition.fromString(json['customPosition'] as String?),
      gradientPrimary: Color(
        (json['gradientPrimary'] as int?) ?? 0xFF0F172A,
      ),
      gradientSecondary: Color(
        (json['gradientSecondary'] as int?) ?? 0xFF1E293B,
      ),
      gradientTertiary: Color(
        (json['gradientTertiary'] as int?) ?? 0xFF0284C7,
      ),
      hasTertiaryGradient: (json['hasTertiaryGradient'] as bool?) ?? true,
      gradientDirection: GradientDirection.fromString(
        json['gradientDirection'] as String?,
      ),
      solidColor: Color((json['solidColor'] as int?) ?? 0xFF0B0F17),
      brightness: (json['brightness'] as num?)?.round().clamp(50, 130) ?? 100,
      saturation: (json['saturation'] as num?)?.round().clamp(0, 150) ?? 100,
      blur: (json['blur'] as num?)?.round().clamp(0, 24) ?? 0,
      overlayOpacity:
          (json['overlayOpacity'] as num?)?.round().clamp(0, 80) ?? 25,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'builtinId': builtinId.id,
        'lightPresetId': lightPresetId.id,
        'darkPresetId': darkPresetId.id,
        'customImagePath': customImagePath,
        'customSampleId': customSampleId?.id,
        'customFit': customFit.name,
        'customPosition': customPosition.name,
        'gradientPrimary': gradientPrimary.toARGB32(),
        'gradientSecondary': gradientSecondary.toARGB32(),
        'gradientTertiary': gradientTertiary.toARGB32(),
        'hasTertiaryGradient': hasTertiaryGradient,
        'gradientDirection': gradientDirection.name,
        'solidColor': solidColor.toARGB32(),
        'brightness': brightness,
        'saturation': saturation,
        'blur': blur,
        'overlayOpacity': overlayOpacity,
      };

  CompanionBackgroundSettings copyWith({
    BackgroundType? type,
    BuiltinBackgroundPreset? builtinId,
    BuiltinBackgroundPreset? lightPresetId,
    BuiltinBackgroundPreset? darkPresetId,
    String? customImagePath,
    bool clearCustomImagePath = false,
    SampleBackgroundPreset? customSampleId,
    bool clearCustomSampleId = false,
    BackgroundFit? customFit,
    BackgroundPosition? customPosition,
    Color? gradientPrimary,
    Color? gradientSecondary,
    Color? gradientTertiary,
    bool? hasTertiaryGradient,
    GradientDirection? gradientDirection,
    Color? solidColor,
    int? brightness,
    int? saturation,
    int? blur,
    int? overlayOpacity,
  }) {
    return CompanionBackgroundSettings(
      type: type ?? this.type,
      builtinId: builtinId ?? this.builtinId,
      lightPresetId: lightPresetId ?? this.lightPresetId,
      darkPresetId: darkPresetId ?? this.darkPresetId,
      customImagePath:
          clearCustomImagePath ? null : (customImagePath ?? this.customImagePath),
      customSampleId:
          clearCustomSampleId ? null : (customSampleId ?? this.customSampleId),
      customFit: customFit ?? this.customFit,
      customPosition: customPosition ?? this.customPosition,
      gradientPrimary: gradientPrimary ?? this.gradientPrimary,
      gradientSecondary: gradientSecondary ?? this.gradientSecondary,
      gradientTertiary: gradientTertiary ?? this.gradientTertiary,
      hasTertiaryGradient: hasTertiaryGradient ?? this.hasTertiaryGradient,
      gradientDirection: gradientDirection ?? this.gradientDirection,
      solidColor: solidColor ?? this.solidColor,
      brightness: (brightness ?? this.brightness).clamp(50, 130),
      saturation: (saturation ?? this.saturation).clamp(0, 150),
      blur: (blur ?? this.blur).clamp(0, 24),
      overlayOpacity: (overlayOpacity ?? this.overlayOpacity).clamp(0, 80),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompanionBackgroundSettings &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          builtinId == other.builtinId &&
          lightPresetId == other.lightPresetId &&
          darkPresetId == other.darkPresetId &&
          customImagePath == other.customImagePath &&
          customSampleId == other.customSampleId &&
          customFit == other.customFit &&
          customPosition == other.customPosition &&
          gradientPrimary == other.gradientPrimary &&
          gradientSecondary == other.gradientSecondary &&
          gradientTertiary == other.gradientTertiary &&
          hasTertiaryGradient == other.hasTertiaryGradient &&
          gradientDirection == other.gradientDirection &&
          solidColor == other.solidColor &&
          brightness == other.brightness &&
          saturation == other.saturation &&
          blur == other.blur &&
          overlayOpacity == other.overlayOpacity;

  @override
  int get hashCode => Object.hash(
        type,
        builtinId,
        lightPresetId,
        darkPresetId,
        customImagePath,
        customSampleId,
        customFit,
        customPosition,
        gradientPrimary,
        gradientSecondary,
        gradientTertiary,
        hasTertiaryGradient,
        gradientDirection,
        solidColor,
        brightness,
        saturation,
        blur,
        overlayOpacity,
      );
}

/// Unified appearance configuration shared between desktop and mobile Flutter clients.
@immutable
class AppearanceConfig {
  final ThemeMode themeMode;
  final AccentPreset accentPreset;
  final Color? customAccentColor;
  final EffectIntensity effectIntensity;
  final InterfaceDensity interfaceDensity;
  final TextSizePreset textSize;
  final AnimationPreference animationPreference;
  final CompanionGlassSettings glassSettings;
  final CompanionBackgroundSettings backgroundSettings;

  const AppearanceConfig({
    this.themeMode = ThemeMode.system,
    this.accentPreset = AccentPreset.oceanSky,
    this.customAccentColor,
    this.effectIntensity = EffectIntensity.normal,
    this.interfaceDensity = InterfaceDensity.comfortable,
    this.textSize = TextSizePreset.medium,
    this.animationPreference = AnimationPreference.fluid,
    this.glassSettings = const CompanionGlassSettings(),
    this.backgroundSettings = const CompanionBackgroundSettings(),
  });

  factory AppearanceConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AppearanceConfig();
    final modeName = json['themeMode'] as String?;
    final themeMode = switch (modeName) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    final accentName = json['accentPreset'] as String?;
    final accentPreset = AccentPreset.values.firstWhere(
      (e) => e.name == accentName,
      orElse: () => AccentPreset.oceanSky,
    );
    final customAccentInt = json['customAccentColor'] as int?;
    return AppearanceConfig(
      themeMode: themeMode,
      accentPreset: accentPreset,
      customAccentColor:
          customAccentInt != null ? Color(customAccentInt) : null,
      effectIntensity:
          EffectIntensity.fromString(json['effectIntensity'] as String?),
      interfaceDensity:
          InterfaceDensity.fromString(json['interfaceDensity'] as String?),
      textSize: TextSizePreset.fromString(json['textSize'] as String?),
      animationPreference: AnimationPreference.fromString(
        json['animationPreference'] as String?,
      ),
      glassSettings: CompanionGlassSettings.fromJson(
        json['glassSettings'] as Map<String, dynamic>?,
      ),
      backgroundSettings: CompanionBackgroundSettings.fromJson(
        json['backgroundSettings'] as Map<String, dynamic>?,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode.name,
        'accentPreset': accentPreset.name,
        'customAccentColor': customAccentColor?.toARGB32(),
        'effectIntensity': effectIntensity.name,
        'interfaceDensity': interfaceDensity.name,
        'textSize': textSize.name,
        'animationPreference': animationPreference.name,
        'glassSettings': glassSettings.toJson(),
        'backgroundSettings': backgroundSettings.toJson(),
      };

  AppearanceConfig copyWith({
    ThemeMode? themeMode,
    AccentPreset? accentPreset,
    Color? customAccentColor,
    bool clearCustomAccentColor = false,
    EffectIntensity? effectIntensity,
    InterfaceDensity? interfaceDensity,
    TextSizePreset? textSize,
    AnimationPreference? animationPreference,
    CompanionGlassSettings? glassSettings,
    CompanionBackgroundSettings? backgroundSettings,
  }) {
    return AppearanceConfig(
      themeMode: themeMode ?? this.themeMode,
      accentPreset: accentPreset ?? this.accentPreset,
      customAccentColor: clearCustomAccentColor
          ? null
          : (customAccentColor ?? this.customAccentColor),
      effectIntensity: effectIntensity ?? this.effectIntensity,
      interfaceDensity: interfaceDensity ?? this.interfaceDensity,
      textSize: textSize ?? this.textSize,
      animationPreference: animationPreference ?? this.animationPreference,
      glassSettings: glassSettings ?? this.glassSettings,
      backgroundSettings: backgroundSettings ?? this.backgroundSettings,
    );
  }

  /// Updates [effectIntensity] and aligns [glassSettings] preset tier (`ThemeContext.tsx:336-347`).
  AppearanceConfig withEffectIntensity(EffectIntensity intensity) {
    final coupledPreset = switch (intensity) {
      EffectIntensity.reduced => GlassPreset.reduced,
      EffectIntensity.normal => GlassPreset.normal,
      EffectIntensity.enhanced => GlassPreset.enhanced,
    };
    return copyWith(
      effectIntensity: intensity,
      glassSettings: CompanionGlassSettings.forPreset(coupledPreset),
    );
  }

  /// Updates individual glass sliders and marks [glassSettings.preset] as `custom`.
  AppearanceConfig withGlassValue({
    int? transparency,
    int? blur,
    int? tintStrength,
    int? saturation,
  }) {
    return copyWith(
      glassSettings: glassSettings.copyWith(
        preset: GlassPreset.custom,
        transparency: transparency,
        blur: blur,
        tintStrength: tintStrength,
        saturation: saturation,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppearanceConfig &&
          runtimeType == other.runtimeType &&
          themeMode == other.themeMode &&
          accentPreset == other.accentPreset &&
          customAccentColor == other.customAccentColor &&
          effectIntensity == other.effectIntensity &&
          interfaceDensity == other.interfaceDensity &&
          textSize == other.textSize &&
          animationPreference == other.animationPreference &&
          glassSettings == other.glassSettings &&
          backgroundSettings == other.backgroundSettings;

  @override
  int get hashCode => Object.hash(
        themeMode,
        accentPreset,
        customAccentColor,
        effectIntensity,
        interfaceDensity,
        textSize,
        animationPreference,
        glassSettings,
        backgroundSettings,
      );
}
