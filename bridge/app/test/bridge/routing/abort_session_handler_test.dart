import "package:sesori_bridge/src/models/session_stop_source.dart";
import "package:sesori_bridge/src/routing/abort_session_handler.dart";
import "package:sesori_bridge/src/services/session_abort_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_waiting_prompts.dart";
import "../../helpers/log_capture.dart";
import "../../helpers/session_continuation_test_support.dart";
import "routing_test_helpers.dart";

void main() {
  group("AbortSessionHandler", () {
    late FakeBridgePlugin plugin;
    late AbortSessionHandler handler;
    late SessionAbortService sessionAbortService;

    setUp(() {
      plugin = FakeBridgePlugin();
      final repository = FakeSessionRepository(plugin: plugin);
      final dispatcher = SessionOperationDispatcher(sessionRepository: repository);
      addTearDown(dispatcher.dispose);
      sessionAbortService = SessionAbortService(
        waitingPrompts: createTestWaitingPromptService(sessions: repository),
        continuations: const EmptySessionContinuations(),
        mutations: const UnusedContinuationMutations(),
        views: const PassThroughSessionViews(),
        sessionRepository: repository,
        dispatcher: dispatcher,
      );
      handler = AbortSessionHandler(sessionAbortService: sessionAbortService);
    });

    tearDown(() async {
      await sessionAbortService.dispose();
      await plugin.close();
    });

    test("canHandle POST /session/abort", () {
      expect(handler.canHandle(makeRequest("POST", "/session/abort")), isTrue);
    });

    test("extracts sessionId and atomic-stop opt-in from request body", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/abort"),
        body: const AbortSessionRequest(sessionId: "s1", useAtomicStop: true),
      );

      expect(plugin.lastAbortSessionId, equals("s1"));
      expect(plugin.lastAbortUseAtomicStop, isTrue);
    });

    test("logs a client stop and an agent-operation stop under different sources", () async {
      final output = captureLogOutput();

      await handler.handle(
        request: makeRequest("POST", "/session/abort"),
        body: const AbortSessionRequest(sessionId: "s1", useAtomicStop: true),
      );
      await sessionAbortService.abortSession(
        sessionId: "s2",
        subAgents: SessionAbortSubAgentPolicy.stop,
        useAtomicStop: true,
        source: SessionStopSource.agentPause,
      );

      expect(output.text, contains("Stopping session s1 (source: clientRequest)"));
      expect(output.text, contains("Stopping session s2 (source: agentPause)"));
    });

    test("returns typed 409 when plugin performs no stop", () async {
      for (final (pluginReason, sharedReason) in const [
        (PluginAbortRefusalReason.subAgentStopUnsupported, SessionAbortRefusalReason.subAgentStopUnsupported),
        (PluginAbortRefusalReason.turnStopUnconfirmed, SessionAbortRefusalReason.turnStopUnconfirmed),
      ]) {
        plugin.abortResult = PluginAbortNotPerformed(reason: pluginReason);

        try {
          await handler.handle(
            request: makeRequest("POST", "/session/abort"),
            body: const AbortSessionRequest(sessionId: "s1", useAtomicStop: true),
          );
          fail("expected typed refusal");
        } on RelayResponse catch (response) {
          expect(response.status, 409);
          expect(
            SessionAbortRefusal.fromJson(jsonDecodeMap(response.body ?? fail("missing body"))),
            SessionAbortNotPerformedRefusal(reason: sharedReason),
          );
        }
      }
    });

    test("returns the plugin descendant-handling acknowledgment", () async {
      plugin.abortResult = const PluginAbortAccepted(workKept: false, subAgentsHandled: true);
      final response = await handler.handle(
        request: makeRequest("POST", "/session/abort"),
        body: const AbortSessionRequest(sessionId: "s1", useAtomicStop: true),
      );

      expect(response, equals(const SessionAbortResponse(subAgentsHandled: true)));
    });
  });
}
