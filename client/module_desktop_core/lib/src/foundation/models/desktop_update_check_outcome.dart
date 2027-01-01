/// How one check for updates ended.
enum DesktopUpdateCheckOutcome() {
  /// It ran to its end: a newer version is ready, or there is none.
  finished,

  /// The user called it off, by closing the password prompt an install needs.
  cancelled,

  /// It never learned whether there is a newer version, for example offline.
  checkFailed,

  /// It found a newer version, whose download or verification failed.
  downloadFailed,
}
