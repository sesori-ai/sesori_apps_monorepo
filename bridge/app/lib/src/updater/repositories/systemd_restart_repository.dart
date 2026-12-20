import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/systemd_unit_api.dart";

/// The systemd `Restart=` settings, as `systemctl show` prints them.
enum SystemdRestartPolicy() {
  no,
  always,
  onSuccess,
  onFailure,
  onAbnormal,
  onWatchdog,
  onAbort;

  /// Null for a value this bridge doesn't know.
  static SystemdRestartPolicy? parse({required String value}) => switch (value) {
    "no" => no,
    "always" => always,
    "on-success" => onSuccess,
    "on-failure" => onFailure,
    "on-abnormal" => onAbnormal,
    "on-watchdog" => onWatchdog,
    "on-abort" => onAbort,
    _ => null,
  };
}

const String _restart = "Restart";
const String _remainAfterExit = "RemainAfterExit";
const String _restartPreventExitStatus = "RestartPreventExitStatus";
const String _mainPid = "MainPID";

/// Whether systemd brings this bridge back after a clean exit, so a client
/// can restart it into an installed update. Linux only, and it fails closed:
/// any doubt answers no.
///
/// It takes all of these: this process is the unit's main process,
/// `Restart=always` or `on-success`, exit status 0 isn't in
/// `RestartPreventExitStatus=`, and `RemainAfterExit=no` (otherwise the unit
/// stays active after the exit and is never restarted).
class SystemdRestartRepository({required final SystemdUnitApi _api}) {
  Future<bool> restartsOnCleanExit() async {
    if (!_api.startedBySystemd) {
      return false;
    }
    try {
      final unit = _serviceUnit(cgroup: await _api.readOwnCgroup());
      if (unit == null) {
        Log.w("Started by systemd, but no service unit ends this process's cgroup");
        return false;
      }
      final output = await _api.showUnit(
        unit: unit.name,
        userManager: unit.userManager,
        properties: const [_restart, _remainAfterExit, _restartPreventExitStatus, _mainPid],
      );
      if (output.exitCode != 0) {
        Log.w("systemctl show ${unit.name} exited ${output.exitCode}: ${output.stderr.trim()}");
        return false;
      }
      return _restartsOnCleanExit(
        unit: unit.name,
        properties: _properties(stdout: output.stdout),
      );
    } on Object catch (error, stackTrace) {
      Log.w("Couldn't tell whether systemd restarts this bridge", error, stackTrace);
      return false;
    }
  }

  bool _restartsOnCleanExit({required String unit, required Map<String, String> properties}) {
    final mainPid = int.tryParse(properties[_mainPid] ?? "");
    if (mainPid != _api.ownPid) {
      Log.i("This bridge isn't $unit's main process (MainPID ${properties[_mainPid]}), so it won't restart it");
      return false;
    }
    switch (properties[_remainAfterExit]) {
      case "no":
        break;
      case "yes":
        Log.i("$unit has RemainAfterExit=yes, so it stays active after an exit and won't restart this bridge");
        return false;
      case final value:
        Log.e("Unknown systemd RemainAfterExit= value '$value' for $unit");
        return false;
    }
    // Exit codes and signals, separated by spaces; 0 is a clean exit.
    final preventedValue = properties[_restartPreventExitStatus] ?? "";
    final prevented = preventedValue.split(" ");
    if (prevented.contains("0") || prevented.contains("SUCCESS")) {
      Log.i("$unit has RestartPreventExitStatus=$preventedValue, so it won't restart this bridge after a clean exit");
      return false;
    }
    final value = properties[_restart] ?? "";
    switch (SystemdRestartPolicy.parse(value: value)) {
      case SystemdRestartPolicy.always || SystemdRestartPolicy.onSuccess:
        return true;
      case SystemdRestartPolicy.no ||
          SystemdRestartPolicy.onFailure ||
          SystemdRestartPolicy.onAbnormal ||
          SystemdRestartPolicy.onWatchdog ||
          SystemdRestartPolicy.onAbort:
        Log.i("$unit has Restart=$value, so it won't restart this bridge after a clean exit");
        return false;
      case null:
        Log.e("Unknown systemd Restart= value '$value' for $unit");
        return false;
    }
  }

  static Map<String, String> _properties({required String stdout}) => {
    for (final line in stdout.split("\n"))
      if (line.indexOf("=") case final index when index > 0) line.substring(0, index): line.substring(index + 1).trim(),
  };

  /// The `.service` unit that ends the unified (`0::`) cgroup line, and whether a
  /// user manager (`user@UID.service`) runs it.
  static ({String name, bool userManager})? _serviceUnit({required String cgroup}) {
    for (final line in cgroup.split("\n")) {
      if (!line.startsWith("0::")) continue;
      final segments = line.substring(3).split("/");
      final name = segments.last;
      // A process in a scope or a sub-cgroup isn't the service's main process.
      if (!name.endsWith(".service") || name.startsWith("user@")) return null;
      return (name: name, userManager: segments.any((segment) => segment.startsWith("user@")));
    }
    return null;
  }
}
