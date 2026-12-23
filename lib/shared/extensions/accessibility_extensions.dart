import 'package:flutter/widgets.dart';

extension AccessibilityContextX on BuildContext {
  /// Returns `true` when the OS or user accessibility preferences request
  /// reduced motion / disabled animations (Section 13).
  bool get prefersReducedMotion =>
      MediaQuery.maybeDisableAnimationsOf(this) ?? false;

  /// Scales an animation [Duration] to [Duration.zero] when reduced motion is active.
  Duration motionDuration(Duration normal) =>
      prefersReducedMotion ? Duration.zero : normal;
}
