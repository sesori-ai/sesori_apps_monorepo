import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";

import "../../interactions/prego_context_menu.dart";

/// The pinned prompt's halo of the page's own background, so the bubble lifts
/// off the content passing under it without the glyphs its edge cuts through
/// crowding it. Judge it with shadows enabled: `flutter_test` disables the blur.
BoxShadow pregoPageHaloShadow({required Color color}) => BoxShadow(color: color, blurRadius: 28, spreadRadius: 14);

/// The same for one floating control. Tight, so the halos of controls 8 px
/// apart stay separate shapes rather than adding up to a band.
BoxShadow pregoControlHaloShadow({required Color color}) => BoxShadow(color: color, blurRadius: 18, spreadRadius: 5);

/// Paints the [PregoPageHalo] of every control below it in one layer beneath all
/// of them, so no halo covers the control beside it.
///
/// A control and its halo claim a tap, a right-click or a long-press, so none
/// reaches the content they hide, while a drag or a wheel there still scrolls
/// it. Between the halos the content shows and takes presses as usual.
class const PregoPageHaloLayer({super.key, required super.child}) extends SingleChildRenderObjectWidget {
  @override
  RenderPregoPageHaloLayer createRenderObject(BuildContext context) =>
      RenderPregoPageHaloLayer(color: Theme.of(context).scaffoldBackgroundColor);

  @override
  void updateRenderObject(BuildContext context, RenderPregoPageHaloLayer renderObject) {
    renderObject.color = Theme.of(context).scaffoldBackgroundColor;
  }
}

/// Gives a floating control a [pregoControlHaloShadow] in its own shape, painted by the nearest
/// [PregoPageHaloLayer] above it. Without a layer the control has no halo.
class const PregoPageHalo({
  super.key,

  /// The control's corner radius, which the halo follows.
  required final double radius,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderPregoPageHalo createRenderObject(BuildContext context) => RenderPregoPageHalo(radius: radius);

  @override
  void updateRenderObject(BuildContext context, RenderPregoPageHalo renderObject) {
    renderObject.radius = radius;
  }
}

class RenderPregoPageHaloLayer({required Color color}) extends RenderProxyBox {
  Color _color = color;
  Color get color => _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  final Set<RenderPregoPageHalo> _halos = {};
  bool _repaintScheduled = false;

  void _add(RenderPregoPageHalo halo) {
    _halos.add(halo);
    markNeedsPaint();
  }

  void _remove(RenderPregoPageHalo halo) {
    _halos.remove(halo);
    if (attached) markNeedsPaint();
  }

  /// Repaints once the frame being painted ends, for a halo that moved or
  /// faded without this layer painting.
  void _scheduleRepaint() {
    if (_repaintScheduled) return;
    _repaintScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _repaintScheduled = false;
      if (attached) markNeedsPaint();
    }, debugLabel: "PregoPageHaloLayer.repaint");
  }

  /// Join the arena before the content's own recognizers, and the long-press
  /// runs out no later than a message menu's, so they win a press, while the
  /// content's drag beats them all.
  late final TapGestureRecognizer _tap = TapGestureRecognizer(debugOwner: this)..onTap = _ignore;
  late final LongPressGestureRecognizer _longPress = LongPressGestureRecognizer(
    debugOwner: this,
    duration: PregoContextMenu.longPressDuration,
  )..onLongPress = _ignore;
  late final PregoSecondaryClickGestureRecognizer _secondaryClick = PregoSecondaryClickGestureRecognizer(
    debugOwner: this,
  );
  static void _ignore() {}

  bool _haloHolds({required Offset position}) {
    final spread = pregoControlHaloShadow(color: _color).spreadRadius;
    return _halos.any(
      (halo) =>
          halo.hasSize &&
          halo._opacityIn(layer: this).opacity > 0 &&
          RRect.fromRectAndRadius(
            halo._rectIn(layer: this),
            Radius.circular(halo._radius),
          ).inflate(spread).contains(position),
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    // A control's own press never reaches this layer, whose recognizers would
    // win its long-press, right-click or slow click.
    if (hitTestChildren(result, position: position)) return true;
    // Still false, so the content beneath scrolls as the halo is dragged.
    if (_haloHolds(position: position)) result.add(BoxHitTestEntry(this, position));
    return false;
  }

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    if (event is! PointerDownEvent || !_haloHolds(position: entry.localPosition)) return;
    _tap.addPointer(event);
    _longPress.addPointer(event);
    _secondaryClick.addPointer(event);
  }

  @override
  void dispose() {
    _tap.dispose();
    _longPress.dispose();
    _secondaryClick.dispose();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    var fading = false;
    for (final halo in _halos) {
      if (!halo.hasSize) continue;
      final rect = halo._rectIn(layer: this);
      halo._paintedRect = rect;
      final (:opacity, :animating) = halo._opacityIn(layer: this);
      fading |= animating;
      if (opacity == 0) continue;
      final color = _color.withValues(alpha: _color.a * opacity);
      final shape = RRect.fromRectAndRadius(rect, Radius.circular(halo._radius));
      final shadow = pregoControlHaloShadow(color: color);
      // The solid core keeps a translucent control as opaque as the page.
      context.canvas
        ..drawRRect(shape.shift(offset).inflate(shadow.spreadRadius), shadow.toPaint())
        ..drawRRect(shape.shift(offset), Paint()..color = color);
    }
    // A fading control takes its halo with it, frame by frame.
    if (fading) _scheduleRepaint();
    super.paint(context, offset);
  }
}

class RenderPregoPageHalo({required double radius}) extends RenderProxyBox {
  double _radius = radius;
  double get radius => _radius;
  set radius(double value) {
    if (value == _radius) return;
    _radius = value;
    _layer?.markNeedsPaint();
  }

  RenderPregoPageHaloLayer? _layer;

  /// Where [_layer] last painted this halo, in the layer's coordinates.
  Rect? _paintedRect;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    for (var node = parent; node != null; node = node.parent) {
      if (node is RenderPregoPageHaloLayer) {
        _layer = node.._add(this);
        return;
      }
    }
  }

  @override
  void detach() {
    _layer?._remove(this);
    _layer = null;
    super.detach();
  }

  Rect _rectIn({required RenderPregoPageHaloLayer layer}) =>
      MatrixUtils.transformRect(getTransformTo(layer), Offset.zero & size);

  /// This control's opacity within [layer], and whether a fade is changing it.
  ({double opacity, bool animating}) _opacityIn({required RenderPregoPageHaloLayer layer}) {
    var opacity = 1.0;
    var animating = false;
    for (var node = parent; node != null && node != layer; node = node.parent) {
      switch (node) {
        case RenderOpacity():
          opacity *= node.opacity;
        case RenderAnimatedOpacity():
          opacity *= node.opacity.value;
          animating |= node.opacity.isAnimating;
      }
    }
    return (opacity: opacity, animating: animating);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // Moved or resized behind a repaint boundary, such as a sibling pill
    // growing, without the layer repainting: catch the halo up.
    final layer = _layer;
    if (layer != null && _rectIn(layer: layer) != _paintedRect) layer._scheduleRepaint();
    super.paint(context, offset);
  }
}
