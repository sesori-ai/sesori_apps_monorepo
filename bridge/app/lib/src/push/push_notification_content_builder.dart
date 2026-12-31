import "package:sesori_shared/sesori_shared.dart";

/// Who asks for a permission: an agent or a harness by its display name, null
/// when unknown. [viaSesori] when it asks through one of Sesori's own tools.
typedef PushPermissionAsker = ({String? name, bool viaSesori});

/// Sesori's own chat, by the name of its profile; null when unknown.
typedef PushOwnChat = ({String? profileName});

/// The question page or To-do an inbox push is about, and its profile.
typedef InboxPushTarget = ({SesoriInboxItemKind kind, String itemId, String profileId});

class const PushNotificationContentBuilder() {
  String truncateTitle({required String title, int maxChars = 50}) {
    final normalized = title.trim();
    if (normalized.length <= maxChars) {
      return normalized;
    }

    final cutoffIndex = normalized.lastIndexOf(" ", maxChars);
    var safeCutoff = cutoffIndex > 0 ? cutoffIndex : maxChars;
    // Never split an emoji's surrogate pair when the title has no space to cut at.
    final lastKept = normalized.codeUnitAt(safeCutoff - 1);
    if (lastKept >= 0xD800 && lastKept <= 0xDBFF) safeCutoff--;
    return "${normalized.substring(0, safeCutoff).trimRight()}...";
  }

  /// The push content for [event], or null when it raises no immediate push.
  ///
  /// A permission or question prompt targets its display (root) session, so
  /// the collapse key and deep link open the session the request is surfaced
  /// on (a sub-agent request surfaces on its root). The owner session is the
  /// one that raised the prompt.
  ({
    NotificationCategory category,
    NotificationEventType eventType,
    String title,
    String body,
    ({String displaySessionId, String ownerSessionId})? session,
  })?
  extractNotificationData({required SesoriSseEvent event, required PushPermissionAsker? permissionAsker}) {
    return switch (event) {
      SesoriQuestionAsked(:final questions, :final sessionID, :final displaySessionId) => (
        category: NotificationCategory.aiInteraction,
        eventType: NotificationEventType.questionAsked,
        title: "Question requires input",
        body: questions.isNotEmpty ? questions.first.question : "The assistant is waiting for your response.",
        session: (displaySessionId: displaySessionId ?? sessionID, ownerSessionId: sessionID),
      ),
      SesoriPermissionAsked(:final tool, :final sessionID, :final displaySessionId) => (
        category: NotificationCategory.aiInteraction,
        eventType: NotificationEventType.permissionAsked,
        title: "Permission requested",
        body: _permissionBody(asker: permissionAsker, tool: tool),
        session: (displaySessionId: displaySessionId ?? sessionID, ownerSessionId: sessionID),
      ),
      SesoriInstallationUpdateAvailable(:final version) => (
        category: NotificationCategory.systemUpdate,
        eventType: NotificationEventType.installationUpdateAvailable,
        title: "Bridge update available",
        body: (version != null && version.isNotEmpty)
            ? "Version $version is available."
            : "A new bridge version is available.",
        session: null,
      ),
      SesoriServerConnected() ||
      SesoriServerHeartbeat() ||
      SesoriServerInstanceDisposed() ||
      SesoriGlobalDisposed() ||
      SesoriCatalogImportProgress() ||
      SesoriPluginManagementChanged() ||
      SesoriMcpInventoryChanged() ||
      SesoriMcpAuthenticationChanged() ||
      SesoriScheduledTasksChanged() ||
      SesoriPullRequestWatchesChanged() ||
      SesoriWorkListChanged() ||
      SesoriInboxCounts() ||
      SesoriProfilesChanged() ||
      SesoriDesktopUpdateChanged() ||
      SesoriDesktopUpdateRestartStarted() ||
      SesoriHostUpdateChanged() ||
      SesoriPluginInstallProgress() ||
      SesoriWeeklyAllowanceChanged() ||
      SesoriPluginAuthenticationProgress() ||
      SesoriSessionOptionsUpdated() ||
      SesoriSessionCreated() ||
      SesoriSessionUpdated() ||
      SesoriSessionDeleted() ||
      SesoriSessionError() ||
      SesoriSessionCompacted() ||
      SesoriSessionHistoryRefreshed() ||
      SesoriSessionPromptSettled() ||
      SesoriSessionPromptDefaultsChanged() ||
      SesoriSessionEditsAutoAccepted() ||
      SesoriSessionStatus() ||
      SesoriCommandExecuted() ||
      SesoriSessionQueuedPrompts() ||
      SesoriMessageUpdated() ||
      SesoriMessageRemoved() ||
      SesoriMessagePartUpdated() ||
      SesoriMessagePartDelta() ||
      SesoriMessagePartRemoved() ||
      SesoriPermissionReplied() ||
      SesoriPermissionUpdated() ||
      SesoriQuestionReplied() ||
      SesoriQuestionRejected() ||
      SesoriTodoUpdated() ||
      SesoriProjectsSummary() ||
      SesoriProjectUpdated() ||
      SesoriVcsBranchUpdated() ||
      SesoriSessionUnseenChanged() ||
      SesoriFileEdited() ||
      SesoriTuiToastShow() => null,
    };
  }

  SendNotificationPayload buildNotificationPayload({
    required NotificationCategory category,
    required NotificationEventType eventType,
    required String title,
    required String body,
    required String collapseKey,
    required String? sessionId,
    required String? projectId,
    required String? bridgeId,
    required String? taskId,
    required String? agentId,
    required InboxPushTarget? inboxItem,
    required SesoriInboxPriority? priority,
  }) {
    final data = NotificationData(
      category: category,
      sessionId: sessionId,
      eventType: eventType,
      projectId: projectId,
      bridgeId: bridgeId,
      taskId: taskId,
      agentId: agentId,
      inboxItemId: inboxItem?.itemId,
      inboxItemKind: inboxItem?.kind,
      profileId: inboxItem?.profileId,
    );

    // The auth server rejects a title over 200 or a body over 500 characters,
    // and a question can be far longer.
    return SendNotificationPayload(
      category: category,
      title: _fitToLimit(text: title, maxChars: 200),
      body: _fitToLimit(text: body, maxChars: 500),
      collapseKey: collapseKey,
      data: data,
      priority: priority,
    );
  }

  /// [text] unchanged when it fits in [maxChars]; otherwise cut so the result
  /// with its "..." is exactly within [maxChars]. Cuts at the last space in the
  /// final 40 characters, else mid-word, so one long argument is not dropped.
  String _fitToLimit({required String text, required int maxChars}) {
    if (text.length <= maxChars) {
      return text;
    }
    final keep = maxChars - 3;
    final space = text.lastIndexOf(" ", keep);
    var cutoff = space >= keep - 40 && space > 0 ? space : keep;
    // Never split an emoji's surrogate pair.
    final lastKept = text.codeUnitAt(cutoff - 1);
    if (lastKept >= 0xD800 && lastKept <= 0xDBFF) cutoff--;
    return "${text.substring(0, cutoff).trimRight()}...";
  }

  /// The push for a scheduled task run that could not start: the task's
  /// name, and why in a few words.
  ({String title, String body}) scheduledTaskFailure({
    required String taskName,
    required TaskRunFailureReason reason,
  }) => (
    title: truncateTitle(title: taskName),
    body: switch (reason) {
      TaskRunFailureReason.projectMissing => "Couldn't start: the project is gone.",
      TaskRunFailureReason.harnessUnavailable => "Couldn't start: the harness isn't available.",
      TaskRunFailureReason.modelUnavailable => "Couldn't start: the model is no longer offered.",
      TaskRunFailureReason.startFailed || TaskRunFailureReason.unknown => "Couldn't start this run.",
    },
  );

  /// Names the profile, since each profile is its own Sesori.
  String sesoriTitle({required String? profileName}) =>
      profileName == null ? "Sesori" : truncateTitle(title: "Sesori · $profileName");

  /// Only an urgent
  /// item says so in the body.
  ({String title, String body}) inboxItem({
    required String profileName,
    required String itemTitle,
    required SesoriInboxPriority priority,
  }) {
    final itemLine = truncateTitle(title: itemTitle, maxChars: 100);
    return (
      title: sesoriTitle(profileName: profileName),
      body: priority == SesoriInboxPriority.urgent ? "Urgent: $itemLine" : itemLine,
    );
  }

  /// A snoozed item coming back, as the user asked: named like a new item,
  /// with "Reminder:" before its title.
  ({String title, String body}) inboxReminder({required String profileName, required String itemTitle}) {
    return (
      title: sesoriTitle(profileName: profileName),
      body: "Reminder: ${truncateTitle(title: itemTitle, maxChars: 100)}",
    );
  }

  /// A notify_user notification: its sender, [senderName], before its title.
  ({String title, String body}) agentNotification({
    required String senderName,
    required String title,
    required String body,
  }) => (title: "$senderName: ${title.trim()}", body: body.trim());

  /// What kind of step waits, and nothing of the request itself: a push is not
  /// end-to-end encrypted. [tool] only picks the kind, from the words the
  /// harnesses and Sesori use; it can be a server's or model's text, so it is
  /// never shown.
  static String _permissionBody({required PushPermissionAsker? asker, required String tool}) {
    final what = switch (tool) {
      "Bash" || // Claude Code
      "bash" || // OpenCode, Muse
      "shell" || // OpenCode 2
      "exec" || // Codex
      "execute" || // ACP
      "Sesori: wake-up command" ||
      "Sesori: run wake-up command" => "wants to run a command",
      "Edit" ||
      "Write" ||
      "NotebookEdit" || // Claude Code
      "edit" || // OpenCode, ACP
      "patch" => "wants to change a file", // Codex
      _ => asker?.viaSesori ?? false ? "needs your approval" : "wants to use a tool",
    };
    return "${asker?.name ?? "The assistant"} $what. Open Sesori to see it.";
  }
}
