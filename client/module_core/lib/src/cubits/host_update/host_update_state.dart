import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "host_update_state.freezed.dart";

/// What the connected computer's update row shows.
@Freezed()
sealed class HostUpdateState with _$HostUpdateState {
  /// No remote bridge, or its status hasn't loaded yet.
  const factory hidden() = HostUpdateHidden;

  /// The bridge predates the update routes, so it must be updated by hand.
  const factory bridgeTooOld() = HostUpdateBridgeTooOld;

  /// The bridge's status couldn't be read; a retry reads it again.
  const factory loadFailed() = HostUpdateLoadFailed;

  /// The bridge's [status], as its `GET` and `hostUpdate.changed` events
  /// report it. [requesting] while a check request from here is on its way;
  /// it never changes [status].
  const factory shown({required HostUpdateStatus status, required bool requesting}) = HostUpdateShown;

  /// A restart from here into [version], at [stage]; [slow] once it takes
  /// longer than usual.
  const factory restarting({required String version, required HostRestartStage stage, required bool slow}) =
      HostUpdateRestarting;

  /// The bridge came back on [version]; shown for a moment.
  const factory updated({required String version}) = HostUpdateUpdated;
}

/// Where a restart from the updates row is.
enum HostRestartStage() {
  /// The bridge accepted the restart and is stopping.
  stopping,

  /// The bridge is offline while systemd starts it again.
  starting,

  /// The relay is reconnecting, or the bridge is back until its status loads.
  reconnecting,
}
