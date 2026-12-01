import 'dart:async';

import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared bottom scroll clearance applied across non-Chat scrollable workspaces
/// so floating controls never obscure bottom actions above [GlobalAskPill].
const double kGlobalAskPillBottomInset = 76.0;

/// Resolves a safe companion name for display on pills and composer hints,
/// falling back cleanly when offline or unassigned.
String resolveSafeCompanionDisplayName(String? rawName) {
  final trimmed = rawName?.trim() ?? '';
  if (trimmed.isEmpty || trimmed.toLowerCase() == 'disconnected') {
    return 'Companion';
  }
  return trimmed;
}

/// Floating Cached-Mica quick-jump pill anchored at the bottom of non-Chat tabs.
class GlobalAskPill extends StatefulWidget {
  const GlobalAskPill({
    super.key,
    required this.companionName,
    required this.onPressed,
  });

  final String? companionName;
  final VoidCallback onPressed;

  @override
  State<GlobalAskPill> createState() => _GlobalAskPillState();
}

class _GlobalAskPillState extends State<GlobalAskPill> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final displayName = resolveSafeCompanionDisplayName(widget.companionName);
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final labelText = 'Ask $displayName';
    final borderColor = (_focused || _hovered)
        ? accent.withValues(alpha: 0.65)
        : (ext?.surfaceGlassBorder ?? CompanionColors.lightSurfaceGlassBorder);

    return Semantics(
      button: true,
      label: '$labelText (Shortcut /)',
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) {
          if (_hovered != v) setState(() => _hovered = v);
        },
        onShowFocusHighlight: (v) {
          if (_focused != v) setState(() => _focused = v);
        },
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onPressed();
              return null;
            },
          ),
        },
        child: Tooltip(
          message: '$labelText (Press /)',
          child: GestureDetector(
            key: const Key('global_ask_pill'),
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) {
              unawaited(Future<void>.microtask(() {
                if (mounted) setState(() => _pressed = false);
              }));
            },
            onTapCancel: () => setState(() => _pressed = false),
            onTap: widget.onPressed,
            child: AnimatedScale(
              scale: _pressed ? 0.97 : 1.0,
              duration: CompanionMotion.fast,
              curve: CompanionMotion.easeOut,
              child: SoftGlassPanel(
                elevated: true,
                borderRadius: CompanionRadius.borderFull,
                borderColor: borderColor,
                borderWidth: _focused ? 1.5 : 1.0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 9,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.sparkles,
                      size: 15,
                      color: accent,
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 180),
                      child: Text(
                        labelText,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: CompanionTypography.bodySmall.copyWith(
                          color: ext?.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: ext?.surfaceRecessed ??
                            Colors.black.withValues(alpha: 0.08),
                        borderRadius: CompanionRadius.borderSm,
                        border: Border.all(
                          color: ext?.borderSubtle ??
                              CompanionColors.lightBorderSubtle,
                        ),
                      ),
                      child: Text(
                        '/',
                        style: CompanionTypography.caption.copyWith(
                          fontFamily: 'Consolas, monospace',
                          color: ext?.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      LucideIcons.chevronUp,
                      size: 14,
                      color: ext?.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
