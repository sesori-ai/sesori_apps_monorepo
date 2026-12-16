import "package:acp_plugin/acp_plugin.dart";

import "../models/antigravity_runtime_binary.dart";

/// Builds an ACP launch specification for one already-validated runtime binary.
class const AntigravityLaunchSpecBuilder() {
  AcpLaunchSpec build({
    required AntigravityRuntimeBinary binary,
    required String geminiHome,
    required String? cwd,
    required Map<String, String> environment,
  }) {
    return AcpLaunchSpec(
      includeParentEnvironment: false,
      command: binary.path,
      args: List.unmodifiable(["acp", "--process-per-session", ..._profileArguments(geminiHome: geminiHome)]),
      cwd: cwd,
      environment: environment,
    );
  }

  /// Arguments of the interactive login that prints a URL and reads the pasted code.
  List<String> loginArguments({required String geminiHome}) =>
      List.unmodifiable(["acp", "--login", ..._profileArguments(geminiHome: geminiHome)]);

  /// `--gemini-dir` is the only way to move the CLI's profile: it ignores
  /// `GEMINI_HOME` and otherwise writes to `~/.gemini`.
  List<String> _profileArguments({required String geminiHome}) => ["--gemini-dir", geminiHome];
}
