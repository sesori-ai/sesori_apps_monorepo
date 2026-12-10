import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show SemanticVersion;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/hermes_profile_api.dart";

/// What the running Hermes release allows for Sesori's MCP server.
enum HermesSesoriToolsSupport() {
  /// Too old, or unverified: its ACP sessions share one MCP registry, so the
  /// server never goes in.
  none,

  /// Its ACP sessions scope MCP servers per session, but a session that gets
  /// any server breaks the profile's own MCP servers in it (upstream
  /// NousResearch/hermes-agent#143502). The server goes in only while the
  /// profile has none of its own.
  withoutOwnMcpServers,

  /// Carries the upstream fix: the server always goes in.
  full;

  /// What Hermes [version] allows, given the oldest release that scopes MCP
  /// servers per session ([minVersion]) and the first one with the upstream
  /// fix ([fixedVersion], null while none has shipped). A null [version]
  /// (unverified install) allows nothing.
  static HermesSesoriToolsSupport forVersion({
    required SemanticVersion? version,
    required SemanticVersion minVersion,
    required SemanticVersion? fixedVersion,
  }) {
    if (version == null || version.compareTo(minVersion) < 0) return none;
    if (fixedVersion != null && version.compareTo(fixedVersion) >= 0) return full;
    return withoutOwnMcpServers;
  }
}

/// Decides, at each ask, whether Hermes sessions get Sesori's tools.
///
/// With [HermesSesoriToolsSupport.withoutOwnMcpServers] it reads the active
/// profile's files at every ask, so a server the user adds later closes the
/// gate for the next session, setup and harness list. Sessions that already
/// carry Sesori's server keep it until they are loaded again.
class HermesSesoriToolsGate({
  required final HermesSesoriToolsSupport _support,
  required final HermesProfileApi _profile,
}) {
  /// The last answer, so a change is logged once rather than at every ask.
  bool? _lastOpen;

  bool get open {
    final open = switch (_support) {
      HermesSesoriToolsSupport.none => false,
      HermesSesoriToolsSupport.full => true,
      HermesSesoriToolsSupport.withoutOwnMcpServers => _openWithoutOwnMcpServers(),
    };
    _lastOpen = open;
    return open;
  }

  bool _openWithoutOwnMcpServers() {
    final count = ownMcpServerCount(profile: _profile);
    final open = count == 0;
    if (count != null && open != _lastOpen) {
      Log.i(
        open
            ? "[hermes] the Hermes profile has no MCP servers of its own, so its sessions get Sesori's tools"
            : "[hermes] the Hermes profile has $count MCP server(s) of its own, so its sessions get no Sesori tools",
      );
    }
    return open;
  }

  /// How many MCP servers [profile] runs of its own, or null when its files
  /// cannot be read; a caller treats null like servers being there, since
  /// Sesori's server must never be why the user's own tools stop working.
  /// Logs counts and error types only: a parse error can quote the config
  /// line it failed on, which may hold a server URL or credential.
  static int? ownMcpServerCount({required HermesProfileApi profile}) {
    try {
      return profile.ownMcpServerCount();
    } on HermesProjectPluginsEnabledException {
      Log.w("[hermes] Hermes project plugins are on, so its sessions get no Sesori tools");
      return null;
    } on Object catch (error) {
      Log.w(
        "[hermes] could not read the Hermes profile's MCP servers (${error.runtimeType}), so it gets no Sesori tools",
      );
      return null;
    }
  }
}

/// Sesori's MCP access for Hermes sessions: it hands out a launch only while
/// [_gate] is open, so a session started or loaded while it is closed gets
/// no Sesori server and the user's own MCP tools keep working in it.
class HermesSesoriMcpAccess({
  required final SesoriMcpAccess _access,
  required final HermesSesoriToolsGate _gate,
}) implements SesoriMcpAccess {
  @override
  SesoriMcpLaunch? mint() => _gate.open ? _access.mint() : null;

  @override
  void bind({required SesoriMcpLaunch launch, required String backendSessionId}) =>
      _access.bind(launch: launch, backendSessionId: backendSessionId);

  @override
  bool connected({required SesoriMcpLaunch launch}) => _access.connected(launch: launch);

  @override
  void resetConnection({required SesoriMcpLaunch launch}) => _access.resetConnection(launch: launch);

  @override
  SesoriSkillBundle? get skillBundle => _gate.open ? _access.skillBundle : null;
}
