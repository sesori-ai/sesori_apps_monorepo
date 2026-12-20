import 'dart:async';

import 'package:meta/meta.dart';
import 'package:rxdart/rxdart.dart';
import 'package:sesori_plugin_interface/sesori_plugin_interface.dart' show Log;

import '../formatters/update_message_formatter.dart';
import '../formatters/update_output_formatter.dart';
import '../foundation/github_rate_limit_exception.dart';
import '../foundation/update_policy.dart';
import '../models/release_info.dart';
import '../models/update_apply_outcome.dart';
import '../models/update_cycle_outcome.dart';
import '../models/update_install_result.dart';
import '../models/update_result.dart';
import '../repositories/release_repository.dart';
import '../repositories/update_log_repository.dart';
import 'update_apply_service.dart';
import 'update_install_service.dart';

/// Periodic + startup update coordinator.
///
/// On start (and every 4h) it checks for a newer eligible release, stages it via
/// [UpdateInstallService], and delegates the in-place swap to [UpdateApplyService].
/// It never relaunches — the swapped binary takes effect on the next launch.
/// Benign conditions (no newer
/// release, offline, rate-limited, disabled) stay quiet; genuine failures are
/// surfaced on stderr (branded, not gated by `--log-level`) and the durable
/// update log.
///
/// [runNow] runs the same cycle on a user's request (a client's "Check for
/// updates"), sharing a cycle already in flight.
class UpdateService({
  required final ReleaseRepository _releaseRepository,
  required final UpdateInstallService _updateInstallService,
  required final UpdateApplyService _updateApplyService,
  required final UpdateLogRepository _logRepository,
  required final UpdateMessageFormatter _messageFormatter,
  required final String _installRoot,
  required final String _executablePath,
  required final String _managedExecutablePath,
  required final Map<String, String> _environment,
  required final bool _isSupervised,

  /// Sink for a fully-rendered output line. Defaults to writing to the
  /// process streams directly (stdout for status, stderr for failures) — never
  /// gated by `--log-level`, matching the branded `sesori-bridge update` path.
  @visibleForTesting final void Function(RenderedLine line) _emitLine = writeRenderedLine,
}) {
  StreamSubscription<void>? _subscription;
  bool _disposed = false;
  ({Future<UpdateCycleOutcome> outcome, bool fresh})? _inFlight;
  Future<UpdateApplyOutcome>? _applying;
  String? _installedVersion;
  final PublishSubject<UpdateCycleOutcome> _outcomes = PublishSubject<UpdateCycleOutcome>();

  static const Duration _pollInterval = Duration(hours: 4);

  /// How long [dispose] waits for an in-place swap already running. A swap is a
  /// few renames and deletes, so this only bounds a stuck filesystem.
  static const Duration applyShutdownWait = Duration(seconds: 10);

  /// Begins the initial + periodic check/stage/apply pipeline in the
  /// background. A no-op when updates are disabled, this is not the managed
  /// install, or the bridge is supervised (the GUI updater owns the bundle).
  /// Idempotent — calling it again while already running does nothing.
  void start() {
    if (_subscription != null || _shouldSkipUpdates()) {
      return;
    }

    _subscription =
        Rx.concat<void>([
              Stream<void>.value(null),
              Stream<void>.periodic(_pollInterval, (_) {}),
            ])
            .asyncMap((_) => _runShared(fresh: false))
            .listen(
              (_) {},
              onError: (Object error, StackTrace stackTrace) {
                Log.e('Update cycle stream error', error, stackTrace);
              },
            );
  }

  /// Stops the schedule and waits, up to [applyShutdownWait], for a swap already
  /// running, so shutdown does not leave an install half done.
  Future<void> dispose() async {
    _disposed = true;
    await _subscription?.cancel();
    _subscription = null;
    if (_applying case final applying?) {
      // A failed apply is reported by the cycle that started it.
      await applying
          .then<void>((_) {}, onError: (Object _) {})
          .timeout(
            applyShutdownWait,
            onTimeout: () => Log.w('Update still installing after ${applyShutdownWait.inSeconds}s; shutting down'),
          );
    }
    await _outcomes.close();
  }

  /// Runs one cycle now on a user's request, or joins the one in flight, and
  /// reports how it ended. Like `sesori-bridge update`, it overrides the
  /// background-only suppressors (`SESORI_NO_UPDATE`, CI). Its caller owns the
  /// managed-install gate. The applied-release bookkeeping is the background
  /// cycle's own.
  ///
  /// It resolves releases fresh, since the background cycle's cached answer may
  /// predate a release; a cached cycle in flight finishes first. Once a release
  /// is swapped in, it runs nothing until the bridge restarts and reports that
  /// release, even when the swap's attempt record could not be written.
  Future<UpdateCycleOutcome> runNow() async {
    switch (_inFlight) {
      case (:final outcome, fresh: true):
        return await outcome;
      case (:final outcome, fresh: false):
        await outcome;
      case null:
        break;
    }
    if (_installedVersion case final version?) {
      return UpdateCycleApplied(version: version);
    }
    return await _runShared(fresh: true);
  }

  /// Every cycle's outcome, background cycles included, after it ends.
  Stream<UpdateCycleOutcome> get outcomes => _outcomes.stream;

  /// The release this process swapped in, which starts on the next launch, or
  /// null when it swapped in none.
  String? get installedVersion => _installedVersion;

  Future<UpdateCycleOutcome> _runShared({required bool fresh}) {
    if (_inFlight case (:final outcome, fresh: _)) {
      return outcome;
    }
    final Future<UpdateCycleOutcome> outcome = _runAndPublish(fresh: fresh);
    _inFlight = (outcome: outcome, fresh: fresh);
    return outcome;
  }

  bool _shouldSkipUpdates() {
    return shouldSkipUpdates(
      environment: _environment,
      executablePath: _executablePath,
      managedExecutablePath: _managedExecutablePath,
      isSupervised: _isSupervised,
    );
  }

  Future<UpdateCycleOutcome> _runAndPublish({required bool fresh}) async {
    try {
      final UpdateCycleOutcome outcome = await _runCycle(fresh: fresh);
      if (!_outcomes.isClosed) {
        _outcomes.add(outcome);
      }
      return outcome;
    } finally {
      _inFlight = null;
    }
  }

  Future<UpdateCycleOutcome> _runCycle({required bool fresh}) async {
    final ReleaseInfo? release;
    try {
      release = fresh ? await _releaseRepository.fetchNewerRelease() : await _releaseRepository.checkForNewerRelease();
    } on GitHubRateLimitException catch (error) {
      // Expected, benign for a best-effort updater — stays quiet in Log.
      final String message = _rateLimitMessage(error);
      Log.w(message);
      return UpdateCycleTransientFailure(reason: message);
    } on Object catch (error, stackTrace) {
      if (isTransientNetworkError(error: error)) {
        Log.w('Skipping update check — network error', error);
        return UpdateCycleTransientFailure(reason: "couldn't reach GitHub: $error");
      }
      await _reportGenuineFailure(
        toVersion: 'the latest release',
        reason: error.toString(),
        logDetail: 'Update check failed: $error\n$stackTrace',
      );
      return UpdateCycleFailed(reason: error.toString());
    }

    if (release == null) {
      return const UpdateCycleNoNewerRelease();
    }

    // Bail before any destructive work if the subsystem was disposed while the
    // (awaited) release check was in flight — dispose() cancels the schedule but
    // cannot abort an already-running cycle.
    if (_disposed) {
      return const UpdateCycleCancelled();
    }

    // Stage + apply can throw (unexpected stage error, lock/log/attempt write
    // failure). Catch here so a thrown failure is still surfaced to the user
    // and the durable log rather than vanishing into the stream's onError.
    try {
      final staged = await _updateInstallService.stageUpdate(
        release: release,
        installRoot: _installRoot,
      );
      final String stagingPath;
      switch (staged) {
        case UpdateInstallStageFailed(:final result):
          await _reportStageFailure(release: release, result: result);
          return switch (result) {
            UpdateResult.networkError => UpdateCycleTransientFailure(reason: result.userFacingReason),
            UpdateResult.checksumFailed ||
            UpdateResult.downloadFailed ||
            UpdateResult.permissionDenied => UpdateCycleFailed(reason: result.userFacingReason),
          };
        case UpdateInstallStaged(stagingPath: final path):
          stagingPath = path;
      }

      if (_disposed) {
        return const UpdateCycleCancelled();
      }
      final Future<UpdateApplyOutcome> applying = _updateApplyService.apply(
        release: release,
        stagingPath: stagingPath,
      );
      _applying = applying;
      final UpdateApplyOutcome outcome;
      try {
        outcome = await applying;
      } finally {
        _applying = null;
      }
      switch (outcome) {
        case UpdateApplied(:final version, :final durablyRecorded):
          _emitLines(_messageFormatter.installedPendingActivation(toVersion: version));
          _handleApplied(version: version, durablyRecorded: durablyRecorded);
          return UpdateCycleApplied(version: version);
        case UpdateApplyLockBusy():
          // Another update is in progress — benign; apply logged a diagnostic.
          // The next cycle retries.
          return const UpdateCycleLockBusy();
        case UpdateApplyFailed(:final reason, :final logPath):
          _emitLines(
            _messageFormatter.failureGuidance(
              toVersion: release.version,
              reason: reason,
              logPath: logPath,
            ),
          );
          return UpdateCycleFailed(reason: reason);
      }
    } on Object catch (error, stackTrace) {
      await _reportGenuineFailure(
        toVersion: release.version,
        reason: error.toString(),
        logDetail: 'Applying update to ${release.version} failed: $error\n$stackTrace',
      );
      return UpdateCycleFailed(reason: error.toString());
    }
  }

  /// Decides what to do after a successful in-place swap.
  ///
  /// The release is now staged for activation on the next launch, but this
  /// process still reports its old appVersion. Chaining a further in-session
  /// apply is only safe when BOTH hold:
  ///
  /// - the platform applier can chain applies in-session (POSIX can clear the
  ///   displaced backup of the still-running binary; Windows cannot until a
  ///   restart, so a second apply would collide with the locked backup); and
  /// - this apply was durably recorded — both the `appliedPendingActivation`
  ///   record and the managed-runtime manifest were written. If either write
  ///   failed, chaining is unsafe: recovery may still be incomplete, or may
  ///   depend on an activation record that a chained apply would overwrite,
  ///   leaving the manifest stale (risking an npm reinstall/downgrade of the
  ///   swapped runtime).
  ///
  /// When safe, advance the release baseline to what we just staged so the cycle
  /// keeps running and only acts on a strictly-newer release — picking up
  /// further updates published this session without ever re-applying this one.
  /// Otherwise stop the cycle and let the next launch reconcile.
  void _handleApplied({required String version, required bool durablyRecorded}) {
    _installedVersion = version;
    if (_updateApplyService.supportsInSessionChaining && durablyRecorded) {
      _releaseRepository.advanceBaselineTo(version: version);
    } else {
      _stopPolling();
    }
  }

  void _stopPolling() {
    final subscription = _subscription;
    _subscription = null;
    // Defer so we never cancel the subscription from within its own event.
    scheduleMicrotask(() => subscription?.cancel());
  }

  Future<void> _reportStageFailure({required ReleaseInfo release, required UpdateResult result}) async {
    switch (result) {
      case UpdateResult.networkError:
        // Transient — benign; the next cycle retries.
        Log.w('Skipping update to ${release.version}: ${result.name}');
      case UpdateResult.permissionDenied:
      case UpdateResult.checksumFailed:
      case UpdateResult.downloadFailed:
        await _reportGenuineFailure(
          toVersion: release.version,
          reason: result.userFacingReason,
          logDetail: 'Staging ${release.version} failed: ${result.name}',
        );
    }
  }

  Future<void> _reportGenuineFailure({
    required String toVersion,
    required String reason,
    required String logDetail,
  }) async {
    // The durable log is best-effort: a failed write (e.g. an unwritable
    // install root — exactly the failure we may be reporting) must never
    // suppress the user-facing guidance.
    try {
      await _logRepository.log(message: logDetail);
    } on Object catch (error, stackTrace) {
      Log.e('Failed to persist update failure log', error, stackTrace);
    }
    _emitLines(
      _messageFormatter.failureGuidance(
        toVersion: toVersion,
        reason: reason,
        logPath: _logRepository.logPath,
      ),
    );
  }

  void _emitLines(List<RenderedLine> lines) => lines.forEach(_emitLine);

  String _rateLimitMessage(GitHubRateLimitException error) {
    final reset = error.resetAt;
    final resetHint = reset == null ? '' : ' Limit resets around ${_formatLocalTime(reset)}.';
    if (error.authenticated) {
      return 'Skipping update check — GitHub API rate limit reached for the '
          'authenticated token (usually a temporary secondary limit).$resetHint';
    }
    return 'Skipping update check — GitHub API rate limit reached. '
        'Unauthenticated requests are capped at 60/hour per IP; set GITHUB_TOKEN '
        '(or GH_TOKEN) to raise this to 5000/hour.$resetHint';
  }

  String _formatLocalTime(DateTime time) {
    String pad(int value) => value.toString().padLeft(2, '0');
    return '${pad(time.hour)}:${pad(time.minute)}';
  }
}
