import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/composer/composer_draft.dart";
import "../logging/logging.dart";
import "../repositories/composer_draft_repository.dart";
import "../repositories/models/session_abort_not_accepted_exception.dart";
import "../repositories/models/session_abort_rejected_exception.dart";
import "../repositories/session_repository.dart";
import "composer_draft_calculator.dart";
import "session_abort_service.dart";

/// Stop on an agent's page, away from its chat. The bridge gives what waits in
/// the session's queue back to the client that stops it and forgets it, so
/// this puts those messages into the chat's composer, as Stop there does.
@lazySingleton
class AgentStopService({
  required final SessionAbortService _abortService,
  required final SessionRepository _sessionRepository,
  required final ComposerDraftRepository _composerDraftRepository,
}) {
  static const ComposerDraftCalculator _draftCalculator = ComposerDraftCalculator();

  /// How long reading the queue may hold up the stop.
  static const Duration _queueReadTimeout = Duration(seconds: 5);

  /// Stops the turn of [sessionId] and its sub-agents. Throws what
  /// [SessionAbortService.abortSession] throws; only a refused stop leaves the
  /// waiting messages queued.
  Future<void> stop({required OnlyComputer computer, required String sessionId}) async {
    _composerDraftRepository.announceStop(sessionId: sessionId, running: true);
    try {
      await _stopAndReturn(computer: computer, sessionId: sessionId);
    } finally {
      _composerDraftRepository.announceStop(sessionId: sessionId, running: false);
    }
  }

  Future<void> _stopAndReturn({required OnlyComputer computer, required String sessionId}) async {
    // Read first: the bridge drops its queue as the stop lands.
    final waiting = await _waitingPrompts(sessionId: sessionId);
    try {
      await _abortService.abortSession(
        computer: computer,
        sessionId: sessionId,
        subAgents: SessionAbortSubAgentPolicy.stop,
      );
    } on SessionAbortRejectedException {
      rethrow;
    } on SessionAbortNotAcceptedException {
      rethrow;
    } on SessionAbortDescendantFailureException {
      // The session itself stopped; only a sub-agent did not.
      await _returnToComposer(sessionId: sessionId, waiting: waiting, bridgeDropped: true);
      rethrow;
    } on Object {
      // The stop may have landed: a message both queued and returned beats one lost.
      await _returnToComposer(sessionId: sessionId, waiting: waiting, bridgeDropped: false);
      rethrow;
    }
    await _returnToComposer(sessionId: sessionId, waiting: waiting, bridgeDropped: true);
  }

  /// What the user sent and the agent has not read. A failed read never keeps
  /// the agent running.
  Future<List<QueuedSessionPrompt>> _waitingPrompts({required String sessionId}) async {
    try {
      switch (await _sessionRepository.getQueuedPrompts(sessionId: sessionId).timeout(_queueReadTimeout)) {
        case SuccessResponse(:final data):
          // One sent to hand a session over is the bridge's own.
          return [
            for (final prompt in data.data)
              if (prompt.handoff == null) prompt,
          ];
        case ErrorResponse(:final error):
          logw("Could not read what waits in session $sessionId before its stop", error);
      }
    } on Object catch (error, stackTrace) {
      logw("Could not read what waits in session $sessionId before its stop", error, stackTrace);
    }
    return const [];
  }

  Future<void> _returnToComposer({
    required String sessionId,
    required List<QueuedSessionPrompt> waiting,
    required bool bridgeDropped,
  }) async {
    // Their files are gone with the chat that sent them, which only their row
    // in the chat says, so they stay there.
    final staying = {
      for (final message in _composerDraftRepository.readQueued(sessionId: sessionId))
        if (message.submission.missingAttachmentCount > 0) message.submission.promptId,
    };
    final returned = {
      for (final prompt in waiting)
        if (!staying.contains(prompt.id)) prompt.id: _draftCalculator.bridgePromptDraft(prompt: prompt),
    };
    final saved = _composerDraftRepository.saveForSession(
      sessionId: sessionId,
      draft: _draftCalculator.joinParagraphs(
        drafts: <ComposerDraft>[
          ...returned.values.nonNulls,
          _composerDraftRepository.readForSession(sessionId: sessionId),
        ],
      ),
    );
    // In the same step as the draft, so a chat opening now has either.
    _composerDraftRepository.announceReturned(
      sessionId: sessionId,
      prompts: waiting,
      bridgeDropped: bridgeDropped,
    );
    if (await saved && returned.isNotEmpty) {
      await _composerDraftRepository.removeQueued(sessionId: sessionId, promptIds: {...returned.keys});
    }
  }
}
