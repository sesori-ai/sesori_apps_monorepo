import "dart:io";

import "../../foundation/process_runner.dart";

/// What `systemctl show` printed, unparsed.
typedef SystemctlShowOutput = ({int exitCode, String stdout, String stderr});

/// The raw systemd facts about this process: whether systemd started it, its
/// pid, its cgroup, and `systemctl show` for a unit. Linux only.
class SystemdUnitApi({
  required final ProcessRunner _processRunner,
  required final Map<String, String> _environment,
  required final bool _isLinux,

  /// This process's pid.
  required final int ownPid,
}) {
  /// Whether systemd started this process: Linux, with systemd's
  /// `INVOCATION_ID` or `NOTIFY_SOCKET` set.
  bool get startedBySystemd =>
      _isLinux && (_environment.containsKey("INVOCATION_ID") || _environment.containsKey("NOTIFY_SOCKET"));

  /// This process's cgroup lines (`/proc/self/cgroup`).
  Future<String> readOwnCgroup() => File("/proc/self/cgroup").readAsString();

  /// `systemctl show` of [properties] for [unit], from the user manager when
  /// [userManager], otherwise the system one, as `KEY=VALUE` lines.
  Future<SystemctlShowOutput> showUnit({
    required String unit,
    required bool userManager,
    required List<String> properties,
  }) async {
    final result = await _processRunner.run(
      executable: "systemctl",
      arguments: [if (userManager) "--user", "show", for (final property in properties) "--property=$property", unit],
      workingDirectory: null,
      environment: null,
      timeout: const Duration(seconds: 5),
    );
    return (exitCode: result.exitCode, stdout: result.stdout.toString(), stderr: result.stderr.toString());
  }
}
