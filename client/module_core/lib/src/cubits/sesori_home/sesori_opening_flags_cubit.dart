import "dart:async";

import "package:bloc/bloc.dart";

import "../../repositories/sesori_opening_repository.dart";

/// Which Sesori chats' openings are done on this device, by session id, for
/// the chats read so far. A chat not in the state is not read yet.
///
/// Each chat is read once: a shell's header lays itself out by it, so it
/// should not change under the user while they stay in the app.
class SesoriOpeningFlagsCubit({required final SesoriOpeningRepository _repository}) extends Cubit<Map<String, bool>> {
  this : super(const {});

  final _reading = <String>{};

  /// Reads whether chat [sessionId]'s opening is done, unless already read or
  /// being read.
  Future<void> read({required String sessionId}) async {
    if (state.containsKey(sessionId) || !_reading.add(sessionId)) return;
    final done = await _repository.isDone(sessionId: sessionId);
    if (isClosed) return;
    emit({...state, sessionId: done});
  }
}
