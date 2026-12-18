import "dart:io";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;

import "../foundation/process_runner.dart";

/// Free space on the volume that holds a folder, read through the host's own
/// tool: POSIX `df` on macOS and Linux, PowerShell on Windows.
sealed class DiskSpaceApi {
  /// The bytes free on the volume holding [path]. Throws when the tool fails
  /// or its output does not parse.
  Future<int> freeBytes({required String path});

  factory forPlatform({
    required PlatformOs platform,
    required ProcessRunner processRunner,
  }) => switch (platform) {
    PlatformOs.macos || PlatformOs.linux => _PosixDiskSpaceApi(processRunner: processRunner),
    PlatformOs.windows => _WindowsDiskSpaceApi(processRunner: processRunner),
  };
}

/// `df -Pk`: the Available column, in 1024-byte blocks, of its one filesystem
/// line, matched by the numbers before the Capacity percentage, since the
/// filesystem name and mount point may hold spaces.
final class _PosixDiskSpaceApi({required final ProcessRunner _processRunner}) implements DiskSpaceApi {
  @override
  Future<int> freeBytes({required String path}) async {
    final output = await _runTool(processRunner: _processRunner, executable: "df", arguments: ["-Pk", path]);
    final match = RegExp(r"\s(\d+)\s+(\d+)\s+(\d+)\s+\d+%\s").allMatches(output).lastOrNull;
    final available = match == null ? null : int.tryParse(match.group(3) ?? "");
    if (available == null) throw FormatException("Unexpected df output", output);
    return available * 1024;
  }
}

/// PowerShell: the free bytes of the drive holding the folder.
final class _WindowsDiskSpaceApi({required final ProcessRunner _processRunner}) implements DiskSpaceApi {
  @override
  Future<int> freeBytes({required String path}) async {
    final output = await _runTool(
      processRunner: _processRunner,
      executable: "powershell",
      arguments: [
        "-NoProfile",
        "-NonInteractive",
        "-Command",
        "(Get-Item -LiteralPath '${path.replaceAll("'", "''")}').PSDrive.Free",
      ],
    );
    final free = int.tryParse(output.trim());
    if (free == null) throw FormatException("Unexpected PowerShell free space output", output);
    return free;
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
