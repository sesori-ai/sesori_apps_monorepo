import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

void main() {
  group("AgentAccountSwitchOutcome.ofError", () {
    AgentAccountSwitchOutcome of({required int code, required String? body}) => AgentAccountSwitchOutcome.ofError(
      error: ApiError.nonSuccessCode(errorCode: code, rawErrorString: body),
    );

    test("maps each refusal reason of a 409 to its own outcome", () {
      expect(of(code: 409, body: '{"reason":"turnNotStopped"}'), AgentAccountSwitchOutcome.turnNotStopped);
      expect(of(code: 409, body: '{"reason":"moveInProgress"}'), AgentAccountSwitchOutcome.moveInProgress);
      expect(of(code: 409, body: '{"reason":"processKept"}'), AgentAccountSwitchOutcome.processKept);
    });

    test("an unknown reason or an unreadable 409 is still a refusal", () {
      expect(of(code: 409, body: '{"reason":"somethingNew"}'), AgentAccountSwitchOutcome.refused);
      expect(of(code: 409, body: "the agent is moving already"), AgentAccountSwitchOutcome.refused);
      expect(of(code: 409, body: null), AgentAccountSwitchOutcome.refused);
    });

    test("a 404 is a missing agent or account, anything else a failure", () {
      expect(of(code: 404, body: "agent not found"), AgentAccountSwitchOutcome.notFound);
      expect(of(code: 500, body: null), AgentAccountSwitchOutcome.failed);
    });
  });
}
