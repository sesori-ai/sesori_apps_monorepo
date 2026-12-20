import "dart:io";

import "../../foundation/process_runner.dart";

/// The macOS System Settings panes the bridge opens.
enum SystemSettingsPane() {
  /// Privacy & Security › Full Disk Access.
  fullDiskAccess,

  /// General › Sharing, which holds Remote Login and its "Allow full disk
  /// access for remote users" switch.
  sharing;

  String get url => switch (this) {
    SystemSettingsPane.fullDiskAccess => "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles",
    SystemSettingsPane.sharing => "x-apple.systempreferences:com.apple.Sharing-Settings.extension",
  };
}

/// Opens panes of macOS System Settings. macOS only.
class SystemSettingsApi({required final ProcessRunner _processRunner}) {
  Future<void> open({required SystemSettingsPane pane}) async {
    final result = await _processRunner.run(
      executable: "open",
      arguments: [pane.url],
      workingDirectory: null,
      environment: null,
    );
    if (result.exitCode != 0) {
      throw ProcessException("open", [pane.url], "${result.stderr}".trim(), result.exitCode);
    }
  }
}
