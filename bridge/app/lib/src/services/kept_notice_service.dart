import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/kept_notice_repository.dart";
import "../repositories/models/kept_notice.dart";
import "../repositories/models/session_notice.dart";
import "session_notice_service.dart";
import "unreachable_agent_service.dart";

/// Sends notices that must reach their agent and are kept nowhere else, such
/// as the answer to a page. Each is stored until it was sent: one its harness
/// can't take now, because it is signed out, turned off or stopping, goes out
/// once that harness is ready, after a bridge restart too
/// (`SesoriDeliveryListener`).
///
/// None goes out twice. One its harness may have, but never confirmed before
/// the bridge ended or the send failed, is not sent again: Sesori is told of
/// it instead. It stays stored until then, so a restart in between tells it.
///
/// Work that a bridge restart cuts short [hold]s what its session is then to hear.
class KeptNoticeService({
  required final SessionNoticeService _notices,
  required final KeptNoticeRepository _kept,
  required final UnreachableAgentService _unreachable,
}) {
  /// The deliveries under way that hold no notice, per session and timing. A
  /// delivery is bound to none: right before its send it takes the oldest
  /// one waiting, so a refused notice still goes before the ones after it.
  final Map<_Line, int> _open = {};

  /// The deliveries that have not ended.
  final Set<_Delivery> _underWay = {};

  /// Done before the first send, so what it finds is from an earlier bridge.
  late final Future<void> _leftoversFound = _findLeftovers();

  /// Stores [notice] and starts sending it into [sessionId]. Completes once it
  /// is stored. [secretId] names the secret it can tell something about:
  /// [removeOfSecret] takes the notice too. Never throws.
  Future<void> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required KeptNoticeKind kind,
    required SessionNotice notice,
    required String? secretId,
  }) => deliverResult(
    sessionId: sessionId,
    timing: timing,
    kind: kind,
    notice: notice,
    secretId: secretId,
    held: null,
  );

  /// Keeps [notice] for [sessionId], which hears it only if this bridge ends
  /// before [deliverResult] or [dropHeld] gets the returned key: the next one
  /// sends it. Null when it could not be stored. Never throws.
  Future<String?> hold({
    required String sessionId,
    required KeptNoticeKind kind,
    required SessionNotice notice,
  }) async {
    try {
      // Else it would pass for one an earlier bridge left.
      await _leftoversFound;
      return await _kept.hold(sessionId: sessionId, kind: kind, notice: notice);
    } on Object catch (error, stackTrace) {
      _logFailure(what: "hold a ${kind.name} notice for session $sessionId", error: error, stackTrace: stackTrace);
      return null;
    }
  }

  /// Makes the held notice [key] say [notice], unless it was removed
  /// meanwhile. Never throws: it then says what it said before.
  Future<void> changeHeld({required String key, required SessionNotice notice}) async {
    try {
      await _kept.changeHeld(key: key, notice: notice);
    } on Object catch (error, stackTrace) {
      _logFailure(what: "change the held notice $key", error: error, stackTrace: stackTrace);
    }
  }

  /// Forgets the held notice [key]. Never throws.
  Future<void> dropHeld({required String key}) async {
    try {
      await _kept.dropHeld(key: key);
    } on Object catch (error, stackTrace) {
      _logFailure(what: "delete the held notice $key", error: error, stackTrace: stackTrace);
    }
  }

  /// [deliver]s [notice] in place of the [held] one, if any.
  Future<void> deliverResult({
    required String sessionId,
    required SessionNoticeTiming timing,
    required KeptNoticeKind kind,
    required SessionNotice notice,
    required String? secretId,
    required String? held,
  }) async {
    try {
      await _kept.add(
        sessionId: sessionId,
        afterTurn: timing == SessionNoticeTiming.afterTurn,
        kind: kind,
        notice: notice,
        secretId: secretId,
        replaces: held,
      );
    } on Object catch (error, stackTrace) {
      _logFailure(what: "store a ${kind.name} notice for session $sessionId", error: error, stackTrace: stackTrace);
      // Not stored, it still goes out when its harness can take it now.
      unawaited(_notices.deliver(sessionId: sessionId, timing: timing, build: () => notice, onSent: null));
      return;
    }
    await resume(sessionId: sessionId);
  }

  /// The first half of [deliver], for a caller that stores [notice] together
  /// with what it tells about, and then calls [resume]. Throws when it could
  /// not be stored.
  Future<void> store({
    required String sessionId,
    required SessionNoticeTiming timing,
    required KeptNoticeKind kind,
    required SessionNotice notice,
    required String? secretId,
  }) => _kept.add(
    sessionId: sessionId,
    afterTurn: timing == SessionNoticeTiming.afterTurn,
    kind: kind,
    notice: notice,
    secretId: secretId,
    replaces: null,
  );

  /// Sends what is stored and not under way, and tries again what a harness
  /// failed on. Never throws.
  Future<void> resumePending() async {
    _notices.retryFailed();
    try {
      await _leftoversFound;
      for (final sessionId in await _kept.sessionIds()) {
        await resume(sessionId: sessionId);
      }
    } on Object catch (error, stackTrace) {
      _logFailure(what: "read the kept notices", error: error, stackTrace: stackTrace);
    }
  }

  /// Whether a notice for [sessionId] waits or is being sent, so that one is
  /// what its agent goes on with. One whose send ended unclear doesn't count:
  /// its harness starts a turn with it, or never got it.
  Future<bool> hasPending({required String sessionId}) async =>
      // Read first: one taken for its send meanwhile is under way by then.
      (await _kept.waitingAfterTurn(sessionId: sessionId)).isNotEmpty ||
      _underWay.any((delivery) => delivery.sessionId == sessionId);

  /// Forgets what waits for [sessionId], whose agent is retired.
  Future<void> removeOfSession({required String sessionId}) => _kept.removeOfSession(sessionId: sessionId);

  /// Forgets what waits and can tell something about the secret [secretId],
  /// which is gone. Never throws.
  Future<void> removeOfSecret({required String secretId}) async {
    try {
      await _kept.removeOfSecret(secretId: secretId);
    } on Object catch (error, stackTrace) {
      _logFailure(what: "delete the kept notices of secret $secretId", error: error, stackTrace: stackTrace);
    }
  }

  /// Starts a delivery for each notice of [sessionId] that waits without one,
  /// in the order they came. Never throws.
  Future<void> resume({required String sessionId}) async {
    try {
      final waiting = await _kept.waitingAfterTurn(sessionId: sessionId);
      final open = {..._open};
      for (final afterTurn in waiting) {
        final line = (
          sessionId: sessionId,
          timing: afterTurn ? SessionNoticeTiming.afterTurn : SessionNoticeTiming.derived,
        );
        final left = open[line] ?? 0;
        if (left == 0) {
          unawaited(_send(line: line));
        } else {
          open[line] = left - 1;
        }
      }
    } on Object catch (error, stackTrace) {
      _logFailure(what: "read the kept notices of session $sessionId", error: error, stackTrace: stackTrace);
    }
  }

  Future<void> _send({required _Line line}) async {
    final (:sessionId, :timing) = line;
    final delivery = _Delivery(sessionId: sessionId);
    _underWay.add(delivery);
    _changeOpen(line: line, by: 1);
    final outcomes = _notices.deliverStored(
      sessionId: sessionId,
      timing: timing,
      build: () async {
        // Its harness may have the last one: it must not go out again.
        if (delivery.key != null) return null;
        await _leftoversFound;
        final given = await _kept.give(sessionId: sessionId, afterTurn: timing == SessionNoticeTiming.afterTurn);
        if (given == null) return null;
        delivery.key = given.key;
        _changeOpen(line: line, by: -1);
        return given.notice;
      },
      onSent: () async {
        if (delivery.key case final key?) await _kept.confirm(key: key);
      },
      onNotTaken: () => _giveBack(line: line, delivery: delivery),
    );
    SessionNoticeOutcome? ended;
    await for (final outcome in outcomes) {
      ended = outcome;
      // Told while the delivery still waits for its turn to end. It keeps the
      // key, so nothing sends or gives back that notice again.
      if (outcome != SessionNoticeOutcome.unclear) continue;
      if (delivery.key case final key?) unawaited(_endUnclear(key: key));
    }
    if (delivery.key == null) _changeOpen(line: line, by: -1);
    _underWay.remove(delivery);
    switch (ended) {
      // It may have taken the notice of a delivery that was refused.
      case SessionNoticeOutcome.sent || SessionNoticeOutcome.unclear:
        await resume(sessionId: sessionId);
      // Archived, deleted or a retired agent's: nobody is left to tell.
      case SessionNoticeOutcome.skippedInactive:
        await _forget(sessionId: sessionId);
      case SessionNoticeOutcome.nothingToSend || SessionNoticeOutcome.dropped || null:
        break;
    }
  }

  /// Lets [delivery]'s notice wait again. Its agent may have moved to another
  /// session meanwhile, whose own delivery then sends it.
  Future<void> _giveBack({required _Line line, required _Delivery delivery}) async {
    final key = delivery.key;
    if (key == null) return;
    try {
      final sessionId = await _kept.giveBack(key: key);
      delivery.key = null;
      _changeOpen(line: line, by: 1);
      if (sessionId != null && sessionId != line.sessionId) unawaited(resume(sessionId: sessionId));
    } on Object catch (error, stackTrace) {
      _logFailure(
        what: "keep a refused notice for session ${line.sessionId}",
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void _changeOpen({required _Line line, required int by}) {
    final open = (_open[line] ?? 0) + by;
    if (open == 0) {
      _open.remove(line);
    } else {
      _open[line] = open;
    }
  }

  Future<void> _findLeftovers() async {
    await _endUnclear(key: null);
    try {
      await _kept.releaseHeld();
    } on Object catch (error, stackTrace) {
      _logFailure(what: "release the held notices", error: error, stackTrace: stackTrace);
    }
  }

  /// Starts telling Sesori about the given notice [key], or about each one
  /// when null, as nobody knows whether its agent has it.
  Future<void> _endUnclear({required String? key}) async {
    try {
      for (final (:key, :sessionId, :notice) in await _kept.given(key: key)) {
        Log.w("Notice $key for session $sessionId may not have arrived, and is not sent again");
        unawaited(_tellUnclear(key: key, sessionId: sessionId, notice: notice));
      }
    } on Object catch (error, stackTrace) {
      _logFailure(what: "read the unclear notices", error: error, stackTrace: stackTrace);
    }
  }

  Future<void> _tellUnclear({
    required String key,
    required String sessionId,
    required NamedSessionNotice notice,
  }) async {
    if (!await _unreachable.tellUnclear(sessionId: sessionId, notice: notice)) return;
    try {
      await _kept.confirm(key: key);
    } on Object catch (error, stackTrace) {
      _logFailure(what: "delete the unclear notice $key", error: error, stackTrace: stackTrace);
    }
  }

  Future<void> _forget({required String sessionId}) async {
    try {
      await _kept.removeOfSession(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      _logFailure(what: "delete the kept notices of session $sessionId", error: error, stackTrace: stackTrace);
    }
  }

  static void _logFailure({required String what, required Object error, required StackTrace stackTrace}) =>
      Log.w("Could not $what: ${KeptNoticeRepository.describe(error: error)}", null, stackTrace);
}

typedef _Line = ({String sessionId, SessionNoticeTiming timing});

class _Delivery({required final String sessionId}) {
  /// The notice its harness has, or may have.
  String? key;
}
