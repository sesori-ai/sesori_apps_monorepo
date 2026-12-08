import "dart:async";

import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";

/// How [ScriptedSessionNotices] ends each delivery.
enum ScriptedNoticeMode() {
  send,

  /// The send fails, so its onSent never runs.
  drop,

  /// The send succeeds, then the bridge stops before onSent.
  crashAfterSend,
}

/// Builds each notice on the spot and ends it as [mode] says.
class ScriptedSessionNotices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> sent = [];
  final List<SessionNoticeOutcome> outcomes = [];
  ScriptedNoticeMode mode = ScriptedNoticeMode.send;

  /// The end of the turn each notice waits for, if any; it is built and sent
  /// once this completes.
  Future<void>? turnEnds;

  /// The notices started and not yet built.
  int waiting = 0;

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    final outcome = await _deliver(sessionId: sessionId, timing: timing, build: build, onSent: onSent);
    outcomes.add(outcome);
    return outcome;
  }

  Future<SessionNoticeOutcome> _deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    if (turnEnds case final ends?) {
      waiting++;
      await ends;
      waiting--;
    }
    final notice = await build();
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    switch (mode) {
      case ScriptedNoticeMode.drop:
        return SessionNoticeOutcome.dropped;
      case ScriptedNoticeMode.crashAfterSend:
        sent.add((sessionId: sessionId, notice: notice, timing: timing));
        return SessionNoticeOutcome.sent;
      case ScriptedNoticeMode.send:
        sent.add((sessionId: sessionId, notice: notice, timing: timing));
        await onSent?.call();
        return SessionNoticeOutcome.sent;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
