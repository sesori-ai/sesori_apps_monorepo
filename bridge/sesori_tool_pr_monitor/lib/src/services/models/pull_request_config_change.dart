import "../../repositories/models/pull_request_monitor_config.dart";

/// What one `configure_pr_monitor` call changes; a null field stays as it
/// is. Setting a reply token command is not part of it: that needs the
/// user's Allow on its own.
final class const PullRequestConfigChange({
  required final PullRequestAutoMergeDefaultChange? autoMerge,
  required final int? quietMinutes,
  required final int? ciWaitMinutes,
  required final PullRequestIdleReminderChange? idleReminder,
  required final List<String>? replyLogins,
  required final List<String>? requiredReviewers,
  required final List<String>? ignoredChecks,
  required final bool clearReplyTokenCommand,
}) {
  /// Whether it changes nothing.
  bool get isEmpty =>
      autoMerge == null &&
      quietMinutes == null &&
      ciWaitMinutes == null &&
      idleReminder == null &&
      replyLogins == null &&
      requiredReviewers == null &&
      ignoredChecks == null &&
      !clearReplyTokenCommand;

  /// Everything but the auto-merge default, which may need the user's Allow.
  PullRequestMonitorConfig settingsAppliedTo({required PullRequestMonitorConfig config}) => config.copyWith(
    quietMinutes: quietMinutes ?? config.quietMinutes,
    ciWaitMinutes: ciWaitMinutes ?? config.ciWaitMinutes,
    idleReminderMinutes: switch (idleReminder) {
      null => config.idleReminderMinutes,
      PullRequestIdleRemindersOff() => null,
      PullRequestIdleRemindersAfter(:final minutes) => minutes,
    },
    replyLogins: replyLogins ?? config.replyLogins,
    requiredReviewers: requiredReviewers ?? config.requiredReviewers,
    ignoredChecks: ignoredChecks ?? config.ignoredChecks,
    replyTokenCommand: clearReplyTokenCommand ? const [] : config.replyTokenCommand,
  );
}

sealed class const PullRequestIdleReminderChange();

final class const PullRequestIdleRemindersOff() extends PullRequestIdleReminderChange;

final class const PullRequestIdleRemindersAfter({required final int minutes}) extends PullRequestIdleReminderChange;

/// A change to where auto-merge is on by default.
sealed class const PullRequestAutoMergeDefaultChange() {
  PullRequestMonitorConfig appliedTo({required PullRequestMonitorConfig config});
}

/// Every repository's default, except those with their own setting.
final class const PullRequestGlobalAutoMerge({required final bool enabled}) extends PullRequestAutoMergeDefaultChange {
  @override
  PullRequestMonitorConfig appliedTo({required PullRequestMonitorConfig config}) => config.copyWith(autoMerge: enabled);
}

/// [repositoryKey] is a lowercased `owner/repo`.
final class const PullRequestRepositoryAutoMerge({required final String repositoryKey, required final bool enabled})
    extends PullRequestAutoMergeDefaultChange {
  @override
  PullRequestMonitorConfig appliedTo({required PullRequestMonitorConfig config}) =>
      config.copyWith(repositoryAutoMerge: {...config.repositoryAutoMerge, repositoryKey: enabled});
}

/// Removes [repositoryKey]'s own setting, so it follows the global default.
final class const PullRequestRepositoryAutoMergeCleared({required final String repositoryKey})
    extends PullRequestAutoMergeDefaultChange {
  @override
  PullRequestMonitorConfig appliedTo({required PullRequestMonitorConfig config}) => config.copyWith(
    repositoryAutoMerge: {...config.repositoryAutoMerge}..remove(repositoryKey),
  );
}
