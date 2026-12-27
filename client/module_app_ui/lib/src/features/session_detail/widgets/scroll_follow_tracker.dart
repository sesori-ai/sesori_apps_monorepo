import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/widgets.dart";

/// Which edge a scrollable should "follow" when auto-pinned.
///
/// - [min] — follows offset `0`. Matches the visual bottom of a
///   `reverse: true` ListView (newest-at-bottom chat list).
/// - [max] — follows `maxScrollExtent`. Matches the visual bottom of a
///   normal non-reversed ListView (growing output tailed from the end).
enum ScrollFollowEdge() {
  min,
  max,
}

/// Maintains the "following vs detached" state of a scrollable derived
/// from scroll and pointer events, and exposes snapshot access via
/// [following] plus `ChangeNotifier` subscription.
///
/// Owns a [ScrollController] and exposes small hooks the scrollable
/// wires to `Listener` / `NotificationListener`:
///
/// - [handlePointerSignal] — trackpad/wheel scroll. Detaches.
/// - [handlePointerPanZoomStart] — trackpad two-finger pan. Detaches.
/// - [handleScrollNotification] — drag / momentum events. Detaches on
///   user-initiated starts, reattaches on settle near the follow edge.
/// - [handleScrollMetricsNotification] — extent changes without a scroll.
///   Reattaches a list left with no scrollable range.
///
/// Design rules (enforced by deliberately small API surface):
///
/// - `_following` is the only state derived from events, and [hold] only masks it. No `_userScrollActive`
///   flag, no race-prone captures of old pixels/maxScrollExtent.
/// - The tracker never rewrites `position.pixels` except when the
///   caller explicitly asks via [animateToEdge] or [scheduleJumpToEdge].
/// - [scheduleJumpToEdge] works for both edges and is cheap to call
///   on every rebuild (coalesced to one post-frame jump per frame,
///   skipped entirely when `pixels` is already at the edge). It is
///   necessary for [ScrollFollowEdge.max] tailing to track growing
///   content, and serves as a belt-and-braces pin for
///   [ScrollFollowEdge.min] in case `reverse: true` sliver correction
///   leaves `pixels` even slightly off `0` after an append.
class ScrollFollowTracker({
  required final ScrollFollowEdge edge,
  final double _edgeTolerance = 20.0,
}) extends ChangeNotifier {
  this : scrollController = ScrollController();

  final ScrollController scrollController;

  bool _following = true;
  bool _snapScheduled = false;
  bool _detachSuppressed = false;

  /// Where [animateToEdge] is heading, while it's under way. Going back to following
  /// rebuilds the scrollable, and the pin that rebuild schedules must not cut the glide
  /// short. Content that grows meanwhile moves the edge away from this target.
  double? _glideTarget;

  /// Whether the scrollable is currently pinned to [edge].
  bool get following => _following && !_held;

  /// Whether the scrollable follows [edge] as soon as nothing holds it.
  bool get followsOnceReleased => _following;

  bool _held = false;

  /// Keeps the scrollable from following while [held], as under an open menu
  /// or a text selection. Scrolling still detaches and reattaches it, which
  /// then decides whether it follows once released.
  void hold({required bool held}) {
    final wasFollowing = following;
    _held = held;
    if (following != wasFollowing) notifyListeners();
  }

  /// Immediately enter detached mode if not already detached.
  void detach() {
    if (_detachSuppressed || !_following) return;
    _following = false;
    notifyListeners();
  }

  /// Follows again where the scrollable rests, for one that a layout change,
  /// not the user, carried back to [edge].
  void reattach() {
    if (_following) return;
    _following = true;
    notifyListeners();
  }

  /// Suppress detaching for the duration of a gesture that must not
  /// disturb follow mode — specifically the horizontal timestamp "peek",
  /// which slides rows sideways without scrolling. The scrollable still
  /// fires a spurious drag-start as it claims the pointer, so this also
  /// re-attaches if that already flipped us to detached. Subsequent
  /// [detach] calls are no-ops until [releaseDetachSuppression].
  void suppressDetach() {
    _detachSuppressed = true;
    if (!_following) {
      _following = true;
      notifyListeners();
    }
  }

  /// Lifts the [suppressDetach] guard once the peek gesture ends.
  void releaseDetachSuppression() => _detachSuppressed = false;

  /// Hook for `Listener.onPointerSignal` (trackpad two-finger scroll,
  /// mouse wheel). Detaches on any pointer scroll event.
  void handlePointerSignal({required PointerSignalEvent event}) {
    if (event is PointerScrollEvent && _following && _hasScrollableRange) {
      detach();
      // Detaching rebuilds the list, so this runs on the frame that follows.
      WidgetsBinding.instance.addPostFrameCallback((_) => _reattachIfSettled());
    }
  }

  /// Hook for `Listener.onPointerPanZoomStart` (trackpad pan-zoom).
  /// Detaches on gesture start.
  void handlePointerPanZoomStart() {
    if (_hasScrollableRange) detach();
  }

  /// Hook for `Listener.onPointerPanZoomEnd`. A pan that claimed the scrollable
  /// reattaches on its scroll end instead.
  void handlePointerPanZoomEnd() => _reattachIfSettled();

  /// Whether the attached scrollable actually has room to scroll. A list
  /// shorter than its viewport (min == max) is still draggable/wheelable via
  /// `AlwaysScrollableScrollPhysics` (used so the chat always overscrolls), but
  /// any such gesture only rubber-bands back to the edge — never leaving it —
  /// so it must not detach and flash the jump-to-latest pill. Mirrors the guard
  /// in [_isUserScrollStart] for the touch-drag path.
  bool get _hasScrollableRange {
    if (!scrollController.hasClients) return false;
    final position = scrollController.position;
    return position.maxScrollExtent > position.minScrollExtent;
  }

  /// Hook for `NotificationListener<ScrollNotification>.onNotification`.
  /// Returns `false` so the notification continues to bubble.
  bool handleScrollNotification({required ScrollNotification notification}) {
    if (notification.depth != 0) return false;

    if (_isUserScrollStart(notification: notification)) {
      detach();
    } else if (notification is ScrollEndNotification) {
      _maybeReattach(metrics: notification.metrics);
    }
    return false;
  }

  /// Hook for `NotificationListener<ScrollMetricsNotification>.onNotification`.
  /// A layout can take away a list's scrollable range without scrolling it,
  /// as when the keyboard closes and the transcript now fits the taller
  /// viewport. A detached list left with no range can't be away from the
  /// follow edge, so it follows again. Only that case: a list that still has
  /// range stays detached wherever it rests, since a held turn near the edge
  /// is detached on purpose. A list mid-scroll settles on its scroll end
  /// instead. Returns `false` so the notification continues to bubble.
  bool handleScrollMetricsNotification({required ScrollMetricsNotification notification}) {
    final metrics = notification.metrics;
    if (notification.depth != 0 || _following || metrics.maxScrollExtent > metrics.minScrollExtent) return false;
    if (scrollController.hasClients && scrollController.position.isScrollingNotifier.value) return false;
    _following = true;
    notifyListeners();
    return false;
  }

  /// Animate to [edge] and enter follow mode. Used for "Jump to latest"
  /// / "Follow output" button taps.
  Future<void> animateToEdge({
    Duration duration = const Duration(milliseconds: 180),
    Curve curve = Curves.easeOut,
  }) async {
    if (!_following) {
      _following = true;
      notifyListeners();
    }
    if (!scrollController.hasClients) return;
    final target = _edgeOffset(metrics: scrollController.position);
    _glideTarget = target;
    await scrollController.animateTo(target, duration: duration, curve: curve);
    _glideTarget = null;
    // Content that grew during the glide moved the edge it set out for.
    scheduleJumpToEdge();
  }

  /// Coalesces a single post-frame `jumpTo(edge)` while following. Safe
  /// to call on every rebuild — repeated calls within a frame collapse
  /// into one jump, so tailing a high-frequency streaming source never
  /// stacks overlapping animations. The jump is also skipped when
  /// `pixels` is already within half a pixel of the edge, so it is a
  /// no-op in the common case.
  ///
  /// Primary use is [ScrollFollowEdge.max] tailing of growing content
  /// (e.g. the reasoning modal). For [ScrollFollowEdge.min] reversed
  /// chat lists, it doubles as a belt-and-braces pin — Flutter's
  /// native sliver offset correction usually keeps `pixels` at `0` as
  /// new newest items are appended, but calling this guarantees it.
  void scheduleJumpToEdge() {
    if (!following || _snapScheduled) return;
    _snapScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _snapScheduled = false;
      if (!following || _glideTarget != null || !scrollController.hasClients) return;
      final position = scrollController.position;
      final target = _edgeOffset(metrics: position);
      if ((position.pixels - target).abs() > 0.5) {
        position.jumpTo(target);
      }
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Internal
  // ---------------------------------------------------------------------------

  bool _isUserScrollStart({required ScrollNotification notification}) {
    // A list whose content is shorter than the viewport has no scrollable
    // range, yet is draggable via `AlwaysScrollableScrollPhysics` (used so the
    // chat always overscrolls). Such a drag can only rubber-band back to the
    // follow edge — it never leaves it — so it must not flip us to detached,
    // which would briefly flash the jump-to-latest pill on a short transcript.
    final metrics = notification.metrics;
    if (metrics.maxScrollExtent <= metrics.minScrollExtent) return false;
    if (notification is ScrollStartNotification && notification.dragDetails != null) {
      return true;
    }
    if (notification is UserScrollNotification && notification.direction != ScrollDirection.idle) {
      return true;
    }
    return false;
  }

  void _maybeReattach({required ScrollMetrics metrics}) {
    // A glide that reached its target has arrived, however far the edge has moved
    // since, and [animateToEdge] pins next. One stopped short was stopped by a touch.
    if (_glideTarget case final target? when (metrics.pixels - target).abs() <= _edgeTolerance) return;
    // No scrollable range → the list can't be away from the follow edge, even
    // when a bouncing-overscroll release ends with the pixels still displaced
    // (detaching then would flash the jump-to-latest pill on a short
    // transcript). A list that lost its range while detached, as when the
    // keyboard closes and the transcript now fits, follows again. Pairs with
    // the same guard on the detach path in [_isUserScrollStart].
    final hasRange = metrics.maxScrollExtent > metrics.minScrollExtent;
    final shouldFollow = !hasRange || (metrics.pixels - _edgeOffset(metrics: metrics)).abs() <= _edgeTolerance;
    if (shouldFollow == _following) return;
    _following = shouldFollow;
    notifyListeners();
  }

  /// Pointer input that moves nothing, such as a wheel tick into the edge the
  /// list already rests at, detaches without ever producing a scroll end.
  void _reattachIfSettled() {
    if (!scrollController.hasClients) return;
    final position = scrollController.position;
    if (!position.isScrollingNotifier.value) _maybeReattach(metrics: position);
  }

  double _edgeOffset({required ScrollMetrics metrics}) {
    return switch (edge) {
      ScrollFollowEdge.min => metrics.minScrollExtent,
      ScrollFollowEdge.max => metrics.maxScrollExtent,
    };
  }
}
