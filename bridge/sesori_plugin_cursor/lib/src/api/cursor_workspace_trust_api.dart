import "dart:io" show Directory;

import "package:acp_plugin/acp_plugin.dart";

import "../cursor_binary.dart";

/// Layer-1 access to Cursor's workspace trust.
///
/// `cursor-agent acp --trust`, started in a folder, writes Cursor's own trust
/// marker for that folder before it serves, so once that short-lived process
/// answers `initialize` the folder is trusted for every Cursor process. The
/// folder is only the working directory, never an argument: on Windows the
/// agent starts through cmd.exe, which would parse characters such as `&` in
/// a folder name as commands.
class CursorWorkspaceTrustApi({
  required final String _binaryPath,
  required final String? _apiEndpoint,
  required final AcpProcessFactory _processFactory,
}) {
  static const Duration _timeout = Duration(seconds: 30);

  /// The folder's resolved path, which Cursor checks a session's folder by.
  Future<String> resolveDirectory({required String directory}) => Directory(directory).resolveSymbolicLinks();

  /// Trusts [directory], which must be a resolved path: Cursor keys its
  /// marker by its working directory but checks a session's resolved path.
  Future<void> trustWorkspace({required String directory}) async {
    final client = AcpStdioClient(
      launchSpec: CursorBinary.launchSpec(
        binary: _binaryPath,
        cwd: directory,
        apiEndpoint: _apiEndpoint,
      ).withArguments(arguments: ["--trust"]),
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
