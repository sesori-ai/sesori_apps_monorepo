import "dart:io";

import "../../foundation/process_runner.dart";

/// Opens panes of macOS System Settings. macOS only.
class SystemSettingsApi({required final ProcessRunner _processRunner}) {
  static const String _fullDiskAccessPaneUrl =
      "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles";

  /// Opens Privacy & Security › Full Disk Access.
  Future<void> openFullDiskAccess() async {
    final result = await _processRunner.run(
      executable: "open",
      arguments: const [_fullDiskAccessPaneUrl],
      workingDirectory: null,
      environment: null,
    );
    if (result.exitCode != 0) {
      throw ProcessException("open", const [_fullDiskAccessPaneUrl], "${result.stderr}".trim(), result.exitCode);
    }
  }
}
