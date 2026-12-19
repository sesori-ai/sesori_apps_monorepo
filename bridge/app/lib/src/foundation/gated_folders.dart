import "package:path/path.dart" as p;

/// The places macOS gates behind a privacy prompt until the bridge has Full
/// Disk Access: Desktop, Documents, Downloads and Library (iCloud Drive and
/// other apps' data) in the home folder at [_homePath], and removable or
/// network volumes. Reading anything in them, even resolving a link, raises
/// the prompt and holds the reading process until it is answered.
///
/// Paths compare without case, as the default macOS volume ignores it, and
/// through macOS's firmlinked view of the data volume, which holds the same
/// folders.
class const GatedFolders({required final String _homePath}) {
  static const _dataVolume = "/System/Volumes/Data";

  /// Whether [path] lies in a gated folder, or is one.
  bool contains({required String path}) {
    final lower = _comparable(path: path);
    return _roots.any((root) => p.equals(root, lower) || p.isWithin(root, lower));
  }

  /// Whether a gated folder lies within [path], or is [path], so a walk of
  /// [path] would read one.
  bool anyWithin({required String path}) {
    final lower = _comparable(path: path);
    return _roots.any((root) => p.equals(lower, root) || p.isWithin(lower, root));
  }

  List<String> get _roots {
    final home = _homePath.toLowerCase();
    return [
      for (final folder in const ["Desktop", "Documents", "Downloads", "Library"]) p.join(home, folder.toLowerCase()),
      "/volumes",
      "/network",
      "/net",
    ];
  }

  static String _comparable({required String path}) {
    final lower = path.toLowerCase();
    final dataVolume = _dataVolume.toLowerCase();
    return p.isWithin(dataVolume, lower) ? p.join("/", p.relative(lower, from: dataVolume)) : lower;
  }
}
