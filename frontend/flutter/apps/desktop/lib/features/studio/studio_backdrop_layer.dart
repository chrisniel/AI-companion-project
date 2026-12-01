import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

import '../../platform/desktop_client_settings.dart';
import 'character_stage_presenter.dart';

/// Layer 0: Full-content-area Studio backdrop with procedural fallback and
/// balanced contrast scrim (`dim` default 30%) so presets and photos breathe.
class StudioBackdropLayer extends StatelessWidget {
  const StudioBackdropLayer({
    super.key,
    required this.preset,
    this.backdropMode = StudioBackdropMode.preset,
    this.customBackdropProvider,
    this.backdropDim = 0.30,
  });

  final StudioBackdropPreset preset;
  final StudioBackdropMode backdropMode;
  final ImageProvider<Object>? customBackdropProvider;
  final double backdropDim;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final scrimBase = ext?.appBg ?? const Color(0xFF0F172A);
    final effectiveDim = backdropDim.clamp(0.0, 0.75);

    Widget? backgroundVisual;
    if (backdropMode == StudioBackdropMode.custom &&
        customBackdropProvider != null) {
      backgroundVisual = Image(
        image: customBackdropProvider!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return CustomPaint(
            painter: StudioAtmospherePainter(preset: preset),
            size: Size.infinite,
          );
        },
      );
    } else if (backdropMode == StudioBackdropMode.preset ||
        (backdropMode == StudioBackdropMode.custom &&
            customBackdropProvider == null)) {
      backgroundVisual = Image.asset(
        preset.assetPath,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return CustomPaint(
            painter: StudioAtmospherePainter(preset: preset),
            size: Size.infinite,
          );
        },
      );
    }

    // Match App mode leaves DesktopShell's global CompanionBackgroundLayer unobstructed
    // while applying only a subtle optional contrast tint if backdropDim > 0.
    return Stack(
      fit: StackFit.expand,
      children: [
        if (backgroundVisual != null) backgroundVisual,
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  scrimBase.withValues(alpha: (effectiveDim * 0.85).clamp(0.0, 0.70)),
                  scrimBase.withValues(alpha: (effectiveDim * 0.15).clamp(0.0, 0.15)),
                  scrimBase.withValues(alpha: (effectiveDim * 0.15).clamp(0.0, 0.15)),
                  scrimBase.withValues(alpha: effectiveDim.clamp(0.0, 0.75)),
                ],
                stops: const [0.0, 0.28, 0.66, 1.0],
              ),
            ),
          ),
        ),
        if (backgroundVisual != null)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    scrimBase.withValues(alpha: (effectiveDim * 0.55).clamp(0.0, 0.45)),
                    Colors.transparent,
                    Colors.transparent,
                    scrimBase.withValues(alpha: (effectiveDim * 0.75).clamp(0.0, 0.55)),
                  ],
                  stops: const [0.0, 0.16, 0.84, 1.0],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Fallback painter rendering atmospheric procedural gradient when assets are missing.
class StudioAtmospherePainter extends CustomPainter {
  const StudioAtmospherePainter({required this.preset});

  final StudioBackdropPreset preset;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: preset.gradientColors,
    );
    final paint = Paint()..shader = gradient.createShader(rect);
    canvas.drawRect(rect, paint);

    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.7,
        colors: [
          preset.gradientColors[1].withValues(alpha: 0.4),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.45),
      size.width * 0.4,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant StudioAtmospherePainter oldDelegate) {
    return oldDelegate.preset != preset;
  }
}
