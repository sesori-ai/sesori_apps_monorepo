/// An [AnimatedSize] that resizes at once under reduced motion.
library;

import "package:material_ui/material_ui.dart";

import "prego_reduced_motion.dart";

/// Eases [child]'s size changes, and under reduced motion resizes at once.
///
/// Reduced motion drops the [AnimatedSize] instead of giving it
/// [Duration.zero]: a zero-length [AnimatedSize] finishes its animation inside
/// its own layout, re-dirties itself there and throws "A RenderAnimatedSize
/// was mutated in its own performLayout implementation".
class const PregoAnimatedSize({
  super.key,
  required final Duration duration,
  final Duration? reverseDuration,
  final Curve curve = Curves.linear,
  final AlignmentGeometry alignment = Alignment.center,
  final Clip clipBehavior = Clip.hardEdge,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (prefersReducedMotion(context)) return child;
    return AnimatedSize(
      duration: duration,
      reverseDuration: reverseDuration,
      curve: curve,
      alignment: alignment,
      clipBehavior: clipBehavior,
      child: child,
    );
  }
}
