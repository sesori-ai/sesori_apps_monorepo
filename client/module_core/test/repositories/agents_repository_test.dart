import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/agents_api.dart";
import "package:sesori_dart_core/src/repositories/agents_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  late MockRelayHttpApiClient client;
  late AgentsRepository repository;
  setUp(() {
    client = MockRelayHttpApiClient();
    repository = AgentsRepository(api: AgentsApi(client: client));
  });

  void reply({required ApiError error}) {
    when(
      () => client.post<SesoriAgentSummary>(
        any(),
        fromJson: any(named: "fromJson"),
        body: any(named: "body"),
      ),
    ).thenAnswer((_) async => ApiResponse.error(error));
  }

  test("a bridge without the pause routes is told apart from a missing agent", () async {
    for (final error in [
      ApiError.nonSuccessCode(errorCode: 405, rawErrorString: null),
      ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "no handler found for POST /agents/seo/pause"),
    ]) {
      reply(error: error);
      await expectLater(
        repository.setPaused(agentId: "seo", paused: true),
        throwsA(isA<SesoriAgentPauseUnavailableException>().having((e) => e.innerError, "cause", same(error))),
      );
    }

    final missing = ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "agent not found");
    reply(error: missing);
    expect(await repository.setPaused(agentId: "seo", paused: false), ApiResponse<SesoriAgentSummary>.error(missing));
    verify(
      () => client.post<SesoriAgentSummary>("/agents/seo/resume", fromJson: any(named: "fromJson"), body: null),
    ).called(1);
  });
}
