import "dart:async";
import "dart:io";

import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";
import "../repositories/added_mcp_servers_repository.dart";
import "../repositories/models/added_mcp_sign_in_result.dart";
import "../repositories/models/plugin_management_result.dart";
import "models/added_mcp_sign_in_outcome.dart";
import "models/added_mcp_sign_in_phase.dart";
import "plugin_authentication_browser_service.dart";

/// Signs the user in to an MCP server added in Sesori: the computer prepares
/// the page, this app shows it in the browser of its own device and hands the
/// address it returns with back, once. That address is never stored or logged.
@lazySingleton
class AddedMcpSignInService({
  required final AddedMcpServersRepository _repository,
  required final PluginAuthenticationBrowserService _browser,
  required final ConnectionService _connection,
}) {
  /// How long the computer waits for the page's return.
  static const Duration _returnLimit = Duration(minutes: 10);

  /// How often a page is asked for while another program has its return port.
  static const int _maxStarts = 3;

  final Map<String, _SignIn> _running = {};

  /// Runs the sign-in [attemptId] for [target] on [computer] to its end.
  Future<AddedMcpSignInOutcome> signIn({
    required OnlyComputer computer,
    required String attemptId,
    required AddedMcpSignInTarget target,
    required void Function({required AddedMcpSignInPhase phase}) onPhase,
  }) async {
    final bridgeId = computer.bridgeId;
    if (bridgeId == null) return const AddedMcpSignInRefused(problem: AddedMcpServerProblem.signInRefused);
    final signIn = _running[attemptId] = _SignIn(
      computer: computer,
      owner: PluginAuthenticationBrowserOwner(
        bridgeId: bridgeId,
        connectionEpoch: 0,
        purpose: PluginAuthenticationBrowserPurpose.mcp,
      ),
    );
    try {
      return await Future.any([
        signIn.cancelled.future,
        _run(signIn: signIn, attemptId: attemptId, target: target, onPhase: onPhase),
      ]);
    } finally {
      if (identical(_running[attemptId], signIn)) _running.remove(attemptId);
    }
  }

  Future<AddedMcpSignInOutcome> _run({
    required _SignIn signIn,
    required String attemptId,
    required AddedMcpSignInTarget target,
    required void Function({required AddedMcpSignInPhase phase}) onPhase,
  }) async {
    for (var starts = 1; ; starts++) {
      final PluginAuthenticationBrowserChallenge challenge;
      final String serverHost;
      switch (await _repository.startSignIn(computer: signIn.computer, attemptId: attemptId, target: target)) {
        case final AddedMcpSignInStarted started:
          challenge = started.challenge;
          serverHost = started.serverHost;
        case AddedMcpSignInNotStarted(:final problem):
          return AddedMcpSignInRefused(problem: problem);
      }
      if (signIn.cancelled.isCompleted) return const AddedMcpSignInCancelled();
      final signInHost = challenge.authorizationUri.host;
      if (signInHost != serverHost && signInHost != signIn.agreedHost) {
        final agreed = signIn.agreed = Completer();
        onPhase(
          phase: AddedMcpSignInElsewhere(signInHost: signInHost, serverHost: serverHost),
        );
        await agreed.future;
        if (signIn.cancelled.isCompleted) return const AddedMcpSignInCancelled();
        signIn.agreedHost = signInHost;
      }
      final result = await _browser.authenticate(
        owner: signIn.owner,
        challenge: challenge,
        // The computer never listens itself, also not for its own desktop app.
        isLocalBridge: false,
        reuseActiveListener: false,
        onPhase: (phase) {
          if (phase == PluginAuthenticationBrowserPhase.waiting && !signIn.cancelled.isCompleted) {
            onPhase(phase: const AddedMcpSignInInBrowser());
          }
        },
        onDetachedFailure: (_) {},
      );
      if (signIn.cancelled.isCompleted) return const AddedMcpSignInCancelled();
      switch (result) {
        case PluginAuthenticationBrowserCaptured(:final callbackUri):
          onPhase(phase: const AddedMcpSignInFinishing());
          return await _finish(signIn: signIn, attemptId: attemptId, returned: callbackUri);
        case PluginAuthenticationBrowserFlowFailed(innerError: SocketException()) when starts < _maxStarts:
          // Another program has the port; the computer picks a new one.
          continue;
        case PluginAuthenticationBrowserFlowFailed(:final innerError, :final stackTrace):
          logw("Signing in to an added MCP server failed in the browser", innerError, stackTrace);
          await _leave(signIn: signIn, attemptId: attemptId);
          return result.retryableWithActiveListener
              ? const AddedMcpSignInPageNotOpened()
              : const AddedMcpSignInRefused(problem: AddedMcpServerProblem.signInRefused);
        case PluginAuthenticationBrowserBusy():
          await _leave(signIn: signIn, attemptId: attemptId);
          return const AddedMcpSignInBrowserBusy();
        case PluginAuthenticationBrowserFlowCancelled() || PluginAuthenticationBrowserDirect():
          await _leave(signIn: signIn, attemptId: attemptId);
          return const AddedMcpSignInCancelled();
      }
    }
  }

  /// Hands [returned] to the computer once it is connected: the connection may
  /// have dropped while the browser was in front.
  Future<AddedMcpSignInOutcome> _finish({
    required _SignIn signIn,
    required String attemptId,
    required Uri returned,
  }) async {
    try {
      await _connection.status
          .firstWhere(
            (status) => status is ConnectionConnected && status.targetBridgeId == signIn.computer.bridgeId,
          )
          .timeout(_returnLimit);
    } on TimeoutException {
      return const AddedMcpSignInRefused(problem: AddedMcpServerProblem.signInExpired);
    }
    if (signIn.cancelled.isCompleted) return const AddedMcpSignInCancelled();
    return switch (await _repository.finishSignIn(
      computer: signIn.computer,
      attemptId: attemptId,
      returned: returned,
    )) {
      AddedMcpSignInFinished() => const AddedMcpSignInDone(),
      AddedMcpSignInNotFinished(:final problem) => AddedMcpSignInRefused(problem: problem),
      AddedMcpSignInFinishUnconfirmed() => const AddedMcpSignInUnconfirmed(),
    };
  }

  /// Opens the page of the sign-in [attemptId]: for the first time once the user
  /// saw where it is, or again after they closed it.
  Future<void> openPage({required String attemptId}) async {
    final signIn = _running[attemptId];
    if (signIn == null) return;
    if (signIn.agreed case final agreed? when !agreed.isCompleted) return agreed.complete();
    await _browser.reopen(owner: signIn.owner);
  }

  /// Ends the sign-in [attemptId], so nothing comes of it.
  Future<void> cancel({required String attemptId}) async {
    final signIn = _running.remove(attemptId);
    if (signIn == null) return;
    signIn.cancelled.complete(const AddedMcpSignInCancelled());
    await _leave(signIn: signIn, attemptId: attemptId);
  }

  Future<void> _leave({required _SignIn signIn, required String attemptId}) async {
    await _browser.cancel(owner: signIn.owner);
    await _repository.cancelSignIn(computer: signIn.computer, attemptId: attemptId);
  }
}

class _SignIn({required final OnlyComputer computer, required final PluginAuthenticationBrowserOwner owner}) {
  final Completer<AddedMcpSignInOutcome> cancelled = Completer();

  /// Completes when the user opens a page that is on another host.
  Completer<void>? agreed;

  /// The host they opened it on.
  String? agreedHost;
}
