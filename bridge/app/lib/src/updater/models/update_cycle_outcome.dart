import 'package:meta/meta.dart';

/// How one check/stage/apply cycle of [UpdateService] ended, returned as data
/// so a user-started cycle can report it. The background cadence ignores it.
@immutable
sealed class const UpdateCycleOutcome();

/// No release newer than the baseline is published for the active track.
final class const UpdateCycleNoNewerRelease() extends UpdateCycleOutcome;

/// [version] was swapped in and starts the next time the bridge starts.
final class const UpdateCycleApplied({required final String version}) extends UpdateCycleOutcome {
  @override
  bool operator ==(Object other) => other is UpdateCycleApplied && other.version == version;

  @override
  int get hashCode => version.hashCode;
}

/// Another process holds the update lock, e.g. `sesori-bridge update` in a terminal.
final class const UpdateCycleLockBusy() extends UpdateCycleOutcome;

/// The cycle hit a passing condition (a rate limit or a network error) that
/// the background cadence retries quietly; [reason] is human-readable.
final class const UpdateCycleTransientFailure({required final String reason}) extends UpdateCycleOutcome {
  @override
  bool operator ==(Object other) => other is UpdateCycleTransientFailure && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;
}

/// The bridge began shutting down mid-cycle, before any destructive step.
final class const UpdateCycleCancelled() extends UpdateCycleOutcome;

/// The cycle failed; [reason] is human-readable.
final class const UpdateCycleFailed({required final String reason}) extends UpdateCycleOutcome {
  @override
  bool operator ==(Object other) => other is UpdateCycleFailed && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;
}
