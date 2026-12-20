import "dart:io";

import "package:sesori_bridge/src/foundation/process_runner.dart";

class const Invocation({
  required final String executable,
  required final List<String> arguments,
  required final String? workingDirectory,
});

class FakeProcessRunner() implements ProcessRunner {
  @override
  void killRunning() {}
  @override
  Future<int> startDetached({
    required String executable,
    required List<String> arguments,
  }) async {
    throw UnimplementedError();
  }

  ProcessResult Function({required List<String> arguments}) responder = _defaultResponder;
  final List<Invocation> invocations = <Invocation>[];

  /// Shared responder for git commands introduced alongside session diff
  /// collection (e.g. untracked file listing).
  static ProcessResult? supportGitDiffCalls(List<String> arguments, {String untrackedOutput = ""}) {
    if (arguments.isNotEmpty && arguments[0] == "cat-file") {
      return ProcessResult(1, 0, "0\n", "");
    }
    if (arguments.length >= 3 &&
        arguments[0] == "ls-files" &&
        arguments[1] == "--others" &&
        arguments[2] == "--exclude-standard") {
      return ProcessResult(1, 0, untrackedOutput, "");
    }
    return null;
  }

  @override
  Future<ProcessResult> run({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    invocations.add(
      Invocation(
        executable: executable,
        arguments: List<String>.from(arguments),
        workingDirectory: workingDirectory,
      ),
    );
    return responder(arguments: arguments);
  }

  static ProcessResult _defaultResponder({required List<String> arguments}) {
    throw StateError("Unexpected git call: $arguments");
  }
}
