import "dart:io";

import "package:meta/meta.dart" show visibleForTesting;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

/// Opens [path] for reading and closes it again, reading nothing.
typedef ProtectedFileOpener = Future<void> Function({required String path});

/// Whether a walk of the user's home folder can read every folder in it
/// without the system asking first.
///
/// macOS gates Desktop, Documents, Downloads and iCloud Drive behind one
/// privacy prompt per folder, raised for the app that started the bridge (the
/// Sesori app, or the terminal running it), and the prompt holds the reading
/// process until answered. Only Full Disk Access lifts every gate, and it can
/// be checked without a prompt: the system's privacy database opens only with
/// it. Linux and Windows have no such gate.
class HomeFolderAccess.forTesting({required final bool _isMacOS, required final ProtectedFileOpener _open}) {
  new() : this.forTesting(isMacOS: Platform.isMacOS, open: _openReadOnly);

  @visibleForTesting
  this;

  /// The system-wide privacy database, on every macOS install and readable
  /// only with Full Disk Access. The desktop app probes the same file.
  @visibleForTesting
  static const protectedFilePath = "/Library/Application Support/com.apple.TCC/TCC.db";

  /// True when nothing in the home folder is gated: always off macOS, and on
  /// macOS only with Full Disk Access. Never raises a prompt.
  Future<bool> isOpen() async {
    if (!_isMacOS) return true;
    try {
      await _open(path: protectedFilePath);
      return true;
    } on FileSystemException catch (error, stackTrace) {
      final code = error.osError?.errorCode;
      // EPERM or EACCES: no Full Disk Access, the expected answer.
      if (code != 1 && code != 13) Log.w("Could not tell whether Full Disk Access is granted", error, stackTrace);
      return false;
    }
  }

  static Future<void> _openReadOnly({required String path}) async {
    final file = await File(path).open();
    await file.close();
  }
}
