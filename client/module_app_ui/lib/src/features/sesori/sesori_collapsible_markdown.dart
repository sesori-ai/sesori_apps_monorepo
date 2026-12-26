import "package:flutter/rendering.dart";
import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../platform/external_link_opener.dart";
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
  required final ExternalLinkOpener openExternalLink,
}) extends StatefulWidget {
  /// How many body lines show while collapsed.
  static const int collapsedLines = 3;

  /// How long expanding or collapsing takes.
  static const Duration toggleDuration = Duration(milliseconds: 250);

  @override
  State<SesoriCollapsibleMarkdown> createState() => _SesoriCollapsibleMarkdownState();
}

class _SesoriCollapsibleMarkdownState() extends State<SesoriCollapsibleMarkdown> {
  bool _expanded = false;

  /// Whether the text is too tall to show whole, as the last layout found.
  /// Until it does, the button stays out of focus traversal, as it is hidden.
  bool _overflows = false;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _expanded ? 1 : 0),
      duration: context.isReducedMotion ? Duration.zero : SesoriCollapsibleMarkdown.toggleDuration,
      curve: Curves.easeInOutCubic,
      builder: (context, expansion, toggle) => _Collapsible(
        lineHeight: _bodyLineHeight(context: context, prego: prego),
        expansion: expansion,
        fadeColor: widget.fadeColor,
        onOverflowsChanged: (overflows) {
          if (mounted) setState(() => _overflows = overflows);
        },
        body: SesoriAgentMarkdown(data: widget.data, openExternalLink: widget.openExternalLink),
        toggle: toggle ?? const SizedBox.shrink(),
      ),
      child: ExcludeFocus(
        excluding: !_overflows,
        child: TextButton(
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

/// [body] over [toggle], shown from its collapsed height at [expansion] 0 to
/// whole at 1. Collapsed, it is clipped half a line below its first
/// [SesoriCollapsibleMarkdown.collapsedLines] lines of [lineHeight], that half
/// line faded into [fadeColor]. A body that fits shows whole, without
/// [toggle]. Both are decided in one layout, so the text has its final height
/// from its first frame; [onOverflowsChanged] hears the decision after it.
class const _Collapsible({
  required final double lineHeight,
  required final double expansion,
  required final Color fadeColor,
  required final ValueChanged<bool> onOverflowsChanged,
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
  _RenderCollapsible createRenderObject(BuildContext context) => _RenderCollapsible(
    lineHeight: lineHeight,
    expansion: expansion,
    fadeColor: fadeColor,
    onOverflowsChanged: onOverflowsChanged,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderCollapsible renderObject) {
    renderObject
      ..lineHeight = lineHeight
      ..expansion = expansion
      ..fadeColor = fadeColor
      ..onOverflowsChanged = onOverflowsChanged;
  }
}

class _RenderCollapsible({
  required double lineHeight,
  required double expansion,
  required Color fadeColor,

  /// Hears, after the frame, when a layout changes whether the body fits.
  required var ValueChanged<bool> onOverflowsChanged,
}) extends RenderBox with SlottedContainerRenderObjectMixin<_Slot, RenderBox> {
  double _lineHeight = lineHeight;
  double _expansion = expansion;
  Color _fadeColor = fadeColor;

  final LayerHandle<ClipRectLayer> _clip = LayerHandle();

  /// Whether the body is too tall to show whole, from the last layout.
  bool _overflows = false;

  /// What [onOverflowsChanged] last heard.
  bool _reportedOverflows = false;

  double get lineHeight => _lineHeight;
  set lineHeight(double value) {
    if (value == _lineHeight) return;
    _lineHeight = value;
    markNeedsLayout();
  }

  double get expansion => _expansion;
  set expansion(double value) {
    if (value == _expansion) return;
    _expansion = value;
    markNeedsLayout();
  }

  Color get fadeColor => _fadeColor;
  set fadeColor(Color value) {
    if (value == _fadeColor) return;
    _fadeColor = value;
    markNeedsPaint();
  }

  /// The shown lines plus the faded top half of the next one.
  double get _collapsedHeight => _lineHeight * (SesoriCollapsibleMarkdown.collapsedLines + 0.5);

  /// The tallest body that shows whole: one line more than the shown ones,
  /// which leaves room for the gaps between short paragraphs. Collapsing
  /// anything shorter would hide less than "Show all" takes.
  double get _fitsHeight => _lineHeight * (SesoriCollapsibleMarkdown.collapsedLines + 1) + 1;

  RenderBox? get _body => childForSlot(_Slot.body);
  RenderBox? get _toggle => childForSlot(_Slot.toggle);

  bool get _clipped => _overflows && _expansion < 1;

  /// The height of the body that shows.
  double get _shown {
    final full = _body?.size.height ?? 0;
    if (!_clipped) return full;
    return _collapsedHeight + (full - _collapsedHeight) * _expansion;
  }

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
    if (_overflows != _reportedOverflows) {
      _reportedOverflows = _overflows;
      final overflows = _overflows;
      SchedulerBinding.instance.addPostFrameCallback((_) => onOverflowsChanged(overflows));
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final body = _body;
    if (body != null) {
      if (_clipped) {
        final shown = _shown;
        _clip.layer = context.pushClipRect(
          needsCompositing,
          offset,
          Offset.zero & Size(size.width, shown),
          (context, offset) => context.paintChild(body, offset),
          oldLayer: _clip.layer,
        );
        // Fades the half line under the shown ones out, so the text reads as
        // going on, and fades the fade itself out as the text expands.
        final fadeHeight = _lineHeight / 2;
        final rect = Rect.fromLTWH(offset.dx, offset.dy + shown - fadeHeight, size.width, fadeHeight);
        final opacity = 1 - _expansion;
        context.canvas.drawRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _fadeColor.withValues(alpha: 0),
                _fadeColor.withValues(alpha: _fadeColor.a * opacity),
              ],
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
    final shown = _shown;
    if (toggle != null && _overflows) {
      final hit = result.addWithPaintOffset(
        offset: Offset(0, shown),
        position: position,
        hitTest: (result, transformed) => toggle.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }
    final body = _body;
    if (body == null || position.dy > shown) return false;
    return body.hitTest(result, position: position);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_body case final body?) visitor(body);
    if (_toggle case final toggle? when _overflows) visitor(toggle);
  }
}
