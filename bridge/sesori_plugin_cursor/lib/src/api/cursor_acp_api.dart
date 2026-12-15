import "dart:async";
import "dart:io" show Directory;

import "package:acp_plugin/acp_plugin.dart";
import "package:path/path.dart" as p;

import "../cursor_binary.dart";
import "models/cursor_available_models_dto.dart";

/// Layer-1 access to `cursor-agent acp` outside the live plugin process.
///
/// The catalog operations run on one isolated catalog-probe process.
/// [trustWorkspace] runs its own short-lived process per folder.
class CursorAcpApi({
  required final AcpLaunchSpec _launchSpec,
  required final AcpProcessFactory _processFactory,
  required final String _pluginId,
}) {
  static const int _maxPages = 50;
  static const String _listAvailableModelsMethod = "cursor/list_available_models";
  static const Duration _trustTimeout = Duration(seconds: 30);

  late final AcpStdioClient _client = AcpStdioClient(
    launchSpec: _launchSpec,
    processFactory: _processFactory,
    logTag: "$_pluginId-catalog",
  );

  AcpInitializeResult? _initializeResult;
  bool _disposed = false;

  Stream<AcpNotification> get notifications => _client.notifications;

  /// Connects and performs Cursor's ACP v1 initialize/authenticate handshake.
  Future<AcpInitializeResult> open({required Duration timeout}) async {
    if (_disposed) throw StateError("CursorAcpApi is disposed");
    final stopwatch = Stopwatch()..start();
    if (!_client.isConnected) {
      await _client.reset(gracefulTimeout: Duration.zero);
      _initializeResult = null;
      await _client.connect().timeout(_remaining(timeout: timeout, stopwatch: stopwatch));
    }
    return _initializeResult ??= await AcpAgentApi(client: _client).initialize(
      clientIdentity: acpDefaultClientIdentity,
      formElicitation: false,
      capabilityMeta: CursorBinary.acpCapabilityMeta,
      authMethodId: CursorBinary.acpAuthMethodId,
      authMethodAllowlist: null,
      timeout: _remaining(timeout: timeout, stopwatch: stopwatch),
    );
  }

  /// Lists every page for the required nullable Cursor cwd filter.
  Future<List<AcpSessionInfo>> listSessions({
    required String? cwd,
    required Duration timeout,
  }) async {
    final api = _initializedApi();
    final stopwatch = Stopwatch()..start();
    final sessions = <AcpSessionInfo>[];
    String? cursor;
    for (var page = 0; page < _maxPages; page++) {
      final result = await api.listSessionsPage(
        cwd: cwd,
        cursor: cursor,
        timeout: _remaining(timeout: timeout, stopwatch: stopwatch),
      );
      sessions.addAll(result.sessions);
      final nextCursor = result.nextCursor;
      if (nextCursor == null || nextCursor.isEmpty) return sessions;
      cursor = nextCursor;
    }
    throw StateError("Cursor session/list exceeded $_maxPages pages");
  }

  /// Reads Cursor's account model catalog without creating a session.
  Future<CursorAvailableModelsDto> listAvailableModels({required Duration timeout}) async {
    final raw = await _initializedApi().client.request(
      method: _listAvailableModelsMethod,
      params: null,
      timeout: timeout,
    );
    return CursorAvailableModelsDto.fromJson(
      raw is Map ? raw.cast<String, dynamic>() : const {},
    );
  }

  /// Loads one existing session and parses its typed ACP result.
  Future<AcpNewSessionResult> loadSession({
    required String sessionId,
    required String cwd,
    required Duration timeout,
  }) => _initializedApi().loadSession(sessionId: sessionId, cwd: cwd, sesoriMcp: null, meta: null, timeout: timeout);

  /// The folder's resolved path, which Cursor checks a session's folder by.
  Future<String> resolveDirectory({required String directory}) => Directory(directory).resolveSymbolicLinks();

  /// Trusts the resolved folder [directory] in Cursor. The binary must be an
  /// absolute path.
  ///
  /// `cursor-agent acp --trust`, started in a folder, writes Cursor's own trust
  /// marker for that folder before it serves, so once that short-lived process
  /// answers `initialize` the folder is trusted for every Cursor process. The
  /// folder is only the working directory, never an argument: on Windows the
  /// agent starts through cmd.exe, which would parse characters such as `&` in
  /// a folder name as commands. Cursor keys the marker by that working
  /// directory but checks a session's resolved path.
  Future<void> trustWorkspace({required String directory}) async {
    // A bare name would be looked up in [directory] first on Windows.
    if (!p.isAbsolute(_launchSpec.command)) {
      throw StateError("Cursor binary ${_launchSpec.command} was not found; not starting it in $directory");
    }
    final client = AcpStdioClient(
      launchSpec: AcpLaunchSpec(
        command: _launchSpec.command,
        args: [..._launchSpec.args, "--trust"],
        cwd: directory,
        includeParentEnvironment: _launchSpec.includeParentEnvironment,
        environment: _launchSpec.environment,
      ),
      processFactory: _processFactory,
      logTag: "$_pluginId-trust",
    );
    try {
      await client.connect();
      await AcpAgentApi(client: client).initializeOnly(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        timeout: _trustTimeout,
      );
    } finally {
      await client.dispose(gracefulTimeout: const Duration(seconds: 2));
    }
  }

  Future<void> reset() async {
    if (_disposed) return;
    _initializeResult = null;
    await _client.reset(gracefulTimeout: Duration.zero);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _initializeResult = null;
    await _client.dispose();
  }

  AcpAgentApi _initializedApi() {
    if (_initializeResult == null || !_client.isConnected) {
      throw StateError("Cursor catalog probe is not initialized");
    }
    return AcpAgentApi(client: _client);
  }

  Duration _remaining({required Duration timeout, required Stopwatch stopwatch}) {
    final remaining = timeout - stopwatch.elapsed;
    if (remaining <= Duration.zero) {
      throw TimeoutException("Cursor catalog probe exceeded its operation deadline");
    }
    return remaining;
  }
}
