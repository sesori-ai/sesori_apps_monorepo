import "../api/shell_command_api.dart";
import "../repositories/models/session_notice.dart";
import "scheduled_task_change_description_builder.dart";
import "secret_output_masker.dart";

/// Writes the notices that tell a session how its run_with_secret ended.
/// The output given here is already masked.
class const SecretRunNoticeBuilder() {
  SessionNotice ran({
    required String secretTitle,
    required String command,
    required ShellCommandEnding ending,
    required String stdout,
    required String stderr,
    required bool cut,
  }) {
    final how = switch (ending) {
      ShellCommandExited(:final exitCode) => "exited $exitCode",
      ShellCommandTimedOut() => "timed out and was stopped",
      ShellCommandStopped() => "was stopped by a bridge shutdown",
      ShellCommandInterruptedBySleep() => "was stopped because the computer slept while it ran",
    };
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

  static String _fenced({required String text}) {
    final marker = ScheduledTaskChangeDescriptionBuilder.fence(text: text);
    return "\n$marker\n${text.trimRight()}\n$marker";
  }
}
