import "package:path/path.dart" as p;

import "../api/git_cli_api.dart";
import "../api/home_folder_access_api.dart";

/// A project folder the user's AI tools know, with whether it holds changes
/// not yet committed; [uncommittedChanges] is null when the bridge did not
/// read it (a gated or uncertain place, or no git work tree).
typedef KnownProjectFolder = ({String path, bool? uncommittedChanges});

/// The git state of project folders on a Mac without Full Disk Access, read
/// only where git can read it without a privacy prompt: never under Desktop,
/// Documents, Downloads or Library (iCloud Drive and other apps' data) in the
/// home folder, nor on a removable or network volume, links followed.
class KnownProjectFolderRepository({
  required final String _homePath,
  required final HomeFolderAccessApi _api,
  required final GitCliApi _git,
}) {
  /// More links than this in one path is a loop.
  static const _maxLinkHops = 40;

  /// macOS's firmlinked view of the data volume, which holds the same folders.
  static const _dataVolume = "/System/Volumes/Data";

  /// [path] with its git state when [safeLocalFolder] lets git read it, and
  /// by name alone otherwise.
  Future<KnownProjectFolder> describe({required String path}) async {
    final safe = safeLocalFolder(path: path);
    if (safe == null) return (path: path, uncommittedChanges: null);
    return (path: path, uncommittedChanges: await _git.hasUncommittedChanges(projectPath: safe));
  }

  /// Where [path] really is, links followed, when nothing on the way is
  /// gated without Full Disk Access; null when it is, or is uncertain. Every
  /// part is checked before it is read, so the walk itself never touches a
  /// gated folder.
  String? safeLocalFolder({required String path}) {
    if (!p.isAbsolute(path)) return null;
    var current = p.normalize(path);
    for (var hop = 0; hop < _maxLinkHops; hop++) {
      final parts = p.split(current);
      var resolved = parts.first;
      String? next;
      for (final (index, part) in parts.indexed.skip(1)) {
        final candidate = p.join(resolved, part);
        if (_isGated(path: candidate)) return null;
        final target = _api.linkTarget(path: candidate);
        if (target != null) {
          next = p.normalize(
            p.joinAll([p.isAbsolute(target) ? target : p.join(resolved, target), ...parts.skip(index + 1)]),
          );
          break;
        }
        resolved = candidate;
      }
      if (next == null) return resolved;
      current = next;
    }
    return null;
  }

  /// Whether [path] lies in a folder macOS gates: Desktop, Documents,
  /// Downloads and Library (iCloud Drive and other apps' data) in the home
  /// folder, or a removable or network volume. Compared without case, as the
  /// default macOS volume ignores it.
  bool _isGated({required String path}) {
    var lower = path.toLowerCase();
    final dataVolume = _dataVolume.toLowerCase();
    if (p.isWithin(dataVolume, lower)) lower = p.join("/", p.relative(lower, from: dataVolume));
    final home = _homePath.toLowerCase();
    final roots = [
      for (final folder in const ["Desktop", "Documents", "Downloads", "Library"]) p.join(home, folder.toLowerCase()),
      "/volumes",
      "/network",
      "/net",
    ];
    return roots.any((root) => p.equals(root, lower) || p.isWithin(root, lower));
  }
}
