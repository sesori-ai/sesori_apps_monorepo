import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show PluginAuthenticationRecovery, PluginAuthenticationRequiredException;

/// Builds the launch specification for Muse Code's ACP server, exactly as the
/// ACP registry entry launches it.
///
/// Login stays local: the process reads the session a prior `muse login` stored.
/// Muse's only advertised auth method, `muse-login`, is a browser device-code
/// flow, so the bridge never calls it (see `MusePlugin.authenticatesOnConnect`).
abstract final class MuseBinary() {
  static const String defaultBinary = "muse";

  /// Muse 1.4.28 serves ACP only behind this experimental switch.
  static const String acpEnvironmentKey = "MUSE_EXPERIMENTAL_ACP";
  static const String acpEnvironmentValue = "on";

  /// Muse 1.4.28 admits a session's own MCP servers (`session/start`
  /// `config.admitSessionMcpServers`) only behind this experimental switch.
  static const String sessionMcpAdmissionEnvironmentKey = "MUSE_EXPERIMENTAL_SESSION_MCP_ADMISSION";
  static const String sessionMcpAdmissionEnvironmentValue = "on";

  static const String loginActionHint = "Run `muse login` on the bridge machine, then retry Muse Code.";

  /// Muse refuses `session/new` with ACP `auth_required` while logged out.
  /// That refusal becomes the typed local-login failure; any other error is
  /// returned as it is.
  static Object mapSessionNewFailure({required Object error}) {
    if (error is! AcpRpcException || !error.isAuthRequired) return error;
    return PluginAuthenticationRequiredException(
      operation: AcpMethods.sessionNew,
      actionHint: loginActionHint,
      recovery: PluginAuthenticationRecovery.login,
      message: "Muse Code is not logged in",
      cause: error,
    );
  }

  static AcpLaunchSpec launchSpec({
    required String binary,
    required String cwd,
    required Map<String, String> environment,
  }) {
    return AcpLaunchSpec(
      includeParentEnvironment: true,
      command: binary,
      // Never `--trust-workspace`: it would let a checkout's own hooks and MCP
      // servers (`.muse/hooks.json`, `.mcp.json`) run unsandboxed. Untrusted,
      // Muse 1.4.28 also withholds the MCP server Sesori passes over ACP, so
      // Muse sessions get no Sesori tools (`MusePluginDescriptor`).
      args: const ["acp"],
      cwd: cwd,
      environment: {...environment, acpEnvironmentKey: acpEnvironmentValue},
    );
  }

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
