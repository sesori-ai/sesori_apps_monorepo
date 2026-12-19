import "dart:io";

/// What the bridge reads to tell which parts of the home folder are gated,
/// without ever raising a privacy prompt.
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

  /// What [path] itself is, a link not followed.
  FileSystemEntityType typeOf({required String path}) => FileSystemEntity.typeSync(path, followLinks: false);

  /// The text of the file [path].
  String readText({required String path}) => File(path).readAsStringSync();

  /// Where the symbolic link [path] points, as written in the link; null when
  /// [path] is no link. Reads only [path] itself, never what it points to.
  String? linkTarget({required String path}) {
    if (FileSystemEntity.typeSync(path, followLinks: false) != FileSystemEntityType.link) return null;
    return Link(path).targetSync();
  }
}
