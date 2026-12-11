import "package:path/path.dart" as p;

/// Whether [directory] is [folder] or lies under it, by path segments, so
/// `/a/proj2` is not under `/a/proj`. Both are canonical folders, as
/// `FilesystemRepository.canonicalFolder` gives them.
bool folderHolds({required String folder, required String directory}) =>
    p.equals(folder, directory) || p.isWithin(folder, directory);
