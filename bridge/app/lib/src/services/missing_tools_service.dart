import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotice;

import "../repositories/models/kept_notice.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/stored_session.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_mcp_grant_repository.dart";
import "../repositories/session_repository.dart";
import "kept_notice_service.dart";
import "session_notice_service.dart";

/// Says so when the harness of Sesori or an agent never connected to Sesori's
/// tools, whatever the reason: a line in that chat, and for an agent one to
/// Sesori. Without it, the agent works on and nobody knows that it can't ask
/// or report.
///
/// No false alarm matters more than catching every case. So it judges only
/// harnesses that connect when a session starts, and says nothing once
/// any request of the session arrived since the bridge started. Each session
/// hears it once per bridge start, as nothing is kept.
class MissingToolsService({
  required final SesoriAgentRepository _agents,
  required final SessionRepository _sessions,
  required final SesoriMcpGrantRepository _grants,
  required final SessionNoticeService _notices,
  required final KeptNoticeService _keptNotices,
}) {
  /// How long a harness may take to connect. The slowest measured took five
  /// seconds.
  static const Duration connectBudget = Duration(minutes: 1);

  static const String agentSummary =
      "Sesori's tools aren't connected in this chat.\n\nThe agent can't use its work list, ask you questions or "
      "message Sesori. Sesori has been told.";
  static const String agentGuidance =
      "Your Sesori tools never connected in this session, so your work list, question pages and messages to Sesori "
      "don't work here. Sesori has been told. Don't look for the cause and don't change settings. Go on with your work; "
      "write what you would ask or report in your reply. Answer this notice in one short sentence.";
  static const String orchestratorSummary =
      "Sesori's tools aren't connected in this chat.\n\nSesori can't file questions or To-dos, or reach your agents. "
      "The bridge log on your computer has the details.";
  static const String orchestratorGuidance =
      "Your Sesori tools never connected in this session, so you can't file questions or To-dos, or message your "
      "agents. Don't look for the cause and don't change settings. Tell the user in the chat what you would have done "
      "with them. Answer this notice in one short sentence.";

  final Set<String> _told = {};

  /// Judges [sessionId], a turn of which ended well at least [connectBudget]
  /// ago. Never throws.
  Future<void> check({required String sessionId}) async {
    if (_told.contains(sessionId) || !_agents.isPivotSession(sessionId: sessionId)) return;
    try {
      final member = await _agents.agentForSession(sessionId: sessionId);
      final session = await _sessions.getStoredSession(sessionId: sessionId);
      if (member == null || session == null || !_isMissing(session: session) || !_told.add(sessionId)) return;
      Log.w(
        "[sesori-tools] ${session.pluginId} never connected to Sesori's tools in session $sessionId: no request "
        "arrived within ${connectBudget.inSeconds} s of its start",
      );
      switch (member.role) {
        case SesoriAgentRole.orchestrator:
          await _tell(session: session, summary: orchestratorSummary, guidance: orchestratorGuidance);
        case SesoriAgentRole.agent:
          await _tellSesori(agent: member);
          await _tell(session: session, summary: agentSummary, guidance: agentGuidance);
      }
    } on Object catch (error, stackTrace) {
      Log.w("[sesori-tools] could not check whether session $sessionId has Sesori's tools", error, stackTrace);
    }
  }

  bool _isMissing({required StoredSession session}) {
    if (!_sessions.connectsSesoriToolsAtStart(pluginId: session.pluginId)) return false;
    final since = _grants.unreachedSince(pluginId: session.pluginId, backendSessionId: session.backendSessionId);
    return since != null && !since.add(connectBudget).isAfter(clock.now());
  }

  Future<void> _tell({required StoredSession session, required String summary, required String guidance}) =>
      _notices.deliver(
        sessionId: session.id,
        timing: SessionNoticeTiming.afterTurn,
        // The harness may have connected while the notice waited.
        build: () => _isMissing(session: session)
            ? SessionNotice(summary: summary, guidance: guidance, reference: null, detail: const SesoriNotice.failure())
            : null,
        onSent: null,
      );

  Future<void> _tellSesori({required SesoriAgent agent}) async {
    final orchestrator = await _agents.orchestratorOf(profileId: agent.profileId);
    if (orchestrator == null) throw StateError("Agent ${agent.id} has no orchestrator to tell");
    await _keptNotices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      kind: KeptNoticeKind.missingTools,
      notice: SessionNotice(
        summary: "Sesori's tools aren't connected for ${agent.name}.",
        guidance:
            "The harness of ${agent.name} (agent_id: ${agent.id}) never connected to Sesori's tools, so the agent can't "
            "use its work list, file questions or message you. Your messages still reach it. Don't wait for a report: "
            "read its chat instead. The user sees a line about it in that chat. Don't change settings to fix it.",
        reference: null,
        detail: const SesoriNotice.failure(),
      ),
      secretId: null,
    );
  }
}
