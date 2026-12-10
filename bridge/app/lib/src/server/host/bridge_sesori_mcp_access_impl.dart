import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show SesoriMcpAccess, SesoriMcpLaunch, SesoriSkillBundle, sesoriMcpServerName;
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolGroupId;

import "../../repositories/models/sesori_tool_group_ids.dart";
import "../../repositories/sesori_mcp_grant_repository.dart";
import "../../repositories/sesori_skill_bundle_repository.dart";

/// One plugin's [SesoriMcpAccess]: mints launches for that plugin only.
class BridgeSesoriMcpAccessImpl({
  required final String _pluginId,
  required final Uri _url,
  required final SesoriMcpGrantRepository _grants,

  /// The tool groups on in bridge settings, read at each launch; none while
  /// the `agent-tools` master switch is off.
  required final Set<SesoriToolGroupId> Function() _enabledToolGroups,

  /// Whether Sesori is set up with any profile, read at each launch.
  required final bool Function() _hasSesoriProfiles,

  /// Kept in step with the enabled groups by `SesoriSkillBundleListener`.
  required final SesoriSkillBundleRepository _skillBundles,
}) implements SesoriMcpAccess {
  /// Mints the enabled groups, plus [SesoriToolGroupIds.pivot] once Sesori is
  /// set up: a launch cannot tell yet whether its session is an orchestrator's
  /// or an agent's, so `SesoriMcpAccessService.groupsFor` narrows the grant
  /// once it is bound.
  @override
  SesoriMcpLaunch? mint() {
    final agentTools = _hasSesoriProfiles();
    final groups = {..._enabledToolGroups(), if (agentTools) ...SesoriToolGroupIds.pivot};
    if (groups.isEmpty) return null;
    return SesoriMcpLaunch(
      serverName: sesoriMcpServerName,
      url: _url.toString(),
      token: _grants.mint(pluginId: _pluginId, groups: groups),
      carriesAgentTools: agentTools,
    );
  }

  @override
  void bind({required SesoriMcpLaunch launch, required String backendSessionId}) {
    _grants.bind(token: launch.token, backendSessionId: backendSessionId);
  }

  @override
  bool connected({required SesoriMcpLaunch launch}) => _grants.isConnected(token: launch.token);

  @override
  void resetConnection({required SesoriMcpLaunch launch}) => _grants.resetConnection(token: launch.token);

  @override
  SesoriSkillBundle? get skillBundle => _skillBundles.current;
}
