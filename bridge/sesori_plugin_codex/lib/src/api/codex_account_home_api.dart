import "dart:io" as io;

import "package:path/path.dart" as p;

/// Layer-1 filesystem boundary for Codex account homes. Makes no decisions;
/// `CodexAccountHomeRepository` holds the rules.
class const CodexAccountHomeApi() {
  Future<void> ensureDirectory({required String path}) => io.Directory(path).create(recursive: true);

  /// Creates an empty file at [path] unless one exists.
  Future<void> ensureFile({required String path}) => io.File(path).create(recursive: true);

  Future<List<String>> listEntryNames({required String directory}) =>
      io.Directory(directory).list(followLinks: false).map((entry) => p.basename(entry.path)).toList();

  /// Whether anything, a dangling link included, sits at [path].
  bool entryExists({required String path}) =>
      io.FileSystemEntity.typeSync(path, followLinks: false) != io.FileSystemEntityType.notFound;

  Future<void> createLink({required String path, required String target}) => io.Link(path).create(target);

  /// The text of the file at [path], or null when there is none.
  Future<String?> readFileIfExists({required String path}) async {
    final file = io.File(path);
    return file.existsSync() ? await file.readAsString() : null;
  }

  Future<void> deleteFileIfExists({required String path}) async {
    final file = io.File(path);
    if (file.existsSync()) await file.delete();
  }
}
