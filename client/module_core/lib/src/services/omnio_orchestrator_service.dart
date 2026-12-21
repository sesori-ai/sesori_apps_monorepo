import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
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
    final promptId = generatePromptId();
    // Listening before the send, so a quick turn's idle is not missed.
    // Each event says whether it is this prompt settling.
    final settled = StreamController<bool>();
    final subscription = _connectionService.sessionEvents(sessionId).listen((event) {
      switch (event) {
        case SesoriSessionStatus(status: SessionStatusIdle()):
          settled.add(false);
        case SesoriSessionPromptSettled(:final promptID) when promptID == promptId:
          settled.add(true);
        default:
          break;
      }
    });
    try {
      final sent = await _sessionRepository.sendMessage(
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
      );
      if (sent case ErrorResponse(:final error)) throw error;
      return await cancel.race(
        future: _awaitReply(sessionId: sessionId, promptId: promptId, settled: settled.stream),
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
      unawaited(settled.close());
    }
  }

  Future<String?> _awaitReply({
    required String sessionId,
    required String promptId,
    required Stream<bool> settled,
  }) async {
    await for (final promptSettled in settled.timeout(_replyTimeout)) {
      switch (await _readReply(sessionId: sessionId, promptId: promptId, promptSettled: promptSettled)) {
        case _ReplyPending():
          continue;
        case _ReplySettled(:final text):
          return text;
      }
    }
    return null;
  }

  /// The reply once the turn for [promptId] has finished. An idle can come
  /// from an earlier turn, so a turn counts as finished only when its last
  /// Orchestrator message is complete or it failed; [promptSettled] ends a
  /// prompt that never showed in the chat.
  Future<_Reply> _readReply({
    required String sessionId,
    required String promptId,
    required bool promptSettled,
  }) async {
    final response = await _sessionRepository.getMessages(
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
    if (asked < 0) return promptSettled ? const _ReplySettled(text: null) : const _ReplyPending();
    String? reply;
    var finished = promptSettled;
    // The turn ends at the next user message. Only the agent's own messages
    // count: Sesori's and the harness's automation are not its reply.
    for (final message in messages.skip(asked + 1).takeWhile((message) => message.info is! MessageUser)) {
      switch (message.info) {
        case MessageAssistant(sender: MessageSender.agent, :final time):
          finished = time?.completed != null;
          final text = omnioMessageText(message: message);
          if (text.isNotEmpty) reply = text;
        case MessageAssistant(sender: MessageSender.system || MessageSender.sesori):
          break;
        case MessageAssistant(sender: MessageSender.unknown):
          logw("Omnio voice: skipped a chat message from an unknown sender");
        case MessageError():
          finished = true;
        case MessageUser():
          break;
      }
    }
    return finished ? _ReplySettled(text: reply) : const _ReplyPending();
  }
}

sealed class const _Reply();

/// The turn has not shown up in the chat yet.
final class const _ReplyPending() extends _Reply;

/// The turn settled, with [text] as its last Orchestrator text, if any.
final class const _ReplySettled({required final String? text}) extends _Reply;
