import "dart:math";

import "package:flutter/rendering.dart";
import "package:material_ui/material_ui.dart";

/// A selection area that preserves structural boundaries between text widgets
/// when copying across them.
///
/// The holder of a [GlobalKey] to its [PregoReadableSelectionAreaState] can
/// read what is selected and select all of it, as a context menu's Copy and
/// Select text do.
///
/// An area inside another one is a part of it rather than an island of its
/// own: a selection runs from it into the text around it, as a drag runs from
/// one transcript message into the next, and copying takes the text of the
/// nested areas in screen order. [PregoSelectionOnlyInNestedAreas] keeps the
/// rest of a subtree, such as a row's chrome, out of the outer area's selection.
/// An area under a [SelectionContainer.disabled] is an island again.
///
/// A [page] area makes a whole desktop page selectable, as desktop apps are.
/// Areas nested in it join it as above, but every press on the page reaches
/// its gestures, not only one on a nested area. A feature that keeps its own
/// selection, such as the chat transcript, stands under a
/// [SelectionContainer.disabled] as an island.
class const PregoReadableSelectionArea({
  super.key,
  required final Widget child,
  final bool preserveEmptyLines = false,
  final bool page = false,
}) extends StatefulWidget {
  /// Invisible selectable content used by callers that need a blank source
  /// line to survive the selection-container boundary.
  static const String emptyLineMarker = "\u200B";
  static const String _escapedEmptyLineMarker = "$emptyLineMarker$emptyLineMarker";

  /// Encodes source text for a selection area that preserves empty lines.
  ///
  /// Empty text becomes [emptyLineMarker]. Literal marker characters are
  /// doubled so the delegate can distinguish them from that synthetic empty
  /// line. Every selectable source line rendered inside a preserving area
  /// should use this method.
  static String encodeText({required String text}) {
    if (text.isEmpty) return emptyLineMarker;
    return text.replaceAll(emptyLineMarker, _escapedEmptyLineMarker);
  }

  @override
  State<PregoReadableSelectionArea> createState() => PregoReadableSelectionAreaState();
}

class PregoReadableSelectionAreaState() extends State<PregoReadableSelectionArea> {
  late final _selectionDelegate = _ReadableSelectionContainerDelegate(
    preserveEmptyLines: widget.preserveEmptyLines,
  );
  final _selectionArea = GlobalKey<SelectionAreaState>();
  final _content = GlobalKey();
  final _focusNode = _KeepingFocusNode(debugLabel: "PregoReadableSelectionArea");

  /// The area this one is nested in, which owns the selection; null when
  /// this one is outermost.
  PregoReadableSelectionAreaState? _outer;

  /// The selected text, as copying it gives it, or null when none of it is
  /// in this area. In a nested area, that is all of the outer area's
  /// selection, which may run beyond this one.
  String? get selectedText => switch (_outer) {
    final outer? => _selectionDelegate.getSelectedContent() == null ? null : outer.selectedText,
    null => _selectionDelegate.getSelectedContent()?.plainText,
  };

  /// Keeps the selection while [keep] is on, though the area loses the focus,
  /// as it does to a menu opened on its text. Losing the focus otherwise
  /// clears it. The region never sees the loss, so its selection stays whole
  /// and a shift-click afterwards extends it.
  void keepSelection({required bool keep}) {
    if (_outer case final outer?) return outer.keepSelection(keep: keep);
    _focusNode.keeps = keep;
  }

  /// Selects all of the area's text, and only it in a nested area, and shows
  /// the selection's handles and toolbar, taking the focus as a long-press
  /// selection does, so tapping elsewhere clears it.
  void selectAll() {
    if (_outer case final outer?) return outer._selectOnly(nested: _selectionDelegate);
    _focusNode.requestFocus();
    _selectionArea.currentState?.selectableRegion.selectAll(SelectionChangedCause.toolbar);
  }

  /// Selects all of [nested]'s text and nothing else. Selecting everything
  /// first shows the handles and toolbar, then a word selection at [nested]'s
  /// text narrows it to that area. A scrollable between them takes a
  /// select-all only as selecting all it holds, and records the edges of a
  /// word selection, which a handle dragged into another area needs.
  void _selectOnly({required _ReadableSelectionContainerDelegate nested}) {
    final anchor = nested.textAnchor;
    if (anchor == null) return;
    selectAll();
    _selectionDelegate.only = nested;
    try {
      _selectionDelegate.dispatchSelectionEvent(SelectWordSelectionEvent(globalPosition: anchor));
    } finally {
      _selectionDelegate.only = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_clearWhenFocusMovesIn);
  }

  /// Clears the selection when the focus moves to something inside the area,
  /// as to a text field the user then types in. The region clears it only
  /// when the focus leaves the area, and a field inside keeps it there.
  void _clearWhenFocusMovesIn() {
    final primary = FocusManager.instance.primaryFocus;
    if (primary == null || primary == _focusNode || !primary.ancestors.contains(_focusNode)) return;
    final region = _selectionArea.currentState?.selectableRegion;
    if (region == null) return;
    region.hideToolbar();
    region.clearSelection();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Where the outer area's selection does not reach, under a
    // [SelectionContainer.disabled], this area selects on its own.
    final reached = SelectionContainer.maybeOf(context) != null || _NestedAreaRegistrarScope.maybeOf(context) != null;
    final outer = reached ? _OuterSelectionAreaScope.maybeOf(context) : null;
    if (outer == _outer) return;
    _outer?._selectionDelegate.nested.remove(_selectionDelegate);
    outer?._selectionDelegate.nested.add(_selectionDelegate);
    _selectionDelegate.outer = outer?._selectionDelegate;
    _outer = outer;
  }

  @override
  void didUpdateWidget(covariant PregoReadableSelectionArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preserveEmptyLines != widget.preserveEmptyLines) {
      _selectionDelegate.update(preserveEmptyLines: widget.preserveEmptyLines);
    }
  }

  @override
  void dispose() {
    _outer?._selectionDelegate.nested.remove(_selectionDelegate);
    _selectionDelegate.dispose();
    _focusNode
      ..removeListener(_clearWhenFocusMovesIn)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_outer != null) {
      return SelectionContainer(
        key: _selectionDelegate.container,
        // Under a [PregoSelectionOnlyInNestedAreas] there is no ambient
        // registrar, so the area joins the one that subtree hides.
        registrar: SelectionContainer.maybeOf(context) ?? _NestedAreaRegistrarScope.maybeOf(context),
        delegate: _selectionDelegate,
        // Marks where a press may start the outer area's gestures: wherever
        // this area's own selection region took it.
        child: MetaData(
          metaData: _nestedAreaMark,
          behavior: HitTestBehavior.translucent,
          // Under a [PregoNestedSelectionHighlight], which paints this area's
          // selection, the text paints none of its own: its tight boxes would
          // show through as a patch per line.
          child: DefaultSelectionStyle.merge(
            selectionColor: _NestedSelectionHighlightScope.covers(context) ? const Color(0x00000000) : null,
            child: widget.child,
          ),
        ),
      );
    }
    final selectionArea = SelectionArea(
      key: _selectionArea,
      focusNode: _focusNode,
      child: SelectionContainer(
        delegate: _selectionDelegate,
        child: KeyedSubtree(key: _content, child: widget.child),
      ),
    );
    return _OuterSelectionAreaScope(
      area: this,
      child: _GesturesOnlyOnNestedAreas(
        nested: _selectionDelegate.nested,
        content: _content,
        page: widget.page,
        child: selectionArea,
      ),
    );
  }
}

/// What a nested area marks its box with, for [_GesturesOnlyOnNestedAreas].
const _nestedAreaMark = Object();

/// While areas are nested in the outer one, lets a press reach the outer
/// area's selection gestures only where it lands on one of them, where each
/// one's own selection region used to take it. Elsewhere the press goes
/// straight to [content], so a touch scroll or swipe over the space between
/// them meets the same gestures as before they shared a selection.
///
/// A [page] area's gestures take a press only where it lands on text the page
/// can select, its own or a nested area's. A press anywhere else, as on a
/// toolbar or the space between rows, goes straight to [content], so a window
/// drag from a desktop toolbar or a click on blank space meets the same
/// gestures as before the page could select.
class const _GesturesOnlyOnNestedAreas({
  /// The nested areas, live: none means the area stands alone and every
  /// press reaches its gestures.
  required final Set<Object> nested,
  required final GlobalKey content,
  required final bool page,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGesturesOnlyOnNestedAreas(nested: nested, content: content, page: page);

  @override
  void updateRenderObject(BuildContext context, _RenderGesturesOnlyOnNestedAreas renderObject) => renderObject
    ..nested = nested
    ..content = content
    ..page = page;
}

class _RenderGesturesOnlyOnNestedAreas({required Set<Object> nested, required GlobalKey content, required bool page})
    extends RenderProxyBox {
  Set<Object> nested = nested;
  GlobalKey content = content;
  bool page = page;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final box = content.currentContext?.findRenderObject();
    if ((nested.isEmpty && !page) || box is! RenderBox || !size.contains(position)) {
      return super.hitTest(result, position: position);
    }
    bool hitContent(BoxHitTestResult result) => result.addWithPaintTransform(
      transform: box.getTransformTo(this),
      position: position,
      hitTest: (result, position) => box.hitTest(result, position: position),
    );
    final probe = BoxHitTestResult();
    hitContent(probe);
    final onNestedArea = probe.path.any(
      (entry) => switch (entry.target) {
        RenderMetaData(:final metaData) => identical(metaData, _nestedAreaMark),
        // Text a selection reaches; a control's label under a
        // [SelectionContainer.disabled] has no registrar.
        RenderParagraph(:final registrar) => page && registrar != null,
        _ => false,
      },
    );
    if (onNestedArea) return super.hitTest(result, position: position);
    final hit = hitContent(result);
    if (hit) result.add(BoxHitTestEntry(this, position));
    return hit;
  }
}

/// Keeps [child] out of the selection of the [PregoReadableSelectionArea]
/// around it, apart from the areas nested in [child], which stay part of that
/// selection. A transcript row uses it so a drag selects its messages' text
/// but not its timestamp or status lines.
class const PregoSelectionOnlyInNestedAreas({super.key, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final registrar = SelectionContainer.maybeOf(context);
    if (registrar == null) return child;
    return _NestedAreaRegistrarScope(
      registrar: registrar,
      child: SelectionContainer.disabled(child: child),
    );
  }
}

/// Paints the selection in the [PregoReadableSelectionArea]s nested in
/// [child] as one continuous highlight, the way a browser does: from the
/// selection's start to the text's far edge, across every line, paragraph,
/// list item and gap between messages, then from the text's near edge to the
/// selection's end. The text itself paints none, whose tight boxes would show
/// as a patch per line and per text widget.
///
/// It sits inside the outer area, around the nested ones, and paints over
/// [child], clipped to it. The text's edges are those of the nested areas that
/// hold the selection.
///
/// [moved] fires whenever the nested areas may have moved while the selection
/// stayed the same, as on each frame a scroll view in [child] lays out or a
/// transform slides its rows. Firing it during layout moves the highlight in
/// the same frame as the text.
class const PregoNestedSelectionHighlight({super.key, required final Listenable moved, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final area = _OuterSelectionAreaScope.maybeOf(context);
    if (area == null) return child;
    return _NestedSelectionHighlightScope(
      child: _NestedSelectionHighlight(
        selection: area._selectionDelegate,
        moved: moved,
        color: DefaultSelectionStyle.of(context).selectionColor ?? DefaultSelectionStyle.defaultColor,
        child: child,
      ),
    );
  }
}

/// Marks the nested areas a [PregoNestedSelectionHighlight] paints for.
class const _NestedSelectionHighlightScope({required super.child}) extends InheritedWidget {
  static bool covers(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_NestedSelectionHighlightScope>() != null;

  @override
  bool updateShouldNotify(_NestedSelectionHighlightScope oldWidget) => false;
}

class const _NestedSelectionHighlight({
  required final _ReadableSelectionContainerDelegate selection,
  required final Listenable moved,
  required final Color color,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderNestedSelectionHighlight(selection: selection, moved: moved, color: color);

  @override
  void updateRenderObject(BuildContext context, _RenderNestedSelectionHighlight renderObject) => renderObject
    ..selection = selection
    ..moved = moved
    ..color = color;
}

class _RenderNestedSelectionHighlight({
  required _ReadableSelectionContainerDelegate selection,
  required Listenable moved,
  required Color color,
}) extends RenderProxyBox {
  _ReadableSelectionContainerDelegate _selection = selection;
  Listenable _moved = moved;
  final _paint = Paint()..color = color;

  _ReadableSelectionContainerDelegate get selection => _selection;
  Listenable get moved => _moved;
  Color get color => _paint.color;

  set selection(_ReadableSelectionContainerDelegate value) {
    if (identical(value, _selection)) return;
    if (attached) {
      _selection.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _selection = value;
    markNeedsPaint();
  }

  set moved(Listenable value) {
    if (identical(value, _moved)) return;
    if (attached) {
      _moved.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _moved = value;
    markNeedsPaint();
  }

  set color(Color value) {
    if (value == _paint.color) return;
    _paint.color = value;
    markNeedsPaint();
  }

  // Repaints on its own as the selection changes or the text moves, without
  // repainting the content under it.
  @override
  bool get isRepaintBoundary => true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _selection.addListener(markNeedsPaint);
    _moved.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _selection.removeListener(markNeedsPaint);
    _moved.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final highlight = _highlight();
    if (highlight == null) return;
    context.canvas
      ..save()
      ..clipRect(offset & size)
      ..drawPath(highlight.shift(offset), _paint)
      ..restore();
  }

  /// The selection's shape in this box, read from where the text is now.
  ///
  /// The first line runs from the selection's start to the far edge of the
  /// areas holding the selection, the lines below it fill those areas' width,
  /// and the last line runs from the near edge to the selection's end. Only
  /// the first and last areas' text is measured: whatever lies between them
  /// is filled whole.
  Path? _highlight() {
    if (!_selection.value.hasSelection) return null;
    final areas = [
      for (final area in _selection.nested)
        if (area.value.status == SelectionStatus.uncollapsed && area.hasSize)
          if (MatrixUtils.transformRect(area.getTransformTo(this), Offset.zero & area.containerSize) case final bounds
              // A row kept alive out of view has no paint transform.
              when bounds.isFinite && !bounds.isEmpty)
            (area: area, bounds: bounds),
    ];
    if (areas.isEmpty) return null;
    final left = areas.map((area) => area.bounds.left).reduce(min);
    final right = areas.map((area) => area.bounds.right).reduce(max);
    final firstArea = areas.reduce((a, b) => b.bounds.top < a.bounds.top ? b : a).area;
    final lastArea = areas.reduce((a, b) => b.bounds.bottom > a.bounds.bottom ? b : a).area;
    final firstLine = _line(rects: _selectedRects(area: firstArea), atTop: true);
    final lastLine = _line(rects: _selectedRects(area: lastArea), atTop: false);
    if (firstLine == null || lastLine == null) return null;
    // A part scrolled sideways, such as a code block's, can end beyond the edges.
    final start = firstLine.left.clamp(left, right);
    final end = lastLine.right.clamp(left, right);
    if (lastLine.top < firstLine.bottom) {
      return Path()..addRect(Rect.fromLTRB(start, firstLine.top, end, lastLine.bottom));
    }
    return Path()
      ..addRect(Rect.fromLTRB(start, firstLine.top, right, firstLine.bottom))
      ..addRect(Rect.fromLTRB(left, firstLine.bottom, right, lastLine.top))
      ..addRect(Rect.fromLTRB(left, lastLine.top, end, lastLine.bottom));
  }

  /// The selected text's boxes in [area], in this box's coordinates.
  List<Rect> _selectedRects({required _ReadableSelectionContainerDelegate area}) {
    final boxes = <Rect>[];
    for (final selectable in area.selectables) {
      final rects = selectable.value.selectionRects;
      if (rects.isEmpty) continue;
      final transform = selectable.getTransformTo(this);
      for (final rect in rects) {
        final box = MatrixUtils.transformRect(transform, rect);
        if (box.isFinite && !box.isEmpty) boxes.add(box);
      }
    }
    return boxes;
  }

  /// The extent of the topmost or bottommost line among [rects]: every box
  /// beside the outermost one, such as a bullet and its item's text.
  static Rect? _line({required List<Rect> rects, required bool atTop}) {
    if (rects.isEmpty) return null;
    final edge = rects.reduce((a, b) => atTop ? (b.top < a.top ? b : a) : (b.bottom > a.bottom ? b : a));
    return rects
        .where((rect) => rect.top < edge.bottom && rect.bottom > edge.top)
        .reduce((a, b) => a.expandToInclude(b));
  }
}

/// The outermost [PregoReadableSelectionArea], which the areas nested in it
/// join.
class const _OuterSelectionAreaScope({
  required final PregoReadableSelectionAreaState area,
  required super.child,
}) extends InheritedWidget {
  static PregoReadableSelectionAreaState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_OuterSelectionAreaScope>()?.area;

  @override
  bool updateShouldNotify(_OuterSelectionAreaScope oldWidget) => area != oldWidget.area;
}

/// The registrar a [PregoSelectionOnlyInNestedAreas] hides from its subtree,
/// which the areas nested in it register with.
class const _NestedAreaRegistrarScope({
  required final SelectionRegistrar registrar,
  required super.child,
}) extends InheritedWidget {
  static SelectionRegistrar? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_NestedAreaRegistrarScope>()?.registrar;

  @override
  bool updateShouldNotify(_NestedAreaRegistrarScope oldWidget) => registrar != oldWidget.registrar;
}

/// Reports the focus while [keeps] is on, so the selection region does not
/// clear its selection when a menu takes the focus.
class _KeepingFocusNode({super.debugLabel}) extends FocusNode {
  bool keeps = false;

  @override
  bool get hasFocus => keeps || super.hasFocus;
}

class _ReadableSelectionContainerDelegate({required bool preserveEmptyLines}) extends StaticSelectionContainerDelegate {
  static const _sameLineTolerance = 3.0;
  bool _preserveEmptyLines = preserveEmptyLines;

  /// The delegates of the areas nested in this one's. While there are any,
  /// the text sits in them, and copying takes it from them in screen order:
  /// the scrollable between them would join it without line breaks.
  final nested = <_ReadableSelectionContainerDelegate>{};

  /// The outer area's delegate, while this one's area is nested in it.
  _ReadableSelectionContainerDelegate? outer;

  /// The nested delegate a word selection selects all of, while it runs.
  _ReadableSelectionContainerDelegate? only;

  /// A point on this area's first text, in global coordinates, or null when
  /// it has none laid out.
  Offset? get textAnchor {
    for (final selectable in selectables) {
      if (selectable.boundingBoxes case [final box, ...]) {
        return MatrixUtils.transformPoint(selectable.getTransformTo(null), box.center);
      }
    }
    return null;
  }

  void update({required bool preserveEmptyLines}) {
    if (_preserveEmptyLines == preserveEmptyLines) return;
    _preserveEmptyLines = preserveEmptyLines;
    notifyListeners();
  }

  @override
  SelectionResult handleSelectWord(SelectWordSelectionEvent event) {
    if (only != null) {
      // Cleared within the same event, the region never sees the selection
      // empty, which would drop its handles and toolbar.
      handleClearSelection(const ClearSelectionEvent());
    } else if (outer?.only == this) {
      handleSelectAll(const SelectAllSelectionEvent());
      return SelectionResult.end;
    }
    return super.handleSelectWord(event);
  }

  /// Where this delegate's nested area joins the outer one's selection: the
  /// selectable the outer delegate sees in place of this one's text.
  final container = GlobalKey();

  @override
  SelectedContent? getSelectedContent() {
    final List<({Selectable selectable, String text})> parts;
    if (nested.isEmpty) {
      parts = _selectedParts();
    } else {
      // Text of this area's own, as on a page around a nested card, keeps its
      // place among the nested areas' text. A selectable holding nested
      // areas, as a scroll view between them and this area does, gives its
      // text through them instead.
      final containers = [for (final area in nested) ?area.container.currentContext];
      bool holdsNested(Selectable selectable) => switch (selectable) {
        final State state => containers.any((context) => _isWithin(context: context, ancestor: state.context)),
        _ => false,
      };
      final groups = [
        for (final part in _selectedParts())
          if (!holdsNested(part.selectable)) [part],
        for (final area in nested)
          if (area._selectedParts() case final areaParts when areaParts.isNotEmpty) areaParts,
      ]..sort((a, b) => compareOrder(a.first.selectable, b.first.selectable));
      parts = [for (final group in groups) ...group];
    }
    return _join(parts: parts);
  }

  static bool _isWithin({required BuildContext context, required BuildContext ancestor}) {
    if (identical(context, ancestor)) return true;
    var found = false;
    context.visitAncestorElements((element) {
      found = identical(element, ancestor);
      return !found;
    });
    return found;
  }

  /// This area's own selected text widgets, in order, with their text.
  List<({Selectable selectable, String text})> _selectedParts() => [
    for (final selectable in selectables)
      if (selectable.getSelectedContent() case final SelectedContent content)
        if (_selectedText(selectable: selectable, content: content) case final text?
            when text.isNotEmpty ||
                _preserveEmptyLines &&
                    (content.plainText == PregoReadableSelectionArea.emptyLineMarker || selectable.value.hasSelection))
          (selectable: selectable, text: text),
  ];

  SelectedContent? _join({required List<({Selectable selectable, String text})> parts}) {
    if (parts.isEmpty) return null;

    final buffer = StringBuffer();
    Rect? previousBounds;
    String? previousText;
    for (final part in parts) {
      final bounds = _screenBounds(selectable: part.selectable);
      if (previousBounds != null && bounds != null && previousText != null) {
        final separator = _separator(
          previousBounds: previousBounds,
          currentBounds: bounds.first,
          previousText: previousText,
          currentText: part.text,
        );
        buffer.write(separator);
      }
      buffer.write(part.text);
      previousBounds = bounds?.last ?? previousBounds;
      previousText = part.text;
    }
    return SelectedContent(plainText: buffer.toString());
  }

  String? _selectedText({required Selectable selectable, required SelectedContent content}) {
    if (content.plainText == PregoReadableSelectionArea.emptyLineMarker) {
      return "";
    }
    if (content.plainText.isNotEmpty) {
      return content.plainText.replaceAll(
        PregoReadableSelectionArea._escapedEmptyLineMarker,
        PregoReadableSelectionArea.emptyLineMarker,
      );
    }
    if (_preserveEmptyLines && selectable.value.hasSelection) {
      return "";
    }
    return null;
  }

  ({Rect first, Rect last})? _screenBounds({required Selectable selectable}) {
    final transform = selectable.getTransformTo(null);
    if (selectable.boundingBoxes case final boxes when boxes.isNotEmpty) {
      return (
        first: MatrixUtils.transformRect(transform, boxes.first),
        last: MatrixUtils.transformRect(transform, boxes.last),
      );
    }

    // An empty RenderParagraph has no glyph boxes, but a selected collapsed
    // range still exposes its caret position. Use that position as a zero-width
    // line box so an intentionally selected blank source row remains a real
    // boundary in copied text.
    final geometry = selectable.value;
    final start = geometry.startSelectionPoint;
    final end = geometry.endSelectionPoint;
    if (start == null || end == null) return null;
    final firstPosition = start.localPosition;
    final lastPosition = end.localPosition;
    final top = firstPosition.dy < lastPosition.dy ? firstPosition.dy : lastPosition.dy;
    final bottom = (firstPosition.dy > lastPosition.dy ? firstPosition.dy : lastPosition.dy) + start.lineHeight;
    final left = firstPosition.dx < lastPosition.dx ? firstPosition.dx : lastPosition.dx;
    final right = firstPosition.dx > lastPosition.dx ? firstPosition.dx : lastPosition.dx;
    final rect = Rect.fromLTRB(left, top, right, bottom);
    return (
      first: MatrixUtils.transformRect(transform, rect),
      last: MatrixUtils.transformRect(transform, rect),
    );
  }

  String _separator({
    required Rect previousBounds,
    required Rect currentBounds,
    required String previousText,
    required String currentText,
  }) {
    final verticalGap = currentBounds.top - previousBounds.bottom;
    if (verticalGap >= -_sameLineTolerance) {
      if (previousText.endsWith("\n") || currentText.startsWith("\n")) return "";
      return "\n";
    }
    if (currentBounds.left > previousBounds.right - 1 &&
        !_endsWithInlineWhitespace(text: previousText) &&
        !_startsWithInlineWhitespace(text: currentText)) {
      return " ";
    }
    return "";
  }

  bool _endsWithInlineWhitespace({required String text}) => text.endsWith(" ") || text.endsWith("\t");

  bool _startsWithInlineWhitespace({required String text}) => text.startsWith(" ") || text.startsWith("\t");
}
