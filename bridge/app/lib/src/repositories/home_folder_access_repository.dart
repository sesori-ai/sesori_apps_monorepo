import "dart:io";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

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
}) {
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

  /// The folders nothing may read, not even to resolve a link: the gated
  /// ones while [isOpen] is false, and null once every folder can be read.
  Future<GatedFolders?> unreadableFolders() async => await isOpen() ? null : _gated;
}
