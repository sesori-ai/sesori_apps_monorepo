import "package:sesori_shared/sesori_shared.dart";

/// How the bridge answered a switch of an agent's or the orchestrator's
/// harness account.
sealed class const AgentAccountSwitch();

/// The switch went through; [session] is the agent's session as it is now.
final class const AgentAccountSwitched({required final Session session}) extends AgentAccountSwitch;

/// The switch did not go through, for [outcome].
final class const AgentAccountSwitchNotDone({required final AgentAccountSwitchOutcome outcome})
    extends AgentAccountSwitch;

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
  failed,
}
