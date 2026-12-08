import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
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

  test("stops the command through the plugin with its backend session id", () async {
    final plugin = _StoppingPlugin();
    final repository = await repositoryFor(plugin);

    final response = await repository.stopBackgroundCommand(sessionId: "root", commandId: "shell-1");

    expect(response, const StopBackgroundCommandResponse.stopped());
    expect(plugin.stopped, [("root-native", "shell-1")]);
  });

  test("answers a plugin refusal with its sentence", () async {
    final plugin = _StoppingPlugin()
      ..refusal = const PluginRefusalException(
        operation: "stop_task",
        userFacingReason: "Claude Code refused to stop this command.",
        cause: null,
      );
    final repository = await repositoryFor(plugin);

    final response = await repository.stopBackgroundCommand(sessionId: "root", commandId: "shell-1");

    expect(response, const StopBackgroundCommandResponse.refused(reason: "Claude Code refused to stop this command."));
  });

  test("refuses for a harness that cannot stop a command", () async {
    final repository = await repositoryFor(
      FakeDerivedBridgePlugin(id: "plain", launchDirectory: "/fixture", allSessions: []),
    );

    final response = await repository.stopBackgroundCommand(sessionId: "root", commandId: "shell-1");

    expect(
      response,
      const StopBackgroundCommandResponse.refused(reason: "This harness cannot stop a background command."),
    );
  });
}

class _StoppingPlugin() extends FakeDerivedBridgePlugin implements BackgroundCommandStopPluginApi {
  this : super(id: "stopping", launchDirectory: "/fixture", allSessions: []);

  final List<(String, String)> stopped = [];
  PluginRefusalException? refusal;

  @override
  Future<void> stopBackgroundCommand({required String sessionId, required String commandId}) async {
    if (refusal case final refusal?) throw refusal;
    stopped.add((sessionId, commandId));
  }
}
