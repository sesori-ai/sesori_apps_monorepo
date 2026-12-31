import "package:freezed_annotation/freezed_annotation.dart";

part "bridge_restart.freezed.dart";

/// What restarts when a computer restarts into its update.
enum RestartingApp() {
  /// Sesori Desktop, with the bridge it supervises.
  sesoriDesktop,

  /// A command-line bridge that its service manager brings back.
  bridge,
}

/// How far a restart is, by how long ago it started.
enum BridgeRestartStep() {
  /// Within the time a restart usually takes.
  restarting,

  /// Longer than a restart usually takes.
  slow,

  /// So long that the computer isn't expected back on its own.
  notBack,
}

/// A restart into an update that this app asked [bridgeId]'s computer for at
/// [startedAt], until its new version reports back.
@Freezed()
sealed class BridgeRestart with _$BridgeRestart {
  const factory({
    required String bridgeId,
    required RestartingApp app,
    required DateTime startedAt,
    required BridgeRestartStep step,
  }) = _BridgeRestart;
}
