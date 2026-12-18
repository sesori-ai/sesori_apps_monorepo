import "dart:io";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;

import "../foundation/process_runner.dart";

/// Free space on the volume that holds a folder, read through the host's own
/// tool: POSIX `df` on macOS and Linux, PowerShell on Windows.
class DiskSpaceApi({required final ProcessRunner _processRunner, required final PlatformOs _platform}) {
  /// The bytes free on the volume holding [path]. Throws when the tool fails
  /// or its output does not parse.
  Future<int> freeBytes({required String path}) async {
    final (executable, arguments) = switch (_platform) {
      PlatformOs.macos || PlatformOs.linux => ("df", ["-Pk", path]),
      PlatformOs.windows => (
        "powershell",
        [
          "-NoProfile",
          "-NonInteractive",
          "-Command",
          "(Get-Item -LiteralPath '${path.replaceAll("'", "''")}').PSDrive.Free",
        ],
      ),
    };
    final result = await _processRunner.run(
      executable: executable,
      arguments: arguments,
      workingDirectory: null,
      environment: null,
    );
    if (result.exitCode != 0) {
      throw ProcessException(executable, arguments, "${result.stderr}", result.exitCode);
    }
    final output = "${result.stdout}";
    return switch (_platform) {
      PlatformOs.macos || PlatformOs.linux => parseDfFreeBytes(output: output),
      PlatformOs.windows => _parsePowerShellFreeBytes(output: output),
    };
  }

  /// The free bytes in `df -Pk` output: the Available column, in 1024-byte
  /// blocks, of its one filesystem line. Matched by the numbers before the
  /// Capacity percentage, since the filesystem name and mount point may hold
  /// spaces.
  static int parseDfFreeBytes({required String output}) {
    final match = RegExp(r"\s(\d+)\s+(\d+)\s+(\d+)\s+\d+%\s").allMatches(output).lastOrNull;
    final available = match == null ? null : int.tryParse(match.group(3) ?? "");
    if (available == null) throw FormatException("Unexpected df output", output);
    return available * 1024;
  }

  static int _parsePowerShellFreeBytes({required String output}) {
    final free = int.tryParse(output.trim());
    if (free == null) throw FormatException("Unexpected PowerShell free space output", output);
    return free;
  }
}
