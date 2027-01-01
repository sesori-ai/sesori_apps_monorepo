import "dart:convert";
import "dart:math";

import "package:sesori_bridge/src/api/database/daos/harness_account_dao.dart";
import "package:sesori_bridge/src/api/database/daos/new_session_defaults_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/harness_account_repository.dart";
import "package:sesori_bridge/src/repositories/new_session_defaults_repository.dart";
import "package:sesori_bridge/src/routing/harness_account_handlers.dart";
import "package:sesori_bridge/src/services/harness_account_not_found_exception.dart";
import "package:sesori_bridge/src/services/harness_account_service.dart";
import "package:sesori_bridge/src/services/plugin_authentication_conflict_exception.dart";
import "package:sesori_bridge/src/services/plugin_management_plugin_not_found_exception.dart";
import "package:sesori_bridge/src/services/plugin_sign_in_target.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fakes/fake_account_sign_in.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  late AppDatabase db;
  late HarnessAccountDao dao;
  late HarnessAccountRepository repository;
  late HarnessAccountService service;
  late NewSessionDefaultsRepository defaults;
  late FakeSignInLifecycleService signIns;
  late List<String> events;

  setUp(() async {
    db = createTestDatabase();
    dao = HarnessAccountDao(database: db);
    repository = HarnessAccountRepository(dao: dao);
    events = [];
    signIns = FakeSignInLifecycleService(events: events);
    service = HarnessAccountService(
      repository: repository,
      pluginLifecycleService: signIns,
      random: Random(0),
    );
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
        HarnessAccountSummary(id: "work", label: "Work", email: null),
        HarnessAccountSummary(id: "home", label: "Home", email: null),
      ],
      "claude": const [HarnessAccountSummary(id: "team", label: "Team", email: null)],
    });

    await service.removeAccount(pluginId: "claude", accountId: "team");

    expect(await updates.first, {
      "codex": const [
        HarnessAccountSummary(id: "work", label: "Work", email: null),
        HarnessAccountSummary(id: "home", label: "Home", email: null),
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

  test("GET counts an account's unarchived sessions and maps an unknown one to 404", () async {
    Future<void> session({required String id, required String? accountId, required bool archived}) async {
      await insertTestSession(
        db: db,
        sessionId: id,
        backendSessionId: "b-$id",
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
      await db.sessionDao.setAccount(sessionId: id, accountId: accountId);
      if (archived) {
        await db.sessionDao.setArchived(sessionId: id, archivedAt: 2, updatedAt: 2, projectionUpdatedAt: 2);
      }
    }

    await session(id: "s1", accountId: "work", archived: false);
    await session(id: "s2", accountId: "work", archived: false);
    await session(id: "s3", accountId: "work", archived: true);
    await session(id: "s4", accountId: "home", archived: false);
    await session(id: "s5", accountId: null, archived: false);
    final handler = GetHarnessAccountSessionCountHandler(harnessAccountService: service);
    expect(handler.canHandle(makeRequest("GET", "/plugin/codex/accounts/work/sessions/count")), isTrue);

    final counted = await handler.routeForTest(makeRequest("GET", "/plugin/codex/accounts/work/sessions/count"));
    final otherHarness = await handler.routeForTest(makeRequest("GET", "/plugin/codex/accounts/team/sessions/count"));

    expect(counted.status, 200);
    expect(HarnessAccountSessionCountResponse.fromJson(jsonDecodeMap(counted.body ?? "")).count, 2);
    expect(otherHarness.status, 404);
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

    signIns.forgetError = const PluginAuthenticationConflictException(conflict: _conflict);
    final signingIn = await handler.routeForTest(makeRequest("DELETE", "/plugin/codex/accounts/home"));
    expect(signingIn.status, 409);
    expect(await dao.getAccount(id: "home"), isNotNull);
  });

  test("PATCH renames an account, trims its name and refuses an empty or unknown one", () async {
    final handler = PatchHarnessAccountHandler(harnessAccountService: service);
    expect(handler.canHandle(makeRequest("PATCH", "/plugin/codex/accounts/work")), isTrue);
    expect(handler.canHandle(makeRequest("DELETE", "/plugin/codex/accounts/work")), isFalse);

    final renamed = await handler.routeForTest(
      makeRequest("PATCH", "/plugin/codex/accounts/work", body: jsonEncode({"label": "  Office  "})),
    );
    final empty = await handler.routeForTest(
      makeRequest("PATCH", "/plugin/codex/accounts/work", body: jsonEncode({"label": "   "})),
    );
    final otherHarness = await handler.routeForTest(
      makeRequest("PATCH", "/plugin/codex/accounts/team", body: jsonEncode({"label": "Office"})),
    );

    expect(renamed.status, 200);
    expect((await dao.getAccount(id: "work"))?.label, "Office");
    expect(empty.status, 400);
    expect(otherHarness.status, 404);
    expect((await dao.getAccount(id: "team"))?.label, isNot("Office"));
  });

  group("adding an account", () {
    Future<PluginAccountSignInTarget> startAdd({required String? label}) async {
      await service.addAccount(acceptsBrowserReturn: false, pluginId: "codex", label: label);
      final started = signIns.started.single;
      expect(started.pluginId, "codex");
      return _accountTarget(started.target);
    }

    test("adds nothing until the sign-in completes, then names it after the request", () async {
      final target = await startAdd(label: "Side");

      expect(
        target.pluginTarget,
        isA<PluginAuthenticationAccountTarget>().having((t) => t.accountId, "accountId", target.accountId),
      );
      expect(await dao.getAccount(id: target.accountId), isNull);

      await target.onSignedIn(suggestedLabel: "me@example.com");

      final row = await dao.getAccount(id: target.accountId);
      expect(row?.pluginId, "codex");
      expect(row?.label, "Side");
    });

    test("falls back to the harness's trimmed suggested name, then to a numbered one", () async {
      Future<String?> addNamed({required String? suggestedLabel}) async {
        signIns.started.clear();
        final target = await startAdd(label: null);
        await target.onSignedIn(suggestedLabel: suggestedLabel);
        return (await dao.getAccount(id: target.accountId))?.label;
      }

      expect(await addNamed(suggestedLabel: "  me@example.com "), "me@example.com");
      expect(await addNamed(suggestedLabel: null), "Account 1");
      expect(await addNamed(suggestedLabel: "   "), "Account 2");
      expect(await addNamed(suggestedLabel: "x" * (AddHarnessAccountRequest.maxLabelLength + 1)), "Account 3");
    });

    test("numbers a default name past the highest in use, so a removed one never returns", () async {
      await dao.insertAccount(
        account: const HarnessAccountDto(id: "a7", pluginId: "codex", label: "Account 7", createdAt: 4),
      );
      await dao.insertAccount(
        account: const HarnessAccountDto(id: "a2", pluginId: "codex", label: "Account 2", createdAt: 5),
      );
      await dao.insertAccount(
        account: const HarnessAccountDto(id: "a9", pluginId: "claude", label: "Account 9", createdAt: 6),
      );
      await service.removeAccount(pluginId: "codex", accountId: "a2");

      final target = await startAdd(label: null);
      await target.onSignedIn(suggestedLabel: null);

      expect((await dao.getAccount(id: target.accountId))?.label, "Account 8");
    });

    test("gives each new account its own id", () async {
      await service.addAccount(acceptsBrowserReturn: false, pluginId: "codex", label: null);
      await service.addAccount(acceptsBrowserReturn: false, pluginId: "codex", label: null);

      final ids = signIns.started.map((s) => _accountTarget(s.target).accountId).toSet();
      expect(ids, hasLength(2));
      expect(ids, isNot(contains(anyOf("work", "home", "team"))));
    });
  });

  group("signing an account in again", () {
    test("keeps the account's id and row", () async {
      await service.signInAgain(acceptsBrowserReturn: false, pluginId: "codex", accountId: "work");

      final target = _accountTarget(signIns.started.single.target);
      expect(target.accountId, "work");
      await target.onSignedIn(suggestedLabel: "other@example.com");
      expect((await dao.getAccount(id: "work"))?.label, "Work");
    });

    test("fails, so the plugin forgets the login, when the account was removed meanwhile", () async {
      await service.signInAgain(acceptsBrowserReturn: false, pluginId: "codex", accountId: "work");
      final target = _accountTarget(signIns.started.single.target);
      await dao.deleteAccount(id: "work");

      await expectLater(
        target.onSignedIn(suggestedLabel: null),
        throwsA(isA<HarnessAccountNotFoundException>()),
      );
    });

    test("rejects an account of another harness without starting a sign-in", () async {
      await expectLater(
        service.signInAgain(acceptsBrowserReturn: false, pluginId: "codex", accountId: "team"),
        throwsA(isA<HarnessAccountNotFoundException>()),
      );
      expect(signIns.started, isEmpty);
    });
  });

  test("removal makes the plugin forget the secret before the row goes", () async {
    signIns.forgetError = StateError("keychain locked");

    await expectLater(service.removeAccount(pluginId: "codex", accountId: "work"), throwsStateError);
    expect(await dao.getAccount(id: "work"), isNotNull);

    signIns.forgetError = null;
    await service.removeAccount(pluginId: "codex", accountId: "work");

    expect(events, ["forget codex/work"]);
    expect(await dao.getAccount(id: "work"), isNull);
  });

  test("POST /plugin/:id/accounts starts an add with a trimmed label and rejects bad ones", () async {
    final handler = PostHarnessAccountHandler(harnessAccountService: service);
    expect(handler.canHandle(makeRequest("POST", "/plugin/codex/accounts")), isTrue);

    final ok = await handler.routeForTest(
      makeRequest("POST", "/plugin/codex/accounts", body: jsonEncode({"label": "  Side  "})),
    );
    final noBody = await handler.routeForTest(makeRequest("POST", "/plugin/codex/accounts"));
    final blank = await handler.routeForTest(
      makeRequest("POST", "/plugin/codex/accounts", body: jsonEncode({"label": "   "})),
    );
    final tooLong = await handler.routeForTest(
      makeRequest(
        "POST",
        "/plugin/codex/accounts",
        body: jsonEncode({"label": "x" * (AddHarnessAccountRequest.maxLabelLength + 1)}),
      ),
    );

    expect(ok.status, 200);
    expect(
      PluginAuthenticationChallengeResponse.fromJson(jsonDecodeMap(ok.body ?? "")),
      isA<PluginAuthenticationPastedCodeChallengeResponse>(),
    );
    expect(noBody.status, 200);
    expect(blank.status, 400);
    expect(tooLong.status, 400);
    expect(signIns.started, hasLength(2));

    final target = _accountTarget(signIns.started.first.target);
    await target.onSignedIn(suggestedLabel: null);
    expect((await dao.getAccount(id: target.accountId))?.label, "Side");
  });

  test("POST /plugin/:id/accounts maps an unknown plugin to 404 and a conflict to 409", () async {
    final handler = PostHarnessAccountHandler(harnessAccountService: service);

    signIns.error = const PluginManagementPluginNotFoundException(pluginId: "nope");
    final missing = await handler.routeForTest(makeRequest("POST", "/plugin/nope/accounts"));
    signIns.error = const PluginAuthenticationConflictException(conflict: _conflict);
    final busy = await handler.routeForTest(makeRequest("POST", "/plugin/codex/accounts"));

    expect(missing.status, 404);
    expect(busy.status, 409);
    expect(PluginAuthenticationConflict.fromJson(jsonDecodeMap(busy.body ?? "")).reasons, [
      PluginAuthenticationConflictReason.setupNotReady,
    ]);
  });

  test("POST /plugin/:id/accounts/:accountId/authentication signs in again or answers 404", () async {
    final handler = PostHarnessAccountAuthenticationHandler(harnessAccountService: service);
    expect(handler.canHandle(makeRequest("POST", "/plugin/codex/accounts/work/authentication")), isTrue);

    final ok = await handler.routeForTest(makeRequest("POST", "/plugin/codex/accounts/work/authentication"));
    final missing = await handler.routeForTest(makeRequest("POST", "/plugin/codex/accounts/team/authentication"));

    expect(ok.status, 200);
    expect(missing.status, 404);
    expect(_accountTarget(signIns.started.single.target).accountId, "work");
  });
}

PluginAccountSignInTarget _accountTarget(PluginSignInTarget target) => switch (target) {
  PluginAccountSignInTarget() => target,
  PluginComputerSignInTarget() => fail("expected an account sign-in"),
};

const _conflict = PluginAuthenticationConflict(
  pluginId: "codex",
  reasons: [PluginAuthenticationConflictReason.setupNotReady],
  current: PluginManagementMetadata(
    setup: PluginSetupMetadata(
      id: "codex",
      displayName: "Codex",
      state: PluginSetupState.authenticationRequired,
      runtimeVersion: "0.42.0",
      newerRuntimeVersion: null,
      actionHint: "Sign in.",
    ),
    runtimeState: PluginRuntimeState.blocked,
    workState: PluginManagementWorkState.unknown,
    installActivity: PluginInstallActivity.idle,
    installProgress: null,
    authenticationState: PluginAuthenticationState.idle,
    idleTimeoutMins: 0,
    hasIdleTimeoutOverride: false,
    managementCapabilities: {PluginManagementCapability.accounts},
    mcpScopes: null,
    actionHint: "Sign in.",
    failureReason: null,
    accountsSupport: null,
    accountDefaultName: null,
    accountRemovalNotice: null,
    computerAccountEmail: null,
  ),
);
