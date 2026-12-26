import "dart:async";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/sse_event.dart";
import "../foundation/models/feedback/feedback_prompt_config.dart";
import "../foundation/models/feedback/feedback_prompt_state.dart";
import "../logging/logging.dart";
import "../platform/lifecycle_source.dart";
import "../platform/route_source.dart";
import "../repositories/feedback_prompt_repository.dart";
import "../routing/app_routes.dart";
import "session_viewing_service.dart";

/// Decides when the rating prompt opens by itself.
///
/// A message the user sent earns its session a point when the turn it started
/// finishes cleanly while the app is in the foreground; the turn finishing is
/// the session going idle after a busy run, with no error for it within
/// [finishedTurnGrace]. Turns nobody here asked for, such as Sesori reading an
/// agent's notice, earn none. A failure the user felt in a session drops only
/// that session's points.
///
/// The prompt is due from the third day with such a turn, once the total across
/// sessions reached the configured threshold and the cooldown since the last
/// automatic showing has passed. It never covers a chat, where a result may
/// still be unread: it waits until the user leaves one for Sesori's Inbox. Then
/// the service clears every point, records the showing and emits on [prompts].
/// Answering **Yes** retires the automatic prompt for good.
///
/// Only the mobile shell calls [start]. Until then every record call is a
/// no-op, so the desktop shell, which shares the recording cubits but never
/// shows the prompt, stores nothing.
@lazySingleton
class FeedbackPromptService({
  required final ConnectionService _connectionService,
  required final LifecycleSource _lifecycleSource,
  required final FeedbackPromptRepository _repository,
  required final SessionViewingService _sessionViewingService,
  required final RouteSource _routeSource,
}) {
  static const _minimumDaysUsed = 3;

  final StreamController<void> _prompts = StreamController<void>.broadcast();

  /// Fetched once per launch, on first use.
  late final Future<FeedbackPromptConfig> _config = _repository.readConfig();

  StreamSubscription<SseEvent>? _eventsSubscription;
  StreamSubscription<void>? _sessionLeftSubscription;

  /// Serializes the read-modify-write updates of the stored progress.
  Future<void> _lastUpdate = Future<void>.value();

  /// Sessions last reported busy or retrying, whose going idle ends a turn.
  final Set<String> _busySessions = {};

  /// Sessions with a message sent from here that no finished turn answered yet.
  final Set<String> _requestedSessions = {};

  /// Sessions whose current turn failed, so it earns no point when it ends.
  /// Cleared when the session's next turn starts.
  final Set<String> _spoiledTurns = {};

  /// Sessions the user stopped. Their current turn earns no point, and because
  /// some backends report a stopped response as an error, their AI errors do
  /// not count until their next turn starts.
  final Set<String> _stoppedSessions = {};

  /// Sub-agent sessions. Their turns run inside the parent's turn, which is
  /// still going when they end, so they never earn points.
  final Set<String> _childSessions = {};

  /// How long a clean idle waits before it earns its point, because some
  /// bridges (ACP) report a turn's terminal error right after its idle.
  Duration get finishedTurnGrace => _finishedTurnGrace;
  @visibleForTesting
  set finishedTurnGrace(Duration value) => _finishedTurnGrace = value;
  Duration _finishedTurnGrace = const Duration(seconds: 1);

  /// How long the prompt waits after the user left a chat.
  @visibleForTesting
  Duration get leftChatGrace => _leftChatGrace;
  @visibleForTesting
  set leftChatGrace(Duration value) => _leftChatGrace = value;
  Duration _leftChatGrace = const Duration(seconds: 1);

  /// Clean finishes waiting out [finishedTurnGrace], by session.
  final Map<String, Timer> _pendingTurns = {};

  bool get _isStarted => _eventsSubscription != null;

  /// Emits once for each automatic showing, right after it is recorded.
  Stream<void> get prompts => _prompts.stream;

  /// Starts recording finished turns and AI errors from every session.
  void start() {
    _eventsSubscription ??= _connectionService.events.listen(_onEvent);
    _sessionLeftSubscription ??= _sessionViewingService.sessionLeft.listen((_) => unawaited(_showIfDue()));
    unawaited(_config);
  }

  /// The bridge accepted a message the user sent to [sessionId].
  void recordRequest({required String sessionId}) {
    if (!_isStarted) return;
    _requestedSessions.add(sessionId);
  }

  /// The user is stopping [sessionId]'s response; call before the stop request
  /// goes out, because its error event can arrive before the response does.
  void recordUserStop({required String sessionId}) {
    if (!_isStarted) return;
    _stoppedSessions.add(sessionId);
  }

  /// The stop recorded by [recordUserStop] was refused without changing
  /// anything, so [sessionId]'s turn keeps running and can still earn a point.
  void recordUserStopRefused({required String sessionId}) => _stoppedSessions.remove(sessionId);

  /// A failure the user felt in [sessionId]: an AI error, or a failed send or
  /// reply. Drops only that session's points; other sessions keep theirs.
  Future<void> recordFailure({required String sessionId}) {
    if (!_isStarted) return Future<void>.value();
    _pendingTurns.remove(sessionId)?.cancel();
    _spoiledTurns.add(sessionId);
    return _update(() async {
      if (await _config is FeedbackPromptDisabled) return;
      final state = await _repository.readState();
      if (state is FeedbackPromptCounting && state.pointsBySession.containsKey(sessionId)) {
        await _repository.writeState(
          state: state.copyWith(pointsBySession: {...state.pointsBySession}..remove(sessionId)),
        );
      }
    });
  }

  /// The previous launch crashed: every session's points are dropped.
  Future<void> recordCrash() => _update(() async {
    if (await _config is FeedbackPromptDisabled) return;
    final state = await _repository.readState();
    if (state is FeedbackPromptCounting && state.pointsBySession.isNotEmpty) {
      await _repository.writeState(state: state.copyWith(pointsBySession: const {}));
    }
  });

  /// The user answered **Yes** from either entry.
  Future<void> recordYes() => _update(() => _repository.writeState(state: const FeedbackPromptRetired()));

  void _onEvent(SseEvent event) {
    final data = event.data;
    if (data case SesoriSessionCreated(:final info) || SesoriSessionUpdated(:final info) when info.parentID != null) {
      _childSessions.add(info.id);
    } else if (data case SesoriSessionStatus(:final sessionID, :final status)) {
      _onSessionStatus(sessionId: sessionID, status: status);
    } else if (data case SesoriMessageUpdated(info: MessageError(kind: MessageErrorKind.stopped, :final sessionID))) {
      // A Stop from another surface ends the turn as this surface's own does.
      // The row can land just after the turn's idle, while its point still
      // waits out the grace; only a confirmed stop drops that point, so a
      // refused local stop still lets the turn earn.
      _pendingTurns.remove(sessionID)?.cancel();
      recordUserStop(sessionId: sessionID);
    } else if (data case SesoriSessionError() || SesoriMessageUpdated(info: MessageError())) {
      // A session error without a session belongs to none of the counted
      // turns, so it drops nothing.
      final sessionId = event.sessionId;
      if (sessionId == null || _stoppedSessions.contains(sessionId)) return;
      unawaited(recordFailure(sessionId: sessionId));
    }
  }

  void _onSessionStatus({required String sessionId, required SessionStatus status}) {
    switch (status) {
      case SessionStatusBusy() || SessionStatusRetry():
        if (_busySessions.add(sessionId)) {
          _spoiledTurns.remove(sessionId);
          _stoppedSessions.remove(sessionId);
        }
      case SessionStatusIdle():
        if (!_busySessions.remove(sessionId)) return;
        final spoiled = _spoiledTurns.remove(sessionId);
        final requested = _requestedSessions.remove(sessionId);
        if (!requested || spoiled || _stoppedSessions.contains(sessionId) || _childSessions.contains(sessionId)) return;
        if (_lifecycleSource.lifecycleState != LifecycleState.resumed) return;
        _pendingTurns[sessionId]?.cancel();
        _pendingTurns[sessionId] = Timer(_finishedTurnGrace, () {
          _pendingTurns.remove(sessionId);
          unawaited(_recordFinishedTurn(sessionId: sessionId));
        });
    }
  }

  Future<void> _recordFinishedTurn({required String sessionId}) => _update(() async {
    // With the switch off the stored points are frozen, neither earned nor
    // dropped, so turning it back on resumes from the progress it had.
    if (await _config is! FeedbackPromptEnabled) return;
    final state = await _repository.readState();
    if (state is! FeedbackPromptCounting) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    await _repository.writeState(
      state: state.copyWith(
        pointsBySession: {...state.pointsBySession, sessionId: (state.pointsBySession[sessionId] ?? 0) + 1},
        daysUsed: state.lastUsedOn == today ? state.daysUsed : state.daysUsed + 1,
        lastUsedOn: today,
      ),
    );
  });

  /// Whether Sesori's Inbox is in front. The chat tab shares its page, so no
  /// chat may be on screen either; every other chat has a page of its own.
  bool get _isInboxShown => _routeSource.currentRoute == AppRouteDef.sesori && !_sessionViewingService.isViewingSession;

  Future<void> _showIfDue() => _update(() async {
    final config = await _config;
    if (config is! FeedbackPromptEnabled) return;
    final state = await _repository.readState();
    if (state is! FeedbackPromptCounting) return;
    final now = DateTime.now().toUtc();
    final lastShownAt = state.lastShownAt;
    final isDue =
        state.daysUsed >= _minimumDaysUsed &&
        state.totalPoints >= config.interactionThreshold &&
        (lastShownAt == null || now.difference(lastShownAt) >= config.cooldown);
    if (!isDue) return;
    // Lets the page the user went to settle: another chat may be opening.
    await Future<void>.delayed(_leftChatGrace);
    if (!_isInboxShown || _lifecycleSource.lifecycleState != LifecycleState.resumed) return;
    // Claiming the showing in the same write that clears the points means the
    // next one needs a fresh run of finished turns and the full cooldown.
    await _repository.writeState(
      state: state.copyWith(pointsBySession: const {}, lastShownAt: now),
    );
    logi("Showing the automatic rating prompt after ${state.totalPoints} finished turns");
    if (!_prompts.isClosed) _prompts.add(null);
  });

  Future<void> _update(Future<void> Function() update) {
    if (!_isStarted) return Future<void>.value();
    return _lastUpdate = _lastUpdate.then((_) => update()).catchError((Object error, StackTrace stackTrace) {
      logw("Failed to update the automatic rating prompt progress", error, stackTrace);
    });
  }

  @disposeMethod
  Future<void> dispose() async {
    for (final timer in _pendingTurns.values) {
      timer.cancel();
    }
    _pendingTurns.clear();
    await _sessionLeftSubscription?.cancel();
    await _eventsSubscription?.cancel();
    _eventsSubscription = null;
    await _prompts.close();
  }
}
