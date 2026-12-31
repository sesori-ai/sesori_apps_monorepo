import "dart:async";
import "dart:convert";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/repositories/models/secret_permission.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/secret_command_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/routing/allow_secret_for_time_handler.dart";
import "package:sesori_bridge/src/routing/get_secrets_handler.dart";
import "package:sesori_bridge/src/routing/remove_secret_handler.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/secrets/secret_tool.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/secrets/secret_tool_group.dart";
import "package:sesori_bridge/src/routing/set_secret_always_allowed_handler.dart";
import "package:sesori_bridge/src/routing/update_secret_handler.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/secret_run_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart"
    show SesoriToolCaller, SesoriToolFailure, SesoriToolResult, SesoriToolSuccess;
import "package:test/test.dart";

import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/stored_as_plain_notices.dart";
import "../../helpers/test_database.dart";
import "routing_test_helpers.dart";

const _key = "sk-FAKE-51c2e8-DO-NOT-LEAK";
const _password = "hunter2-FAKE-DO-NOT-LEAK";

void main() {
  late TestSecrets secrets;
  late _FakeInbox inbox;
  late _FakeNotices notices;
  late _FakeAgents agents;
  late SecretRunService runs;

  Future<void> save({
    required String id,
    required SecretValue value,
    required Set<String> receivers,
    required DateTime receivedAt,
  }) => secrets.save(
    secret: StoredSecret(
      note: null,
      id: id,
      value: value,
      title: "Title $id",
      retention: PageSecretRetention.ephemeral,
      receiverSessionIds: receivers,
      receivedAt: receivedAt,
      permission: const SecretAsks(times: {}),
      formerNames: const {},
      lastUsedAt: null,
    ),
  );

  setUp(() async {
    final database = createTestDatabase();
    addTearDown(database.close);
    agents = _FakeAgents();
    secrets = await loadTestSecrets(database: database, agents: agents);
    inbox = _FakeInbox();
    notices = _FakeNotices();
    runs = SecretRunService(
      secrets: secrets.service,
      commands: _NoCommands(),
      inbox: inbox,
      agents: agents,
      sessions: _FakeSessions(),
      notices: testKeptNotices(notices: notices, database: database),
    );
    agents.bySession
      ..["ses-sesori"] = _agent(sessionId: "ses-sesori", role: SesoriAgentRole.orchestrator, name: "Sesori")
      ..["ses-builder"] = _agent(sessionId: "ses-builder", role: SesoriAgentRole.agent, name: "Builder");
    await save(
      id: "sec-old",
      value: const SecretKeyValue(key: _key),
      receivers: {"ses-sesori", "ses-builder"},
      receivedAt: DateTime.utc(2026, 1, 1, 10),
    );
    await save(
      id: "sec-new",
      value: const SecretLoginValue(username: "alex", password: _password),
      receivers: {"ses-sesori"},
      receivedAt: DateTime.utc(2026, 1, 1, 12),
    );
  });

  tearDown(() {
    runs.dispose();
    secrets.service.dispose();
  });

  group("GET /secrets", () {
    test("lists the secrets newest first, never with their values", () async {
      final response = await GetSecretsHandler(runs: runs).routeForTest(makeRequest("GET", "/secrets"));

      expect(response.status, 200);
      final body = response.body ?? "";
      expect(body, isNot(contains(_key)));
      expect(body, isNot(contains(_password)));
      expect(body, isNot(contains("alex")));
      final list = SesoriSecretList.fromJson(jsonDecodeMap(body));
      expect(list.secrets.map((secret) => secret.id), ["sec-new", "sec-old"]);
      final newest = list.secrets.first;
      expect(newest.form, PageSecretForm.usernamePassword);
      expect(newest.retention, PageSecretRetention.ephemeral);
      expect(newest.receivedAt, DateTime.utc(2026, 1, 1, 12).millisecondsSinceEpoch);
      expect(newest.expiresAt, DateTime.utc(2026, 1, 2, 12).millisecondsSinceEpoch);
      expect(newest.lastUsedAt, isNull);
      expect(newest.alwaysAllowed, isFalse);
    });

    test("askedBy prefers the agent, falls back to Sesori, and is null when none is left", () async {
      Future<Map<String, String?>> askedBy() async => {
        for (final secret in (await runs.list()).secrets) secret.id: secret.askedBy,
      };

      expect(await askedBy(), {"sec-new": "Sesori", "sec-old": "Builder"});

      agents.bySession.remove("ses-builder");
      expect(await askedBy(), {"sec-new": "Sesori", "sec-old": "Sesori"});

      agents.bySession.remove("ses-sesori");
      expect(await askedBy(), {"sec-new": null, "sec-old": null});
    });
  });

  group("POST /secrets/remove", () {
    Future<RelayResponse> remove({required String secretId}) => RemoveSecretHandler(runs: runs).routeForTest(
      makeRequest("POST", "/secrets/remove", body: jsonEncode(RemoveSecretRequest(secretId: secretId))),
    );

    test("deletes the secret, withdraws its waiting runs and tells the asking session", () async {
      await runs.run(
        caller: const SesoriToolCaller(sessionId: "ses-builder"),
        secretId: "sec-old",
        command: "curl x",
        allowForMinutes: null,
        reason: null,
      );

      final response = await remove(secretId: "sec-old");
      await pumpEventQueue();

      expect(response.status, 200);
      expect(secrets.service.find(id: "sec-old"), isNull);
      expect(inbox.withdrawn, [inbox.filed.single.id]);
      final sent = notices.sent.single;
      expect(sent.sessionId, "ses-builder");
      expect(sent.notice.guidance, contains("the user removed the secret"));
      expect(secrets.service.find(id: "sec-new"), isNotNull);
    });

    test("succeeds when the secret is already gone", () async {
      expect((await remove(secretId: "sec-missing")).status, 200);
      expect(inbox.withdrawn, isEmpty);
      expect(notices.sent, isEmpty);
    });

    test("canHandle accepts only POST /secrets/remove", () {
      final handler = RemoveSecretHandler(runs: runs);
      expect(handler.canHandle(makeRequest("POST", "/secrets/remove")), isTrue);
      expect(handler.canHandle(makeRequest("GET", "/secrets/remove")), isFalse);
    });
  });

  group("POST /secrets/always-allow", () {
    Future<RelayResponse> set({required String secretId, required bool alwaysAllowed}) =>
        SetSecretAlwaysAllowedHandler(runs: runs).routeForTest(
          makeRequest(
            "POST",
            "/secrets/always-allow",
            body: jsonEncode(SetSecretAlwaysAllowedRequest(secretId: secretId, alwaysAllowed: alwaysAllowed)),
          ),
        );

    test("sets and clears always allow", () async {
      expect((await set(secretId: "sec-old", alwaysAllowed: true)).status, 200);
      expect(secrets.service.find(id: "sec-old")?.permission, isA<SecretAlwaysAllowed>());

      expect((await set(secretId: "sec-old", alwaysAllowed: false)).status, 200);
      expect(secrets.service.find(id: "sec-old")?.permission, isA<SecretAsks>());
    });

    test("succeeds when the secret is already gone", () async {
      expect((await set(secretId: "sec-missing", alwaysAllowed: false)).status, 200);
      expect(secrets.service.find(id: "sec-missing"), isNull);
    });
  });

  group("POST /secrets/allow-for-time", () {
    Future<RelayResponse> allow({required String secretId, required int seconds}) =>
        AllowSecretForTimeHandler(runs: runs).routeForTest(
          makeRequest(
            "POST",
            "/secrets/allow-for-time",
            body: jsonEncode(AllowSecretForTimeRequest(secretId: secretId, seconds: seconds)),
          ),
        );
    Future<SesoriSecretSummary> shown() async => (await runs.list()).secrets.last;

    setUp(
      () => save(
        id: "sec-old",
        value: const SecretKeyValue(key: _key),
        receivers: {"ses-sesori", "ses-builder"},
        receivedAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
      ),
    );

    test("covers everyone who may use it, and the list names them, until the user ends it", () async {
      await secrets.service.delete(id: "sec-new");
      expect((await allow(secretId: "sec-old", seconds: 3600)).status, 200);

      final secret = await shown();
      expect(secret.usableBy, ["Builder", "Sesori"]);
      expect(secret.alwaysAllowed, isFalse, reason: "an older app must not show it as always allowed");
      expect(
        secret.permission,
        isA<SesoriSecretAllowedForTime>().having(
          (permission) => [for (final time in permission.times) time.agentName],
          "agents",
          ["Builder", "Sesori"],
        ),
      );
      expect(
        await runs.run(
          caller: const SesoriToolCaller(sessionId: "ses-builder"),
          secretId: "sec-old",
          command: "curl x",
          allowForMinutes: null,
          reason: null,
        ),
        isA<SecretRunStarted>(),
      );

      await runs.setAlwaysAllowed(secretId: "sec-old", alwaysAllowed: false);
      expect((await shown()).permission, const SesoriSecretPermission.ask(endedAt: null));
      expect(
        await runs.run(
          caller: const SesoriToolCaller(sessionId: "ses-builder"),
          secretId: "sec-old",
          command: "curl x",
          allowForMinutes: null,
          reason: null,
        ),
        isA<SecretRunWaiting>(),
      );
    });

    test("the list says when the time ended", () async {
      await secrets.service.delete(id: "sec-new");
      final start = DateTime.now().toUtc();
      await withClock(
        Clock.fixed(start),
        () => runs.allowForTime(secretId: "sec-old", duration: const Duration(hours: 1)),
      );

      final end = start.add(const Duration(hours: 1));
      await withClock(Clock.fixed(end.add(const Duration(hours: 1))), () async {
        expect((await shown()).permission, SesoriSecretPermission.ask(endedAt: end.millisecondsSinceEpoch));
      });
    });

    test("refuses a time outside 1 second to 30 days, and succeeds when the secret is gone", () async {
      for (final seconds in [0, -5, AllowSecretForTimeRequest.maxSeconds + 1]) {
        expect((await allow(secretId: "sec-old", seconds: seconds)).status, 400);
      }
      expect(
        secrets.service.find(id: "sec-old")?.permission,
        isA<SecretAsks>().having((p) => p.times, "times", isEmpty),
      );
      expect((await allow(secretId: "sec-missing", seconds: 60)).status, 200);
    });
  });

  group("POST /secrets/update", () {
    Future<RelayResponse> update({required String secretId, required String? title, required String? note}) =>
        UpdateSecretHandler(runs: runs).routeForTest(
          makeRequest(
            "POST",
            "/secrets/update",
            body: jsonEncode(UpdateSecretRequest(secretId: secretId, title: title, note: note)),
          ),
        );

    test("sets the name and note, which the list then shows", () async {
      expect((await update(secretId: "sec-old", title: "Prod API: acme", note: "For releases")).status, 200);
      var shown = (await runs.list()).secrets.last;
      expect((shown.title, shown.note), ("Prod API: acme", "For releases"));

      // What isn't sent stays, and an empty note takes it away.
      expect((await update(secretId: "sec-old", title: "Prod API: 👩🏽‍💻", note: null)).status, 200);
      shown = (await runs.list()).secrets.last;
      expect((shown.title, shown.note), ("Prod API: 👩🏽‍💻", "For releases"));
      expect((await update(secretId: "sec-old", title: null, note: "")).status, 200);
      shown = (await runs.list()).secrets.last;
      expect((shown.title, shown.note), ("Prod API: 👩🏽‍💻", null));
    });

    test("an old name that breaks today's rules doesn't stop a new note", () async {
      const old = "Prod API\nfor acme";
      await secrets.service.setLabel(id: "sec-old", title: old, note: null);
      expect((await update(secretId: "sec-old", title: null, note: "For releases")).status, 200);
      final shown = (await runs.list()).secrets.last;
      expect((shown.title, shown.note), (old, "For releases"));
    });

    test("refuses a joiner that isn't inside an emoji", () async {
      for (final title in ["Prod\u200D API", "Prod 👩\u200D", "\u200D👩 Prod"]) {
        expect((await update(secretId: "sec-old", title: title, note: null)).status, 400);
      }
    });

    test("refuses an empty name and succeeds when the secret is already gone", () async {
      expect((await update(secretId: "sec-old", title: " ", note: null)).status, 400);
      expect(secrets.service.find(id: "sec-old")?.title, "Title sec-old");
      expect((await update(secretId: "sec-missing", title: "Any", note: null)).status, 200);
    });
  });

  group("list_secrets and update_secret", () {
    Future<SesoriToolResult> call({
      required SecretTool tool,
      required String sessionId,
      Map<String, Object?> arguments = const {},
    }) => SecretToolGroup(runs: runs).call(
      tool: tool.wireName,
      caller: SesoriToolCaller(sessionId: sessionId),
      arguments: arguments,
    );
    Matcher fails(String text) => isA<SesoriToolFailure>().having((result) => result.text, "text", contains(text));

    setUp(() async {
      agents.bySession
        ..["ses-other"] = _agent(sessionId: "ses-other", role: SesoriAgentRole.agent, name: "Other")
        ..["ses-sesori-2"] = _agent(
          sessionId: "ses-sesori-2",
          role: SesoriAgentRole.orchestrator,
          name: "Sesori",
          profileId: "profile-2",
        );
      await save(
        id: "sec-other",
        value: const SecretKeyValue(key: _key),
        receivers: {"ses-other"},
        receivedAt: DateTime.utc(2026, 1, 1, 13),
      );
    });

    test("an agent sees its own secrets, Sesori those of its profile's agents, and nobody a value", () async {
      final expected = {
        "ses-builder": ["sec-old"],
        "ses-sesori": ["sec-other", "sec-new", "sec-old"],
        "ses-sesori-2": <String>[],
      };
      for (final MapEntry(key: sessionId, value: ids) in expected.entries) {
        final result = await call(tool: SecretTool.listSecrets, sessionId: sessionId);
        final text = switch (result) {
          SesoriToolSuccess(:final text) => text,
          SesoriToolFailure(:final text) => fail(text),
        };
        expect(RegExp("id: ([a-z-]+)").allMatches(text).map((match) => match.group(1)), ids, reason: sessionId);
        expect(text, allOf(isNot(contains(_key)), isNot(contains(_password))));
        if (sessionId != "ses-sesori") continue;
        expect(text, contains("(id: sec-new, login, in SESORI_USERNAME and SESORI_PASSWORD, "));
        expect(text, contains("(id: sec-old, key, in SESORI_SECRET, "));
      }
    });

    test("a secret whose store is locked is listed as such, not left out", () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final storage = FakeOsSecretStorageApi(available: true);
      await (await loadTestSecrets(database: database, storage: storage, agents: agents)).save(
        secret: StoredSecret(
          note: null,
          id: "sec-locked",
          value: const SecretKeyValue(key: _key),
          title: "GitHub token: acme",
          retention: PageSecretRetention.persistent,
          receiverSessionIds: {"ses-builder"},
          receivedAt: DateTime.utc(2026),
          permission: const SecretAsks(times: {}),
          formerNames: const {},
          lastUsedAt: null,
        ),
      );
      storage.available = false;
      final locked = SecretRunService(
        secrets: (await loadTestSecrets(database: database, storage: storage, agents: agents)).service,
        commands: _NoCommands(),
        inbox: inbox,
        agents: agents,
        sessions: _FakeSessions(),
        notices: testKeptNotices(notices: notices, database: database),
      );
      addTearDown(locked.dispose);
      Future<SesoriToolResult> list(String sessionId) => SecretToolGroup(runs: locked).call(
        tool: SecretTool.listSecrets.wireName,
        caller: SesoriToolCaller(sessionId: sessionId),
        arguments: const {},
      );

      expect(
        await list("ses-builder"),
        isA<SesoriToolSuccess>().having(
          (r) => r.text,
          "text",
          allOf(contains("id: sec-locked"), contains("wasn't available")),
        ),
      );
      expect(await list("ses-other"), isA<SesoriToolSuccess>().having((r) => r.text, "text", "No secrets."));
    });

    test("changes what is given and keeps the rest", () async {
      Future<(String?, String?)> after(Map<String, Object?> change) async {
        final result = await call(
          tool: SecretTool.updateSecret,
          sessionId: "ses-builder",
          arguments: {"secret_id": "sec-old", ...change},
        );
        expect(result, isA<SesoriToolSuccess>());
        final secret = secrets.service.find(id: "sec-old");
        return (secret?.title, secret?.note);
      }

      expect(await after({"note": "For releases"}), ("Title sec-old", "For releases"));
      expect(await after({"name": "Prod API: acme"}), ("Prod API: acme", "For releases"));
      expect(await after({"name": "", "note": "none"}), ("Prod API: acme", null));
    });

    test("an agent can't touch another's secret or give one the name of another", () async {
      Future<SesoriToolResult> rename({required String sessionId, required String name}) => call(
        tool: SecretTool.updateSecret,
        sessionId: sessionId,
        arguments: {"secret_id": "sec-old", "name": name},
      );

      expect(await rename(sessionId: "ses-other", name: "Mine"), fails("No secret of that id"));
      expect(await rename(sessionId: "ses-sesori-2", name: "Mine"), fails("No secret of that id"));
      expect(await rename(sessionId: "ses-builder", name: " title  SEC-new"), fails("already has the name"));
      expect(
        await call(
          tool: SecretTool.saveSecretFromCommand,
          sessionId: "ses-builder",
          arguments: {"command": "echo", "name": "title sec-new", "retention": "ephemeral"},
        ),
        fails("already has the name"),
      );
      expect(await rename(sessionId: "ses-builder", name: "Prod\u200Bkey"), fails("name must be one line"));
      expect(secrets.service.find(id: "sec-old")?.title, "Title sec-old");
      expect(await rename(sessionId: "ses-sesori", name: "Prod API"), isA<SesoriToolSuccess>());

      // The name a secret had stays taken for the others, not for itself.
      expect(await rename(sessionId: "ses-builder", name: "Title sec-old"), isA<SesoriToolSuccess>());
      expect(await rename(sessionId: "ses-builder", name: "Prod API"), isA<SesoriToolSuccess>());
      expect(
        await call(
          tool: SecretTool.updateSecret,
          sessionId: "ses-sesori",
          arguments: {"secret_id": "sec-new", "name": "title sec-old"},
        ),
        fails("had it before"),
      );

      // Another profile's name isn't taken, so a refusal never tells of it.
      await save(
        id: "sec-foreign",
        value: const SecretKeyValue(key: _key),
        receivers: {"ses-sesori-2"},
        receivedAt: DateTime.utc(2026),
      );
      expect(await rename(sessionId: "ses-sesori", name: "Title sec-foreign"), isA<SesoriToolSuccess>());
    });
  });
}

SesoriAgent _agent({
  required String sessionId,
  required SesoriAgentRole role,
  required String name,
  String profileId = "profile-1",
}) => SesoriAgent(
  id: "agent-$sessionId",
  profileId: profileId,
  role: role,
  name: name,
  label: null,
  sessionId: sessionId,
  sessionNumber: 1,
  pluginId: "codex",
  pause: null,
  createdAt: DateTime.utc(2026),
  retiredAt: null,
);

class _FakeInbox() implements InboxService {
  final List<Todo> filed = [];
  final List<String> withdrawn = [];

  @override
  Future<Todo> fileApproval({
    required SesoriAgent asker,
    required String title,
    required String details,
    required SesoriInboxApproval approval,
  }) async {
    final todo = Todo(
      id: "todo-${filed.length + 1}",
      profileId: asker.profileId,
      title: title,
      details: details,
      summary: null,
      priority: SesoriInboxPriority.high,
      forAgentId: null,
      createdAt: DateTime.utc(2026),
      updatedAt: null,
      question: null,
      state: const TodoOpen(),
      kind: TodoApproval(approval: approval),
      lastReadAt: null,
      readAt: null,
      snoozedUntil: null,
      returnedAt: null,
      announcedAt: null,
      handedOverAt: null,
      result: null,
    );
    filed.add(todo);
    return todo;
  }

  @override
  Future<void> announceApproval({required Todo todo, required String pushTitle}) async {}

  @override
  Future<bool> withdrawApproval({required String todoId, required String reason}) async {
    withdrawn.add(todoId);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoCommands() implements SecretCommandRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotices() with StoredAsPlainNotices implements SessionNoticeService {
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
  final Map<String, SesoriAgent> bySession = {};

  @override
  Future<SesoriAgent?> agentForSession({required String sessionId}) async => bySession[sessionId];

  @override
  Future<SesoriAgent?> agentById({required String agentId}) async =>
      bySession.values.where((agent) => agent.id == agentId).firstOrNull;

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
    worktreePath: null,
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
