import "package:acp_plugin/acp_plugin.dart";

/// Builds the launch specification for `muse serve`, which `MuseServeAgent`
/// fronts as an ACP agent.
///
/// Login stays local: the process reads the session a prior `muse login`
/// stored. While logged out, Muse starts sessions but fails each turn, and that
/// failure carries [loginActionHint].
abstract final class MuseBinary() {
  static const String defaultBinary = "muse";

  /// Muse 1.4.28 admits a session's own MCP servers (`session/start`
  /// `config.admitSessionMcpServers`) only behind this experimental switch.
  static const String sessionMcpAdmissionEnvironmentKey = "MUSE_EXPERIMENTAL_SESSION_MCP_ADMISSION";
  static const String sessionMcpAdmissionEnvironmentValue = "on";

  static const String loginActionHint = "Run `muse login` on the bridge machine, then retry Muse Code.";

  /// `muse serve`: Muse's own protocol (MSP) over stdio.
  static AcpLaunchSpec serveLaunchSpec({
    required String binary,
    required String cwd,
    required Map<String, String> environment,
  }) {
    return AcpLaunchSpec(
      includeParentEnvironment: true,
      command: binary,
      // Never `--trust-workspace`: it would let a checkout's own hooks and MCP
      // servers (`.muse/hooks.json`, `.mcp.json`) run unsandboxed. Sesori's
      // server is admitted per session instead (`MuseServeClient`).
      args: const ["serve"],
      cwd: cwd,
      environment: {...environment, sessionMcpAdmissionEnvironmentKey: sessionMcpAdmissionEnvironmentValue},
    );
  }
}
