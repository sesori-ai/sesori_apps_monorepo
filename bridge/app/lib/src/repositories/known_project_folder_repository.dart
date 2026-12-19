import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/filesystem_api.dart";
import "../api/git_cli_api.dart";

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
  required final FilesystemApi _filesystem,
  required final GitCliApi _git,
}) {
  /// More links than this in one path is a loop.
  static const _maxLinkHops = 40;

  /// How a `.git` file names the folder that holds the git data.
  static const _gitDirPrefix = "gitdir:";

  /// The file in a linked worktree's git data that names the main
  /// repository's `.git`.
  static const _commonDirFile = "commondir";

  /// macOS's firmlinked view of the data volume, which holds the same folders.
  static const _dataVolume = "/System/Volumes/Data";

  /// [path] with its git state when git can read it without a prompt, and
  /// by name alone otherwise: when [safeLocalFolder] refuses [path], when it
  /// lies in no repository, when its repository's git data does not pass
  /// [_repositoryRoot]'s checks, when the repository holds a gated folder (a
  /// home folder kept in git), or when git fails.
  Future<KnownProjectFolder> describe({required String path}) async {
    final safe = safeLocalFolder(path: path);
    final root = safe == null ? null : _repositoryRoot(folder: safe);
    if (safe == null || root == null || _holdsGated(path: root)) return (path: path, uncommittedChanges: null);
    try {
      return (
        path: path,
        uncommittedChanges: await _git.hasUncommittedChanges(projectPath: safe, repositoryRoot: root),
      );
    } on Object catch (error, stackTrace) {
      Log.w("Could not read the git state of $path", error, stackTrace);
      return (path: path, uncommittedChanges: null);
    }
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
        final target = _filesystem.linkTarget(path: candidate);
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

  /// The top folder of the repository holding [folder], found as git finds
  /// it, the nearest folder up with a `.git`, when all of its git data can
  /// be read without a prompt; null when there is none, or when any of it
  /// is gated or uncertain. A `.git` folder is the git data itself. A `.git`
  /// file (a linked worktree or a submodule) names the folder holding it on
  /// its `gitdir:` line, and a linked worktree's `commondir` there names the
  /// main repository's `.git`; each must pass [safeLocalFolder].
  String? _repositoryRoot({required String folder}) {
    for (var current = folder; ; current = p.dirname(current)) {
      final dotGit = safeLocalFolder(path: p.join(current, ".git"));
      if (dotGit == null) return null;
      final type = _filesystem.entityType(path: dotGit);
      if (type == FileSystemEntityType.directory) return current;
      if (type == FileSystemEntityType.file) return _linkedDataIsSafe(dotGit: dotGit) ? current : null;
      if (type != FileSystemEntityType.notFound) return null;
      if (p.equals(current, p.dirname(current))) return null;
    }
  }

  /// Whether the git data a `.git` file at [dotGit] points to, and the main
  /// repository's `.git` its `commondir` names, can be read without a prompt.
  bool _linkedDataIsSafe({required String dotGit}) {
    final gitDirLine = _line(path: dotGit, prefix: _gitDirPrefix);
    if (gitDirLine == null) return false;
    final gitDir = safeLocalFolder(
      path: _resolve(path: gitDirLine, from: p.dirname(dotGit)),
    );
    if (gitDir == null) return false;
    final commonDirFile = p.join(gitDir, _commonDirFile);
    final commonDirType = _filesystem.entityType(path: commonDirFile);
    if (commonDirType == FileSystemEntityType.notFound) return true;
    if (commonDirType != FileSystemEntityType.file) return false;
    final commonDir = _line(path: commonDirFile, prefix: "");
    return commonDir != null &&
        safeLocalFolder(
              path: _resolve(path: commonDir, from: gitDir),
            ) !=
            null;
  }

  /// The rest of the first line of the file [path] that starts with
  /// [prefix], trimmed; null when there is none or the file can't be read.
  String? _line({required String path, required String prefix}) {
    final String text;
    try {
      text = _filesystem.readText(path: path);
    } on FileSystemException catch (error, stackTrace) {
      Log.w("Could not read $path", error, stackTrace);
      return null;
    }
    final line = text
        .split("\n")
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && line.startsWith(prefix));
    return line.firstOrNull?.substring(prefix.length).trim();
  }

  /// [path] as written in a git file in [from]: absolute, or relative to it.
  static String _resolve({required String path, required String from}) =>
      p.normalize(p.isAbsolute(path) ? path : p.join(from, path));

  /// Whether [path] lies in a folder macOS gates: Desktop, Documents,
  /// Downloads and Library (iCloud Drive and other apps' data) in the home
  /// folder, or a removable or network volume. Compared without case, as the
  /// default macOS volume ignores it.
  bool _isGated({required String path}) {
    final lower = _comparable(path: path);
    return _gatedRoots.any((root) => p.equals(root, lower) || p.isWithin(root, lower));
  }

  /// Whether a gated folder lies within [path], so a walk of it would read one.
  bool _holdsGated({required String path}) {
    final lower = _comparable(path: path);
    return _gatedRoots.any((root) => p.equals(lower, root) || p.isWithin(lower, root));
  }

  List<String> get _gatedRoots {
    final home = _homePath.toLowerCase();
    return [
      for (final folder in const ["Desktop", "Documents", "Downloads", "Library"]) p.join(home, folder.toLowerCase()),
      "/volumes",
      "/network",
      "/net",
    ];
  }

  /// [path] without case, and outside macOS's firmlinked data volume.
  static String _comparable({required String path}) {
    final lower = path.toLowerCase();
    final dataVolume = _dataVolume.toLowerCase();
    return p.isWithin(dataVolume, lower) ? p.join("/", p.relative(lower, from: dataVolume)) : lower;
  }
}
