import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../services/models/host_restart.dart";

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
  /// it never changes [status]. [notRestarted] while it still offers the
  /// update an accepted restart never went into, until the next try or until
  /// the bridge goes offline.
  const factory shown({
    required HostUpdateStatus status,
    required bool requesting,
    required bool notRestarted,
  }) = HostUpdateShown;

  /// A restart from here into [version], at [stage]; [slow] once it takes
  /// longer than usual.
  const factory restarting({required String version, required HostRestartStage stage, required bool slow}) =
      HostUpdateRestarting;

  /// The bridge came back on [version]; shown for a moment.
  const factory updated({required String version}) = HostUpdateUpdated;
}
