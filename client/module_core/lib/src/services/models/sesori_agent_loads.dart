import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "sesori_pull_request.dart";

part "sesori_agent_loads.freezed.dart";

/// One of an agent's chats: its session, and which of the agent's sessions it
/// is. Each move starts a new session one number higher, so of two chats the
/// higher number is the newer.
typedef SesoriChat = ({String sessionId, int sessionNumber});

/// The chat of the agent or orchestrator [agentId], as the bridge reported it.
typedef SesoriAgentChat = ({String agentId, String sessionId, int sessionNumber});

/// What the bridge says an agent runs on: its chat and that chat's project,
/// harness, model and effort, and added account.
typedef SesoriAiRead = ({
  String sessionId,
  int sessionNumber,
  String projectId,
  String pluginId,
  AgentModel? model,
  String? accountId,
});

/// A profile's agents, and when each one's next scheduled duty fires, in UTC
/// milliseconds by agent id. An agent with no scheduled duty has no entry.
@Freezed()
abstract class SesoriAgentRoster with _$SesoriAgentRoster {
  const factory({
    required List<SesoriAgentSummary> agents,
    required Map<String, int> nextDueAt,

    /// Why Sesori, the profile's orchestrator, can't work right now, if the
    /// bridge knows of anything.
    required SesoriAgentOutage? orchestratorOutage,
  }) = _SesoriAgentRoster;
}

/// One agent's page, or that the profile has no such agent.
@Freezed()
sealed class SesoriAgentPage with _$SesoriAgentPage {
  /// The agent with its work, its wake-ups, the pull requests it watches (or
  /// why they could not load), the duties it owns and its skills.
  const factory found({
    required SesoriAgentSummary agent,

    /// The project its session belongs to, which opens the session.
    required String projectId,

    /// Whether the bridge can set the agent's model from the app.
    required bool canSetModel,

    /// The added accounts it can run on beside the computer's own login, by
    /// harness plugin id, for its harness and the ones in [harnesses]; empty
    /// when the bridge cannot switch its account.
    required Map<String, List<HarnessAccountSummary>> accounts,

    /// The harnesses the agent can move to, its own included; empty from a
    /// bridge that cannot move it.
    required List<SesoriEligibleHarness> harnesses,
    required List<SesoriWorkItem> work,

    /// The wake-ups it set for its session, soonest first.
    required List<SessionWakeUp> wakeUps,
    required ApiResponse<List<SesoriPullRequest>> pullRequests,
    required List<SesoriCalendarDuty> recurring,
    required SesoriAgentSkills skills,
  }) = SesoriAgentPageFound;

  /// The profile has no agent with that id, such as after it was removed.
  const factory missing() = SesoriAgentPageMissing;
}

/// A profile's calendar with the names of its agents that are not retired,
/// which own its duties.
@Freezed()
abstract class SesoriProfileCalendar with _$SesoriProfileCalendar {
  const factory({
    required SesoriCalendar calendar,
    required Map<String, String> agentNames,
  }) = _SesoriProfileCalendar;
}

/// A profile's agents and its skills, grouped by who loads them. A skill
/// whose audience this app does not know is in no group.
@Freezed()
abstract class SesoriProfileSkills with _$SesoriProfileSkills {
  const factory({
    /// Oldest first, without Sesori.
    required List<SesoriAgentSummary> agents,

    /// The skills Sesori and every agent load, newest first.
    required List<SesoriSkill> everyone,

    /// The skills only Sesori loads, newest first.
    required List<SesoriSkill> sesoriOnly,

    /// Each agent's own skills, newest first, by agent id, with an entry for
    /// every agent.
    required Map<String, List<SesoriSkill>> byAgent,
  }) = _SesoriProfileSkills;
}
