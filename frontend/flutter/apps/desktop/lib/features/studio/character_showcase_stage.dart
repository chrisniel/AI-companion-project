import 'package:companion_design/companion_design.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../shell/desktop_autoscroll_overlay.dart';
import 'character_stage_presenter.dart';

/// Layer 1: Open Character Showcase Stage featuring:
/// - Top-Left Read-Only Character Status HUD (Name, Active badge, Mood, Voice & Vibe)
/// - Top-Right Zoom (`- 100% +`) + Backdrop menu pill (clear of bottom Ask pill)
/// - Wheel zoom (no Ctrl needed) and Left/Middle/Right-drag camera pan
/// - Smooth Edit Mode camera zoom (`1.0x -> 1.18x`) & pan inspection
/// - Subtle `<= 25%` opacity Ambient Mood Halo (`04_Emotion_and_Visual_Presence.md` §4)
class CharacterShowcaseStage extends StatefulWidget {
  const CharacterShowcaseStage({
    super.key,
    required this.spec,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onResetZoom,
    this.onPanUpdate,
    required this.onSelectBackdrop,
    this.isCompactMode = false,
    this.onToggleDrawer,
  });

  final CharacterStageVisualSpec spec;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onResetZoom;
  final void Function(Offset delta, double effectiveZoom)? onPanUpdate;
  final ValueChanged<StudioBackdropPreset> onSelectBackdrop;
  final bool isCompactMode;
  final VoidCallback? onToggleDrawer;

  @override
  State<CharacterShowcaseStage> createState() => _CharacterShowcaseStageState();
}

class _CharacterShowcaseStageState extends State<CharacterShowcaseStage> {
  int _lastWheelZoomMs = 0;

  void _handleStagePointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    final dy = event.scrollDelta.dy;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - _lastWheelZoomMs < 60) return;
      _lastWheelZoomMs = nowMs;
      if (dy < 0) {
        if (widget.spec.zoomLevel < 2.0) widget.onZoomIn();
      } else {
        if (widget.spec.zoomLevel > 1.0) widget.onZoomOut();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final cameraAnimDuration = spec.lowImpactYield
        ? Duration.zero
        : CompanionMotion.resolve(
            CompanionMotion.normal,
            preference: spec.animationPreference,
            disableAnimations: disableAnimations,
          );
    final haloColor = CharacterStagePresenter.resolveMoodHaloColor(
      spec.moodLabel,
      fallbackAccent: accent,
    );
    final haloOpacity = CharacterStagePresenter.resolveMoodHaloOpacity(
      intensity: spec.moodIntensity,
      lowImpactYield: spec.lowImpactYield,
    );

    final assetPath = CharacterStagePresenter.resolveAvatarPath(spec.avatarAsset);

    return DesktopAutoScrollIgnoreScope(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showSecondaryHud = constraints.maxWidth >= 460;

          return TweenAnimationBuilder<double>(
            tween: Tween<double>(end: spec.isEditing ? 1.18 : 1.0),
            duration: cameraAnimDuration,
            curve: CompanionMotion.easeOut,
            builder: (context, editZoomMultiplier, _) {
              final effectiveZoom =
                  (spec.zoomLevel * editZoomMultiplier).clamp(1.0, 2.2);

              return Stack(
                alignment: Alignment.center,
                children: [
                  // 1. Center Character Portrait + Ambient Mood Halo + Camera Zoom/Pan
                  Positioned.fill(
                    child: Listener(
                      key: const Key('studio_stage_pointer_surface'),
                      behavior: HitTestBehavior.translucent,
                      onPointerSignal: _handleStagePointerSignal,
                      onPointerMove: widget.onPanUpdate == null
                          ? null
                          : (event) {
                              if ((event.buttons &
                                      (kMiddleMouseButton |
                                          kSecondaryMouseButton)) !=
                                  0) {
                                widget.onPanUpdate!(
                                  event.delta,
                                  effectiveZoom,
                                );
                              }
                            },
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onPanUpdate: widget.onPanUpdate != null
                            ? (details) => widget.onPanUpdate!(
                                  details.delta,
                                  effectiveZoom,
                                )
                            : null,
                        child: Center(
                          child: Transform.translate(
                            offset: spec.panOffset,
                            child: Transform.scale(
                              scale: effectiveZoom,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  24.0,
                                  68.0,
                                  24.0,
                                  52.0,
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    if (haloOpacity > 0.0)
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: Container(
                                            key: const Key(
                                              'studio_ambient_mood_halo',
                                            ),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: RadialGradient(
                                                radius: 0.72,
                                                colors: [
                                                  haloColor.withValues(
                                                    alpha: haloOpacity,
                                                  ),
                                                  haloColor.withValues(
                                                    alpha: haloOpacity * 0.35,
                                                  ),
                                                  haloColor.withValues(
                                                    alpha: 0.0,
                                                  ),
                                                ],
                                                stops: const [0.0, 0.45, 1.0],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    _buildPortraitImage(
                                      assetPath: assetPath,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 2. Top-Left Read-Only Status HUD + Top-Right Zoom & Backdrop Controls
                  Positioned(
                    top: 12.0,
                    left: 12.0,
                    right: 12.0,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 260),
                            child: _ReadOnlyStatusHud(
                              key: const Key('studio_status_hud'),
                              spec: spec,
                              showSecondary: showSecondaryHud,
                              accent: accent,
                              ext: ext,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        SoftGlassPanel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.0,
                            vertical: 2.0,
                          ),
                          borderRadius: CompanionRadius.borderFull,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.isCompactMode &&
                                  widget.onToggleDrawer != null) ...[
                                IconButton(
                                  key: const Key(
                                    'studio_compact_library_button',
                                  ),
                                  icon: Icon(
                                    spec.isEditing
                                        ? LucideIcons.slidersHorizontal
                                        : LucideIcons.users,
                                    size: 16,
                                  ),
                                  tooltip: spec.isEditing
                                      ? 'Open Inspector'
                                      : 'Open Roster',
                                  onPressed: widget.onToggleDrawer,
                                  visualDensity: VisualDensity.compact,
                                ),
                                SizedBox(
                                  height: 18,
                                  child: VerticalDivider(
                                    color: ext?.borderSubtle,
                                    thickness: 1,
                                    width: 8,
                                  ),
                                ),
                              ],
                              IconButton(
                                icon: const Icon(LucideIcons.zoomOut, size: 15),
                                tooltip: 'Zoom Out',
                                onPressed: spec.zoomLevel > 1.0
                                    ? widget.onZoomOut
                                    : null,
                                visualDensity: VisualDensity.compact,
                              ),
                              TextButton(
                                onPressed: widget.onResetZoom,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  '${(effectiveZoom * 100).toInt()}%',
                                  style: CompanionTypography.caption.copyWith(
                                    fontFamily: 'Consolas, monospace',
                                    color: ext?.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(LucideIcons.zoomIn, size: 15),
                                tooltip: 'Zoom In',
                                onPressed: spec.zoomLevel < 2.0
                                    ? widget.onZoomIn
                                    : null,
                                visualDensity: VisualDensity.compact,
                              ),
                              SizedBox(
                                height: 18,
                                child: VerticalDivider(
                                  color: ext?.borderSubtle,
                                  thickness: 1,
                                  width: 8,
                                ),
                              ),
                              PopupMenuButton<StudioBackdropPreset>(
                                icon: const Icon(LucideIcons.image, size: 15),
                                tooltip:
                                    'Backdrop: ${spec.backdropPreset.label}',
                                initialValue: spec.backdropPreset,
                                onSelected: widget.onSelectBackdrop,
                                itemBuilder: (context) {
                                  return StudioBackdropPreset.values.map((p) {
                                    return PopupMenuItem<StudioBackdropPreset>(
                                      value: p,
                                      child: Row(
                                        children: [
                                          Icon(
                                            p == spec.backdropPreset
                                                ? LucideIcons.circleCheck
                                                : LucideIcons.circle,
                                            size: 15,
                                            color: ext?.accent,
                                          ),
                                          const SizedBox(width: 8.0),
                                          Text(p.label),
                                        ],
                                      ),
                                    );
                                  }).toList();
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPortraitImage({required String? assetPath}) {
    final spec = widget.spec;
    if (spec.customAvatarProvider != null) {
      return Image(
        key: const Key('studio_custom_avatar_image'),
        image: spec.customAvatarProvider!,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          if (assetPath != null) {
            return Image.asset(
              assetPath,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  ArchetypeSilhouetteStageWidget(name: spec.displayName),
            );
          }
          return ArchetypeSilhouetteStageWidget(name: spec.displayName);
        },
      );
    }
    if (assetPath != null) {
      return Image.asset(
        assetPath,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return ArchetypeSilhouetteStageWidget(name: spec.displayName);
        },
      );
    }
    return ArchetypeSilhouetteStageWidget(name: spec.displayName);
  }
}

class _ReadOnlyStatusHud extends StatelessWidget {
  const _ReadOnlyStatusHud({
    super.key,
    required this.spec,
    required this.showSecondary,
    required this.accent,
    required this.ext,
  });

  final CharacterStageVisualSpec spec;
  final bool showSecondary;
  final Color accent;
  final CompanionThemeExtension? ext;

  @override
  Widget build(BuildContext context) {
    final isActive = spec.badgeText == 'Active in Chat';

    return SoftGlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 9.0),
      borderRadius: CompanionRadius.borderLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                spec.displayName,
                style: CompanionTypography.titleSmall.copyWith(
                  color: ext?.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (spec.badgeText.isNotEmpty)
                CompanionBadge(
                  label: spec.badgeText,
                  variant: isActive
                      ? CompanionBadgeVariant.success
                      : CompanionBadgeVariant.accent,
                  size: CompanionBadgeSize.sm,
                  dot: isActive,
                ),
            ],
          ),
          if (showSecondary) ...[
            if (spec.moodLabel != null || spec.voiceLabel != null) ...[
              const SizedBox(height: 4),
              Text(
                [
                  if (spec.moodLabel != null)
                    '${spec.moodLabel} · ${spec.moodIntensity}%',
                  if (spec.voiceLabel != null) spec.voiceLabel!,
                ].join(' • '),
                style: CompanionTypography.caption.copyWith(
                  color: ext?.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (spec.styleSummary != null && spec.styleSummary!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                spec.styleSummary!,
                style: CompanionTypography.caption.copyWith(
                  color: ext?.textMuted,
                  fontSize: 10.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Stylized silhouette avatar widget rendered when portrait raster asset is missing.
class ArchetypeSilhouetteStageWidget extends StatelessWidget {
  const ArchetypeSilhouetteStageWidget({
    super.key,
    required this.name,
  });

  final String name;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();

    return AspectRatio(
      aspectRatio: 3 / 4,
      child: Container(
        decoration: BoxDecoration(
          color: (ext?.surfaceElevated ?? const Color(0xFF1E293B))
              .withValues(alpha: 0.6),
          borderRadius: CompanionRadius.borderXl,
          border: Border.all(
            color: ext?.borderHighlight ?? const Color(0xFF334155),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.userCheck,
              size: 84,
              color: ext?.accent ?? Colors.blueAccent,
            ),
            const SizedBox(height: 16.0),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                name,
                style: CompanionTypography.titleMedium.copyWith(
                  color: ext?.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
