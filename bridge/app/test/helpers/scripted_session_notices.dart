import "dart:async";

import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginSesoriPromptReach;

import "opening_notice_gate.dart";

/// How [ScriptedSessionNotices] ends each delivery.
enum ScriptedNoticeMode() {
  send,

  /// The send fails, so its onSent never runs.
  drop,

  /// The session is archived, so nothing is built.
  skip,

  /// The send succeeds, then the bridge stops before onSent.
  crashAfterSend,
}

/// Builds each notice on the spot and ends it as [mode] says. Deliveries
/// run one at a time, as on a session's lane.
class ScriptedSessionNotices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> sent = [];
  final List<SessionNoticeOutcome> outcomes = [];
  ScriptedNoticeMode mode = ScriptedNoticeMode.send;

  /// How many of the next notices the harness refuses, whatever the [mode].
  int dropNext = 0;

  /// The end of the turn each notice waits for, if any; it is built and sent
  /// once this completes, like a busy recipient on a harness that hears
  /// notices only once its turn ends.
  Future<void>? turnEnds;

  /// The notices started and not yet built.
  int waiting = 0;

  /// The harness's answer on each next notice sent, as on one it took into a
  /// running turn and left unconfirmed past the limit: later notices go ahead
  /// meanwhile. A notice past the list is confirmed at once.
  final List<Future<PluginSesoriPromptReach>> reaches = [];

  Future<void> _lane = Future.value();

  /// When set, every notice waits while its agent's opening notice does,
  /// and goes out after a later send, as the real service holds them.
  SesoriAgentRepository? agents;

  final OpeningNoticeGate _openingGate = OpeningNoticeGate();

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) => _deliverOnce(
    sessionId: sessionId,
    timing: timing,
    build: build,
    onSent: onSent,
    onNotTaken: null,
    isStored: false,
  );

  @override
  Stream<SessionNoticeOutcome> deliverStored({
    required String sessionId,
    required SessionNoticeTiming timing,
    required Future<SessionNotice?> Function() build,
    required Future<void> Function() onSent,
    required Future<void> Function() onNotTaken,
  }) {
    final outcomes = StreamController<SessionNoticeOutcome>();
    unawaited(
      _deliverOnce(
        sessionId: sessionId,
        timing: timing,
        build: build,
        onSent: onSent,
        onNotTaken: onNotTaken,
        isStored: true,
      ).then((outcome) {
        outcomes.add(outcome);
        unawaited(outcomes.close());
      }),
    );
    return outcomes.stream;
  }

  @override
  void retryFailed() {}

  Future<SessionNoticeOutcome> _deliverOnce({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
    required Future<void> Function()? onNotTaken,
    required bool isStored,
  }) async {
    if (turnEnds case final ends?) {
      waiting++;
      await ends;
      waiting--;
    }
    if (agents case final agents?) {
      return await _openingGate.run(
        agents: agents,
        sessionId: sessionId,
        isOpeningNotice: false,
        deliver: () => _onLane(
          sessionId: sessionId,
          timing: timing,
          build: build,
          onSent: onSent,
          onNotTaken: onNotTaken,
          isStored: isStored,
        ),
      );
    }
    return await _onLane(
      sessionId: sessionId,
      timing: timing,
      build: build,
      onSent: onSent,
      onNotTaken: onNotTaken,
      isStored: isStored,
    );
  }

  Future<SessionNoticeOutcome> _onLane({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
    required Future<void> Function()? onNotTaken,
    required bool isStored,
  }) async {
    final previous = _lane;
    final done = Completer<void>();
    _lane = done.future;
    await previous;
    final Future<PluginSesoriPromptReach> unconfirmed;
    try {
      final reach = reaches.isEmpty ? null : reaches.removeAt(0);
      final outcome = await _deliver(
        sessionId: sessionId,
        timing: timing,
        build: build,
        onSent: reach == null ? onSent : null,
        onNotTaken: onNotTaken,
      );
      if (reach == null || outcome != SessionNoticeOutcome.sent) {
        outcomes.add(outcome);
        if (outcome == SessionNoticeOutcome.sent) _openingGate.sent();
        return outcome;
      }
      unconfirmed = reach;
    } finally {
      done.complete();
    }
    switch (await unconfirmed) {
      case PluginSesoriPromptReach.read:
        await onSent?.call();
        outcomes.add(SessionNoticeOutcome.sent);
        return SessionNoticeOutcome.sent;
      case final reach:
        if (reach == PluginSesoriPromptReach.uncertain) {
          // As the real one ends a stored notice.
          if (isStored) return SessionNoticeOutcome.unclear;
        } else {
          await onNotTaken?.call();
        }
        return await _onLane(
          sessionId: sessionId,
          timing: timing,
          build: build,
          onSent: onSent,
          onNotTaken: onNotTaken,
          isStored: isStored,
        );
    }
  }

  Future<SessionNoticeOutcome> _deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
    required Future<void> Function()? onNotTaken,
  }) async {
    if (mode == ScriptedNoticeMode.skip) return SessionNoticeOutcome.skippedInactive;
    final notice = await build();
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    if (dropNext > 0) {
      dropNext--;
      await onNotTaken?.call();
      return SessionNoticeOutcome.dropped;
    }
    switch (mode) {
      case ScriptedNoticeMode.skip:
        return SessionNoticeOutcome.skippedInactive;
      case ScriptedNoticeMode.drop:
        await onNotTaken?.call();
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
