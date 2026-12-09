import "package:flutter/rendering.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../widgets/markdown_styles.dart";
import "sesori_agent_parts.dart";

/// Markdown that shows its first [collapsedLines] lines, with the top of the
/// next one faded into [fadeColor], over "Show all", which expands it in place
/// and then offers "Show less". Text that fits shows whole, without a button.
class const SesoriCollapsibleMarkdown({
  super.key,
  required final String data,

  /// The surface under the text, which the cut-off text fades into.
  required final Color fadeColor,
}) extends StatefulWidget {
  /// How many body lines show while collapsed.
  static const int collapsedLines = 3;

  @override
  State<SesoriCollapsibleMarkdown> createState() => _SesoriCollapsibleMarkdownState();
}

class _SesoriCollapsibleMarkdownState() extends State<SesoriCollapsibleMarkdown> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return _Collapsible(
      lineHeight: _bodyLineHeight(context: context, prego: prego),
      expanded: _expanded,
      fadeColor: widget.fadeColor,
      body: SesoriAgentMarkdown(data: widget.data),
      toggle: TextButton(
        key: const ValueKey("sesori-collapsible.toggle"),
        onPressed: () => setState(() => _expanded = !_expanded),
        style: TextButton.styleFrom(
          foregroundColor: prego.colors.textBrandPrimary,
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 32),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          alignment: AlignmentDirectional.centerStart,
        ),
        child: Text(
          _expanded ? loc.sesoriShowLess : loc.sesoriShowAll,
          style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textBrandPrimary),
        ),
      ),
    );
  }

  /// The height of one line of [SesoriAgentMarkdown]'s body text, at the
  /// user's text scale.
  static double _bodyLineHeight({required BuildContext context, required PregoDesignSystem prego}) {
    final painter = TextPainter(
      text: TextSpan(
        text: " ",
        style: buildChatMessageMarkdownStyleSheet(prego: prego).p,
      ),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }
}

enum _Slot() {
  body,
  toggle,
}

/// [body] whole over [toggle] when [expanded], else clipped half a line below
/// its first [SesoriCollapsibleMarkdown.collapsedLines] lines of
/// [lineHeight], that half line faded into [fadeColor], over [toggle]. A body that
/// fits shows whole, without [toggle]. Both are decided in one layout, so the
/// text has its final height from its first frame.
class const _Collapsible({
  required final double lineHeight,
  required final bool expanded,
  required final Color fadeColor,
  required final Widget body,
  required final Widget toggle,
}) extends SlottedMultiChildRenderObjectWidget<_Slot, RenderBox> {
  @override
  Iterable<_Slot> get slots => _Slot.values;

  @override
  Widget? childForSlot(_Slot slot) => switch (slot) {
    _Slot.body => body,
    _Slot.toggle => toggle,
  };

  @override
  _RenderCollapsible createRenderObject(BuildContext context) =>
      _RenderCollapsible(lineHeight: lineHeight, expanded: expanded, fadeColor: fadeColor);

  @override
  void updateRenderObject(BuildContext context, _RenderCollapsible renderObject) {
    renderObject
      ..lineHeight = lineHeight
      ..expanded = expanded
      ..fadeColor = fadeColor;
  }
}

class _RenderCollapsible({required double lineHeight, required bool expanded, required Color fadeColor})
    extends RenderBox
    with SlottedContainerRenderObjectMixin<_Slot, RenderBox> {
  double _lineHeight = lineHeight;
  bool _expanded = expanded;
  Color _fadeColor = fadeColor;

  final LayerHandle<ClipRectLayer> _clip = LayerHandle();

  /// Whether the body is too tall to show whole, from the last layout.
  bool _overflows = false;

  double get lineHeight => _lineHeight;
  set lineHeight(double value) {
    if (value == _lineHeight) return;
    _lineHeight = value;
    markNeedsLayout();
  }

  /// The shown lines plus the faded top half of the next one.
  double get _collapsedHeight => _lineHeight * (SesoriCollapsibleMarkdown.collapsedLines + 0.5);

  /// The tallest body that shows whole: one line more than the shown ones,
  /// which leaves room for the gaps between short paragraphs. Collapsing
  /// anything shorter would hide less than "Show all" takes.
  double get _fitsHeight => _lineHeight * (SesoriCollapsibleMarkdown.collapsedLines + 1) + 1;

  bool get expanded => _expanded;
  set expanded(bool value) {
    if (value == _expanded) return;
    _expanded = value;
    markNeedsLayout();
  }

  Color get fadeColor => _fadeColor;
  set fadeColor(Color value) {
    if (value == _fadeColor) return;
    _fadeColor = value;
    markNeedsPaint();
  }

  RenderBox? get _body => childForSlot(_Slot.body);
  RenderBox? get _toggle => childForSlot(_Slot.toggle);

  bool get _clipped => _overflows && !_expanded;

  /// The height of the body that shows.
  double get _shown => _clipped ? _collapsedHeight : (_body?.size.height ?? 0);

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }

  @override
  void performLayout() {
    final body = _body;
    final toggle = _toggle;
    final childConstraints = BoxConstraints(maxWidth: constraints.maxWidth);
    var width = 0.0;
    var height = 0.0;
    if (body != null) {
      body.layout(childConstraints, parentUsesSize: true);
      _overflows = body.size.height > _fitsHeight;
      width = body.size.width;
      height = _shown;
    }
    if (toggle != null) {
      toggle.layout(childConstraints, parentUsesSize: true);
      if (_overflows) {
        if (toggle.parentData case final BoxParentData data) data.offset = Offset(0, height);
        width = width < toggle.size.width ? toggle.size.width : width;
        height += toggle.size.height;
      }
    }
    size = constraints.constrain(Size(width, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final body = _body;
    if (body != null) {
      if (_clipped) {
        _clip.layer = context.pushClipRect(
          needsCompositing,
          offset,
          Offset.zero & Size(size.width, _collapsedHeight),
          (context, offset) => context.paintChild(body, offset),
          oldLayer: _clip.layer,
        );
        // Fades the half line under the shown ones out, so the text reads as
        // going on.
        final fadeHeight = _lineHeight / 2;
        final rect = Rect.fromLTWH(offset.dx, offset.dy + _collapsedHeight - fadeHeight, size.width, fadeHeight);
        context.canvas.drawRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_fadeColor.withValues(alpha: 0), _fadeColor],
            ).createShader(rect),
        );
      } else {
        _clip.layer = null;
        context.paintChild(body, offset);
      }
    }
    final toggle = _toggle;
    if (toggle != null && _overflows) context.paintChild(toggle, offset + Offset(0, _shown));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final toggle = _toggle;
    if (toggle != null && _overflows) {
      final hit = result.addWithPaintOffset(
        offset: Offset(0, _shown),
        position: position,
        hitTest: (result, transformed) => toggle.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }
    final body = _body;
    if (body == null || position.dy > _shown) return false;
    return body.hitTest(result, position: position);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_body case final body?) visitor(body);
    if (_toggle case final toggle? when _overflows) visitor(toggle);
  }
}
