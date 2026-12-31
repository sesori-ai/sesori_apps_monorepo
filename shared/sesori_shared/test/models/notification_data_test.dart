import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("NotificationData", () {
    test("round-trips a can't-start push with its task", () {
      const data = NotificationData(
        category: NotificationCategory.aiInteraction,
        eventType: NotificationEventType.scheduledTaskRunFailed,
        sessionId: null,
        projectId: null,
        bridgeId: "br_workstation",
        taskId: "stk_1",
        agentId: null,
        inboxItemId: null,
        inboxItemKind: null,
        profileId: null,
      );

      expect(data.toJson()["eventType"], "scheduled_task_run_failed");
      expect(NotificationData.fromJson(data.toJson()), data);
    });

    test("reads a push without a task, and an event type from a newer bridge as unknown", () {
      final data = NotificationData.fromJson({
        "category": "ai_interaction",
        "eventType": "something_newer",
        "sessionId": "session-1",
        "projectId": "project-1",
      });

      expect(data.eventType, NotificationEventType.unknown);
      expect(data.taskId, isNull);
    });

    test("round-trips the computer id", () {
      const data = NotificationData(
        category: NotificationCategory.aiInteraction,
        eventType: NotificationEventType.questionAsked,
        sessionId: "session-1",
        projectId: "project-1",
        bridgeId: "br_workstation",
        taskId: null,
        agentId: null,
        inboxItemId: null,
        inboxItemKind: null,
        profileId: null,
      );

      expect(data.toJson()["bridgeId"], "br_workstation");
      expect(NotificationData.fromJson(data.toJson()), data);
    });

    test("reads an older bridge's turn-finished push, without a computer id, as unknown", () {
      final data = NotificationData.fromJson({
        "category": "session_message",
        "eventType": "agent_turn_completed",
        "sessionId": "session-1",
        "projectId": "project-1",
      });

      expect(data.category, NotificationCategory.unknown);
      expect(data.eventType, NotificationEventType.unknown);
      expect(data.sessionId, "session-1");
      expect(data.bridgeId, isNull);
    });

    test("omits an absent computer id from the wire", () {
      const data = NotificationData(
        category: NotificationCategory.systemUpdate,
        eventType: NotificationEventType.installationUpdateAvailable,
        sessionId: null,
        projectId: null,
        bridgeId: null,
        taskId: null,
        agentId: null,
        inboxItemId: null,
        inboxItemKind: null,
        profileId: null,
      );

      expect(data.toJson().containsKey("bridgeId"), isFalse);
    });

    test("round-trips an inbox item push and an agent notification with its agent", () {
      const inbox = NotificationData(
        category: NotificationCategory.sesoriInbox,
        eventType: NotificationEventType.inboxItem,
        sessionId: null,
        projectId: null,
        bridgeId: "br_workstation",
        taskId: null,
        agentId: null,
        inboxItemId: "todo-1",
        inboxItemKind: SesoriInboxItemKind.todo,
        profileId: "profile-1",
      );
      const agent = NotificationData(
        category: NotificationCategory.agentUrgent,
        eventType: NotificationEventType.agentNotification,
        sessionId: null,
        projectId: null,
        bridgeId: "br_workstation",
        taskId: null,
        agentId: "agent-1",
        inboxItemId: null,
        inboxItemKind: null,
        profileId: null,
      );

      expect(inbox.toJson()["category"], "sesori_inbox");
      expect(inbox.toJson()["eventType"], "inbox_item");
      expect(agent.toJson()["category"], "agent_urgent");
      expect(agent.toJson()["eventType"], "agent_notification");
      expect(agent.toJson()["agentId"], "agent-1");
      expect(inbox.toJson()["inboxItemKind"], "todo");
      expect(
        NotificationData.fromJson({...inbox.toJson(), "inboxItemKind": "newer"}).inboxItemKind,
        SesoriInboxItemKind.unknown,
      );
      expect(NotificationData.fromJson(inbox.toJson()), inbox);
      expect(NotificationData.fromJson(agent.toJson()), agent);
    });
  });

  group("SendNotificationPayload", () {
    test("sends an inbox item's priority at the top level, and omits it elsewhere", () {
      const inbox = SendNotificationPayload(
        category: NotificationCategory.sesoriInbox,
        title: "Sesori · Work",
        body: "Pick a database",
        collapseKey: "sesori_inbox-page-1",
        data: null,
        priority: SesoriInboxPriority.whenever,
      );
      const update = SendNotificationPayload(
        category: NotificationCategory.systemUpdate,
        title: "Bridge update available",
        body: "A new bridge version is available.",
        collapseKey: "system_update-global",
        data: null,
        priority: null,
      );

      expect(inbox.toJson()["category"], "sesori_inbox");
      expect(inbox.toJson()["priority"], "whenever");
      expect(update.toJson().containsKey("priority"), isFalse);
    });
  });
}
