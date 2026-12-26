import "package:acp_plugin/acp_plugin.dart";

/// Builds the launch spec for `cursor-agent acp` and declares the handshake
/// policies every Sesori ACP connection to it (live plugin and catalog probe)
/// uses.
///
/// Auth is out of band: the default process factory inherits the bridge's
/// environment, so `CURSOR_API_KEY` / `CURSOR_AUTH_TOKEN` (or a prior
/// `cursor-agent login`) are passed through automatically.
abstract final class CursorBinary() {
  /// The current installer exposes both names for the same payload. Use
  /// `cursor-agent` because older installs may not provide the `agent` symlink.
  static const String defaultBinary = "cursor-agent";

  /// The ACP auth method cursor-agent advertises for its local login state.
  static const String acpAuthMethodId = "cursor_login";

  /// Non-standard `clientCapabilities._meta` hints: `parameterizedModelPicker`
  /// unlocks cursor-agent's per-model `configOptions` picker, and `subagents`
  /// turns each sub-agent into a native child session announced through
  /// `subagent_spawned` / `subagent_state_update`. Cursor's bundled ACP SDK
  /// strips a top-level `subagents` capability, so only `_meta` enables it.
  static const Map<String, dynamic> acpCapabilityMeta = {"parameterizedModelPicker": true, "subagents": true};

  /// Names the exact sign-in command: a copy Sesori installed isn't on the
  /// user's PATH, so its quoted path is the only thing that runs it.
  static String loginActionHint({required String binaryPath}) =>
      'Run `"$binaryPath" login` in a terminal on the computer running Sesori, then try again.';

  static AcpLaunchSpec launchSpec({
    String binary = defaultBinary,
    required String? cwd,
    required String? apiEndpoint,
    Map<String, String> environment = const {},
  }) {
    return AcpLaunchSpec(
      includeParentEnvironment: true,
      command: binary,
      args: [
        if (apiEndpoint != null) ...["-e", apiEndpoint],
        "acp",
      ],
      cwd: cwd,
      environment: environment,
    );
  }
}
