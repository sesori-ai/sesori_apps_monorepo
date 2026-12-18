import "package:sesori_shared/sesori_shared.dart";

/// How the bridge answered a move of an agent or the orchestrator to another
/// harness.
sealed class const AgentHarnessSwitch();

/// The move went through; [agent] is the agent as it is now, on its new
/// session.
final class const AgentHarnessSwitched({required final SesoriAgentSummary agent}) extends AgentHarnessSwitch;

/// The move did not go through, for [outcome].
final class const AgentHarnessSwitchNotDone({required final AgentHarnessSwitchOutcome outcome})
    extends AgentHarnessSwitch;

/// How a move of an agent or the orchestrator to another harness went.
enum AgentHarnessSwitchOutcome() {
  done,

  /// The bridge knows no such agent, or the harness no longer has the account.
  notFound,

  /// Its running turn did not stop, or it is moving already.
  refused,

  /// The harness cannot run it now, or does not offer the model or effort.
  unavailable,
  failed,
}
