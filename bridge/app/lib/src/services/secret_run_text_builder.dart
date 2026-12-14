import "../repositories/models/secret_command_result.dart";
import "../repositories/models/session_notice.dart";
import "markdown_fence.dart";
import "secret_output_masker.dart";

/// Writes the approval To-do's details for a run_with_secret run, and the
/// notices that tell its session how it ended. Output given here is
/// already masked.
class const SecretRunTextBuilder() {
  /// The approval To-do's details, for apps that don't know the approval.
  String approvalDetails({required String secretTitle, required String command, required String folder}) => [
    "An agent asks to run this command with your secret “$secretTitle”:",
    markdownFenced(text: command),
    "In $folder",
    "Approve or deny it in an updated Sesori app.",
  ].join("\n\n");

  /// The answer to an agent that uses, or asks again for, the persistent
  /// secret [secretTitle] while this computer's secret store did not open on
  /// this start.
  String locked({required String secretTitle}) =>
      "“$secretTitle” is saved, but this computer's secret store wasn't available when Sesori started; it becomes "
      "usable after Sesori restarts with the store unlocked (normally after logging in to this computer).";

  SessionNotice ran({
    required String secretTitle,
    required String command,
    required SecretCommandRan result,
    required String stdout,
    required String stderr,
  }) {
    final how = switch (result) {
      SecretCommandExited(:final exitCode) => "exited $exitCode",
      SecretCommandTimedOut() => "timed out and was stopped",
      SecretCommandStopped() => "was stopped by a bridge shutdown",
      SecretCommandInterruptedBySleep() => "was stopped because the computer slept while it ran",
    };
    final cut = result.stdout.cut || result.stderr.cut;
    return _notice(
      summary: "Your command with “$secretTitle” $how.",
      guidance:
          "Your run_with_secret command ${_fenced(text: command)}\n$how. The secret is shown as "
          "${SecretOutputMasker.hidden} wherever it was in its output.\n\n"
          "stdout:${_fenced(text: stdout)}\n\n"
          "stderr:${_fenced(text: stderr)}"
          "${cut ? "\n\nThe output was longer, so only its start is shown." : ""}",
    );
  }

  SessionNotice couldNotStart({required String secretTitle, required String command, required String error}) => _notice(
    summary: "Your command with “$secretTitle” could not start.",
    guidance: "Your run_with_secret command ${_fenced(text: command)}\ncould not start: $error",
  );

  SessionNotice denied({required String secretTitle, required String command}) => _notice(
    summary: "The user denied your command with “$secretTitle”.",
    guidance:
        "The user denied your run_with_secret command ${_fenced(text: command)}\nIt did not run. Don't ask again "
        "for the same command unless the user tells you to.",
  );

  /// The run never got an answer, or can no longer happen, for [reason].
  SessionNotice cancelled({required String secretTitle, required String command, required String reason}) => _notice(
    summary: "Your command with “$secretTitle” was cancelled.",
    guidance: "Your run_with_secret command ${_fenced(text: command)}\ndid not run: $reason",
  );

  SessionNotice _notice({required String summary, required String guidance}) =>
      SessionNotice(summary: summary, guidance: guidance, reference: null, detail: null);

  static String _fenced({required String text}) => "\n${markdownFenced(text: text.trimRight())}";
}
