import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../models/claude_authentication_exception.dart";
import "../models/claude_pasted_code.dart";
import "../repositories/claude_account_token_repository.dart";
import "../repositories/claude_authentication_repository.dart";

/// Runs one Claude Code login: through the browser when [_repository] gets an
/// address for that, else with a code the user pastes.
///
/// The CLI never exits on its own, so two budgets bound it: the sign-in URL
/// must appear within [_urlBudget], and the CLI must exit (or, for an added
/// account, print its token) within [_overallBudget] of spawning.
///
/// [_accountTokens] is set for an added account: [_repository] then runs
/// `claude setup-token`, and the token it prints is saved through it.
final class ClaudeAuthenticationService({
  required final ClaudeAuthenticationRepository _repository,
  required final ClaudeAccountTokenRepository? _accountTokens,
  required final StartAbortSignal _aborted,
  final Duration _urlBudget = const Duration(seconds: 90),
  final Duration _overallBudget = const Duration(minutes: 10),
}) {
  final Completer<void> _rejectedCode = Completer<void>();

  PluginAuthenticationOperation authenticate() => PluginAuthenticationOperation.browserOrPastedCode(
    events: _events(),
    submitRedirect: _repository.submitRedirect,
    submitCode: _submitCode,
  );

  Stream<PluginAuthenticationBrowserOrPastedCodeEvent> _events() async* {
    try {
      final abort = _aborted.whenAborted.then<Never>((_) => throw const PluginStartAbortedException());
      final elapsed = Stopwatch()..start();
      // `timeout` cancels its timer once a wait settles, so no budget outlives the login.
      final authorizationUri = await _within(
        work: Future.any([_repository.start(), abort]),
        budget: _urlBudget,
        stage: "print a sign-in URL",
      );
      final browser = await Future.any([_repository.browserChallenge(), abort]);
      yield browser == null
          ? PluginAuthenticationPastedCodeChallenge(authorizationUri: authorizationUri)
          : PluginAuthenticationBrowserChallenge(
              authorizationUri: browser.authorizationUri,
              expectedCallbackUri: browser.callbackUri,
            );
      final rejected = _rejectedCode.future.then<Never>(
        (_) => throw ClaudeAuthenticationException(message: "The pasted code is not a code#state pair"),
      );
      if (_accountTokens case final accountTokens?) {
        // The token is all an account needs; the CLI is stopped afterwards
        // whether or not it exits by itself.
        final exitedFirst = _repository.waitForExit().then<String>(
          (exitCode) =>
              throw ClaudeAuthenticationException(message: "Claude Code exited with code $exitCode before a token"),
        );
        final token = await _within(
          work: Future.any([_repository.oauthToken, exitedFirst, abort, rejected]),
          budget: _overallBudget - elapsed.elapsed,
          stage: "print a token",
        );
        await accountTokens.save(token: token);
      } else {
        final exitCode = await _within(
          work: Future.any([_repository.waitForExit(), abort, rejected]),
          budget: _overallBudget - elapsed.elapsed,
          stage: "exit",
        );
        if (exitCode != 0) {
          throw ClaudeAuthenticationException(message: "Claude Code login exited with code $exitCode");
        }
      }
      yield const PluginAuthenticationCompleted(suggestedLabel: null);
    } on PluginStartAbortedException {
      rethrow;
    } on ClaudeAccountOverriddenException catch (error, stackTrace) {
      Log.w("[claude] account sign-in would be overridden", error, stackTrace);
      yield const PluginAuthenticationAccountOverridden();
    } on Object catch (error, stackTrace) {
      Log.w("[claude] login failed; stderr tail:\n${_repository.stderrTail}", error, stackTrace);
      yield const PluginAuthenticationFailed(message: "Claude Code login could not be completed.");
    } finally {
      await _repository.dispose();
    }
  }

  Future<void> _submitCode({required String code}) async {
    final pastedCode = ClaudePastedCode.tryParse(raw: code);
    if (pastedCode == null) {
      // The running exit wait fails the operation, which then stops the CLI.
      _rejectedCode.complete();
      return;
    }
    await _repository.submitCode(code: pastedCode);
  }

  Future<T> _within<T>({required Future<T> work, required Duration budget, required String stage}) =>
      work.timeout(budget, onTimeout: () => throw TimeoutException("Claude Code login did not $stage in time"));
}
