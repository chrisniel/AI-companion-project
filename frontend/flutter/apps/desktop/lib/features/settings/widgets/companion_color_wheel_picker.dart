import 'dart:math' as math;

import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

/// Pure-Flutter interactive HSV color wheel with a brightness slider.
///
/// Preserves [HSVColor] state locally so dragging brightness or saturation
/// to zero does not collapse the user's selected hue back to `0°`.
class CompanionColorWheelPicker extends StatefulWidget {
  const CompanionColorWheelPicker({
    super.key,
    required this.color,
    required this.onColorChanged,
    this.wheelSize = 152,
    this.showBrightnessSlider = true,
    this.wheelKey,
  });

  final Color color;
  final ValueChanged<Color> onColorChanged;
  final double wheelSize;
  final bool showBrightnessSlider;
  final Key? wheelKey;

  @override
  State<CompanionColorWheelPicker> createState() =>
      _CompanionColorWheelPickerState();
}

class _CompanionColorWheelPickerState extends State<CompanionColorWheelPicker> {
  late HSVColor _hsv;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.color);
  }

  @override
  void didUpdateWidget(covariant CompanionColorWheelPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.color.toARGB32() != _hsv.toColor().toARGB32()) {
      _hsv = HSVColor.fromColor(widget.color);
    }
  }

  void _updateFromWheelPosition(Offset localPosition) {
    final radius = widget.wheelSize / 2;
    if (radius <= 0) return;
    final dx = localPosition.dx - radius;
    final dy = localPosition.dy - radius;
    final distance = math.sqrt(dx * dx + dy * dy);
    final saturation = (distance / radius).clamp(0.0, 1.0);
    final rawAngle = math.atan2(dy, dx) * 180.0 / math.pi;
    final hue = (rawAngle < 0 ? rawAngle + 360.0 : rawAngle) % 360.0;

    final next = _hsv.withHue(hue).withSaturation(saturation);
    setState(() => _hsv = next);
    widget.onColorChanged(next.toColor());
  }

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final brightnessPct = (_hsv.value * 100).round().clamp(0, 100);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          key: widget.wheelKey,
          onTapDown: (details) =>
              _updateFromWheelPosition(details.localPosition),
          onPanDown: (details) =>
              _updateFromWheelPosition(details.localPosition),
          onPanUpdate: (details) =>
              _updateFromWheelPosition(details.localPosition),
          child: SizedBox(
            width: widget.wheelSize,
            height: widget.wheelSize,
            child: CustomPaint(
              painter: _HsvWheelPainter(
                hsv: _hsv,
                borderColor: ext?.borderSubtle ?? Colors.white24,
              ),
            ),
          ),
        ),
        if (widget.showBrightnessSlider) ...[
          const SizedBox(height: CompanionSpacing.sm),
          SizedBox(
            width: math.max(widget.wheelSize + 24, 176),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Brightness',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$brightnessPct%',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                CompanionSlider(
                  value: _hsv.value * 100.0,
                  min: 0,
                  max: 100,
                  onChanged: (val) {
                    final next = _hsv.withValue((val / 100.0).clamp(0.0, 1.0));
                    setState(() => _hsv = next);
                    widget.onColorChanged(next.toColor());
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _HsvWheelPainter extends CustomPainter {
  const _HsvWheelPainter({
    required this.hsv,
    required this.borderColor,
  });

  final HSVColor hsv;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.save();
    canvas.clipPath(Path()..addOval(rect));

    // 1. Hue sweep gradient (0° at +X, clockwise)
    const hueColors = <Color>[
      Color(0xFFFF0000),
      Color(0xFFFFFF00),
      Color(0xFF00FF00),
      Color(0xFF00FFFF),
      Color(0xFF0000FF),
      Color(0xFFFF00FF),
      Color(0xFFFF0000),
    ];
    final huePaint = Paint()
      ..shader = const SweepGradient(colors: hueColors).createShader(rect);
    canvas.drawRect(rect, huePaint);

    // 2. Radial white-to-transparent saturation blend
    final satPaint = Paint()
      ..shader = const RadialGradient(
        colors: [Colors.white, Color(0x00FFFFFF)],
      ).createShader(rect);
    canvas.drawRect(rect, satPaint);

    // 3. Brightness veil
    if (hsv.value < 1.0) {
      final veilPaint = Paint()
        ..color = Colors.black.withValues(alpha: (1.0 - hsv.value).clamp(0.0, 1.0));
      canvas.drawRect(rect, veilPaint);
    }

    canvas.restore();

    // Outer border
    canvas.drawCircle(
      center,
      radius - 0.5,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Active thumb indicator
    final hueRad = hsv.hue * math.pi / 180.0;
    final thumbRadius = (radius - 6).clamp(1.0, radius) * hsv.saturation;
    final thumbCenter = Offset(
      center.dx + math.cos(hueRad) * thumbRadius,
      center.dy + math.sin(hueRad) * thumbRadius,
    );
    final activeColor = hsv.toColor();
    final isLightColor = activeColor.computeLuminance() > 0.55;

    canvas.drawCircle(
      thumbCenter,
      8,
      Paint()..color = activeColor,
    );
    canvas.drawCircle(
      thumbCenter,
      8,
      Paint()
        ..color = isLightColor ? Colors.black87 : Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }

  @override
  bool shouldRepaint(covariant _HsvWheelPainter oldDelegate) {
    return oldDelegate.hsv != hsv || oldDelegate.borderColor != borderColor;
  }
}

/// Opens a modal glass color wheel dialog and returns the chosen [Color], or `null` on cancel.
Future<Color?> showCompanionColorWheelDialog(
  BuildContext context, {
  required Color initialColor,
  String title = 'Pick Color',
}) {
  return showDialog<Color>(
    context: context,
    builder: (_) => _ColorWheelDialog(
      initialColor: initialColor,
      title: title,
    ),
  );
}

class _ColorWheelDialog extends StatefulWidget {
  const _ColorWheelDialog({
    required this.initialColor,
    required this.title,
  });

  final Color initialColor;
  final String title;

  @override
  State<_ColorWheelDialog> createState() => _ColorWheelDialogState();
}

class _ColorWheelDialogState extends State<_ColorWheelDialog> {
  late Color _currentColor;
  late final TextEditingController _hexController;

  @override
  void initState() {
    super.initState();
    _currentColor = widget.initialColor;
    _hexController = TextEditingController(text: _toHex(_currentColor));
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  static String _toHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  static Color? _parseHex(String raw) {
    var cleaned = raw.trim().toUpperCase();
    if (cleaned.startsWith('#')) {
      cleaned = cleaned.substring(1);
    }
    if (!RegExp(r'^[0-9A-F]{6}$').hasMatch(cleaned)) {
      return null;
    }
    return Color(int.parse('FF$cleaned', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    return Dialog(
      key: const Key('color_wheel_dialog'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: SoftGlassPanel(
          elevated: true,
          borderRadius: CompanionRadius.borderXl,
          padding: const EdgeInsets.all(CompanionSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.palette, size: 18, color: accent),
                  const SizedBox(width: CompanionSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: CompanionTypography.titleSmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(LucideIcons.x, size: 16, color: ext?.textMuted),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  ),
                ],
              ),
              const SizedBox(height: CompanionSpacing.md),
              Center(
                child: CompanionColorWheelPicker(
                  wheelKey: const Key('color_wheel_dialog_wheel'),
                  color: _currentColor,
                  wheelSize: 184,
                  onColorChanged: (picked) {
                    setState(() {
                      _currentColor = picked;
                      _hexController.text = _toHex(picked);
                    });
                  },
                ),
              ),
              const SizedBox(height: CompanionSpacing.md),
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _currentColor,
                      borderRadius: CompanionRadius.borderMd,
                      border: Border.all(
                        color: ext?.borderSubtle ?? Colors.white24,
                      ),
                    ),
                  ),
                  const SizedBox(width: CompanionSpacing.sm),
                  Expanded(
                    child: CompanionTextField(
                      key: const Key('color_wheel_dialog_hex'),
                      controller: _hexController,
                      hintText: '#2563EB',
                      onChanged: (raw) {
                        final parsed = _parseHex(raw);
                        if (parsed != null) {
                          setState(() => _currentColor = parsed);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: CompanionSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  CompanionButton(
                    variant: CompanionButtonVariant.ghost,
                    size: CompanionButtonSize.sm,
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: CompanionSpacing.sm),
                  CompanionButton(
                    key: const Key('color_wheel_dialog_apply'),
                    variant: CompanionButtonVariant.primary,
                    size: CompanionButtonSize.sm,
                    onPressed: () => Navigator.of(context).pop(_currentColor),
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
