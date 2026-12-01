import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

import '../../../controllers/desktop_settings_controller.dart';

/// Embedded real-time preview of environmental wallpaper diffusion,
/// frosted SoftGlass transparency, and tactile neumorphic controls.
///
/// Strictly free of infinite repeating animations so `pumpAndSettle()` completes immediately.
class LiveAppearancePreview extends StatefulWidget {
  const LiveAppearancePreview({
    super.key,
    required this.controller,
  });

  final DesktopSettingsController controller;

  @override
  State<LiveAppearancePreview> createState() => _LiveAppearancePreviewState();
}

class _LiveAppearancePreviewState extends State<LiveAppearancePreview> {
  bool _demoPressed = false;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final config = widget.controller.appearanceConfig;
    final bg = config.backgroundSettings;
    final glass = config.glassSettings;
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;

    return CompanionCard(
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header + Live Metrics Chips
          LayoutBuilder(
            builder: (context, constraints) {
              final titleColumn = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.sparkles, size: 16, color: accent),
                      const SizedBox(width: CompanionSpacing.xs),
                      Expanded(
                        child: Text(
                          'Live Appearance & Glass Preview',
                          style: CompanionTypography.bodyMedium.copyWith(
                            color: ext?.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Real-time preview of environmental background diffusion, frosted glass opacity, and tactile controls.',
                    style: CompanionTypography.caption.copyWith(
                      color: ext?.textSecondary,
                    ),
                  ),
                ],
              );

              final metricChips = Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.end,
                children: [
                  CompanionBadge(
                    label: 'Opacity: ${glass.transparency}%',
                    size: CompanionBadgeSize.sm,
                  ),
                  CompanionBadge(
                    label: 'Blur: ${glass.blur}px',
                    size: CompanionBadgeSize.sm,
                  ),
                  CompanionBadge(
                    label: 'Overlay: ${bg.overlayOpacity}%',
                    size: CompanionBadgeSize.sm,
                  ),
                  CompanionBadge(
                    label: 'Text: ${config.textSize.label}',
                    size: CompanionBadgeSize.sm,
                  ),
                ],
              );

              if (constraints.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    titleColumn,
                    const SizedBox(height: CompanionSpacing.sm),
                    metricChips,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: titleColumn),
                  const SizedBox(width: CompanionSpacing.sm),
                  Flexible(child: metricChips),
                ],
              );
            },
          ),

          const SizedBox(height: CompanionSpacing.md),

          // Simulated Environmental Wallpaper Canvas Frame
          ClipRRect(
            borderRadius: CompanionRadius.borderLg,
            child: Container(
              constraints: const BoxConstraints(minHeight: 260),
              decoration: BoxDecoration(
                borderRadius: CompanionRadius.borderLg,
                border: Border.all(
                  color: ext?.borderSubtle ?? CompanionColors.lightBorderSubtle,
                ),
              ),
              child: CompanionMicaScope(
                settings: bg,
                customImageProvider:
                    widget.controller.resolveCustomWallpaperImageProvider(),
                lowImpactYield: widget.controller.lowImpactVisualYield,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CompanionBackgroundLayer(
                        settings: bg,
                        customImageProvider: widget.controller
                            .resolveCustomWallpaperImageProvider(),
                        lowImpactYield: widget.controller.lowImpactVisualYield,
                      ),
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(CompanionSpacing.lg),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 540),
                          child: SoftGlassPanel(
                            elevated: true,
                            lowImpactYield:
                                widget.controller.lowImpactVisualYield,
                            padding: const EdgeInsets.all(CompanionSpacing.lg),
                            child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Card Top Row
                              Container(
                                padding: const EdgeInsets.only(
                                  bottom: CompanionSpacing.md,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: ext?.borderSubtle ??
                                          CompanionColors.lightBorderSubtle,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: accent,
                                        borderRadius: CompanionRadius.borderMd,
                                        boxShadow: ext?.accentGlowShadowSm ??
                                            const [],
                                      ),
                                      child: Icon(
                                        LucideIcons.bot,
                                        size: 16,
                                        color: onPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: CompanionSpacing.sm),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Companion Glass Surface',
                                            style: CompanionTypography.bodyMedium
                                                .copyWith(
                                              color: ext?.textPrimary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            '${bg.type.label} · ${isDark ? "Dark" : "Light"} Canvas',
                                            style: CompanionTypography.caption
                                                .copyWith(
                                              color: ext?.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const CompanionBadge(
                                      label: 'DIFFUSION ACTIVE',
                                      variant: CompanionBadgeVariant.success,
                                      size: CompanionBadgeSize.sm,
                                      dot: true,
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: CompanionSpacing.md),

                              // Raised vs Recessed preview row
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final sideBySide = constraints.maxWidth >= 460;
                                  final raisedTile = NeumorphicSurface(
                                    surfaceType: NeumorphicSurfaceType.raised,
                                    padding: const EdgeInsets.all(
                                      CompanionSpacing.md,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Raised Surface',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: CompanionTypography
                                                    .bodySmall
                                                    .copyWith(
                                                  color: ext?.textPrimary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Icon(
                                              LucideIcons.zap,
                                              size: 14,
                                              color: accent,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Crisp physical contrast guarantees sharp readability over tinted glass.',
                                          style: CompanionTypography.caption
                                              .copyWith(
                                            color: ext?.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(
                                          height: CompanionSpacing.sm,
                                        ),
                                        SizedBox(
                                          width: double.infinity,
                                          child: NeumorphicButton(
                                            size: NeumorphicButtonSize.sm,
                                            selected: _demoPressed,
                                            accentOnSelected: false,
                                            onPressed: () => setState(
                                              () => _demoPressed = !_demoPressed,
                                            ),
                                            child: Text(
                                              _demoPressed
                                                  ? 'Pressed State Active'
                                                  : 'Click to Press',
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );

                                  final recessedTile = NeumorphicSurface(
                                    surfaceType: NeumorphicSurfaceType.recessed,
                                    padding: const EdgeInsets.all(
                                      CompanionSpacing.md,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Recessed Sensor',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: CompanionTypography
                                                    .bodySmall
                                                    .copyWith(
                                                  color: ext?.textPrimary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Icon(
                                              LucideIcons.slidersHorizontal,
                                              size: 14,
                                              color: ext?.textMuted,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(
                                          height: CompanionSpacing.sm,
                                        ),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.baseline,
                                          textBaseline:
                                              TextBaseline.alphabetic,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                'INFERENCE',
                                                style: CompanionTypography
                                                    .caption
                                                    .copyWith(
                                                  color: ext?.textMuted,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '42.8 t/s',
                                              style: CompanionTypography
                                                  .titleSmall
                                                  .copyWith(
                                                color: ext?.textPrimary,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(
                                          height: CompanionSpacing.sm,
                                        ),
                                        ClipRRect(
                                          borderRadius:
                                              CompanionRadius.borderFull,
                                          child: LinearProgressIndicator(
                                            value: 0.74,
                                            minHeight: 6,
                                            backgroundColor:
                                                ext?.surfaceSecondary,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              accent,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );

                                  if (sideBySide) {
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(child: raisedTile),
                                        const SizedBox(
                                          width: CompanionSpacing.md,
                                        ),
                                        Expanded(child: recessedTile),
                                      ],
                                    );
                                  }

                                  return Column(
                                    children: [
                                      raisedTile,
                                      const SizedBox(
                                        height: CompanionSpacing.sm,
                                      ),
                                      recessedTile,
                                    ],
                                  );
                                },
                              ),

                              const SizedBox(height: CompanionSpacing.md),

                              // Bottom Action Row
                              Container(
                                padding: const EdgeInsets.only(
                                  top: CompanionSpacing.sm,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: ext?.borderSubtle ??
                                          CompanionColors.lightBorderSubtle,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Accent: ${config.customAccentColor != null ? "Custom Hex" : config.accentPreset.label}',
                                        style: CompanionTypography.caption
                                            .copyWith(
                                          color: ext?.textSecondary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    CompanionButton(
                                      size: CompanionButtonSize.sm,
                                      variant: CompanionButtonVariant.primary,
                                      leftIcon: const Icon(
                                        LucideIcons.circleCheck,
                                      ),
                                      onPressed: () => setState(
                                        () => _demoPressed = !_demoPressed,
                                      ),
                                      child: const Text('Action Button'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
