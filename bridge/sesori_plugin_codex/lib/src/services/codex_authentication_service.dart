import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../codex_stdio_app_server_client.dart";
import "../repositories/codex_authentication_repository.dart";

class CodexAuthenticationService({
  required final CodexStdioAppServerClient _client,
  required final CodexAuthenticationRepository _repository,
  required final StartAbortSignal _aborted,
  required final Duration _requestTimeout,

  /// Whether to read the signed-in email as the new account's name.
  required final bool _suggestLabel,
}) {
  late final Future<Never> _abort = _abortOperation();

  Stream<PluginAuthenticationDeviceCodeEvent> authenticate() async* {
    try {
      await _abortable(
        _client.connect(timeout: _requestTimeout),
      );
      final challenge = await _abortable(_repository.start());
      yield PluginAuthenticationDeviceCodeChallenge(
        verificationUri: challenge.verificationUri,
        userCode: challenge.userCode,
      );
      await _abortable(
        Future.any<void>([
          _repository.waitForCompletion(),
          _client.processExit.then<void>((exitCode) {
            if (_aborted.isAborted) {
              throw const PluginStartAbortedException();
            }
            throw CodexAuthenticationException(
              message: "Codex App Server exited during device login",
              cause: StateError(
                "Codex App Server exited with code $exitCode",
              ),
            );
          }),
        ]),
      );
      yield PluginAuthenticationCompleted(suggestedLabel: _suggestLabel ? await _readEmail() : null);
    } on PluginStartAbortedException {
      rethrow;
    } on Object catch (error, stackTrace) {
      final localError = error is CodexAuthenticationException ? error.cause ?? error : error;
      Log.w("[codex] device authentication failed", localError, stackTrace);
      yield const PluginAuthenticationFailed(
        message: "Codex login could not be completed. Retry the login flow.",
      );
    } finally {
      await _repository.dispose();
      await _client.dispose();
    }
  }

  /// The login already succeeded, so a failed read costs only the name.
  Future<String?> _readEmail() async {
    try {
      return await _abortable(_repository.readEmail());
    } on PluginStartAbortedException {
      rethrow;
    } on Object catch (error, stackTrace) {
      Log.w("[codex] could not read the signed-in account", error, stackTrace);
      return null;
    }
  }

  Future<T> _abortable<T>(Future<T> work) {
    if (_aborted.isAborted) {
      return Future<T>.error(const PluginStartAbortedException());
    }
    return Future.any<T>([
      work,
      _abort,
    ]);
  }

  Future<Never> _abortOperation() async {
    await _aborted.whenAborted;
    try {
      await _repository.cancel();
    } on Object catch (error, stackTrace) {
      Log.w("[codex] failed to cancel device authentication", error, stackTrace);
    }
    await _client.dispose();
    throw const PluginStartAbortedException();
  }
}
