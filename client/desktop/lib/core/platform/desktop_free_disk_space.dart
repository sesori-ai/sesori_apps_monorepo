import "dart:io";

import "package:flutter/foundation.dart" show TargetPlatform, defaultTargetPlatform, visibleForTesting;
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Reads the free space through the computer's own tool: `df` on macOS and
/// Linux, PowerShell on Windows.
@LazySingleton(as: FreeDiskSpace)
class const DesktopFreeDiskSpace.forTesting({
  required final Future<ProcessResult> Function({required String executable, required List<String> arguments})
  _runProcess,
}) implements FreeDiskSpace {
  @factoryMethod
  const new() : this.forTesting(runProcess: _run);

  @visibleForTesting
  this;

  static Future<ProcessResult> _run({required String executable, required List<String> arguments}) =>
      Process.run(executable, arguments);

  @override
  Future<int> freeBytes({required String folder}) => switch (defaultTargetPlatform) {
    TargetPlatform.windows => _windows(folder: folder),
    TargetPlatform.macOS || TargetPlatform.linux => _posix(folder: folder),
    TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => throw UnsupportedError("Desktop only"),
  };

  /// The Available column of `df -Pk`, in 1024-byte blocks, found by the
  /// numbers before the Capacity percentage: names may hold spaces.
  Future<int> _posix({required String folder}) async {
    final output = await _output(executable: "df", arguments: ["-Pk", folder]);
    final blocks = RegExp(r"\s\d+\s+\d+\s+(\d+)\s+\d+%\s").allMatches(output).lastOrNull?.group(1);
    return _parse(number: blocks, output: output) * 1024;
  }

  Future<int> _windows({required String folder}) async {
    final output = await _output(
      executable: "powershell",
      arguments: [
        "-NoProfile",
        "-NonInteractive",
        "-Command",
        "(Get-Item -LiteralPath '${folder.replaceAll("'", "''")}').PSDrive.Free",
      ],
    );
    return _parse(number: output.trim(), output: output);
  }

  int _parse({required String? number, required String output}) =>
      int.tryParse(number ?? "") ?? (throw FormatException("Unexpected free space output", output));

  Future<String> _output({required String executable, required List<String> arguments}) async {
    final result = await _runProcess(executable: executable, arguments: arguments);
    if (result.exitCode != 0) {
      throw ProcessException(executable, arguments, result.stderr.toString(), result.exitCode);
    }
    return result.stdout.toString();
  }
}
