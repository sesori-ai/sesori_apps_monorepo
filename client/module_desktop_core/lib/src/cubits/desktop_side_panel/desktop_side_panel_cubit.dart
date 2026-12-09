import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../foundation/desktop_side_panel_layout.dart";
import "../../repositories/desktop_instance_repository.dart";

/// Owns the user's layout of the panel beside Sesori's chat, independently of a
/// window too narrow to show it.
class DesktopSidePanelCubit({required final DesktopInstanceRepository repository})
    extends Cubit<DesktopSidePanelLayout> {
  static const double minWidth = 280;
  static const double maxWidth = 560;

  /// Where a panel hidden by a drag reopens, while it is hidden.
  double? _reopenWidth;
  Future<void> _writes = Future<void>.value();

  /// Whether the user has changed or committed the layout, which a restore
  /// still on its way must not overwrite.
  bool _touched = false;

  this : super(const DesktopSidePanelLayout()) {
    _writes = _restore();
  }

  Future<void> _restore() async {
    try {
      final layout = await repository.readSidePanelLayout();
      // The user can drag, toggle or pick a tab while the disk read is pending,
      // even a drag that leaves the width as it was.
      if (!isClosed && !_touched) {
        emit(layout.copyWith(width: layout.width.clamp(minWidth, maxWidth)));
      }
    } on Object catch (error, stackTrace) {
      logw("Failed to restore the desktop side panel layout", error, stackTrace);
    }
  }

  /// Drag updates are memory-only; the view commits once the gesture ends.
  void resize({required double width}) {
    _touched = true;
    emit(state.copyWith(width: width.clamp(minWidth, maxWidth)));
  }

  Future<void> toggleHidden() {
    _touched = true;
    final reopening = state.hidden;
    emit(state.copyWith(hidden: !reopening, width: reopening ? _reopenWidth ?? state.width : state.width));
    if (reopening) _reopenWidth = null;
    return saveLayout();
  }

  /// Hides at the end of a drag that squeezed the panel on the way. It keeps its
  /// squeezed width while it slides out, so nothing jumps, and reopens at
  /// [reopenWidth], the width the drag began from.
  Future<void> hideFromDrag({required double reopenWidth}) {
    _touched = true;
    _reopenWidth = reopenWidth;
    emit(state.copyWith(hidden: true));
    return saveLayout();
  }

  /// Shows [tab], revealing the panel when it is hidden.
  Future<void> selectTab({required DesktopSidePanelTab tab}) {
    if (state.tab == tab && !state.hidden) return _writes;
    _touched = true;
    final revealing = state.hidden;
    emit(state.copyWith(tab: tab, hidden: false, width: revealing ? _reopenWidth ?? state.width : state.width));
    if (revealing) _reopenWidth = null;
    return saveLayout();
  }

  /// Makes [tab] the selected one without revealing a hidden panel or changing
  /// its width, for a tab that went away on its own.
  Future<void> replaceTab({required DesktopSidePanelTab tab}) {
    if (state.tab == tab) return _writes;
    _touched = true;
    emit(state.copyWith(tab: tab));
    return saveLayout();
  }

  Future<void> saveLayout() {
    _touched = true;
    final layout = state.copyWith(width: _reopenWidth ?? state.width);
    return _writes = _writes.then((_) async {
      try {
        await repository.writeSidePanelLayout(layout: layout);
      } on Object catch (error, stackTrace) {
        logw("Failed to save the desktop side panel layout", error, stackTrace);
      }
    });
  }

  @override
  Future<void> close() async {
    await super.close();
    await _writes;
  }
}
