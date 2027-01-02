import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller, SesoriToolGroupId;

import "../repositories/bridge_settings_repository.dart";
import "../repositories/models/sesori_mcp_grant.dart";
import "../repositories/models/sesori_tool_group_ids.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_mcp_grant_repository.dart";
import "../repositories/session_repository.dart";

/// Tells who is behind a Sesori MCP token, and which tool groups it may use.
class SesoriMcpAccessService({
  required final SesoriMcpGrantRepository _grants,
  required final SessionRepository _sessions,
  required final SesoriAgentRepository _agents,
  required final BridgeSettingsRepository _settings,
}) {
  /// The tool groups [token] may use now, or null when this bridge did not
  /// mint it. Any other token is refused outright.
  ///
  /// Until its launch is bound to a Sesori session, a token gets every group
  /// it was minted with: an orchestrator's or agent's first `tools/list` can
  /// come before that, and every call is refused while the caller is unknown.
  /// The session of an orchestrator or agent then keeps its
  /// [SesoriToolGroupIds.pivot] groups, whatever the toggles say; any other
  /// session keeps only the groups still on.
  ///
  /// Every request of a harness asks this first, so it also notes that the
  /// harness reached Sesori.
  Future<Set<SesoriToolGroupId>?> groupsFor({required String token}) async {
    _grants.markReached(token: token);
    switch (_grants.lookup(token: token)) {
      case null:
        return null;
      case SesoriMcpGrantUnbound(:final groups):
        return groups;
      case SesoriMcpGrantBound(:final groups, :final pluginId, :final backendSessionId):
        final stored = await _sessions.getStoredSessionByBackendId(
          pluginId: pluginId,
          backendSessionId: backendSessionId,
        );
        if (stored == null) return groups;
        if (_agents.isPivotSession(sessionId: stored.id)) return groups.intersection(SesoriToolGroupIds.pivot);
        return groups.intersection(_settings.currentSettings.enabledToolGroups);
    }
  }

  /// Records that a harness sent `initialize` with [token].
  void recordInitialized({required String token}) => _grants.markInitialized(token: token);

  /// Records that a harness asked for the tools with [token], which completes
  /// a connection it initialized.
  void recordToolsListed({required String token}) => _grants.markToolsListed(token: token);

  /// The Sesori session [token] was bound to, or null while the launch is not
  /// bound yet or its backend session has no Sesori session.
  Future<SesoriToolCaller?> resolve({required String token}) async {
    if (_grants.lookup(token: token) case SesoriMcpGrantBound(:final pluginId, :final backendSessionId)) {
      final stored = await _sessions.getStoredSessionByBackendId(
        pluginId: pluginId,
        backendSessionId: backendSessionId,
      );
      return stored == null ? null : SesoriToolCaller(sessionId: stored.id);
    }
    return null;
  }
}
