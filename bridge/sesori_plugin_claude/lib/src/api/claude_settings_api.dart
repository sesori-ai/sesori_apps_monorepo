import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../foundation/claude_config_directory.dart";

/// The settings file at [path] is no JSON object. Never print [cause]: the
/// parser's own text quotes the file, which can hold tokens.
class const ClaudeSettingsFormatException({
  required final String path,
  required final int? offset,
  required final Object cause,
}) implements Exception {
  @override
  String toString() => offset == null ? "'$path' holds no JSON object" : "'$path' is not valid JSON at offset $offset";
}

/// Layer-1 reader for Claude Code's user settings file and the one an
/// organization installs. It reads only the values Sesori acts on and never
/// credential values.
///
/// Tests inject the two system directories; null is the computer's own.
class ClaudeSettingsApi({
  required Map<String, String> environment,
  String? managedSettingsDirectory,
  String? managedPreferencesDirectory,
}) {
  static const String baseUrlVariable = "ANTHROPIC_BASE_URL";

  final Map<String, String> _environment = Map.unmodifiable(environment);
  final String _managedSettingsDirectory = managedSettingsDirectory ?? _systemSettingsDirectory;
  final String? _managedPreferencesDirectory =
      managedPreferencesDirectory ?? (Platform.isMacOS ? "/Library/Managed Preferences" : null);

  /// `<config dir>/settings.json`, or null when no config directory resolves.
  String? get userSettingsPath {
    final configDirectory = claudeConfigDirectory(environment: _environment);
    return configDirectory == null ? null : p.join(configDirectory, "settings.json");
  }

  /// `env.ANTHROPIC_BASE_URL` from the user settings file, or null when the
  /// file or the key is absent. Throws when the file cannot be read or parsed.
  String? readBaseUrl() {
    final settingsPath = userSettingsPath;
    if (settingsPath == null) return null;
    return switch (_readVariable(settingsPath: settingsPath, name: baseUrlVariable)) {
      final String value => value,
      _ => null,
    };
  }

  /// `env.<name>` from the user's and the organization's settings files, where
  /// it is set, as text: a number or boolean counts too. Throws when a file
  /// cannot be read or parsed.
  List<String> readVariable({required String name}) => [
    for (final settingsPath in [?userSettingsPath, p.join(_managedSettingsDirectory, "managed-settings.json")])
      if (_readVariable(settingsPath: settingsPath, name: name) case final value?) "$value",
  ];

  /// Whether an organization manages Claude Code in a place Sesori doesn't
  /// read: macOS managed preferences, `managed-settings.d`, or the copy of
  /// Anthropic's server-managed settings. Throws when one cannot be checked.
  bool hasOtherManagedSettings() {
    if (_managedPreferencesDirectory case final directory?) {
      const file = "com.anthropic.claudecode.plist";
      final user = _environment["USER"];
      if (user == null || user.isEmpty) throw StateError("no user name to check managed preferences for");
      if (_fileLength(path: p.join(directory, file)) != null) return true;
      if (_fileLength(path: p.join(directory, user, file)) != null) return true;
    }
    try {
      if (Directory(p.join(_managedSettingsDirectory, "managed-settings.d")).listSync().isNotEmpty) return true;
    } on PathNotFoundException {
      // No such folder.
    }
    final configDirectory = claudeConfigDirectory(environment: _environment);
    if (configDirectory == null) return false;
    // Claude Code writes `{}` there for an organization that set nothing.
    final length = _fileLength(path: p.join(configDirectory, "remote-settings.json"));
    return length != null && length > "{}\r\n".length;
  }

  static String get _systemSettingsDirectory => Platform.isMacOS
      ? "/Library/Application Support/ClaudeCode"
      : Platform.isWindows
      ? r"C:\Program Files\ClaudeCode"
      : "/etc/claude-code";

  /// Null when there is no such file.
  int? _fileLength({required String path}) {
    try {
      return File(path).lengthSync();
    } on PathNotFoundException {
      return null;
    }
  }

  Object? _readVariable({required String settingsPath, required String name}) {
    final String source;
    try {
      source = File(settingsPath).readAsStringSync();
    } on PathNotFoundException {
      return null;
    }
    final Map<String, dynamic> settings;
    try {
      settings = jsonDecodeMap(source);
    } on Object catch (error, stackTrace) {
      final offset = error is FormatException ? error.offset : null;
      Error.throwWithStackTrace(
        ClaudeSettingsFormatException(path: settingsPath, offset: offset, cause: error),
        stackTrace,
      );
    }
    return switch (settings["env"]) {
      final Map<String, dynamic> env => env[name],
      _ => null,
    };
  }
}
