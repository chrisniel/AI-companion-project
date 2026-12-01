import 'dart:async';
import 'dart:collection';

import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

/// Severity levels for transient floating glass notifications in [DesktopShell].
enum CompanionToastSeverity {
  info,
  success,
  warning,
  error,
}

/// Immutable toast model managed by [CompanionToastController].
class CompanionToastEntry {
  const CompanionToastEntry({
    required this.id,
    required this.severity,
    required this.title,
    required this.message,
    required this.duration,
    this.actionLabel,
    this.onAction,
  });

  final String id;
  final CompanionToastSeverity severity;
  final String title;
  final String message;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class _ToastTimerState {
  _ToastTimerState({
    required this.entry,
    required this.remainingMs,
  });

  final CompanionToastEntry entry;
  int remainingMs;
  int? startedAtEpochMs;
  Timer? timer;
  bool paused = false;
}

/// Manages a bounded stack (up to 3) of auto-dismissing, pause-on-hover toasts.
class CompanionToastController extends ChangeNotifier {
  static const int maxVisibleToasts = 3;

  final List<_ToastTimerState> _items = <_ToastTimerState>[];
  int _nextId = 1;
  bool _disposed = false;

  UnmodifiableListView<CompanionToastEntry> get toasts =>
      UnmodifiableListView(_items.map((e) => e.entry));

  static Duration defaultDurationFor(CompanionToastSeverity severity) {
    switch (severity) {
      case CompanionToastSeverity.info:
      case CompanionToastSeverity.success:
        return const Duration(seconds: 4);
      case CompanionToastSeverity.warning:
        return const Duration(seconds: 6);
      case CompanionToastSeverity.error:
        return const Duration(seconds: 7);
    }
  }

  String show({
    required CompanionToastSeverity severity,
    required String title,
    required String message,
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (_disposed) return '';
    final normalizedMsg = message.trim();
    for (final existing in _items) {
      if (existing.entry.severity == severity &&
          existing.entry.message == normalizedMsg) {
        return existing.entry.id;
      }
    }

    while (_items.length >= maxVisibleToasts) {
      final oldest = _items.removeAt(0);
      oldest.timer?.cancel();
    }

    final id = 'toast_${_nextId++}';
    final effectiveDuration = duration ?? defaultDurationFor(severity);
    final entry = CompanionToastEntry(
      id: id,
      severity: severity,
      title: title,
      message: normalizedMsg,
      duration: effectiveDuration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
    final state = _ToastTimerState(
      entry: entry,
      remainingMs: effectiveDuration.inMilliseconds,
    );
    _items.add(state);
    _armTimer(state);
    notifyListeners();
    return id;
  }

  void _armTimer(_ToastTimerState state) {
    state.timer?.cancel();
    if (_disposed || state.paused) return;
    final ms = state.remainingMs;
    if (ms <= 0) {
      dismiss(state.entry.id);
      return;
    }
    state.startedAtEpochMs = DateTime.now().millisecondsSinceEpoch;
    state.timer = Timer(Duration(milliseconds: ms), () {
      dismiss(state.entry.id);
    });
  }

  void pause(String id) {
    final idx = _items.indexWhere((e) => e.entry.id == id);
    if (idx < 0) return;
    final state = _items[idx];
    if (state.paused) return;
    state.paused = true;
    state.timer?.cancel();
    state.timer = null;
    if (state.startedAtEpochMs != null) {
      final elapsed =
          DateTime.now().millisecondsSinceEpoch - state.startedAtEpochMs!;
      state.remainingMs = (state.remainingMs - elapsed).clamp(500, 60000);
    }
    state.startedAtEpochMs = null;
  }

  void resume(String id) {
    final idx = _items.indexWhere((e) => e.entry.id == id);
    if (idx < 0) return;
    final state = _items[idx];
    if (!state.paused) return;
    state.paused = false;
    _armTimer(state);
  }

  void dismiss(String id) {
    final idx = _items.indexWhere((e) => e.entry.id == id);
    if (idx < 0) return;
    final removed = _items.removeAt(idx);
    removed.timer?.cancel();
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final state in _items) {
      state.timer?.cancel();
    }
    _items.clear();
    super.dispose();
  }
}

/// Exposes [CompanionToastController] to descendant screens via InheritedNotifier.
class CompanionToastScope extends InheritedNotifier<CompanionToastController> {
  const CompanionToastScope({
    super.key,
    required CompanionToastController controller,
    required super.child,
  }) : super(notifier: controller);

  static CompanionToastController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<CompanionToastScope>()
        ?.notifier;
  }
}

/// Floating bottom-right glass stack rendering [CompanionToastController] items.
class CompanionToastOverlay extends StatelessWidget {
  const CompanionToastOverlay({
    super.key,
    required this.controller,
    this.bottomOffset = 20.0,
  });

  final CompanionToastController controller;
  final double bottomOffset;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final items = controller.toasts;
        if (items.isEmpty) {
          return const SizedBox.shrink();
        }
        return Positioned(
          right: 20.0,
          bottom: bottomOffset,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(height: CompanionSpacing.sm),
                  _ToastCard(
                    entry: items[i],
                    ext: ext,
                    controller: controller,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ToastCard extends StatelessWidget {
  const _ToastCard({
    required this.entry,
    required this.ext,
    required this.controller,
  });

  final CompanionToastEntry entry;
  final CompanionThemeExtension? ext;
  final CompanionToastController controller;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color tint) = switch (entry.severity) {
      CompanionToastSeverity.info => (
          LucideIcons.info,
          ext?.accent ?? CompanionColors.lightAccent,
        ),
      CompanionToastSeverity.success => (
          LucideIcons.circleCheck,
          ext?.success ?? CompanionColors.success,
        ),
      CompanionToastSeverity.warning => (
          LucideIcons.triangleAlert,
          ext?.warning ?? CompanionColors.warning,
        ),
      CompanionToastSeverity.error => (
          LucideIcons.circleAlert,
          ext?.danger ?? CompanionColors.danger,
        ),
    };

    return MouseRegion(
      onEnter: (_) => controller.pause(entry.id),
      onExit: (_) => controller.resume(entry.id),
      child: SoftGlassPanel(
        key: Key('companion_toast_${entry.id}'),
        elevated: true,
        borderColor: tint.withValues(alpha: 0.42),
        borderRadius: CompanionRadius.borderLg,
        padding: const EdgeInsets.symmetric(
          horizontal: CompanionSpacing.md,
          vertical: CompanionSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon, size: 17, color: tint),
            ),
            const SizedBox(width: CompanionSpacing.sm),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    style: CompanionTypography.bodySmall.copyWith(
                      color: ext?.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.message,
                    style: CompanionTypography.caption.copyWith(
                      color: ext?.textSecondary,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (entry.actionLabel != null && entry.onAction != null) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      key: Key('companion_toast_action_${entry.id}'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        final action = entry.onAction;
                        controller.dismiss(entry.id);
                        action?.call();
                      },
                      child: Text(
                        entry.actionLabel!,
                        style: CompanionTypography.caption.copyWith(
                          color: tint,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              key: Key('companion_toast_close_${entry.id}'),
              tooltip: 'Dismiss',
              onPressed: () => controller.dismiss(entry.id),
              icon: Icon(LucideIcons.x, size: 14, color: ext?.textMuted),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            ),
          ],
        ),
      ),
    );
  }
}
