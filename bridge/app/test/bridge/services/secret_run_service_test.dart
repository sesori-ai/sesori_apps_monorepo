import "dart:async";
import "dart:math";

import "package:sesori_bridge/src/api/database/daos/persistent_secret_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/ephemeral_secret_repository.dart";
import "package:sesori_bridge/src/repositories/models/secret_command_result.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/persistent_secret_repository.dart";
import "package:sesori_bridge/src/repositories/secret_command_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/secrets/secret_tool.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/secrets/secret_tool_group.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/secret_run_service.dart";
import "package:sesori_bridge/src/services/secret_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart"
    show SesoriToolCaller, SesoriToolFailure, SesoriToolResult, SesoriToolSuccess;
import "package:test/test.dart";

import "../../helpers/secret_test_support.dart";
import "../../helpers/test_database.dart";

const _key = "sk-FAKE-7f3a9c-DO-NOT-LEAK";
const _receiver = SesoriToolCaller(sessionId: "ses-a");
const _stranger = SesoriToolCaller(sessionId: "ses-b");

void main() {
  late AppDatabase database;
  late FakeOsSecretStorageApi storage;
  late TestSecrets secrets;
  late _FakeInbox inbox;
  late _FakeCommands commands;
  late _FakeNotices notices;
  late SecretRunService service;

  Future<TestSecrets> loadSecrets() => loadTestSecrets(database: database, storage: storage);

  SecretRunService buildService() => SecretRunService(
    secrets: secrets.service,
    commands: commands,
    inbox: inbox,
    agents: _FakeAgents(),
    sessions: _FakeSessions(),
    notices: notices,
  );

  Future<void> save({
    required String id,
    PageSecretRetention retention = PageSecretRetention.ephemeral,
    String key = _key,
  }) => secrets.save(
    secret: StoredSecret(
      id: id,
      value: SecretKeyValue(key: key),
      title: "API key",
      retention: retention,
      receiverSessionIds: {"ses-a"},
      receivedAt: DateTime.utc(2026),
      alwaysAllowed: false,
      lastUsedAt: null,
    ),
  );

  setUp(() async {
    database = createTestDatabase();
    addTearDown(database.close);
    storage = FakeOsSecretStorageApi(available: true);
    secrets = await loadSecrets();
    inbox = _FakeInbox();
    commands = _FakeCommands();
    notices = _FakeNotices();
    service = buildService();
    await save(id: "sec-1");
    await save(id: "sec-2");
  });

  tearDown(() {
    service.dispose();
    secrets.service.dispose();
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
    expect(secrets.service.find(id: "sec-1"), isNotNull);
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
      isA<SecretRunWaiting>(),
    );
  });

  test("an approved run gets the secret in its environment and its masked output as a notice", () async {
    expect(await service.run(caller: _receiver, secretId: "sec-1", command: "curl x"), isA<SecretRunWaiting>());
    final todoId = inbox.filed.single.id;
    expect(inbox.filedText, isNot(contains(_key)));
    expect(commands.environments, isEmpty);

    service.approvalAnswered(todoId: todoId, decision: SesoriApprovalDecision.approve);
    await pumpEventQueue();

    expect(commands.environments.single, {"SESORI_SECRET": _key});
    expect(commands.folders.single, "/work/tree");
    final notice = notices.sent.single;
    expect(notice.sessionId, "ses-a");
    expect(notice.notice.guidance, contains("exited 0"));
    expect(notice.notice.guidance, isNot(contains(_key)));
    expect(notice.notice.summary, isNot(contains(_key)));
  });

  test("a run waiting while its agent moves to a new session tells the new session how it ended", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "curl x");

    service.sessionMoved(from: "ses-a", to: "ses-b");
    service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.approve);
    await pumpEventQueue();

    expect(commands.folders.single, "/work/tree", reason: "it runs where the user approved");
    final notice = notices.sent.single;
    expect(notice.sessionId, "ses-b");
    expect("${notice.notice.summary} ${notice.notice.guidance}", contains("curl x"));
  });

  test("a run that fails inside the bridge tells its session, and the bridge goes on", () async {
    // Several KB, as a key file: masking its error text once ended the bridge.
    final longKey = "FAKE-${"k" * 8000}";
    await save(id: "sec-long", key: longKey);
    commands.failure = StateError("failed near $longKey");

    await service.run(caller: _receiver, secretId: "sec-long", command: "deploy");
    service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.approve);
    await pumpEventQueue();

    final notice = notices.sent.single.notice;
    expect(notice.guidance, contains("unexpected error"));
    expect("${notice.summary} ${notice.guidance}", isNot(contains("FAKE-")));
  });

  test("the approval To-do names the secret but its push does not", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "deploy");

    final title = inbox.titles.single;
    final pushTitle = inbox.pushTitles.single;
    expect(title, contains("API key"));
    expect(pushTitle, SecretRunService.approvalPushTitle);
    expect(pushTitle, isNot(contains("API key")));
  });

  test("a denied run does not run and the session is told", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "curl x");
    service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.deny);
    await pumpEventQueue();

    expect(commands.environments, isEmpty);
    expect(notices.sent.single.notice.summary, contains("denied"));
  });

  test("always allowing a secret skips approval for it only", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "first");
    service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.alwaysAllow);
    await pumpEventQueue();
    expect(secrets.service.find(id: "sec-1")?.alwaysAllowed, isTrue);

    expect(await service.run(caller: _receiver, secretId: "sec-1", command: "second"), isA<SecretRunStarted>());
    await pumpEventQueue();
    expect(commands.environments, hasLength(2));
    expect(inbox.filed, hasLength(1));

    expect(await service.run(caller: _receiver, secretId: "sec-2", command: "third"), isA<SecretRunWaiting>());
    expect(inbox.filed, hasLength(2));
    expect(secrets.service.find(id: "sec-2")?.alwaysAllowed, isFalse);
  });

  test("always allowing a persistent secret sticks after its run and across a restart", () async {
    await save(id: "sec-p", retention: PageSecretRetention.persistent);
    await service.run(caller: _receiver, secretId: "sec-p", command: "first");
    service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.alwaysAllow);
    await pumpEventQueue();

    expect(commands.environments, hasLength(1));
    expect(secrets.service.find(id: "sec-p")?.alwaysAllowed, isTrue);
    expect(await service.run(caller: _receiver, secretId: "sec-p", command: "second"), isA<SecretRunStarted>());
    await pumpEventQueue();

    final restarted = await loadSecrets();
    addTearDown(restarted.service.dispose);
    expect(restarted.service.find(id: "sec-p")?.alwaysAllowed, isTrue);
    expect(inbox.filed, hasLength(1));
  });

  test("a revocation in Settings while an always-allow answer saves stays after a restart", () async {
    await save(id: "sec-p", retention: PageSecretRetention.persistent);
    await service.run(caller: _receiver, secretId: "sec-p", command: "first");
    await service.run(caller: _receiver, secretId: "sec-p", command: "second");
    service.approvalAnswered(todoId: inbox.filed[0].id, decision: SesoriApprovalDecision.alwaysAllow);
    await pumpEventQueue();

    service.approvalAnswered(todoId: inbox.filed[1].id, decision: SesoriApprovalDecision.alwaysAllow);
    await service.setAlwaysAllowed(secretId: "sec-p", alwaysAllowed: false);
    await pumpEventQueue();
    expect(commands.environments, hasLength(2));

    final restarted = await loadSecrets();
    addTearDown(restarted.service.dispose);
    secrets = restarted;
    final next = buildService();
    addTearDown(next.dispose);
    expect(await next.run(caller: _receiver, secretId: "sec-p", command: "third"), isA<SecretRunWaiting>());
  });

  /// A service whose always-allow saves wait for [gate].
  Future<SecretRunService> gatedService({required Future<void> gate}) async {
    final persistent = await PersistentSecretRepository.load(
      storage: storage,
      dao: _GatedPermissionDao(database: database, gate: gate),
    );
    final gatedSecrets = SecretService(
      ephemeral: EphemeralSecretRepository(),
      persistent: persistent,
      random: Random(0),
    );
    addTearDown(gatedSecrets.dispose);
    await persistent.save(
      secret: StoredSecret(
        id: "sec-p",
        value: const SecretKeyValue(key: _key),
        title: "API key",
        retention: PageSecretRetention.persistent,
        receiverSessionIds: {"ses-a"},
        receivedAt: DateTime.utc(2026),
        alwaysAllowed: false,
        lastUsedAt: null,
      ),
    );
    final gated = SecretRunService(
      secrets: gatedSecrets,
      commands: commands,
      inbox: inbox,
      agents: _FakeAgents(),
      sessions: _FakeSessions(),
      notices: notices,
    );
    addTearDown(gated.dispose);
    return gated;
  }

  test("an always-allow answer runs its command only once the permission is saved", () async {
    final gate = Completer<void>();
    final gated = await gatedService(gate: gate.future);

    await gated.run(caller: _receiver, secretId: "sec-p", command: "first");
    gated.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.alwaysAllow);
    await pumpEventQueue();
    expect(commands.environments, isEmpty);

    gate.complete();
    await pumpEventQueue();
    expect(commands.environments, hasLength(1));
    expect(await gated.run(caller: _receiver, secretId: "sec-p", command: "second"), isA<SecretRunStarted>());
    expect(inbox.filed, hasLength(1));
  });

  test("a move while an always-allow answer saves tells the new session how the run ended", () async {
    final gate = Completer<void>();
    final gated = await gatedService(gate: gate.future);
    await gated.run(caller: _receiver, secretId: "sec-p", command: "first");
    gated.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.alwaysAllow);
    await pumpEventQueue();

    gated.sessionMoved(from: "ses-a", to: "ses-b");
    gate.complete();
    await pumpEventQueue();

    expect(commands.folders.single, "/work/tree");
    expect(notices.sent.single.sessionId, "ses-b");
  });

  test("a run waits for its answer before it is announced, and runs once", () async {
    inbox.announced = (todoId) => service.approvalAnswered(todoId: todoId, decision: SesoriApprovalDecision.approve);
    await service.run(caller: _receiver, secretId: "sec-1", command: "once");
    service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.approve);
    await pumpEventQueue();
    expect(commands.environments, hasLength(1));
  });

  test("an expired secret withdraws its waiting runs and tells their sessions", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "late");
    await secrets.service.delete(id: "sec-1");
    await service.secretExpired(secretId: "sec-1");
    await pumpEventQueue();

    expect(inbox.withdrawn, [inbox.filed.single.id]);
    expect(notices.sent.single.notice.summary, contains("cancelled"));
  });

  test("a persistent secret can't be forgotten by an agent", () async {
    await save(id: "sec-p", retention: PageSecretRetention.persistent);

    await expectLater(
      service.forget(caller: _receiver, secretId: "sec-p"),
      throwsA(isA<SecretRunRefusedException>().having((e) => e.reason, "reason", SecretRunRefusal.persistentSecret)),
    );
    expect(secrets.service.find(id: "sec-p"), isNotNull);
  });

  test("a persistent secret whose store is locked on this start is saved but locked, never unknown", () async {
    await save(id: "sec-p", retention: PageSecretRetention.persistent);
    storage.available = false;
    secrets = await loadSecrets();
    service.dispose();
    service = buildService();

    for (final call in [
      () => service.run(caller: _receiver, secretId: "sec-p", command: "echo"),
      () => service.forget(caller: _receiver, secretId: "sec-p"),
    ]) {
      await expectLater(
        call(),
        throwsA(isA<SecretStoreLockedException>().having((e) => e.secretTitle, "secretTitle", "API key")),
      );
    }
    await expectLater(
      service.run(caller: _stranger, secretId: "sec-p", command: "echo"),
      throwsA(isA<SecretRunRefusedException>().having((e) => e.reason, "reason", SecretRunRefusal.unknownSecret)),
    );
    expect(inbox.filed, isEmpty);
    expect(storage.values.keys, ["sec-p"]);
  });

  test("a persistent secret removed in Settings never comes back, even after a failed try", () async {
    await save(id: "sec-p", retention: PageSecretRetention.persistent);
    Future<List<String>> listed() async => [for (final secret in (await service.list()).secrets) secret.id];
    Future<void> restart() async {
      secrets = await loadSecrets();
      service.dispose();
      service = buildService();
    }

    storage.failing.add("sec-p");
    await expectLater(service.remove(secretId: "sec-p"), throwsA(isA<Exception>()));
    expect(await listed(), contains("sec-p"));

    storage.failing.clear();
    await service.remove(secretId: "sec-p");
    expect(await listed(), isNot(contains("sec-p")));

    await restart();
    expect(await listed(), isNot(contains("sec-p")));
    expect(storage.values, isEmpty);
  });

  test("a removed secret whose row outlived its value is forgotten at the next start", () async {
    await save(id: "sec-p", retention: PageSecretRetention.persistent);
    // As a crash between the two deletes leaves it.
    await storage.delete(id: "sec-p");

    secrets = await loadSecrets();
    service.dispose();
    service = buildService();

    expect([for (final secret in (await service.list()).secrets) secret.id], isNot(contains("sec-p")));
    expect(secrets.service.findLocked(id: "sec-p"), isNull);
  });

  test("forgetting a secret drops it and withdraws its waiting runs", () async {
    await service.run(caller: _receiver, secretId: "sec-1", command: "late");
    expect(await service.forget(caller: _receiver, secretId: "sec-1"), 1);

    expect(secrets.service.find(id: "sec-1"), isNull);
    expect(inbox.withdrawn, [inbox.filed.single.id]);
  });

  test("forgetting a shared secret tells the other session its waiting run was cancelled", () async {
    await secrets.save(
      secret: StoredSecret(
        id: "sec-3",
        value: const SecretKeyValue(key: _key),
        title: "API key",
        retention: PageSecretRetention.ephemeral,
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

  group("withdraw_secret_run", () {
    late SecretToolGroup tools;

    Future<SesoriToolResult> withdraw({required SesoriToolCaller caller, required String runId}) =>
        tools.call(tool: SecretTool.withdrawSecretRun.wireName, caller: caller, arguments: {"run_id": runId});

    setUp(() => tools = SecretToolGroup(runs: service));

    test("withdraws a waiting run: its To-do leaves the inbox, its session is told and it never runs", () async {
      final start = await tools.call(
        tool: SecretTool.runWithSecret.wireName,
        caller: _receiver,
        arguments: {"secret_id": "sec-1", "command": "curl x"},
      );
      final runId = inbox.filed.single.id;
      expect((start as SesoriToolSuccess).text, contains("run $runId"));

      final result = await withdraw(caller: _receiver, runId: runId);
      expect(result, isA<SesoriToolSuccess>().having((r) => r.text, "text", contains("Withdrew the run")));
      expect(inbox.withdrawn, [runId]);

      service.approvalAnswered(todoId: runId, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();
      expect(commands.environments, isEmpty);
      expect(notices.sent, isEmpty);
    });

    test("refuses another session's run and leaves it waiting", () async {
      await service.run(caller: _receiver, secretId: "sec-1", command: "curl x");
      final runId = inbox.filed.single.id;

      final result = await withdraw(caller: _stranger, runId: runId);
      expect(result, isA<SesoriToolFailure>().having((r) => r.text, "text", contains("No run of that id")));
      expect(inbox.withdrawn, isEmpty);

      service.approvalAnswered(todoId: runId, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();
      expect(commands.environments, hasLength(1));
    });

    test("a withdrawal written first wins: the user's later answer does nothing", () async {
      await service.run(caller: _receiver, secretId: "sec-1", command: "curl x");
      final runId = inbox.filed.single.id;

      expect(await withdraw(caller: _receiver, runId: runId), isA<SesoriToolSuccess>());
      // The database refuses the answer, as the To-do is settled, so the
      // listener never hears of it; even if it did, the run is gone.
      service.approvalAnswered(todoId: runId, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();

      expect(inbox.withdrawn, [runId]);
      expect(commands.environments, isEmpty);
      expect(notices.sent, isEmpty);
    });

    test("an answer the database settled first wins: the withdrawal is refused and the run goes on", () async {
      await service.run(caller: _receiver, secretId: "sec-1", command: "curl x");
      final runId = inbox.filed.single.id;
      // Approved in the database; the answer has not reached the service yet.
      inbox.settled.add(runId);

      final result = await withdraw(caller: _receiver, runId: runId);
      expect(result, isA<SesoriToolFailure>().having((r) => r.text, "text", contains("nothing changed")));
      expect(inbox.withdrawn, isEmpty);

      service.approvalAnswered(todoId: runId, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();
      expect(commands.environments, hasLength(1));
      expect(notices.sent.single.notice.guidance, contains("exited 0"));
    });

    test("a failed withdrawal write is an error and leaves the run waiting", () async {
      await service.run(caller: _receiver, secretId: "sec-1", command: "curl x");
      final runId = inbox.filed.single.id;
      inbox.withdrawFailure = StateError("database closed");

      await expectLater(withdraw(caller: _receiver, runId: runId), throwsA(isA<StateError>()));
      expect(inbox.withdrawn, isEmpty);

      // Still tracked: a retry withdraws it.
      expect(await withdraw(caller: _receiver, runId: runId), isA<SesoriToolSuccess>());
      expect(inbox.withdrawn, [runId]);
    });

    test("refuses a run already answered and changes nothing", () async {
      await service.run(caller: _receiver, secretId: "sec-1", command: "curl x");
      final runId = inbox.filed.single.id;
      service.approvalAnswered(todoId: runId, decision: SesoriApprovalDecision.deny);
      await pumpEventQueue();

      final result = await withdraw(caller: _receiver, runId: runId);
      expect(result, isA<SesoriToolFailure>().having((r) => r.text, "text", contains("nothing changed")));
      expect(inbox.withdrawn, isEmpty);
      expect(notices.sent.single.notice.summary, contains("denied"));
    });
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
  readAt: null,
  snoozedUntil: null,
);

/// Holds every permission write until [gate] completes.
final class _GatedPermissionDao({required super.database, required final Future<void> gate})
    extends PersistentSecretDao {
  @override
  Future<void> setAlwaysAllowed({required String id, required bool alwaysAllowed}) async {
    await gate;
    await super.setAlwaysAllowed(id: id, alwaysAllowed: alwaysAllowed);
  }
}

class _FakeInbox() implements InboxService {
  final List<Todo> filed = [];
  final List<String> withdrawn = [];
  List<Todo> open = [];
  String filedText = "";
  final List<String> titles = [];
  final List<String> pushTitles = [];

  /// Runs as an approval is announced, as the user can answer it then.
  void Function(String todoId) announced = (_) {};

  @override
  Future<Todo> fileApproval({
    required SesoriAgent asker,
    required String title,
    required String details,
    required SesoriInboxApproval approval,
  }) async {
    final todo = _todo(id: "todo-${filed.length + 1}", sessionId: asker.sessionId, approval: null);
    filed.add(todo);
    titles.add(title);
    filedText += "$title $details ${approval.toJson()}";
    return todo;
  }

  @override
  Future<void> announceApproval({required Todo todo, required String pushTitle}) async {
    pushTitles.add(pushTitle);
    announced(todo.id);
  }

  /// The To-dos the user's answer already settled, as the database's guarded
  /// write sees them: their withdrawal writes nothing.
  final Set<String> settled = {};

  /// Thrown by the next withdrawal write, as a failed database write.
  Object? withdrawFailure;

  @override
  Future<bool> withdrawApproval({required String todoId, required String reason}) async {
    if (withdrawFailure case final failure?) {
      withdrawFailure = null;
      throw failure;
    }
    if (!settled.add(todoId)) return false;
    withdrawn.add(todoId);
    return true;
  }

  @override
  Future<List<Todo>> openApprovals() async => open;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCommands() implements SecretCommandRepository {
  final List<Map<String, String>> environments = [];
  final List<String> folders = [];

  /// Thrown by every run when set.
  Object? failure;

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
    if (failure case final failure?) throw failure;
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
    sessionNumber: 1,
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
