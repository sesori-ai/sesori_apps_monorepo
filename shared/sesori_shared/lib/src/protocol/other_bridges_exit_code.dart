/// The hidden bridge command that looks for other bridges on this computer, and
/// its flag that also ends them.
const String otherBridgesCommand = "other-bridges";
const String otherBridgesEndFlag = "end";

/// What [otherBridgesCommand] found. The codes say it explicitly: every other
/// one, 0 included, tells nothing.
enum OtherBridgesExitCode({required final int code}) {
  none(code: 90),

  /// One runs. After an attempt to end them, one that was started meanwhile.
  running(code: 91),

  /// One that was asked to end still runs.
  survived(code: 92);

  static OtherBridgesExitCode? fromCode({required int code}) {
    for (final value in values) {
      if (value.code == code) return value;
    }
    return null;
  }
}
