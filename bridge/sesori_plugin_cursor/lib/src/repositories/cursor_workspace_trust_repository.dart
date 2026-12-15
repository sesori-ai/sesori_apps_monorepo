import "dart:io" show Directory;

import "../api/cursor_workspace_trust_api.dart";

/// Layer-2 access to Cursor's workspace trust.
class CursorWorkspaceTrustRepository({required final CursorWorkspaceTrustApi _api}) {
  /// The folder's resolved path, which Cursor checks a session's folder by.
  Future<String> resolveDirectory({required String directory}) => Directory(directory).resolveSymbolicLinks();

  /// Trusts the resolved folder [directory] in Cursor.
  Future<void> trust({required String directory}) => _api.trustWorkspace(directory: directory);
}
