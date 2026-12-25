import "dart:async";
import "dart:convert";

import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/secret_command_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/routing/get_secrets_handler.dart";
import "package:sesori_bridge/src/routing/remove_secret_handler.dart";
import "package:sesori_bridge/src/routing/set_secret_always_allowed_handler.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/secret_run_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;
import "package:test/test.dart";

import "../../helpers/secret_test_support.dart";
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
      id: id,
      value: value,
      title: "Title $id",
      retention: PageSecretRetention.ephemeral,
      receiverSessionIds: receivers,
      receivedAt: receivedAt,
      alwaysAllowed: false,
      lastUsedAt: null,
    ),
  );

  setUp(() async {
    final database = createTestDatabase();
    addTearDown(database.close);
    secrets = await loadTestSecrets(database: database);
    inbox = _FakeInbox();
    notices = _FakeNotices();
    agents = _FakeAgents();
    runs = SecretRunService(
      secrets: secrets.service,
      commands: _NoCommands(),
      inbox: inbox,
      agents: agents,
      sessions: _FakeSessions(),
      notices: notices,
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
      expect(secrets.service.find(id: "sec-old")?.alwaysAllowed, isTrue);

      expect((await set(secretId: "sec-old", alwaysAllowed: false)).status, 200);
      expect(secrets.service.find(id: "sec-old")?.alwaysAllowed, isFalse);
    });

    test("succeeds when the secret is already gone", () async {
      expect((await set(secretId: "sec-missing", alwaysAllowed: false)).status, 200);
      expect(secrets.service.find(id: "sec-missing"), isNull);
    });
  });
}

SesoriAgent _agent({required String sessionId, required SesoriAgentRole role, required String name}) => SesoriAgent(
  id: "agent-$sessionId",
  profileId: "profile-1",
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
