import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/color_tokens.dart';
import '../tokens/layout_tokens.dart';
import '../tokens/motion_tokens.dart';
import '../tokens/typography.dart';

/// Tactile pill switch matching Web `Toggle.tsx`.
class CompanionToggle extends StatefulWidget {
  const CompanionToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.disabled = false,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final String? description;
  final bool disabled;

  @override
  State<CompanionToggle> createState() => _CompanionToggleState();
}

class _CompanionToggleState extends State<CompanionToggle> {
  bool _focused = false;

  bool get _enabled => !widget.disabled && widget.onChanged != null;

  void _toggle() {
    if (_enabled) {
      widget.onChanged!(!widget.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = CompanionMotion.resolve(
      CompanionMotion.normal,
      preference: ext?.animationPreference ?? AnimationPreference.fluid,
      disableAnimations: disableAnimations,
    );

    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final trackBg = widget.value
        ? accent.withValues(alpha: 0.28)
        : (ext?.surfaceRecessed ??
            (isDark
                ? CompanionColors.darkSurfaceRecessed
                : CompanionColors.lightSurfaceRecessed));
    final trackBorder = _focused
        ? accent
        : (widget.value
            ? accent.withValues(alpha: 0.55)
            : (ext?.borderSubtle ?? CompanionColors.lightBorderSubtle));

    return FocusableActionDetector(
      enabled: _enabled,
      mouseCursor:
          _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onShowFocusHighlight: (focused) {
        if (_focused != focused) setState(() => _focused = focused);
      },
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _toggle();
            return null;
          },
        ),
      },
      child: Semantics(
        toggled: widget.value,
        enabled: _enabled,
        label: widget.label,
        child: GestureDetector(
          onTap: _toggle,
          behavior: HitTestBehavior.opaque,
          child: AnimatedOpacity(
            duration: duration,
            opacity: _enabled ? 1.0 : 0.45,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: duration,
                  curve: CompanionMotion.easeOut,
                  width: 46,
                  height: 26,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: trackBg,
                    borderRadius: CompanionRadius.borderFull,
                    border: Border.all(
                      color: trackBorder,
                      width: _focused ? 2.0 : 1.0,
                    ),
                  ),
                  child: AnimatedAlign(
                    duration: duration,
                    curve: CompanionMotion.easeOut,
                    alignment: widget.value
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: widget.value
                            ? accent
                            : (ext?.surfaceElevated ??
                                (isDark
                                    ? CompanionColors.darkSurfaceElevated
                                    : CompanionColors.lightSurfaceElevated)),
                        shape: BoxShape.circle,
                        boxShadow: CompanionShadows.resolveRaised(
                          isDark: isDark,
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.label != null || widget.description != null) ...[
                  const SizedBox(width: CompanionSpacing.md),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.label != null)
                          Text(
                            widget.label!,
                            style: CompanionTypography.bodyMedium.copyWith(
                              color: ext?.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        if (widget.description != null)
                          Text(
                            widget.description!,
                            style: CompanionTypography.bodySmall.copyWith(
                              color: ext?.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
