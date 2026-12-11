import "package:acp_plugin/acp_plugin.dart";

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

  /// JSON-RPC code Muse answers `session/new` with while logged out. It is the
  /// ACP `auth_required` error.
  static const int authRequiredErrorCode = -32000;

  static const String loginActionHint = "Run `muse login` on the bridge machine, then retry Muse Code.";

  static AcpLaunchSpec launchSpec({
    required String binary,
    required String cwd,
    required Map<String, String> environment,
  }) {
    return AcpLaunchSpec(
      includeParentEnvironment: true,
      command: binary,
      args: const ["acp"],
      cwd: cwd,
      environment: {...environment, acpEnvironmentKey: acpEnvironmentValue},
    );
  }
}
