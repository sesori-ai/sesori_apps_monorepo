import "dart:io";

/// The file whose access tells whether the user's home folder is gated.
class const HomeFolderAccessApi() {
  /// The system-wide privacy database, on every macOS install and readable
  /// only with Full Disk Access. The desktop app probes the same file.
  static const privacyDatabasePath = "/Library/Application Support/com.apple.TCC/TCC.db";

  /// Opens the privacy database read-only and closes it again, reading
  /// nothing and raising no prompt. Throws a [FileSystemException] without
  /// Full Disk Access.
  Future<void> openPrivacyDatabase() async {
    final file = await File(privacyDatabasePath).open();
    await file.close();
  }
}
