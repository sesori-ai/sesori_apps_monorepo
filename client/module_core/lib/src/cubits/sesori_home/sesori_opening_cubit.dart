import "dart:async";

import "package:bloc/bloc.dart";

import "../../repositories/sesori_opening_repository.dart";

/// Where a Sesori chat's opening stands on this device.
enum SesoriOpeningState() {
  /// Still reading whether the user has acted here before.
  unknown,

  /// The user has not acted here yet: the chat shows its opening.
  opening,

  /// The user has acted here: the chat is an ordinary chat from now on.
  done,
}

/// Whether the Sesori chat [_sessionId] shows its opening: Sesori's ring above
/// its first lines, one at a time, before the user does anything.
///
/// The user's first action ends it for good on this device, through
/// [markDone]. A chat that already holds a user message never opens either,
/// but that is read from the transcript by the view, not here.
class SesoriOpeningCubit({
  required final SesoriOpeningRepository _repository,
  required final String _sessionId,
}) extends Cubit<SesoriOpeningState> {
  this : super(SesoriOpeningState.unknown) {
    unawaited(_load());
  }

  Future<void> _load() async {
    final done = await _repository.isDone(sessionId: _sessionId);
    // An action before the read finished already ended the opening.
    if (isClosed || state == SesoriOpeningState.done) return;
    emit(done ? SesoriOpeningState.done : SesoriOpeningState.opening);
  }

  /// The user acted in the chat: sent a message or answered a card. Ends the
  /// opening at once and remembers it.
  Future<void> markDone() async {
    if (state == SesoriOpeningState.done) return;
    emit(SesoriOpeningState.done);
    await _repository.markDone(sessionId: _sessionId);
  }
}
