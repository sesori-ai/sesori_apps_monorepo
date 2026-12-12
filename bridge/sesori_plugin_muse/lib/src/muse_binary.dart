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

  /// Muse withholds every MCP server, Sesori's included, and skips the
  /// project's rules and skills in an untrusted workspace. Sesori sessions run
  /// in projects the user opened, so the live process trusts each session's
  /// workspace. The catalog probe only lists models, so it runs untrusted.
  static const String trustWorkspaceFlag = "--trust-workspace";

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
    required bool trustWorkspace,
  }) {
    return AcpLaunchSpec(
      includeParentEnvironment: true,
      command: binary,
      args: trustWorkspace ? const ["acp", trustWorkspaceFlag] : const ["acp"],
      cwd: cwd,
      environment: {...environment, acpEnvironmentKey: acpEnvironmentValue},
    );
  }
}
