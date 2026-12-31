import "dart:async";
import "dart:io";
import "dart:math";
import "dart:typed_data";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/persistent_secret_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/shell_command_api.dart";
import "package:sesori_bridge/src/foundation/process_runner.dart";
import "package:sesori_bridge/src/foundation/streaming_process_runner.dart";
import "package:sesori_bridge/src/repositories/ephemeral_secret_repository.dart";
import "package:sesori_bridge/src/repositories/models/kept_notice.dart";
import "package:sesori_bridge/src/repositories/models/secret_command_result.dart";
import "package:sesori_bridge/src/repositories/models/secret_permission.dart";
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
import "package:sesori_bridge/src/services/secret_label.dart";
import "package:sesori_bridge/src/services/secret_output_masker.dart";
import "package:sesori_bridge/src/services/secret_run_service.dart";
import "package:sesori_bridge/src/services/secret_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart"
    show SesoriToolCaller, SesoriToolFailure, SesoriToolResult, SesoriToolSuccess;
import "package:test/test.dart";

import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/log_capture.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/stored_as_plain_notices.dart";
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
  late _FakeSessions sessions;
  late _FakeAgents agents;
  late SecretRunService service;
  late Future<void> Function() whileUseSaves;

  Future<TestSecrets> loadSecrets() =>
      loadTestSecrets(database: database, storage: storage, whileUseSaves: () => whileUseSaves());

  SecretRunService buildService() => SecretRunService(
    secrets: secrets.service,
    commands: commands,
    inbox: inbox,
    agents: agents,
    sessions: sessions,
    notices: testKeptNotices(notices: notices, database: database),
  );

  Future<void> save({
    required String id,
    PageSecretRetention retention = PageSecretRetention.ephemeral,
    String key = _key,
  }) => secrets.save(
    secret: StoredSecret(
      note: null,
      id: id,
      value: SecretKeyValue(key: key),
      title: "API key",
      retention: retention,
      receiverSessionIds: {"ses-a"},
      receivedAt: DateTime.utc(2026),
      permission: const SecretAsks(times: {}),
      formerNames: const {},
      lastUsedAt: null,
    ),
  );

  setUp(() async {
    database = createTestDatabase();
    addTearDown(database.close);
    storage = FakeOsSecretStorageApi(available: true);
    whileUseSaves = () async {};
    secrets = await loadSecrets();
    inbox = _FakeInbox();
    commands = _FakeCommands();
    notices = _FakeNotices();
    sessions = _FakeSessions();
    agents = _FakeAgents();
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

  test("a new name and note survive a restart and keep the value and permission", () async {
    await save(id: "sec-p", retention: PageSecretRetention.persistent);
    await service.setAlwaysAllowed(secretId: "sec-p", alwaysAllowed: true);

    await service.update(secretId: "sec-p", title: "Prod API: acme", note: (text: "Replace in May"));

    final kept = (await loadSecrets()).service.find(id: "sec-p");
    expect(
      (kept?.title, kept?.note, kept?.permission),
      ("Prod API: acme", "Replace in May", const SecretAlwaysAllowed()),
    );
    expect(kept?.value, isA<SecretKeyValue>().having((value) => value.key, "key", _key));
  });

  test("an agent's note has the short limit, and a longer one the user wrote stays through a rename", () async {
    final userNote = "n" * UpdateSecretRequest.maxNoteLength;
    await service.update(secretId: "sec-1", title: null, note: (text: userNote));

    for (final title in [null, "Prod API: acme"]) {
      await expectLater(
        service.updateFor(
          caller: _receiver,
          secretId: "sec-1",
          title: title,
          note: (text: "n" * (maxAgentSecretNoteLength + 1)),
        ),
        throwsA(
          isA<SecretLabelRefusedException>().having((e) => e.problem, "problem", SecretLabelProblem.noteTooLong),
        ),
      );
    }
    await service.updateFor(caller: _receiver, secretId: "sec-1", title: "Prod API: acme", note: null);
    final renamed = secrets.service.find(id: "sec-1");
    expect((renamed?.title, renamed?.note), ("Prod API: acme", userNote));

    final short = "n" * maxAgentSecretNoteLength;
    await service.updateFor(caller: _receiver, secretId: "sec-1", title: null, note: (text: short));
    expect(secrets.service.find(id: "sec-1")?.note, short);
  });

  test("a finished run shows as the secret's last use, and says the list changed", () async {
    var changes = 0;
    final subscription = service.secretChanges.listen((_) => changes++);
    addTearDown(subscription.cancel);
    await service.run(caller: _receiver, secretId: "sec-1", command: "echo");
    expect((await service.list()).secrets.every((secret) => secret.lastUsedAt == null), isTrue);

    service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.approve);
    await pumpEventQueue();

    final used = {for (final secret in (await service.list()).secrets) secret.id: secret.lastUsedAt != null};
    expect(used, {"sec-1": true, "sec-2": false});
    expect(changes, 1);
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
    expect(secrets.service.find(id: "sec-1")?.permission, isA<SecretAlwaysAllowed>());

    expect(await service.run(caller: _receiver, secretId: "sec-1", command: "second"), isA<SecretRunStarted>());
    await pumpEventQueue();
    expect(commands.environments, hasLength(2));
    expect(inbox.filed, hasLength(1));

    expect(await service.run(caller: _receiver, secretId: "sec-2", command: "third"), isA<SecretRunWaiting>());
    expect(inbox.filed, hasLength(2));
    expect(secrets.service.find(id: "sec-2")?.permission, isA<SecretAsks>());
  });

  test("always allowing a persistent secret sticks after its run and across a restart", () async {
    await save(id: "sec-p", retention: PageSecretRetention.persistent);
    await service.run(caller: _receiver, secretId: "sec-p", command: "first");
    service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.alwaysAllow);
    await pumpEventQueue();

    expect(commands.environments, hasLength(1));
    expect(secrets.service.find(id: "sec-p")?.permission, isA<SecretAlwaysAllowed>());
    expect(await service.run(caller: _receiver, secretId: "sec-p", command: "second"), isA<SecretRunStarted>());
    await pumpEventQueue();

    final restarted = await loadSecrets();
    addTearDown(restarted.service.dispose);
    expect(restarted.service.find(id: "sec-p")?.permission, isA<SecretAlwaysAllowed>());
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
      agents: agents,
      random: Random(0),
    );
    addTearDown(gatedSecrets.dispose);
    await persistent.save(
      secret: StoredSecret(
        note: null,
        id: "sec-p",
        value: const SecretKeyValue(key: _key),
        title: "API key",
        retention: PageSecretRetention.persistent,
        receiverSessionIds: {"ses-a"},
        receivedAt: DateTime.utc(2026),
        permission: const SecretAsks(times: {}),
        formerNames: const {},
        lastUsedAt: null,
      ),
    );
    final gated = SecretRunService(
      secrets: gatedSecrets,
      commands: commands,
      inbox: inbox,
      agents: _FakeAgents(),
      sessions: _FakeSessions(),
      notices: testKeptNotices(notices: notices, database: database),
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

  for (final decision in [SesoriApprovalDecision.approve, SesoriApprovalDecision.alwaysAllow]) {
    test("${decision.name} arriving as the agent is retired runs nothing", () async {
      await service.run(caller: _receiver, secretId: "sec-1", command: "deploy");
      agents.retired.add("agent-ses-a");

      service.approvalAnswered(todoId: inbox.filed.single.id, decision: decision);
      await pumpEventQueue();

      expect(commands.environments, isEmpty);
    });
  }

  for (final decision in [SesoriApprovalDecision.approve, SesoriApprovalDecision.alwaysAllow]) {
    test("${decision.name}: an agent retired while the use of its secret is saved gets no run", () async {
      await save(id: "sec-p", retention: PageSecretRetention.persistent);
      await service.run(caller: _receiver, secretId: "sec-p", command: "deploy");
      whileUseSaves = () async => agents.retired.add("agent-ses-a");

      service.approvalAnswered(todoId: inbox.filed.single.id, decision: decision);
      await pumpEventQueue();

      expect(agents.retired, isNotEmpty, reason: "the use was saved");
      expect(commands.environments, isEmpty);
      expect(notices.sent, isEmpty);
    });
  }

  test("a command whose Always allow is taken back while its use is saved is cancelled", () async {
    await save(id: "sec-p", retention: PageSecretRetention.persistent);
    await service.setAlwaysAllowed(secretId: "sec-p", alwaysAllowed: true);
    whileUseSaves = () => service.setAlwaysAllowed(secretId: "sec-p", alwaysAllowed: false);

    expect(await service.run(caller: _receiver, secretId: "sec-p", command: "deploy"), isA<SecretRunStarted>());
    await pumpEventQueue();

    expect(commands.environments, isEmpty);
    expect(notices.sent.single.notice.guidance, contains("no longer allows the secret"));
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

  Future<void> addReceiverSession() async {
    await insertTestSession(
      db: database,
      sessionId: "ses-a",
      backendSessionId: "backend-a",
      pluginId: "claude",
      projectId: "/p",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
  }

  test(
    "a result is stored without the secret's value, also when the secret is removed while the command runs",
    () async {
      await addReceiverSession();
      notices.refuses = true;
      commands.meanwhile = () => service.remove(secretId: "sec-1");
      await service.run(caller: _receiver, secretId: "sec-1", command: "curl x");
      service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();

      expect([for (final secret in (await service.list()).secrets) secret.id], isNot(contains("sec-1")));
      final rows = await SesoriToolRecordDao(database: database).listSessionRecords(groupId: "kept_notices");
      expect(rows.single.valueJson, allOf(contains("exited 0"), contains("token="), isNot(contains(_key))));
    },
  );

  test("a removed secret takes the results still waiting for a chat, and only its own", () async {
    await addReceiverSession();
    final kept = testKeptNotices(
      notices: ScriptedSessionNotices()..mode = ScriptedNoticeMode.drop,
      database: database,
    );
    for (final secretId in ["sec-p", "sec-q", null]) {
      await kept.deliver(
        sessionId: "ses-a",
        timing: SessionNoticeTiming.derived,
        kind: KeptNoticeKind.secretRun,
        notice: SessionNotice(summary: "Result of $secretId", guidance: "Output", reference: null, detail: null),
        secretId: secretId,
      );
    }
    await save(id: "sec-p", retention: PageSecretRetention.persistent);
    // While the refused notices still go back to waiting.
    await service.remove(secretId: "sec-p");
    await pumpEventQueue();

    final rows = await SesoriToolRecordDao(database: database).listSessionRecords(groupId: "kept_notices");
    expect([for (final row in rows) jsonDecodeMap(row.valueJson)["secretId"]], ["sec-q", null]);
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
        note: null,
        id: "sec-3",
        value: const SecretKeyValue(key: _key),
        title: "API key",
        retention: PageSecretRetention.ephemeral,
        receiverSessionIds: {"ses-a", "ses-b"},
        receivedAt: DateTime.utc(2026),
        permission: const SecretAsks(times: {}),
        formerNames: const {},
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
      _todo(id: "old", sessionId: "ses-a", forAgentId: "agent-ses-a", approval: null),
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

  group("save_secret_from_command", () {
    const saved = "FAKE-saved-9d2c71-DO-NOT-LEAK";
    late SecretToolGroup tools;

    SecretCommandExited exited({required int exitCode, required String stdout, String stderr = "", bool cut = false}) =>
        SecretCommandExited(
          exitCode: exitCode,
          stdout: CapturedOutput(text: stdout, cut: cut, malformed: false),
          stderr: CapturedOutput(text: stderr, cut: false, malformed: false),
        );

    Future<SesoriToolResult> call({
      String command = "sops -d --extract '[\"TOKEN\"]' env/prod.env",
      String title = "Prod token",
      String retention = "ephemeral",
    }) => tools.call(
      tool: SecretTool.saveSecretFromCommand.wireName,
      caller: _receiver,
      arguments: {"command": command, "name": title, "retention": retention},
    );

    /// Asks for a save, approves it and lets it run.
    Future<void> approvedSave({String retention = "ephemeral"}) async {
      await call(retention: retention);
      service.approvalAnswered(todoId: inbox.filed.last.id, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();
    }

    String noticeText() => [for (final sent in notices.sent) "${sent.notice.summary}\n${sent.notice.guidance}"].join();

    StoredSecret? savedSecret() => secrets.service.all().where((secret) => secret.title == "Prod token").firstOrNull;

    setUp(() => tools = SecretToolGroup(runs: service));

    test("asks the user first, showing the command, folder and title, and runs nothing until approved", () async {
      final result = await call();

      final runId = inbox.filed.single.id;
      expect(result, isA<SesoriToolSuccess>().having((r) => r.text, "text", contains("run $runId")));
      expect(inbox.titles.single, "Save a command's output as the secret “Prod token”");
      expect(inbox.pushTitles.single, SecretRunService.saveApprovalPushTitle);
      expect(inbox.filedText, contains("sops -d --extract"));
      expect(inbox.filedText, contains("/work/tree"));
      expect(inbox.filedText, contains("secretSave"));
      expect(commands.folders, isEmpty);
    });

    test("an approved save keeps the trimmed output as a secret the session received, and says only its id, title "
        "and length", () async {
      commands.result = exited(exitCode: 0, stdout: "\n  line one\nline two  \n\n");

      await approvedSave();

      expect(commands.environments.single, isEmpty, reason: "no secret goes into its environment");
      expect(commands.folders.single, "/work/tree");
      final secret = savedSecret();
      if (secret == null) fail("nothing was saved");
      expect(secret.value, isA<SecretKeyValue>().having((value) => value.key, "key", "line one\nline two"));
      expect(secret.receiverSessionIds, {"ses-a"});
      expect(secret.retention, PageSecretRetention.ephemeral);
      final notice = notices.sent.single;
      expect(notice.sessionId, "ses-a");
      expect(noticeText(), allOf(contains(secret.id), contains("Prod token"), contains("17 bytes")));
      expect(noticeText(), isNot(contains("line one")));
    });

    test("an Always allow sent for a save runs it once and always allows nothing", () async {
      commands.result = exited(exitCode: 0, stdout: saved);

      await call();
      service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.alwaysAllow);
      await pumpEventQueue();

      expect(savedSecret()?.permission, isA<SecretAsks>());
      await call(title: "Prod token 2");
      expect(inbox.filed, hasLength(2), reason: "the next save asks again");
      expect(commands.folders, hasLength(1));
    });

    test("a save waiting while its agent moves goes to the new session, and so does its secret", () async {
      commands.result = exited(exitCode: 0, stdout: saved);
      await call();

      agents.movedTo["agent-ses-a"] = "ses-b";
      service.sessionMoved(from: "ses-a", to: "ses-b");
      service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();

      expect(savedSecret()?.receiverSessionIds, {"ses-b"});
      expect(notices.sent.single.sessionId, "ses-b");
    });

    test("a save the secret store refuses keeps nothing and says why", () async {
      commands.result = exited(exitCode: 0, stdout: saved);
      storage.maxValueBytes = 4;

      await approvedSave(retention: "persistent");

      expect(savedSecret(), isNull);
      expect(storage.values, isEmpty);
      expect(
        noticeText(),
        allOf(contains("longer than this computer's secret store keeps (4 bytes)"), isNot(contains(saved))),
      );
    });

    test("a save that fails inside the bridge tells its session, and the bridge goes on", () async {
      commands.failure = StateError("failed near $saved");

      await approvedSave();

      expect(savedSecret(), isNull);
      expect(noticeText(), allOf(contains("unexpected error"), isNot(contains(saved))));
    });

    test("a denied save runs nothing and saves nothing", () async {
      await call();
      service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.deny);
      await pumpEventQueue();

      expect(commands.folders, isEmpty);
      expect(savedSecret(), isNull);
      expect(noticeText(), contains("The user denied"));
    });

    test("a persistent save goes to the secret store, and the database holds no value", () async {
      commands.result = exited(exitCode: 0, stdout: "$saved\n");

      await approvedSave(retention: "persistent");

      final secret = savedSecret();
      expect(secret?.retention, PageSecretRetention.persistent);
      expect(storage.values.keys, contains(secret?.id));
      expect(await _databaseText(database: database), isNot(contains(saved)));
      expect(noticeText(), isNot(contains(saved)));
    });

    test("the saved secret runs with run_with_secret from the same session", () async {
      commands.result = exited(exitCode: 0, stdout: saved);
      await approvedSave();
      final secret = savedSecret();
      if (secret == null) fail("nothing was saved");
      commands.result = null;

      expect(await service.run(caller: _receiver, secretId: secret.id, command: "deploy"), isA<SecretRunWaiting>());
      service.approvalAnswered(todoId: inbox.filed.last.id, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();

      expect(commands.environments.last, {"SESORI_SECRET": saved});
      await expectLater(
        service.run(caller: _stranger, secretId: secret.id, command: "deploy"),
        throwsA(isA<SecretRunRefusedException>().having((e) => e.reason, "reason", SecretRunRefusal.unknownSecret)),
      );
    });

    for (final (name, result, reason) in <(String, SecretCommandResult, String)>[
      ("empty output", exited(exitCode: 0, stdout: " \n\t\n"), "printed nothing"),
      (
        "output over the cap",
        exited(exitCode: 0, stdout: "x" * (SecretRunService.maxSavedSecretBytes + 1)),
        "more than ${SecretRunService.maxSavedSecretBytes} bytes",
      ),
      ("output cut short", exited(exitCode: 0, stdout: "x", cut: true), "more than"),
      (
        "a timeout",
        const SecretCommandTimedOut(
          stdout: CapturedOutput(text: saved, cut: false, malformed: false),
          stderr: CapturedOutput(text: "", cut: false, malformed: false),
        ),
        "ran longer than ${SecretRunService.timeoutMinutes} minutes",
      ),
      ("a command that could not start", const SecretCommandCouldNotStart(error: "no such folder"), "no such folder"),
    ]) {
      test("$name saves nothing and tells the session why", () async {
        commands.result = result;

        await approvedSave();

        expect(savedSecret(), isNull);
        expect(noticeText(), allOf(contains("saved nothing"), contains(reason)));
        expect(noticeText(), isNot(contains(saved)));
      });
    }

    test("a non-zero exit saves nothing, and its stderr comes back short with the stdout hidden in it", () async {
      commands.result = exited(
        exitCode: 3,
        stdout: "$saved\n",
        stderr: "failed near $saved: ${"e" * (SecretRunService.saveErrorLimit * 2)}",
      );

      await approvedSave();

      expect(savedSecret(), isNull);
      final text = noticeText();
      expect(text, allOf(contains("exited 3"), contains("failed near ${SecretOutputMasker.hidden}")));
      expect(text, isNot(contains(saved)));
      expect(text.length, lessThan(SecretRunService.saveErrorLimit + 1000));
    });

    test("a command or title that could hide something, or is empty or too long, is refused", () async {
      for (final (arguments, field) in [
        ((command: "echo ok\rrm -rf x", title: "Prod token"), "command holds"),
        ((command: "echo \u202Eabc", title: "Prod token"), "command holds"),
        ((command: "  ", title: "Prod token"), "command is empty"),
        ((command: "x" * (SecretRunService.maxCommandLength + 1), title: "Prod token"), "command is longer"),
        ((command: "echo", title: "Prod\u200Btoken"), "name must be"),
        ((command: "echo", title: "Prod\ntoken"), "name must be"),
        ((command: "echo", title: " "), "name is empty"),
        ((command: "echo", title: "t" * (UpdateSecretRequest.maxTitleLength + 1)), "name is longer"),
      ]) {
        final result = await call(command: arguments.command, title: arguments.title);
        expect(result, isA<SesoriToolFailure>().having((r) => r.text, "text", startsWith(field)));
      }
      expect(inbox.filed, isEmpty);
    });

    test("a persistent save is refused while the secret store is unavailable", () async {
      storage = FakeOsSecretStorageApi(available: false);
      secrets = await loadSecrets();
      service = buildService();
      tools = SecretToolGroup(runs: service);

      final result = await call(retention: "persistent");

      expect(result, isA<SesoriToolFailure>().having((r) => r.text, "text", contains("retention ephemeral")));
      expect(inbox.filed, isEmpty);
    });

    test("withdraw_secret_run withdraws a waiting save, so it never runs", () async {
      await call();
      final runId = inbox.filed.single.id;

      final stranger = await tools.call(
        tool: SecretTool.withdrawSecretRun.wireName,
        caller: _stranger,
        arguments: {"run_id": runId},
      );
      expect(stranger, isA<SesoriToolFailure>());
      final result = await tools.call(
        tool: SecretTool.withdrawSecretRun.wireName,
        caller: _receiver,
        arguments: {"run_id": runId},
      );
      expect(result, isA<SesoriToolSuccess>());
      expect(inbox.withdrawn, [runId]);

      service.approvalAnswered(todoId: runId, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();
      expect(commands.folders, isEmpty);
      expect(savedSecret(), isNull);
    });

    test("start withdraws a save approval a restart left and tells its session", () async {
      inbox.open = [
        _todo(
          id: "old-save",
          sessionId: "ses-a",
          forAgentId: "agent-ses-a",
          approval: const SesoriInboxApproval.secretSave(
            command: "sops -d x",
            folder: "/work",
            secretTitle: "Prod token",
            retention: PageSecretRetention.persistent,
            sessionId: "ses-a",
            sessionTitle: null,
          ),
        ),
      ];

      await service.start();
      await pumpEventQueue();

      expect(inbox.withdrawn, ["old-save"]);
      expect(noticeText(), contains("save_secret_from_command again"));
    });

    /// Runs saves with a real shell in a new folder, which it returns.
    Future<Directory> useRealShell() async {
      final folder = await Directory.systemTemp.createTemp("save-secret-");
      addTearDown(() => folder.delete(recursive: true));
      sessions.worktreePath = folder.path;
      final shell = SecretCommandRepository(
        shell: ShellCommandApi.forPlatform(
          platform: PlatformOs.linux,
          runner: const StreamingProcessRunner(),
          clock: const Clock(),
          waitTimeout: ShellCommandApi.waitOnTimer,
          tools: ProcessRunner(),
          environment: const {"SHELL": "/bin/sh"},
        ),
      );
      service = SecretRunService(
        secrets: secrets.service,
        commands: shell,
        inbox: inbox,
        agents: agents,
        sessions: sessions,
        notices: testKeptNotices(notices: notices, database: database),
      );
      tools = SecretToolGroup(runs: service);
      return folder;
    }

    for (final (name, command) in [
      ("bytes that are not UTF-8", r"printf 'tok\377\376en'"),
      ("a NUL character", r"printf 'tok\000en'"),
    ]) {
      test("with a real shell, output holding $name is refused, naming no byte", () async {
        await useRealShell();

        await call(command: command, retention: "persistent");
        service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.approve);
        await _eventually(find: () => notices.sent.firstOrNull);

        expect(savedSecret(), isNull);
        expect(storage.values, isEmpty);
        expect(noticeText(), allOf(contains("is not text"), isNot(contains("\uFFFD")), isNot(contains("\u0000"))));
      });
    }

    test("an agent that moves while its save is filed gets the notice, the secret and the withdrawal", () async {
      commands.result = exited(exitCode: 0, stdout: saved);
      inbox.filing = () {
        // The move commits and publishes while the To-do is written.
        agents.movedTo["agent-ses-a"] = "ses-b";
        service.sessionMoved(from: "ses-a", to: "ses-b");
      };
      await call();
      inbox.filing = () {};

      await call();
      final second = inbox.filed.last.id;
      final withdrawn = await tools.call(
        tool: SecretTool.withdrawSecretRun.wireName,
        caller: const SesoriToolCaller(sessionId: "ses-b"),
        arguments: {"run_id": second},
      );
      expect(withdrawn, isA<SesoriToolSuccess>());
      service.approvalAnswered(todoId: inbox.filed.first.id, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();

      expect(savedSecret()?.receiverSessionIds, {"ses-b"});
      expect(notices.sent.single.sessionId, "ses-b");
    });

    test("a save whose agent was retired while filing is withdrawn and refused", () async {
      inbox.filing = () => agents.retired.add("agent-ses-a");

      final result = await call();

      expect(result, isA<SesoriToolFailure>());
      expect(inbox.withdrawn, [inbox.filed.single.id]);
    });

    test("a save whose agent was retired before it ran keeps nothing", () async {
      commands.result = exited(exitCode: 0, stdout: saved);
      await call();
      agents.retired.add("agent-ses-a");

      service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();

      expect(commands.environments, isEmpty);
      expect(savedSecret(), isNull);
    });

    test("start withdraws the save and run of an agent that moved and then retired, telling no session", () async {
      agents.movedTo["agent-ses-a"] = "ses-b";
      agents.retired.add("agent-ses-a");
      inbox.open = [
        _todo(
          id: "retired-save",
          sessionId: "ses-a",
          forAgentId: "agent-ses-a",
          approval: const SesoriInboxApproval.secretSave(
            command: "sops -d x",
            folder: "/work",
            secretTitle: "Prod token",
            retention: PageSecretRetention.ephemeral,
            sessionId: "ses-a",
            sessionTitle: null,
          ),
        ),
        _todo(id: "retired-run", sessionId: "ses-a", forAgentId: "agent-ses-a", approval: null),
      ];

      await service.start();
      await pumpEventQueue();

      expect(inbox.withdrawn, ["retired-save", "retired-run"]);
      expect(notices.sent, isEmpty);
    });

    test("start tells the session an agent or orchestrator moved to that its save or run was withdrawn", () async {
      agents.movedTo["agent-ses-a"] = "ses-a2";
      agents.orchestratorSessions["profile-1"] = "orch-2";
      inbox.open = [
        _todo(
          id: "agent-save",
          sessionId: "ses-a",
          forAgentId: "agent-ses-a",
          approval: const SesoriInboxApproval.secretSave(
            command: "sops -d x",
            folder: "/work",
            secretTitle: "Prod token",
            retention: PageSecretRetention.ephemeral,
            sessionId: "ses-a",
            sessionTitle: null,
          ),
        ),
        _todo(id: "agent-run", sessionId: "ses-a", forAgentId: "agent-ses-a", approval: null),
        _todo(id: "orchestrator-run", sessionId: "orch-1", approval: null),
      ];

      await service.start();
      await pumpEventQueue();

      expect(inbox.withdrawn, ["agent-save", "agent-run", "orchestrator-run"]);
      expect([for (final sent in notices.sent) sent.sessionId], ["ses-a2", "ses-a2", "orch-2"]);
    });

    test("with a real shell, the value reaches only the secret store: no result, notice, log, row or file", () async {
      final folder = await useRealShell();
      await File(p.join(folder.path, "prod.env")).writeAsString("$saved\n");
      final logs = captureLogOutput();

      final result = await call(command: "cat prod.env", retention: "persistent");
      service.approvalAnswered(todoId: inbox.filed.single.id, decision: SesoriApprovalDecision.approve);
      final secret = await _eventually(find: savedSecret);

      expect(secret.value, isA<SecretKeyValue>().having((value) => value.key, "key", saved));
      await _eventually(find: () => notices.sent.firstOrNull);
      expect(result, isA<SesoriToolSuccess>().having((r) => r.text, "text", isNot(contains(saved))));
      expect(noticeText(), allOf(contains(secret.id), isNot(contains(saved))));
      expect(inbox.filedText, isNot(contains(saved)));
      expect(logs.text, allOf(contains(secret.id), isNot(contains(saved))), reason: "the log is captured");
      expect(await _databaseText(database: database), isNot(contains(saved)));
      final files = await folder.list(recursive: true).toList();
      expect([for (final file in files) p.basename(file.path)], ["prod.env"]);
    });
  });

  group("a session move in the database while a persistent save is kept", () {
    late SesoriAgentRepository roster;
    late SesoriAgent agent;

    /// The agent's roster in the database, in ses-a, and a save it asked
    /// for, waiting for approval; returns its run id.
    Future<String> askToSave() async {
      final profiles = await loadTestSesoriProfiles(database: database);
      roster = await loadTestSesoriAgents(database: database);
      final profile = await profiles.createProfile(
        name: "A",
        orchestratorPluginId: "fake",
        orchestratorAccountId: null,
      );
      for (final sessionId in ["ses-a", "ses-b"]) {
        await insertTestSession(
          db: database,
          sessionId: sessionId,
          backendSessionId: "backend-$sessionId",
          pluginId: "fake",
          projectId: "/scratch",
          isDedicated: false,
          createdAt: 1,
          worktreePath: null,
          baseBranch: null,
          baseCommit: null,
          agent: null,
          agentModel: null,
        );
      }
      agent = await roster.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.agent,
        name: "Builder",
        label: null,
        sessionId: "ses-a",
        pluginId: "fake",
      );
      service = SecretRunService(
        secrets: secrets.service,
        commands: commands,
        inbox: inbox,
        agents: roster,
        sessions: sessions,
        notices: testKeptNotices(notices: notices, database: database),
      );
      commands.result = const SecretCommandExited(
        exitCode: 0,
        stdout: CapturedOutput(text: _key, cut: false, malformed: false),
        stderr: CapturedOutput(text: "", cut: false, malformed: false),
      );
      return await service.saveFromCommand(
        note: null,
        caller: _receiver,
        command: "cat prod.env",
        title: "Prod token",
        retention: PageSecretRetention.persistent,
      );
    }

    /// The move to ses-b as a harness change stores it, in a transaction
    /// that waits for [gate] before it commits.
    Future<void> storeMove({required Future<void> gate}) => database.transaction(() async {
      await roster.moveSession(
        agent: agent,
        sessionId: "ses-b",
        pluginId: "fake",
        movedImagePath: ({required path}) => path,
      );
      await secrets.service.moveReceiver(from: "ses-a", to: "ses-b");
      await gate;
    });

    /// Publishes the committed move, then checks the notice and the secret
    /// went to ses-b, in memory and after a reload.
    Future<void> publishAndCheck() async {
      roster.publishSessionMove(agent: agent, sessionId: "ses-b");
      secrets.service.publishReceiverMove(from: "ses-a", to: "ses-b");
      service.sessionMoved(from: "ses-a", to: "ses-b");
      final sent = await _eventually(find: () => notices.sent.firstOrNull);

      expect(sent.sessionId, "ses-b");
      final kept = secrets.service.all().singleWhere((secret) => secret.title == "Prod token");
      expect(kept.receiverSessionIds, {"ses-b"});
      final reloaded = await loadSecrets();
      addTearDown(reloaded.service.dispose);
      expect(reloaded.service.find(id: kept.id)?.receiverSessionIds, {"ses-b"});
    }

    test("a save queued behind the move goes to the new session", () async {
      final runId = await askToSave();
      final gate = Completer<void>();
      final moving = storeMove(gate: gate.future);
      await pumpEventQueue();

      service.approvalAnswered(todoId: runId, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();
      expect(notices.sent, isEmpty, reason: "the save waits for the move to commit");
      gate.complete();
      await moving;

      await publishAndCheck();
    });

    test("a move that starts while the save writes the value moves it too", () async {
      final storageGate = Completer<void>();
      storage = _GatedStorage(available: true, gate: storageGate.future);
      secrets = await loadSecrets();
      final runId = await askToSave();
      service.approvalAnswered(todoId: runId, decision: SesoriApprovalDecision.approve);
      await pumpEventQueue();

      final moving = storeMove(gate: Future<void>.value());
      await pumpEventQueue();
      storageGate.complete();
      await moving;

      await publishAndCheck();
    });
  });
}

/// Every row of every table in [database], as text.
Future<String> _databaseText({required AppDatabase database}) async {
  final text = StringBuffer();
  for (final table in database.allTables) {
    for (final row in await database.customSelect("SELECT * FROM ${table.actualTableName}").get()) {
      text.writeln(row.data);
    }
  }
  return text.toString();
}

/// Waits up to five seconds for [find] to give a value.
Future<T> _eventually<T extends Object>({required T? Function() find}) async {
  for (var tries = 0; tries < 100; tries++) {
    if (find() case final value?) return value;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  throw StateError("Nothing came within five seconds");
}

/// An open approval To-do: [approval], or a secret run when null, filed by
/// the agent [forAgentId], or by the orchestrator when null.
Todo _todo({
  required String id,
  required String sessionId,
  required SesoriInboxApproval? approval,
  String? forAgentId,
}) => Todo(
  id: id,
  profileId: "profile-1",
  title: "Run",
  details: "",
  summary: null,
  priority: SesoriInboxPriority.high,
  forAgentId: forAgentId,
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
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  returnedAt: null,
  announcedAt: null,
  handedOverAt: null,
  result: null,
);

/// Holds every permission write until [gate] completes.
final class _GatedPermissionDao({required super.database, required final Future<void> gate})
    extends PersistentSecretDao {
  @override
  Future<void> setPermission({
    required String id,
    required bool alwaysAllowed,
    required String? timePermissionsJson,
  }) async {
    await gate;
    await super.setPermission(id: id, alwaysAllowed: alwaysAllowed, timePermissionsJson: timePermissionsJson);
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

  /// Runs while an approval is filed, before it is returned.
  void Function() filing = () {};

  @override
  Future<Todo> fileApproval({
    required SesoriAgent asker,
    required String title,
    required String details,
    required SesoriInboxApproval approval,
  }) async {
    filing();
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

  /// Returned by every run when set.
  SecretCommandResult? result;

  /// What happens while a run goes, when set.
  Future<void> Function()? meanwhile;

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
    await meanwhile?.call();
    if (failure case final failure?) throw failure;
    if (result case final result?) return result;
    // The command echoes the secret, as a careless one would.
    return SecretCommandExited(
      exitCode: 0,
      stdout: CapturedOutput(text: "token=${environment.values.first}", cut: false, malformed: false),
      stderr: const CapturedOutput(text: "", cut: false, malformed: false),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Holds every secret store write until [gate] completes.
final class _GatedStorage({required super.available, required final Future<void> gate}) extends FakeOsSecretStorageApi {
  @override
  Future<void> write({required String id, required Uint8List value}) async {
    await gate;
    await super.write(id: id, value: value);
  }
}

class _FakeNotices() with StoredAsPlainNotices implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice})> sent = [];

  /// Whether the harness takes nothing.
  bool refuses = false;

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    final notice = await build();
    if (refuses) return SessionNoticeOutcome.dropped;
    if (notice != null) sent.add((sessionId: sessionId, notice: notice));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAgents() implements SesoriAgentRepository {
  /// The session each agent moved to, by agent id; an agent asked for by
  /// session `x` is `agent-x` and stays there until it moves.
  final Map<String, String> movedTo = {};

  /// The agents retired, by id.
  final Set<String> retired = {};

  /// The session of each profile's orchestrator.
  final Map<String, String> orchestratorSessions = {};

  @override
  Future<T> transaction<T>({required Future<T> Function() action}) => action();

  @override
  Future<SesoriAgent?> agentById({required String agentId}) async => retired.contains(agentId)
      ? null
      : _agent(id: agentId, sessionId: movedTo[agentId] ?? agentId.substring("agent-".length));

  @override
  Future<SesoriAgent?> orchestratorOf({required String profileId}) async => switch (orchestratorSessions[profileId]) {
    final sessionId? => _agent(id: "orchestrator-$profileId", sessionId: sessionId),
    null => null,
  };

  @override
  Future<SesoriAgent?> agentForSession({required String sessionId}) async => _agent(
    id: "agent-$sessionId",
    sessionId: sessionId,
  );

  SesoriAgent _agent({required String id, required String sessionId}) => SesoriAgent(
    id: id,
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
  /// The calling session's worktree, where its commands run.
  String worktreePath = "/work/tree";

  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async => StoredSession(
    id: sessionId,
    backendSessionId: "backend-$sessionId",
    pluginId: "codex",
    projectId: "project-1",
    parentSessionId: null,
    directory: "/work",
    worktreePath: worktreePath,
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
