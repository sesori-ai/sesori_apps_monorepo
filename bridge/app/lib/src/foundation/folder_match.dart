import "dart:io";

import "package:path/path.dart" as p;

/// [path] as a folder to compare: a leading `~` expanded against
/// [homeDirectory], normalised (so without a trailing slash) and, when it
/// exists, with its symlinks resolved, such as macOS's `/tmp` to
/// `/private/tmp`. A relative path stays relative and is not resolved.
String canonicalFolder({required String path, required String? homeDirectory}) {
  final expanded = switch (homeDirectory) {
    final home? when path == "~" => home,
    final home? when path.startsWith("~/") || path.startsWith("~${p.separator}") => p.join(home, path.substring(2)),
    _ => path,
  };
  final normalized = p.normalize(expanded);
  if (!p.isAbsolute(normalized) || FileSystemEntity.typeSync(normalized) == FileSystemEntityType.notFound) {
    return normalized;
  }
  return Directory(normalized).resolveSymbolicLinksSync();
}

/// Whether [directory] is [folder] or lies under it, by path segments, so
/// `/a/proj2` is not under `/a/proj`. Both are [canonicalFolder] results.
bool folderHolds({required String folder, required String directory}) =>
    p.equals(folder, directory) || p.isWithin(folder, directory);
