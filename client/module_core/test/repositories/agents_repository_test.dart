import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/agents_api.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/repositories/agents_repository.dart";
import "package:sesori_dart_core/src/repositories/models/agent_account_switch.dart";
import "package:sesori_dart_core/src/repositories/models/agent_harness_switch.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../cubits/agents/sesori_agents_fixtures.dart";
import "../helpers/test_helpers.dart";

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  setUpAll(() => registerFallbackValue(Duration.zero));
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
        computer: any(named: "computer"),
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
        repository.setPaused(
          computer: const OnlyComputer(bridgeId: "bridge-a"),
          agentId: "seo",
          paused: true,
        ),
        throwsA(isA<SesoriAgentPauseUnavailableException>().having((e) => e.innerError, "cause", same(error))),
      );
    }

    final missing = ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "agent not found");
    reply(error: missing);
    expect(
      await repository.setPaused(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        agentId: "seo",
        paused: false,
      ),
      ApiResponse<SesoriAgentSummary>.error(missing),
    );
    verify(
      () => client.post<SesoriAgentSummary>(
        "/agents/seo/resume",
        fromJson: any(named: "fromJson"),
        body: null,
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  group("setAccount", () {
    Future<AgentAccountSwitch> answer({required int code, required String? body}) {
      when(
        () => client.post<Session>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: code, rawErrorString: body)));
      return repository.setAccount(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        agentId: "seo",
        accountId: "work",
      );
    }

    Matcher notDone(AgentAccountSwitchOutcome outcome) =>
        isA<AgentAccountSwitchNotDone>().having((result) => result.outcome, "outcome", outcome);

    test("maps each refusal reason of a 409 to its own outcome", () async {
      expect(
        await answer(code: 409, body: '{"reason":"turnNotStopped"}'),
        notDone(AgentAccountSwitchOutcome.turnNotStopped),
      );
      expect(
        await answer(code: 409, body: '{"reason":"moveInProgress"}'),
        notDone(AgentAccountSwitchOutcome.moveInProgress),
      );
      expect(await answer(code: 409, body: '{"reason":"processKept"}'), notDone(AgentAccountSwitchOutcome.processKept));
    });

    test("an unknown reason or an unreadable 409 is still a refusal", () async {
      expect(await answer(code: 409, body: '{"reason":"somethingNew"}'), notDone(AgentAccountSwitchOutcome.refused));
      expect(await answer(code: 409, body: "the agent is moving already"), notDone(AgentAccountSwitchOutcome.refused));
      expect(await answer(code: 409, body: null), notDone(AgentAccountSwitchOutcome.refused));
    });

    test("a 404 is a missing agent or account, anything else a failure", () async {
      expect(await answer(code: 404, body: "agent not found"), notDone(AgentAccountSwitchOutcome.notFound));
      expect(await answer(code: 500, body: null), notDone(AgentAccountSwitchOutcome.failed));
    });

    test("a switch answers with the session as it is now", () async {
      final session = testSession(id: "seo-session").copyWith(accountId: "work");
      when(
        () => client.post<Session>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(session));

      expect(
        await repository.setAccount(
          computer: const OnlyComputer(bridgeId: "bridge-a"),
          agentId: "seo",
          accountId: "work",
        ),
        isA<AgentAccountSwitched>().having((result) => result.session, "session", session),
      );
      verify(
        () => client.post<Session>(
          "/agents/seo/account",
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });
  });

  group("setHarness", () {
    void stub({required ApiResponse<SesoriAgentSummary> response}) {
      when(
        () => client.post<SesoriAgentSummary>(
          any(),
          fromJson: any(named: "fromJson"),
          body: any(named: "body"),
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => response);
    }

    Future<AgentHarnessSwitch> move() => repository.setHarness(
      computer: const OnlyComputer(bridgeId: "bridge-a"),
      agentId: "seo",
      pluginId: "claude",
      model: null,
      accountId: "work",
    );

    Matcher notDone(AgentHarnessSwitchOutcome outcome) =>
        isA<AgentHarnessSwitchNotDone>().having((result) => result.outcome, "outcome", outcome);

    test("sends the account and answers with the agent on its new session", () async {
      final moved = agentSummary(id: "seo", pause: null).copyWith(sessionId: "seo-moved");
      stub(response: ApiResponse.success(moved));

      expect(await move(), isA<AgentHarnessSwitched>().having((result) => result.agent, "agent", moved));
      verify(
        () => client.post<SesoriAgentSummary>(
          "/agents/seo/harness",
          fromJson: any(named: "fromJson"),
          body: const SetAgentHarnessRequest(pluginId: "claude", model: null, accountId: "work"),
          timeout: any(named: "timeout"),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("maps the bridge's refusals: 404 missing, 409 refused, 400 unavailable, else failed", () async {
      for (final (code, outcome) in [
        (404, AgentHarnessSwitchOutcome.notFound),
        (409, AgentHarnessSwitchOutcome.refused),
        (400, AgentHarnessSwitchOutcome.unavailable),
        (500, AgentHarnessSwitchOutcome.failed),
      ]) {
        stub(response: ApiResponse.error(ApiError.nonSuccessCode(errorCode: code, rawErrorString: null)));
        expect(await move(), notDone(outcome), reason: "$code");
      }
      stub(response: ApiResponse.error(GenericError()));
      expect(await move(), notDone(AgentHarnessSwitchOutcome.failed));
    });
  });
}
