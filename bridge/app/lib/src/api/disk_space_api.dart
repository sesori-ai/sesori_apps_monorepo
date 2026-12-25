import "dart:io";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;

import "../foundation/process_runner.dart";

/// The free bytes and the size of a volume.
typedef DiskSpace = ({int freeBytes, int totalBytes});

/// Free space and size of the volume that holds a folder, read through the host's own
/// tool: POSIX `df` on macOS and Linux, PowerShell on Windows.
sealed class DiskSpaceApi {
  /// The space of the volume holding [path]. Throws when the tool fails or its
  /// output does not parse.
  Future<DiskSpace> read({required String path});

  factory forPlatform({
    required PlatformOs platform,
    required ProcessRunner processRunner,
  }) => switch (platform) {
    PlatformOs.macos || PlatformOs.linux => _PosixDiskSpaceApi(processRunner: processRunner),
    PlatformOs.windows => _WindowsDiskSpaceApi(processRunner: processRunner),
  };
}

/// `df -Pk`: the blocks and Available columns, in 1024-byte blocks, of its one
/// filesystem line, matched by the numbers before the Capacity percentage, since the
/// filesystem name and mount point may hold spaces.
final class _PosixDiskSpaceApi({required final ProcessRunner _processRunner}) implements DiskSpaceApi {
  @override
  Future<DiskSpace> read({required String path}) async {
    final output = await _runTool(processRunner: _processRunner, executable: "df", arguments: ["-Pk", path]);
    final match = RegExp(r"\s(\d+)\s+(\d+)\s+(\d+)\s+\d+%\s").allMatches(output).lastOrNull;
    final total = match == null ? null : int.tryParse(match.group(1) ?? "");
    final available = match == null ? null : int.tryParse(match.group(3) ?? "");
    if (total == null || available == null) throw FormatException("Unexpected df output", output);
    return (freeBytes: available * 1024, totalBytes: total * 1024);
  }
}

/// PowerShell: the free and used bytes of the drive holding the folder.
final class _WindowsDiskSpaceApi({required final ProcessRunner _processRunner}) implements DiskSpaceApi {
  @override
  Future<DiskSpace> read({required String path}) async {
    final output = await _runTool(
      processRunner: _processRunner,
      executable: "powershell",
      arguments: [
        "-NoProfile",
        "-NonInteractive",
        "-Command",
        "\$d = (Get-Item -LiteralPath '${path.replaceAll("'", "''")}').PSDrive; '{0} {1}' -f \$d.Free, \$d.Used",
      ],
    );
    final match = RegExp(r"^(\d+) (\d+)$").firstMatch(output.trim());
    final free = match == null ? null : int.tryParse(match.group(1) ?? "");
    final used = match == null ? null : int.tryParse(match.group(2) ?? "");
    if (free == null || used == null) throw FormatException("Unexpected PowerShell disk space output", output);
    return (freeBytes: free, totalBytes: free + used);
  }
}

Future<String> _runTool({
  required ProcessRunner processRunner,
  required String executable,
  required List<String> arguments,
}) async {
  final result = await processRunner.run(
    executable: executable,
    arguments: arguments,
    workingDirectory: null,
    environment: null,
  );
  if (result.exitCode != 0) {
    throw ProcessException(executable, arguments, "${result.stderr}", result.exitCode);
  }
  return "${result.stdout}";
}
