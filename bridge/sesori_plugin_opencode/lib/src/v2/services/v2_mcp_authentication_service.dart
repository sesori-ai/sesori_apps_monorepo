import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../models/v2_mcp_authentication.dart";
import "../repositories/opencode_v2_repository.dart";

sealed class const _Ownership();
final class const _Idle() extends _Ownership;
final class const _Running({required final _V2McpLogin login}) extends _Ownership;
final class const _Disposed() extends _Ownership;

/// Owns native resources; cross-client exclusion belongs to the headless owner.
class V2McpAuthenticationService({
  required final OpenCodeV2Repository _repository,
  required final Duration _pollInterval,
}) {
  _Ownership _ownership = const _Idle();

  Future<PluginMcpAuthenticationOperation> begin({
    required String directory,
    required PluginMcpServerTarget target,
  }) async {
    if (_ownership is _Disposed) throw StateError("OpenCode runtime has stopped");
    final native = await _repository.prepareMcpAuthentication(directory: directory, name: target.serverKey);
    final login = _V2McpLogin(repository: _repository, target: native, pollInterval: _pollInterval);
    return login.operation(
      activate: () {
        if (_ownership is _Disposed) throw StateError("OpenCode runtime stopped before MCP login");
        _ownership = _Running(login: login);
        unawaited(
          login.done.whenComplete(() {
            if (_ownership case _Running(login: final current) when identical(current, login)) {
              _ownership = const _Idle();
            }
          }),
        );
      },
    );
  }

  Future<PluginMcpActionEffectScope> forget({required String directory, required PluginMcpServerTarget target}) async {
    if (_ownership is _Disposed) throw StateError("OpenCode runtime has stopped");
    await _repository.forgetMcpAuthentication(directory: directory, name: target.serverKey);
    return PluginMcpActionEffectScope.harness;
  }

  Future<void> dispose() async {
    final previous = _ownership;
    _ownership = const _Disposed();
    if (previous case _Running(:final login)) await login.retire();
  }
}

sealed class const _LoginState();
final class const _Unactivated() extends _LoginState;
final class const _Preparing() extends _LoginState;
final class const _Active({required final V2McpAuthenticationAttempt attempt}) extends _LoginState;
final class const _Retired() extends _LoginState;

sealed class const _Cancellation();
final class const _NotCancelling() extends _Cancellation;
final class const _Removing({required final Completer<void> result}) extends _Cancellation;
final class const _Settling({required final Completer<void> result}) extends _Cancellation;

final class _V2McpLogin({
  required final OpenCodeV2Repository _repository,
  required final V2McpAuthenticationTarget _target,
  required final Duration _pollInterval,
}) {
  /// OpenCode answers a start only once the MCP server has answered it, so a
  /// server that never does would otherwise hold the sign-in for good.
  static const _startTimeout = Duration(seconds: 90);

  _LoginState _state = const _Unactivated();
  final _started = Completer<V2McpAuthenticationAttempt?>();
  final _done = Completer<void>();
  late final StreamController<PluginMcpAuthenticationEvent> _events;
  _Cancellation _cancellation = const _NotCancelling();

  Future<void> get done => _done.future;

  PluginMcpCancelableAuthentication operation({required void Function() activate}) {
    _events = StreamController(
      onListen: () {
        if (_state is _Retired) return;
        try {
          activate();
          _state = const _Preparing();
          unawaited(_run());
        } on Object catch (error, stackTrace) {
          _finish(
            event: _failure(error: error, stackTrace: stackTrace),
          );
        }
      },
      onCancel: _cancel,
    );
    return PluginMcpCancelableAuthentication(
      effectScope: PluginMcpActionEffectScope.harness,
      events: _events.stream,
      submitCallback: _submitCallback,
      cancel: _cancel,
    );
  }

  Future<void> _run() async {
    final startLimit = Timer(_startTimeout, _giveUpStart);
    try {
      final attempt = await _repository.startMcpAuthentication(target: _target);
      _started.complete(attempt);
      if (_state is _Retired) return;
      _state = _Active(attempt: attempt);
      if (attempt case V2McpAuthenticationReady(:final challenge)) {
        _events.add(
          PluginMcpAuthenticationChallenge(
            authorizationUri: challenge.authorizationUri,
            expectedCallbackUri: challenge.callbackUri,
          ),
        );
      }
    } on Object catch (error, stackTrace) {
      // Without a challenge no sign-in page was opened, so nothing can still
      // complete here, whatever the native side made of the request.
      _finish(
        event: _failure(error: error, stackTrace: stackTrace),
      );
    } finally {
      startLimit.cancel();
      if (!_started.isCompleted) _started.complete(null);
    }
    if (_state case _Active(attempt: V2McpAuthenticationInvalid())) {
      // An unusable challenge still owns the returned native attempt.
      unawaited(
        _cancel().catchError((Object error, StackTrace stackTrace) {
          Log.w(
            "[opencode-v2] Invalid MCP challenge cleanup failed for ${_target.integrationId}",
            V2McpAuthenticationException(innerError: error),
            stackTrace,
          );
        }),
      );
    }
    for (var state = _state; state is _Active; state = _state) {
      final attempt = state.attempt;
      try {
        final observation = await _repository.getMcpAuthenticationStatus(target: _target, attemptId: attempt.attemptId);
        if (_state is _Retired) return;
        if (observation case V2McpAuthenticationTerminal(:final event)) {
          _finish(event: event);
          return;
        }
        if (observation case V2McpAuthenticationRemoved(:final innerError, :final stackTrace)
            when _cancellation is! _Removing) {
          _finish(
            event: _failure(error: innerError, stackTrace: stackTrace),
          );
          return;
        }
        if (observation is V2McpAuthenticationUnknown) {
          Log.w("[opencode-v2] Unknown MCP attempt status for ${_target.integrationId}; retaining native ownership");
        }
      } on Object catch (error, stackTrace) {
        if (_state is _Retired) return;
        Log.w(
          "[opencode-v2] MCP status failed for ${_target.integrationId}; retaining native ownership",
          V2McpAuthenticationException(innerError: error),
          stackTrace,
        );
      }
      await Future.any<void>([Future<void>.delayed(_pollInterval), done]);
    }
  }

  void _giveUpStart() {
    if (_state is! _Preparing) return;
    _finish(
      event: _failure(
        error: TimeoutException("OpenCode did not answer the MCP sign-in start", _startTimeout),
        stackTrace: StackTrace.current,
      ),
    );
    unawaited(_cancelLateStart());
  }

  Future<void> _cancelLateStart() async {
    try {
      if (await _started.future case final attempt?) await _retireNative(attempt: attempt);
    } on Object catch (error, stackTrace) {
      Log.w(
        "[opencode-v2] Late MCP start cleanup failed for ${_target.integrationId}",
        V2McpAuthenticationException(innerError: error),
        stackTrace,
      );
    }
  }

  Future<void> _submitCallback({required Uri callbackUri}) async {
    if (_state case _Active(attempt: V2McpAuthenticationReady(:final challenge))) {
      return await _repository.submitMcpCallback(challenge: challenge, callbackUri: callbackUri);
    }
    throw PluginMcpAuthenticationCallbackRejectedException(innerError: StateError("No active OpenCode MCP challenge"));
  }

  Future<void> _cancel() {
    switch (_cancellation) {
      case _Removing(:final result) || _Settling(:final result):
        return result.future;
      case _NotCancelling():
        final result = Completer<void>();
        _cancellation = _Removing(result: result);
        unawaited(
          _cancelNative(result: result).then(
            (_) {
              _cancellation = const _NotCancelling();
              result.complete();
            },
            onError: (Object error, StackTrace stackTrace) {
              _cancellation = const _NotCancelling();
              result.completeError(error, stackTrace);
            },
          ),
        );
        return result.future;
    }
  }

  Future<void> _cancelNative({required Completer<void> result}) async {
    if (_state is _Retired) return;
    if (_state is _Unactivated) {
      _finish(event: null);
      return;
    }
    await Future.any<void>([_started.future, done]);
    if (_state is _Retired) return;
    if (_state case _Active(:final attempt)) {
      final before = await _repository.getMcpAuthenticationStatus(target: _target, attemptId: attempt.attemptId);
      if (_state is _Retired) return;
      if (before case V2McpAuthenticationTerminal(:final event)) {
        _finish(event: event);
        return;
      }
      if (before case V2McpAuthenticationRemoved(:final innerError, :final stackTrace)) {
        Error.throwWithStackTrace(V2McpAuthenticationException(innerError: innerError), stackTrace);
      }
      await _repository.cancelMcpAuthentication(target: _target, attemptId: attempt.attemptId);
      if (_state is _Retired) return;
      final observation = await _repository.getMcpAuthenticationStatus(target: _target, attemptId: attempt.attemptId);
      if (_state is _Retired) return;
      if (observation case V2McpAuthenticationTerminal(:final event)) _finish(event: event);
      if (observation is V2McpAuthenticationRemoved) {
        _finish(
          event: switch (attempt) {
            V2McpAuthenticationInvalid(:final cause, :final stackTrace) => _failure(
              error: cause,
              stackTrace: stackTrace,
            ),
            V2McpAuthenticationReady() => null,
          },
        );
      }
      // Native cancellation is a no-op while a credential is persisting. Keep
      // polling and let its terminal outcome win instead of reporting cancelled.
      _cancellation = _Settling(result: result);
      await done;
      return;
    }
    throw V2McpAuthenticationException(innerError: StateError("Native start has no acknowledged attempt handle"));
  }

  Future<void> retire() async {
    if (_state is _Retired) return;
    final previous = _state;
    _finish(
      event: _failure(error: StateError("OpenCode runtime stopped"), stackTrace: StackTrace.current),
    );
    try {
      // Bound the entire teardown, including a start reply still in flight,
      // while the native HTTP client is still available for cleanup.
      await (() async {
        final attempt = switch (previous) {
          _Active(:final attempt) => attempt,
          _Unactivated() || _Preparing() || _Retired() => await _started.future,
        };
        if (attempt == null) throw StateError("Native start has no acknowledged attempt handle");
        await _retireNative(attempt: attempt);
      })().timeout(const Duration(seconds: 3));
    } on Object catch (error, stackTrace) {
      Log.w(
        "[opencode-v2] Runtime MCP cleanup uncertain for ${_target.integrationId}",
        V2McpAuthenticationException(innerError: error),
        stackTrace,
      );
    }
  }

  Future<void> _retireNative({required V2McpAuthenticationAttempt attempt}) async {
    await _repository.cancelMcpAuthentication(target: _target, attemptId: attempt.attemptId);
    final observation = await _repository.getMcpAuthenticationStatus(target: _target, attemptId: attempt.attemptId);
    if (observation is! V2McpAuthenticationTerminal && observation is! V2McpAuthenticationRemoved) {
      throw StateError("Native MCP attempt still exists after runtime cleanup");
    }
  }

  PluginMcpAuthenticationFailed _failure({required Object error, required StackTrace stackTrace}) =>
      PluginMcpAuthenticationFailed(
        reason: PluginMcpAuthenticationFailureReason.nativeFailure,
        cause: V2McpAuthenticationException(innerError: error),
        causeStackTrace: stackTrace,
      );

  void _finish({required PluginMcpAuthenticationEvent? event}) {
    if (_state is _Retired) return;
    _state = const _Retired();
    _events.onCancel = null;
    if (event != null) _events.add(event);
    unawaited(_events.close());
    _done.complete();
  }
}
