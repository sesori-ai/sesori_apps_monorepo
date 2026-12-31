import "package:freezed_annotation/freezed_annotation.dart";

part "host_restart.freezed.dart";

/// Where a restart of a command-line bridge from the updates row is.
enum HostRestartStage() {
  /// The bridge accepted the restart and is stopping.
  stopping,

  /// The bridge is offline while its service manager starts it again.
  starting,

  /// The relay is reconnecting, or the bridge is back until its version is
  /// confirmed.
  reconnecting,
}

/// A restart of [bridgeId]'s command-line bridge into [version], asked for
/// from this app.
@Freezed()
sealed class HostRestart with _$HostRestart {
  /// Under way, at [stage].
  const factory running({
    required String bridgeId,
    required String version,
    required HostRestartStage stage,
  }) = HostRestartRunning;

  /// The bridge came back and its fresh health reports [version]; shown for
  /// a moment.
  const factory updated({required String bridgeId, required String version}) = HostRestartUpdated;

  /// The bridge accepted the restart into [version] but never went. It stays
  /// until the next try or until the bridge goes offline. A bridge can also be
  /// replaced without going offline, so it says nothing about other versions.
  const factory notRestarted({required String bridgeId, required String version}) = HostRestartNotRestarted;
}
