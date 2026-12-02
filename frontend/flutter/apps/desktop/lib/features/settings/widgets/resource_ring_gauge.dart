import 'dart:math' as math;

import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

/// Calm, thin-stroke circular resource ring gauge for live/estimated host telemetry.
class ResourceRingGauge extends StatelessWidget {
  const ResourceRingGauge({
    super.key,
    required this.title,
    required this.centerValue,
    required this.subtitle,
    required this.fraction,
    this.ringColor,
    this.badgeText,
  });

  final String title;
  final String centerValue;
  final String subtitle;

  /// Value in `0.0..1.0`. Pass `null` when standby/unavailable (renders empty track).
  final double? fraction;
  final Color? ringColor;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = ringColor ?? ext?.accent ?? CompanionColors.lightAccent;
    final trackColor = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : Colors.black.withValues(alpha: 0.07);
    final clamped = fraction?.clamp(0.0, 1.0);

    return NeumorphicSurface(
      surfaceType: NeumorphicSurfaceType.recessed,
      borderRadius: CompanionRadius.borderMd,
      padding: const EdgeInsets.all(CompanionSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 82,
            height: 82,
            child: CustomPaint(
              painter: _RingGaugePainter(
                fraction: clamped,
                activeColor: accent,
                trackColor: trackColor,
              ),
              child: Center(
                child: Text(
                  centerValue,
                  textAlign: TextAlign.center,
                  style: CompanionTypography.titleSmall.copyWith(
                    color: ext?.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: CompanionSpacing.sm),
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  title,
                  style: CompanionTypography.bodySmall.copyWith(
                    color: ext?.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (badgeText != null) ...[
                const SizedBox(width: 4),
                CompanionBadge(
                  label: badgeText!,
                  size: CompanionBadgeSize.sm,
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: CompanionTypography.caption.copyWith(
              color: ext?.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Clean hardware stat tile for metrics without live percentage telemetry (e.g., CPU cores).
class ResourceStatTile extends StatelessWidget {
  const ResourceStatTile({
    super.key,
    required this.icon,
    required this.title,
    required this.primaryValue,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String primaryValue;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    return NeumorphicSurface(
      surfaceType: NeumorphicSurfaceType.recessed,
      borderRadius: CompanionRadius.borderMd,
      padding: const EdgeInsets.all(CompanionSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: accent),
          ),
          const SizedBox(height: CompanionSpacing.sm),
          Text(
            primaryValue,
            textAlign: TextAlign.center,
            style: CompanionTypography.titleSmall.copyWith(
              color: ext?.textPrimary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: CompanionTypography.bodySmall.copyWith(
              color: ext?.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: CompanionTypography.caption.copyWith(
              color: ext?.textSecondary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _RingGaugePainter extends CustomPainter {
  const _RingGaugePainter({
    required this.fraction,
    required this.activeColor,
    required this.trackColor,
  });

  final double? fraction;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 6.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    final value = fraction;
    if (value != null && value > 0) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * value,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingGaugePainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}
