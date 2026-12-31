import "package:freezed_annotation/freezed_annotation.dart";

import "sesori_inbox.dart";

part "notification_data.freezed.dart";

part "notification_data.g.dart";

@Freezed(fromJson: true, toJson: true)
sealed class NotificationData with _$NotificationData {
  const factory({
    @JsonKey(unknownEnumValue: NotificationCategory.unknown) required NotificationCategory category,
    @JsonKey(unknownEnumValue: NotificationEventType.unknown) required NotificationEventType? eventType,
    required String? sessionId,
    required String? projectId,
    // The computer the session runs on, so tapping the push opens that computer.
    // Null when the bridge was not registered as it sent the push (after a
    // revocation, until it re-registers) or is a v1.9.1 bridge that predates
    // the field; such a push opens on the current computer.
    required String? bridgeId,
    // The scheduled task a scheduled-task push is about. Null on every other
    // push. The app no longer reads it.
    required String? taskId,
    // The agent that sent an agent notification, so tapping it opens that
    // agent's page. Null on every other push, and when Sesori itself sent it.
    required String? agentId,
    // The question page or To-do an inbox push is about, so tapping it can open
    // that item in its Sesori profile. Null on every other push.
    // COMPATIBILITY 2026-12-31 (v2.0.3): older bridges, and an auth server that predates them, omit all three,
    // which reads as null; the app then opens the home. Remove this note once no supported bridge predates them.
    required String? inboxItemId,
    @JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) required SesoriInboxItemKind? inboxItemKind,
    required String? profileId,
  }) = _NotificationData;

  factory fromJson(Map<String, dynamic> json) => _$NotificationDataFromJson(json);
}

enum NotificationCategory({
  required final String id,
  required final String displayName,
  required final String description,
  required final NotificationImportance importance,
}) {
  @JsonValue("ai_interaction")
  aiInteraction(
    id: "ai_interaction",
    displayName: "AI Interactions",
    description: "Questions and permissions from AI",
    importance: .max,
  ),
  @JsonValue("connection_status")
  connectionStatus(
    id: "connection_status",
    displayName: "Connection Status",
    description: "Bridge connection status changes",
    importance: .max,
  ),
  @JsonValue("system_update")
  systemUpdate(
    id: "system_update",
    displayName: "System Updates",
    description: "App and bridge updates",
    importance: .defaultImportance,
  ),
  // New question pages and To-dos Sesori files. The auth server filters them
  // by each device's priority threshold.
  @JsonValue("sesori_inbox")
  sesoriInbox(
    id: "sesori_inbox",
    displayName: "Questions and To-dos",
    description: "New question pages and To-dos from Sesori",
    importance: .max,
  ),
  // An agent or Sesori notifying because the user asked to be told.
  @JsonValue("agent_requested")
  agentRequested(
    id: "agent_requested",
    displayName: "When You Asked to Be Told",
    description: "Notifications you asked Sesori or an agent for",
    importance: .max,
  ),
  // An agent or Sesori notifying because something critical can't wait.
  @JsonValue("agent_urgent")
  agentUrgent(
    id: "agent_urgent",
    displayName: "Urgent from Agents",
    description: "Critical news from Sesori or an agent",
    importance: .max,
  ),
  // Permanent forward-compatible fallback for categories added by newer peers.
  @JsonValue("unknown")
  unknown(
    id: "unknown",
    displayName: "Sesori Notifications",
    description: "Notifications from the Sesori app",
    importance: .defaultImportance,
  ),
}

enum NotificationEventType() {
  @JsonValue("question_asked")
  questionAsked,
  @JsonValue("permission_asked")
  permissionAsked,
  @JsonValue("installation_update_available")
  installationUpdateAvailable,
  @JsonValue("scheduled_task_run_failed")
  scheduledTaskRunFailed,
  // A question page or To-do Sesori filed for the user, at any priority.
  @JsonValue("inbox_item")
  inboxItem,
  // A notification an agent or Sesori sent through notify_user.
  @JsonValue("agent_notification")
  agentNotification,
  // A push without title or body that takes the notification with its
  // `collapseKey` back, as a DismissNotificationRequest asks.
  @JsonValue("notification_dismissed")
  notificationDismissed,
  // Permanent forward-compatible fallback for event types added by newer peers.
  @JsonValue("unknown")
  unknown,
}

enum NotificationImportance() {
  @JsonValue("unspecified")
  unspecified(),
  @JsonValue("none")
  none(),
  @JsonValue("min")
  min(),
  @JsonValue("low")
  low(),
  @JsonValue("default")
  defaultImportance(),
  @JsonValue("high")
  high(),
  @JsonValue("max")
  max(),
}
