import "package:sesori_bridge/src/api/database/daos/new_session_defaults_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/new_session_defaults_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_database.dart";

void main() {
  test("stores and replaces new-session defaults independently per plugin", () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final repository = NewSessionDefaultsRepository(
      dao: NewSessionDefaultsDao(database: database),
    );

    await repository.write(
      accountId: null,
      pluginId: "plugin-a",
      defaults: const SessionPromptDefaults(
        agent: "build",
        model: AgentModel(providerID: "provider-a", modelID: "model-a", variant: "high"),
      ),
    );
    await repository.write(
      accountId: null,
      pluginId: "plugin-b",
      defaults: const SessionPromptDefaults(
        agent: "review",
        model: AgentModel(providerID: "provider-b", modelID: "model-b", variant: "low"),
      ),
    );
    await repository.write(
      accountId: null,
      pluginId: "plugin-a",
      defaults: const SessionPromptDefaults(
        agent: "plan",
        model: AgentModel(providerID: "provider-a", modelID: "model-c", variant: "xhigh"),
        fastMode: true,
      ),
    );

    expect(
      (await repository.read(pluginId: "plugin-a")).defaults,
      const SessionPromptDefaults(
        agent: "plan",
        model: AgentModel(providerID: "provider-a", modelID: "model-c", variant: "xhigh"),
        fastMode: true,
      ),
    );
    expect(
      (await repository.read(pluginId: "plugin-b")).defaults,
      const SessionPromptDefaults(
        agent: "review",
        model: AgentModel(providerID: "provider-b", modelID: "model-b", variant: "low"),
      ),
    );
  });

  test("writing no selection clears a stale plugin default", () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final repository = NewSessionDefaultsRepository(
      dao: NewSessionDefaultsDao(database: database),
    );

    await repository.write(
      accountId: null,
      pluginId: "plugin-a",
      defaults: const SessionPromptDefaults(
        agent: "build",
        model: AgentModel(providerID: "provider-a", modelID: "model-a", variant: "high"),
      ),
    );
    await repository.write(
      accountId: null,
      pluginId: "plugin-a",
      defaults: const SessionPromptDefaults(agent: null, model: null),
    );

    expect((await repository.read(pluginId: "plugin-a")).defaults, isNull);
  });

  test("an account removed before the write leaves the computer's login as the pick", () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final dao = NewSessionDefaultsDao(database: database);
    final repository = NewSessionDefaultsRepository(dao: dao);
    const defaults = SessionPromptDefaults(agent: "build", model: null);

    await repository.write(pluginId: "plugin-a", defaults: defaults, accountId: "removed");

    expect((await repository.read(pluginId: "plugin-a")).accountId, isNull);
    // The DAO writes what it is given; choosing the fallback is the repository's job.
    await expectLater(
      dao.writeRow(
        row: const NewSessionDefaultsTableData(
          pluginId: "plugin-a",
          agent: null,
          agentModel: null,
          fastMode: false,
          accountId: "removed",
        ),
      ),
      throwsA(anything),
    );
  });
}
