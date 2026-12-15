import "dart:io" show Directory;

import "package:acp_plugin/acp_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../cursor_binary.dart";

/// Trusts a project folder in Cursor before Sesori opens a session there.
///
/// Cursor refuses `session/new`, `session/load` and `session/resume` in a
/// folder it does not trust, and ACP has no per-session trust option. Starting
/// `cursor-agent acp --trust --workspace <folder>` writes Cursor's own trust
/// marker for that folder before it serves, so a short-lived process that
/// answers `initialize` has trusted it for every Cursor process. The user
/// decided that choosing a project in Sesori trusts it (2026-12-15). The
/// filesystem root and the home folder are never trusted.
class CursorWorkspaceTrustService({
  required final String _binaryPath,
  required final String? _apiEndpoint,
  required final AcpProcessFactory _processFactory,
  required final String? _homeDirectory,
}) {
  static const Duration _timeout = Duration(seconds: 30);

  /// Folders trusted, or being trusted, this run. A failed attempt is dropped
  /// so the next session in that folder tries again.
  final Map<String, Future<void>> _trusted = {};

  /// Trusts [directory] once per run. Never throws: when trusting fails,
  /// Cursor's own refusal of the session reaches the user instead.
  Future<void> trust({required String directory}) {
    return _trusted[directory] ??= _trust(directory: directory).catchError((Object error, StackTrace stack) {
      _trusted.remove(directory);
      Log.w("[cursor] could not trust $directory", error, stack);
    });
  }

  Future<void> _trust({required String directory}) async {
    // Cursor keys its marker by the path it is given but checks a session's
    // resolved path, so trust the resolved one.
    final resolved = await Directory(directory).resolveSymbolicLinks();
    final homeDirectory = _homeDirectory;
    final home = homeDirectory == null ? null : await Directory(homeDirectory).resolveSymbolicLinks();
    if (p.rootPrefix(resolved) == resolved || (home != null && p.equals(resolved, home))) {
      Log.w("[cursor] not trusting $resolved: the root and home folders are never trusted");
      return;
    }
    final client = AcpStdioClient(
      launchSpec: CursorBinary.launchSpec(
        binary: _binaryPath,
        cwd: resolved,
        apiEndpoint: _apiEndpoint,
      ).withArguments(arguments: ["--trust", "--workspace", resolved]),
      processFactory: _processFactory,
      logTag: "cursor-trust",
    );
    try {
      await client.connect();
      await AcpAgentApi(client: client).initializeOnly(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        timeout: _timeout,
      );
    } finally {
      await client.dispose(gracefulTimeout: const Duration(seconds: 2));
    }
  }
}
