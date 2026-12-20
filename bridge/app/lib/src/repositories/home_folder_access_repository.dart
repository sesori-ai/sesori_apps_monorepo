import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PathAccessGuard;

import "../api/filesystem_api.dart";
import "../foundation/gated_folders.dart";

/// Whether a walk of the user's home folder can read every folder in it
/// without the system asking first.
///
/// macOS gates Desktop, Documents, Downloads and iCloud Drive behind one
/// privacy prompt per folder, raised for the app that started the bridge (the
/// Sesori app, or the terminal running it), and the prompt holds the reading
/// process until answered; removable and network volumes are gated the same
/// way. Only Full Disk Access lifts every gate, and it can be checked without a
/// prompt by opening [privacyDatabasePath]. Linux and Windows have no such gate.
class HomeFolderAccessRepository({
  required final PlatformOs _platform,
  required final FilesystemApi _filesystem,
  required final GatedFolders _gated,
}) implements PathAccessGuard {
  /// The gated folders, under the home folder as given and where it really is
  /// when it is a link, worked out once without reading a gated folder.
  late final GatedFolders gated = switch (_walk(path: _gated.homePath, gates: _gated)) {
    final realHome? when realHome != _gated.homePath => _gated.withRealHome(realHomePath: realHome),
    _ => _gated,
  };

  /// More links than this in one path is a loop.
  static const _maxLinkHops = 40;

  /// The system-wide privacy database, on every macOS install and readable
  /// only with Full Disk Access. Opening it reads nothing and raises no
  /// prompt. The desktop app probes the same file.
  static const privacyDatabasePath = "/Library/Application Support/com.apple.TCC/TCC.db";

  static const _ePerm = 1;
  static const _eAcces = 13;

  /// True when nothing in the home folder is gated: always on Linux and
  /// Windows, and on macOS only with Full Disk Access. Never raises a prompt.
  Future<bool> isOpen() async {
    switch (_platform) {
      case PlatformOs.linux || PlatformOs.windows:
        return true;
      case PlatformOs.macos:
        try {
          await _filesystem.openAndClose(path: privacyDatabasePath);
          return true;
        } on FileSystemException catch (error, stackTrace) {
          final code = error.osError?.errorCode;
          // A refusal is the expected answer without Full Disk Access.
          if (code != _ePerm && code != _eAcces) {
            Log.w("Could not tell whether Full Disk Access is granted", error, stackTrace);
          }
          return false;
        }
    }
  }

  /// True when [path], with every link in it followed, reads nothing gated,
  /// or when nothing is gated ([isOpen]). Never reads a gated folder.
  /// Whether [path] lies in a gated folder or reaches one through a link, on
  /// macOS, where such folders are gated without Full Disk Access; whatever
  /// access is granted now. Reads no gated folder.
  bool isBehindGate({required String path}) => _platform == PlatformOs.macos && safeLocalPath(path: path) == null;

  @override
  Future<bool> mayRead({required String path}) async => await isOpen() || safeLocalPath(path: path) != null;

  /// Where [path] really is, links followed, when nothing on the way is
  /// gated without Full Disk Access; null when it is, or is uncertain. Every
  /// part is checked before it is read, so the walk itself never touches a
  /// gated folder.
  String? safeLocalPath({required String path}) => _walk(path: path, gates: gated);

  String? _walk({required String path, required GatedFolders gates}) {
    if (!p.isAbsolute(path)) return null;
    var current = p.normalize(path);
    for (var hop = 0; hop < _maxLinkHops; hop++) {
      final parts = p.split(current);
      var resolved = parts.first;
      String? next;
      for (final (index, part) in parts.indexed.skip(1)) {
        final candidate = p.join(resolved, part);
        if (gates.contains(path: candidate)) return null;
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
}
