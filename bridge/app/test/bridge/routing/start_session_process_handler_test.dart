import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/routing/start_session_process_handler.dart";
import "package:sesori_bridge/src/server/models/left_behind_harness_exception.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_left_behind_processes.dart";
import "../../helpers/test_database.dart";
import "routing_test_helpers.dart";

class _McpPlugin() extends FakeBridgePlugin implements McpManagementPluginApi {
  final List<String> startedSessions = [];
  Object? startSessionProcessError;

  @override
  Future<void> startSessionProcess({required String? accountId, required String sessionId}) async {
    startedSessions.add(sessionId);
    if (startSessionProcessError case final error?) throw error;
  }

  @override
  Future<PluginMcpInventoryResult> getMcpInventory({required PluginMcpScope scope}) => throw UnimplementedError();

  @override
  Future<PluginMcpActionResult> executeMcpServerAction({
    required PluginMcpServerTarget target,
    required PluginMcpServerAction action,
  }) => throw UnimplementedError();
}

void main() {
  group("StartSessionProcessHandler", () {
    late _McpPlugin plugin;
    late StartSessionProcessHandler handler;
    late FakeLeftBehindProcesses leftBehind;

    setUp(() async {
      plugin = _McpPlugin();
      final db = createTestDatabase();
      addTearDown(db.close);
      await recordSessionBinding(
        database: db,
        sessionId: "s-1",
        backendSessionId: "backend-s-1",
        pluginId: plugin.id,
        projectId: "/repo",
        parentSessionId: null,
      );
      leftBehind = FakeLeftBehindProcesses();
      handler = StartSessionProcessHandler(
        sessionPromptService: buildTestSessionPromptService(
          singlePluginSessionRepository(
            plugin: plugin,
            sessionDao: db.sessionDao,
            projectsDao: db.projectsDao,
            unseenCalculator: const SessionUnseenCalculator(),
          ),
          leftBehind: leftBehind,
        ),
      );
    });

    tearDown(() => plugin.close());

    test("canHandle POST /session/process/start and rejects GET", () {
      expect(handler.canHandle(makeRequest("POST", "/session/process/start")), isTrue);
      expect(handler.canHandle(makeRequest("GET", "/session/process/start")), isFalse);
    });

    test("starts the backend session's process and answers started", () async {
      final response = await handler.handle(
        request: makeRequest("POST", "/session/process/start"),
        body: const SessionIdRequest(sessionId: "s-1"),
      );

      expect(response, isA<StartSessionProcessStarted>());
      expect(plugin.startedSessions, ["backend-s-1"]);
    });

    test("answers the plugin's reason when it cannot restore the session", () async {
      plugin.startSessionProcessError = const PluginWorkingDirectoryMissingException(
        operation: "startSessionProcess",
        path: "/gone",
        cause: null,
      );

      final response = await handler.handle(
        request: makeRequest("POST", "/session/process/start"),
        body: const SessionIdRequest(sessionId: "s-1"),
      );

      expect(
        response,
        isA<StartSessionProcessRefused>().having(
          (refused) => refused.message,
          "message",
          "This session's folder no longer exists, so it cannot be continued.",
        ),
      );
    });

    test("starts nothing while the process of an earlier bridge still runs", () async {
      leftBehind.refusal = LeftBehindHarnessException(userFacingReason: "Still running.", ended: Future.value(false));

      final response = await handler.handle(
        request: makeRequest("POST", "/session/process/start"),
        body: const SessionIdRequest(sessionId: "s-1"),
      );

      expect(response, const StartSessionProcessResponse.refused(message: "Still running."));
      expect(plugin.startedSessions, isEmpty);
    });

    test("an unknown session fails as not found", () async {
      await expectLater(
        () => handler.handle(
          request: makeRequest("POST", "/session/process/start"),
          body: const SessionIdRequest(sessionId: "missing"),
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 404)),
      );
      expect(plugin.startedSessions, isEmpty);
    });
  });
}
