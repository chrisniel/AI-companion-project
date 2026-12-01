import 'package:flutter/material.dart';

/// Semantic color tokens strictly matched to the canonical frontend index.css.
abstract final class CompanionColors {
  // Light Theme Tokens (Refined Soft Glass)
  static const Color lightAppBg = Color(0xFFF1F5F9);
  static const Color lightSurfacePrimary = Color(0xFFF8FAFC);
  static const Color lightSurfaceSecondary = Color(0xFFE2E8F0);
  static const Color lightSurfaceGlass = Color.fromRGBO(255, 255, 255, 0.78);
  static const Color lightSurfaceGlassBorder = Color.fromRGBO(148, 163, 184, 0.35);
  static const Color lightSurfaceElevated = Color(0xFFFFFFFF);
  static const Color lightSurfaceRecessed = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF334155);
  static const Color lightTextMuted = Color(0xFF64748B);
  static const Color lightBorderHighlight = Color.fromRGBO(255, 255, 255, 0.95);
  static const Color lightBorderSubtle = Color.fromRGBO(148, 163, 184, 0.28);
  static const Color lightAccent = Color(0xFF1E40AF);
  static const Color lightAccentSecondary = Color(0xFF2563EB);

  // Dark Theme Tokens
  static const Color darkAppBg = Color(0xFF0B0F17);
  static const Color darkSurfacePrimary = Color(0xFF121824);
  static const Color darkSurfaceSecondary = Color(0xFF1A2232);
  static const Color darkSurfaceGlass = Color.fromRGBO(18, 24, 36, 0.72);
  static const Color darkSurfaceGlassBorder = Color.fromRGBO(255, 255, 255, 0.09);
  static const Color darkSurfaceElevated = Color(0xFF192130);
  static const Color darkSurfaceRecessed = Color(0xFF0C101A);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkTextMuted = Color(0xFF64748B);
  static const Color darkBorderHighlight = Color.fromRGBO(255, 255, 255, 0.12);
  static const Color darkBorderSubtle = Color.fromRGBO(255, 255, 255, 0.06);
  static const Color darkAccent = Color(0xFF38BDF8);
  static const Color darkAccentSecondary = Color(0xFF60A5FA);

  // Status Indicators
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color darkDanger = Color(0xFFF43F5E);

  // SoftGlass Parameters
  static const double glassBlur = 16.0;
  static const double glassOpacityLight = 0.78;
  static const double glassOpacityDark = 0.72;

  /// Resolves an accessible foreground color (`Colors.white` or dark ink) over [background].
  static Color contrastForegroundFor(Color background) {
    return background.computeLuminance() > 0.45 ? lightTextPrimary : Colors.white;
  }

  /// Resolves an accent glow color for arbitrary presets or custom colors.
  static Color glowForAccent(Color accent, {double opacity = 0.25}) {
    return accent.withValues(alpha: opacity);
  }
}

/// Shared Rec.709 brightness and saturation matrix builder for wallpaper & glass filters.
abstract final class CompanionColorFilters {
  static List<double> matrixFor({
    double brightness = 1.0,
    double saturation = 1.0,
  }) {
    const lumR = 0.2126;
    const lumG = 0.7152;
    const lumB = 0.0722;
    final invSat = 1.0 - saturation;
    final r = lumR * invSat;
    final g = lumG * invSat;
    final b = lumB * invSat;

    return <double>[
      (r + saturation) * brightness, g * brightness, b * brightness, 0, 0,
      r * brightness, (g + saturation) * brightness, b * brightness, 0, 0,
      r * brightness, g * brightness, (b + saturation) * brightness, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  static ColorFilter saturationFilter(double saturationPercent) {
    return ColorFilter.matrix(
      matrixFor(saturation: (saturationPercent / 100.0).clamp(0.0, 2.0)),
    );
  }

  static ColorFilter brightnessAndSaturation({
    required double brightnessPercent,
    required double saturationPercent,
  }) {
    return ColorFilter.matrix(
      matrixFor(
        brightness: (brightnessPercent / 100.0).clamp(0.2, 2.0),
        saturation: (saturationPercent / 100.0).clamp(0.0, 2.0),
      ),
    );
  }
}

/// Four canonical accent color presets.
enum AccentPreset {
  oceanSky(
    'Ocean Sky',
    Color(0xFF0284C7),
    Color(0xFF38BDF8),
    Color.fromRGBO(56, 189, 248, 0.25),
  ),
  cobaltIndigo(
    'Cobalt Indigo',
    Color(0xFF1D4ED8),
    Color(0xFF60A5FA),
    Color.fromRGBO(96, 165, 250, 0.25),
  ),
  emeraldTeal(
    'Emerald Teal',
    Color(0xFF047857),
    Color(0xFF34D399),
    Color.fromRGBO(52, 211, 153, 0.25),
  ),
  amethystViolet(
    'Amethyst Violet',
    Color(0xFF6D28D9),
    Color(0xFFA855F7),
    Color.fromRGBO(168, 85, 247, 0.25),
  );

  final String label;
  final Color primary;
  final Color secondary;
  final Color glow;

  const AccentPreset(this.label, this.primary, this.secondary, this.glow);
}
