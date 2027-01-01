import "package:sesori_shared/sesori_shared.dart" show PageSecretRetention, SesoriNotice;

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

  /// The title of a script duty's approval To-do. Apps show it on the
  /// approval's card, which shows no details, so it names the duty and how
  /// often it runs: the user is to know the request comes back.
  String dutyApprovalTitle({required String dutyName, required int everyMinutes, required String secretTitle}) =>
      "Duty “$dutyName”, runs every ${interval(minutes: everyMinutes)}: run its script with “$secretTitle”";

  /// A script duty's approval To-do's details, for apps that don't know the
  /// approval.
  String dutyApprovalDetails({
    required String dutyName,
    required int everyMinutes,
    required String secretTitle,
    required String script,
    required String folder,
  }) {
    final duty = "Duty “$dutyName”, runs every ${interval(minutes: everyMinutes)}";
    return [
      "$duty, asks to run its script with your secret “$secretTitle”:",
      markdownFenced(text: script),
      "In $folder",
      "Approve lets this one run use the secret, and the next run asks again; Always allow lets every run use it.",
      "Approve or deny it in an updated Sesori app.",
    ].join("\n\n");
  }

  /// [minutes] as words: "minute", "15 minutes", "hour", "2 hours", "day".
  static String interval({required int minutes}) => switch (minutes) {
    1 => "minute",
    60 => "hour",
    1440 => "day",
    _ when minutes % 1440 == 0 => "${minutes ~/ 1440} days",
    _ when minutes % 60 == 0 => "${minutes ~/ 60} hours",
    _ => "$minutes minutes",
  };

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
    final failure = switch (result) {
      SecretCommandExited(exitCode: 0) => null,
      SecretCommandExited(:final exitCode) => "It ended with exit code $exitCode.",
      SecretCommandTimedOut() => "It timed out and was stopped.",
      SecretCommandStopped() => "It was stopped because Sesori's bridge shut down.",
      SecretCommandInterruptedBySleep() => "It was stopped because the computer slept.",
    };
    return _notice(
      summary: failure == null
          ? "Your command with “$secretTitle” $how."
          : "The command with “$secretTitle” failed.\n\n$failure",
      failed: failure != null,
      guidance:
          "Your run_with_secret command ${_fenced(text: command)}\n$how. The secret is shown as "
          "${SecretOutputMasker.hidden} wherever it was in its output.\n\n"
          "stdout:${_fenced(text: stdout)}\n\n"
          "stderr:${_fenced(text: stderr)}"
          "${cut ? "\n\nThe output was longer, so only its start is shown." : ""}",
    );
  }

  SessionNotice couldNotStart({required String secretTitle, required String command, required String error}) => _notice(
    summary: "The command with “$secretTitle” couldn't start.\n\nNothing ran.",
    failed: true,
    guidance: "Your run_with_secret command ${_fenced(text: command)}\ncould not start: $error",
  );

  /// The bridge crashed while the command ran, which nothing ended then.
  SessionNotice lostInCrash({required String secretTitle, required String command}) => _notice(
    summary: "Your command with “$secretTitle” may still be running: the bridge ended while it ran.",
    failed: true,
    guidance:
        "Your run_with_secret command ${_fenced(text: command)}\nwas running when the bridge ended unexpectedly. It "
        "may still be running, or have done all or part of its work; its output is lost. It was not run again: check "
        "whether it still runs and what it did before you call run_with_secret again. A secret kept for 1 day only "
        "went with the restart.",
  );

  /// The bridge shut down while the command ran, and stopped it.
  SessionNotice stoppedByRestart({required String secretTitle, required String command}) => _notice(
    summary: "Your command with “$secretTitle” was stopped by a bridge restart.",
    failed: true,
    guidance:
        "Your run_with_secret command ${_fenced(text: command)}\nwas running when the bridge restarted, which stopped "
        "it. It may have done part of its work, and its output is lost. It was not run again: check what it did before "
        "you call run_with_secret again. A secret kept for 1 day only went with the restart.",
  );

  SessionNotice denied({required String secretTitle, required String command}) => _notice(
    summary: "The user denied your command with “$secretTitle”.",
    failed: false,
    guidance:
        "The user denied your run_with_secret command ${_fenced(text: command)}\nIt did not run. Don't ask again "
        "for the same command unless the user tells you to.",
  );

  /// The run never got an answer, or can no longer happen, for [reason].
  SessionNotice cancelled({required String secretTitle, required String command, required String reason}) => _notice(
    summary: "Your command with “$secretTitle” was cancelled.",
    failed: false,
    guidance: "Your run_with_secret command ${_fenced(text: command)}\ndid not run: $reason",
  );

  /// The title of a save_secret_from_command approval To-do, shown on its
  /// card.
  String saveApprovalTitle({required String secretTitle}) => "Save a command's output as the secret “$secretTitle”";

  /// A save_secret_from_command approval To-do's details, for apps that
  /// don't know the approval.
  String saveApprovalDetails({
    required String secretTitle,
    required PageSecretRetention retention,
    required String command,
    required String folder,
  }) {
    final kept = _kept(retention: retention);
    return [
      "An agent asks to run this command and save what it prints as your secret “$secretTitle”, $kept:",
      markdownFenced(text: command),
      "In $folder",
      "The agent never sees the output: it gets only the secret's id, title and length.",
      "Approve or deny it in an updated Sesori app.",
    ].join("\n\n");
  }

  SessionNotice saved({
    required String secretTitle,
    required String command,
    required String secretId,
    required int bytes,
    required PageSecretRetention retention,
  }) => _notice(
    summary: "Saved your command's output as the secret “$secretTitle”.",
    failed: false,
    guidance:
        "Your save_secret_from_command command ${_fenced(text: command)}\nsucceeded: its output, $bytes bytes, is now "
        "the secret “$secretTitle” with id $secretId, ${_kept(retention: retention)}. Use it with run_with_secret.",
  );

  SessionNotice saveDenied({required String secretTitle, required String command}) => _notice(
    summary: "The user denied saving your command's output as “$secretTitle”.",
    failed: false,
    guidance:
        "The user denied your save_secret_from_command command ${_fenced(text: command)}\nIt did not run. Don't ask "
        "again for the same command unless the user tells you to.",
  );

  /// The save never got an answer, for [reason].
  SessionNotice saveCancelled({required String secretTitle, required String command, required String reason}) =>
      _notice(
        summary: "Saving your command's output as “$secretTitle” was cancelled.",
        failed: false,
        guidance: "Your save_secret_from_command command ${_fenced(text: command)}\ndid not run: $reason",
      );

  /// The save ran but kept nothing, for [reason].
  SessionNotice notSaved({required String secretTitle, required String command, required String reason}) => _notice(
    summary:
        "The output wasn't saved as “$secretTitle”.\n\n"
        "The command gave no secret Sesori could keep. The agent knows why.",
    failed: true,
    guidance: "Your save_secret_from_command command ${_fenced(text: command)}\nsaved nothing: $reason",
  );

  /// The bridge crashed while the save ran, whose command nothing ended then.
  SessionNotice saveLostInCrash({required String secretTitle, required String command}) => _notice(
    summary: "The command to save as “$secretTitle” may still be running: the bridge ended while it ran.",
    failed: true,
    guidance:
        "Your save_secret_from_command command ${_fenced(text: command)}\nwas running when the bridge ended "
        "unexpectedly. It may still be running, or have done all or part of its work. It was not run again: see with "
        "list_secrets whether “$secretTitle” was saved, and check whether the command still runs and what it did "
        "before you call save_secret_from_command again.",
  );

  /// The bridge shut down while the save ran, and stopped it.
  SessionNotice saveStoppedByRestart({required String secretTitle, required String command}) => _notice(
    summary: "Saving your command's output as “$secretTitle” was stopped by a bridge restart.",
    failed: true,
    guidance:
        "Your save_secret_from_command command ${_fenced(text: command)}\nwas running when the bridge restarted, which "
        "stopped it. It may have done part of its work. It was not run again: see with list_secrets whether "
        "“$secretTitle” was saved, and check what the command did before you call save_secret_from_command again.",
  );

  /// Why a save whose command exited [exitCode] saved nothing, with the
  /// start of its [stderr], already masked.
  String exitedReason({required int exitCode, required String stderr}) =>
      "it exited $exitCode. The start of its stderr, with anything like its stdout shown as "
      "${SecretOutputMasker.hidden}:${_fenced(text: stderr)}";

  static String _kept({required PageSecretRetention retention}) => switch (retention) {
    PageSecretRetention.persistent =>
      "kept in this computer's secret store until the user removes it in Settings › Secrets",
    PageSecretRetention.ephemeral ||
    PageSecretRetention.unknown => "kept 1 day in the bridge's memory and lost when it restarts",
  };

  SessionNotice _notice({required String summary, required bool failed, required String guidance}) => SessionNotice(
    summary: summary,
    guidance: guidance,
    reference: null,
    detail: failed ? const SesoriNotice.failure() : null,
  );

  static String _fenced({required String text}) => "\n${markdownFenced(text: text.trimRight())}";
}
