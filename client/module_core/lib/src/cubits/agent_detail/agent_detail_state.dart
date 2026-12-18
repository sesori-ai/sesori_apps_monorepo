import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../services/models/sesori_agent_activity.dart";
import "../../services/models/sesori_pull_request.dart";
import "../../services/sesori_ai_write_service.dart";

part "agent_detail_state.freezed.dart";

/// One of the open profile's agents: its work and what it knows.
@Freezed()
sealed class AgentDetailState with _$AgentDetailState {
  const factory loading() = AgentDetailLoading;

  /// The first load failed; a page already shown stays through later
  /// failures.
  const factory loadFailed() = AgentDetailLoadFailed;

  /// The agent is not one of the open profile's, such as after another
  /// profile opened.
  const factory missing() = AgentDetailMissing;

  const factory loaded({
    required SesoriAgentSummary agent,

    /// The project its session belongs to, which opens the session.
    required String projectId,

    /// What it runs on, as [SesoriAiWriteService] holds it; null until that
    /// is read.
    required SesoriAiCurrent? ai,

    /// The added account of [ai] as the harness snapshots list it; null on
    /// the computer's own login and until they list it.
    required HarnessAccountSummary? account,

    /// Whether the bridge can set the model from the app.
    required bool canSetModel,

    /// The added accounts it can run on beside the computer's own login, by
    /// harness plugin id, for its harness and the ones in [harnesses]; empty
    /// when the bridge cannot switch its account.
    required Map<String, List<HarnessAccountSummary>> accounts,

    /// The harnesses the agent can move to, its own included; empty from a
    /// bridge that cannot move it.
    required List<SesoriEligibleHarness> harnesses,
    required SesoriAgentActivity activity,

    /// Its open work items, oldest first.
    required List<SesoriWorkItem> openItems,

    /// Its items that wait on something, oldest first.
    required List<SesoriWorkItem> blockedItems,

    /// Its recently completed items, newest first.
    required List<SesoriWorkItem> doneItems,

    /// The wake-ups it set for its session, soonest first.
    required List<SessionWakeUp> wakeUps,

    /// The pull requests it watches, merged ones included.
    required List<SesoriPullRequest> pullRequests,

    /// The duties that add items to its list, oldest first.
    required List<SesoriCalendarDuty> recurring,
    required SesoriAgentSkills skills,

    /// The worktrees it made with `create_worktree`, oldest first, each with
    /// what the bridge's cleanup would do with it. Empty until they load,
    /// after the page first shows.
    required List<SesoriAgentWorktree> worktrees,
  }) = AgentDetailLoaded;
}

/// How a pull to refresh of an agent's page went, for the page to say what
/// did not refresh while the last one kept showing.
enum AgentDetailRefresh() {
  refreshed,

  /// The page could not load again.
  failed,

  /// The page loaded again, but its pull requests did not.
  pullRequestsFailed,
}

/// How a Pause or Resume tap went.
enum AgentPauseOutcome() {
  done,
  failed,

  /// The connected bridge cannot pause an agent from the app.
  olderBridge,
}

/// What an AI chip tap opens.
sealed class const AgentAiOpen();

/// The AI sheet, on what the agent runs on now ([shown]). [writes] is the
/// agent's write queue; [loadModels] lists a harness's models in the agent's
/// project, apart from the page.
final class const AgentAiOpenSheet({
  required final SesoriAiShown shown,
  required final SesoriAiWrites writes,
  required final Future<List<ProviderInfo>?> Function({required String pluginId}) loadModels,
}) extends AgentAiOpen;

/// What the agent runs on could not be read.
final class const AgentAiOpenFailed() extends AgentAiOpen;

/// Nothing: an earlier tap's sheet opens or is open, or the page closed.
final class const AgentAiOpenNothing() extends AgentAiOpen;

/// How a Remove tap on one of the agent's worktrees went.
sealed class const AgentWorktreeRemoveOutcome();

/// The bridge answered with what it did: removed the worktree, forgot it
/// because its folder was gone, or kept it for the reason [verdict] names.
final class const AgentWorktreeRemoveAnswered({required final SesoriAgentWorktreeVerdict verdict})
    extends AgentWorktreeRemoveOutcome;

/// The bridge could not be asked, or no longer tracks the worktree.
final class const AgentWorktreeRemoveFailed() extends AgentWorktreeRemoveOutcome;
