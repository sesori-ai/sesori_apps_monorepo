import "package:acp_plugin/acp_plugin.dart";

/// Builds the launch spec for `hermes acp`.
///
/// Auth is out of band: the process inherits the bridge environment and Hermes
/// also loads `$HERMES_HOME/.env` (default `~/.hermes/.env`), so provider/model
/// setup completed through `hermes setup` or `hermes model` is reused.
abstract final class HermesBinary() {
  /// The Hermes CLI launcher, resolved on PATH.
  static const String defaultBinary = "hermes";

  /// How Hermes marks the gateway a client starts on demand
  /// (`python -m hermes_cli.main gateway run --quiet --idle-exit`). It runs the
  /// turns of every Hermes client on the computer, the user's own included, and
  /// exits by itself once idle, so it must outlive Sesori's Hermes process.
  static const Set<String> sharedHelperArguments = {"--idle-exit"};

  static AcpLaunchSpec launchSpec({
    required String binary,
    required String? cwd,
    required Map<String, String> environment,
  }) {
    return AcpLaunchSpec(
      includeParentEnvironment: true,
      command: binary,
      args: const ["acp"],
      cwd: cwd,
      environment: environment,
    );
  }
}
