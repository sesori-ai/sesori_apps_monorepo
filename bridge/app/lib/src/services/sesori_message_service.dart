import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/mappers/sesori_message_mapper.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/sesori_message.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/work_item.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_message_repository.dart";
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

/// The outbox between each profile's orchestrator and its agents: the
/// `messages` tool group and `GET /agents/:id/messages`.
///
/// A message is stored first, then its notice steers into the recipient's
/// running turn where the harness can, or arrives after the turn. Each
/// notice carries every unsent message of one conversation and direction and
/// marks them sent only after the send, so delivery is at least once: a
/// dropped send stays unsent for the next delivery or [resumePending]. A
/// paused agent gets nothing until it is resumed, nor an agent whose opening
/// notice still waits.
class SesoriMessageService({
  required final SesoriAgentRepository _agents,
  required final SesoriMessageRepository _messages,
  required final SessionNoticeService _notices,
  required final WorkListService _work,
}) {
  static const int maxTextLength = 16000;

  /// Sends [text] from the calling orchestrator to its agent [agentId], and
  /// hands over [workItem] when given: it lands on the agent's list first, so
  /// the work cannot be lost, and the message closes by naming it. Returns
  /// the agent and the item. A paused agent takes no message: that refuses
  /// with [SesoriAgentPausedException] before anything is stored.
  ///
  /// The text, closing line included, is checked before anything is stored,
  /// and an invalid draft refuses with [WorkListRefusedException], so a
  /// refused call stores neither. A store failing after the item landed can
  /// leave it there for a retry to duplicate, which is accepted.
  Future<({SesoriAgent agent, WorkItem? item})> messageAgent({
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
    if (workItem == null) {
      await _store(
        agent: agent,
        direction: SesoriMessageDirection.toAgent,
        text: _checked(text: text),
      );
      return (agent: agent, item: null);
    }
    // The item's id is not known yet, so the check counts the closing line
    // without it; the few characters of the id may go past the limit.
    _checked(
      text: _handedOver(text: text, name: workItem.name.trim(), itemId: ""),
    );
    final item = await _work.add(owner: agent, draft: workItem);
    await _store(
      agent: agent,
      direction: SesoriMessageDirection.toAgent,
      text: _handedOver(text: text, name: item.name, itemId: item.id),
    );
    return (agent: agent, item: item);
  }

  /// Sends [text] from the calling agent to its profile's orchestrator.
  Future<void> messageSesori({required SesoriToolCaller caller, required String text}) async {
    final agent = await _member(caller: caller);
    if (agent.role != SesoriAgentRole.agent) {
      throw const SesoriMessageRefusedException(reason: SesoriMessageRefusal.agentOnly);
    }
    await _store(
      agent: agent,
      direction: SesoriMessageDirection.toSesori,
      text: _checked(text: text),
    );
  }

  /// Sends [text], the bridge's account of the user's answer to a page or
  /// To-do filed for the agent [agentId], to that agent as a message from
  /// Sesori. False, with nothing sent, when the agent is no longer an active
  /// agent of [profileId], such as one that moved or retired.
  Future<bool> relayAnswer({required String profileId, required String agentId, required String text}) async {
    final agent = (await _agents.membersOfProfile(
      profileId: profileId,
    )).where((member) => member.id == agentId && member.role == SesoriAgentRole.agent).firstOrNull;
    if (agent == null) return false;
    // Bridge text, so the limits on what Sesori writes do not apply, but it
    // quotes the user and Sesori, so a notice marker in it loses its brackets
    // and cannot break the frame.
    final unframed = containsSessionNoticeMarker(text: text) ? text.replaceAll("[", "(").replaceAll("]", ")") : text;
    await _messages.add(agentSessionId: agent.sessionId, direction: SesoriMessageDirection.toAgent, text: unframed);
    unawaited(_deliver(agent: agent, direction: SesoriMessageDirection.toAgent));
    return true;
  }

  /// Delivers what waits in the outbox: the conversation of [agentId] when
  /// given, such as an agent just resumed, otherwise every conversation, as
  /// at startup. Completes once each delivery ends; never throws.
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

  /// The conversation of the agent [agentId], retired or not, or null when
  /// there is no such agent.
  Future<SesoriAgentMessageList?> messagesOfAgent({required String agentId}) async {
    final agent = await _agents.agentIncludingRetired(agentId: agentId);
    if (agent == null || agent.role != SesoriAgentRole.agent) return null;
    return SesoriAgentMessageList(
      messages: [
        for (final message in await _messages.messagesOf(agentSessionId: agent.sessionId)) message.toAgentMessage(),
      ],
    );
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

  /// [text] with the closing line that names the item it handed over.
  String _handedOver({required String text, required String name, required String itemId}) =>
      "${text.trim()}\n\nAdded to your work list: “$name” (id: $itemId)";

  /// Stores [text], already checked, and starts delivering it.
  Future<void> _store({
    required SesoriAgent agent,
    required SesoriMessageDirection direction,
    required String text,
  }) async {
    await _messages.add(agentSessionId: agent.sessionId, direction: direction, text: text);
    // The notice may wait for the recipient's turn to end; the caller's
    // tool call does not.
    unawaited(_deliver(agent: agent, direction: direction));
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
    final String recipientSessionId;
    switch (direction) {
      case SesoriMessageDirection.toAgent:
        recipientSessionId = agent.sessionId;
      case SesoriMessageDirection.toSesori:
        final orchestrator = await _agents.orchestratorOf(profileId: agent.profileId);
        if (orchestrator == null) {
          Log.i("Messages from agent ${agent.id} wait: profile ${agent.profileId} has no orchestrator");
          return;
        }
        recipientSessionId = orchestrator.sessionId;
    }
    var batch = const <SesoriMessage>[];
    final outcome = await _notices.deliver(
      sessionId: recipientSessionId,
      timing: SessionNoticeTiming.derived,
      build: () async {
        // Read again on the recipient's lane: the agent may have paused, or
        // another delivery sent these meanwhile.
        final current = await _agents.agentById(agentId: agent.id);
        if (current == null) return null;
        if (direction == SesoriMessageDirection.toAgent) {
          if (current.pause != null) return null;
          // The agent learns who it is first; its opening notice's delivery
          // sends these once it is sent.
          if (await _agents.pendingOpeningNotice(agentId: current.id) != null) return null;
        }
        batch = await _messages.unsent(agentSessionId: current.sessionId, direction: direction);
        return batch.isEmpty ? null : _notice(agent: current, direction: direction, messages: batch);
      },
      onSent: () => _messages.markSent(agentSessionId: agent.sessionId, messages: batch),
    );
    Log.i("Messages ${direction.name} of agent ${agent.id}: ${outcome.name}");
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
