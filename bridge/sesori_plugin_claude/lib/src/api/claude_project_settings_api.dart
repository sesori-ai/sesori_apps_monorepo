import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

/// Layer-1 reader for a project's own Claude Code settings. It reads only
/// whether they set a credential, never the credential itself.
final class const ClaudeProjectSettingsApi() {
  static const List<String> _files = ["settings.json", "settings.local.json"];

  /// Whether `.claude/settings.json` or `.claude/settings.local.json` in
  /// [directory] sets `apiKeyHelper`, `env.ANTHROPIC_API_KEY` or
  /// `env.ANTHROPIC_AUTH_TOKEN`, each of which takes precedence over an added
  /// account's token. A missing or unreadable file sets nothing.
  Future<bool> setsOwnCredential({required String directory}) async {
    for (final name in _files) {
      if (await _setsOwnCredential(path: p.join(directory, ".claude", name))) return true;
    }
    return false;
  }

  static Future<bool> _setsOwnCredential({required String path}) async {
    final Map<String, dynamic> settings;
    try {
      settings = jsonDecodeMap(await File(path).readAsString());
    } on PathNotFoundException {
      return false;
    } on Object catch (error, stack) {
      Log.w("[claude] project settings unreadable, treated as setting no credential: $path", error, stack);
      return false;
    }
    return switch (settings) {
      {"apiKeyHelper": String(isNotEmpty: true)} ||
      {"env": {"ANTHROPIC_API_KEY": String(isNotEmpty: true)}} ||
      {"env": {"ANTHROPIC_AUTH_TOKEN": String(isNotEmpty: true)}} => true,
      _ => false,
    };
  }
}
