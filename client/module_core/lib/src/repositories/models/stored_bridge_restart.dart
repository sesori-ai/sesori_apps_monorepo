import "package:freezed_annotation/freezed_annotation.dart";

import "bridge_restart.dart";

part "stored_bridge_restart.freezed.dart";
part "stored_bridge_restart.g.dart";

/// The restart under way as this device keeps it. How far it is follows from
/// [startedAt], in UTC so a change of time zone doesn't move it.
@Freezed(toJson: true, fromJson: true)
sealed class StoredBridgeRestart with _$StoredBridgeRestart {
  const factory({
    required String bridgeId,
    required RestartingApp app,
    required DateTime startedAt,
  }) = _StoredBridgeRestart;

  factory fromJson(Map<String, dynamic> json) => _$StoredBridgeRestartFromJson(json);
}
