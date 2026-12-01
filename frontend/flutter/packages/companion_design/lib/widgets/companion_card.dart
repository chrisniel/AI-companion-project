import 'package:flutter/material.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/appearance_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/motion_tokens.dart';
import 'neumorphic_surface.dart';
import 'soft_glass_panel.dart';

enum CompanionCardVariant {
  elevated,
  raised,
  recessed,
  flat,
  glass,
}

/// Content card container matching Web `Card.tsx`.
class CompanionCard extends StatefulWidget {
  const CompanionCard({
    super.key,
    required this.child,
    this.variant = CompanionCardVariant.elevated,
    this.hoverable = false,
    this.padding,
    this.borderRadius,
    this.onTap,
    this.borderColor,
    this.width,
    this.height,
  });

  final Widget child;
  final CompanionCardVariant variant;
  final bool hoverable;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;
  final Color? borderColor;
  final double? width;
  final double? height;

  @override
  State<CompanionCard> createState() => _CompanionCardState();
}

class _CompanionCardState extends State<CompanionCard> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final density = ext?.interfaceDensity ?? InterfaceDensity.comfortable;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = CompanionMotion.resolve(
      CompanionMotion.normal,
      preference: ext?.animationPreference ?? AnimationPreference.fluid,
      disableAnimations: disableAnimations,
    );
    final effectivePadding = widget.padding ??
        EdgeInsets.all(CompanionSpacing.scaled(20, density));
    final effectiveRadius = widget.borderRadius ?? CompanionRadius.borderLg;
    final accent = ext?.accent ?? Theme.of(context).colorScheme.primary;
    final effectiveBorder = _focused
        ? accent
        : (widget.borderColor ??
            (_hovered && widget.hoverable
                ? accent.withValues(alpha: 0.35)
                : null));

    final Widget surface = switch (widget.variant) {
      CompanionCardVariant.glass => SoftGlassPanel(
          width: widget.width,
          height: widget.height,
          padding: effectivePadding,
          borderRadius: effectiveRadius,
          borderColor: effectiveBorder,
          borderWidth: _focused ? 2.0 : 1.0,
          child: widget.child,
        ),
      CompanionCardVariant.elevated ||
      CompanionCardVariant.raised =>
        NeumorphicSurface(
          surfaceType: NeumorphicSurfaceType.raised,
          width: widget.width,
          height: widget.height,
          padding: effectivePadding,
          borderRadius: effectiveRadius,
          borderColor: effectiveBorder,
          borderWidth: _focused ? 2.0 : 1.0,
          child: widget.child,
        ),
      CompanionCardVariant.recessed => NeumorphicSurface(
          surfaceType: NeumorphicSurfaceType.recessed,
          width: widget.width,
          height: widget.height,
          padding: effectivePadding,
          borderRadius: effectiveRadius,
          borderColor: effectiveBorder,
          borderWidth: _focused ? 2.0 : 1.0,
          child: widget.child,
        ),
      CompanionCardVariant.flat => NeumorphicSurface(
          surfaceType: NeumorphicSurfaceType.flat,
          width: widget.width,
          height: widget.height,
          padding: effectivePadding,
          borderRadius: effectiveRadius,
          borderColor: effectiveBorder,
          borderWidth: _focused ? 2.0 : 1.0,
          child: widget.child,
        ),
    };

    if (!widget.hoverable && widget.onTap == null) {
      return surface;
    }

    return FocusableActionDetector(
      mouseCursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onShowHoverHighlight: (value) {
        if (_hovered != value) setState(() => _hovered = value);
      },
      onShowFocusHighlight: (value) {
        if (_focused != value) setState(() => _focused = value);
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: CompanionMotion.easeOut,
          transform: _hovered && widget.hoverable
              ? Matrix4.translationValues(0, -2, 0)
              : Matrix4.identity(),
          child: surface,
        ),
      ),
    );
  }
}
