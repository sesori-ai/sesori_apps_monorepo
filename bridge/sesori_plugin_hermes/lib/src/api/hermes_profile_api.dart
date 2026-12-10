import "dart:io" as io;

import "package:path/path.dart" as p;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;
import "package:yaml/yaml.dart";

import "../models/hermes_profile_config_dto.dart";

/// Read-only access to the files of the Hermes profile that `hermes acp`
/// runs as, for a process started with [_environment].
///
/// It never writes those files and never exposes what they hold beyond
/// counts: server names, URLs and credentials stay in Hermes's files.
class HermesProfileApi({required final Map<String, String> _environment}) {
  static const Set<String> _trueWords = {"true", "1", "yes", "on"};
  static const Set<String> _falseWords = {"false", "0", "no", "off"};

  /// How many MCP servers the active profile runs of its own: the enabled
  /// `mcp_servers` entries of its `config.yaml`, plus the servers the
  /// enabled Agent Plugins under its `plugins/` folder add through their
  /// `mcp.json`.
  ///
  /// Throws when a file that decides the answer cannot be read or parsed.
  int ownMcpServerCount() {
    final home = _activeHome();
    final configFile = io.File(p.join(home, "config.yaml"));
    if (!configFile.existsSync()) return 0;
    final yaml = loadYaml(configFile.readAsStringSync());
    if (yaml == null) return 0;
    if (yaml is! Map) throw const FormatException("The Hermes config is not a map");
    final config = HermesProfileConfigDto.fromJson(Map<String, dynamic>.from(yaml));
    final configServers = (config.mcpServers?.values ?? const <HermesMcpServerConfigDto>[])
        .where((server) => _isEnabled(server: server))
        .length;
    return configServers + _pluginServerCount(home: home, plugins: config.plugins);
  }

  /// The profile home Hermes resolves before it reads any file: an exported
  /// `HERMES_HOME` that names a profile folder (`<root>/profiles/<name>`) as
  /// is; otherwise the profile `<root>/active_profile` names under the root,
  /// where the root is `HERMES_HOME` or the platform default.
  String _activeHome() {
    final defaultRoot = _defaultRoot();
    final explicit = _environment["HERMES_HOME"]?.trim() ?? "";
    final String root;
    if (explicit.isEmpty) {
      root = defaultRoot;
    } else {
      final home = p.normalize(_expandUserHome(path: explicit));
      if (p.basename(p.dirname(home)) == "profiles") return home;
      root = p.equals(home, defaultRoot) || p.isWithin(defaultRoot, home) ? defaultRoot : home;
    }
    final activeFile = io.File(p.join(root, "active_profile"));
    if (!activeFile.existsSync()) return root;
    final active = activeFile.readAsStringSync().replaceFirst("﻿", "").trim();
    if (active.isEmpty || active == "default") return root;
    return p.join(root, "profiles", active);
  }

  String _defaultRoot() {
    final suffix = _environment["HERMES_DATA_DIR_SUFFIX"] ?? "";
    if (io.Platform.isWindows) {
      final localAppData = _environment["LOCALAPPDATA"]?.trim() ?? "";
      final base = localAppData.isNotEmpty ? localAppData : p.join(_userHome(), "AppData", "Local");
      return p.join(base, "hermes$suffix");
    }
    return p.join(_userHome(), ".hermes$suffix");
  }

  String _userHome() {
    final home = _environment[io.Platform.isWindows ? "USERPROFILE" : "HOME"]?.trim() ?? "";
    if (home.isEmpty) throw StateError("No user home to find the Hermes profile under");
    return home;
  }

  String _expandUserHome({required String path}) {
    if (path == "~") return _userHome();
    if (path.startsWith("~/") || path.startsWith(r"~\")) return p.join(_userHome(), path.substring(2));
    return path;
  }

  /// Servers the enabled Agent Plugins add. Hermes finds a plugin as
  /// `plugins/<dir>/plugin.json`, named by that manifest's `name`, or one
  /// category deeper as `plugins/<category>/<dir>/plugin.json`, also named
  /// `<category>/<dir>`. A folder with a `plugin.yaml` is a Python plugin,
  /// which adds no MCP servers.
  int _pluginServerCount({required String home, required HermesPluginsConfigDto? plugins}) {
    final enabled = {...?plugins?.enabled?.whereType<String>()};
    if (enabled.isEmpty) return 0;
    final disabled = {...?plugins?.disabled?.whereType<String>()};
    final root = io.Directory(p.join(home, "plugins"));
    if (!root.existsSync()) return 0;

    int countIn({required io.Directory directory, required String? category}) {
      final mcpFile = io.File(p.join(directory.path, "mcp.json"));
      if (!mcpFile.existsSync()) return 0;
      final manifest = HermesAgentPluginManifestDto.fromJson(
        jsonDecodeMap(io.File(p.join(directory.path, "plugin.json")).readAsStringSync()),
      );
      final names = {manifest.name, if (category != null) "$category/${p.basename(directory.path)}"};
      if (names.intersection(disabled).isNotEmpty || names.intersection(enabled).isEmpty) return 0;
      return HermesAgentPluginMcpDto.fromJson(jsonDecodeMap(mcpFile.readAsStringSync())).mcpServers.length;
    }

    bool isPython(io.Directory directory) => ["plugin.yaml", "plugin.yml"].any(
      (name) => io.File(p.join(directory.path, name)).existsSync(),
    );
    bool isPortable(io.Directory directory) => io.File(p.join(directory.path, "plugin.json")).existsSync();

    var count = 0;
    for (final child in root.listSync().whereType<io.Directory>()) {
      if (isPython(child)) continue;
      if (isPortable(child)) {
        count += countIn(directory: child, category: null);
        continue;
      }
      for (final nested in child.listSync().whereType<io.Directory>()) {
        if (!isPython(nested) && isPortable(nested)) {
          count += countIn(directory: nested, category: p.basename(child.path));
        }
      }
    }
    return count;
  }

  /// Hermes's own rule: `enabled` (default on) and not `disabled` (default
  /// off), each read as a loose boolean that falls back to its default.
  bool _isEnabled({required HermesMcpServerConfigDto server}) =>
      _looseBool(value: server.enabled, fallback: true) && !_looseBool(value: server.disabled, fallback: false);

  bool _looseBool({required Object? value, required bool fallback}) => switch (value) {
    null => fallback,
    final bool flag => flag,
    final num number => number != 0,
    final String text when _trueWords.contains(text.trim().toLowerCase()) => true,
    final String text when _falseWords.contains(text.trim().toLowerCase()) => false,
    _ => fallback,
  };
}
