import "dart:io";

import "../../foundation/process_runner.dart";

/// Reads which systemd unit runs this process and that unit's `Restart=`
/// setting. Linux only.
class SystemdUnitApi({required final ProcessRunner _processRunner}) {
  /// This process's cgroup lines (`/proc/self/cgroup`).
  Future<String> readOwnCgroup() => File("/proc/self/cgroup").readAsString();

  /// [unit]'s raw `Restart=` value, from the user manager when [userManager],
  /// otherwise the system one. Null when `systemctl` fails.
  Future<String?> readRestartSetting({required String unit, required bool userManager}) async {
    final result = await _processRunner.run(
      executable: "systemctl",
      arguments: [if (userManager) "--user", "show", "--property=Restart", "--value", unit],
      workingDirectory: null,
      environment: null,
      timeout: const Duration(seconds: 5),
    );
    if (result.exitCode != 0) {
      return null;
    }
    return result.stdout.toString().trim();
  }
}
