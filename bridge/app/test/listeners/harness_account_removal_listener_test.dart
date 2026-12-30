import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/harness_account_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/listeners/harness_account_removal_listener.dart";
import "package:sesori_bridge/src/push/push_dispatcher.dart";
import "package:sesori_bridge/src/repositories/agent_outage_repository.dart";
import "package:sesori_bridge/src/repositories/harness_account_repository.dart";
import "package:sesori_bridge/src/repositories/models/agent_outage.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/services/agent_outage_service.dart";
import "package:sesori_bridge/src/services/agent_outage_text_builder.dart";
import "package:sesori_bridge/src/services/harness_account_service.dart";
import "package:sesori_bridge/src/services/session_view_service.dart";
import "package:test/test.dart";

import "../helpers/fakes/fake_account_sign_in.dart";
import "../helpers/kept_notice_test_support.dart";
import "../helpers/scripted_session_notices.dart";
import "../helpers/sesori_roster_test_support.dart";
import "../helpers/test_database.dart";

void main() {
  test("removing an account ends only its own sessions' stored outages, and a failed removal ends none", () async {
    final db = createTestDatabase();
    addTearDown(db.close);
    final dao = HarnessAccountDao(database: db);
    final outages = AgentOutageRepository(
      dao: SesoriToolRecordDao(database: db),
      clock: clock,
    );
    const accountOf = {"removed": "account-1", "other account": "account-2", "own login": null};
    for (final MapEntry(key: sessionId, value: accountId) in accountOf.entries) {
      await insertTestSession(
        db: db,
        sessionId: sessionId,
        backendSessionId: "backend-$sessionId",
        pluginId: "fake",
        projectId: "/p",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      if (accountId != null) {
        await dao.insertAccount(
          account: HarnessAccountDto(id: accountId, pluginId: "fake", label: accountId, createdAt: 1),
        );
        await db.sessionDao.setAccount(sessionId: sessionId, accountId: accountId);
      }
      await outages.write(
        sessionId: sessionId,
        outage: const AgentOutage.usedUp(resetAt: null, limitedModel: null),
      );
    }
    final signIns = FakeSignInLifecycleService(events: []);
    final accounts = HarnessAccountService(
      repository: HarnessAccountRepository(dao: dao),
      pluginLifecycleService: signIns,
      random: Random(0),
    );
    addTearDown(accounts.dispose);
    final listener = HarnessAccountRemovalListener(
      harnessAccountService: accounts,
      agentOutageService: AgentOutageService(
        agents: await loadTestSesoriAgents(database: db),
        outages: outages,
        sessions: _Sessions(),
        views: _Views(),
        accounts: accounts,
        plugins: signIns,
        notices: testKeptNotices(notices: ScriptedSessionNotices(), database: db),
        push: _Push(),
        texts: const AgentOutageTextBuilder(),
      ),
    )..start();
    addTearDown(listener.dispose);

    // What is stored is all a restarted bridge knows of an outage.
    Future<List<String>> stored() async => [
      for (final sessionId in accountOf.keys)
        if (await outages.read(sessionId: sessionId) != null) sessionId,
    ];

    signIns.forgetError = StateError("keychain locked");
    await expectLater(accounts.removeAccount(pluginId: "fake", accountId: "account-1"), throwsStateError);
    await pumpEventQueue();
    expect(await stored(), ["removed", "other account", "own login"]);

    signIns.forgetError = null;
    await accounts.removeAccount(pluginId: "fake", accountId: "account-1");
    await pumpEventQueue();
    expect(await stored(), ["other account", "own login"]);
  });
}

final class _Sessions() implements SessionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Views() implements SessionViewService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Push() implements PushDispatcher {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
