import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/models/sesori_agent.dart";
import "../repositories/models/sesori_message.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/undelivered_messages.dart";
import "../repositories/models/work_item.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_message_repository.dart";
import "../repositories/trackers/sesori_message_hold_tracker.dart";
import "session_notice_service.dart";
import "work_list_service.dart";

/// Why [SesoriMessageService] refused a call.
enum SesoriMessageRefusal() {
  /// The caller is neither an orchestrator nor an agent.
  notSesori,

  /// Only an orchestrator may do this.
  orchestratorOnly,

  /// Only an agent may do this.
  agentOnly,

  /// The caller's profile has no agent of that id.
  unknownAgent,
  textTooLong,

  /// The text holds a marker that frames a notice, which could hide part of
  /// it from the user.
  noticeMarker,
}

class const SesoriMessageRefusedException({required final SesoriMessageRefusal reason}) implements Exception {
  @override
  String toString() => "SesoriMessageRefusedException: ${reason.name}";
}

/// [SesoriMessageService.messageAgent] refused a message to [agent], which
/// [pause] holds.
class const SesoriAgentPausedException({required final SesoriAgent agent, required final SesoriAgentPause pause})
    implements Exception {
  @override
  String toString() => "SesoriAgentPausedException: ${agent.id} paused by ${pause.pausedBy.name}";
}

/// The outbox between each profile's orchestrator and its agents, behind the
/// `messages` tool group.
///
/// A message is stored first, then its notice steers into the recipient's
/// running turn where the harness can, or arrives after the turn. Each
/// notice carries every unsent message of one conversation and direction and
/// marks them sent only after the send, so delivery is at least once: a
/// dropped send stays unsent for the next delivery or [resumePending]. A
/// paused agent gets nothing until it is resumed, nor an agent whose opening
/// notice still waits. After a send, the recipient also hears the work-list
/// changes that wait for it: nothing else tells when a harness that failed to
/// start works again.
class SesoriMessageService({
  required final SesoriAgentRepository _agents,
  required final SesoriMessageRepository _messages,
  required final SessionNoticeService _notices,
  required final WorkListService _work,
  required final SesoriMessageHoldTracker _holds,
}) {
  static const int maxTextLength = 16000;

  /// The ids of the messages a delivery built its notice of and has not
  /// finished sending. Another delivery, such as one to Sesori's new session
  /// after it moved, leaves them to it, so none reaches two sessions.
  final Set<String> _sending = {};

  /// Sends [text] from the calling orchestrator to its agent [agentId], and
  /// hands over [workItem] when given: it lands on the agent's list first, so
  /// the work cannot be lost, and the message closes by naming it. Returns
  /// the agent, the item, the stored message's id and the earlier messages to
  /// the agent still undelivered. A paused agent takes no message: that refuses
  /// with [SesoriAgentPausedException] before anything is stored.
  ///
  /// The text, closing line included, is checked before anything is stored,
  /// and an invalid draft refuses with [WorkListRefusedException], so a
  /// refused call stores neither. A store failing after the item landed can
  /// leave it there for a retry to duplicate, which is accepted.
  Future<({SesoriAgent agent, WorkItem? item, String messageId, UndeliveredMessages? undelivered})> messageAgent({
    required SesoriToolCaller caller,
    required String agentId,
    required String text,
    required WorkItemDraft? workItem,
  }) async {
    final orchestrator = await _member(caller: caller);
    if (orchestrator.role != SesoriAgentRole.orchestrator) {
      throw const SesoriMessageRefusedException(reason: SesoriMessageRefusal.orchestratorOnly);
    }
    final agent = await _agents.agentById(agentId: agentId);
    if (agent == null || agent.profileId != orchestrator.profileId || agent.role != SesoriAgentRole.agent) {
      throw const SesoriMessageRefusedException(reason: SesoriMessageRefusal.unknownAgent);
    }
    if (agent.pause case final pause?) throw SesoriAgentPausedException(agent: agent, pause: pause);
    final undelivered = await undeliveredToAgent(agent: agent);
    if (workItem == null) {
      final message = await _store(
        agent: agent,
        direction: SesoriMessageDirection.toAgent,
        text: _checked(text: text),
      );
      return (agent: agent, item: null, messageId: message.id, undelivered: undelivered);
    }
    // The item's id is not known yet, so the check counts the closing line
    // without it; the few characters of the id may go past the limit.
    _checked(
      text: withHandOverLine(text: text, name: workItem.name.trim(), itemId: ""),
    );
    final item = await _work.add(owner: agent, draft: workItem);
    final message = await _store(
      agent: agent,
      direction: SesoriMessageDirection.toAgent,
      text: withHandOverLine(text: text, name: item.name, itemId: item.id),
    );
    return (agent: agent, item: item, messageId: message.id, undelivered: undelivered);
  }

  /// The messages from Sesori that [agent] should have by now but does not.
  Future<UndeliveredMessages?> undeliveredToAgent({required SesoriAgent agent}) =>
      _messages.undelivered(agentSessionId: agent.sessionId, direction: SesoriMessageDirection.toAgent);

  /// Sends [text] from the calling agent to its profile's orchestrator.
  /// Returns the agent's earlier messages to it still undelivered.
  Future<UndeliveredMessages?> messageSesori({required SesoriToolCaller caller, required String text}) async {
    final agent = await _member(caller: caller);
    if (agent.role != SesoriAgentRole.agent) {
      throw const SesoriMessageRefusedException(reason: SesoriMessageRefusal.agentOnly);
    }
    final undelivered = await _messages.undelivered(
      agentSessionId: agent.sessionId,
      direction: SesoriMessageDirection.toSesori,
    );
    await _store(
      agent: agent,
      direction: SesoriMessageDirection.toSesori,
      text: _checked(text: text),
    );
    return undelivered;
  }

  /// Sends [text], the bridge's own word on a page or To-do filed for the
  /// agent [agentId], such as that it was filed or the user's answer, to that
  /// agent as a message from Sesori. Returns the message's id, or null with
  /// nothing sent when the agent is no longer an active agent of [profileId], such as one that moved or
  /// retired.
  Future<String?> relayToAgent({required String profileId, required String agentId, required String text}) async {
    final agent = (await _agents.membersOfProfile(
      profileId: profileId,
    )).where((member) => member.id == agentId && member.role == SesoriAgentRole.agent).firstOrNull;
    if (agent == null) return null;
    // Bridge text, so the limits on what Sesori writes do not apply, but it
    // quotes the user and Sesori, so a notice marker in it loses its brackets
    // and cannot break the frame.
    final unframed = containsSessionNoticeMarker(text: text) ? text.replaceAll("[", "(").replaceAll("]", ")") : text;
    final message = await _messages.add(
      agentSessionId: agent.sessionId,
      direction: SesoriMessageDirection.toAgent,
      text: unframed,
    );
    unawaited(_deliver(agent: agent, direction: SesoriMessageDirection.toAgent));
    return message.id;
  }

  /// Whether the message [messageId] still waits to reach its recipient.
  Future<bool> isWaiting({required String messageId}) async => switch (await _messages.messageById(
    messageId: messageId,
  )) {
    SesoriMessage(sentAt: null) => true,
    SesoriMessage() || null => false,
  };

  /// Delivers what waits in the outbox: the conversation of [agentId] when
  /// given, such as an agent just resumed or whose Sesori just moved,
  /// otherwise every conversation, as at startup. Completes once each
  /// delivery ends; never throws.
  Future<void> resumePending({required String? agentId}) async {
    try {
      final deliveries = <Future<void>>[];
      if (agentId != null) {
        final agent = await _agents.agentById(agentId: agentId);
        if (agent == null || agent.role != SesoriAgentRole.agent) return;
        for (final direction in SesoriMessageDirection.values) {
          deliveries.add(_deliver(agent: agent, direction: direction));
        }
      } else {
        for (final MapEntry(key: sessionId, value: directions)
            in (await _messages.unsentDirectionsBySession()).entries) {
          final agent = await _agents.agentForSession(sessionId: sessionId);
          if (agent == null) continue;
          for (final direction in directions) {
            deliveries.add(_deliver(agent: agent, direction: direction));
          }
        }
      }
      await Future.wait(deliveries);
    } on Object catch (error, stackTrace) {
      Log.w(
        "Could not resume the waiting Sesori messages${agentId == null ? "" : " of agent $agentId"}",
        error,
        stackTrace,
      );
    }
  }

  /// [text] trimmed, once it fits the limits on what a member writes.
  String _checked({required String text}) {
    final trimmed = text.trim();
    if (trimmed.length > maxTextLength) {
      throw const SesoriMessageRefusedException(reason: SesoriMessageRefusal.textTooLong);
    }
    if (containsSessionNoticeMarker(text: trimmed)) {
      throw const SesoriMessageRefusedException(reason: SesoriMessageRefusal.noticeMarker);
    }
    return trimmed;
  }

  /// Stores [text], already checked, and starts delivering it.
  Future<SesoriMessage> _store({
    required SesoriAgent agent,
    required SesoriMessageDirection direction,
    required String text,
  }) async {
    final message = await _messages.add(agentSessionId: agent.sessionId, direction: direction, text: text);
    // The notice may wait for the recipient's turn to end; the caller's
    // tool call does not.
    unawaited(_deliver(agent: agent, direction: direction));
    return message;
  }

  /// Sends one notice with every unsent message of [agent]'s conversation
  /// going [direction], once the recipient can hear it.
  Future<void> _deliver({required SesoriAgent agent, required SesoriMessageDirection direction}) async {
    try {
      await _deliverOrThrow(agent: agent, direction: direction);
    } on Object catch (error, stackTrace) {
      Log.w("Could not deliver the messages ${direction.name} of agent ${agent.id}", error, stackTrace);
    }
  }

  Future<void> _deliverOrThrow({required SesoriAgent agent, required SesoriMessageDirection direction}) async {
    final SesoriAgent recipient;
    switch (direction) {
      case SesoriMessageDirection.toAgent:
        recipient = agent;
      case SesoriMessageDirection.toSesori:
        final orchestrator = await _agents.orchestratorOf(profileId: agent.profileId);
        if (orchestrator == null) {
          Log.i("Messages from agent ${agent.id} wait: profile ${agent.profileId} has no orchestrator");
          return;
        }
        recipient = orchestrator;
    }
    final recipientSessionId = recipient.sessionId;
    var batch = const <SesoriMessage>[];
    final SessionNoticeOutcome outcome;
    try {
      outcome = await _notices.deliver(
        sessionId: recipientSessionId,
        timing: SessionNoticeTiming.derived,
        build: () async {
          // Read again on the recipient's lane: the agent may have paused, or
          // another delivery sent these meanwhile.
          final current = await _agents.agentById(agentId: agent.id);
          if (current == null) return null;
          switch (direction) {
            case SesoriMessageDirection.toAgent:
              // Queued before the agent moved to another session: the new
              // session's own delivery sends these there.
              if (current.sessionId != recipientSessionId) return null;
              if (current.pause != null) return null;
            case SesoriMessageDirection.toSesori:
              // Queued before Sesori moved to another session: the delivery its
              // move starts sends these there.
              if ((await _agents.orchestratorOf(profileId: current.profileId))?.sessionId != recipientSessionId) {
                return null;
              }
              // Sesori hears of its move first; the move sends these after.
              if (_holds.isHeld(profileId: current.profileId)) return null;
          }
          // A build run again reads its own batch anew.
          _sending.removeAll([for (final message in batch) message.id]);
          batch = [
            for (final message in await _messages.unsent(agentSessionId: current.sessionId, direction: direction))
              if (!_sending.contains(message.id)) message,
          ];
          _sending.addAll([for (final message in batch) message.id]);
          return batch.isEmpty ? null : _notice(agent: current, direction: direction, messages: batch);
        },
        onSent: () => _messages.markSent(messages: batch),
      );
    } finally {
      _sending.removeAll([for (final message in batch) message.id]);
    }
    Log.i("Messages ${direction.name} of agent ${agent.id}: ${outcome.name}");
    if (outcome == SessionNoticeOutcome.sent) unawaited(_work.resumePending(agentId: recipient.id));
    // A batch built for a session its recipient left meanwhile, which did not
    // go out there, goes to the recipient's new session. Deliveries the move
    // started left it to this one (see [_sending]), so it reaches one session.
    if (outcome == SessionNoticeOutcome.sent || batch.isEmpty) return;
    final current = await _agents.agentById(agentId: agent.id);
    if (current == null) return;
    final recipientNow = switch (direction) {
      SesoriMessageDirection.toAgent => current.sessionId,
      SesoriMessageDirection.toSesori => (await _agents.orchestratorOf(profileId: current.profileId))?.sessionId,
    };
    if (recipientNow != null && recipientNow != recipientSessionId) {
      unawaited(_deliver(agent: current, direction: direction));
    }
  }

  SessionNotice _notice({
    required SesoriAgent agent,
    required SesoriMessageDirection direction,
    required List<SesoriMessage> messages,
  }) {
    final several = messages.length > 1;
    final above = several ? "the messages above, oldest first" : "the message above";
    return SessionNotice(
      summary: [for (final message in messages) message.text].join(sesoriAgentMessageSeparator),
      guidance: switch (direction) {
        SesoriMessageDirection.toAgent =>
          "Sesori, your orchestrator, sent you $above. Answer Sesori with message_sesori when it asks for "
              "something back or when you finish; text you only write in your reply reaches no one.",
        SesoriMessageDirection.toSesori =>
          "Your agent ${agent.name} (id: ${agent.id}) sent you $above. Answer it with message_agent "
              "(agent_id: ${agent.id}) when it needs an answer; text you only write in your reply does not reach it.",
      },
      reference: null,
      detail: SesoriNotice.agentMessage(
        messageIds: [for (final message in messages) message.id],
        agentId: agent.id,
        agentName: agent.name,
        direction: direction,
      ),
    );
  }

  Future<SesoriAgent> _member({required SesoriToolCaller caller}) async =>
      await _agents.agentForSession(sessionId: caller.sessionId) ??
      (throw const SesoriMessageRefusedException(reason: SesoriMessageRefusal.notSesori));
}
