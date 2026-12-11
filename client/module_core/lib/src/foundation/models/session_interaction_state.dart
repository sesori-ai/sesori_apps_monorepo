import "package:meta/meta.dart";
import "package:sesori_auth/sesori_auth.dart";

enum SessionInteractionBlockedReason() {
  disabled,
  authenticationRequired,
  installing,
  runtimeMissing,
  unavailable,
  stopping,
  notInspected,
  unknownStatus,
  missingHarness,
  statusCheckFailed,
  contentLoadFailed,
}

@immutable
sealed class const SessionInteractionState() {
  const factory available({required String displayName, required ApiError? refreshError}) = SessionInteractionAvailable;
  const factory checking() = SessionInteractionChecking;
  const factory legacyUnverified() = SessionInteractionLegacyUnverified;
  const factory blocked({
    required SessionInteractionBlockedReason reason,
    required String? displayName,
    required String? actionHint,
    required ApiError? refreshError,
  }) = SessionInteractionBlocked;

  bool get canInteract => this is SessionInteractionAvailable || this is SessionInteractionLegacyUnverified;

  /// The harness name the bridge reported, e.g. "Claude Code"; null until the
  /// harness status loads or when an older bridge does not report it.
  String? get harnessDisplayName => switch (this) {
    SessionInteractionAvailable(:final displayName) => displayName,
    SessionInteractionBlocked(:final displayName) => displayName,
    SessionInteractionChecking() || SessionInteractionLegacyUnverified() => null,
  };
}

final class const SessionInteractionAvailable({
  required final String displayName,
  required final ApiError? refreshError,
}) extends SessionInteractionState {
  @override
  bool operator ==(Object other) =>
      other is SessionInteractionAvailable && other.displayName == displayName && other.refreshError == refreshError;

  @override
  int get hashCode => Object.hash(displayName, refreshError);
}

final class const SessionInteractionChecking() extends SessionInteractionState {
  @override
  bool operator ==(Object other) => other is SessionInteractionChecking;

  @override
  int get hashCode => runtimeType.hashCode;
}

final class const SessionInteractionLegacyUnverified() extends SessionInteractionState {
  @override
  bool operator ==(Object other) => other is SessionInteractionLegacyUnverified;

  @override
  int get hashCode => runtimeType.hashCode;
}

final class const SessionInteractionBlocked({
  required final SessionInteractionBlockedReason reason,
  required final String? displayName,
  required final String? actionHint,
  required final ApiError? refreshError,
}) extends SessionInteractionState {
  @override
  bool operator ==(Object other) =>
      other is SessionInteractionBlocked &&
      other.reason == reason &&
      other.displayName == displayName &&
      other.actionHint == actionHint &&
      other.refreshError == refreshError;

  @override
  int get hashCode => Object.hash(reason, displayName, actionHint, refreshError);
}
