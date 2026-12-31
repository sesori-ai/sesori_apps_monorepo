import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show buildSessionNotice;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show
        BridgeSsePermissionReplied,
        BridgeSseQuestionRejected,
        BridgeSseQuestionReplied,
        BridgeSseSessionError,
        Log,
        PluginBusyPromptHandling,
        PluginOperationException,
        PluginPromptDeferredException,
        PluginSesoriPromptReach;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/agent_outage_repository.dart";
import "../repositories/mappers/plugin_message_mapper.dart" show SesoriNoticeFrameMapper;
import "../repositories/models/harness_start_blocker.dart";
import "../repositories/models/normalized_bridge_event.dart";
import "../repositories/models/prompt_acceptance.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/models/session_quietness.dart";
import "../repositories/scheduled_task_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "../repositories/trackers/prompt_stamp.dart";
import "../server/models/left_behind_harness_exception.dart";
import "plugin_lifecycle_service.dart";
import "session_abort_service.dart";
import "session_event_dispatcher.dart";
import "session_mutation_dispatcher.dart";
import "session_operation_dispatcher.dart";
import "session_prompt_refused_exception.dart";
import "session_prompt_service.dart";

/// Sends Sesori's own messages into a session: how a request shown there
/// ended, a wake-up its agent set, or a message between Sesori and its
/// agents.
///
/// The notice is a bridge prompt marked [PromptStampNotice], so it shows as a
/// Sesori row with its summary, plus its detail when it carries one. It never stops the agent's work or cuts
/// across input the user has not given; [SessionNoticeTiming] says whether it
/// may join a running turn. While its agent is out of usage a notice waits.
/// This service keeps nothing across a bridge restart;
/// an outbox that must survive one, such as the agent messages, stores its
/// items itself and delivers them again at startup. Logs
/// carry the session id and the reason, never the notice text.
class SessionNoticeService({
  required final SessionRepository _sessions,
  required final SessionOperationDispatcher _operations,
  required final SessionPromptService _prompts,
  required final SessionEventDispatcher _events,
  required final PluginLifecycleService _plugins,
  required final ScheduledTaskRepository _tasks,
  required final SesoriAgentRepository _agents,
  required final SessionMutationDispatcher _mutations,
  required final SessionAbortService _aborts,
  required final AgentOutageRepository _outages,
}) {
  /// Per session, the deliveries whose send a harness deferred, oldest first,
  /// and every delivery that came after one: they go out in this order, the
  /// first one alone at a time, so a later notice never overtakes a deferred
  /// one (as by steering into the turn the deferred one waits out). A place
  /// holds back others for at most [_holdLimit] from its turn on
  /// ([_Place.isOverdue]). Only three do so for longer: an agent's opening
  /// notice until its harness took it, one whose harness failed, until a turn
  /// ends well or a retry reaches the agent (Sesori's own harness is also tried
  /// again by itself: [_startRetryDelays]), and one refused because of a
  /// process an earlier bridge left, until that is gone.
  final Map<String, List<_Place>> _lines = {};

  /// Per session whose allowance is used up with no known reset, when a
  /// waiting notice was last let through as a try, or the first one began to
  /// wait. In memory only: a restart begins a new [_usageTryInterval].
  final Map<String, DateTime> _lastUsageTries = {};

  final StreamController<SessionNoticeReach> _reaches = StreamController.broadcast();

  /// Each notice that reached its session's agent, and each its harness
  /// refused or has not confirmed. One that only waits for a turn is neither.
  /// After a failure, a turn that ends well also counts as reaching the agent.
  Stream<SessionNoticeReach> get noticeReaches => _reaches.stream;

  /// Sends the notice [build] makes into [sessionId] as soon as [timing]
  /// allows, skipping an archived or deleted session. Completes once it is
  /// sent, skipped or dropped; never throws.
  ///
  /// [build] runs on the session's lane right before the send, so nothing
  /// else reaches the session between it and the send; a null notice sends
  /// nothing ([SessionNoticeOutcome.nothingToSend]). [onSent], when given,
  /// runs on the lane once the send succeeded, to record what it carried. A
  /// crash between the send and [onSent] sends that notice again, so an outbox that builds
  /// from what is unrecorded delivers at least once. Such an outbox keeps
  /// what a delivery built its notice of out of its other deliveries until
  /// that one ends: a later one may go out while it is still unconfirmed.
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) => _deliver(
    sessionId: sessionId,
    timing: timing,
    build: () async => switch (await build()) {
      final notice? => SessionNoticeSend(notice: notice),
      null => const SessionNoticeNothing(),
    },
    onSent: onSent,
    onNotTaken: null,
    stored: null,
    isOpeningNotice: false,
  );

  /// [deliver] for a stored notice that must never go out twice.
  /// [onNotTaken] runs, on the lane when it can, each time the harness surely
  /// has nothing of the notice [build] made last, which then goes out again.
  ///
  /// The stream has the one outcome, and closes once the delivery is over.
  /// [SessionNoticeOutcome.unclear] comes as soon as nobody knows, ahead of
  /// the end of the turn that lost the notice. It has no errors, and the
  /// delivery goes on whether or not anyone listens.
  Stream<SessionNoticeOutcome> deliverStored({
    required String sessionId,
    required SessionNoticeTiming timing,
    required Future<SessionNotice?> Function() build,
    required Future<void> Function() onSent,
    required Future<void> Function() onNotTaken,
  }) {
    final stored = _StoredDelivery();
    unawaited(
      _deliver(
        sessionId: sessionId,
        timing: timing,
        build: () async => switch (await build()) {
          final notice? => SessionNoticeSend(notice: notice),
          null => const SessionNoticeNothing(),
        },
        onSent: onSent,
        onNotTaken: onNotTaken,
        stored: stored,
        isOpeningNotice: false,
      ).then(stored.end),
    );
    return stored.outcomes;
  }

  /// Tries every notice again whose harness failed before its agent read it,
  /// as once a harness is ready.
  void retryFailed() {
    for (final place in _lines.values.expand((line) => line).toList()) {
      if (place.retry case final retry? when !retry.isCompleted) retry.complete();
    }
  }

  /// [deliver] for a [build] that may also put the send off: a
  /// [SessionNoticeWait] runs [build] again at the session's next idle, or
  /// once its [SessionNoticeWait.atMost] passes.
  ///
  /// An agent hears who it is before anything else: while its opening notice
  /// waits, every other notice to its session waits too, and goes out after
  /// it. [isOpeningNotice] marks that opening notice, which passes, unless
  /// another delivery already has it.
  Future<SessionNoticeOutcome> deliverDraft({
    required String sessionId,
    required SessionNoticeTiming timing,
    required Future<SessionNoticeDraft> Function() build,
    required Future<void> Function()? onSent,
    required bool isOpeningNotice,
  }) => _deliver(
    sessionId: sessionId,
    timing: timing,
    build: build,
    onSent: onSent,
    onNotTaken: null,
    stored: null,
    isOpeningNotice: isOpeningNotice,
  );

  Future<SessionNoticeOutcome> _deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required Future<SessionNoticeDraft> Function() build,
    required Future<void> Function()? onSent,
    required Future<void> Function()? onNotTaken,
    required _StoredDelivery? stored,
    required bool isOpeningNotice,
  }) async {
    // Never throws: callers fire and forget it, so an error here would end
    // the bridge.
    StreamSubscription<NormalizedSourcedBridgeEvent>? subscription;
    StreamSubscription<LocalSessionMutation>? removals;
    StreamSubscription<String>? stops;
    // Created before the first check, so an idle or an answer that lands
    // between a check and the wait is not missed.
    var idle = Completer<void>();
    var answered = Completer<void>();
    // An idle ending a turn the agent replied in with no error after: the
    // harness works again.
    var cleanIdle = Completer<void>();
    // The harness reported a used-up allowance.
    var usageLimit = Completer<void>();
    // Whether the agent replied since the last error or idle. An idle uses
    // it up, so a harness that reports one turn's end twice counts it once.
    var replied = false;
    final place = _Place(
      isOpeningNotice: isOpeningNotice,
      isForAgent: _agents.isPivotSession(sessionId: sessionId),
      triesByItself: !isOpeningNotice && _agents.roleOfSession(sessionId: sessionId) == SesoriAgentRole.orchestrator,
      wake: () {
        if (!idle.isCompleted) idle.complete();
      },
    );
    try {
      final session = await _promptableSession(sessionId: sessionId);
      if (session == null) {
        Log.i("Skipped a notice for session $sessionId: it is archived, deleted or a retired agent's");
        return SessionNoticeOutcome.skippedInactive;
      }
      subscription = _events.events.listen(
        (sourced) {
          if (_isAgentReply(event: sourced.event, sessionId: sessionId)) replied = true;
          if (_isError(event: sourced.event, sessionId: sessionId)) replied = false;
          if (sourced.event case NormalizedQuotaInterruptionEvent(sessionId: final limited)
              when limited == sessionId && !usageLimit.isCompleted) {
            usageLimit.complete();
          }
          if (idleSessionIdOf(event: sourced.event) == sessionId) {
            if (!idle.isCompleted) idle.complete();
            if (replied && !cleanIdle.isCompleted) cleanIdle.complete();
            replied = false;
          }
          if (_isAnswer(event: sourced.event, sessionId: sessionId) && !answered.isCompleted) answered.complete();
        },
        // The dispatcher's own consumers report source errors; the wait simply
        // has nothing to observe for a failed event.
        onError: (Object _) {},
        onDone: () {
          // Nothing may be waiting for them yet, as while a notice is built:
          // an unheard error would end the bridge.
          for (final wait in [idle, cleanIdle]) {
            if (wait.isCompleted) continue;
            wait.future.ignore();
            wait.completeError(StateError("the bridge is shutting down"));
          }
        },
      );
      // A deleted or archived session never goes idle again: the next
      // attempt finds it gone and skips the notice.
      removals = _mutations.mutations.listen((mutation) {
        if (!mutation.removes(sessionId: sessionId)) return;
        if (!idle.isCompleted) idle.complete();
        if (!cleanIdle.isCompleted) cleanIdle.complete();
        if (!answered.isCompleted) answered.complete();
      });
      // The turn it waits for is over with its harness, whose end may never
      // be reported.
      stops = _plugins.stoppedPluginIds.listen((pluginId) {
        if (pluginId == session.pluginId && !idle.isCompleted) idle.complete();
      });
      while (true) {
        // A user's Stop never waits behind this attempt's send, which a
        // harness may hold while it steers. Watched from before the lane is
        // reserved: a Stop from then on releases the lane, nothing goes into
        // the stopping turn. A send already on its way may still be taken: its
        // answer, awaited off the lane, decides whether the notice goes out again.
        final stopped = Completer<bool>();
        final aborts = _aborts.abortStartedSessions.listen((stoppedId) {
          if (stoppedId == sessionId && !stopped.isCompleted) stopped.complete(false);
        });
        final _Attempt attempt;
        try {
          attempt = await _operations.dispatch(
            sessionId: sessionId,
            operation: SessionOperation.deliverNotice,
            body: () => _sendIfReady(
              sessionId: sessionId,
              timing: timing,
              build: build,
              onSent: onSent,
              onNotTaken: onNotTaken,
              isOpeningNotice: isOpeningNotice,
              place: place,
              stopped: stopped,
            ),
          );
        } finally {
          // A broadcast subscription stops at once; nothing to wait for.
          unawaited(aborts.cancel());
        }
        switch (attempt) {
          case _Sent():
            _reaches.add(SessionNoticeReached(sessionId: sessionId));
            return SessionNoticeOutcome.sent;
          case _Skipped():
            Log.i(
              "Skipped a notice for session $sessionId: it was archived, deleted or left by its agent while it waited",
            );
            return SessionNoticeOutcome.skippedInactive;
          case _NothingToSend():
            return SessionNoticeOutcome.nothingToSend;
          // Off the lane, first in the session's line, so no later notice
          // overtakes it while its harness may still drop it.
          case _Unconfirmed(:final notice, :final reachesAgent):
            idle = Completer<void>();
            cleanIdle = Completer<void>();
            // Before the answer: a notice that joins the line or a harness
            // that turns ready until then gives a failed one its next try too.
            place.isMaybeTaken = false;
            var retry = place.retry = Completer<void>();
            final reach = await reachesAgent;
            // Not read, it goes out again ahead of every notice after it.
            if (reach != PluginSesoriPromptReach.read) place.holdAgain();
            switch (reach) {
              case PluginSesoriPromptReach.read:
                _reaches.add(SessionNoticeReached(sessionId: sessionId));
                await _operations.dispatch(
                  sessionId: sessionId,
                  operation: SessionOperation.deliverNotice,
                  body: () => _recordSent(sessionId: sessionId, onSent: onSent),
                );
                return SessionNoticeOutcome.sent;
              case PluginSesoriPromptReach.dropped:
                await onNotTaken?.call();
                if (!isOpeningNotice) _startHoldLimit(sessionId: sessionId, place: place);
                Log.i(
                  "A Stop of session $sessionId dropped a notice its harness had taken; it tries again at the idle",
                );
                await idle.future;
              // A stored one never goes out twice. The notices behind it go
              // on, but not into the turn that lost it.
              case PluginSesoriPromptReach.uncertain when stored != null:
                Log.w("Nobody knows whether session $sessionId's agent got a notice; it is not sent again");
                stored.noteUnclear();
                await _turnEnd(sessionId: sessionId, idle: idle);
                return SessionNoticeOutcome.unclear;
              // Only once a turn the agent replied in ends without an error,
              // or once for each notice that joins the line behind it: a
              // harness that stays broken would fail it again at every idle,
              // and later notices too, so they wait without a limit.
              case PluginSesoriPromptReach.failed || PluginSesoriPromptReach.uncertain:
                if (reach == PluginSesoriPromptReach.failed) {
                  _reaches.add(
                    SessionNoticeBlocked(sessionId: sessionId, notice: notice, cause: SessionNoticeBlockCause.failed),
                  );
                  await onNotTaken?.call();
                } else {
                  // Its agent may have it, so only a later signal counts.
                  place.isMaybeTaken = true;
                  retry = place.retry = Completer<void>();
                }
                Log.i(
                  "Session $sessionId's harness failed before its agent read a notice; it waits for a turn to end "
                  "well or a later notice",
                );
                final signal = Future.any([cleanIdle.future, retry.future])..ignore();
                if (reach == PluginSesoriPromptReach.failed) {
                  if (place.triesByItself) _retryLater(sessionId: sessionId, place: place, retry: retry);
                  // Nothing signals a usage reset, which the next attempt
                  // awaits. The limit may be known by now, or another model's.
                  while (!cleanIdle.isCompleted && !retry.isCompleted) {
                    usageLimit = Completer<void>();
                    if (await _isOutOfUsage(sessionId: sessionId)) break;
                    await Future.any([signal, usageLimit.future]);
                  }
                } else {
                  await signal;
                }
                // Its one try would fail with the turn that failed it.
                if (reach == PluginSesoriPromptReach.failed) await _turnEnd(sessionId: sessionId, idle: idle);
                place.retry = null;
                place.retryTimer?.cancel();
                // The harness works, also when the notice is no longer needed.
                if (cleanIdle.isCompleted) {
                  place.failedTries = 0;
                  _reaches.add(SessionNoticeReached(sessionId: sessionId));
                }
            }
          case _Waiting(atMost: null):
            await idle.future;
          case _Waiting(:final atMost?):
            await idle.future.timeout(atMost, onTimeout: () {});
          // Once the user answers, the turn usually goes on, and a running
          // turn may take the notice without waiting for its end.
          case _AwaitingUser():
            await Future.any([idle.future, answered.future]);
        }
        idle = Completer<void>();
        cleanIdle = Completer<void>();
        answered = Completer<void>();
      }
    } on Object catch (error, stackTrace) {
      // Only the error's type: its text could hold what the notice carried.
      Log.w("Dropped a notice for session $sessionId: ${error.runtimeType}", null, stackTrace);
      return SessionNoticeOutcome.dropped;
    } finally {
      place.retryTimer?.cancel();
      _leaveLine(sessionId: sessionId, place: place);
      await subscription?.cancel();
      await removals?.cancel();
      await stops?.cancel();
    }
  }

  /// Completes [retry] once [place]'s next try is due, or its Sesori moved to
  /// another session, whose own deliveries then send what waits.
  void _retryLater({required String sessionId, required _Place place, required Completer<void> retry}) {
    final delay = _startRetryDelays.elementAtOrNull(place.failedTries++) ?? _startRetryInterval;
    place.retryTimer = Timer.periodic(_heldRecheck, (timer) {
      if (_heldRecheck * timer.tick < delay && _agents.isPivotSession(sessionId: sessionId)) return;
      timer.cancel();
      if (!retry.isCompleted) retry.complete();
    });
  }

  /// Completes at [idle] while a turn runs that has not ended since [idle]
  /// was made, and at once otherwise.
  Future<void> _turnEnd({required String sessionId, required Completer<void> idle}) async {
    if (idle.isCompleted) return;
    if (await _sessions.getSessionQuietness(sessionId: sessionId) == SessionQuietness.working) await idle.future;
  }

  /// The place that holds back every later one in [line], if any.
  static _Place? _holderOf({required List<_Place> line}) => line.where((place) => !place.isOverdue).firstOrNull;

  /// Takes [place] out of [sessionId]'s line.
  void _leaveLine({required String sessionId, required _Place place}) {
    _changeLine(sessionId: sessionId, place: place, change: (line) => line.remove(place));
    // It may join again later, with a new limit.
    place.holdAgain();
  }

  /// Lets [place] hold back later notices for at most [_holdLimit] from now,
  /// unless that already runs or is over.
  void _startHoldLimit({required String sessionId, required _Place place}) {
    if (place.isOverdue || place.holdLimit != null) return;
    place.holdLimit = Timer(_holdLimit, () => unawaited(_markOverdue(sessionId: sessionId, place: place)));
  }

  /// Runs [change] on [sessionId]'s line, and lets the next delivery in it try
  /// at once when [place] held it back until then.
  void _changeLine({
    required String sessionId,
    required _Place place,
    required void Function(List<_Place> line) change,
  }) {
    final line = _lines[sessionId];
    if (line == null) return;
    final held = identical(_holderOf(line: line), place);
    change(line);
    if (line.isEmpty) _lines.remove(sessionId);
    if (held) _holderOf(line: line)?.wake();
  }

  /// Lets later notices go ahead of [place], whatever it still waits for. Its
  /// own delivery goes on waiting: sent again now, a notice its harness took
  /// could make the agent act on it twice.
  Future<void> _markOverdue({required String sessionId, required _Place place}) async {
    _changeLine(sessionId: sessionId, place: place, change: (_) => place.isOverdue = true);
    final quietness = await _sessions.getSessionQuietness(sessionId: sessionId);
    Log.i(
      "A notice for session $sessionId has not reached its agent after ${_holdLimit.inSeconds} s "
      "(session: ${quietness.name}); later notices no longer wait for it",
    );
  }

  /// Runs on the session's lane, so no other prompt starts between the check
  /// and the send. A session that turned busy since its idle waits again.
  Future<_Attempt> _sendIfReady({
    required String sessionId,
    required SessionNoticeTiming timing,
    required Future<SessionNoticeDraft> Function() build,
    required Future<void> Function()? onSent,
    required Future<void> Function()? onNotTaken,
    required bool isOpeningNotice,
    required _Place place,
    required Completer<bool> stopped,
  }) async {
    final session = await _promptableSession(sessionId: sessionId);
    if (session == null) return const _Skipped();
    // Its agent moved to another session, as one out of usage may.
    if (place.isForAgent && !_agents.isPivotSession(sessionId: sessionId)) return const _Skipped();
    // A paused agent starts no turn, so a notice such as a pull request
    // update waits for its resume.
    // ponytail: rechecks once a minute and is lost on a bridge restart, like every wait here.
    if (await _agents.isPausedSession(sessionId: sessionId)) return const _Waiting(atMost: _heldRecheck);
    if (await _outOfUsageFor(session: session) case final left?) {
      // In line, so that what waits goes out in the order it came.
      if (!isOpeningNotice) _waitBehind(sessionId: sessionId, place: place);
      return _Waiting(atMost: left < _heldRecheck ? left : _heldRecheck);
    }
    final opening = _lines[sessionId]?.where((other) => other.isOpeningNotice).firstOrNull;
    if (isOpeningNotice) {
      // Another delivery's harness took it or put it off, and that one goes on.
      if (opening != null && !identical(opening, place)) return const _NothingToSend();
    } else if (!(opening?.isOverdue ?? false) && await _agents.awaitsOpeningNotice(sessionId: sessionId)) {
      // Every other notice waits for an agent's opening one, in the order
      // they came, unless its harness leaves that unconfirmed for too long.
      _waitBehind(sessionId: sessionId, place: place);
      return const _Waiting(atMost: _heldRecheck);
    }
    // Behind a deferred notice, in the order they came; an agent's opening
    // notice still goes first.
    final line = isOpeningNotice ? null : _lines[sessionId];
    if (line != null && line.takeWhile((ahead) => !identical(ahead, place)).any((ahead) => !ahead.isOverdue)) {
      _waitBehind(sessionId: sessionId, place: place);
      return const _Waiting(atMost: null);
    }
    if (line != null && line.contains(place)) _startHoldLimit(sessionId: sessionId, place: place);
    // Looked up here, not before the lane, so that notices reach the line in
    // the order they came whatever their timing.
    final afterTurn = switch (timing) {
      SessionNoticeTiming.afterTurn => true,
      SessionNoticeTiming.derived => (await _tasks.marksOfSessions(sessionIds: {sessionId})).containsKey(sessionId),
    };
    switch (await _sessions.getSessionQuietness(sessionId: sessionId)) {
      case SessionQuietness.awaitingUser:
        return const _AwaitingUser();
      case SessionQuietness.working
          when _plugins.busyPromptHandling(pluginId: session.pluginId) != PluginBusyPromptHandling.steer:
        return const _Waiting(atMost: null);
      case SessionQuietness.working when afterTurn:
        // The notices behind it may go into this turn, which can run for long.
        // An opening notice keeps its place: it goes before all others.
        if (!isOpeningNotice) _leaveLine(sessionId: sessionId, place: place);
        return const _Waiting(atMost: null);
      case SessionQuietness.quiet || SessionQuietness.unknown || SessionQuietness.working:
        break;
    }
    final SessionNotice notice;
    switch (await build()) {
      case SessionNoticeSend(notice: final built):
        notice = built;
      case SessionNoticeNothing():
        return const _NothingToSend();
      case SessionNoticeWait(:final atMost):
        if (!isOpeningNotice) _leaveLine(sessionId: sessionId, place: place);
        return _Waiting(atMost: atMost);
    }
    final text = buildSessionNotice(
      summary: notice.summary,
      guidance: notice.guidance,
      reference: notice.reference,
      frame: notice.detail?.toFrame(),
    );
    // A Stop that came while the notice waited for the lane or was built:
    // nothing goes into the stopping turn.
    if (stopped.isCompleted) {
      Log.i("A Stop of session $sessionId came before a notice's send; it tries again at the idle");
      await onNotTaken?.call();
      _queueBehind(sessionId: sessionId, place: place, isOpeningNotice: isOpeningNotice);
      return const _Waiting(atMost: null);
    }
    // While the allowance has no known reset, this is a try: the next waits.
    if (_lastUsageTries.containsKey(sessionId)) _lastUsageTries[sessionId] = clock.now();
    final promptId = SessionPromptService.generatePromptId();
    final Future<PromptAcceptance> send;
    // Null when a Stop overtook the send.
    final PromptAcceptance? accepted;
    try {
      send = _prompts.sendWithDefaults(
        sessionId: sessionId,
        defaults: session.promptDefaults,
        send: (settings) => _prompts.sendPromptAlreadyReserved(
          sessionId: sessionId,
          promptId: promptId,
          parts: [PromptPart.text(text: text)],
          variant: settings.variant,
          fastMode: settings.fastMode,
          agent: settings.agent,
          model: settings.model,
          command: null,
          commandSource: null,
          mark: PromptStampNotice(detail: notice.detail),
          runContext: null,
        ),
      );
      accepted = await Future.any([send, stopped.future.then((_) => null)]);
    } on PluginPromptDeferredException {
      // The harness could neither send it now nor take it into the running
      // turn, and kept nothing: it waits here for the idle, unrecorded, and
      // later notices wait behind it.
      Log.i("Session $sessionId's harness deferred a notice until its turn ends");
      await onNotTaken?.call();
      _queueBehind(sessionId: sessionId, place: place, isOpeningNotice: isOpeningNotice);
      return const _Waiting(atMost: null);
    } on Object catch (error, stackTrace) {
      final cause = error is SessionPromptRefusedException ? error.cause : null;
      if (!_sessions.mayHavePrompt(sessionId: sessionId, promptId: promptId)) {
        await onNotTaken?.call();
      } else if (onNotTaken != null) {
        final status = error is PluginOperationException ? " (status ${error.statusCode})" : "";
        // Without the error's text, which could hold what the notice carried.
        Log.w(
          "Session $sessionId's harness may have a notice whose send failed: ${error.runtimeType}$status",
          null,
          stackTrace,
        );
        _reaches.add(
          SessionNoticeBlocked(sessionId: sessionId, notice: notice, cause: SessionNoticeBlockCause.unconfirmed),
        );
        _queueBehind(sessionId: sessionId, place: place, isOpeningNotice: isOpeningNotice);
        return _Unconfirmed(notice: notice, reachesAgent: Future.value(PluginSesoriPromptReach.uncertain));
      }
      if (error is PluginOperationException &&
          error.statusCode == 503 &&
          _plugins.isStopping(pluginId: session.pluginId)) {
        Log.i("Session $sessionId's harness is stopping; a notice tries again once it stopped");
        _queueBehind(sessionId: sessionId, place: place, isOpeningNotice: isOpeningNotice);
        return const _Waiting(atMost: null);
      }
      if (place.triesByItself &&
          cause is! LeftBehindHarnessException &&
          !_sessions.mayHavePrompt(sessionId: sessionId, promptId: promptId) &&
          _mayStartLater(pluginId: session.pluginId)) {
        // Only the error's type: its text could hold what the notice carried.
        Log.w("Sesori's harness did not take a notice: ${error.runtimeType}", null, stackTrace);
        _queueBehind(sessionId: sessionId, place: place, isOpeningNotice: isOpeningNotice);
        return _Unconfirmed(notice: notice, reachesAgent: Future.value(PluginSesoriPromptReach.failed));
      }
      _reaches.add(
        SessionNoticeBlocked(
          sessionId: sessionId,
          notice: notice,
          cause: switch (cause) {
            LeftBehindHarnessException() => SessionNoticeBlockCause.oldProcess,
            _ when _sessions.mayHavePrompt(sessionId: sessionId, promptId: promptId) =>
              SessionNoticeBlockCause.unconfirmed,
            _ => SessionNoticeBlockCause.failed,
          },
        ),
      );
      if (cause is! LeftBehindHarnessException) rethrow;
      // Nobody taps Retry on a notice. Every later one would be refused too,
      // so they wait behind it without a limit. It goes out once the attempt
      // to end the process succeeds. After a failed one nothing signals the
      // end of a process this bridge did not start, so it also tries again
      // each minute, which makes a new attempt.
      Log.i("Session $sessionId's old harness process still runs; a notice tries again once it ends or in a minute");
      unawaited(
        cause.ended.then((ended) {
          if (ended) place.wake();
        }),
      );
      _queueBehind(sessionId: sessionId, place: place, isOpeningNotice: isOpeningNotice);
      place.holdAgain();
      return const _Waiting(atMost: _heldRecheck);
    }
    final Future<PluginSesoriPromptReach>? reachesAgent;
    if (accepted == null) {
      Log.i("A Stop of session $sessionId overtook a notice's send; its answer says whether to send it again");
      reachesAgent = _reachOfOvertaken(sessionId: sessionId, promptId: promptId, send: send);
    } else {
      reachesAgent = accepted.reachesAgent;
    }
    // A harness that holds the notice for the running turn can still drop
    // it unread when a Stop cancels what that turn holds, or fail before its
    // agent read it; it is recorded only once read, and sent again otherwise.
    if (reachesAgent != null) {
      _reaches.add(
        SessionNoticeBlocked(sessionId: sessionId, notice: notice, cause: SessionNoticeBlockCause.unconfirmed),
      );
      _queueBehind(sessionId: sessionId, place: place, isOpeningNotice: isOpeningNotice);
      if (isOpeningNotice) _startHoldLimit(sessionId: sessionId, place: place);
      return _Unconfirmed(notice: notice, reachesAgent: reachesAgent);
    }
    await _recordSent(sessionId: sessionId, onSent: onSent);
    return const _Sent();
  }

  /// Whether trying [pluginId]'s harness again may help. One that isn't set up
  /// or is turned off gets what waits once it is ready.
  bool _mayStartLater({required String pluginId}) => switch (_plugins.startBlocker(pluginId: pluginId)) {
    HarnessStartBlocker.failed ||
    HarnessStartBlocker.stopping ||
    HarnessStartBlocker.checking ||
    HarnessStartBlocker.setupUnknown ||
    null => true,
    HarnessStartBlocker.installing ||
    HarnessStartBlocker.notInstalled ||
    HarnessStartBlocker.outdated ||
    HarnessStartBlocker.signInRequired ||
    HarnessStartBlocker.unusable ||
    HarnessStartBlocker.turnedOff => false,
  };

  Future<bool> _isOutOfUsage({required String sessionId}) async {
    final session = await _promptableSession(sessionId: sessionId);
    return session != null && await _outOfUsageFor(session: session) != null;
  }

  /// How long notices still wait for the used-up allowance of [session]'s
  /// agent, or null when one may go now: the allowance is back, it is another
  /// model's, or a try is due.
  Future<Duration?> _outOfUsageFor({required Session session}) async {
    final usedUp = await _outages.usedUp(sessionId: session.id);
    if (usedUp == null ||
        !_sessions.modelLimitCovers(
          pluginId: session.pluginId,
          limitedModel: usedUp.limitedModel,
          modelId: session.promptDefaults?.model?.modelID,
        )) {
      _lastUsageTries.remove(session.id);
      return null;
    }
    final DateTime until;
    if (usedUp.resetAt case final resetAt?) {
      _lastUsageTries.remove(session.id);
      until = resetAt.add(_usageResetMargin);
    } else {
      until = _lastUsageTries.putIfAbsent(session.id, clock.now).add(_usageTryInterval);
    }
    final left = until.difference(clock.now());
    return left > Duration.zero ? left : null;
  }

  /// What became of a [send] a Stop overtook. One the harness took counts as
  /// read when it gives no answer on that, as without a Stop; one it did not
  /// take goes out again.
  Future<PluginSesoriPromptReach> _reachOfOvertaken({
    required String sessionId,
    required String promptId,
    required Future<PromptAcceptance> send,
  }) async {
    try {
      return await (await send).reachesAgent ?? PluginSesoriPromptReach.read;
    } on Object catch (error, stackTrace) {
      // Only the error's type: its text could hold what the notice carried.
      Log.w(
        "Session $sessionId's harness did not take a notice a Stop overtook: ${error.runtimeType}",
        null,
        stackTrace,
      );
      return _sessions.mayHavePrompt(sessionId: sessionId, promptId: promptId)
          ? PluginSesoriPromptReach.uncertain
          : PluginSesoriPromptReach.dropped;
    }
  }

  /// Runs [onSent] on the lane; a failure only means a later delivery may
  /// carry the same items again.
  Future<void> _recordSent({required String sessionId, required Future<void> Function()? onSent}) async {
    if (onSent != null) {
      try {
        await onSent();
      } on Object catch (error, stackTrace) {
        Log.w(
          "Sent a notice to session $sessionId but could not record it, so it may be sent again",
          error,
          stackTrace,
        );
      }
    }
  }

  /// Puts [place] last in [sessionId]'s line, or keeps its place there, while
  /// a notice before it holds it back. Its own limit starts at its turn.
  /// Joining gives a holder whose harness failed one more try: nothing else
  /// tells when that harness is repaired. One tried again by itself needs none.
  void _waitBehind({required String sessionId, required _Place place}) {
    final line = _lines.putIfAbsent(sessionId, () => []);
    if (!line.contains(place)) {
      final holder = _holderOf(line: line);
      line.add(place);
      if (holder == null || holder.triesByItself && !holder.isMaybeTaken) return place.holdAgain();
      if (holder.retry case final retry? when !retry.isCompleted) retry.complete();
    }
    place.holdAgain();
  }

  /// Puts [place] in [sessionId]'s line once its send could not go out: first
  /// for an agent's opening notice, otherwise last.
  void _queueBehind({required String sessionId, required _Place place, required bool isOpeningNotice}) {
    final line = _lines.putIfAbsent(sessionId, () => []);
    if (line.contains(place)) return;
    if (isOpeningNotice) {
      line.insert(0, place);
    } else {
      line.add(place);
    }
    if (!isOpeningNotice) _startHoldLimit(sessionId: sessionId, place: place);
  }

  static const _heldRecheck = Duration(minutes: 1);

  /// How long after each failed try Sesori's harness is tried again: 1, 3 and
  /// 8 minutes after the first, then every [_startRetryInterval]. No more
  /// often, as a start can cost money.
  static const _startRetryDelays = [Duration(minutes: 1), Duration(minutes: 2), Duration(minutes: 5)];
  static const _startRetryInterval = Duration(minutes: 30);

  /// How long after the reset notices still wait: a harness asked too early
  /// may name the next day's reset. Shorter than what a "Continue." waits, so
  /// that finds the turn a notice started and isn't sent too.
  static const _usageResetMargin = Duration(minutes: 1);

  static const _usageTryInterval = Duration(minutes: 30);

  /// How long a notice may hold back later ones once its turn came. A harness
  /// usually confirms one it took at the agent's next tool call. A longer tool
  /// call is harmless: the harness holds both notices then, in order.
  static const _holdLimit = Duration(minutes: 1);

  /// The session [sessionId], or null when it is deleted, archived or the
  /// session of a retired agent, which no notice may start a turn in.
  Future<Session?> _promptableSession({required String sessionId}) async {
    final session = await _sessions.getCatalogSession(sessionId: sessionId);
    if (session == null || session.time?.archived != null) return null;
    return await _agents.isRetiredSession(sessionId: sessionId) ? null : session;
  }

  /// Whether [event] carries a reply of [sessionId]'s own agent.
  static bool _isAgentReply({required NormalizedBridgeEvent event, required String sessionId}) => switch (event) {
    NormalizedMessageEvent(message: MessageAssistant(:final sessionID, :final sender)) =>
      sessionID == sessionId &&
          switch (sender) {
            MessageSender.agent => true,
            MessageSender.system || MessageSender.sesori || MessageSender.unknown => false,
          },
    NormalizedStatusEvent() ||
    NormalizedMessageEvent() ||
    NormalizedQueuedPromptsEvent() ||
    NormalizedQuotaInterruptionEvent() ||
    NormalizedOtherEvent() ||
    NormalizedTerminalHandoff() => false,
  };

  /// Whether [event] reports that [sessionId]'s turn failed.
  static bool _isError({required NormalizedBridgeEvent event, required String sessionId}) => switch (event) {
    NormalizedOtherEvent(event: BridgeSseSessionError(:final sessionID)) => sessionID == sessionId,
    NormalizedStatusEvent() ||
    NormalizedMessageEvent() ||
    NormalizedQueuedPromptsEvent() ||
    NormalizedQuotaInterruptionEvent() ||
    NormalizedOtherEvent() ||
    NormalizedTerminalHandoff() => false,
  };

  /// Whether [event] answers a permission or question in [sessionId], or in
  /// a sub-agent shown inside it.
  static bool _isAnswer({required NormalizedBridgeEvent event, required String sessionId}) => switch (event) {
    NormalizedOtherEvent(
      event: BridgeSsePermissionReplied(:final sessionID, :final displaySessionId) ||
          BridgeSseQuestionReplied(:final sessionID, :final displaySessionId) ||
          BridgeSseQuestionRejected(:final sessionID, :final displaySessionId),
    ) =>
      sessionID == sessionId || displaySessionId == sessionId,
    NormalizedStatusEvent() ||
    NormalizedMessageEvent() ||
    NormalizedQueuedPromptsEvent() ||
    NormalizedQuotaInterruptionEvent() ||
    NormalizedOtherEvent() ||
    NormalizedTerminalHandoff() => false,
  };
}

/// When a notice may reach a session whose agent is working.
enum SessionNoticeTiming() {
  /// Into the running turn on a harness that steers, after the turn
  /// otherwise. A scheduled run's session always hears it after the turn,
  /// so the turn it starts is its own and the run's final reply stays the
  /// run's.
  derived,

  /// Only once the turn has ended, on every harness, so the notice starts a
  /// turn of its own.
  afterTurn,
}

/// How a [SessionNoticeService.deliver] ended.
enum SessionNoticeOutcome() {
  sent,

  /// The session was archived or deleted, before or while the notice waited.
  skippedInactive,

  /// The delivery's build had nothing to send right before the send.
  nothingToSend,

  /// The send failed, or the bridge shut down while the notice waited.
  dropped,

  /// Only of a stored notice: nobody knows whether its agent got it, so it is
  /// never sent again.
  unclear,
}

/// Whether a notice reached the agent of [sessionId].
sealed class const SessionNoticeReach({required final String sessionId});

final class const SessionNoticeReached({required super.sessionId}) extends SessionNoticeReach;

/// The harness refused [notice], or took it without a word yet on whether the
/// agent read it.
final class const SessionNoticeBlocked({
  required super.sessionId,
  required final SessionNotice notice,

  required final SessionNoticeBlockCause cause,
}) extends SessionNoticeReach;

/// Why a notice did not reach its agent.
enum SessionNoticeBlockCause() {
  /// A harness process an earlier bridge left still runs.
  oldProcess,

  /// The harness failed, as at its start, and surely has nothing of it.
  failed,

  /// The harness may have it, but nobody knows whether the agent read it.
  unconfirmed,
}

/// What a delivery's build decided right before the send.
sealed class const SessionNoticeDraft();

/// Send [notice] now.
final class const SessionNoticeSend({required final SessionNotice notice}) extends SessionNoticeDraft;

/// Nothing to send ([SessionNoticeOutcome.nothingToSend]).
final class const SessionNoticeNothing() extends SessionNoticeDraft;

/// Not yet: build again at the session's next idle, or once [atMost] passed
/// when given.
final class const SessionNoticeWait({required final Duration? atMost}) extends SessionNoticeDraft;

sealed class const _Attempt();

final class const _Sent() extends _Attempt;

final class const _Skipped() extends _Attempt;

final class const _NothingToSend() extends _Attempt;

/// Sent, but the harness says whether the agent read it only once
/// [reachesAgent] completes.
final class const _Unconfirmed({
  required final SessionNotice notice,
  required final Future<PluginSesoriPromptReach> reachesAgent,
}) extends _Attempt;

final class const _Waiting({required final Duration? atMost}) extends _Attempt;

/// A question, permission or form waits on the user: check again once it is
/// answered or the session goes idle.
final class const _AwaitingUser() extends _Attempt;

/// What a [SessionNoticeService.deliverStored] tells of its one notice.
final class _StoredDelivery() {
  final StreamController<SessionNoticeOutcome> _outcomes = StreamController();
  bool _isUnclear = false;

  Stream<SessionNoticeOutcome> get outcomes => _outcomes.stream;

  /// Nobody knows whether the agent got the notice, which nothing changes any
  /// more, not even a shutdown before the turn ends.
  void noteUnclear() {
    _isUnclear = true;
    _outcomes.add(SessionNoticeOutcome.unclear);
  }

  void end(SessionNoticeOutcome outcome) {
    if (!_isUnclear) _outcomes.add(outcome);
    // Without a listener it never completes.
    unawaited(_outcomes.close());
  }
}

/// A delivery's place in its session's line; [wake] makes it try again now.
final class _Place({
  required final bool isOpeningNotice,

  /// Whether the session was Sesori's or an agent's when the delivery began.
  required final bool isForAgent,

  /// Whether it is Sesori's own, which is tried again by itself while its
  /// harness fails.
  required final bool triesByItself,
  required final void Function() wake,
}) {
  /// Whether [SessionNoticeService._holdLimit] has passed since its turn came,
  /// so later notices no longer wait for it.
  bool isOverdue = false;

  /// Set from its turn on, until it holds others back anew.
  Timer? holdLimit;

  /// Set from its send on: completing it makes it try again, once its harness
  /// failed, before a turn ends well.
  Completer<void>? retry;

  /// Whether its harness may have it, so that it is not tried by itself.
  bool isMaybeTaken = false;

  /// How often its harness failed since a turn last ended well.
  int failedTries = 0;

  /// Completes [retry] once the next try by itself is due.
  Timer? retryTimer;

  /// Makes later notices wait for it again, until a new limit starts.
  void holdAgain() {
    isOverdue = false;
    holdLimit?.cancel();
    holdLimit = null;
  }
}
