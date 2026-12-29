import "dart:async";
import "dart:convert";
import "dart:math";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:rxdart/rxdart.dart";

import "../foundation/io/plugin_authentication_loopback_server.dart";
import "../foundation/platform/plugin_authentication_browser.dart";
import "../logging/logging.dart";
import "../platform/lifecycle_source.dart";
import "../repositories/models/plugin_management_result.dart";

const pluginAuthenticationCallbackScheme = "com.sesori.auth";
const _callbackHost = "complete";

/// How long an open page can still lead back to the app after the computer stopped waiting for it.
const _lateReturnLimit = Duration(minutes: 15);

enum PluginAuthenticationBrowserPhase() {
  opening,
  waiting,
}

enum PluginAuthenticationBrowserPurpose() {
  provider,
  mcp,
}

/// An identity handle for one sign-in on one bridge connection. Retain it for retry and cleanup.
final class PluginAuthenticationBrowserOwner({
  required final String bridgeId,
  required final int connectionEpoch,
  required final PluginAuthenticationBrowserPurpose purpose,
}) {
  @override
  String toString() => "PluginAuthenticationBrowserOwner";
}

sealed class const PluginAuthenticationBrowserFlowResult();

final class const PluginAuthenticationBrowserBusy() extends PluginAuthenticationBrowserFlowResult;

final class const PluginAuthenticationBrowserDirect() extends PluginAuthenticationBrowserFlowResult;

final class const PluginAuthenticationBrowserCaptured({required final Uri callbackUri})
    extends PluginAuthenticationBrowserFlowResult;

final class const PluginAuthenticationBrowserFlowCancelled() extends PluginAuthenticationBrowserFlowResult;

final class const PluginAuthenticationBrowserFlowFailed({
  // The owner retains this cause for diagnostics. Presentation must never expose it.
  required final Object innerError,
  required final StackTrace stackTrace,
  required final bool retryableWithActiveListener,
}) extends PluginAuthenticationBrowserFlowResult;

/// The callback listener stopped and could not start again, so the open sign-in page can no longer return.
final class const PluginAuthenticationListenerLostException({required final Object innerError}) implements Exception {
  @override
  String toString() => "Authentication callback listener was lost";
}

/// Owns browser mode, callback listener lifetime, nonce validation, retry, and cleanup.
///
/// A flow has no time limit of its own: its owner ends it, or leaves it with [discardReturn], once the computer stops
/// waiting.
@lazySingleton
class PluginAuthenticationBrowserService({
  required PluginAuthenticationLoopbackServer loopbackServer,
  required PluginAuthenticationBrowser browser,
  required LifecycleSource lifecycleSource,
  @ignoreParam @visibleForTesting final DateTime Function() _now = DateTime.now,
}) {
  final PluginAuthenticationLoopbackServer _loopbackServer = loopbackServer;
  final PluginAuthenticationBrowser _browser = browser;
  final LifecycleSource _lifecycleSource = lifecycleSource;
  final Random _random = Random.secure();
  _PluginAuthenticationBrowserOperation? _active;

  Future<PluginAuthenticationBrowserFlowResult> authenticate({
    required PluginAuthenticationBrowserOwner owner,
    required PluginAuthenticationBrowserChallenge challenge,
    required bool isLocalBridge,
    required bool reuseActiveListener,
    required void Function(PluginAuthenticationBrowserPhase phase) onPhase,
    required void Function(PluginAuthenticationBrowserFlowFailed failure) onDetachedFailure,
  }) async {
    final left = _active;
    if (left != null && left.lateUntil != null) await _finishLate(operation: left);
    final active = _active;
    if (active != null && (!identical(active.owner, owner) || !reuseActiveListener || active.finishing != null)) {
      return const PluginAuthenticationBrowserBusy();
    }
    late final _PluginAuthenticationBrowserOperation operation;
    if (reuseActiveListener) {
      final active = _active;
      if (active == null || active.challenge != challenge || active.session == null || active.ended.isCompleted) {
        return PluginAuthenticationBrowserFlowFailed(
          innerError: PluginAuthenticationBrowserFailureReason.callbackListenerInactive,
          stackTrace: StackTrace.current,
          retryableWithActiveListener: false,
        );
      }
      operation = active
        ..reportDetachedFailure = false
        ..onDetachedFailure = onDetachedFailure;
    } else {
      operation = _PluginAuthenticationBrowserOperation(
        owner: owner,
        challenge: challenge,
        bounceUri: isLocalBridge
            ? null
            : Uri(
                scheme: pluginAuthenticationCallbackScheme,
                host: _callbackHost,
                pathSegments: [
                  base64UrlEncode(List<int>.generate(24, (_) => _random.nextInt(256))).replaceAll("=", ""),
                ],
              ),
        onDetachedFailure: onDetachedFailure,
      );
      _active = operation;
    }
    onPhase(PluginAuthenticationBrowserPhase.opening);

    if (isLocalBridge) {
      final result = await _openDirect(operation: operation);
      if (result is PluginAuthenticationBrowserDirect && !operation.ended.isCompleted) {
        // The native bridge owns this callback port. Its owner releases the browser on native settlement.
        operation.reportDetachedFailure = true;
        return result;
      }
      return await _finish(operation: operation, result: result);
    }

    if (operation.session == null) {
      final bindResult = await _bind(operation: operation);
      if (bindResult != null) return bindResult;
    }

    final result = await _openRemote(operation: operation, onPhase: onPhase);
    if (result case PluginAuthenticationBrowserFlowFailed(retryableWithActiveListener: true)) {
      operation.reportDetachedFailure = true;
      return result;
    }
    return await _finish(operation: operation, result: result);
  }

  /// Shows the owner's sign-in page again, for when the user closed the first one; the app can't tell.
  /// The first open keeps owning the callback and the flow result.
  Future<void> reopen({required PluginAuthenticationBrowserOwner owner}) async {
    final active = _active;
    if (active == null || !identical(active.owner, owner) || active.ended.isCompleted) return;
    final result = await _browser.open(
      authorizationUri: active.challenge.authorizationUri,
      callbackScheme: pluginAuthenticationCallbackScheme,
    );
    switch (result) {
      case PluginAuthenticationBrowserReturned() when !active.reopenedReturn.isCompleted:
        // The flow still waits on the first page; its return checks this one like its own.
        active.reopenedReturn.complete(result);
      case PluginAuthenticationBrowserFailed(:final innerError, :final stackTrace):
        loge("Reopening the sign-in page failed", innerError, stackTrace);
      case PluginAuthenticationBrowserOpened() ||
          PluginAuthenticationBrowserReturned() ||
          PluginAuthenticationBrowserCancelled():
        break;
    }
  }

  Future<PluginAuthenticationBrowserFlowResult?> _bind({
    required _PluginAuthenticationBrowserOperation operation,
  }) async {
    final binding = _loopbackServer
        .bind(
          expectedCallbackUri: operation.challenge.expectedCallbackUri,
          expectedState: authenticationState(uri: operation.challenge.authorizationUri),
          bounceUri: _browser.returnsToApp ? operation.bounceUri : null,
        )
        .then<_BindingResult>(
          (session) => _BindingSucceeded(session: session),
          onError: (Object error, StackTrace stackTrace) => _BindingFailed(error: error, stackTrace: stackTrace),
        );
    final outcome = await Future.any<_BindingWaitResult>([
      binding.then<_BindingWaitResult>((result) => _BindingCompleted(result: result)),
      operation.ended.future.then<_BindingWaitResult>((result) => _BindingOperationEnded(result: result)),
    ]);
    switch (outcome) {
      case _BindingOperationEnded(:final result):
        unawaited(_closeLateBinding(binding: binding, operation: operation));
        return result;
      case _BindingCompleted(result: _BindingFailed(:final error, :final stackTrace)):
        final failure = PluginAuthenticationBrowserFlowFailed(
          innerError: error,
          stackTrace: stackTrace,
          retryableWithActiveListener: false,
        );
        return await _finish(operation: operation, result: failure);
      case _BindingCompleted(result: _BindingSucceeded(:final session)):
        if (!identical(_active, operation) || operation.ended.isCompleted) {
          final result = operation.ended.isCompleted
              ? await operation.ended.future
              : const PluginAuthenticationBrowserFlowCancelled();
          final closeFailure = await _closeSession(session: session);
          return closeFailure ?? result;
        }
        operation.session = session;
        _listenAgainOnReturn(operation: operation, session: session);
        unawaited(
          session.callback.then<void>(
            (_) {},
            onError: (Object error, StackTrace stackTrace) =>
                _loseListener(operation: operation, error: error, stackTrace: stackTrace),
          ),
        );
        return null;
    }
  }

  /// The system may take a suspended app's listener away, so coming back from another app starts it again.
  void _listenAgainOnReturn({
    required _PluginAuthenticationBrowserOperation operation,
    required PluginAuthenticationLoopbackSession session,
  }) {
    var away = false;
    operation.followLifecycle(
      subscription: _lifecycleSource.lifecycleStateStream.listen((state) {
        switch (state) {
          case LifecycleState.hidden || LifecycleState.paused:
            away = true;
          case LifecycleState.resumed:
            final lateUntil = operation.lateUntil;
            if (lateUntil != null && !_now().isBefore(lateUntil)) {
              // A suspended app's timer may be behind.
              unawaited(_finishLate(operation: operation));
            } else if (away) {
              unawaited(session.listenAgain());
            }
            away = false;
          case LifecycleState.inactive || LifecycleState.detached:
            break;
        }
      }),
    );
  }

  Future<void> _closeLateBinding({
    required Future<_BindingResult> binding,
    required _PluginAuthenticationBrowserOperation operation,
  }) async {
    final result = await binding;
    if (result case _BindingSucceeded(:final session)) {
      final failure = await _closeSession(session: session);
      if (failure != null) operation.onDetachedFailure(failure);
    }
  }

  Future<PluginAuthenticationBrowserFlowResult> _openDirect({
    required _PluginAuthenticationBrowserOperation operation,
  }) async {
    final browser = _browser
        .open(
          authorizationUri: operation.challenge.authorizationUri,
          callbackScheme: pluginAuthenticationCallbackScheme,
        )
        .then<PluginAuthenticationBrowserResult>(
          (result) => result,
          onError: (Object error, StackTrace stackTrace) =>
              PluginAuthenticationBrowserFailed(innerError: error, stackTrace: stackTrace),
        );
    final outcome = await _waitFor(future: browser, operation: operation);
    return switch (outcome) {
      _OperationEnded(:final result) => result,
      _OperationValue(value: PluginAuthenticationBrowserOpened() || PluginAuthenticationBrowserReturned()) =>
        const PluginAuthenticationBrowserDirect(),
      _OperationValue(value: PluginAuthenticationBrowserCancelled()) =>
        const PluginAuthenticationBrowserFlowCancelled(),
      _OperationValue(value: PluginAuthenticationBrowserFailed(:final innerError, :final stackTrace)) =>
        PluginAuthenticationBrowserFlowFailed(
          innerError: innerError,
          stackTrace: stackTrace,
          retryableWithActiveListener: false,
        ),
    };
  }

  Future<PluginAuthenticationBrowserFlowResult> _openRemote({
    required _PluginAuthenticationBrowserOperation operation,
    required void Function(PluginAuthenticationBrowserPhase phase) onPhase,
  }) async {
    final session = operation.session;
    if (session == null) {
      return PluginAuthenticationBrowserFlowFailed(
        innerError: PluginAuthenticationBrowserFailureReason.callbackListenerUnavailable,
        stackTrace: StackTrace.current,
        retryableWithActiveListener: false,
      );
    }
    final callback = session.callback.then<_CallbackResult>(
      (uri) => _CallbackReceived(uri: uri),
      onError: (Object error, StackTrace stackTrace) => _CallbackFailed(error: error, stackTrace: stackTrace),
    );
    final browser = _browser
        .open(
          authorizationUri: operation.challenge.authorizationUri,
          callbackScheme: pluginAuthenticationCallbackScheme,
        )
        .then<PluginAuthenticationBrowserResult>(
          (result) => result,
          onError: (Object error, StackTrace stackTrace) =>
              PluginAuthenticationBrowserFailed(innerError: error, stackTrace: stackTrace),
        );
    onPhase(PluginAuthenticationBrowserPhase.waiting);

    final browserOutcome = await _waitFor(
      future: Future.any([browser, operation.reopenedReturn.future]),
      operation: operation,
    );
    final PluginAuthenticationBrowserResult browserResult;
    switch (browserOutcome) {
      case _OperationEnded(:final result):
        return result;
      case _OperationValue(:final value):
        browserResult = value;
    }
    if (_browser.returnsToApp) {
      switch (browserResult) {
        case PluginAuthenticationBrowserCancelled():
          return const PluginAuthenticationBrowserFlowCancelled();
        case PluginAuthenticationBrowserReturned(:final callbackUri) when callbackUri == operation.bounceUri:
          break;
        case PluginAuthenticationBrowserFailed(:final innerError, :final stackTrace):
          return PluginAuthenticationBrowserFlowFailed(
            innerError: innerError,
            stackTrace: stackTrace,
            retryableWithActiveListener: true,
          );
        case PluginAuthenticationBrowserOpened() || PluginAuthenticationBrowserReturned():
          return PluginAuthenticationBrowserFlowFailed(
            innerError: PluginAuthenticationBrowserFailureReason.invalidNativeReturn,
            stackTrace: StackTrace.current,
            retryableWithActiveListener: false,
          );
      }
    } else {
      switch (browserResult) {
        case PluginAuthenticationBrowserOpened():
          break;
        case PluginAuthenticationBrowserCancelled():
          return const PluginAuthenticationBrowserFlowCancelled();
        case PluginAuthenticationBrowserFailed(:final innerError, :final stackTrace):
          return PluginAuthenticationBrowserFlowFailed(
            innerError: innerError,
            stackTrace: stackTrace,
            retryableWithActiveListener: true,
          );
        case PluginAuthenticationBrowserReturned():
          return PluginAuthenticationBrowserFlowFailed(
            innerError: PluginAuthenticationBrowserFailureReason.unexpectedExternalReturn,
            stackTrace: StackTrace.current,
            retryableWithActiveListener: false,
          );
      }
    }

    final callbackOutcome = await _waitFor(future: callback, operation: operation);
    return switch (callbackOutcome) {
      _OperationEnded(:final result) => result,
      _OperationValue(value: _CallbackReceived(:final uri)) when uri != null => PluginAuthenticationBrowserCaptured(
        callbackUri: uri,
      ),
      _OperationValue(value: _CallbackReceived()) => PluginAuthenticationBrowserFlowFailed(
        innerError: PluginAuthenticationBrowserFailureReason.callbackListenerClosed,
        stackTrace: StackTrace.current,
        retryableWithActiveListener: false,
      ),
      _OperationValue(value: _CallbackFailed(:final error, :final stackTrace)) => PluginAuthenticationBrowserFlowFailed(
        innerError: error,
        stackTrace: stackTrace,
        retryableWithActiveListener: false,
      ),
    };
  }

  Future<_OperationWaitResult<T>> _waitFor<T>({
    required Future<T> future,
    required _PluginAuthenticationBrowserOperation operation,
  }) => Future.any([
    future.then<_OperationWaitResult<T>>((value) => _OperationValue(value: value)),
    operation.ended.future.then<_OperationWaitResult<T>>((result) => _OperationEnded(result: result)),
  ]);

  Future<PluginAuthenticationBrowserFlowFailed?> cancel({required PluginAuthenticationBrowserOwner owner}) async {
    final operation = _active;
    if (operation == null || !identical(operation.owner, owner)) return null;
    final result = await _finish(
      operation: operation,
      result: const PluginAuthenticationBrowserFlowCancelled(),
    );
    return result is PluginAuthenticationBrowserFlowFailed ? result : null;
  }

  /// The computer no longer waits, but the page may still be open: its return then only leads the user back to the app.
  /// Ends when the page closes, with [cancel], with the next sign-in, or after [_lateReturnLimit].
  void discardReturn({required PluginAuthenticationBrowserOwner owner}) {
    final operation = _active;
    if (operation == null || !identical(operation.owner, owner) || operation.lateUntil != null) return;
    operation.lateUntil = _now().add(_lateReturnLimit);
    final session = operation.session;
    // Without a listener or a page of this app, nothing can return.
    if (session == null || operation.reportDetachedFailure) {
      unawaited(_finishLate(operation: operation));
      return;
    }
    session.discardReturn();
    operation.lateTimer = Timer(_lateReturnLimit, () => unawaited(_finishLate(operation: operation)));
  }

  Future<void> _finishLate({required _PluginAuthenticationBrowserOperation operation}) async {
    final result = await _finish(operation: operation, result: const PluginAuthenticationBrowserFlowCancelled());
    if (result case PluginAuthenticationBrowserFlowFailed(:final innerError, :final stackTrace)) {
      loge("Stopping a sign-in listener failed", innerError, stackTrace);
    }
  }

  Future<void> _loseListener({
    required _PluginAuthenticationBrowserOperation operation,
    required Object error,
    required StackTrace stackTrace,
  }) async {
    if (!identical(_active, operation) || operation.ended.isCompleted) return;
    final result = await _finish(
      operation: operation,
      result: PluginAuthenticationBrowserFlowFailed(
        innerError: PluginAuthenticationListenerLostException(innerError: error),
        stackTrace: stackTrace,
        retryableWithActiveListener: false,
      ),
    );
    if (operation.reportDetachedFailure && result is PluginAuthenticationBrowserFlowFailed) {
      operation.onDetachedFailure(result);
    }
  }

  Future<PluginAuthenticationBrowserFlowResult> _finish({
    required _PluginAuthenticationBrowserOperation operation,
    required PluginAuthenticationBrowserFlowResult result,
  }) {
    final finishing = operation.finishing;
    if (finishing != null) return finishing;
    final future = _finishOnce(operation: operation, result: result);
    operation.finishing = future;
    return future;
  }

  Future<PluginAuthenticationBrowserFlowResult> _finishOnce({
    required _PluginAuthenticationBrowserOperation operation,
    required PluginAuthenticationBrowserFlowResult result,
  }) async {
    operation.stopFollowingLifecycle();
    operation.lateTimer?.cancel();
    final session = operation.session;
    final closeFailure = session == null ? null : await _closeSession(session: session);
    if (identical(_active, operation)) _active = null;
    final finalResult = closeFailure ?? result;
    if (!operation.ended.isCompleted) operation.ended.complete(finalResult);
    return finalResult;
  }

  Future<PluginAuthenticationBrowserFlowFailed?> _closeSession({
    required PluginAuthenticationLoopbackSession session,
  }) async {
    try {
      await session.close();
      return null;
    } on Object catch (error, stackTrace) {
      return PluginAuthenticationBrowserFlowFailed(
        innerError: error,
        stackTrace: stackTrace,
        retryableWithActiveListener: false,
      );
    }
  }
}

class _PluginAuthenticationBrowserOperation({
  required final PluginAuthenticationBrowserOwner owner,
  required final PluginAuthenticationBrowserChallenge challenge,
  required final Uri? bounceUri,
  required void Function(PluginAuthenticationBrowserFlowFailed failure) onDetachedFailure,
}) {
  PluginAuthenticationLoopbackSession? session;
  final CompositeSubscription _lifecycle = CompositeSubscription();
  final Completer<PluginAuthenticationBrowserFlowResult> ended = Completer();

  /// A reopened page's return to the app, which stands in for the first page's.
  final Completer<PluginAuthenticationBrowserResult> reopenedReturn = Completer();
  Future<PluginAuthenticationBrowserFlowResult>? finishing;
  bool reportDetachedFailure = false;

  /// When a page the computer no longer waits for stops leading back to the app; null while the computer waits.
  DateTime? lateUntil;
  Timer? lateTimer;
  void Function(PluginAuthenticationBrowserFlowFailed failure) onDetachedFailure = onDetachedFailure;

  void followLifecycle({required StreamSubscription<LifecycleState> subscription}) => _lifecycle.add(subscription);
  void stopFollowingLifecycle() => unawaited(_lifecycle.cancel());
}

sealed class _BindingResult();

final class _BindingSucceeded({required final PluginAuthenticationLoopbackSession session}) extends _BindingResult;

final class _BindingFailed({required final Object error, required final StackTrace stackTrace}) extends _BindingResult;

sealed class _BindingWaitResult();

final class _BindingCompleted({required final _BindingResult result}) extends _BindingWaitResult;

final class _BindingOperationEnded({required final PluginAuthenticationBrowserFlowResult result})
    extends _BindingWaitResult;

sealed class _OperationWaitResult<T>();

final class _OperationValue<T>({required final T value}) extends _OperationWaitResult<T>;

final class _OperationEnded<T>({required final PluginAuthenticationBrowserFlowResult result})
    extends _OperationWaitResult<T>;

sealed class _CallbackResult();

final class _CallbackReceived({required final Uri? uri}) extends _CallbackResult;

final class _CallbackFailed({required final Object error, required final StackTrace stackTrace})
    extends _CallbackResult;
