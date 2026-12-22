import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:drift/native.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/repositories/models/catalog_import_control.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fakes/fake_derived_bridge_plugin.dart";
import "../../helpers/test_database.dart";

/// The bridge restarts on the same database while the harness still lists a
/// session whose deletion it never confirmed.
void main() {
  const projectPath = "/repo";
  const pluginId = "acp";

  late Directory directory;
  late FakeAcpProcess process;
  late TestAcpPlugin plugin;

  AppDatabase openDatabase() => AppDatabase(NativeDatabase(File(p.join(directory.path, "bridge.db"))));

  PluginSession listed({required String id}) => PluginSession(
    id: id,
    projectID: projectPath,
    directory: projectPath,
    parentID: null,
    title: null,
    time: const PluginSessionTime(created: 1, updated: 100, archived: null),
  );

  Future<Map<String, dynamic>> frame({required String method}) async {
    for (var i = 0; i < 200; i++) {
      for (final frame in process.written) {
        if (frame["method"] == method) return frame;
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    throw StateError("agent never received '$method'");
  }

  Future<void> respond({required String method, required Map<String, dynamic> result}) async =>
      process.emit({"jsonrpc": "2.0", "id": (await frame(method: method))["id"], "result": result});

  setUp(() {
    directory = Directory.systemTemp.createTempSync("acp-deleted-session-");
    process = FakeAcpProcess();
    final childSessions = AcpChildSessionTracker();
    plugin = TestAcpPlugin(
      id: pluginId,
      agentDisplayName: "ACP",
      launchSpec: const AcpLaunchSpec(includeParentEnvironment: true, command: "agent", args: ["acp"]),
      launchDirectory: projectPath,
      eventMapper: AcpEventMapper(
        launchDirectory: projectPath,
        pluginId: pluginId,
        configurationTracker: AcpSessionConfigurationTracker(),
        childSessions: childSessions,
      ),
      childSessionTracker: childSessions,
      commandTracker: AcpCommandTracker(selectionCommands: const {}),
      processFactory: (_) async => process,
      sesoriMcp: null,
    );
  });

  tearDown(() async {
    await plugin.dispose();
    directory.deleteSync(recursive: true);
  });

  for (final closeRefused in [true, false]) {
    final cleanup = closeRefused ? "the agent refused to close it" : "its close is still unanswered";
    test("a deleted session stays deleted after a restart when $cleanup", () async {
      final connecting = plugin.ensureConnected();
      await respond(
        method: AcpMethods.initialize,
        result: const {
          "protocolVersion": 1,
          "agentCapabilities": {
            "sessionCapabilities": {"close": <String, dynamic>{}},
          },
          "authMethods": <Object?>[],
        },
      );
      expect(await connecting, isTrue);
      final creating = plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: projectPath,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      await respond(method: AcpMethods.sessionNew, result: const {"sessionId": "deleted"});
      await creating;

      final before = openDatabase();
      await insertTestSession(
        db: before,
        sessionId: "sesori-id",
        backendSessionId: "deleted",
        pluginId: pluginId,
        projectId: projectPath,
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      await singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: before.sessionDao,
        projectsDao: before.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      ).deleteSession(sessionId: "sesori-id");
      final close = await frame(method: AcpMethods.sessionClose);
      if (closeRefused) {
        process.emit({
          "jsonrpc": "2.0",
          "id": close["id"],
          "error": {"code": -32603, "message": "Internal error"},
        });
      }
      await before.close();

      final after = openDatabase();
      addTearDown(after.close);
      final statuses =
          await singlePluginCatalogImportRepository(
                plugin: FakeDerivedBridgePlugin(
                  id: pluginId,
                  launchDirectory: projectPath,
                  allSessions: [
                    listed(id: "deleted"),
                    listed(id: "kept"),
                  ],
                ),
                projectsDao: after.projectsDao,
                sessionDao: after.sessionDao,
                catalogHydrationsDao: after.catalogHydrationsDao,
                filesystemApi: const FilesystemApi(),
              )
              .importCatalog(
                keepsStoredModel: ({required sessionId}) => false,
                pluginId: pluginId,
                control: CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: false),
              )
              .toList();

      expect(statuses.whereType<CatalogImportCompleted>().single.sessionsImported, 1);
      expect(await after.sessionDao.getSessionByBinding(pluginId: pluginId, backendSessionId: "deleted"), isNull);
      expect(await after.sessionDao.getSessionByBinding(pluginId: pluginId, backendSessionId: "kept"), isNotNull);
    });
  }
}
