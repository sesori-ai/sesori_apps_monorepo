import "../foundation/process_runner.dart";

/// Tells one start of this Mac from the next.
class const ComputerBootApi({required final ProcessRunner _processRunner}) {
  /// The id macOS gave its current start, or null when it names none.
  Future<String?> currentBootId() async {
    final result = await _processRunner.run(
      executable: "/usr/sbin/sysctl",
      arguments: const ["-n", "kern.bootsessionuuid"],
      workingDirectory: null,
      environment: null,
    );
    final id = result.stdout.toString().trim();
    return result.exitCode == 0 && id.isNotEmpty ? id : null;
  }
}
