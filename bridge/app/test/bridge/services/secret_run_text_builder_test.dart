import "package:sesori_bridge/src/repositories/models/secret_command_result.dart";
import "package:sesori_bridge/src/repositories/models/secret_command_result.dart";
import "package:sesori_bridge/src/services/secret_run_text_builder.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriNotice;
import "package:test/test.dart";

void main() {
  const none = CapturedOutput(text: "", cut: false, malformed: false);

  for (final (result, summary) in const [
    (SecretCommandExited(exitCode: 0, stdout: none, stderr: none), null),
    (SecretCommandExited(exitCode: 1, stdout: none, stderr: none), "It ended with exit code 1."),
    (SecretCommandTimedOut(stdout: none, stderr: none), "It timed out and was stopped."),
    (SecretCommandStopped(stdout: none, stderr: none), "It was stopped because Sesori's bridge shut down."),
    (SecretCommandInterruptedBySleep(stdout: none, stderr: none), "It was stopped because the computer slept."),
  ]) {
    test("a command that ${summary ?? "succeeded"} is a failure only when it did not succeed", () {
      final notice = const SecretRunTextBuilder().ran(
        secretTitle: "Deploy key",
        command: "deploy",
        result: result,
        stdout: "",
        stderr: "",
      );
      expect(
        (notice.summary, notice.detail),
        summary == null
            ? ("Your command with “Deploy key” exited 0.", null)
            : ("The command with “Deploy key” failed.\n\n$summary", const SesoriNotice.failure()),
      );
    });
  }
}
