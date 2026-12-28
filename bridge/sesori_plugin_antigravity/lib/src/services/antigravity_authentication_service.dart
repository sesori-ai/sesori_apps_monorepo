import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../foundation/antigravity_authentication_budget.dart";
import "../models/antigravity_authentication.dart";
import "../models/antigravity_profile.dart";
import "../models/antigravity_runtime_resolution.dart";
import "../repositories/antigravity_authentication_repository.dart";
import "antigravity_profile_service.dart";
import "antigravity_runtime_service.dart";

/// Runs one Antigravity login as a pasted-code operation.
///
/// The isolated profile and the runtime are prepared within
/// [_preparationBudget]; the sign-in URL must then appear within [_urlBudget],
/// and the CLI must exit within [_overallBudget] of the start.
final class AntigravityAuthenticationService({
  required final AntigravityProfileService _profile,
  required final AntigravityRuntimeService _runtime,
  required final AntigravityAuthenticationRepository _repository,
  required final PlatformTarget _target,
  required final String? _explicitBinaryPath,
  required final String _managedBinaryPath,
  required final Map<String, String> _hostEnvironment,
  required final StartAbortSignal _aborted,
  required final Duration _preparationBudget,
  final Duration _urlBudget = const Duration(seconds: 90),
  final Duration _overallBudget = const Duration(minutes: 10),
}) {
  PluginAuthenticationOperation authenticate() =>
      PluginAuthenticationOperation.pastedCode(events: _events(), submitCode: _repository.submitCode);

  Stream<PluginAuthenticationPastedCodeEvent> _events() async* {
    try {
      final elapsed = Stopwatch()..start();
      final abort = _aborted.whenAborted.then<Never>((_) => throw const PluginStartAbortedException());
      // Preparation checks the signal itself; this future is only raced later.
      abort.ignore();
      final budget = AntigravityAuthenticationBudget(timeout: _preparationBudget, abortSignal: _aborted);
      final profile = await _profile.prepare(hostEnvironment: _hostEnvironment, budget: budget);
      final resolution = await _runtime.resolve(
        explicitBinaryPath: _explicitBinaryPath,
        managedBinaryPath: _managedBinaryPath,
        geminiHome: profile.geminiHome,
        probeEnvironment: profile.environment,
        target: _target,
        timeout: budget.remaining,
        abortSignal: _aborted,
      );
      if (resolution is! AntigravityRuntimeSelected) {
        switch (resolution) {
          case AntigravityRuntimeStorageFailed(:final cause, :final stackTrace):
            Log.w("[antigravity] login runtime inspection failed", cause, stackTrace);
          case AntigravityRuntimeProbeFailed(:final binary, :final cause, :final stackTrace):
            Log.w('[antigravity] login runtime probe failed for "${binary.path}"', cause, stackTrace);
          case AntigravityRuntimeSelected() ||
              AntigravityRuntimeMissing() ||
              AntigravityRuntimeBinaryRejected() ||
              AntigravityRuntimeContractRejected():
        }
        throw AntigravityAuthenticationException(
          message: "No usable Antigravity runtime for login (${resolution.runtimeType})",
          cause: resolution,
        );
      }
      // `timeout` cancels its timer once a wait settles, so no budget outlives the login.
      final authorizationUri = await _within(
        work: Future.any([
          _repository.start(
            binary: resolution.binary,
            geminiHome: profile.geminiHome,
            environment: profile.environment,
          ),
          abort,
        ]),
        budget: _urlBudget,
        stage: "print a sign-in URL",
      );
      if (authorizationUri.scheme != "https" || authorizationUri.host != "accounts.google.com") {
        throw const AntigravityAuthenticationException(message: "Unexpected sign-in URL host", cause: null);
      }
      yield PluginAuthenticationPastedCodeChallenge(authorizationUri: authorizationUri);
      final exitCode = await _within(
        work: Future.any([_repository.waitForExit(), abort]),
        budget: _overallBudget - elapsed.elapsed,
        stage: "exit",
      );
      if (exitCode != 0) {
        throw AntigravityAuthenticationException(message: "Antigravity login exited with code $exitCode", cause: null);
      }
      yield const PluginAuthenticationCompleted(suggestedLabel: null);
    } on PluginStartAbortedException {
      rethrow;
    } on Object catch (error, stackTrace) {
      if (error case AntigravityProfileException(:final cause?)) {
        Log.w("[antigravity] login profile preparation failed", cause, stackTrace);
      }
      Log.w("[antigravity] login failed; output tail:\n${_repository.outputTail}", error, stackTrace);
      yield const PluginAuthenticationFailed(message: "Antigravity login could not be completed.");
    } finally {
      await _repository.dispose();
    }
  }

  Future<T> _within<T>({required Future<T> work, required Duration budget, required String stage}) =>
      work.timeout(budget, onTimeout: () => throw TimeoutException("Antigravity login did not $stage in time"));
}
