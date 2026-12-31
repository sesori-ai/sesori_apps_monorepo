import "dart:convert";

import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  const signIn = SesoriInboxTodoMcpSignIn(
    inventory: McpInventoryRequest(
      pluginId: "claude",
      scope: McpSessionScope(sessionId: "session-1"),
    ),
    serverKey: "linear",
    serverName: "Linear",
  );
  const report = SesoriInboxIssueReport(
    excerpt: "Unhandled exception at <project-1>/lib/main.dart:12",
    versions: IssueReportVersions(
      bridgeVersion: "2.0.0",
      harness: "claude",
      harnessVersion: "2.1.3",
      os: "macOS 15.2",
    ),
  );
  const notification = SesoriInboxTodoNotification(
    kind: SesoriNotificationKind.requested,
    reason: "You asked to hear when a flight to Lisbon is under €500.",
  );
  const approval = SesoriInboxApproval.secretRun(
    command: "uv run python scripts/embed.py",
    folder: "~/code/embeddings",
    secretId: "sec_1",
    secretTitle: "OpenAI API key",
    form: PageSecretForm.key,
    retention: PageSecretRetention.ephemeral,
    sessionId: "session-1",
    sessionTitle: "Nightly embeddings",
    reason: null,
    timeOffer: null,
  );
  const todo = SesoriInboxTodo(
    id: "todo-1",
    title: "Sign in to Linear",
    details: "Linear needs you to sign in.",
    summary: null,
    priority: SesoriInboxPriority.high,
    forAgent: SesoriInboxAgentTag(id: "agent-1", name: "Builder"),
    createdAt: 1,
    updatedAt: null,
    question: null,
    state: SesoriInboxTodoOpen(),
    kind: SesoriInboxTodoOrdinary(),
    lastReadAt: null,
    readAt: null,
    snoozedUntil: null,
    returnedAt: null,
    notificationId: null,
    handedOverAt: null,
    result: null,
  );

  test("an MCP sign-in from a bridge without display names reads without one", () {
    final json = signIn.toJson()..remove("serverName");
    expect(SesoriInboxTodoMcpSignIn.fromJson(json).serverName, isNull);
  });

  test("a page and a To-do from a bridge without handing over read without it", () {
    const page = SesoriInboxPage(
      page: PendingPage(
        id: "page-1",
        sessionId: "session-1",
        displaySessionId: null,
        title: "Launch",
        intro: null,
        sections: [],
      ),
      priority: SesoriInboxPriority.normal,
      forAgent: null,
      createdAt: 1,
      openedAt: null,
      updatedAt: null,
      revision: 0,
      state: SesoriInboxPageState.pending(),
      readAt: null,
      lastReadAt: null,
      snoozedUntil: null,
      returnedAt: null,
      notificationId: null,
      opening: null,
      handedOverAt: null,
      result: null,
      sentParts: null,
      refineNote: null,
      replyMode: null,
    );
    final pageJson = page.toJson()
      ..remove("handedOverAt")
      ..remove("result")
      ..remove("sentParts")
      ..remove("refineNote")
      ..remove("replyMode");
    expect(SesoriInboxPage.fromJson(pageJson), page);
    expect(
      SesoriInboxPage.fromJson({...pageJson, "replyMode": "a newer mode"}).replyMode,
      SesoriInboxPageReplyMode.unknown,
    );
    final json = todo.toJson()
      ..remove("handedOverAt")
      ..remove("result");
    expect(SesoriInboxTodo.fromJson(json), todo);
    const inbox = SesoriInbox(
      pages: [page],
      todos: [],
      settledPageCount: 0,
      settledTodoCount: 0,
      olderPages: null,
      olderTodos: null,
      unread: 1,
      handedOverPages: null,
      handedOverTodos: null,
    );
    final inboxJson = inbox.toJson()
      ..remove("handedOverPages")
      ..remove("handedOverTodos");
    expect(SesoriInbox.fromJson(inboxJson), inbox);
    final handedOver = todo.copyWith(handedOverAt: 3, result: "Shipped it");
    expect(SesoriInboxTodo.fromJson(handedOver.toJson()), handedOver);
  });

  group("kind", () {
    final cases = <(String, SesoriInboxTodoKind, Set<String>)>[
      ("ordinary", const SesoriInboxTodoOrdinary(), {}),
      ("MCP sign-in", signIn, {"mcpSignIn"}),
      ("issue report", report, {"issueReport"}),
      ("notification", notification, {"notification"}),
      ("approval", approval, {"approval"}),
      (
        "reply token approval",
        const SesoriInboxApproval.replyTokenCommand(
          command: "mint-token {owner}",
          sessionId: "session-1",
          sessionTitle: null,
        ),
        {"approval"},
      ),
      (
        "secret save approval",
        const SesoriInboxApproval.secretSave(
          command: "sops -d --extract '[\"TOKEN\"]' env/prod.env",
          folder: "/work/tree",
          secretTitle: "Prod token",
          retention: PageSecretRetention.persistent,
          sessionId: "session-1",
          sessionTitle: "Deploys",
        ),
        {"approval"},
      ),
    ];
    for (final (name, kind, keys) in cases) {
      test("$name round-trips under its own key only", () {
        final json = todo.copyWith(kind: kind).toJson();
        expect(json.keys.where({"mcpSignIn", "issueReport", "notification", "approval"}.contains).toSet(), keys);
        expect(SesoriInboxTodo.fromJson(json), todo.copyWith(kind: kind));
      });
    }

    test("old JSON with only mcpSignIn reads as an MCP sign-in", () {
      final old = todo.toJson()..["mcpSignIn"] = signIn.toJson();
      expect(SesoriInboxTodo.fromJson(old).kind, signIn);
    });

    test("old JSON with neither key reads as ordinary", () {
      expect(SesoriInboxTodo.fromJson(todo.toJson()).kind, const SesoriInboxTodoOrdinary());
    });

    test("parses inside an inbox", () {
      final inbox = SesoriInbox(
        pages: const [],
        todos: [todo.copyWith(kind: report)],
        settledPageCount: 0,
        settledTodoCount: 0,
        olderPages: null,
        olderTodos: null,
        unread: null,
        handedOverPages: null,
        handedOverTodos: null,
      );
      expect(SesoriInbox.fromJson(inbox.toJson()).todos.single.kind, report);
    });
  });

  group("approval", () {
    test("an action a newer bridge added reads as unknown", () {
      final json = todo.toJson()..["approval"] = {"type": "deploy", "target": "prod"};
      expect(SesoriInboxTodo.fromJson(json).kind, const SesoriApprovalUnknown());
    });

    test("a server to add or change round-trips, and a kind of connection a newer bridge added reads as unknown", () {
      const setup = SesoriInboxApproval.mcpServerSetup(
        serverName: "Posts",
        connection: McpServerSetupConnection.web(address: "https://new.example/mcp", signIn: AddedMcpServerSignIn.key),
        replaces: McpServerSetupReplaced(
          serverId: "server-1",
          connection: McpServerSetupConnection.web(
            address: "https://old.example/mcp",
            signIn: AddedMcpServerSignIn.none,
          ),
        ),
        access: McpServerSetupAccess.chosenAgents(
          agents: [McpServerSetupAgent(id: "agent-1", name: "Ana")],
        ),
        purpose: null,
        why: "It moved.",
      );
      final json = jsonDecode(jsonEncode(setup)) as Map<String, dynamic>;
      expect(SesoriInboxApproval.fromJson(json), setup);

      final program = SesoriInboxApproval.fromJson({
        ...json,
        "connection": {"type": "program", "command": "x"},
      });
      expect((program as SesoriApprovalMcpServerSetup).connection, isA<McpServerSetupConnectionUnknown>());
    });

    test("an older app answers without a note or a key, and a key is never printed", () {
      final old = AnswerApprovalRequest.fromJson({"todoId": "todo-1", "decision": "approve"});
      expect((old.note, old.key), (null, null));
      const answer = AnswerApprovalRequest(
        todoId: "todo-1",
        decision: SesoriApprovalDecision.approve,
        allowForSeconds: null,
        note: null,
        key: "sk-FAKE",
        attemptId: "try-1",
      );
      expect("$answer", isNot(contains("sk-FAKE")));
      expect(
        TodoSettleResult.fromJson(
          jsonDecode(jsonEncode(const TodoSettleResult.tryFailed(problem: AddedMcpServerProblem.keyRefused)))
              as Map<String, dynamic>,
        ),
        const TodoSettleTryFailed(problem: AddedMcpServerProblem.keyRefused),
      );
    });

    test("a decision a newer app added reads as unknown", () {
      final request = AnswerApprovalRequest.fromJson({"todoId": "todo-1", "decision": "later"});
      expect(request.decision, SesoriApprovalDecision.unknown);
    });
  });

  group("notification", () {
    test("writes its kind and reason", () {
      expect(notification.toJson(), {"kind": "requested", "reason": notification.reason});
    });

    test("a kind a newer bridge added reads as unknown", () {
      final json = todo.toJson()..["notification"] = {"kind": "future-kind", "reason": "Why"};
      expect(
        SesoriInboxTodo.fromJson(json).kind,
        const SesoriInboxTodoNotification(kind: SesoriNotificationKind.unknown, reason: "Why"),
      );
    });
  });

  group("issue report", () {
    test("omits a null excerpt and harness version", () {
      const bare = SesoriInboxIssueReport(
        excerpt: null,
        versions: IssueReportVersions(bridgeVersion: "2.0.0", harness: "codex", harnessVersion: null, os: "Linux"),
      );
      expect(bare.toJson(), {
        "versions": {"bridgeVersion": "2.0.0", "harness": "codex", "os": "Linux"},
      });
      expect(SesoriInboxIssueReport.fromJson(bare.toJson()), bare);
    });

    test("a harness a newer bridge added stays intact", () {
      final json = todo.toJson()
        ..["issueReport"] = {
          "versions": {"bridgeVersion": "3.0.0", "harness": "future-harness", "os": "Windows 11"},
        };
      expect(
        SesoriInboxTodo.fromJson(json).kind,
        isA<SesoriInboxIssueReport>().having((report) => report.versions.harness, "harness", "future-harness"),
      );
    });
  });
}
