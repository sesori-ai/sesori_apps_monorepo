import "../api/cursor_acp_api.dart";

/// Layer-2 access to Cursor's workspace trust.
class CursorWorkspaceTrustRepository({required final CursorAcpApi _api}) {
  /// The folder's resolved path, which Cursor checks a session's folder by.
  Future<String> resolveDirectory({required String directory}) => _api.resolveDirectory(directory: directory);

  /// Trusts the resolved folder [directory] in Cursor.
  Future<void> trust({required String directory}) => _api.trustWorkspace(directory: directory);
}
