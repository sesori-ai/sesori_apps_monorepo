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
class GatedFolders {
  const new({required String homePath}) : _homePath = homePath, _realHomePath = homePath;

  const new _({required String homePath, required String realHomePath})
    : _homePath = homePath,
      _realHomePath = realHomePath;

  static const _dataVolume = "/System/Volumes/Data";

  final String _homePath;
  final String _realHomePath;

  String get homePath => _homePath;

  /// These folders, also gated under [realHomePath], where a home folder
  /// reached through a link really is.
  GatedFolders withRealHome({required String realHomePath}) =>
      GatedFolders._(homePath: _homePath, realHomePath: realHomePath);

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
    return [
      for (final home in {_homePath.toLowerCase(), _realHomePath.toLowerCase()})
        for (final folder in const ["desktop", "documents", "downloads", "library"]) p.join(home, folder),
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
