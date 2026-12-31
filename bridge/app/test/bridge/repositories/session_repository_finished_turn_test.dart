import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "../../helpers/fakes/fake_derived_bridge_plugin.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  late AppDatabase db;

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
  });

  Future<SessionRepository> repositoryFor(BridgePluginApi plugin) async {
    await recordSessionBinding(
      database: db,
      sessionId: "root",
      backendSessionId: "root-native",
      pluginId: plugin.id,
      projectId: "/fixture",
      parentSessionId: null,
    );
    return singlePluginSessionRepository(
      plugin: plugin,
      sessionDao: db.sessionDao,
      projectsDao: db.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
    );
  }

  test("asks the plugin with its backend session id", () async {
    final repository = await repositoryFor(_FinishedTurnPlugin());

    expect(await repository.newestTurnFinishedAt(sessionId: "root"), DateTime.utc(2026, 12, 31));
  });

  test("knows no finished turn for a harness that can't tell", () async {
    final repository = await repositoryFor(
      FakeDerivedBridgePlugin(id: "plain", launchDirectory: "/fixture", allSessions: []),
    );

    expect(await repository.newestTurnFinishedAt(sessionId: "root"), isNull);
  });
}

class _FinishedTurnPlugin() extends FakeDerivedBridgePlugin implements FinishedTurnPluginApi {
  this : super(id: "finishing", launchDirectory: "/fixture", allSessions: []);

  @override
  Future<DateTime?> newestTurnFinishedAt({required String sessionId}) async =>
      sessionId == "root-native" ? DateTime.utc(2026, 12, 31) : null;
}
