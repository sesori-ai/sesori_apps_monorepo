import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../capabilities/voice/omnio_primer.dart";
import "../foundation/identity/prompt_id.dart";
import "../logging/logging.dart";
import "../platform/omnio_transport.dart";
import "../repositories/session_repository.dart";

/// How long an `ask_orchestrator` call waits for the chat to settle between
/// two events before it gives up; an Omnio session lasts at most 10 minutes.
const Duration _replyTimeout = Duration(minutes: 10);

/// How many of the chat's newest messages a settled turn is looked up in.
const int _replyLookup = 50;

/// Voice's `ask_orchestrator` (plan D17): sends a message to the Orchestrator
/// chat and finds the reply to that message alone, by its prompt id, so a
/// turn for an agent notice or a duty is never relayed.
@lazySingleton
class OmnioOrchestratorService({
  required final SessionRepository _sessionRepository,
  required final ConnectionService _connectionService,
}) {
  /// Sends [message] to the chat [sessionId]. Completes with the last
  /// Orchestrator text after it once its turn settles, or null when the turn
  /// ends without text or nothing settles within [_replyTimeout]. Throws the
  /// [ApiError] when the bridge doesn't take the message. Once [cancel]
  /// fires, as when the voice session ends, it stops listening and completes
  /// with null.
  Future<String?> ask({
    required String sessionId,
    required String message,
    required OmnioConnectCancel cancel,
  }) async {
    if (cancel.isCancelled) return null;
    final computer = _connectionService.currentComputer;
    final promptId = generatePromptId();
    // Listening before the send, so a quick turn's idle is not missed. An
    // idle ends this ask's turn once the turn has visibly started since the
    // send: the chat went busy, or the bridge echoed this ask's user message
    // (two asks can share one busy interval). An idle before either can be an
    // earlier turn's.
    final signals = StreamController<_Signal>();
    var startedSinceIdle = false;
    final subscription = _connectionService.sessionEvents(sessionId).listen((event) {
      switch (event) {
        case SesoriSessionStatus(status: SessionStatusIdle()):
          signals.add(startedSinceIdle ? _Signal.turnIdle : _Signal.idle);
          startedSinceIdle = false;
        case SesoriSessionStatus(status: SessionStatusBusy() || SessionStatusRetry()):
          startedSinceIdle = true;
        case SesoriMessageUpdated(info: MessageUser(promptId: final id)) when id == promptId:
          startedSinceIdle = true;
        case SesoriSessionPromptSettled(:final promptID) when promptID == promptId:
          signals.add(_Signal.promptSettled);
        case SesoriSessionCreated() ||
            SesoriSessionUpdated() ||
            SesoriSessionDeleted() ||
            SesoriSessionError() ||
            SesoriSessionCompacted() ||
            SesoriSessionPromptSettled() ||
            SesoriSessionPromptDefaultsChanged() ||
            SesoriSessionHistoryRefreshed() ||
            SesoriSessionStatus() ||
            SesoriCommandExecuted() ||
            SesoriSessionQueuedPrompts() ||
            SesoriSessionEditsAutoAccepted() ||
            SesoriMessageUpdated() ||
            SesoriMessageRemoved() ||
            SesoriMessagePartUpdated() ||
            SesoriMessagePartDelta() ||
            SesoriMessagePartRemoved() ||
            SesoriPermissionAsked() ||
            SesoriPermissionReplied() ||
            SesoriQuestionAsked() ||
            SesoriQuestionReplied() ||
            SesoriQuestionRejected() ||
            SesoriTodoUpdated() ||
            SesoriTuiToastShow():
          break;
      }
    });
    try {
      final sent = await cancel.race(
        future: _sessionRepository.sendMessage(
          computer: computer,
          sessionId: sessionId,
          promptId: promptId,
          text: message,
          attachments: const [],
          agent: null,
          model: null,
          variant: null,
          fastMode: false,
          command: null,
          commandSource: null,
        ),
      );
      if (sent case ErrorResponse(:final error)) throw error;
      return await cancel.race(
        future: _awaitReply(
          computer: computer,
          sessionId: sessionId,
          promptId: promptId,
          signals: signals.stream,
          cancel: cancel,
        ),
      );
    } on OmnioConnectCancelled {
      return null;
    } on TimeoutException {
      logw("Omnio voice: no Orchestrator reply within ${_replyTimeout.inMinutes} min");
      return null;
    } finally {
      await subscription.cancel();
      // Not awaited: with nobody listening, as after a refused send, a
      // single-subscription stream's close waits forever.
      unawaited(signals.close());
    }
  }

  Future<String?> _awaitReply({
    required OnlyComputer computer,
    required String sessionId,
    required String promptId,
    required Stream<_Signal> signals,
    required OmnioConnectCancel cancel,
  }) async {
    await for (final signal in signals.timeout(_replyTimeout)) {
      if (cancel.isCancelled) return null;
      switch (await _readReply(computer: computer, sessionId: sessionId, promptId: promptId, signal: signal)) {
        case _ReplyPending():
          continue;
        case _ReplySettled(:final text):
          return text;
      }
    }
    return null;
  }

  /// The reply once the turn for [promptId] has finished: after a busy and an
  /// idle, when its last Orchestrator message is complete, or when it failed.
  /// The reply is the text of that last message; a failed turn has none.
  Future<_Reply> _readReply({
    required OnlyComputer computer,
    required String sessionId,
    required String promptId,
    required _Signal signal,
  }) async {
    final response = await _sessionRepository.getMessages(
      computer: computer,
      sessionId: sessionId,
      limit: _replyLookup,
      before: null,
      storedOnly: true,
    );
    final List<MessageWithParts> messages;
    switch (response) {
      case SuccessResponse(:final data):
        messages = data.messages;
      case ErrorResponse(error: NonSuccessCodeError(:final errorCode)):
        logw("Omnio voice: reading the Orchestrator chat failed with HTTP $errorCode");
        return const _ReplyPending();
      case ErrorResponse(:final error):
        logw("Omnio voice: reading the Orchestrator chat failed", error);
        return const _ReplyPending();
    }
    final asked = messages.indexWhere(
      (message) => switch (message.info) {
        MessageUser(promptId: final id) => id == promptId,
        MessageAssistant() || MessageError() => false,
      },
    );
    if (asked < 0) return signal == _Signal.promptSettled ? const _ReplySettled(text: null) : const _ReplyPending();
    MessageWithParts? lastAgent;
    var failed = false;
    // The turn ends at the next user message. Only the agent's own messages
    // count: Sesori's and the harness's automation are not its reply.
    for (final message in messages.skip(asked + 1).takeWhile((message) => message.info is! MessageUser)) {
      switch (message.info) {
        case MessageAssistant(sender: MessageSender.agent):
          lastAgent = message;
        case MessageAssistant(sender: MessageSender.system || MessageSender.sesori):
          break;
        case MessageAssistant(sender: MessageSender.unknown):
          logw("Omnio voice: skipped a chat message from an unknown sender");
        case MessageError():
          failed = true;
        case MessageUser():
          break;
      }
    }
    if (failed) return const _ReplySettled(text: null);
    final completed = switch (lastAgent?.info) {
      MessageAssistant(:final time) => time?.completed != null,
      null || MessageUser() || MessageError() => false,
    };
    if (!completed && signal == _Signal.idle) return const _ReplyPending();
    final text = lastAgent == null ? "" : omnioMessageText(message: lastAgent);
    return _ReplySettled(text: text.isEmpty ? null : text);
  }
}

/// What made the service read the chat.
enum _Signal() {
  /// An idle before this ask's turn visibly started: maybe an earlier turn's.
  idle,

  /// An idle after a busy or this ask's user echo: its turn ended.
  turnIdle,

  /// The bridge settled this prompt.
  promptSettled,
}

sealed class const _Reply();

/// The turn has not shown up in the chat yet.
final class const _ReplyPending() extends _Reply;

/// The turn settled, with [text] as its last Orchestrator text, if any.
final class const _ReplySettled({required final String? text}) extends _Reply;
