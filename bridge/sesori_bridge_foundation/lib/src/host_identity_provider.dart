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
class const HostIdentityProvider() {
  HostIdentity read() {
    final environment = Platform.environment;
    return HostIdentity(
      homeDirectory: resolveUserHomeDirectory(environment: environment),
      userName: _nonBlank(environment["USER"]) ?? _nonBlank(environment["USERNAME"]),
      hostName: _hostName(),
      os:
          const OsVersionFormatter().format(
            operatingSystem: Platform.operatingSystem,
            operatingSystemVersion: Platform.operatingSystemVersion,
            osReleaseContents: _linuxOsRelease(),
          ) ??
          Platform.operatingSystem,
    );
  }

  /// `Platform.localHostname` throws where the host name cannot resolve, such
  /// as in some containers.
  static String? _hostName() {
    try {
      return _nonBlank(Platform.localHostname);
    } on SocketException catch (error) {
      Log.w("Could not read the host name", error);
      return null;
    }
  }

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
