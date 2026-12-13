import "dart:io";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "os_version_formatter.dart";
import "sesori_data_directory.dart";

/// Who and where the bridge runs: the values an issue report's redaction
/// replaces, and the operating system it attaches. An unknown value is null.
final class const HostIdentity({
  required final String? homeDirectory,
  required final String? userName,
  required final String? hostName,

  /// Such as `macOS 15.2`, or the bare platform name when no version reads.
  required final String os,
});

/// Reads [HostIdentity] from the running process.
class const HostIdentityProvider({
  /// The stable machine name the bridge registers with (macOS `LocalHostName`,
  /// else the host name); null when only the generic fallback name is known.
  required final String? _machineName,
}) {
  HostIdentity read() {
    final environment = Platform.environment;
    return HostIdentity(
      homeDirectory: resolveUserHomeDirectory(environment: environment),
      userName: _nonBlank(environment["USER"]) ?? _nonBlank(environment["USERNAME"]),
      hostName: _nonBlank(_machineName),
      os: osVersion() ?? Platform.operatingSystem,
    );
  }

  /// Such as `macOS 15.2`; null when no version reads.
  String? osVersion() => const OsVersionFormatter().format(
    operatingSystem: Platform.operatingSystem,
    operatingSystemVersion: Platform.operatingSystemVersion,
    osReleaseContents: _linuxOsRelease(),
  );

  /// `/etc/os-release` holds the Linux distro name and version.
  static String? _linuxOsRelease() {
    if (!Platform.isLinux) return null;
    try {
      return File("/etc/os-release").readAsStringSync();
    } on IOException catch (error) {
      Log.w("Could not read /etc/os-release", error);
      return null;
    }
  }

  static String? _nonBlank(String? value) => value == null || value.trim().isEmpty ? null : value;
}
