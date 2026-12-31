import "dart:math";

import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/scheduler.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

import "../interactions/prego_press_menu_action.dart";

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
/// [onSelectingChanged] says when an outermost area starts to have text
/// selected and when it no longer has any, however that ends. A click selects
/// no text.
///
/// A [page] area makes a whole desktop page selectable, as desktop apps are.
/// Areas nested in it join it as above. A press on the page's selectable text
/// reaches its gestures, as a press on a nested area's text does, and a click
/// on blank space clears its selection. A feature that keeps its own
/// selection, such as the chat transcript, stands under a
/// [SelectionContainer.disabled] as an island.
class const PregoReadableSelectionArea({
  super.key,
  required final Widget child,
  final bool preserveEmptyLines = false,
  final bool page = false,
  final ValueChanged<bool>? onSelectingChanged,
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
  late var _selectionDelegate = _newSelectionDelegate();
  final _selectionArea = GlobalKey<SelectionAreaState>();
  final _content = GlobalKey();
  final _toolbar = GlobalKey();
  late final _focusNode = _KeepingFocusNode(
    debugLabel: "PregoReadableSelectionArea",
    onKeyEvent: (_, event) => _closeToolbarOnEscape(event: event),
  );
  final _fieldActions = <Type, Action<Intent>>{
    ExtendSelectionVerticallyToAdjacentLineIntent: _FieldVerticalCaretMoveAction(),
  };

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

  /// Whether any text selected in the areas nested in this one is in its view,
  /// rather than scrolled out of it.
  bool get showsNestedSelection {
    final box = context.findRenderObject();
    if (box is! RenderBox) return false;
    final view = Offset.zero & box.size;
    return _selectionDelegate.nested.any((area) => area.selectedRectsIn(box).any(view.overlaps));
  }

  /// Keeps the selection while [keep] is on, though the area loses the focus,
  /// as it does to a menu opened on its text. Losing the focus otherwise
  /// clears it. The region never sees the loss, so its selection stays whole
  /// and a shift-click afterwards extends it. An open selection toolbar closes,
  /// so it never covers that menu.
  void keepSelection({required bool keep}) {
    if (_outer case final outer?) return outer.keepSelection(keep: keep);
    _focusNode.keeps = keep;
    if (keep) _selectionArea.currentState?.selectableRegion.hideToolbar(false);
  }

  /// Clears the selection, the outer area's in a nested area, as before the
  /// text it holds is hidden, such as a tab the user switches away from.
  void clearSelection() {
    if (_outer case final outer?) return outer.clearSelection();
    _clearSelection();
  }

  /// Selects all of the area's text, and only it in a nested area, and shows
  /// the selection's handles and toolbar, taking the focus as a long-press
  /// selection does, so tapping elsewhere clears it.
  void selectAll() {
    if (_outer case final outer?) return outer._selectOnly(nested: _selectionDelegate);
    _rightClicked = const [];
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
    _clearSelection();
  }

  /// A click on blank space clears this page's selection and, as an island
  /// such as a Settings tab under the window's area, the page's around it.
  void _clearPage() {
    _clearSelection();
    context.getInheritedWidgetOfExactType<_OuterSelectionAreaScope>()?.area._clearPage();
  }

  void _clearSelection() {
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
    if (_built && (outer == null) != (_outer == null)) _replaceSelectionDelegate();
    outer?._selectionDelegate.nested.add(_selectionDelegate);
    _selectionDelegate.outer = outer?._selectionDelegate;
    _outer = outer;
  }

  _ReadableSelectionContainerDelegate _newSelectionDelegate() =>
      _ReadableSelectionContainerDelegate(preserveEmptyLines: widget.preserveEmptyLines)..addListener(_reportSelecting);

  bool _selecting = false;

  void _reportSelecting() {
    final selecting = _selectionDelegate.value.status == SelectionStatus.uncollapsed;
    if (selecting == _selecting) return;
    _selecting = selecting;
    widget.onSelectingChanged?.call(selecting);
  }

  /// Whether [build] has given [_selectionDelegate] to a [SelectionContainer].
  bool _built = false;

  /// An area that turns from nested to outermost, or back, as a page does when
  /// another one covers it, builds its [SelectionContainer] in another place.
  /// The old container, disposed as the frame ends, takes the context from its
  /// delegate. Were that still this area's, every later selection would throw.
  void _replaceSelectionDelegate() {
    final replaced = _selectionDelegate;
    _selectionDelegate = _newSelectionDelegate();
    SchedulerBinding.instance.addPostFrameCallback((_) => replaced.dispose());
  }

  @override
  void didUpdateWidget(covariant PregoReadableSelectionArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preserveEmptyLines != widget.preserveEmptyLines) {
      _selectionDelegate.update(preserveEmptyLines: widget.preserveEmptyLines);
    }
  }

  // An area a rebuild drops, as a list's does with a row, stays registered
  // until the frame ends, after the paint, with its text already out of the
  // render tree, where the outer area's highlight cannot measure it.
  //
  // An area still out of the tree once the frame ends also leaves the
  // selection around it, such as a list's. An exception while a dropped row
  // unmounts leaves the rest of the row undisposed, and that selection would
  // measure it when it orders new text. An area that comes back in the same
  // frame, as a moved one does, stays in that selection.
  @override
  void deactivate() {
    _outer?._selectionDelegate.nested.remove(_selectionDelegate);
    _deactivated = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _deactivated) _selectionDelegate.markAreaInTree(inTree: false);
    });
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _deactivated = false;
    _selectionDelegate.markAreaInTree(inTree: true);
    _outer?._selectionDelegate.nested.add(_selectionDelegate);
  }

  /// Whether the area is out of the tree, between a deactivate and an
  /// activate or its dispose.
  bool _deactivated = false;

  @override
  void dispose() {
    _selectionDelegate.dispose();
    _focusNode
      ..removeListener(_clearWhenFocusMovesIn)
      ..dispose();
    super.dispose();
  }

  /// What the last press right-clicked, which leads the menu it opens. A
  /// long-press has none: it selects the whole link, and Copy copies that.
  List<PregoPressMenuAction> _rightClicked = const [];

  void _recordRightClick(PointerDownEvent event) => _rightClicked = event.buttons == kSecondaryButton
      ? PregoPressMenuActions.at(context: context, globalPosition: event.position)
      : const [];

  /// Escape closes the open selection toolbar, such as a right-click's, and
  /// keeps the selection. The region would close it on a [DismissIntent], which
  /// never comes where an Escape shortcut above the area takes the key first.
  KeyEventResult _closeToolbarOnEscape({required KeyEvent event}) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.escape || _toolbar.currentContext == null) {
      return KeyEventResult.ignored;
    }
    _selectionArea.currentState?.selectableRegion.hideToolbar(false);
    return KeyEventResult.handled;
  }

  /// The platform's selection toolbar.
  ///
  /// A list leaves no place for an end of the selection it has scrolled far
  /// out of view, as one in a message the selection keeps alive off screen.
  /// The platform's toolbar measures both ends and throws then, so this one
  /// anchors at the end still in view, as the handles do.
  // ignore: no_slop_linter/prefer_required_named_parameters, matches Flutter's SelectableRegionContextMenuBuilder
  Widget _contextMenu(BuildContext context, SelectableRegionState region) {
    final buttonItems = [
      for (final PregoPressMenuAction(:label, :onPressed) in _rightClicked)
        ContextMenuButtonItem(
          label: label,
          onPressed: () {
            region.hideToolbar();
            onPressed();
          },
        ),
      for (final item in region.contextMenuButtonItems)
        // Flutter's Copy drops the selection on Android but keeps it on iOS.
        if (item.type == ContextMenuButtonType.copy && defaultTargetPlatform == TargetPlatform.iOS)
          item.copyWith(
            onPressed: () {
              item.onPressed?.call();
              _clearSelection();
            },
          )
        else
          item,
    ];
    final SelectionGeometry(startSelectionPoint: start, endSelectionPoint: end) = _selectionDelegate.value;
    if (start != null && end != null) {
      return AdaptiveTextSelectionToolbar.buttonItems(
        key: _toolbar,
        buttonItems: buttonItems,
        anchors: region.contextMenuAnchors,
      );
    }
    final shown = start ?? end;
    final box = region.context.findRenderObject();
    if (shown == null || box is! RenderBox) return const SizedBox.shrink();
    return AdaptiveTextSelectionToolbar.buttonItems(
      key: _toolbar,
      buttonItems: buttonItems,
      anchors: TextSelectionToolbarAnchors.fromSelection(
        renderBox: box,
        startGlyphHeight: shown.lineHeight,
        endGlyphHeight: shown.lineHeight,
        selectionEndpoints: region.selectionEndpoints,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _built = true;
    if (_outer != null) {
      return SelectionContainer(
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
      contextMenuBuilder: _contextMenu,
      child: SelectionContainer(
        delegate: _selectionDelegate,
        child: Listener(
          onPointerDown: _recordRightClick,
          child: Actions(
            actions: _fieldActions,
            child: KeyedSubtree(key: _content, child: widget.child),
          ),
        ),
      ),
    );
    return _OuterSelectionAreaScope(
      area: this,
      child: _GesturesOnlyOnNestedAreas(
        nested: _selectionDelegate.nested,
        content: _content,
        onBlankClick: widget.page ? _clearPage : null,
        child: selectionArea,
      ),
    );
  }
}

/// Lets a text field inside the area move its caret up and down a line.
///
/// A field's vertical caret move looks for an override above it and finds the
/// [SelectableRegion]'s, which hands the move back to the field. The field's
/// action is typed for every [DirectionalCaretMovementIntent] while the
/// region's handback expects one for [ExtendSelectionVerticallyToAdjacentLineIntent]
/// alone, so the handback throws a type error and up and down do nothing
/// (flutter 3.50). Typed like the field's action, this override sits closer
/// and hands the move straight back. Nothing else in the area moves a caret,
/// and focus moving in clears the region's selection, so there is nothing for
/// the region to extend.
///
/// ponytail: works around https://github.com/flutter/flutter/issues/192844;
/// drop it once the fix (https://github.com/flutter/flutter/pull/196172) is in
/// the Flutter version we ship.
class _FieldVerticalCaretMoveAction() extends Action<DirectionalCaretMovementIntent> {
  @override
  bool get isActionEnabled => callingAction?.isActionEnabled ?? false;

  @override
  bool consumesKey(DirectionalCaretMovementIntent intent) => callingAction?.consumesKey(intent) ?? false;

  @override
  Object? invoke(DirectionalCaretMovementIntent intent) => callingAction?.invoke(intent);
}

/// A routed page's [PregoReadableSelectionArea] with [PregoReadableSelectionArea.page]
/// on, for a route's transition builder.
///
/// A page built under another one, as a navigator built with a stack of pages
/// builds it, is never laid out until it shows, and a selection cannot order
/// text that has no layout. Such a page joins no selection until the first
/// time it is [route]'s current page; [child] keeps its state across that.
///
/// A page another page covers joins no selection either. Under a nested
/// navigator, as the desktop side panel's, a page's area joins the window
/// page's, and a covered page's text, still laid out under the shown one,
/// would take a drag there.
class const PregoRouteSelectionArea({super.key, required final ModalRoute<void> route, required final Widget child})
    extends StatefulWidget {
  @override
  State<PregoRouteSelectionArea> createState() => _PregoRouteSelectionAreaState();
}

class _PregoRouteSelectionAreaState() extends State<PregoRouteSelectionArea> {
  final _child = GlobalKey();
  final _area = GlobalKey();
  var _shown = false;

  @override
  Widget build(BuildContext context) {
    final covering = widget.route.secondaryAnimation;
    if (covering == null) return _build(covered: false);
    return AnimatedBuilder(
      animation: covering,
      builder: (context, _) => _build(covered: !covering.isDismissed),
    );
  }

  Widget _build({required bool covered}) {
    _shown = _shown || widget.route.isCurrent;
    final child = KeyedSubtree(key: _child, child: widget.child);
    if (!_shown) return SelectionContainer.disabled(child: child);
    final area = PregoReadableSelectionArea(key: _area, page: true, child: child);
    return covered ? SelectionContainer.disabled(child: area) : area;
  }
}

/// What a nested area marks its box with, for [_GesturesOnlyOnNestedAreas].
const _nestedAreaMark = #nestedReadableSelectionArea;

/// While areas are nested in the outer one, lets a press reach the outer
/// area's selection gestures only where it lands on one of them, where each
/// one's own selection region used to take it. Elsewhere the press goes
/// straight to [content], so a touch scroll or swipe over the space between
/// them meets the same gestures as before they shared a selection.
///
/// A page area, one with [onBlankClick], takes a press only where it lands on
/// text the page can select, its own or a nested area's. A press anywhere
/// else, as on a toolbar or the space between rows, goes straight to
/// [content], so a window drag from a desktop toolbar meets the same gestures
/// as before the page could select. A primary click there that nothing else
/// takes calls [onBlankClick], as a click on blank space clears a native
/// app's selection.
///
/// Text in another outermost area, such as an island under a
/// [SelectionContainer.disabled], is that area's to select, never this one's.
class const _GesturesOnlyOnNestedAreas({
  /// The nested areas, live: none means the area stands alone and every
  /// press reaches its gestures.
  required final Set<_ReadableSelectionContainerDelegate> nested,
  required final GlobalKey content,
  required final VoidCallback? onBlankClick,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGesturesOnlyOnNestedAreas(nested: nested, content: content, onBlankClick: onBlankClick);

  @override
  void updateRenderObject(BuildContext context, _RenderGesturesOnlyOnNestedAreas renderObject) => renderObject
    ..nested = nested
    ..content = content
    ..onBlankClick = onBlankClick;
}

class _RenderGesturesOnlyOnNestedAreas({
  required Set<_ReadableSelectionContainerDelegate> nested,
  required GlobalKey content,
  required VoidCallback? onBlankClick,
}) extends RenderProxyBox {
  Set<_ReadableSelectionContainerDelegate> nested = nested;
  GlobalKey content = content;
  VoidCallback? onBlankClick = onBlankClick;

  /// Whether the last hit test, the one a press's events follow, left the
  /// press to [content] alone.
  bool _lastHitBlank = false;

  late final _blankClick = TapGestureRecognizer(debugOwner: this)..onTap = () => onBlankClick?.call();

  bool get _page => onBlankClick != null;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    _lastHitBlank = false;
    final box = content.currentContext?.findRenderObject();
    if ((nested.isEmpty && !_page) || box is! RenderBox || !size.contains(position)) {
      return super.hitTest(result, position: position);
    }
    // One pass over the content, as a hover's hit test on every mouse move
    // needs: the boxes between this one and the content add themselves after
    // it only when the press is the selection's.
    final before = result.path.length;
    final hit = result.addWithPaintTransform(
      transform: box.getTransformTo(this),
      position: position,
      hitTest: (result, position) => box.hitTest(result, position: position),
    );
    // Where nothing is hit, as beside a dialog, the press goes on to what lies
    // under the area, such as the dialog's barrier.
    if (!hit) return false;
    switch (_pressOn(entries: result.path.skip(before))) {
      case _Press.selects:
        for (var node = box.parent; node != null && node != this; node = node.parent) {
          if (node is RenderBox) result.add(BoxHitTestEntry(node, position));
        }
      case _Press.blank:
        _lastHitBlank = true;
      // The island's own blank click clears this page too.
      case _Press.island:
    }
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  /// What a press on [entries], deepest first, is: this area's to select when
  /// it lands on a nested area or, on a page, on text a selection reaches;
  /// another outermost area's, an island's, when it lands on that area's text
  /// or the island is a page, which clears this one on its own blank click;
  /// blank otherwise, as between a transcript's messages.
  _Press _pressOn({required Iterable<HitTestEntry> entries}) {
    var onNested = false;
    var onText = false;
    for (final entry in entries) {
      switch (entry.target) {
        case final _RenderGesturesOnlyOnNestedAreas island:
          return onNested || onText || island._page ? _Press.island : _Press.blank;
        case RenderMetaData(:final metaData) when identical(metaData, _nestedAreaMark):
          onNested = true;
        // A control's label under a [SelectionContainer.disabled] has no
        // registrar.
        case RenderParagraph(:final registrar) when registrar != null:
          onText = true;
      }
    }
    return onNested || (_page && onText) ? _Press.selects : _Press.blank;
  }

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    if (event is PointerDownEvent && _page && _lastHitBlank) _blankClick.addPointer(event);
  }

  @override
  void dispose() {
    _blankClick.dispose();
    super.dispose();
  }
}

enum _Press() {
  selects,
  blank,
  island,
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
    final firstLine = _line(rects: firstArea.selectedRectsIn(this), atTop: true);
    final lastLine = _line(rects: lastArea.selectedRectsIn(this), atTop: false);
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

/// Whether [selectable] is still in the render tree, where it can be measured.
/// A text a rebuild drops, as a streamed message's does, stays registered
/// until the frame ends, after layout and paint, with its render object
/// already out of the tree.
bool _inTree({required Selectable selectable}) => switch (selectable) {
  State(:final Element context) => context.renderObject?.attached ?? false,
  _ => true,
};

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
class _KeepingFocusNode({super.debugLabel, super.onKeyEvent}) extends FocusNode {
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

  /// Text that has joined this area but has had no layout yet.
  ///
  /// A transcript message the selection keeps alive off screen still
  /// rebuilds, as when text streams into it, but its list lays it out again
  /// only once it scrolls back. Ordering or selecting text that has no layout
  /// throws, so such text joins the selection after its first layout.
  final _unlaidOut = <Selectable>{};

  @override
  void add(Selectable selectable) {
    if (_hasLayout(selectable: selectable)) return super.add(selectable);
    if (_unlaidOut.isEmpty) SchedulerBinding.instance.addPostFrameCallback(_addLaidOut);
    _unlaidOut.add(selectable);
  }

  // A text whose text changed in this frame, as streamed text does, has its
  // selection updated only after the frame. An event that reaches it first,
  // such as a clear, finds it empty, and it leaves this area while the event
  // still iterates [selectables]. It leaves a copy of them instead, so the
  // iteration runs on.
  //
  // ponytail: drop the copy once Flutter iterates a copy itself
  // (https://github.com/flutter/flutter/pull/192529).
  @override
  void remove(Selectable selectable) {
    if (_unlaidOut.remove(selectable)) return;
    selectables = selectables.toList();
    super.remove(selectable);
  }

  void _addLaidOut(Duration _) {
    final laidOut = _unlaidOut.where((selectable) => _hasLayout(selectable: selectable)).toList();
    _unlaidOut.removeAll(laidOut);
    laidOut.forEach(super.add);
    if (_unlaidOut.isNotEmpty) SchedulerBinding.instance.addPostFrameCallback(_addLaidOut);
  }

  /// Whether [selectable]'s box is in the tree and has been laid out. Only a
  /// container's box, such as a [Text]'s, can be checked; other selectables
  /// count as laid out.
  static bool _hasLayout({required Selectable selectable}) => switch (selectable) {
    State(mounted: true, :final Element context) => switch (context.renderObject) {
      RenderBox(attached: false) || RenderBox(hasSize: false) => false,
      _ => true,
    },
    _ => true,
  };

  /// Whether this delegate's area is in the tree. Out of it, the area holds
  /// no content, so its container leaves the selection around it, and joins
  /// it again when the area comes back.
  bool _areaInTree = true;

  void markAreaInTree({required bool inTree}) {
    if (_areaInTree == inTree) return;
    _areaInTree = inTree;
    notifyListeners();
  }

  @override
  SelectionGeometry get value =>
      _areaInTree ? super.value : const SelectionGeometry(status: SelectionStatus.none, hasContent: false);

  @override
  void dispose() {
    _unlaidOut.clear();
    super.dispose();
  }

  /// A point on this area's first text, in global coordinates, or null when
  /// it has none laid out.
  Offset? get textAnchor {
    for (final selectable in selectables) {
      if (!_inTree(selectable: selectable)) continue;
      if (selectable.boundingBoxes case [final box, ...]) {
        return MatrixUtils.transformPoint(selectable.getTransformTo(null), box.center);
      }
    }
    return null;
  }

  /// The selected text's boxes in [ancestor]'s coordinates.
  List<Rect> selectedRectsIn(RenderObject ancestor) {
    final boxes = <Rect>[];
    for (final selectable in selectables) {
      final rects = selectable.value.selectionRects;
      if (rects.isEmpty || !_inTree(selectable: selectable)) continue;
      final transform = selectable.getTransformTo(ancestor);
      for (final rect in rects) {
        final box = MatrixUtils.transformRect(transform, rect);
        if (box.isFinite && !box.isEmpty) boxes.add(box);
      }
    }
    return boxes;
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

  /// Copying joins the text widgets' text in screen order, each one apart, as
  /// a scrollable between them would join it without line breaks. A nested
  /// area's text keeps its place among the rest.
  @override
  SelectedContent? getSelectedContent() => _join(parts: _selectedParts());

  /// This area's selected text widgets in screen order, with their text,
  /// including those inside containers such as scrollables and nested areas.
  List<({Selectable selectable, String text})> _selectedParts() => [
    for (final selectable in selectables) ..._partsOf(selectable: selectable),
  ];

  List<({Selectable selectable, String text})> _partsOf({required Selectable selectable}) => switch (selectable) {
    State(widget: SelectionContainer(delegate: final _ReadableSelectionContainerDelegate area)) =>
      area._selectedParts(),
    // A Text's own container, a static one around its inline widgets, copies
    // as one piece, so a soft wrap or a chip in a line adds no break. Others,
    // such as a scrollable's, split into their texts, as does any holding a
    // nested area, whose text keeps its place.
    State(widget: SelectionContainer(delegate: final MultiSelectableSelectionContainerDelegate container))
        when container is! StaticSelectionContainerDelegate || _holdsArea(container: container) =>
      [for (final child in container.selectables) ..._partsOf(selectable: child)],
    _ => [
      if (selectable.getSelectedContent() case final SelectedContent content)
        if (_selectedText(selectable: selectable, content: content) case final text?
            when text.isNotEmpty ||
                _preserveEmptyLines &&
                    (content.plainText == PregoReadableSelectionArea.emptyLineMarker || selectable.value.hasSelection))
          (selectable: selectable, text: text),
    ],
  };

  static bool _holdsArea({required MultiSelectableSelectionContainerDelegate container}) => container.selectables.any(
    (selectable) => switch (selectable) {
      State(widget: SelectionContainer(delegate: _ReadableSelectionContainerDelegate())) => true,
      State(widget: SelectionContainer(delegate: final MultiSelectableSelectionContainerDelegate inner)) => _holdsArea(
        container: inner,
      ),
      _ => false,
    },
  );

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
    if (!_inTree(selectable: selectable)) return null;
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
