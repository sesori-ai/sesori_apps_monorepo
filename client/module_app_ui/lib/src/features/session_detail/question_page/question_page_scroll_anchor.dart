import "package:flutter/rendering.dart";
import "package:flutter/scheduler.dart";
import "package:flutter/widgets.dart";
import "package:sesori_shared/sesori_shared.dart";

/// Holds the first question in view where it is on screen while [page] turns
/// into another version of itself, whatever the new version puts above it:
/// the user may be about to tap an option or be writing in a field.
class const QuestionPageScrollAnchor({
  super.key,
  required final PendingPage page,

  /// Whether the user can answer the page. One that comes back while it shows
  /// read-only at its top is not held: what is new shows there.
  required final bool isEditing,

  /// The page's questions, by id, among them those of earlier versions.
  required final Map<String, GlobalKey> questionKeys,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderSliverToBoxAdapter createRenderObject(BuildContext context) =>
      _RenderScrollAnchor(page: page, isEditing: isEditing, questionKeys: questionKeys);

  @override
  // ignore: no_slop_linter/prefer_required_named_parameters, library_private_types_in_public_api, signature is defined by the framework
  void updateRenderObject(BuildContext context, _RenderScrollAnchor renderObject) => renderObject.update(
    page: page,
    isEditing: isEditing,
    questionKeys: questionKeys,
  );
}

/// How long what a new version brings may still be unfolding.
const _holdDuration = Duration(milliseconds: 400);

class _RenderScrollAnchor({
  required var PendingPage _page,
  required var bool _isEditing,
  required var Map<String, GlobalKey> _questionKeys,
}) extends RenderSliverToBoxAdapter {
  /// Where each question began after the last layout, from the sliver's top, in
  /// page order.
  List<({String id, double top})> _places = const [];
  bool _pageChanged = false;
  bool _holdsAtTop = false;
  Duration? _heldSince;

  void update({
    required PendingPage page,
    required bool isEditing,
    required Map<String, GlobalKey> questionKeys,
  }) {
    if (page != _page) {
      _page = page;
      _pageChanged = true;
      _holdsAtTop = _isEditing && isEditing;
      markNeedsLayout();
    }
    _isEditing = isEditing;
    _questionKeys = questionKeys;
  }

  @override
  void performLayout() {
    super.performLayout();
    final before = _places;
    final places = _places = _measure();
    if (_pageChanged) {
      _pageChanged = false;
      _heldSince = _holdsAtTop || constraints.scrollOffset > 0 ? SchedulerBinding.instance.currentFrameTimeStamp : null;
    }
    final heldSince = _heldSince;
    if (heldSince == null) return;
    if (SchedulerBinding.instance.currentFrameTimeStamp - heldSince > _holdDuration) {
      _heldSince = null;
      return;
    }
    final now = {for (final (:id, :top) in places) id: top};
    for (final (index, (:id, top: was)) in before.indexed) {
      // Scrolled past: the question after it already began above the view.
      if (index + 1 < before.length && before[index + 1].top <= constraints.scrollOffset) continue;
      if (now[id] case final top?) {
        // At the top with every question still below the view, the title and
        // the introduction are what the user sees: those stay.
        if (constraints.scrollOffset == 0 && was >= constraints.remainingPaintExtent) return;
        if (top != was) geometry = SliverGeometry(scrollOffsetCorrection: top - was);
        return;
      }
    }
  }

  List<({String id, double top})> _measure() {
    final child = this.child;
    if (child == null) return const [];
    return [
      for (final section in _page.sections)
        for (final question in section.questions)
          if (_questionKeys[question.id]?.currentContext?.findRenderObject() case final RenderBox box
              when box.attached && box.hasSize)
            (id: question.id, top: box.localToGlobal(Offset.zero, ancestor: child).dy),
    ];
  }
}
