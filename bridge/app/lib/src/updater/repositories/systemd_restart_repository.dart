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

/// Whether systemd brings this bridge back after a clean exit, so a client
/// can restart it into an installed update. Linux only, and it fails closed:
/// any doubt answers no.
class SystemdRestartRepository({
  required final SystemdUnitApi _api,
  required final Map<String, String> _environment,
  required final bool _isLinux,
}) {
  Future<bool> restartsOnCleanExit() async {
    if (!_isLinux || (_environment["INVOCATION_ID"] == null && _environment["NOTIFY_SOCKET"] == null)) {
      return false;
    }
    try {
      final unit = _serviceUnit(cgroup: await _api.readOwnCgroup());
      if (unit == null) {
        Log.w("Running under systemd, but no service unit found in this process's cgroup");
        return false;
      }
      final value = await _api.readRestartSetting(unit: unit.name, userManager: unit.userManager);
      if (value == null) {
        Log.w("Couldn't read Restart= for ${unit.name}");
        return false;
      }
      switch (SystemdRestartPolicy.parse(value: value)) {
        case SystemdRestartPolicy.always || SystemdRestartPolicy.onSuccess:
          return true;
        case SystemdRestartPolicy.no ||
            SystemdRestartPolicy.onFailure ||
            SystemdRestartPolicy.onAbnormal ||
            SystemdRestartPolicy.onWatchdog ||
            SystemdRestartPolicy.onAbort:
          return false;
        case null:
          Log.e("Unknown systemd Restart= value '$value' for ${unit.name}");
          return false;
      }
    } on Object catch (error, stackTrace) {
      Log.w("Couldn't tell whether systemd restarts this bridge", error, stackTrace);
      return false;
    }
  }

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
