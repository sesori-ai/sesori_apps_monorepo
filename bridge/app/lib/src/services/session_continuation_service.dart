import "package:clock/clock.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/bridge_settings_repository.dart";
import "../repositories/models/session_continuation_record.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/models/session_readiness.dart";
import "../repositories/session_continuation_repository.dart";
import "../repositories/session_repository.dart";
import "chat_history_service.dart";
import "check_in_service.dart";
import "session_mutation_dispatcher.dart";
import "session_operation_dispatcher.dart";
import "session_prompt_service.dart";
import "session_view_service.dart";
import "waiting_answer_service.dart";

final class const SessionAutoContinuationUnavailableException() implements Exception;

/// What asks [SessionContinuationService] to act.
enum SessionContinuationTrigger() {
  /// The regular check for continuations whose reset is due.
  dueCheck,

  /// The computer's auto-continue switch changed.
  computerSwitchChanged,
}

/// Owns quota scheduling policy. Every mutation and attempted send uses the
/// existing session lane; timers and plugin-event listeners only trigger it.
class const SessionContinuationService({
  required final SessionContinuationRepository _continuations,
  required final SessionRepository _sessions,
  required final ChatHistoryService _history,
  required final SessionViewService _views,
  required final SessionOperationDispatcher _operations,
  required final SessionPromptService _prompts,
  required final SessionMutationDispatcher _mutations,
  required final BridgeSettingsRepository _settings,
  required final CheckInService _checkIns,
  required final WaitingAnswerService _waiting,
  required final Duration _resetBuffer,
  required final Duration _pauseRecheckDelay,
  required final Clock _clock,
}) {
  static const dueCheckInterval = Duration(seconds: 30);

  /// A due check right away and then every [dueCheckInterval], plus every
  /// change of the computer's switch.
  Stream<SessionContinuationTrigger> watchTriggers() => Rx.merge([
    Stream.periodic(
      dueCheckInterval,
      (_) => SessionContinuationTrigger.dueCheck,
    ).startWith(SessionContinuationTrigger.dueCheck),
    _settings.settingsChanges
        .where(
          (change) => change.previous.checkIns.autoContinueAfterQuota != change.current.checkIns.autoContinueAfterQuota,
        )
        .map((_) => SessionContinuationTrigger.computerSwitchChanged),
  ]);

  Future<void> handle({required SessionContinuationTrigger trigger}) => switch (trigger) {
    SessionContinuationTrigger.dueCheck => runDue(),
    SessionContinuationTrigger.computerSwitchChanged => publishComputerSwitchChange(),
  };

  Future<Session> setEnabled({required String sessionId, required bool enabled}) => _operations.dispatch(
    sessionId: sessionId,
    operation: SessionOperation.setAutoContinuation,
    body: () async {
      final before = await _views.get(sessionId: sessionId);
      if (before.autoContinuation?.enabled == enabled) return before;
      if (enabled && before.autoContinuation?.availability != AutoContinuationAvailability.conditional) {
        throw const SessionAutoContinuationUnavailableException();
      }
      await _continuations.setEnabledAlreadyReserved(sessionId: sessionId, enabled: enabled);
      final updated = await _views.get(sessionId: sessionId);
      _notify(session: updated);
      return updated;
    },
  );

  /// Records nothing for a harness that cannot continue, so its session shows
  /// no continuation.
  Future<void> observeQuota({
    required String sessionId,
    required String pluginId,
    required int generation,
    required String errorMessageId,
    required DateTime observedAt,
    required DateTime? resetAt,
  }) => _operations.dispatch(
    sessionId: sessionId,
    operation: SessionOperation.observeQuotaInterruption,
    body: () async {
      if (_sessions.quotaReportingAvailability(pluginId: pluginId) == AutoContinuationAvailability.unavailable) return;
      final changed = await _continuations.recordObservationForCurrentGenerationAlreadyReserved(
        sessionId: sessionId,
        pluginId: pluginId,
        generation: generation,
        errorMessageId: errorMessageId,
        observedAt: observedAt.toUtc(),
        resetAt: resetAt != null && resetAt.isAfter(observedAt) ? resetAt.toUtc() : null,
      );
      if (changed) await _publish(sessionId: sessionId);
    },
  );

  Future<void> observeSupersedingActivity({
    required String sessionId,
    required String pluginId,
    required int generation,
  }) => _operations.dispatch(
    sessionId: sessionId,
    operation: SessionOperation.cancelQuotaContinuation,
    body: () async {
      if (await _continuations.cancelForCurrentGenerationAlreadyReserved(
        sessionId: sessionId,
        pluginId: pluginId,
        generation: generation,
      )) {
        await _publish(sessionId: sessionId);
      }
    },
  );

  /// Drops a "Continue." waiting on a quota reset, as Stop and a new user
  /// message do.
  Future<void> cancelPending({required String sessionId}) => _operations.dispatch(
    sessionId: sessionId,
    operation: SessionOperation.cancelQuotaContinuation,
    body: () async {
      if (await _continuations.cancelCurrentObservationAlreadyReserved(sessionId: sessionId)) {
        await _publish(sessionId: sessionId);
      }
    },
  );

  Future<void> runDue() async {
    final now = _clock.now();
    final records = await _continuations.readAllReadyToCheck(
      resetCutoff: now.subtract(_resetBuffer),
      pausedRecheckCutoff: now,
    );
    for (final record in records) {
      if (!_continues(record: record)) continue;
      try {
        await _operations.dispatch(
          sessionId: record.sessionId,
          operation: SessionOperation.continueAfterQuota,
          body: () => _attemptAlreadyReserved(sessionId: record.sessionId),
        );
      } on Object catch (error, stackTrace) {
        Log.w("Quota continuation check failed for session ${record.sessionId}", error, stackTrace);
      }
    }
  }

  Future<void> _attemptAlreadyReserved({required String sessionId}) async {
    final now = _clock.now();
    final record = await _continuations.readReadyToCheck(
      sessionId: sessionId,
      resetCutoff: now.subtract(_resetBuffer),
      pausedRecheckCutoff: now,
    );
    if (record == null || !_continues(record: record)) return;
    final (errorMessageId, observedAt, resetAt) = switch (record.outcome) {
      SessionContinuationResetKnown(:final errorMessageId, :final observedAt, :final resetAt) ||
      SessionContinuationPaused(
        :final errorMessageId,
        :final observedAt,
        :final resetAt,
      ) => (errorMessageId, observedAt, resetAt),
      SessionContinuationNone() ||
      SessionContinuationResetUnknown() ||
      SessionContinuationConsumed() ||
      SessionContinuationSubmitted() ||
      SessionContinuationCancelled() ||
      SessionContinuationSubmissionFailed() => throw StateError("Eligible continuation has no known reset: $sessionId"),
    };
    Future<void> holdForCap() => _holdForCap(
      record: record,
      errorMessageId: errorMessageId,
      observedAt: observedAt,
      resetAt: resetAt,
    );
    // A used-up daily cap holds Sesori's sessions. Every pass checks again, so
    // a raised cap or the new day lets them go.
    if (!_checkIns.quotaContinuationHasRoom(sessionId: sessionId)) {
      await holdForCap();
      return;
    }
    Future<void> pause({required AutoContinuationPauseReason reason}) => _pause(
      record: record,
      errorMessageId: errorMessageId,
      observedAt: observedAt,
      resetAt: resetAt,
      reason: reason,
    );
    // What waits for Sesori or an agent goes on with the turn itself. Asked
    // before the session is read: one no longer waiting by now was sent, and
    // shows there.
    if (await _waiting.hasWaiting(sessionId: sessionId)) {
      await pause(reason: AutoContinuationPauseReason.queued);
      return;
    }
    final readiness = await _readiness(sessionId: sessionId);
    if (readiness != SessionReadiness.idle) {
      await pause(reason: _pauseReason(readiness: readiness));
      return;
    }
    final SessionMessagesSnapshot snapshot;
    try {
      snapshot = await _sessions.getSessionMessages(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("Quota continuation could not read history for session $sessionId", error, stackTrace);
      await pause(reason: AutoContinuationPauseReason.historyUnavailable);
      return;
    }
    final last = snapshot.messages.lastOrNull?.info;
    if (last is! MessageError || last.id != errorMessageId) {
      await _continuations.cancelCurrentObservationAlreadyReserved(sessionId: sessionId);
      await _publish(sessionId: sessionId);
      return;
    }
    final finalReadiness = await _readiness(sessionId: sessionId);
    if (finalReadiness != SessionReadiness.idle) {
      await pause(reason: _pauseReason(readiness: finalReadiness));
      return;
    }
    // The computer's switch is saved outside the session lane, so it may have
    // turned off while history was read.
    if (!_continues(record: record)) return;
    final takenAt = _clock.now();
    if (!_checkIns.allowQuotaContinuation(sessionId: sessionId)) {
      await holdForCap();
      return;
    }
    final promptId = SessionPromptService.generatePromptId();
    try {
      await _continuations.writeOutcomeAlreadyReserved(
        record: record,
        outcome: SessionContinuationOutcome.consumed(
          errorMessageId: errorMessageId,
          promptId: promptId,
          attemptedAt: _clock.now(),
        ),
      );
    } on Object {
      // Nothing was sent, so the reset stays due and the daily slot goes back.
      _checkIns.returnQuotaContinuation(sessionId: sessionId, takenAt: takenAt);
      rethrow;
    }
    try {
      await _prompts.sendWithDefaults(
        sessionId: sessionId,
        defaults: await _history.keepingStoredModel(sessionId: sessionId, imported: snapshot.promptDefaults),
        send: (settings) => _prompts.sendPromptAlreadyReserved(
          sessionId: sessionId,
          promptId: promptId,
          parts: const [PromptPart.text(text: "Continue.")],
          agent: settings.agent,
          model: settings.model,
          variant: settings.variant,
          fastMode: settings.fastMode,
          command: null,
          commandSource: null,
          mark: null,
          runContext: null,
        ),
      );
    } on Object catch (error, stackTrace) {
      Log.w("Quota continuation submission failed for session $sessionId, prompt $promptId", error, stackTrace);
      await _continuations.writeOutcomeAlreadyReserved(
        record: record,
        outcome: SessionContinuationOutcome.submissionFailed(
          errorMessageId: errorMessageId,
          reason: AutoContinuationFailureReason.submissionRejected,
        ),
      );
      await _publish(sessionId: sessionId);
      return;
    }
    // Keep acceptance separate from recording it: a failed write leaves the
    // consumed marker visible as unconfirmed and must never trigger a resend.
    try {
      await _continuations.writeOutcomeAlreadyReserved(
        record: record,
        outcome: SessionContinuationOutcome.submitted(
          errorMessageId: errorMessageId,
          promptId: promptId,
          acceptedAt: _clock.now(),
        ),
      );
    } on Object catch (error, stackTrace) {
      Log.w("Could not record accepted quota continuation for session $sessionId, prompt $promptId", error, stackTrace);
    }
    await _publish(sessionId: sessionId);
  }

  bool _continues({required SessionContinuationRecord record}) =>
      _views.continuesAfterQuota(sessionId: record.sessionId, enabled: record.enabled);

  /// Republishes Sesori's sessions after the computer's switch changes, so a
  /// card that is already showing follows it. Each one is read again on its
  /// session lane, so a continuation cancelled or finished meanwhile is never
  /// shown again.
  Future<void> publishComputerSwitchChange() async {
    for (final record in await _continuations.readAll()) {
      if (!_views.followsComputerSetting(sessionId: record.sessionId)) continue;
      try {
        await _operations.dispatch(
          sessionId: record.sessionId,
          operation: SessionOperation.continueAfterQuota,
          body: () async {
            final current = await _continuations.read(sessionId: record.sessionId);
            if (_shownWhileOn(outcome: current.outcome)) await _publish(sessionId: record.sessionId);
          },
        );
      } on Object catch (error, stackTrace) {
        Log.w("Could not republish quota continuation for session ${record.sessionId}", error, stackTrace);
      }
    }
  }

  /// Whether a card shows [outcome] only while the session continues.
  static bool _shownWhileOn({required SessionContinuationOutcome outcome}) => switch (outcome) {
    SessionContinuationResetKnown() ||
    SessionContinuationResetUnknown() ||
    SessionContinuationPaused() ||
    SessionContinuationConsumed() ||
    SessionContinuationSubmissionFailed() => true,
    SessionContinuationNone() || SessionContinuationSubmitted() || SessionContinuationCancelled() => false,
  };

  Future<SessionReadiness> _readiness({required String sessionId}) async {
    try {
      return await _sessions.getSessionReadiness(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("Quota continuation readiness unavailable for session $sessionId", error, stackTrace);
      return SessionReadiness.unavailable;
    }
  }

  /// Keeps the real reset and shows when the cap starts over as the
  /// continuation time.
  Future<void> _holdForCap({
    required SessionContinuationRecord record,
    required String errorMessageId,
    required DateTime observedAt,
    required DateTime resetAt,
  }) async {
    final heldUntil = _checkIns.capStartsOverAt();
    if (record.outcome case SessionContinuationResetKnown(heldUntil: final held) when held == heldUntil) return;
    await _continuations.writeOutcomeAlreadyReserved(
      record: record,
      outcome: SessionContinuationOutcome.resetKnown(
        errorMessageId: errorMessageId,
        observedAt: observedAt,
        resetAt: resetAt,
        heldUntil: heldUntil,
      ),
    );
    await _publish(sessionId: record.sessionId);
  }

  Future<void> _pause({
    required SessionContinuationRecord record,
    required String errorMessageId,
    required DateTime observedAt,
    required DateTime resetAt,
    required AutoContinuationPauseReason reason,
  }) async {
    await _continuations.writeOutcomeAlreadyReserved(
      record: record,
      outcome: SessionContinuationOutcome.paused(
        errorMessageId: errorMessageId,
        observedAt: observedAt,
        resetAt: resetAt,
        reason: reason,
        recheckAt: _clock.now().add(_pauseRecheckDelay),
      ),
    );
    // Moving only the private recheck deadline does not change the client view.
    if (record.outcome case SessionContinuationPaused(reason: final previous) when previous == reason) return;
    await _publish(sessionId: record.sessionId);
  }

  Future<void> _publish({required String sessionId}) async {
    try {
      _notify(session: await _views.get(sessionId: sessionId));
    } on Object catch (error, stackTrace) {
      Log.w("Could not project quota continuation for session $sessionId", error, stackTrace);
    }
  }

  void _notify({required Session session}) {
    try {
      _mutations.continuationUpdated(session: session);
    } on Object catch (error, stackTrace) {
      Log.w("Could not publish quota continuation for session ${session.id}", error, stackTrace);
    }
  }

  static AutoContinuationPauseReason _pauseReason({required SessionReadiness readiness}) => switch (readiness) {
    SessionReadiness.busy => AutoContinuationPauseReason.busy,
    SessionReadiness.retrying => AutoContinuationPauseReason.retrying,
    SessionReadiness.queued => AutoContinuationPauseReason.queued,
    SessionReadiness.awaitingInput => AutoContinuationPauseReason.awaitingInput,
    SessionReadiness.unavailable => AutoContinuationPauseReason.unavailable,
    SessionReadiness.idle || SessionReadiness.unknown => AutoContinuationPauseReason.unknown,
  };
}
