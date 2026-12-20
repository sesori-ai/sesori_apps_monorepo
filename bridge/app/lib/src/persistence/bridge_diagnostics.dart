import "dart:io";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/home_folder_access_repository.dart";

/// Startup diagnostics for the bridge.
///
/// Runs checks that help surface configuration or permission issues early,
/// before the user encounters them at runtime.
class BridgeDiagnostics({required final bool _isSupervised, required final HomeFolderAccessRepository _homeAccess}) {
  Future<bool> checkGitAvailable() async {
    try {
      final result = await Process.run("git", ["--version"]);
      if (result.exitCode != 0) {
        Log.w("git is not available - worktree creation will be skipped.");
        return false;
      }
      Log.d("Git available: ${result.stdout.toString().trim()}");
      return true;
    } on Object {
      Log.w("git is not installed - worktree creation will be skipped.");
      return false;
    }
  }

  /// Whether the home folder is open to the bridge and its harnesses: on
  /// macOS, whether the responsible app has Full Disk Access. Checked without
  /// touching a gated folder, since that would raise a privacy prompt the
  /// user has no context for. A command-line bridge tells its user through
  /// `FullDiskAccessPromptService`, so only the supervised case is logged.
  Future<bool> checkFilesystemAccess() async {
    final open = await _homeAccess.isOpen();
    if (open) {
      Log.d("Filesystem access check passed.");
    } else if (_isSupervised) {
      Log.w(
        "Folders such as ~/Desktop, ~/Documents and ~/Downloads are gated: the Sesori desktop app may need Full Disk "
        "Access (System Settings → Privacy & Security → Full Disk Access).",
      );
    } else {
      Log.d("Filesystem access check: Full Disk Access is off for this command-line bridge.");
    }
    return open;
  }
}
