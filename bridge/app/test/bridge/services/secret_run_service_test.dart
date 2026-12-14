import "dart:async";

import "package:sesori_bridge/src/repositories/ephemeral_secret_repository.dart";
import "package:sesori_bridge/src/repositories/models/secret_command_result.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/secret_command_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/secret_run_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;
import "package:test/test.dart";

const _key = "sk-FAKE-7f3a9c-DO-NOT-LEAK";
const _receiver = SesoriToolCaller(sessionId: "ses-a");
const _stranger = SesoriToolCaller(sessionId: "ses-b");

void main() {
  late EphemeralSecretRepository secrets;
  late _FakeInbox inbox;
  late _FakeCommands commands;
  late _FakeNotices notices;
  late SecretRunService service;

  void save({required String id}) => secrets.save(
    secret: StoredSecret(
      id: id,
      value: const SecretKeyValue(key: _key),
      title: "API key",
      receiverSessionIds: {"ses-a"},
      receivedAt: DateTime.utc(2026),
      alwaysAllowed: false,
      lastUsedAt: null,
    ),
  );

  setUp(() {
    secrets = EphemeralSecretRepository();
    inbox = _FakeInbox();
    commands = _FakeCommands();
    notices = _FakeNotices();
    service = SecretRunService(
      secrets: secrets,
      commands: commands,
      inbox: inbox,
      agents: _FakeAgents(),
      sessions: _FakeSessions(),
      notices: notices,
    );
    save(id: "sec-1");
    save(id: "sec-2");
  });

  tearDown(() {
    service.dispose();
    secrets.dispose();
  });

  test("a session that did not receive the secret can't run or forget it", () async {
    for (final call in [
      () => service.run(caller: _stranger, secretId: "sec-1", command: "echo"),
      () => service.forget(caller: _stranger, secretId: "sec-1"),
    ]) {
      await expectLater(
        call(),
        throwsA(isA<SecretRunRefusedException>().having((e) => e.reason, "reason", SecretRunRefusal.unknownSecret)),
      );
    }
    expect(inbox.filed, isEmpty);
    expect(secrets.find(id: "sec-1"), isNotNull);
  });

  test("a command with characters that could hide part of it is refused", () async {
    for (final command in ["echo ok\rrm -rf x", "echo \u202Eabc", "echo a\u200Bb"]) {
      await expectLater(
        service.run(caller: _receiver, secretId: "sec-1", command: command),
        throwsA(
          isA<SecretRunRefusedException>().having((e) => e.reason, "reason", SecretRunRefusal.hiddenCharacters),
        ),
      );
    }
    expect(
      await service.run(caller: _receiver, secretId: "sec-1", command: "echo a\n\techo b"),
      SecretRunStart.waiting,
    );
  });

  test("an approved run gets the secret in its environment and its masked output as a notice", () async {
    expect(await service.run(caller: _receiver, secretId: "sec-1", command: "curl x"), SecretRunStart.waiting);
    final todoId = inbox.filed.single.id;
    expect(inbox.filedText, isNot(contains(_key)));
    expect(commands.environments, isEmpty);

    expect(await service.answer(todoId: todoId, decision: SesoriApprovalDecision.approve), isA<TodoSettleAccepted>());
    await pumpEventQueue();

    expect(commands.environments.single, {"SESORI_SECRET": _key});
    expect(commands.folders.single, "/work/tree");
    final notice = notices.sent.single;
    expect(notice.sessionId, "ses-a");
    expect(notice.notice.guidance, contains("exited 0"));
    expect(notice.notice.guidance, isNot(contains(_key)));
    expect(notice.notice.summary, isNot(contains(_key)));
  });

  test("the approval To-do names the secret but its push does not", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "deploy");

    final (:title, :pushTitle) = inbox.filedTitles.single;
    expect(title, contains("API key"));
    expect(pushTitle, SecretRunService.approvalPushTitle);
    expect(pushTitle, isNot(contains("API key")));
  });

  test("a denied run does not run and the session is told", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "curl x");
    await service.answer(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.deny);
    await pumpEventQueue();

    expect(commands.environments, isEmpty);
    expect(inbox.settled.single, (id: inbox.filed.single.id, approved: false));
    expect(notices.sent.single.notice.summary, contains("denied"));
  });

  test("always allowing a secret skips approval for it only", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "first");
    await service.answer(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.alwaysAllow);
    await pumpEventQueue();
    expect(secrets.find(id: "sec-1")?.alwaysAllowed, isTrue);

    expect(await service.run(caller: _receiver, secretId: "sec-1", command: "second"), SecretRunStart.started);
    await pumpEventQueue();
    expect(commands.environments, hasLength(2));
    expect(inbox.filed, hasLength(1));

    expect(await service.run(caller: _receiver, secretId: "sec-2", command: "third"), SecretRunStart.waiting);
    expect(inbox.filed, hasLength(2));
    expect(secrets.find(id: "sec-2")?.alwaysAllowed, isFalse);
  });

  test("a second answer is already settled and runs nothing", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "once");
    final todoId = inbox.filed.single.id;
    await service.answer(todoId: todoId, decision: SesoriApprovalDecision.approve);
    expect(
      await service.answer(todoId: todoId, decision: SesoriApprovalDecision.approve),
      isA<TodoSettleAlreadySettled>(),
    );
    await pumpEventQueue();
    expect(commands.environments, hasLength(1));
  });

  test("an expired secret withdraws its waiting runs and tells their sessions", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "late");
    secrets.delete(id: "sec-1");
    await service.secretExpired(secretId: "sec-1");
    await pumpEventQueue();

    expect(inbox.withdrawn, [inbox.filed.single.id]);
    expect(notices.sent.single.notice.summary, contains("cancelled"));
  });

  test("forgetting a secret drops it and withdraws its waiting runs", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "late");
    expect(await service.forget(caller: _receiver, secretId: "sec-1"), 1);

    expect(secrets.find(id: "sec-1"), isNull);
    expect(inbox.withdrawn, [inbox.filed.single.id]);
  });

  test("forgetting a shared secret tells the other session its waiting run was cancelled", () async {
    secrets.save(
      secret: StoredSecret(
        id: "sec-3",
        value: const SecretKeyValue(key: _key),
        title: "API key",
        receiverSessionIds: {"ses-a", "ses-b"},
        receivedAt: DateTime.utc(2026),
        alwaysAllowed: false,
        lastUsedAt: null,
      ),
    );
    await service.run(caller: _receiver, secretId: "sec-3", command: "mine");
    await service.run(caller: _stranger, secretId: "sec-3", command: "theirs");
    expect(await service.forget(caller: _receiver, secretId: "sec-3"), 2);
    await pumpEventQueue();

    expect(notices.sent.single.sessionId, "ses-b");
    expect(notices.sent.single.notice.summary, contains("cancelled"));
    final notice = notices.sent.single.notice;
    expect("${notice.summary}\n${notice.guidance}", contains("another session forgot the secret"));
  });

  test("start withdraws the secret run approvals a restart left and tells their sessions", () async {
    inbox.open = [
      _todo(id: "old", sessionId: "ses-a", approval: null),
      _todo(
        id: "token",
        sessionId: "ses-b",
        approval: const SesoriInboxApproval.replyTokenCommand(command: "mint", sessionId: "ses-b", sessionTitle: null),
      ),
    ];
    await service.start();
    await pumpEventQueue();

    expect(inbox.withdrawn, ["old"]);
    expect(notices.sent.single.sessionId, "ses-a");
  });
}

/// An open approval To-do: [approval], or a secret run when null.
Todo _todo({required String id, required String sessionId, required SesoriInboxApproval? approval}) => Todo(
  id: id,
  profileId: "profile-1",
  title: "Run",
  details: "",
  summary: null,
  priority: SesoriInboxPriority.high,
  forAgentId: null,
  createdAt: DateTime.utc(2026),
  updatedAt: null,
  question: null,
  state: const TodoOpen(),
  kind: TodoApproval(
    approval:
        approval ??
        SesoriInboxApproval.secretRun(
          command: "echo",
          folder: "/work",
          secretId: "sec-old",
          secretTitle: "API key",
          form: PageSecretForm.key,
          retention: PageSecretRetention.ephemeral,
          sessionId: sessionId,
          sessionTitle: null,
        ),
  ),
);

class _FakeInbox() implements InboxService {
  final List<Todo> filed = [];
  final List<({String id, bool approved})> settled = [];
  final List<String> withdrawn = [];
  List<Todo> open = [];
  String filedText = "";
  final List<({String title, String pushTitle})> filedTitles = [];

  @override
  Future<Todo> fileApproval({
    required SesoriAgent asker,
    required String title,
    required String pushTitle,
    required String details,
    required SesoriInboxApproval approval,
    required void Function(Todo todo) onStored,
  }) async {
    final todo = _todo(id: "todo-${filed.length + 1}", sessionId: asker.sessionId, approval: null);
    filed.add(todo);
    filedTitles.add((title: title, pushTitle: pushTitle));
    onStored(todo);
    filedText += "$title $details ${approval.toJson()}";
    return todo;
  }

  @override
  Future<TodoSettleResult?> settleApproval({required String todoId, required bool approved}) async {
    if (settled.any((entry) => entry.id == todoId)) return const TodoSettleAlreadySettled();
    settled.add((id: todoId, approved: approved));
    return const TodoSettleAccepted();
  }

  @override
  Future<void> withdrawApproval({required String todoId, required String reason}) async => withdrawn.add(todoId);

  @override
  Future<List<Todo>> openApprovals() async => open;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCommands() implements SecretCommandRepository {
  final List<Map<String, String>> environments = [];
  final List<String> folders = [];

  @override
  Future<SecretCommandResult> run({
    required String command,
    required String workingDirectory,
    required Map<String, String> environment,
    required Duration timeout,
    required int captureLimit,
    required Future<void> stop,
  }) async {
    environments.add(environment);
    folders.add(workingDirectory);
    // The command echoes the secret, as a careless one would.
    return SecretCommandExited(
      exitCode: 0,
      stdout: CapturedOutput(text: "token=${environment.values.first}", cut: false),
      stderr: const CapturedOutput(text: "", cut: false),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice})> sent = [];

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    final notice = await build();
    if (notice != null) sent.add((sessionId: sessionId, notice: notice));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAgents() implements SesoriAgentRepository {
  @override
  Future<SesoriAgent?> agentForSession({required String sessionId}) async => SesoriAgent(
    id: "agent-$sessionId",
    profileId: "profile-1",
    role: SesoriAgentRole.agent,
    name: "Builder",
    label: null,
    sessionId: sessionId,
    pluginId: "codex",
    pause: null,
    createdAt: DateTime.utc(2026),
    retiredAt: null,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSessions() implements SessionRepository {
  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async => StoredSession(
    id: sessionId,
    backendSessionId: "backend-$sessionId",
    pluginId: "codex",
    projectId: "project-1",
    parentSessionId: null,
    directory: "/work",
    worktreePath: "/work/tree",
    branchName: null,
    isDedicated: false,
    archivedAt: null,
    baseBranch: null,
    baseCommit: null,
  );

  @override
  Future<String?> getSessionTitle({required String sessionId}) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
