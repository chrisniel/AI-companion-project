import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/appearance_tokens.dart';
import '../tokens/color_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/motion_tokens.dart';
import '../tokens/typography.dart';

enum CompanionButtonVariant {
  primary,
  secondary,
  neumorphic,
  ghost,
  danger,
}

enum CompanionButtonSize {
  sm,
  md,
  lg,
}

/// Multi-variant tactile button matching Web `Button.tsx` with accessible Light/Dark primary contrast.
class CompanionButton extends StatefulWidget {
  const CompanionButton({
    super.key,
    required this.child,
    this.onPressed,
    this.variant = CompanionButtonVariant.primary,
    this.size = CompanionButtonSize.md,
    this.selected = false,
    this.isLoading = false,
    this.leftIcon,
    this.rightIcon,
    this.fullWidth = false,
    this.tooltip,
    this.padding,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final CompanionButtonVariant variant;
  final CompanionButtonSize size;
  final bool selected;
  final bool isLoading;
  final Widget? leftIcon;
  final Widget? rightIcon;
  final bool fullWidth;
  final String? tooltip;
  final EdgeInsetsGeometry? padding;

  @override
  State<CompanionButton> createState() => _CompanionButtonState();
}

class _CompanionButtonState extends State<CompanionButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<CompanionThemeExtension>();
    final isDark = theme.brightness == Brightness.dark;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = CompanionMotion.resolve(
      CompanionMotion.fast,
      preference: ext?.animationPreference ?? AnimationPreference.fluid,
      disableAnimations: disableAnimations,
    );

    final accent = ext?.accent ?? theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;
    final intensity = ext?.effectIntensity ?? EffectIntensity.normal;

    final BorderRadius radius = switch (widget.size) {
      CompanionButtonSize.sm => CompanionRadius.borderSm,
      CompanionButtonSize.md => CompanionRadius.borderMd,
      CompanionButtonSize.lg => CompanionRadius.borderLg,
    };

    final EdgeInsetsGeometry padding = widget.padding ??
        switch (widget.size) {
          CompanionButtonSize.sm =>
            const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          CompanionButtonSize.md =>
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          CompanionButtonSize.lg =>
            const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
        };

    final TextStyle textStyle = switch (widget.size) {
      CompanionButtonSize.sm =>
        CompanionTypography.bodySmall.copyWith(fontWeight: FontWeight.w600),
      CompanionButtonSize.md =>
        CompanionTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600),
      CompanionButtonSize.lg =>
        CompanionTypography.titleSmall.copyWith(fontWeight: FontWeight.w600),
    };

    Color bgColor;
    Color fgColor;
    Color borderColor;
    List<BoxShadow> shadows = const [];

    switch (widget.variant) {
      case CompanionButtonVariant.primary:
        bgColor = accent;
        fgColor = onPrimary;
        borderColor = _focused
            ? (isDark ? Colors.white : CompanionColors.lightTextPrimary)
            : Colors.white.withValues(alpha: 0.22);
        shadows = [
          ...CompanionShadows.glowAccent(
            ext?.accentGlow ?? CompanionColors.glowForAccent(accent),
            small: true,
            intensity: intensity,
          ),
        ];
        break;

      case CompanionButtonVariant.secondary:
      case CompanionButtonVariant.neumorphic:
        bgColor = ext?.surfaceElevated ??
            (isDark
                ? CompanionColors.darkSurfaceElevated
                : CompanionColors.lightSurfaceElevated);
        fgColor = widget.selected
            ? accent
            : (ext?.textPrimary ?? CompanionColors.lightTextPrimary);
        borderColor = _focused || widget.selected
            ? accent
            : (ext?.borderSubtle ??
                (isDark
                    ? CompanionColors.darkBorderSubtle
                    : CompanionColors.lightBorderSubtle));
        if (!_pressed) {
          shadows = CompanionShadows.resolveRaised(
            isDark: isDark,
            intensity: intensity,
            hovered: _hovered,
          );
        }
        break;

      case CompanionButtonVariant.ghost:
        bgColor = _hovered || _pressed
            ? (ext?.surfaceSecondary ?? CompanionColors.lightSurfaceSecondary)
                .withValues(alpha: 0.55)
            : Colors.transparent;
        fgColor = widget.selected
            ? accent
            : (ext?.textPrimary ?? CompanionColors.lightTextPrimary);
        borderColor = _focused ? accent : Colors.transparent;
        break;

      case CompanionButtonVariant.danger:
        final danger = ext?.danger ?? CompanionColors.danger;
        bgColor = _hovered ? danger.withValues(alpha: 0.90) : danger;
        fgColor = Colors.white;
        borderColor = _focused ? Colors.white : Colors.transparent;
        break;
    }

    if (widget.selected && widget.variant != CompanionButtonVariant.primary) {
      bgColor = accent.withValues(alpha: 0.14);
      fgColor = accent;
      borderColor = accent;
    }

    final iconSize = switch (widget.size) {
      CompanionButtonSize.sm => 15.0,
      CompanionButtonSize.md => 16.0,
      CompanionButtonSize.lg => 18.0,
    };

    Widget buttonChild = Row(
      mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading) ...[
          SizedBox(
            width: iconSize,
            height: iconSize,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fgColor),
            ),
          ),
          const SizedBox(width: CompanionSpacing.xs),
        ] else if (widget.leftIcon != null) ...[
          IconTheme(
            data: IconThemeData(size: iconSize, color: fgColor),
            child: widget.leftIcon!,
          ),
          const SizedBox(width: CompanionSpacing.xs + 2),
        ],
        Flexible(
          child: DefaultTextStyle(
            style: textStyle.copyWith(color: fgColor),
            child: widget.child,
          ),
        ),
        if (!widget.isLoading && widget.rightIcon != null) ...[
          const SizedBox(width: CompanionSpacing.xs + 2),
          IconTheme(
            data: IconThemeData(size: iconSize, color: fgColor),
            child: widget.rightIcon!,
          ),
        ],
      ],
    );

    Widget result = FocusableActionDetector(
      enabled: _enabled,
      mouseCursor:
          _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onShowHoverHighlight: (value) {
        if (_hovered != value) {
          setState(() {
            _hovered = value;
            if (!value) _pressed = false;
          });
        }
      },
      onShowFocusHighlight: (value) {
        if (_focused != value) {
          setState(() => _focused = value);
        }
      },
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onPressed?.call();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        enabled: _enabled,
        selected: widget.selected,
        child: Listener(
          onPointerDown: (_) {
            if (_enabled) setState(() => _pressed = true);
          },
          onPointerUp: (_) {
            if (_enabled) setState(() => _pressed = false);
          },
          onPointerCancel: (_) {
            if (_enabled) setState(() => _pressed = false);
          },
          child: GestureDetector(
            onTap: _enabled ? widget.onPressed : null,
            child: AnimatedOpacity(
              duration: duration,
              opacity: _enabled ? 1.0 : 0.45,
              child: AnimatedContainer(
                duration: duration,
                curve: CompanionMotion.easeOut,
                width: widget.fullWidth ? double.infinity : null,
                padding: padding,
                transform: _pressed && _enabled
                    ? Matrix4.diagonal3Values(0.98, 0.98, 1.0)
                    : Matrix4.identity(),
                transformAlignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: radius,
                  border: Border.all(
                    color: borderColor,
                    width: _focused ? 2.0 : 1.0,
                  ),
                  boxShadow: shadows,
                ),
                child: buttonChild,
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      result = Tooltip(
        message: widget.tooltip!,
        waitDuration: const Duration(milliseconds: 350),
        child: result,
      );
    }

    return result;
  }
}
