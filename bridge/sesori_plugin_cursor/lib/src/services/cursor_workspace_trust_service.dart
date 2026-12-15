import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/cursor_workspace_trust_repository.dart";

/// Trusts a project folder in Cursor before Sesori opens a session there.
///
/// Cursor refuses `session/new`, `session/load` and `session/resume` in a
/// folder it does not trust, and ACP has no per-session trust option. The user
/// decided that choosing a project in Sesori trusts it (2026-12-15). The
/// filesystem root, the home folder and the folders above it are never
/// trusted, since Cursor's trust also covers every folder inside.
class CursorWorkspaceTrustService({
  required final CursorWorkspaceTrustRepository _repository,
  required final String? _homeDirectory,
  required final String _pluginId,
}) {
  /// Folders trusted, or being trusted, this run. A failed attempt is dropped
  /// so the next session in that folder tries again.
  final Map<String, Future<void>> _trusted = {};

  /// Trusts [directory] once per run. Never throws: when trusting fails,
  /// Cursor's own refusal of the session reaches the user instead.
  Future<void> trust({required String directory}) {
    return _trusted[directory] ??= _trust(directory: directory).catchError((Object error, StackTrace stack) {
      _trusted.remove(directory);
      Log.w("[$_pluginId] could not trust $directory", error, stack);
    });
  }

  Future<void> _trust({required String directory}) async {
    final resolved = await _repository.resolveDirectory(directory: directory);
    final homeDirectory = _homeDirectory;
    final home = homeDirectory == null ? null : await _repository.resolveDirectory(directory: homeDirectory);
    final coversHome = home != null && (p.equals(resolved, home) || p.isWithin(resolved, home));
    if (p.rootPrefix(resolved) == resolved || coversHome) {
      Log.w("[$_pluginId] not trusting $resolved: the root, home and its parent folders are never trusted");
      return;
    }
    await _repository.trust(directory: resolved);
  }
}
