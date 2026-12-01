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
    this.onDismissed,
  });

  final String id;
  final CompanionToastSeverity severity;
  final String title;
  final String message;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismissed;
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
  bool notifiedDismissed = false;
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
        return const Duration(seconds: 3);
      case CompanionToastSeverity.warning:
      case CompanionToastSeverity.error:
        return const Duration(seconds: 4);
    }
  }

  String show({
    required CompanionToastSeverity severity,
    required String title,
    required String message,
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
    VoidCallback? onDismissed,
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
      _notifyDismissedOnce(oldest);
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
      onDismissed: onDismissed,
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

  void _notifyDismissedOnce(_ToastTimerState state) {
    if (state.notifiedDismissed) return;
    state.notifiedDismissed = true;
    state.entry.onDismissed?.call();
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
      state.remainingMs = (state.remainingMs - elapsed).clamp(300, 60000);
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
    _notifyDismissedOnce(removed);
    if (!_disposed) {
      notifyListeners();
    }
  }

  /// Dismisses the most recently shown floating toast if one is visible.
  bool dismissLatest() {
    if (_items.isEmpty) return false;
    dismiss(_items.last.entry.id);
    return true;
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

/// Floating top-center glass stack rendering [CompanionToastController] items.
class CompanionToastOverlay extends StatelessWidget {
  const CompanionToastOverlay({
    super.key,
    required this.controller,
    this.topOffset = 16.0,
  });

  final CompanionToastController controller;
  final double topOffset;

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
          top: topOffset,
          left: 16.0,
          right: 16.0,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(height: CompanionSpacing.sm),
                    _ToastCard(
                      key: ValueKey<String>(items[i].id),
                      entry: items[i],
                      ext: ext,
                      controller: controller,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({
    super.key,
    required this.entry,
    required this.ext,
    required this.controller,
  });

  final CompanionToastEntry entry;
  final CompanionThemeExtension? ext;
  final CompanionToastController controller;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progressController;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: widget.entry.duration,
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (!MediaQuery.disableAnimationsOf(context) &&
          widget.entry.duration.inMilliseconds > 0) {
        _progressController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final ext = widget.ext;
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
      onEnter: (_) {
        widget.controller.pause(entry.id);
        _progressController.stop();
      },
      onExit: (_) {
        widget.controller.resume(entry.id);
        if (!MediaQuery.disableAnimationsOf(context) &&
            _progressController.value > 0) {
          _progressController.reverse();
        }
      },
      child: ClipRRect(
        borderRadius: CompanionRadius.borderLg,
        child: SoftGlassPanel(
          key: Key('companion_toast_${entry.id}'),
          elevated: true,
          borderColor: tint.withValues(alpha: 0.42),
          borderRadius: CompanionRadius.borderLg,
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: CompanionSpacing.md,
                  vertical: CompanionSpacing.sm,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.max,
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
                          if (entry.actionLabel != null &&
                              entry.onAction != null) ...[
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
                                widget.controller.dismiss(entry.id);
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
                      onPressed: () => widget.controller.dismiss(entry.id),
                      icon: Icon(LucideIcons.x, size: 14, color: ext?.textMuted),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 24, minHeight: 24),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 2.5,
                child: ColoredBox(
                  color: tint.withValues(alpha: 0.14),
                  child: AnimatedBuilder(
                    animation: _progressController,
                    builder: (context, _) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          key: Key('companion_toast_progress_${entry.id}'),
                          widthFactor: _progressController.value.clamp(0.0, 1.0),
                          heightFactor: 1.0,
                          child: ColoredBox(color: tint.withValues(alpha: 0.85)),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
