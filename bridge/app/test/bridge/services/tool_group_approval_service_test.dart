import "dart:math";

import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/agent_approval_repository.dart";
import "package:sesori_bridge/src/repositories/models/agent_approval.dart";
import "package:sesori_bridge/src/repositories/models/agent_approval_change.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/services/tool_group_approval_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/fakes/fake_bridge_plugin.dart";
import "../../helpers/fakes/wake_up_command_fakes.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

const _monitor = SesoriToolGroupId("pr_monitor");

void main() {
  late AppDatabase db;
  late AgentApprovalRepository approvals;
  late FakeAutoApproval autoApproval;
  late ToolGroupApprovalService service;
  late List<PendingPermission> asked;
  late List<ToolApprovalTodoRequest> todoRequests;

  Future<void> insertSession({required String sessionId, required String? parentSessionId}) async {
    await insertTestSession(
      db: db,
      sessionId: sessionId,
      backendSessionId: "backend-$sessionId",
      pluginId: "fake",
      projectId: "/repo",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
    if (parentSessionId != null) {
      await db.customStatement("UPDATE sessions_table SET parent_session_id = ? WHERE session_id = ?", [
        parentSessionId,
        sessionId,
      ]);
    }
  }

  Future<SesoriToolApproval> begin({required String sessionId}) => service.request(
    groupId: _monitor,
    sessionId: sessionId,
    title: "Sesori: PR monitor auto-merge",
    body: "Turn auto-merge on for **every repository**?",
  );

  Future<SesoriToolApprovalOutcome> request({required String sessionId}) async =>
      switch (await begin(sessionId: sessionId)) {
        SesoriToolApprovalAllowed() => SesoriToolApprovalOutcome.allowed,
        SesoriToolApprovalDropped() => SesoriToolApprovalOutcome.dropped,
        SesoriToolApprovalShown(:final answer) => await answer,
      };

  /// Answers [permission] as the reply route does: the repository hands
  /// back the change, then the service settles it.
  void answer({required PendingPermission permission, required PermissionReply reply}) {
    final approval = approvals.take(requestId: permission.id, reply: reply) ?? fail("not pending");
    expect(approval.change, isA<ToolGroupAgentChange>());
    service.settle(requestId: permission.id, reply: reply);
  }

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    approvals = AgentApprovalRepository(random: Random(1));
    addTearDown(approvals.dispose);
    asked = [];
    final subscription = approvals.events.listen((event) {
      if (event case AgentApprovalAsked(:final permission)) asked.add(permission);
    });
    addTearDown(subscription.cancel);
    autoApproval = FakeAutoApproval();
    final agents = await loadTestSesoriAgents(database: db);
    service = ToolGroupApprovalService(
      approvals: approvals,
      sessions: singlePluginSessionRepository(
        plugin: FakeBridgePlugin(),
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      ),
      autoApproval: autoApproval,
      agents: agents,
    );
    todoRequests = [];
    final todoSubscription = service.todoRequests.listen(todoRequests.add);
    addTearDown(todoSubscription.cancel);
    await insertSession(sessionId: "root", parentSessionId: null);
    await insertSession(sessionId: "child", parentSessionId: "root");
    await insertSession(sessionId: "agent", parentSessionId: null);
    final profile = await (await loadTestSesoriProfiles(database: db)).createProfile(
      name: "Work",
      orchestratorPluginId: "fake",
    );
    await agents.addAgent(
      profileId: profile.id,
      role: SesoriAgentRole.agent,
      name: "Reviewer",
      label: null,
      sessionId: "agent",
      pluginId: "fake",
    );
  });

  test("Allow shows the card and completes the request as allowed", () async {
    final outcome = request(sessionId: "root");
    await pumpEventQueue();

    final permission = asked.single;
    expect(permission.tool, "Sesori: PR monitor auto-merge");
    expect(permission.description, "Turn auto-merge on for **every repository**?");
    expect(permission.sessionID, "root");
    expect(permission.displaySessionId, isNull);
    expect(permission.allowAlways, isFalse);

    answer(permission: permission, reply: PermissionReply.once);
    expect(await outcome, SesoriToolApprovalOutcome.allowed);
    expect(approvals.pendingPermissions(sessionId: "root"), isEmpty);
  });

  test("Reject completes the request as rejected", () async {
    final outcome = request(sessionId: "root");
    await pumpEventQueue();

    answer(permission: asked.single, reply: PermissionReply.reject);
    expect(await outcome, SesoriToolApprovalOutcome.rejected);
  });

  test("a sub-agent's request shows on its root session", () async {
    final outcome = request(sessionId: "child");
    await pumpEventQueue();

    final permission = asked.single;
    expect(permission.sessionID, "child");
    expect(permission.displaySessionId, "root");
    answer(permission: permission, reply: PermissionReply.once);
    expect(await outcome, SesoriToolApprovalOutcome.allowed);
  });

  test("a bridge stop drops every open request and any asked after it", () async {
    final first = request(sessionId: "root");
    final second = request(sessionId: "child");
    await pumpEventQueue();
    expect(asked, hasLength(2));

    service.dispose();

    expect(await first, SesoriToolApprovalOutcome.dropped);
    expect(await second, SesoriToolApprovalOutcome.dropped);
    expect(await request(sessionId: "root"), SesoriToolApprovalOutcome.dropped, reason: "asked after the stop began");
    expect(asked, hasLength(2));
  });

  test("Approve everything allows at once with no card", () async {
    autoApproval.yoloSessionIds.addAll({"root", "child"});

    for (final sessionId in ["root", "child"]) {
      expect(await begin(sessionId: sessionId), isA<SesoriToolApprovalAllowed>());
    }
    await pumpEventQueue();
    expect(asked, isEmpty);
  });

  test("Approve everything on the sub-agent alone still asks on the root", () async {
    autoApproval.yoloSessionIds.add("child");

    final outcome = request(sessionId: "child");
    await pumpEventQueue();
    expect(asked.single.displaySessionId, "root");
    answer(permission: asked.single, reply: PermissionReply.reject);
    expect(await outcome, SesoriToolApprovalOutcome.rejected);
  });

  test("a session that is not stored is dropped without a card", () async {
    expect(await request(sessionId: "gone"), SesoriToolApprovalOutcome.dropped);
    await pumpEventQueue();
    expect(asked, isEmpty);
  });

  group("reply token", () {
    Future<SesoriToolApproval> askReplyToken({required String sessionId}) => service.requestReplyToken(
      groupId: _monitor,
      sessionId: sessionId,
      title: "Use a new reply token command",
      body: "Run `mint-token`?",
      command: "mint-token --owner '{owner}'",
    );

    Future<SesoriToolApprovalOutcome> answerOf(SesoriToolApproval approval) async => switch (approval) {
      SesoriToolApprovalShown(:final answer) => await answer,
      _ => fail("expected a shown approval, got $approval"),
    };

    test("an agent's request is an approval To-do that settles the request", () async {
      final outcome = answerOf(await askReplyToken(sessionId: "agent"));
      await pumpEventQueue();

      final filed = todoRequests.single;
      expect(filed.asker.sessionId, "agent");
      expect(filed.title, "Use a new reply token command");
      expect(filed.details, "Run `mint-token`?");
      expect(
        filed.approval,
        const SesoriInboxApproval.replyTokenCommand(
          command: "mint-token --owner '{owner}'",
          sessionId: "agent",
          sessionTitle: null,
        ),
      );
      expect(asked, isEmpty, reason: "no session card");

      service.todoFiled(requestId: filed.requestId, todoId: "todo-1");
      service.todoSettled(todoId: "todo-1", approved: true);
      expect(await outcome, SesoriToolApprovalOutcome.allowed);
    });

    test("Deny rejects, and a failed filing drops", () async {
      final denied = answerOf(await askReplyToken(sessionId: "agent"));
      final failed = answerOf(await askReplyToken(sessionId: "agent"));
      await pumpEventQueue();

      service.todoFiled(requestId: todoRequests[0].requestId, todoId: "todo-1");
      service.todoFiled(requestId: todoRequests[1].requestId, todoId: null);
      service.todoSettled(todoId: "todo-1", approved: false);
      expect(await denied, SesoriToolApprovalOutcome.rejected);
      expect(await failed, SesoriToolApprovalOutcome.dropped);
    });

    test("another session's request shows the session card", () async {
      final outcome = answerOf(await askReplyToken(sessionId: "root"));
      await pumpEventQueue();

      expect(todoRequests, isEmpty);
      expect(asked.single.tool, "Use a new reply token command");
      answer(permission: asked.single, reply: PermissionReply.once);
      expect(await outcome, SesoriToolApprovalOutcome.allowed);
    });

    test("Approve everything allows an agent's request with no To-do", () async {
      autoApproval.yoloSessionIds.add("agent");

      expect(await askReplyToken(sessionId: "agent"), isA<SesoriToolApprovalAllowed>());
      await pumpEventQueue();
      expect(todoRequests, isEmpty);
    });

    test("a bridge stop drops requests being filed and waiting on a To-do", () async {
      final filing = answerOf(await askReplyToken(sessionId: "agent"));
      final waiting = answerOf(await askReplyToken(sessionId: "agent"));
      await pumpEventQueue();
      service.todoFiled(requestId: todoRequests[1].requestId, todoId: "todo-2");

      service.dispose();

      expect(await filing, SesoriToolApprovalOutcome.dropped);
      expect(await waiting, SesoriToolApprovalOutcome.dropped);
      expect(await askReplyToken(sessionId: "agent"), isA<SesoriToolApprovalDropped>());
    });
  });
}
