import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

/// Builds with [select] applied to [expansion], rebuilding only when that
/// result changes.
class const DesktopExpansionSelector<T>({
  super.key,
  required final Animation<double> expansion,
  required final T Function(double expansion) select,
  required final Widget Function(BuildContext context, T value) builder,
}) extends StatefulWidget {
  @override
  State<DesktopExpansionSelector<T>> createState() => _DesktopExpansionSelectorState<T>();
}

class _DesktopExpansionSelectorState<T>() extends State<DesktopExpansionSelector<T>> {
  late T _value = widget.select(widget.expansion.value);

  @override
  void initState() {
    super.initState();
    widget.expansion.addListener(_update);
  }

  @override
  void didUpdateWidget(DesktopExpansionSelector<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expansion != widget.expansion) {
      oldWidget.expansion.removeListener(_update);
      widget.expansion.addListener(_update);
    }
    _value = widget.select(widget.expansion.value);
  }

  @override
  void dispose() {
    widget.expansion.removeListener(_update);
    super.dispose();
  }

  void _update() {
    final value = widget.select(widget.expansion.value);
    if (value != _value) setState(() => _value = value);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value);
}

/// Rebuilds [builder] with the current expansion every frame, around a [child]
/// that is built once.
class const DesktopExpansionBuilder({
  super.key,
  required final Animation<double> expansion,
  required final Widget Function(double expansion, Widget child) builder,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: expansion,
    builder: (_, child) => builder(expansion.value, child ?? const SizedBox.shrink()),
    child: child,
  );
}

/// Animates a panel's expansion like a [TweenAnimationBuilder], but hands
/// [builder] the animation instead of rebuilding with every value: only the
/// parts that read the animation update during a frame.
class const DesktopExpansionAnimator({
  super.key,
  required final double target,
  required super.duration,
  required super.curve,
  required final Widget Function(Animation<double> expansion) builder,
}) extends ImplicitlyAnimatedWidget {
  /// Softer than a popover's curve: the whole page moves with a panel.
  static const Curve slideCurve = Cubic(0.25, 0.55, 0.2, 1);

  /// How long a panel takes to slide [toShown] or away. A shortcut is answered
  /// at once; only a click gets the motion.
  static Duration slideDuration({required BuildContext context, required bool toShown}) =>
      switch ((prefersReducedMotion(context) || pregoActivatedByKeyboard, toShown)) {
        (true, _) => Duration.zero,
        (false, false) => const Duration(milliseconds: 180),
        (false, true) => const Duration(milliseconds: 200),
      };

  @override
  ImplicitlyAnimatedWidgetState<DesktopExpansionAnimator> createState() => _DesktopExpansionAnimatorState();
}

class _DesktopExpansionAnimatorState() extends ImplicitlyAnimatedWidgetState<DesktopExpansionAnimator> {
  // One tween, retargeted in place by every change of [target].
  Tween<double>? _tween;
  Animation<double>? _expansion;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    // The visitor only constructs a tween for the target it was handed.
    _tween = switch (visitor(_tween, widget.target, (_) => Tween<double>(begin: widget.target))) {
      final Tween<double> tween => tween,
      _ => null,
    };
  }

  @override
  void didUpdateTweens() {
    if (_tween case final tween? when _expansion == null) _expansion = animation.drive(tween);
  }

  @override
  Widget build(BuildContext context) => widget.builder(_expansion ?? kAlwaysCompleteAnimation);
}
