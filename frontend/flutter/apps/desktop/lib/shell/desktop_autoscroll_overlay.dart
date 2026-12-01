import 'package:companion_design/companion_design.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// Marker widget indicating pointer middle-clicks inside this subtree must NOT
/// engage [DesktopAutoScrollOverlay] (for example an interactive canvas/stage).
class DesktopAutoScrollIgnoreScope extends StatelessWidget {
  const DesktopAutoScrollIgnoreScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// App-wide pointer & wheel ergonomics overlay:
/// - Browser-style click-once middle-mouse autoscroll (plus hold-and-drag fallback)
///   across vertical and horizontal [ScrollableState]s with zero idle Ticker cost.
/// - `Shift + Mouse Wheel` horizontal scroll translation.
/// - Optional `Ctrl + Mouse Wheel` zoom callback when configured.
class DesktopAutoScrollOverlay extends StatefulWidget {
  const DesktopAutoScrollOverlay({
    super.key,
    required this.child,
    this.onStepTextSize,
    this.onCtrlWheelZoom,
  });

  final Widget child;
  final void Function(int delta)? onStepTextSize;
  final void Function(int delta)? onCtrlWheelZoom;

  @override
  State<DesktopAutoScrollOverlay> createState() =>
      _DesktopAutoScrollOverlayState();
}

class _DesktopAutoScrollOverlayState extends State<DesktopAutoScrollOverlay>
    with SingleTickerProviderStateMixin {
  static const double _deadzoneRadius = 12.0;
  static const double _maxScrollSpeedPxPerSec = 1600.0;
  static const double _velocityGain = 9.0;

  late final Ticker _ticker;
  Duration? _lastTickElapsed;

  bool _active = false;
  bool _latchedClickOnce = false;
  Offset _originGlobal = Offset.zero;
  Offset _pointerGlobal = Offset.zero;
  ScrollableState? _verticalTarget;
  ScrollableState? _horizontalTarget;
  int _lastCtrlWheelMs = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _ticker.dispose();
    super.dispose();
  }

  @override
  void deactivate() {
    _stopAutoscroll();
    super.deactivate();
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!_active) return false;
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      _stopAutoscroll();
      return true;
    }
    return false;
  }

  void _stopAutoscroll() {
    if (!_active && !_ticker.isActive) return;
    _ticker.stop();
    _lastTickElapsed = null;
    _verticalTarget = null;
    _horizontalTarget = null;
    _latchedClickOnce = false;
    if (mounted) {
      setState(() => _active = false);
    } else {
      _active = false;
    }
  }

  ({ScrollableState? vertical, ScrollableState? horizontal}) _findScrollTargets(
    Offset globalPosition,
  ) {
    ScrollableState? vertical;
    ScrollableState? horizontal;

    void visit(Element element) {
      final widget = element.widget;
      if (widget is Offstage && widget.offstage) return;
      if (widget is IgnorePointer && widget.ignoring) return;
      if (widget is AbsorbPointer && widget.absorbing) return;
      if (widget is DesktopAutoScrollIgnoreScope) return;

      element.visitChildren(visit);

      if (vertical != null && horizontal != null) return;
      if (element is StatefulElement && element.state is ScrollableState) {
        final scrollable = element.state as ScrollableState;
        if (!scrollable.mounted) return;
        final pos = scrollable.position;
        if (!pos.hasPixels || pos.maxScrollExtent <= pos.minScrollExtent) {
          return;
        }
        final ro = element.findRenderObject();
        if (ro is! RenderBox || !ro.attached || !ro.hasSize) return;
        final local = ro.globalToLocal(globalPosition);
        if (!(Offset.zero & ro.size).contains(local)) return;
        final scrollableAxis = axisDirectionToAxis(scrollable.axisDirection);
        if (scrollableAxis == Axis.vertical && vertical == null) {
          vertical = scrollable;
        } else if (scrollableAxis == Axis.horizontal && horizontal == null) {
          horizontal = scrollable;
        }
      }
    }

    (context as Element).visitChildren(visit);
    return (vertical: vertical, horizontal: horizontal);
  }

  bool _isInsideIgnoreScope(Offset globalPosition) {
    bool ignored = false;

    void visit(Element element) {
      if (ignored) return;
      final w = element.widget;
      if (w is Offstage && w.offstage) return;
      if (w is IgnorePointer && w.ignoring) return;
      if (w is AbsorbPointer && w.absorbing) return;
      if (w is DesktopAutoScrollIgnoreScope) {
        final ro = element.findRenderObject();
        if (ro is RenderBox && ro.attached && ro.hasSize) {
          final local = ro.globalToLocal(globalPosition);
          if ((Offset.zero & ro.size).contains(local)) {
            ignored = true;
            return;
          }
        }
        return;
      }
      element.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
    return ignored;
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_active) {
      _stopAutoscroll();
      return;
    }
    if (event.buttons != kMiddleMouseButton) return;
    if (_isInsideIgnoreScope(event.position)) return;

    final targets = _findScrollTargets(event.position);
    if (targets.vertical == null && targets.horizontal == null) {
      return;
    }

    _verticalTarget = targets.vertical;
    _horizontalTarget = targets.horizontal;
    _originGlobal = event.position;
    _pointerGlobal = event.position;
    _latchedClickOnce = false;
    _lastTickElapsed = null;
    setState(() => _active = true);
    if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (!_active) return;
    _pointerGlobal = event.position;
  }

  void _handlePointerHover(PointerHoverEvent event) {
    if (!_active) return;
    _pointerGlobal = event.position;
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (!_active) return;
    final distance = (event.position - _originGlobal).distance;
    if (!_latchedClickOnce && distance <= _deadzoneRadius) {
      // Released inside deadzone -> Chrome-style click-once latched autoscroll.
      _latchedClickOnce = true;
      return;
    }
    // Hold-and-drag released outside deadzone -> stop immediately.
    _stopAutoscroll();
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (_active) {
      _stopAutoscroll();
    }
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final hw = HardwareKeyboard.instance;

    if (hw.isControlPressed && !hw.isAltPressed && !hw.isMetaPressed) {
      final handler = widget.onCtrlWheelZoom ?? widget.onStepTextSize;
      if (handler == null) return;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - _lastCtrlWheelMs < 80) return;
      _lastCtrlWheelMs = nowMs;
      if (event.scrollDelta.dy < 0) {
        handler(1);
      } else if (event.scrollDelta.dy > 0) {
        handler(-1);
      }
      return;
    }

    if (hw.isShiftPressed && !hw.isControlPressed) {
      final targets = _findScrollTargets(event.position);
      final horiz = targets.horizontal;
      if (horiz != null && horiz.mounted) {
        final pos = horiz.position;
        final delta = event.scrollDelta.dy != 0
            ? event.scrollDelta.dy
            : event.scrollDelta.dx;
        final next = (pos.pixels + delta).clamp(
          pos.minScrollExtent,
          pos.maxScrollExtent,
        );
        pos.jumpTo(next);
      }
    }
  }

  void _onTick(Duration elapsed) {
    if (!_active || !mounted) return;
    final prev = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    if (prev == null) return;
    final dtSec = (elapsed - prev).inMicroseconds / 1000000.0;
    if (dtSec <= 0 || dtSec > 0.1) return;

    final delta = _pointerGlobal - _originGlobal;
    final distance = delta.distance;
    if (distance <= _deadzoneRadius) return;

    final vTarget = _verticalTarget;
    if (vTarget != null && vTarget.mounted) {
      final dy = delta.dy.abs() > _deadzoneRadius
          ? (delta.dy.abs() - _deadzoneRadius) * delta.dy.sign
          : 0.0;
      if (dy != 0.0) {
        final speed = (dy * _velocityGain)
            .clamp(-_maxScrollSpeedPxPerSec, _maxScrollSpeedPxPerSec);
        final pos = vTarget.position;
        final next = (pos.pixels + speed * dtSec).clamp(
          pos.minScrollExtent,
          pos.maxScrollExtent,
        );
        if (next != pos.pixels) {
          pos.jumpTo(next);
        }
      }
    }

    final hTarget = _horizontalTarget;
    if (hTarget != null && hTarget.mounted) {
      final dx = delta.dx.abs() > _deadzoneRadius
          ? (delta.dx.abs() - _deadzoneRadius) * delta.dx.sign
          : 0.0;
      if (dx != 0.0) {
        final speed = (dx * _velocityGain)
            .clamp(-_maxScrollSpeedPxPerSec, _maxScrollSpeedPxPerSec);
        final pos = hTarget.position;
        final next = (pos.pixels + speed * dtSec).clamp(
          pos.minScrollExtent,
          pos.maxScrollExtent,
        );
        if (next != pos.pixels) {
          pos.jumpTo(next);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final renderBox = context.findRenderObject() as RenderBox?;
    final localOrigin =
        renderBox != null ? renderBox.globalToLocal(_originGlobal) : Offset.zero;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _handlePointerDown,
      onPointerMove: _handlePointerMove,
      onPointerHover: _handlePointerHover,
      onPointerUp: _handlePointerUp,
      onPointerCancel: _handlePointerCancel,
      onPointerSignal: _handlePointerSignal,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (_active)
            Positioned(
              left: localOrigin.dx - 13,
              top: localOrigin.dy - 13,
              child: IgnorePointer(
                child: Container(
                  key: const Key('desktop_autoscroll_reticle'),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (ext?.surfaceElevated ?? const Color(0xFF0F172A))
                        .withValues(alpha: 0.90),
                    border: Border.all(
                      color: accent,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Icon(
                    LucideIcons.move,
                    size: 13,
                    color: accent,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
