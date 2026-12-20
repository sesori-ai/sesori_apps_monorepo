import "dart:io";

/// [IOOverrides] that record the path of every file, folder or link the code
/// under test creates a handle for, and every path it stats or asks the type
/// of, so a test can assert that nothing touched a folder. A handle counts as
/// a touch even before any read: code that never touches a folder has no
/// reason to make one.
///
/// Only code running in the zone of [IOOverrides.runWithIOOverrides] is seen;
/// an isolate starts outside it.
final class RecordingIOOverrides() extends IOOverrides {
  final List<String> touched = [];

  /// The recorded paths that are [folder] or lie in it.
  List<String> touchedUnder({required String folder}) {
    final prefix = folder.endsWith("/") ? folder : "$folder/";
    return [
      for (final path in touched)
        if (path == folder || path.startsWith(prefix)) path,
    ];
  }

  @override
  Directory createDirectory(String path) {
    touched.add(path);
    return super.createDirectory(path);
  }

  @override
  File createFile(String path) {
    touched.add(path);
    return super.createFile(path);
  }

  @override
  Link createLink(String path) {
    touched.add(path);
    return super.createLink(path);
  }

  @override
  Future<FileStat> stat(String path) {
    touched.add(path);
    return super.stat(path);
  }

  @override
  FileStat statSync(String path) {
    touched.add(path);
    return super.statSync(path);
  }

  @override
  Future<FileSystemEntityType> fseGetType(String path, bool followLinks) {
    touched.add(path);
    return super.fseGetType(path, followLinks);
  }

  @override
  FileSystemEntityType fseGetTypeSync(String path, bool followLinks) {
    touched.add(path);
    return super.fseGetTypeSync(path, followLinks);
  }
}
