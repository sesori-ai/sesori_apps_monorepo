import "dart:async";
import "dart:convert";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show HostJsonStore, Log;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../api/models/cursor_mcp_tool_dto.dart";
import "../api/models/cursor_sesori_server_names_dto.dart";

/// The name each Cursor session has for Sesori's MCP server, kept in the
/// plugin's own state so it survives a restart. A session's transcript holds
/// the name, and Cursor calls the tools by it.
///
/// The names never reach a log: no message here includes one, nor the file's
/// contents or an error that may quote them.
class CursorSesoriServerNameRepository._({
  required final HostJsonStore _store,
  required final Map<String, String> _names,
}) {
  static const String _fileName = "sesori-server-names.json";

  /// Reads the kept names. A file that can't be read counts as empty: its
  /// sessions get a new name once.
  static Future<CursorSesoriServerNameRepository> load({required HostJsonStore store}) async {
    var names = const <String, String>{};
    try {
      final contents = await store.read(name: _fileName);
      if (contents != null) names = CursorSesoriServerNamesDto.fromJson(jsonDecodeMap(contents)).names;
    } on Object catch (error, stackTrace) {
      Log.w(
        "[cursor] could not read the kept Sesori server names (${error.runtimeType}); starting without them",
        null,
        stackTrace,
      );
    }
    return CursorSesoriServerNameRepository._(
      store: store,
      names: {
        for (final MapEntry(key: sessionId, value: name) in names.entries)
          if (CursorMcpProtocol.isLaunchServerName(name: name)) sessionId: name,
      },
    );
  }

  Future<void> _writes = Future<void>.value();

  String? nameOf({required String sessionId}) => _names[sessionId];

  void keep({required String sessionId, required String serverName}) {
    if (_names[sessionId] == serverName) return;
    _names[sessionId] = serverName;
    _write();
  }

  void forget({required String sessionId}) {
    if (_names.remove(sessionId) != null) _write();
  }

  /// Completes once every change so far is on disk.
  Future<void> flush() => _writes;

  void _write() {
    final contents = jsonEncode(CursorSesoriServerNamesDto(names: Map.of(_names)).toJson());
    _writes = _writes.then((_) async {
      try {
        await _store.writeRestricted(name: _fileName, contents: contents);
      } on Object catch (error, stackTrace) {
        Log.w("[cursor] could not keep the Sesori server names (${error.runtimeType})", null, stackTrace);
      }
    });
  }
}
