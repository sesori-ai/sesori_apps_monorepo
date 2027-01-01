import "dart:convert";

import "../models/pull_request_target.dart";
import "../repositories/models/pull_request_monitor_config.dart";
import "../repositories/models/pull_request_snapshot.dart" show sesoriReplyMarker;
import "models/pull_request_approval_answer.dart";
import "models/pull_request_config_change.dart";

/// The PR monitor's settings in words: the Allow card for turning auto-merge
/// on by default, the notice of its answer, and the settings line tools
/// show.
class const PullRequestConfigDescriptionBuilder() {
  /// The card's title, also what the user's list of requests shows.
  static const String approvalTitle = "Sesori: PR monitor auto-merge";

  /// The card's Markdown: what [change] turns on, given [config] before it.
  String approvalBody({required PullRequestAutoMergeDefaultChange change, required PullRequestMonitorConfig config}) {
    final what = switch (change) {
      PullRequestGlobalAutoMerge() => "Turn auto-merge on by default for **every repository**",
      PullRequestRepositoryAutoMerge(:final repositoryKey) => "Turn auto-merge on by default for **$repositoryKey**",
      PullRequestRepositoryAutoMergeCleared(:final repositoryKey) =>
        "Remove **$repositoryKey**'s own auto-merge setting (off), so it follows the default for every repository, "
            "which is on",
    };
    final kept = config.repositoryAutoMerge.isNotEmpty && change is PullRequestGlobalAutoMerge
        ? " Repositories with their own setting keep it."
        : "";
    return "$what?\n\n"
        "A PR an agent then watches without choosing auto-merge is squash-merged, titled with only the PR title, as "
        "soon as the agent marks it ready, without waiting for human review.$kept PRs already watched keep their "
        "choice.";
  }

  /// The reply token command approval's title.
  static const String replyTokenApprovalTitle = "Use a new reply token command";

  /// The approval's Markdown for letting the bridge run [command] to get the
  /// token replies post with, for the session card and apps that don't know
  /// the approval To-do. The command shows as its JSON argument list in a
  /// code block, with backticks escaped, so every argument reads exactly as
  /// it runs.
  String replyTokenApprovalBody({required List<String> command}) =>
      "Let the PR monitor run this command to get the GitHub token it posts PR replies with?\n\n"
      "```\n${jsonEncode(command).replaceAll("`", r"\u0060")}\n```\n\n"
      "The command runs on this computer each time an agent replies on a PR, with `{owner}` replaced by the PR's "
      "owner. Replies then come from the token's account, such as the Sesori Bot app, instead of your GitHub account. "
      "The token it prints is used for the reply and never shown in the chat.";

  /// [command] as one shell line for the approval To-do: each argument
  /// shell-quoted unless it is plain (a `~` is quoted: no shell expands it), and every control or invisible
  /// formatting character shown as its `\u{...}` code, so nothing in it can
  /// hide or reorder what runs.
  String replyTokenCommandDisplay({required List<String> command}) =>
      command.map((argument) => _shellWord(argument: argument)).join(" ");

  static final RegExp _plainWord = RegExp(r"^[A-Za-z0-9_@%+=:,./{}-]+$");

  static String _shellWord({required String argument}) {
    final visible = String.fromCharCodes(
      argument.runes.expand(
        (rune) => _isHidden(rune: rune) ? r"\u{".codeUnits + rune.toRadixString(16).codeUnits + "}".codeUnits : [rune],
      ),
    );
    if (_plainWord.hasMatch(visible)) return visible;
    return "'${visible.replaceAll("'", r"'\''")}'";
  }

  static bool _isHidden({required int rune}) =>
      rune < 0x20 ||
      (rune >= 0x7F && rune <= 0x9F) ||
      rune == 0xAD ||
      rune == 0x061C ||
      (rune >= 0x200B && rune <= 0x200F) ||
      (rune >= 0x2028 && rune <= 0x202E) ||
      (rune >= 0x2060 && rune <= 0x206F) ||
      rune == 0xFEFF;

  /// The notice line the user sees once they answered the reply token card.
  String replyTokenOutcomeSummary({required bool allowed}) =>
      "PR monitor: reply token command ${allowed ? "allowed" : "declined"}";

  /// What the agent reads beside [replyTokenOutcomeSummary]; [config] is the
  /// settings now in effect.
  String replyTokenOutcomeGuidance({required bool allowed, required PullRequestMonitorConfig config}) => allowed
      ? "The user allowed the reply token command; reply_on_pr posts with its token from now on. "
            "${settingsText(config: config)}"
      : "The user declined the reply token command; nothing changed. Do not ask again unless the user does. "
            "${settingsText(config: config)}";

  /// The card's Markdown for turning auto-merge on for one watched PR.
  String pullRequestApprovalBody({required PullRequestTarget target}) =>
      "Turn auto-merge on for **${target.displayKey}**?\n\n"
      "The agent asked for it. Once the agent marks the PR ready, it is squash-merged, titled with only the PR title, "
      "without waiting for human review.";

  /// The notice line the user sees once they answered a PR's card.
  String pullRequestOutcomeSummary({required PullRequestTarget target, required PullRequestApprovalAnswer answer}) =>
      "PR monitor: auto-merge for ${target.displayKey} ${_answered(answer: answer)}";

  /// What the agent reads beside [pullRequestOutcomeSummary].
  String pullRequestOutcomeGuidance({required PullRequestTarget target, required PullRequestApprovalAnswer answer}) =>
      switch (answer) {
        PullRequestApprovalAnswer.allowed =>
          "The user allowed auto-merge for ${target.displayKey}: marking it ready, automatically or with "
              "mark_pr_ready, is now the merge approval, and Sesori makes one squash-merge attempt for the accepted "
              "head. Assess the PR again, and once nothing is left to do, call mark_pr_ready; never hold it back to "
              "wait for a human.",
        PullRequestApprovalAnswer.declined =>
          "The user declined auto-merge for ${target.displayKey}; it stays off, so marking it ready hands it to a "
              "human reviewer. Do not ask again unless the user does.",
        PullRequestApprovalAnswer.outdated =>
          "The user allowed auto-merge for ${target.displayKey}, but this session no longer watches it, or its "
              "auto-merge was set again while they decided, so nothing changed.",
      };

  /// The notice line the user sees once they answered.
  String outcomeSummary({
    required PullRequestAutoMergeDefaultChange change,
    required PullRequestApprovalAnswer answer,
  }) => "PR monitor: auto-merge by default for ${_scope(change: change)} ${_answered(answer: answer)}";

  String _answered({required PullRequestApprovalAnswer answer}) => switch (answer) {
    PullRequestApprovalAnswer.allowed => "allowed",
    PullRequestApprovalAnswer.declined => "declined",
    PullRequestApprovalAnswer.outdated => "not applied",
  };

  /// What the agent reads beside [outcomeSummary]; [config] is the settings
  /// now in effect.
  String outcomeGuidance({
    required PullRequestAutoMergeDefaultChange change,
    required PullRequestApprovalAnswer answer,
    required PullRequestMonitorConfig config,
  }) => switch (answer) {
    PullRequestApprovalAnswer.allowed =>
      "The user allowed turning auto-merge on by default for ${_scope(change: change)}. PRs watched there from now "
          "on without choosing auto-merge get it; PRs already watched keep their choice. ${settingsText(config: config)}",
    PullRequestApprovalAnswer.declined =>
      "The user declined turning auto-merge on by default for ${_scope(change: change)}; nothing changed. Do not ask "
          "again unless the user does. ${settingsText(config: config)}",
    PullRequestApprovalAnswer.outdated =>
      "The user allowed turning auto-merge on by default for ${_scope(change: change)}, but the auto-merge settings "
          "changed while they decided, so what they allowed no longer matches and nothing was applied. Call "
          "configure_pr_monitor again only if it is still wanted. ${settingsText(config: config)}",
  };

  /// `Auto-merge by default: off (owner/repo: on). Reports wait …`.
  String settingsText({required PullRequestMonitorConfig config}) {
    final overrides = [
      for (final MapEntry(key: repositoryKey, value: enabled) in config.repositoryAutoMerge.entries)
        "$repositoryKey: ${_onOff(enabled: enabled)}",
    ];
    final idle = switch (config.idleReminderMinutes) {
      final minutes? =>
        "an open PR that stays still for $minutes min gets one idle reminder, unless it only waits for an approval "
            "or another PR",
      null => "idle reminders are off",
    };
    final replyAccounts = ["the local GitHub account", ...config.replyLogins].join(", ");
    final replyToken = switch (config.replyTokenCommand) {
      [] => "Replies post as the local GitHub account.",
      final command =>
        "Replies post with the token from `${command.join(" ")}`, and are not posted when it gives none.",
    };
    return "Auto-merge by default: ${_onOff(enabled: config.autoMerge)}"
        "${overrides.isEmpty ? "" : " (${overrides.join(", ")})"}. Reports wait for ${config.quietMinutes} min of "
        "quiet, running CI holds them for up to ${config.ciWaitMinutes} min, and $idle. Replies starting with "
        "$sesoriReplyMarker count as answers from $replyAccounts. $replyToken "
        "${_approvalsText(reviewers: config.requiredReviewers)} "
        "${_ignoredChecksText(checks: config.ignoredChecks)}";
  }

  String _ignoredChecksText({required List<String> checks}) =>
      checks.isEmpty ? "No checks are ignored." : "Ignored checks: ${checks.join(", ")}.";

  String _approvalsText({required List<String> reviewers}) => reviewers.isEmpty
      ? "Readiness waits for no reviewer's approval by default."
      : "Readiness waits by default for approval of the head commit from ${reviewers.join(", ")}.";

  String _scope({required PullRequestAutoMergeDefaultChange change}) => switch (change) {
    PullRequestGlobalAutoMerge() => "every repository",
    PullRequestRepositoryAutoMerge(:final repositoryKey) ||
    PullRequestRepositoryAutoMergeCleared(:final repositoryKey) => repositoryKey,
  };

  String _onOff({required bool enabled}) => enabled ? "on" : "off";
}
