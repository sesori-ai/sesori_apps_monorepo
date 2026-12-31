/// Cross-product process exit contract between a supervised bridge and its
/// desktop process supervisor.
///
/// Any code not represented here is an ordinary crash. The desktop may still
/// apply crash policy to a represented outcome such as [controlChannelLost],
/// but both products share one authoritative numeric meaning.
enum BridgeSupervisedExitCode({required final int code}) {
  /// A requested shutdown completed and the desktop must remain Off.
  cleanStop(code: 0),

  /// The local control-channel owner disappeared past its grace period.
  controlChannelLost(code: 1),

  /// The GUI could not supply bootstrap authentication.
  authRequired(code: 87),

  /// Another same-machine bridge retained ownership.
  bridgeContention(code: 88),

  /// A newer version last used the bridge's data, so this one can't read it.
  dataFromNewerVersion(code: 89);

  static BridgeSupervisedExitCode? fromCode({required int code}) {
    for (final BridgeSupervisedExitCode value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

/// What a bridge says in the terminal, and the desktop app in its window, when
/// it stops with [BridgeSupervisedExitCode.dataFromNewerVersion].
const String bridgeDataFromNewerVersionMessage =
    "Your data is from a newer version of Sesori. Install the newest version again. Nothing is lost.";
