import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show PluginAuthenticationRecovery, PluginAuthenticationRequiredException;

import "../muse_binary.dart";

class MuseCatalogProbeApi({required final AcpStdioClient _client}) {
  AcpInitializeResult? _initializeResult;
  bool _disposed = false;

  Stream<AcpNotification> get notifications => _client.notifications;

  Future<AcpInitializeResult> open({required Duration timeout}) async {
    if (_disposed) throw StateError("MuseCatalogProbeApi is disposed");
    final stopwatch = Stopwatch()..start();
    if (!_client.isConnected) {
      await _client.reset(gracefulTimeout: Duration.zero);
      _initializeResult = null;
      await _client.connect().timeout(_remaining(timeout: timeout, stopwatch: stopwatch));
    }
    return _initializeResult ??= await AcpAgentApi(client: _client).initializeWithoutAuthentication(
      clientIdentity: acpDefaultClientIdentity,
      formElicitation: false,
      capabilityMeta: null,
      timeout: _remaining(timeout: timeout, stopwatch: stopwatch),
    );
  }

  /// Muse refuses `session/new` with `auth_required` while logged out, which
  /// becomes the local-login failure.
  Future<AcpNewSessionResult> newSession({required String cwd, required Duration timeout}) async {
    try {
      return await _api().newSession(cwd: cwd, sesoriMcp: null, meta: null, timeout: timeout);
    } on AcpRpcException catch (error) {
      if (error.method != "<response>" || error.code != MuseBinary.authRequiredErrorCode) rethrow;
      throw PluginAuthenticationRequiredException(
        operation: AcpMethods.sessionNew,
        actionHint: MuseBinary.loginActionHint,
        recovery: PluginAuthenticationRecovery.login,
        message: "Muse Code is not logged in",
        cause: error,
      );
    }
  }

  Future<AcpNewSessionResult?> setConfigOption({
    required String sessionId,
    required String configId,
    required String value,
    required Duration timeout,
  }) => _api().setConfigOption(sessionId: sessionId, configId: configId, value: value, timeout: timeout);

  Future<void> settle() async {
    _initializeResult = null;
    await _client.reset(gracefulTimeout: Duration.zero);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _initializeResult = null;
    await _client.dispose();
  }

  AcpAgentApi _api() {
    if (_initializeResult == null || !_client.isConnected) {
      throw StateError("Muse Code catalog probe is not initialized");
    }
    return AcpAgentApi(client: _client);
  }

  Duration _remaining({required Duration timeout, required Stopwatch stopwatch}) {
    final remaining = timeout - stopwatch.elapsed;
    if (remaining <= Duration.zero) throw TimeoutException("Muse Code catalog probe exceeded its deadline");
    return remaining;
  }
}
