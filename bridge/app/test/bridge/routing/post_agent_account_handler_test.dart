import "package:sesori_bridge/src/routing/post_agent_account_handler.dart";
import "package:sesori_bridge/src/services/sesori_agent_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "routing_test_helpers.dart";

/// Refuses every account switch for [reason].
class _RefusingAgents({required final SesoriAgentRefusal reason}) implements SesoriAgentService {
  @override
  Future<Session?> setAccountForUser({required String agentId, required String? accountId}) async =>
      throw SesoriAgentRefusedException(reason: reason);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group("PostAgentAccountHandler", () {
    const refusals = {
      SesoriAgentRefusal.turnNotStopped: SetAgentAccountRefusalReason.turnNotStopped,
      SesoriAgentRefusal.moveInProgress: SetAgentAccountRefusalReason.moveInProgress,
      SesoriAgentRefusal.processKept: SetAgentAccountRefusalReason.processKept,
    };
    for (final MapEntry(key: refusal, value: reason) in refusals.entries) {
      test("answers a ${refusal.name} refusal with a 409 naming ${reason.name}", () async {
        final handler = PostAgentAccountHandler(agents: _RefusingAgents(reason: refusal));

        final response = await handler
            .handle(
              request: makeRequest("POST", "/agents/seo/account"),
              body: const SetAgentAccountRequest(accountId: "work"),
              pathParams: {"id": "seo"},
            )
            .then<RelayResponse?>((_) => null, onError: (Object error) => error is RelayResponse ? error : null);

        expect(response?.status, 409);
        final body = response?.body;
        expect(body, isNotNull);
        expect(
          SetAgentAccountRefusalResponse.fromJson(jsonDecodeMap(body ?? "{}")).reason,
          reason,
        );
      });
    }
  });
}
