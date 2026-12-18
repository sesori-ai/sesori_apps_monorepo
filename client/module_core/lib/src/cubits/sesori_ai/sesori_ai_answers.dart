import "package:sesori_shared/sesori_shared.dart";

import "../../repositories/models/agent_account_switch.dart";
import "../../repositories/models/agent_harness_switch_outcome.dart";

/// Why the AI sheet turned a tap down; the sheet says it.
enum SesoriAiRefusal() {
  /// A switch to another harness still awaits the computer.
  switching,

  /// The picked harness's models still load, and a switch takes its model
  /// and effort from them.
  loadingModels,

  /// The harness cannot start now.
  harnessUnavailable,

  /// The computer's Sesori cannot switch harnesses.
  olderBridge,
}

/// What a model pick in the AI sheet did.
sealed class const SesoriAiModelPick();

final class const SesoriAiModelRefused({required final SesoriAiRefusal refusal}) extends SesoriAiModelPick;

/// [model] is now selected. [saved] completes with whether the computer
/// took it, and is null when the pick waits for a switch.
final class const SesoriAiModelPicked({
  required final AgentModel model,
  required final Future<bool>? saved,
}) extends SesoriAiModelPick;

/// What an account pick in the AI sheet did.
sealed class const SesoriAiAccountPick();

final class const SesoriAiAccountRefused({required final SesoriAiRefusal refusal}) extends SesoriAiAccountPick;

/// Kept for the switch, the account already picked, or replaced by a newer
/// pick before its write answered: nothing to say.
final class const SesoriAiAccountKept() extends SesoriAiAccountPick;

/// The write of the newest account pick: [accountId] is the account it tried.
final class const SesoriAiAccountApplied({
  required final String? accountId,
  required final AgentAccountSwitchOutcome outcome,
}) extends SesoriAiAccountPick;

/// What the AI sheet's switch did.
sealed class const SesoriAiSwitch();

final class const SesoriAiSwitchRefused({required final SesoriAiRefusal refusal}) extends SesoriAiSwitch;

final class const SesoriAiSwitchEnded({required final AgentHarnessSwitchOutcome outcome}) extends SesoriAiSwitch;
