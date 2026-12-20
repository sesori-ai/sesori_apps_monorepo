import "package:sesori_bridge/src/routing/voice_summary_handler.dart";
import "package:sesori_bridge/src/services/voice_summary_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "routing_test_helpers.dart";

void main() {
  group("VoiceSummaryHandler", () {
    late _Service service;
    late VoiceSummaryHandler handler;

    setUp(() {
      service = _Service();
      handler = VoiceSummaryHandler(voiceSummaryService: service);
    });

    test("handles POST /voice/summary only", () {
      expect(handler.canHandle(makeRequest("POST", "/voice/summary")), isTrue);
      expect(handler.canHandle(makeRequest("GET", "/voice/summary")), isFalse);
    });

    test("answers ready with the summary", () async {
      service.result = () async => (summary: "A chat.", generationMs: 850, fromCache: false);

      final response = await handler.handle(
        request: makeRequest("POST", "/voice/summary"),
        body: const VoiceSummaryRequest(sessionId: "s1"),
      );

      expect(response, const VoiceSummaryResponse.ready(summary: "A chat.", generationMs: 850));
      expect(service.sessionIds, ["s1"]);
    });

    test("answers unavailable for a session without messages", () async {
      service.result = () async => null;

      final response = await handler.handle(
        request: makeRequest("POST", "/voice/summary"),
        body: const VoiceSummaryRequest(sessionId: "s1"),
      );

      expect(response, isA<VoiceSummaryUnavailable>());
    });

    test("answers unavailable when the summary fails", () async {
      service.result = () async => throw StateError("Session s1 is not stored");

      final response = await handler.handle(
        request: makeRequest("POST", "/voice/summary"),
        body: const VoiceSummaryRequest(sessionId: "s1"),
      );

      expect(response, isA<VoiceSummaryUnavailable>());
    });
  });
}

final class _Service() implements VoiceSummaryService {
  final List<String> sessionIds = [];
  Future<VoiceSummary?> Function() result = () async => null;

  @override
  Future<VoiceSummary?> summarize({required String sessionId}) {
    sessionIds.add(sessionId);
    return result();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
