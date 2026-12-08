import "package:sesori_bridge/src/routing/stop_background_command_handler.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "routing_test_helpers.dart";

void main() {
  group("StopBackgroundCommandHandler", () {
    late FakeBridgePlugin plugin;
    late FakeSessionRepository repository;
    late StopBackgroundCommandHandler handler;

    setUp(() {
      plugin = FakeBridgePlugin();
      repository = FakeSessionRepository(plugin: plugin);
      handler = StopBackgroundCommandHandler(sessionRepository: repository);
    });

    tearDown(() => plugin.close());

    Future<StopBackgroundCommandResponse> stop({required String sessionId, required String commandId}) =>
        handler.handle(
          request: makeRequest("POST", "/session/background-command/stop"),
          body: StopBackgroundCommandRequest(sessionId: sessionId, commandId: commandId),
        );

    test("canHandle POST /session/background-command/stop", () {
      expect(handler.canHandle(makeRequest("POST", "/session/background-command/stop")), isTrue);
    });

    test("stops the named command and answers the repository's response", () async {
      expect(await stop(sessionId: "s1", commandId: "task-1"), const StopBackgroundCommandResponse.stopped());
      expect(repository.stoppedBackgroundCommands, [(sessionId: "s1", commandId: "task-1")]);

      repository.stopBackgroundCommandResponse = const StopBackgroundCommandResponse.refused(reason: "No.");
      expect(
        await stop(sessionId: "s1", commandId: "task-1"),
        const StopBackgroundCommandResponse.refused(reason: "No."),
      );
    });

    test("rejects an empty session or command id with 400", () async {
      for (final (sessionId, commandId) in const [("", "task-1"), ("s1", "")]) {
        await expectLater(
          stop(sessionId: sessionId, commandId: commandId),
          throwsA(isA<RelayResponse>().having((response) => response.status, "status", 400)),
        );
      }
      expect(repository.stoppedBackgroundCommands, isEmpty);
    });
  });
}
