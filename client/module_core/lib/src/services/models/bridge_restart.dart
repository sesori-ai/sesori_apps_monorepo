import "package:freezed_annotation/freezed_annotation.dart";

part "bridge_restart.freezed.dart";

/// What restarts when a computer restarts into its update.
enum RestartingApp() {
  /// Sesori Desktop, with the bridge it supervises.
  sesoriDesktop,

  /// A command-line bridge that its service manager brings back.
  bridge,
}

/// A restart into an update that this app asked [bridgeId]'s computer for,
/// until its new version reports back. [slow] once it has taken longer than
/// a restart usually does.
@Freezed()
sealed class BridgeRestart with _$BridgeRestart {
  const factory({
    required String bridgeId,
    required RestartingApp app,
    required bool slow,
  }) = _BridgeRestart;
}
