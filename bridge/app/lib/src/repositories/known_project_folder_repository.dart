import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/filesystem_api.dart";
import "../api/git_cli_api.dart";
import "home_folder_access_repository.dart";

/// A project folder the user's AI tools know, with whether it holds changes
/// not yet committed; [uncommittedChanges] is null when the bridge did not
/// read it (a gated or uncertain place, or no git work tree).
typedef KnownProjectFolder = ({String path, bool? uncommittedChanges});

/// The git state of project folders on a Mac without Full Disk Access, read
/// only where git can read it without a privacy prompt: never under Desktop,
/// Documents, Downloads or Library (iCloud Drive and other apps' data) in the
/// home folder, nor on a removable or network volume, links followed.
class KnownProjectFolderRepository({
  required final HomeFolderAccessRepository _homeAccess,
  required final FilesystemApi _filesystem,
  required final GitCliApi _git,
}) {
  /// How a `.git` file names the folder that holds the git data.
  static const _gitDirPrefix = "gitdir:";

  /// The file in a linked worktree's git data that names the main
  /// repository's `.git`.
  static const _commonDirFile = "commondir";

  /// [path] with its git state when git can read it without a prompt, and
  /// by name alone otherwise: when [HomeFolderAccessRepository.safeLocalPath] refuses [path], when it
  /// lies in no repository, when its repository's git data does not pass
  /// [_repositoryRoot]'s checks, when the repository holds a gated folder (a
  /// home folder kept in git), or when git fails.
  Future<KnownProjectFolder> describe({required String path}) async {
    final safe = _homeAccess.safeLocalPath(path: path);
    final root = safe == null ? null : _repositoryRoot(folder: safe);
    if (safe == null || root == null || _homeAccess.gated.anyWithin(path: root)) {
      return (path: path, uncommittedChanges: null);
    }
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

  /// The top folder of the repository holding [folder], found as git finds
  /// it, the nearest folder up with a `.git`, when all of its git data can
  /// be read without a prompt; null when there is none, or when any of it
  /// is gated or uncertain. A `.git` folder is the git data itself. A `.git`
  /// file (a linked worktree or a submodule) names the folder holding it on
  /// its `gitdir:` line, and a linked worktree's `commondir` there names the
  /// main repository's `.git`; each must pass [HomeFolderAccessRepository.safeLocalPath].
  String? _repositoryRoot({required String folder}) {
    for (var current = folder; ; current = p.dirname(current)) {
      final dotGit = _homeAccess.safeLocalPath(path: p.join(current, ".git"));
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
    final gitDir = _homeAccess.safeLocalPath(
      path: _resolve(path: gitDirLine, from: p.dirname(dotGit)),
    );
    if (gitDir == null) return false;
    final commonDirFile = p.join(gitDir, _commonDirFile);
    final commonDirType = _filesystem.entityType(path: commonDirFile);
    if (commonDirType == FileSystemEntityType.notFound) return true;
    if (commonDirType != FileSystemEntityType.file) return false;
    final commonDir = _line(path: commonDirFile, prefix: "");
    return commonDir != null &&
        _homeAccess.safeLocalPath(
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
}
