import "package:freezed_annotation/freezed_annotation.dart";

import "pull_request_auto_merge_source.dart";

part "pull_request_monitor_config.freezed.dart";
part "pull_request_monitor_config.g.dart";

/// The Sesori Bot GitHub App that agents reply as.
const String sesoriBotLogin = "sesori-bot[bot]";

/// The CLA check, which is never required and can sit queued for good.
const String claCheckName = "cla";

/// The PR monitor's settings on this computer, set with
/// `configure_pr_monitor`.
@freezed
sealed class const PullRequestMonitorConfig._() with _$PullRequestMonitorConfig {
  const factory({
    /// Whether a watch started without choosing auto-merge gets it.
    required bool autoMerge,

    /// Repositories whose own setting replaces [autoMerge], by lowercased
    /// `owner/repo`.
    required Map<String, bool> repositoryAutoMerge,

    /// How long a report waits after the latest activity, so a burst arrives
    /// as one report.
    required int quietMinutes,

    /// How long a due report waits for running CI before it goes out anyway.
    required int ciWaitMinutes,

    /// How long an open PR stays still before its watchers are reminded of
    /// it; null sends no reminders.
    required int? idleReminderMinutes,

    /// GitHub logins, besides the local account, whose marked replies
    /// count as answers, lowercased in REST form (`name[bot]` for an app).
    // COMPATIBILITY 2026-12-09 (v2.0.0): settings saved before this field lack it.
    // Remove the JSON default once every saved config has been rewritten with the field.
    @JsonKey(defaultValue: <String>[sesoriBotLogin]) required List<String> replyLogins,

    /// GitHub logins whose approval of the PR's head commit readiness waits
    /// for, unless a watch sets its own; lowercased in REST form. Empty
    /// waits for none.
    // COMPATIBILITY 2026-12-10 (v2.0.0): settings saved before this field lack it.
    // Remove the JSON default once every saved config has been rewritten with the field.
    @JsonKey(defaultValue: <String>[]) required List<String> requiredReviewers,

    /// Check names, lowercased, that readiness and reports leave out, for
    /// checks that are not required and may stay queued or failing forever.
    // COMPATIBILITY 2026-12-10 (v2.0.0): settings saved before this field lack it.
    // Remove the JSON default once every saved config has been rewritten with the field.
    @JsonKey(defaultValue: <String>[claCheckName]) required List<String> ignoredChecks,

    /// The command and its arguments that print a GitHub token for replies,
    /// such as a GitHub App installation token, with [ownerPlaceholder]
    /// replaced by the PR's owner. Empty, replies post as the local `gh`
    /// account; set, a command that gives no token means no reply is posted.
    // COMPATIBILITY 2026-12-14 (v2.0.0): settings saved before this field lack it.
    // Remove the JSON default once every saved config has been rewritten with the field.
    @JsonKey(defaultValue: <String>[]) required List<String> replyTokenCommand,
  }) = _PullRequestMonitorConfig;

  /// Stands for the PR's owner in [replyTokenCommand].
  static const String ownerPlaceholder = "{owner}";

  /// The plugin's timings, with auto-merge off everywhere.
  static const PullRequestMonitorConfig defaults = PullRequestMonitorConfig(
    autoMerge: false,
    repositoryAutoMerge: {},
    quietMinutes: 2,
    ciWaitMinutes: 30,
    idleReminderMinutes: 25,
    replyLogins: [sesoriBotLogin],
    requiredReviewers: [],
    ignoredChecks: [claCheckName],
    replyTokenCommand: [],
  );

  factory fromJson(Map<String, dynamic> json) => _$PullRequestMonitorConfigFromJson(json);

  Duration get quietWindow => Duration(minutes: quietMinutes);

  Duration get ciWait => Duration(minutes: ciWaitMinutes);

  /// Null when reminders are off.
  Duration? get idleReminderDelay => switch (idleReminderMinutes) {
    final minutes? => Duration(minutes: minutes),
    null => null,
  };

  /// The auto-merge default for [repositoryKey], a lowercased `owner/repo`.
  bool autoMergeFor({required String repositoryKey}) => repositoryAutoMerge[repositoryKey] ?? autoMerge;

  /// Which setting [autoMergeFor] takes for [repositoryKey], a lowercased
  /// `owner/repo`.
  PullRequestAutoMergeSource autoMergeSourceFor({required String repositoryKey}) =>
      repositoryAutoMerge.containsKey(repositoryKey)
      ? PullRequestAutoMergeSource.repositorySetting
      : PullRequestAutoMergeSource.defaultSetting;
}
