import "dart:async";

import "package:flutter/gestures.dart";
import "package:material_ui/material_ui.dart";

/// Holds a grouped list's rows, or a bar's tabs, where the user saw them
/// while anything touches or scrolls the screen. The widget arranges what it
/// shows against what it showed last and reports with [noteMisgrouped]
/// whether that now differs from what it should show; once nothing has
/// touched or scrolled for [regroupAfter], [regroup] runs in a [setState] so
/// the next build arranges from scratch.
mixin RegroupHold<W extends StatefulWidget> on State<W> {
  /// How long nothing may touch or scroll before rows move to their groups.
  static const regroupAfter = Duration(seconds: 2);

  /// Whether a shown row's group is no longer its own.
  bool _misgrouped = false;

  Timer? _regroup;

  /// The pointers on the screen, which hold the rows where they are.
  final Set<int> _pointers = {};

  ValueNotifier<bool>? _scrolling;

  /// Forgets the sections last shown, so the next build regroups the rows.
  void regroup();

  /// Tells the hold whether the sections just built hold a row under another
  /// group than its own; called from build.
  void noteMisgrouped({required bool misgrouped}) {
    if (misgrouped == _misgrouped) return;
    _misgrouped = misgrouped;
    _restartRegroup();
  }

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scrolling = Scrollable.maybeOf(context)?.position.isScrollingNotifier;
    if (identical(scrolling, _scrolling)) return;
    _scrolling?.removeListener(_restartRegroup);
    _scrolling = scrolling?..addListener(_restartRegroup);
  }

  @override
  void dispose() {
    _regroup?.cancel();
    _scrolling?.removeListener(_restartRegroup);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    super.dispose();
  }

  void _onPointer(PointerEvent event) {
    switch (event) {
      case PointerDownEvent(:final pointer) || PointerPanZoomStartEvent(:final pointer):
        _pointers.add(pointer);
      case PointerUpEvent(:final pointer) ||
          PointerCancelEvent(:final pointer) ||
          PointerPanZoomEndEvent(:final pointer):
        _pointers.remove(pointer);
      case PointerMoveEvent() || PointerPanZoomUpdateEvent() || PointerSignalEvent():
        break;
      // Hovering is not touching the list.
      default:
        return;
    }
    _restartRegroup();
  }

  /// Waits [regroupAfter] from now to regroup, as long as nothing touches or
  /// scrolls meanwhile.
  void _restartRegroup() {
    _regroup?.cancel();
    _regroup = null;
    if (!_misgrouped || _pointers.isNotEmpty || (_scrolling?.value ?? false)) return;
    _regroup = Timer(regroupAfter, () => setState(regroup));
  }
}
