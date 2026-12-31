import "package:sesori_bridge/src/push/push_notification_content_builder.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  const contentBuilder = PushNotificationContentBuilder();

  group("extractNotificationData", () {
    test("maps question.asked and permission.asked to ai_interaction", () {
      const questionEvent = SesoriSseEvent.questionAsked(
        id: "q-1",
        sessionID: "session-a",
        displaySessionId: null,
        questions: [QuestionInfo(question: "Continue?", header: "Prompt")],
      );
      const permissionEvent = SesoriSseEvent.permissionAsked(
        requestID: "r-1",
        sessionID: "session-a",
        displaySessionId: null,
        tool: "bash",
        description: "Run command",
      );

      expect(
        contentBuilder.extractNotificationData(event: questionEvent, pluginId: null)?.category,
        NotificationCategory.aiInteraction,
      );
      expect(
        contentBuilder.extractNotificationData(event: permissionEvent, pluginId: null)?.category,
        NotificationCategory.aiInteraction,
      );
    });

    test("maps installation.update-available to system_update", () {
      const event = SesoriSseEvent.installationUpdateAvailable(version: "1.2.3");

      expect(
        contentBuilder.extractNotificationData(event: event, pluginId: null)?.category,
        NotificationCategory.systemUpdate,
      );
    });

    test("returns null for unsupported events", () {
      expect(
        contentBuilder.extractNotificationData(event: const SesoriSseEvent.serverHeartbeat(), pluginId: null),
        isNull,
      );
    });
  });

  group("buildNotificationPayload", () {
    test("includes session data and collapse key for session-scoped events", () {
      const event = SesoriSseEvent.questionAsked(
        id: "q-1",
        sessionID: "session-a",
        displaySessionId: null,
        questions: [QuestionInfo(question: "Ship it?", header: "Prompt")],
      );

      final data =
          contentBuilder.extractNotificationData(event: event, pluginId: null) ?? fail("expected notification data");
      final sessionId = data.session?.displaySessionId;
      final payload = contentBuilder.buildNotificationPayload(
        category: data.category,
        eventType: data.eventType,
        title: data.title,
        body: data.body,
        collapseKey: "${data.category.id}-${sessionId ?? "global"}",
        sessionId: sessionId,
        projectId: null,
        bridgeId: "br_this_computer",
        taskId: null,
        agentId: null,
        inboxItem: null,
        priority: null,
      );

      expect(payload.title, equals("Question requires input"));
      expect(payload.body, equals("Ship it?"));
      expect(payload.collapseKey, equals("ai_interaction-session-a"));
      expect(payload.data?.sessionId, equals("session-a"));
      expect(payload.data?.category, equals(NotificationCategory.aiInteraction));
      expect(payload.data?.eventType, equals(NotificationEventType.questionAsked));
      expect(payload.data?.bridgeId, equals("br_this_computer"));
    });

    test("omits session data for non-session events", () {
      const event = SesoriSseEvent.installationUpdateAvailable(version: "2.0.0");

      final data =
          contentBuilder.extractNotificationData(event: event, pluginId: null) ?? fail("expected notification data");
      final sessionId = data.session?.displaySessionId;
      final payload = contentBuilder.buildNotificationPayload(
        category: data.category,
        eventType: data.eventType,
        title: data.title,
        body: data.body,
        collapseKey: "${data.category.id}-${sessionId ?? "global"}",
        sessionId: sessionId,
        projectId: null,
        bridgeId: "br_this_computer",
        taskId: null,
        agentId: null,
        inboxItem: null,
        priority: null,
      );

      expect(payload.collapseKey, equals("system_update-global"));
      expect(payload.data?.sessionId, isNull);
      expect(payload.data?.category, equals(NotificationCategory.systemUpdate));
      expect(
        payload.data?.eventType,
        equals(NotificationEventType.installationUpdateAvailable),
      );
    });

    group("auth server length limits", () {
      SendNotificationPayload build({required String title, required String body}) =>
          contentBuilder.buildNotificationPayload(
            category: NotificationCategory.aiInteraction,
            eventType: NotificationEventType.permissionAsked,
            title: title,
            body: body,
            collapseKey: "ai_interaction-global",
            sessionId: null,
            projectId: null,
            bridgeId: null,
            taskId: null,
            agentId: null,
            inboxItem: null,
            priority: null,
          );

      test("keeps a title of exactly 200 and a body of exactly 500 characters unchanged", () {
        final title = "Ask ${"t" * 196}";
        final body = "Run ${"a" * 496}";
        final payload = build(title: title, body: body);

        expect(payload.title, title);
        expect(payload.body, body);
      });

      test("cuts a title of 201 and a body of 501 characters mid-word to fit with the ellipsis", () {
        final payload = build(title: "Ask ${"t" * 197}", body: "Run ${"a" * 497}");

        expect(payload.title, "Ask ${"t" * 193}...");
        expect(payload.body, "Run ${"a" * 493}...");
      });

      test("cuts a long body at a nearby word boundary", () {
        final payload = build(title: "Permission requested", body: "Run this command: ${"word " * 200}");

        expect(payload.body.length, lessThanOrEqualTo(500));
        expect(payload.body, startsWith("Run this command: word"));
        expect(payload.body, endsWith("word..."));
      });
    });
  });

  group("agentNotification", () {
    test("names the sender before the title", () {
      expect(
        contentBuilder.agentNotification(senderName: "SEO", title: "Production is down", body: " It fails. "),
        (title: "SEO: Production is down", body: "It fails."),
      );
    });

    test("keeps a long name and a long title without spaces whole", () {
      final name = "n" * 40;
      final title = "t" * 80;
      expect(contentBuilder.agentNotification(senderName: name, title: title, body: "Body").title, "$name: $title");
    });
  });

  group("scheduledTaskFailure", () {
    test("titles the push with the task name and gives every reason a short body", () {
      final bodies = {
        for (final reason in TaskRunFailureReason.values)
          reason: contentBuilder.scheduledTaskFailure(taskName: "Morning summary", reason: reason).body,
      };

      expect(
        contentBuilder.scheduledTaskFailure(taskName: "Morning summary", reason: .startFailed).title,
        "Morning summary",
      );
      expect(bodies[TaskRunFailureReason.projectMissing], "Couldn't start: the project is gone.");
      expect(bodies[TaskRunFailureReason.harnessUnavailable], "Couldn't start: the harness isn't available.");
      expect(bodies[TaskRunFailureReason.modelUnavailable], "Couldn't start: the model is no longer offered.");
      expect(bodies[TaskRunFailureReason.startFailed], "Couldn't start this run.");
      expect(bodies[TaskRunFailureReason.unknown], "Couldn't start this run.");
    });

    test("keeps a task name of exactly 50 characters and cuts one of 51", () {
      String titleFor(String taskName) =>
          contentBuilder.scheduledTaskFailure(taskName: taskName, reason: TaskRunFailureReason.startFailed).title;

      expect(titleFor("n" * 50), "n" * 50);
      expect(titleFor("n" * 51), "${"n" * 50}...");
    });

    test("shortens a long task name like a session title", () {
      final title = contentBuilder
          .scheduledTaskFailure(
            taskName: "Summarize every pull request merged into the main branch yesterday",
            reason: TaskRunFailureReason.startFailed,
          )
          .title;

      expect(title, "Summarize every pull request merged into the main...");
    });

    test("shortens a title without spaces without splitting an emoji", () {
      final body = contentBuilder
          .inboxItem(profileName: "Work", itemTitle: "${"a" * 99}🚀rest", priority: SesoriInboxPriority.urgent)
          .body;

      expect(body, "Urgent: ${"a" * 99}...");
    });

    test("only an urgent inbox item says so in the body", () {
      String body({required SesoriInboxPriority priority}) =>
          contentBuilder.inboxItem(profileName: "Work", itemTitle: "Renew the domain", priority: priority).body;

      expect(body(priority: SesoriInboxPriority.urgent), "Urgent: Renew the domain");
      for (final priority in [SesoriInboxPriority.high, SesoriInboxPriority.normal, SesoriInboxPriority.whenever]) {
        expect(body(priority: priority), "Renew the domain");
      }
    });
  });

  group("session attribution", () {
    test("attributes a child session's permission to its display (root) session", () {
      const event = SesoriSseEvent.permissionAsked(
        requestID: "r-1",
        sessionID: "child",
        displaySessionId: "root",
        tool: "bash",
        description: "Run command",
      );

      expect(
        contentBuilder.extractNotificationData(event: event, pluginId: null)?.session,
        equals((displaySessionId: "root", ownerSessionId: "child")),
      );
    });

    test("falls back to sessionID when displaySessionId is null", () {
      const event = SesoriSseEvent.permissionAsked(
        requestID: "r-1",
        sessionID: "child",
        displaySessionId: null,
        tool: "bash",
        description: "Run command",
      );

      expect(
        contentBuilder.extractNotificationData(event: event, pluginId: null)?.session,
        equals((displaySessionId: "child", ownerSessionId: "child")),
      );
    });
  });
  test("sends a Markdown permission description as plain text", () {
    const event = SesoriSseEvent.permissionAsked(
      requestID: "r-1",
      sessionID: "s-1",
      displaySessionId: null,
      tool: "exec",
      description: "    git commit -m `date`\n    git push\n\nWorking directory: `` /tmp/a`b ``\n\nNeeds network",
    );

    expect(
      contentBuilder.extractNotificationData(event: event, pluginId: null)?.body,
      "git commit -m `date`\ngit push\nWorking directory: /tmp/a`b\nNeeds network",
    );
  });

  test("keeps every line of a command as it is", () {
    String? body({required String description}) => contentBuilder
        .extractNotificationData(
          event: SesoriSseEvent.permissionAsked(
            requestID: "r-1",
            sessionID: "s-1",
            displaySessionId: null,
            tool: "exec",
            description: description,
          ),
          pluginId: null,
        )
        ?.body;

    expect(body(description: "    echo *a* `b`\n    ```\n    [x](y)"), "echo *a* `b`\n```\n[x](y)");
  });

  test("a Claude Code permission says what kind of step waits, never its text", () {
    for (final (tool, body) in [
      ("Bash", "Claude Code wants to run a command. Open Sesori to see it."),
      ("Write", "Claude Code wants to change a file. Open Sesori to see it."),
      ("mcp__shop__delete_order", "Claude Code wants to use a tool. Open Sesori to see it."),
    ]) {
      final event = SesoriSseEvent.permissionAsked(
        requestID: "r-1",
        sessionID: "s-1",
        displaySessionId: null,
        tool: tool,
        description: "    export API_KEY=abc\n\nClaude's description: List files",
      );

      expect(contentBuilder.extractNotificationData(event: event, pluginId: "claude")?.body, body);
      expect(contentBuilder.extractNotificationData(event: event, pluginId: "codex")?.body, contains("export"));
    }
  });
}
