import "package:sesori_bridge/src/api/database/daos/harness_account_dao.dart";
import "package:sesori_bridge/src/api/database/daos/new_session_defaults_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/harness_account_repository.dart";
import "package:sesori_bridge/src/repositories/new_session_defaults_repository.dart";
import "package:sesori_bridge/src/routing/harness_account_handlers.dart";
import "package:sesori_bridge/src/services/harness_account_not_found_exception.dart";
import "package:sesori_bridge/src/services/harness_account_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  late AppDatabase db;
  late HarnessAccountDao dao;
  late HarnessAccountRepository repository;
  late HarnessAccountService service;
  late NewSessionDefaultsRepository defaults;

  setUp(() async {
    db = createTestDatabase();
    dao = HarnessAccountDao(database: db);
    repository = HarnessAccountRepository(dao: dao);
    service = HarnessAccountService(repository: repository);
    defaults = NewSessionDefaultsRepository(dao: NewSessionDefaultsDao(database: db));
    await dao.insertAccount(
      account: const HarnessAccountDto(id: "work", pluginId: "codex", label: "Work", createdAt: 1),
    );
    await dao.insertAccount(
      account: const HarnessAccountDto(id: "home", pluginId: "codex", label: "Home", createdAt: 2),
    );
    await dao.insertAccount(
      account: const HarnessAccountDto(id: "team", pluginId: "claude", label: "Team", createdAt: 3),
    );
  });

  tearDown(() => db.close());

  test("watch groups accounts by harness, oldest first, and follows removal", () async {
    final updates = repository.watchAccountsByPluginId();
    expect(await updates.first, {
      "codex": const [
        HarnessAccountSummary(id: "work", label: "Work"),
        HarnessAccountSummary(id: "home", label: "Home"),
      ],
      "claude": const [HarnessAccountSummary(id: "team", label: "Team")],
    });

    await service.removeAccount(pluginId: "claude", accountId: "team");

    expect(await updates.first, {
      "codex": const [
        HarnessAccountSummary(id: "work", label: "Work"),
        HarnessAccountSummary(id: "home", label: "Home"),
      ],
    });
  });

  test("requireAccount rejects an unknown id and an account of another harness", () async {
    await service.requireAccount(pluginId: "codex", accountId: "work");
    await expectLater(
      service.requireAccount(pluginId: "codex", accountId: "missing"),
      throwsA(isA<HarnessAccountNotFoundException>()),
    );
    await expectLater(
      service.requireAccount(pluginId: "codex", accountId: "team"),
      throwsA(isA<HarnessAccountNotFoundException>()),
    );
  });

  test("removing an account returns its sessions and default to the computer's login", () async {
    await insertTestSession(
      db: db,
      sessionId: "s1",
      backendSessionId: "b1",
      pluginId: "codex",
      projectId: "/p",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
    await db.sessionDao.setAccount(sessionId: "s1", accountId: "work");
    await defaults.write(
      pluginId: "codex",
      defaults: const SessionPromptDefaults(agent: null, model: null, fastMode: false),
      accountId: "work",
    );
    expect((await db.sessionDao.getSession(sessionId: "s1"))?.accountId, "work");
    expect((await defaults.read(pluginId: "codex")).accountId, "work");

    await service.removeAccount(pluginId: "codex", accountId: "work");

    expect(await dao.getAccount(id: "work"), isNull);
    expect((await db.sessionDao.getSession(sessionId: "s1"))?.accountId, isNull);
    expect((await defaults.read(pluginId: "codex")).accountId, isNull);
  });

  test("DELETE removes an account and maps an unknown one to 404", () async {
    final handler = DeleteHarnessAccountHandler(harnessAccountService: service);
    expect(handler.canHandle(makeRequest("DELETE", "/plugin/codex/accounts/work")), isTrue);
    expect(handler.canHandle(makeRequest("POST", "/plugin/codex/accounts/work")), isFalse);

    final removed = await handler.routeForTest(makeRequest("DELETE", "/plugin/codex/accounts/work"));
    final missing = await handler.routeForTest(makeRequest("DELETE", "/plugin/codex/accounts/work"));
    final otherHarness = await handler.routeForTest(makeRequest("DELETE", "/plugin/codex/accounts/team"));

    expect(removed.status, 200);
    expect(missing.status, 404);
    expect(otherHarness.status, 404);
    expect(await dao.getAccount(id: "team"), isNotNull);
  });
}
