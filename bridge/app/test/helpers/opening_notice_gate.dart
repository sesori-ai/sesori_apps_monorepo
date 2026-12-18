import "dart:async";

import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";

/// For the fakes that stand in for SessionNoticeService: holds every notice
/// but an agent's opening one while that agent's opening notice waits. The
/// held ones check again after each send, as the real service does at the
/// session's next idle, and go out one at a time in the order they waited,
/// as on the session's lane.
class OpeningNoticeGate() {
  final List<Completer<void>> _held = [];
  Future<void> _lane = Future.value();

  /// Runs [deliver] once [sessionId]'s agent no longer waits for its opening
  /// notice, at once for that notice itself.
  Future<SessionNoticeOutcome> run({
    required SesoriAgentRepository agents,
    required String sessionId,
    required bool isOpeningNotice,
    required Future<SessionNoticeOutcome> Function() deliver,
  }) async {
    if (isOpeningNotice || !await agents.awaitsOpeningNotice(sessionId: sessionId)) return await deliver();
    do {
      final released = Completer<void>();
      _held.add(released);
      await released.future;
    } while (await agents.awaitsOpeningNotice(sessionId: sessionId));
    final previous = _lane;
    final done = Completer<void>();
    _lane = done.future;
    await previous;
    try {
      return await deliver();
    } finally {
      done.complete();
    }
  }

  /// A notice went out: the held ones check again.
  void sent() {
    final held = [..._held];
    _held.clear();
    for (final released in held) {
      released.complete();
    }
  }
}
