import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../services/models/sesori_agent_activity.dart";
import "../../services/models/sesori_pull_request.dart";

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

    /// The model and effort its next turn runs on, or null when its session
    /// has none stored yet.
    required AgentModel? model,

    /// Whether the bridge can set [model] from the app.
    required bool canSetModel,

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
