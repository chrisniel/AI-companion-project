import 'package:flutter/material.dart';

/// Platform-neutral motion durations and curves aligned with `frontend/web/src/index.css`.
abstract final class CompanionMotion {
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration normal = Duration(milliseconds: 180);
  static const Duration slow = Duration(milliseconds: 300);
  static const Duration themeFade = Duration(milliseconds: 250);

  static const Curve easeOut = Curves.easeOut;
  static const Curve standard = Curves.easeInOutCubic;

  /// Resolves an effective transition duration given [base] and [preference].
  static Duration resolve(
    Duration base, {
    required AnimationPreference preference,
    bool disableAnimations = false,
  }) {
    if (disableAnimations || preference == AnimationPreference.none) {
      return Duration.zero;
    }
    if (preference == AnimationPreference.reduced) {
      return const Duration(milliseconds: 100);
    }
    return base;
  }
}

/// User-configurable UI motion level matching Web `AnimationPreference`.
enum AnimationPreference {
  fluid('Fluid', 'Full smooth transitions and physical depth motion'),
  reduced('Reduced', 'Snappy 100ms transitions with restrained motion'),
  none('Instant', 'Zero animation delay for maximum responsiveness');

  final String label;
  final String description;

  const AnimationPreference(this.label, this.description);

  static AnimationPreference fromString(String? value) {
    return AnimationPreference.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AnimationPreference.fluid,
    );
  }
}
