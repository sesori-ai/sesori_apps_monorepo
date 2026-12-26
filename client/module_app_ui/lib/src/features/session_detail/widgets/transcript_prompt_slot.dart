import "package:flutter/rendering.dart";
import "package:material_ui/material_ui.dart";

import "transcript_sticky_layout.dart";
import "user_message_card.dart";

/// The attached [TranscriptPromptSlot]s by opener id. Each slot keeps itself
/// in here; the owner only says what the pins show of them.
class TranscriptPromptSlots() {
  final Map<String, RenderTranscriptPromptSlot> _slots = {};

  /// Hides the bubbles [layout]'s pins stand in for and shows every other, a
  /// tall one without the end its pin shows.
  void follow({required TranscriptStickyLayout layout}) {
    final ends = {
      for (final pin in layout.pinned)
        if (pin.view case TranscriptPinEnd(:final cutOpacity) when cutOpacity > 0)
          pin.openerId: (height: pin.height, cutOpacity: cutOpacity),
    };
    for (final MapEntry(key: openerId, value: slot) in _slots.entries) {
      slot
        .._hide(value: layout.hiddenOpenerIds.contains(openerId))
        .._leaveOut(value: ends[openerId]);
    }
  }
}

/// Wraps a prompt turn's opener bubble in the transcript, so the pinned
/// prompts can stop it painting while a pin stands in for it, or for its end.
class const TranscriptPromptSlot({
  super.key,
  required final String openerId,
  required final TranscriptPromptSlots registry,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderTranscriptPromptSlot createRenderObject(BuildContext context) =>
      RenderTranscriptPromptSlot(openerId: openerId, registry: registry);

  @override
  void updateRenderObject(BuildContext context, RenderTranscriptPromptSlot renderObject) {
    renderObject.openerId = openerId;
  }
}

class RenderTranscriptPromptSlot({
  required String openerId,
  required final TranscriptPromptSlots registry,
}) extends RenderProxyBox {
  String _openerId = openerId;
  String get openerId => _openerId;
  set openerId(String value) {
    if (value == _openerId) return;
    _unregister();
    _openerId = value;
    if (attached) registry._slots[value] = this;
  }

  bool _hidden = false;
  bool get hidden => _hidden;
  void _hide({required bool value}) {
    if (value == _hidden) return;
    _hidden = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  /// The end a pin shows instead, and how far it has faded out here.
  ({double height, double cutOpacity})? _pinnedEnd;
  void _leaveOut({required ({double height, double cutOpacity})? value}) {
    if (value == _pinnedEnd) return;
    if ((value == null) != (_pinnedEnd == null)) markNeedsCompositingBitsUpdate();
    _pinnedEnd = value;
    markNeedsPaint();
  }

  final _mask = LayerHandle<ShaderMaskLayer>();

  @override
  void dispose() {
    _mask.layer = null;
    super.dispose();
  }

  @override
  bool get alwaysNeedsCompositing => _pinnedEnd != null;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    registry._slots[_openerId] = this;
  }

  @override
  void detach() {
    _unregister();
    super.detach();
  }

  void _unregister() {
    if (identical(registry._slots[_openerId], this)) registry._slots.remove(_openerId);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final end = _pinnedEnd;
    if (_hidden || end == null) {
      _mask.layer = null;
      if (!_hidden) super.paint(context, offset);
      return;
    }
    // Clear a little before the cut, so no line shows sliced through.
    final clearFrom = size.height - UserMessageBubble.margin.bottom - end.height - UserMessageBubble.padding;
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.white,
        Colors.white.withValues(alpha: 1 - end.cutOpacity),
      ],
    ).createShader(Rect.fromLTRB(0, clearFrom - transcriptPinCutFade, size.width, clearFrom));
    final mask = _mask.layer ??= ShaderMaskLayer();
    mask
      ..shader = shader
      ..maskRect = offset & size
      ..blendMode = BlendMode.dstIn;
    context.pushLayer(mask, super.paint, offset);
  }

  /// The pin stands in for a hidden bubble with the reader too.
  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (!_hidden) super.visitChildrenForSemantics(visitor);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      !_hidden && super.hitTest(result, position: position);
}
