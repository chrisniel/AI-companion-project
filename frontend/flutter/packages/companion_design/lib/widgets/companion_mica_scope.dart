import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/companion_theme_extension.dart';
import '../tokens/appearance_tokens.dart';
import '../tokens/color_tokens.dart';
import 'companion_background_layer.dart';

/// Immutable snapshot of the pre-baked Mica wallpaper glass cache exposed to descendants.
class CompanionMicaData {
  const CompanionMicaData({
    required this.blurredImage,
    required this.logicalSize,
    required this.backdropKey,
    required this.lowImpactYield,
    required this.blur,
    required this.saturation,
  });

  final ui.Image? blurredImage;
  final Size logicalSize;
  final GlobalKey backdropKey;
  final bool lowImpactYield;
  final double blur;
  final double saturation;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CompanionMicaData &&
        identical(other.blurredImage, blurredImage) &&
        other.logicalSize == logicalSize &&
        identical(other.backdropKey, backdropKey) &&
        other.lowImpactYield == lowImpactYield &&
        other.blur == blur &&
        other.saturation == saturation;
  }

  @override
  int get hashCode => Object.hash(
        blurredImage,
        logicalSize,
        backdropKey,
        lowImpactYield,
        blur,
        saturation,
      );
}

class _CompanionMicaInherited extends InheritedWidget {
  const _CompanionMicaInherited({
    required this.data,
    required super.child,
  });

  final CompanionMicaData data;

  @override
  bool updateShouldNotify(_CompanionMicaInherited oldWidget) =>
      oldWidget.data != data;
}

typedef _MicaBakeSignature = ({
  bool isDark,
  CompanionBackgroundSettings settings,
  ui.Image? customImage,
  double blur,
  double saturation,
  bool lowImpactYield,
  Size bucketSize,
});

/// Bakes one downsampled, pre-blurred & pre-saturated wallpaper [ui.Image] for a
/// glass workspace region so descendant [SoftGlassPanel] and [NeumorphicSurface]
/// widgets composite cached Mica slices with zero live `BackdropFilter` passes.
///
/// Strictly free of `dart:io`.
class CompanionMicaScope extends StatefulWidget {
  const CompanionMicaScope({
    super.key,
    required this.settings,
    this.customImageProvider,
    this.lowImpactYield = false,
    this.enabled = true,
    this.blur,
    this.saturation,
    required this.child,
  });

  final CompanionBackgroundSettings settings;
  final ImageProvider<Object>? customImageProvider;
  final bool lowImpactYield;
  final bool enabled;
  final double? blur;
  final double? saturation;
  final Widget child;

  static CompanionMicaData? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_CompanionMicaInherited>()
        ?.data;
  }

  @override
  State<CompanionMicaScope> createState() => _CompanionMicaScopeState();
}

class _CompanionMicaScopeState extends State<CompanionMicaScope> {
  static const double _maxCacheLongestSide = 420.0;
  static const double _quantizeStep = 8.0;

  final GlobalKey _backdropKey = GlobalKey(debugLabel: 'CompanionMicaBackdrop');

  ImageProvider<Object>? _trackedProvider;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  ImageInfo? _resolvedImageInfo;

  ui.Image? _cachedImage;
  _MicaBakeSignature? _lastSignature;
  Size? _measuredFallbackSize;
  bool _postFrameMeasureScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncCustomImageProvider();
  }

  @override
  void didUpdateWidget(CompanionMicaScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncCustomImageProvider();
  }

  @override
  void dispose() {
    _detachImageStream();
    _cachedImage?.dispose();
    _cachedImage = null;
    _lastSignature = null;
    super.dispose();
  }

  void _syncCustomImageProvider() {
    if (!widget.enabled) {
      _detachImageStream();
      _trackedProvider = null;
      return;
    }
    final nextProvider = widget.customImageProvider;
    if (nextProvider == _trackedProvider) return;
    _detachImageStream();
    _trackedProvider = nextProvider;
    if (nextProvider == null) return;

    final stream = nextProvider.resolve(createLocalImageConfiguration(context));
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo info, bool synchronousCall) {
        final previous = _resolvedImageInfo;
        _resolvedImageInfo = info;
        if (previous != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            previous.dispose();
          });
        }
        if (!synchronousCall && mounted) {
          setState(() {});
        }
      },
      onError: (Object error, StackTrace? stackTrace) {
        final previous = _resolvedImageInfo;
        _resolvedImageInfo = null;
        if (previous != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            previous.dispose();
          });
        }
        if (mounted) {
          setState(() {});
        }
      },
    );
    _imageStream = stream;
    _imageListener = listener;
    stream.addListener(listener);
  }

  void _detachImageStream() {
    if (_imageStream != null && _imageListener != null) {
      _imageStream!.removeListener(_imageListener!);
    }
    _imageStream = null;
    _imageListener = null;
    final oldInfo = _resolvedImageInfo;
    _resolvedImageInfo = null;
    oldInfo?.dispose();
  }

  static Size _quantize(Size size) {
    final w = ((size.width / _quantizeStep).ceil() * _quantizeStep)
        .clamp(_quantizeStep, 8192.0);
    final h = ((size.height / _quantizeStep).ceil() * _quantizeStep)
        .clamp(_quantizeStep, 8192.0);
    return Size(w, h);
  }

  void _retireCachedImage() {
    final old = _cachedImage;
    _cachedImage = null;
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        old.dispose();
      });
    }
  }

  void _ensureBaked({
    required bool isDark,
    required double blur,
    required double saturation,
    required Size logicalSize,
  }) {
    if (widget.lowImpactYield || blur <= 0 || logicalSize.isEmpty) {
      _retireCachedImage();
      _lastSignature = null;
      return;
    }

    final bucketSize = _quantize(logicalSize);
    final customImg = _resolvedImageInfo?.image;
    final signature = (
      isDark: isDark,
      settings: widget.settings,
      customImage: customImg,
      blur: blur,
      saturation: saturation,
      lowImpactYield: widget.lowImpactYield,
      bucketSize: bucketSize,
    );

    if (signature == _lastSignature && _cachedImage != null) {
      return;
    }

    final longest = bucketSize.longestSide;
    final scale = (_maxCacheLongestSide / longest).clamp(0.15, 0.35);
    final targetW = (bucketSize.width * scale).round().clamp(1, 512);
    final targetH = (bucketSize.height * scale).round().clamp(1, 512);
    final scaledSize = Size(targetW.toDouble(), targetH.toDouble());

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    paintCompanionWallpaperCanvas(
      canvas,
      scaledSize,
      settings: widget.settings,
      isDark: isDark,
      resolvedCustomImage: customImg,
      lowImpactYield: widget.lowImpactYield,
      extraGlassBlur: blur,
      extraGlassSaturation: saturation,
      blurScale: scale,
    );
    final picture = recorder.endRecording();
    final nextImage = picture.toImageSync(targetW, targetH);
    picture.dispose();

    _retireCachedImage();
    _cachedImage = nextImage;
    _lastSignature = signature;
  }

  void _scheduleUnboundedMeasurement() {
    if (_postFrameMeasureScheduled) return;
    _postFrameMeasureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _postFrameMeasureScheduled = false;
      if (!mounted) return;
      final ro = _backdropKey.currentContext?.findRenderObject();
      if (ro is RenderBox && ro.hasSize && !ro.size.isEmpty) {
        final nextBucket = _quantize(ro.size);
        final prevBucket = _measuredFallbackSize == null
            ? null
            : _quantize(_measuredFallbackSize!);
        if (nextBucket != prevBucket) {
          setState(() {
            _measuredFallbackSize = ro.size;
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      _retireCachedImage();
      _lastSignature = null;
      final ancestor = CompanionMicaScope.maybeOf(context);
      return LayoutBuilder(
        builder: (context, _) {
          return KeyedSubtree(
            key: _backdropKey,
            child: _CompanionMicaInherited(
              data: ancestor ??
                  CompanionMicaData(
                    blurredImage: null,
                    logicalSize: Size.zero,
                    backdropKey: _backdropKey,
                    lowImpactYield: true,
                    blur: 0.0,
                    saturation: 100.0,
                  ),
              child: widget.child,
            ),
          );
        },
      );
    }

    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveBlur = widget.lowImpactYield
        ? 0.0
        : (widget.blur ?? ext?.glassBlur ?? CompanionColors.glassBlur);
    final effectiveSaturation =
        widget.saturation ?? ext?.glassSaturation ?? 110.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final hasFiniteBounds =
            constraints.hasBoundedWidth && constraints.hasBoundedHeight;
        final Size logicalSize;
        if (hasFiniteBounds) {
          logicalSize = constraints.biggest;
        } else {
          final fallbackWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 540.0;
          final fallbackHeight = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 280.0;
          logicalSize = _measuredFallbackSize ?? Size(fallbackWidth, fallbackHeight);
          _scheduleUnboundedMeasurement();
        }

        _ensureBaked(
          isDark: isDark,
          blur: effectiveBlur,
          saturation: effectiveSaturation,
          logicalSize: logicalSize,
        );

        final data = CompanionMicaData(
          blurredImage: _cachedImage,
          logicalSize: logicalSize,
          backdropKey: _backdropKey,
          lowImpactYield: widget.lowImpactYield,
          blur: effectiveBlur,
          saturation: effectiveSaturation,
        );

        return KeyedSubtree(
          key: _backdropKey,
          child: _CompanionMicaInherited(
            data: data,
            child: widget.child,
          ),
        );
      },
    );
  }
}

/// Paints the aligned slice of the cached Mica texture behind [child] before
/// translucent glass tints and borders composite on top.
class CompanionMicaBackdrop extends SingleChildRenderObjectWidget {
  const CompanionMicaBackdrop({
    super.key,
    required this.data,
    required super.child,
  });

  final CompanionMicaData data;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCompanionMicaBackdrop(data);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderCompanionMicaBackdrop renderObject,
  ) {
    renderObject.data = data;
  }
}

class _RenderCompanionMicaBackdrop extends RenderProxyBox {
  _RenderCompanionMicaBackdrop(this._data);

  CompanionMicaData _data;

  set data(CompanionMicaData value) {
    if (_data == value) return;
    _data = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final img = _data.blurredImage;
    final ancestor = _data.backdropKey.currentContext?.findRenderObject();
    if (img != null &&
        ancestor is RenderBox &&
        ancestor.attached &&
        ancestor.hasSize &&
        !ancestor.size.isEmpty &&
        attached &&
        !size.isEmpty) {
      final transform = getTransformTo(ancestor);
      final rectInBackdrop = MatrixUtils.transformRect(
        transform,
        Offset.zero & size,
      );
      final scaleX = img.width / ancestor.size.width;
      final scaleY = img.height / ancestor.size.height;
      final srcRect = Rect.fromLTRB(
        (rectInBackdrop.left * scaleX).clamp(0.0, img.width.toDouble()),
        (rectInBackdrop.top * scaleY).clamp(0.0, img.height.toDouble()),
        (rectInBackdrop.right * scaleX).clamp(0.0, img.width.toDouble()),
        (rectInBackdrop.bottom * scaleY).clamp(0.0, img.height.toDouble()),
      );
      if (srcRect.width > 0 && srcRect.height > 0) {
        context.canvas.drawImageRect(
          img,
          srcRect,
          offset & size,
          Paint()..filterQuality = FilterQuality.low,
        );
      }
    }
    super.paint(context, offset);
  }
}
