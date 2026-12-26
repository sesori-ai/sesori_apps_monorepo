import "package:sesori_shared/sesori_shared.dart";

/// The tools Sesori's first run suggests most, best first, with what the first
/// setup tells the user about each. Names and commands are not translated.
///
/// The commands are the makers' own, checked on 2026-12-26: Claude Code's from
/// its setup docs, Codex's from the README of github.com/openai/codex.
enum SesoriSuggestedTool({
  required final Harness harness,
  required final String maker,

  /// The subscription the tool runs on.
  required final String plan,

  /// Whether Sesori installs it by running the maker's installer, rather than
  /// by downloading the maker's release itself.
  required final bool runsMakersInstaller,

  /// Installs it from a terminal on macOS and Linux.
  required final String shellCommand,

  /// Installs it from a terminal on Windows.
  required final String windowsCommand,
}) {
  claudeCode(
    harness: Harness.claude,
    maker: "Anthropic",
    plan: "Claude",
    runsMakersInstaller: true,
    shellCommand: "curl -fsSL https://claude.ai/install.sh | bash",
    windowsCommand: "irm https://claude.ai/install.ps1 | iex",
  ),
  codex(
    harness: Harness.codex,
    maker: "OpenAI",
    plan: "ChatGPT",
    runsMakersInstaller: false,
    shellCommand: "curl -fsSL https://chatgpt.com/codex/install.sh | sh",
    windowsCommand: 'powershell -ExecutionPolicy ByPass -c "irm https://chatgpt.com/codex/install.ps1 | iex"',
  );

  /// The suggested tool [pluginId] names, or null for any other tool.
  static SesoriSuggestedTool? of({required String pluginId}) =>
      values.where((tool) => tool.harness.name == pluginId).firstOrNull;

  /// What installs it by hand on [platform]: both commands while the
  /// computer's system is not known.
  List<String> installCommands({required BridgePlatform platform}) => switch (platform) {
    BridgePlatform.macos || BridgePlatform.linux => [shellCommand],
    BridgePlatform.windows => [windowsCommand],
    BridgePlatform.unknown => [shellCommand, windowsCommand],
  };
}
