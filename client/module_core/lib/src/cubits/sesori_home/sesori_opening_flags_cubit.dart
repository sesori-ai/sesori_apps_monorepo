import "dart:async";

import "package:bloc/bloc.dart";

import "../../repositories/sesori_opening_repository.dart";

/// Which Sesori chats' openings are done on this device, by session id, for
/// the chats read so far. A chat not in the state is not read yet.
///
/// Each chat is read once, then follows the user acting there; a chat once
/// done never reads as not done again.
class SesoriOpeningFlagsCubit({required final SesoriOpeningRepository _repository}) extends Cubit<Map<String, bool>> {
  this : super(const {}) {
    _done = _repository.doneSessions.listen((sessionId) {
      if (!(state[sessionId] ?? false)) emit({...state, sessionId: true});
    });
  }

  final _reading = <String>{};
  late final StreamSubscription<String> _done;

  /// Reads whether chat [sessionId]'s opening is done, unless already read or
  /// being read.
  Future<void> read({required String sessionId}) async {
    if (state.containsKey(sessionId) || !_reading.add(sessionId)) return;
    final done = await _repository.isDone(sessionId: sessionId);
    // The user may have acted there while it read.
    if (isClosed || (state[sessionId] ?? false)) return;
    emit({...state, sessionId: done});
  }

  @override
  Future<void> close() async {
    await _done.cancel();
    await super.close();
  }
}
