import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockVoiceSummaryApi() extends Mock implements VoiceSummaryApi;

void main() {
  late _MockVoiceSummaryApi api;
  late VoiceSummaryRepository repository;

  setUp(() {
    api = _MockVoiceSummaryApi();
    repository = VoiceSummaryRepository(api: api);
  });

  test("passes the bridge's summary through", () async {
    when(() => api.summarize(sessionId: "orchestrator")).thenAnswer(
      (_) async => ApiResponse.success(const VoiceSummaryResponse.ready(summary: "We shipped.", generationMs: 900)),
    );

    expect(
      await repository.summarize(sessionId: "orchestrator"),
      const VoiceSummaryResponse.ready(summary: "We shipped.", generationMs: 900),
    );
  });

  test("an older bridge without the route, or any failure, counts as unavailable", () async {
    when(() => api.summarize(sessionId: "orchestrator")).thenAnswer(
      (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null)),
    );
    expect(await repository.summarize(sessionId: "orchestrator"), const VoiceSummaryResponse.unavailable());

    when(() => api.summarize(sessionId: "orchestrator")).thenThrow(StateError("relay gone"));
    expect(await repository.summarize(sessionId: "orchestrator"), const VoiceSummaryResponse.unavailable());
  });
}
