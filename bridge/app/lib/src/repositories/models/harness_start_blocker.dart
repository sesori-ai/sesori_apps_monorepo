/// Why a harness cannot start a session now.
enum HarnessStartBlocker() {
  /// Its runtime is being installed or updated.
  installing,
  notInstalled,

  /// The installed runtime is too old.
  outdated,
  signInRequired,

  /// The runtime is present but unsupported or otherwise unusable.
  unusable,
  failed,

  /// It is stopping for a restart or an idle stop.
  stopping,

  /// It is turned off, or being turned off.
  turnedOff,

  /// Its first setup check is still running.
  checking,

  /// Its setup could not be determined.
  setupUnknown,
}
