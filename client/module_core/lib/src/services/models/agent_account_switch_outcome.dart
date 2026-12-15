import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../logging/logging.dart";

/// How a switch of an agent's or the orchestrator's harness account went.
enum AgentAccountSwitchOutcome() {
  done,

  /// An earlier switch is still in flight, so this one was not sent.
  busy,

  /// The bridge knows no such agent, or its harness no longer has the account.
  notFound,

  /// The agent's running turn did not stop.
  turnNotStopped,

  /// The agent is moving to another harness or account already.
  moveInProgress,

  /// The harness still holds the agent's process.
  processKept,

  /// The bridge refused for a reason this app does not know.
  refused,
  failed;

  /// What the bridge's answer [error] to a switch means.
  static AgentAccountSwitchOutcome ofError({required ApiError error}) => switch (error) {
    NonSuccessCodeError(errorCode: 404) => notFound,
    NonSuccessCodeError(errorCode: 409, :final rawErrorString) => _ofRefusal(body: rawErrorString),
    _ => failed,
  };

  static AgentAccountSwitchOutcome _ofRefusal({required String? body}) {
    if (body == null) return refused;
    try {
      return switch (SetAgentAccountRefusalResponse.fromJson(jsonDecodeMap(body)).reason) {
        SetAgentAccountRefusalReason.turnNotStopped => turnNotStopped,
        SetAgentAccountRefusalReason.moveInProgress => moveInProgress,
        SetAgentAccountRefusalReason.processKept => processKept,
        SetAgentAccountRefusalReason.unknown => refused,
      };
    } on Object catch (error, stackTrace) {
      logw("Could not read the bridge's account switch refusal", error, stackTrace);
      return refused;
    }
  }
}
