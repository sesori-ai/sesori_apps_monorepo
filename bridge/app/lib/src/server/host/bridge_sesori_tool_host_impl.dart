import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginOperationException;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotice;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../repositories/bridge_settings_repository.dart";
import "../../repositories/models/sesori_tool_group_ids.dart";
import "../../repositories/models/session_notice.dart";
import "../../repositories/models/session_operation.dart";
import "../../repositories/sesori_agent_repository.dart";
import "../../repositories/session_repository.dart";
import "../../services/session_notice_service.dart";
import "../../services/tool_group_approval_service.dart";

/// One tool group's [SesoriToolHost]: its [store], toggle, notices,
/// sessions and approvals, all scoped to [_groupId].
class BridgeSesoriToolHostImpl({
  required final SesoriToolGroupId _groupId,
  required final SesoriToolStore _store,
  required final SessionNoticeService _notices,
  required final SessionRepository _sessions,
  required final BridgeSettingsRepository _settings,
  required final ToolGroupApprovalService _approvals,
  required final SesoriAgentRepository _agents,
}) implements SesoriToolHost {
  @override
  SesoriToolStore get store => _store;

  /// As the session's grant: the toggle, or the group being one Sesori's own
  /// sessions always get.
  @override
  bool serves({required String sessionId}) =>
      _settings.currentSettings.toolGroupEnabled(id: _groupId) ||
      (SesoriToolGroupIds.pivot.contains(_groupId) && _agents.isPivotSession(sessionId: sessionId));

  @override
  Stream<bool> get enabledChanges => _settings.settingsChanges
      .map(
        (change) => (
          was: change.previous.toolGroupEnabled(id: _groupId),
          now: change.current.toolGroupEnabled(id: _groupId),
        ),
      )
      .where((toggle) => toggle.was != toggle.now)
      .map((toggle) => toggle.now);

  @override
  Stream<({String from, String to})> get sessionMoves => _agents.sessionMoves;

  @override
  Future<SesoriToolNoticeOutcome> deliverNotice({
    required String sessionId,
    required String summary,
    required String guidance,
    required bool failed,
    required String? waitingAs,
    required SesoriToolNoticeTiming timing,
    required Future<bool> Function()? claim,
  }) async {
    final notice = NamedSessionNotice(
      summary: summary,
      guidance: guidance,
      reference: null,
      detail: failed ? const SesoriNotice.failure() : null,
      waitingAs: waitingAs,
    );
    final outcome = await _notices.deliver(
      sessionId: sessionId,
      timing: switch (timing) {
        SesoriToolNoticeTiming.derived => SessionNoticeTiming.derived,
        SesoriToolNoticeTiming.afterTurn => SessionNoticeTiming.afterTurn,
      },
      build: () async => claim == null || await claim() ? notice : null,
      onSent: null,
    );
    return switch (outcome) {
      SessionNoticeOutcome.sent => SesoriToolNoticeOutcome.sent,
      SessionNoticeOutcome.skippedInactive => SesoriToolNoticeOutcome.skippedInactive,
      SessionNoticeOutcome.nothingToSend => SesoriToolNoticeOutcome.claimLost,
      SessionNoticeOutcome.dropped || SessionNoticeOutcome.unclear => SesoriToolNoticeOutcome.dropped,
    };
  }

  @override
  Future<Map<String, SesoriToolSession>> sessions({required Set<String> sessionIds}) async {
    final found = <String, SesoriToolSession>{};
    for (final sessionId in sessionIds) {
      final session = await _sessions.getStoredSession(sessionId: sessionId);
      if (session == null) continue;
      final String rootSessionId;
      try {
        rootSessionId = (await _sessions.resolveSessionFamily(
          sessionId: sessionId,
          operation: SessionOperation.lookUpToolSessions,
        )).rootSessionId;
      } on PluginOperationException catch (error, stackTrace) {
        // Deleted between the two reads, or with broken ancestry: either way
        // it is no longer a session a group can act for.
        Log.w("Left session $sessionId out of a ${_groupId.value} session lookup", error, stackTrace);
        continue;
      }
      found[sessionId] = SesoriToolSession(
        rootSessionId: rootSessionId,
        workingDirectory: session.worktreePath ?? session.directory,
        ended: session.archivedAt != null || await _agents.isRetiredSession(sessionId: sessionId),
      );
    }
    return found;
  }

  @override
  Future<SesoriToolApproval> requestApproval({
    required String sessionId,
    required String title,
    required String body,
  }) => _approvals.request(groupId: _groupId, sessionId: sessionId, title: title, body: body);

  @override
  Future<SesoriToolApproval> requestReplyTokenApproval({
    required String sessionId,
    required String title,
    required String body,
    required String command,
  }) => _approvals.requestReplyToken(
    groupId: _groupId,
    sessionId: sessionId,
    title: title,
    body: body,
    command: command,
  );
}
