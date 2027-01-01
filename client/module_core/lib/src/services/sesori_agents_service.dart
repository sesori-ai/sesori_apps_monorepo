import "dart:async";

import "package:collection/collection.dart";
import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/session_options/session_options_request_mode.dart";
import "../logging/logging.dart";
import "../repositories/agents_repository.dart";
import "../repositories/calendar_repository.dart";
import "../repositories/models/agent_account_switch.dart";
import "../repositories/models/agent_harness_switch.dart";
import "../repositories/models/plugin_management_result.dart";
import "../repositories/models/session_options_repository_result.dart";
import "../repositories/pull_request_watch_repository.dart";
import "../repositories/session_repository.dart";
import "models/sesori_agent_loads.dart";
import "models/sesori_chat_match.dart";
import "models/sesori_computer_state.dart";
import "models/sesori_pull_request.dart";
import "plugin_management_service.dart";
import "sesori_profile_service.dart";

/// Joins a profile's agents with its calendar for the agents list, an
/// agent's page and the calendar, with its watched pull requests for its PRs
/// and an agent's page, with an agent's session for its wake-ups, and with its
/// skills for Settings, and with its harness's added accounts for an account
/// switch.
@lazySingleton
class SesoriAgentsService({
  required final AgentsRepository _agentsRepository,
  required final CalendarRepository _calendarRepository,
  required final PullRequestWatchRepository _pullRequestWatchRepository,
  required final SessionRepository _sessionRepository,
  required final PluginManagementService _pluginManagementService,
  required final SesoriProfileService _profileService,
  required final ConnectionService _connectionService,
}) {
  /// Every agent this service loads or moves, as the bridge reported it.
  final StreamController<List<SesoriAgentSummary>> _reported = StreamController.broadcast();

  /// The name of every agent reported in this run, by agent id.
  final Map<String, String> _agentNames = {};

  /// The chat of every agent and orchestrator, each time the bridge reports
  /// one: in a roster, an agent list, a move or pause result, or a Sesori
  /// profile. Reports come in any order; [SesoriAgentChat.sessionNumber]
  /// tells the newer chat.
  Stream<SesoriAgentChat> get agentChats => Rx.merge([
    _reported.stream.expand(
      (agents) => [
        for (final agent in agents) (agentId: agent.id, sessionId: agent.sessionId, sessionNumber: agent.sessionNumber),
      ],
    ),
    _profileService.computer.expand(
      (computer) => switch (computer) {
        SesoriComputerReady(:final sesori) => [
          for (final profile in sesori.profiles)
            if (profile.orchestrator case final orchestrator?)
              (
                agentId: orchestrator.agentId,
                sessionId: orchestrator.sessionId,
                sessionNumber: orchestrator.sessionNumber,
              ),
        ],
        SesoriComputerPending() ||
        SesoriComputerBridgeOutdated() ||
        SesoriComputerLoadFailed() ||
        SesoriComputerNotSetUp() => const <SesoriAgentChat>[],
      },
    ),
  ]);

  /// The names of the harnesses, profiles and agents loaded so far, each once.
  Set<String> get knownNames => {
    ...switch (_profileService.computer.value) {
      SesoriComputerReady(:final sesori) => [
        for (final harness in sesori.eligibleHarnesses) harness.name,
        for (final profile in sesori.profiles) profile.name,
      ],
      SesoriComputerNotSetUp(:final eligibleHarnesses) => [for (final harness in eligibleHarnesses) harness.name],
      SesoriComputerPending() || SesoriComputerBridgeOutdated() || SesoriComputerLoadFailed() => const <String>[],
    },
    ..._agentNames.values,
  };

  void _report({required List<SesoriAgentSummary> agents}) {
    for (final agent in agents) {
      _agentNames[agent.id] = agent.name;
    }
    _reported.add(agents);
  }

  @disposeMethod
  Future<void> dispose() => _reported.close();

  Future<ApiResponse<List<SesoriAgentSummary>>> _listAgents({required String profileId}) async {
    final response = await _agentsRepository.listAgents(profileId: profileId);
    if (response case SuccessResponse(data: final agents)) _report(agents: agents);
    return response;
  }

  Future<ApiResponse<SesoriAgentList>> _loadAgentList({required String profileId}) async {
    final response = await _agentsRepository.loadAgentList(profileId: profileId);
    if (response case SuccessResponse(data: SesoriAgentList(:final agents))) _report(agents: agents);
    return response;
  }

  /// [profileId]'s agents with their next scheduled fires. Without the
  /// calendar the agents still load, only without next fires.
  Future<ApiResponse<SesoriAgentRoster>> loadRoster({required String profileId}) async {
    final (list, calendar) = await (
      _loadAgentList(profileId: profileId),
      _calendarRepository.loadCalendar(profileId: profileId),
    ).wait;
    var nextDueAt = const <String, int>{};
    switch (calendar) {
      case SuccessResponse(:final data):
        nextDueAt = _nextScheduledFires(calendar: data);
      case ErrorResponse(:final error):
        logw("Could not load the calendar of Sesori profile $profileId for its agents", error);
    }
    return switch (list) {
      SuccessResponse(data: SesoriAgentList(:final agents, :final orchestratorOutage)) => ApiResponse.success(
        SesoriAgentRoster(agents: agents, nextDueAt: nextDueAt, orchestratorOutage: orchestratorOutage),
      ),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }

  /// The first of [profileIds] whose roster holds [agentId], or null when none
  /// does or a roster failed to load before one answered with it.
  Future<String?> profileOfAgent({required String agentId, required List<String> profileIds}) async {
    for (final profileId in profileIds) {
      switch (await _listAgents(profileId: profileId)) {
        case SuccessResponse(:final data) when data.any((agent) => agent.id == agentId):
          return profileId;
        case SuccessResponse():
          continue;
        case ErrorResponse(:final error):
          logw("Could not load the agents of Sesori profile $profileId to find agent $agentId", error);
          return null;
      }
    }
    return null;
  }

  /// [profileId]'s agents and every one of its skills, grouped by who loads
  /// them.
  Future<ApiResponse<SesoriProfileSkills>> loadProfileSkills({required String profileId}) async {
    final (agents, skills) = await (
      _listAgents(profileId: profileId),
      _agentsRepository.listProfileSkills(profileId: profileId),
    ).wait;
    return switch ((agents, skills)) {
      (SuccessResponse(data: final agents), SuccessResponse(data: final skills)) => ApiResponse.success(
        _groupedSkills(agents: agents, skills: skills),
      ),
      (ErrorResponse(:final error), _) || (_, ErrorResponse(:final error)) => ApiResponse.error(error),
    };
  }

  /// [agentId]'s page in [profileId]. An agent missing from the roster is
  /// missing even when its other loads fail, since those answer 404 for it.
  /// Without its pull requests the page still loads, carrying why they failed.
  /// The added account [accountId] of harness [pluginId], following the
  /// harness snapshots: null until they list it, and on the computer's own login.
  Stream<HarnessAccountSummary?> account({required String pluginId, required String? accountId}) =>
      _pluginManagementService.snapshots
          .map((snapshot) => snapshot.account(pluginId: pluginId, accountId: accountId))
          .distinct();

  Future<ApiResponse<SesoriAgentPage>> loadAgentPage({
    required OnlyComputer computer,
    required String profileId,
    required String agentId,
  }) async {
    final agentsLoad = _loadAgentList(profileId: profileId);
    final (list, session, work, skills, calendar, watches, accounts) = await (
      agentsLoad,
      // The agent's wake-ups and model are on its session, which the roster names.
      agentsLoad.then(
        (list) async => switch (list) {
          SuccessResponse(data: final list) => switch (list.agents.where((agent) => agent.id == agentId).firstOrNull) {
            final agent? => await _sessionRepository.getSession(sessionId: agent.sessionId),
            null => null,
          },
          ErrorResponse(:final error) => ApiResponse<Session>.error(error),
        },
      ),
      _agentsRepository.loadWork(computer: computer, agentId: agentId),
      _agentsRepository.loadSkills(computer: computer, agentId: agentId),
      _calendarRepository.loadCalendar(profileId: profileId),
      _pullRequestWatchRepository.listProfileWatches(profileId: profileId),
      agentsLoad.then(
        (list) async => switch (list) {
          SuccessResponse(data: SesoriAgentList(:final agents, :final harnesses, supportsSetAccount: true)) =>
            switch (agents.where((agent) => agent.id == agentId).firstOrNull) {
              final agent? => await switchableAccounts(
                pluginIds: {agent.pluginId, for (final harness in harnesses) harness.pluginId},
              ),
              null => const <String, List<HarnessAccountSummary>>{},
            },
          SuccessResponse() || ErrorResponse() => const <String, List<HarnessAccountSummary>>{},
        },
      ),
    ).wait;
    if (list case SuccessResponse(data: final list) when !list.agents.any((agent) => agent.id == agentId)) {
      return ApiResponse.success(const SesoriAgentPage.missing());
    }
    return switch ((list, session, work, skills, calendar)) {
      (
        SuccessResponse(data: SesoriAgentList(:final agents, :final supportsSetModel, :final harnesses)),
        SuccessResponse(data: final session),
        SuccessResponse(data: final work),
        SuccessResponse(data: final skills),
        SuccessResponse(data: final calendar),
      ) =>
        ApiResponse.success(
          SesoriAgentPage.found(
            agent: agents.firstWhere((agent) => agent.id == agentId),
            pullRequests: switch (watches) {
              SuccessResponse(data: final watches) => ApiResponse.success([
                for (final pullRequest in _ownedPullRequests(watches: watches, agents: agents))
                  if (pullRequest.owner case SesoriPullRequestOwnerAgent(agentId: final owner) when owner == agentId)
                    pullRequest,
              ]),
              ErrorResponse(:final error) => ApiResponse.error(error),
            },
            projectId: session.projectID,
            canSetModel: supportsSetModel,
            accounts: accounts,
            harnesses: harnesses,
            work: work,
            wakeUps: session.wakeUps,
            recurring: [
              for (final duty in calendar.duties)
                if (duty.ownerAgentId == agentId) duty,
            ],
            skills: skills,
          ),
        ),
      (ErrorResponse(:final error), _, _, _, _) ||
      (_, ErrorResponse(:final error), _, _, _) ||
      (_, _, ErrorResponse(:final error), _, _) ||
      (_, _, _, ErrorResponse(:final error), _) ||
      (_, _, _, _, ErrorResponse(:final error)) => ApiResponse.error(error),
      // Only a roster without the agent reads no session.
      (_, null, _, _, _) => ApiResponse.success(const SesoriAgentPage.missing()),
    };
  }

  /// What the open profile's agent or orchestrator [agentId] runs on: its
  /// chat, harness, model and account, read from its chat [known], or the
  /// one its roster or profile names when that is null; null when that
  /// cannot be read.
  Future<SesoriAiRead?> loadAi({required String agentId, required SesoriChat? known}) async =>
      switch (known ?? await _chatOf(agentId: agentId)) {
        final chat? => await _aiIn(agentId: agentId, chat: chat),
        null => null,
      };

  /// The chat of the open profile's agent or orchestrator [agentId], as its
  /// roster or profile names it now.
  Future<SesoriChat?> _chatOf({required String agentId}) async {
    final profile = switch (_profileService.computer.value) {
      SesoriComputerReady(:final openProfile) => openProfile,
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => null,
    };
    if (profile == null) return null;
    // The roster leaves the orchestrator out; its profile names its chat.
    if (profile.orchestrator
        case SesoriOrchestratorSummary(
          agentId: final id,
          :final sessionId,
          :final sessionNumber,
        )
        when id == agentId) {
      return (sessionId: sessionId, sessionNumber: sessionNumber);
    }
    return switch (await _loadAgentList(profileId: profile.id)) {
      SuccessResponse(data: final list) => switch (list.agents.where((agent) => agent.id == agentId).firstOrNull) {
        final agent? => (sessionId: agent.sessionId, sessionNumber: agent.sessionNumber),
        null => null,
      },
      ErrorResponse(:final error) => () {
        logw("Could not read what Sesori's agent $agentId runs on", error);
        return null;
      }(),
    };
  }

  Future<SesoriAiRead?> _aiIn({required String agentId, required SesoriChat chat}) async {
    switch (await _sessionRepository.getSession(sessionId: chat.sessionId)) {
      case SuccessResponse(data: final session):
        return (
          sessionId: session.id,
          sessionNumber: chat.sessionNumber,
          projectId: session.projectID,
          pluginId: session.pluginId,
          model: session.promptDefaults?.model,
          accountId: session.accountId,
        );
      case ErrorResponse(:final error):
        logw("Could not read the session of Sesori's agent $agentId", error);
        return null;
    }
  }

  /// Pauses [agentId] for the user or resumes it; see
  /// [AgentsRepository.setPaused].
  Future<ApiResponse<SesoriAgentSummary>> setPaused({
    required OnlyComputer computer,
    required String agentId,
    required bool paused,
  }) async {
    final response = await _agentsRepository.setPaused(computer: computer, agentId: agentId, paused: paused);
    if (response case SuccessResponse(data: final agent)) _report(agents: [agent]);
    return response;
  }

  /// Sets the model and effort [agentId] runs on from its next turn, and
  /// answers with the model that now holds.
  Future<ApiResponse<AgentModel?>> setModel({
    required OnlyComputer computer,
    required String agentId,
    required AgentModel model,
  }) async => switch (await _agentsRepository.setModel(computer: computer, agentId: agentId, model: model)) {
    SuccessResponse(data: final defaults) => ApiResponse.success(defaults.model),
    ErrorResponse(:final error) => ApiResponse.error(error),
  };

  /// Puts the agent or orchestrator [agentId] on its harness's added account
  /// [accountId], or on the computer's own login when it is null, from its
  /// next turn, and answers with its session as it is now. Its running turn
  /// stops first.
  Future<AgentAccountSwitch> setAccount({
    required OnlyComputer computer,
    required String agentId,
    required String? accountId,
  }) => _agentsRepository.setAccount(computer: computer, agentId: agentId, accountId: accountId);

  /// The agent id of the orchestrator whose chat is [sessionId], when the
  /// bridge can switch its account, following Sesori's profiles as they load
  /// and asking the bridge again on each reconnect; null for any other
  /// session, and when the bridge cannot or its agents fail to load.
  Stream<String?> accountSwitchAgentOf({required String sessionId}) =>
      Rx.combineLatest2(
        _orchestratorOf(sessionId: sessionId).map(
          (profile) => profile == null ? null : (profileId: profile.id, agentId: profile.orchestrator?.agentId),
        ),
        _connectionService.status.map((status) => status is ConnectionConnected),
        (orchestrator, connected) => (orchestrator: orchestrator, connected: connected),
      ).distinct().switchMap(
        (lookup) => switch (lookup) {
          (orchestrator: (:final profileId, :final String agentId), connected: true) => Stream.fromFuture(
            _accountSwitchAgent(profileId: profileId, agentId: agentId),
          ),
          // Offline: keep the last answer until the bridge can be asked again.
          (orchestrator: (profileId: _, agentId: String()), connected: false) => const Stream<String?>.empty(),
          _ => Stream.value(null),
        },
      );

  /// Whether [sessionId] is a Sesori profile's orchestrator chat, following
  /// Sesori's profiles as they load: unknown until they have loaded, and on a
  /// computer whose Sesori could not load.
  Stream<SesoriChatMatch> sesoriChatMatch({required String sessionId}) => _profileService.computer
      .map(
        (computer) => switch (computer) {
          SesoriComputerReady(:final sesori) =>
            sesori.profiles.any((profile) => profile.orchestrator?.sessionId == sessionId)
                ? SesoriChatMatch.sesoriChat
                : SesoriChatMatch.otherSession,
          // A computer without Sesori has no Sesori chat.
          SesoriComputerBridgeOutdated() || SesoriComputerNotSetUp() => SesoriChatMatch.otherSession,
          SesoriComputerPending() || SesoriComputerLoadFailed() => SesoriChatMatch.unknown,
        },
      )
      .distinct();

  /// The profile whose orchestrator chat is [sessionId], or null.
  Stream<SesoriProfileSummary?> _orchestratorOf({required String sessionId}) => _profileService.computer.map(
    (computer) => switch (computer) {
      SesoriComputerReady(:final sesori) => sesori.profiles.firstWhereOrNull(
        (profile) => profile.orchestrator?.sessionId == sessionId,
      ),
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => null,
    },
  );

  Future<String?> _accountSwitchAgent({required String profileId, required String agentId}) async {
    switch (await _loadAgentList(profileId: profileId)) {
      case SuccessResponse(data: SesoriAgentList(supportsSetAccount: true)):
        return agentId;
      case SuccessResponse():
        return null;
      case ErrorResponse(:final error):
        logw("Could not load the agents of Sesori profile $profileId for its account switch", error);
        return null;
    }
  }

  /// The added accounts of each harness in [pluginIds], reading the harness
  /// snapshot once more when none has loaded.
  Future<Map<String, List<HarnessAccountSummary>>> switchableAccounts({required Set<String> pluginIds}) async {
    final snapshots = _pluginManagementService.snapshots;
    if (snapshots.valueOrNull is! PluginManagementLoadResultSupported) await _pluginManagementService.refresh();
    final snapshot = snapshots.valueOrNull;
    return {
      for (final pluginId in pluginIds)
        pluginId: snapshot?.harnessAccounts(pluginId: pluginId) ?? const <HarnessAccountSummary>[],
    };
  }

  /// Moves [agentId] to a new conversation on the harness [pluginId], on
  /// [model] or the harness's default and the added account [accountId] or
  /// the computer's own login. Its running turn stops first.
  Future<AgentHarnessSwitch> setHarness({
    required OnlyComputer computer,
    required String agentId,
    required String pluginId,
    required AgentModel? model,
    required String? accountId,
  }) async {
    final moved = await _agentsRepository.setHarness(
      computer: computer,
      agentId: agentId,
      pluginId: pluginId,
      model: model,
      accountId: accountId,
    );
    if (moved case AgentHarnessSwitched(:final agent)) _report(agents: [agent]);
    return moved;
  }

  /// The models [pluginId] offers in [projectId], as the composer's picker
  /// lists them, or null when they cannot load.
  Future<List<ProviderInfo>?> loadModels({required String projectId, required String pluginId}) async {
    final result = await _sessionRepository.loadSessionOptions(
      projectId: projectId,
      pluginId: pluginId,
      mode: SessionOptionsRequestMode.dynamic,
    );
    final what = "Could not load the models of harness $pluginId in project $projectId for an agent";
    switch (result) {
      case SessionOptionsRepositoryAvailable(:final catalog):
        return catalog.providers;
      case SessionOptionsRepositoryFailure(:final error) || SessionOptionsRepositoryProjectNotFound(:final error):
        logw(what, error);
      case SessionOptionsRepositoryAuthenticationRequired(:final actionHint):
        logw("$what: the harness needs sign-in ($actionHint)");
      case SessionOptionsRepositoryCacheUnavailable():
        logw("$what: no cached list and the harness is offline");
      case SessionOptionsRepositoryUnsupported():
        logw("$what: the harness does not list models");
      case SessionOptionsRepositoryRefreshFailedRetained() || SessionOptionsRepositoryRefreshFailedUnavailable():
        logw("$what: the refresh failed");
    }
    return null;
  }

  /// Cancels the wake-up [wakeUpId] of the agent session [sessionId], and
  /// returns the session's wake-ups left, soonest first.
  Future<ApiResponse<List<SessionWakeUp>>> cancelWakeUp({
    required OnlyComputer computer,
    required String sessionId,
    required String wakeUpId,
  }) async =>
      switch (await _sessionRepository.cancelWakeUp(computer: computer, sessionId: sessionId, wakeUpId: wakeUpId)) {
        SuccessResponse(data: final session) => ApiResponse.success(session.wakeUps),
        ErrorResponse(:final error) => ApiResponse.error(error),
      };

  /// The work list of the orchestrator or agent [agentId], oldest first.
  Future<ApiResponse<List<SesoriWorkItem>>> loadWork({required OnlyComputer computer, required String agentId}) =>
      _agentsRepository.loadWork(computer: computer, agentId: agentId);

  /// The worktrees [agentId] made, oldest first, each with what the bridge's
  /// cleanup would do with it now.
  Future<ApiResponse<List<SesoriAgentWorktree>>> loadWorktrees({
    required OnlyComputer computer,
    required String agentId,
  }) => _agentsRepository.loadWorktrees(computer: computer, agentId: agentId);

  /// Removes [agentId]'s worktree [worktreeId] when the bridge's cleanup rule
  /// lets it go, and answers with what happened and its worktrees after it.
  Future<ApiResponse<SesoriAgentWorktreeRemoval>> removeWorktree({
    required OnlyComputer computer,
    required String agentId,
    required String worktreeId,
  }) => _agentsRepository.removeWorktree(computer: computer, agentId: agentId, worktreeId: worktreeId);

  /// The pull requests [profileId]'s orchestrator and agents watch, each
  /// with who watches it.
  Future<ApiResponse<List<SesoriPullRequest>>> loadPullRequests({required String profileId}) async {
    final (watches, agents) = await (
      _pullRequestWatchRepository.listProfileWatches(profileId: profileId),
      _listAgents(profileId: profileId),
    ).wait;
    return switch ((watches, agents)) {
      (SuccessResponse(data: final watches), SuccessResponse(data: final agents)) => ApiResponse.success(
        _ownedPullRequests(watches: watches, agents: agents),
      ),
      (ErrorResponse(:final error), _) || (_, ErrorResponse(:final error)) => ApiResponse.error(error),
    };
  }

  /// [profileId]'s calendar with the names of its agents.
  Future<ApiResponse<SesoriProfileCalendar>> loadCalendar({required String profileId}) async {
    final (calendar, agents) = await (
      _calendarRepository.loadCalendar(profileId: profileId),
      _listAgents(profileId: profileId),
    ).wait;
    return switch ((calendar, agents)) {
      (SuccessResponse(data: final calendar), SuccessResponse(data: final agents)) => ApiResponse.success(
        SesoriProfileCalendar(
          calendar: calendar,
          // A retired agent's duties went to another owner, so it owns none.
          agentNames: {
            for (final agent in agents)
              if (agent.retiredAt == null) agent.id: agent.name,
          },
        ),
      ),
      (ErrorResponse(:final error), _) || (_, ErrorResponse(:final error)) => ApiResponse.error(error),
    };
  }
}

/// [watches] with who watches each: the agent whose session it is, else
/// Sesori, since the list holds only the profile's own sessions.
List<SesoriPullRequest> _ownedPullRequests({
  required List<PullRequestWatchListItem> watches,
  required List<SesoriAgentSummary> agents,
}) {
  final agentsBySession = {for (final agent in agents) agent.sessionId: agent};
  // Watches are per session, so two sessions of one owner can watch the
  // same pull request; it lists once, with each of them.
  final listed = <(String?, String, int), SesoriPullRequest>{};
  for (final item in watches) {
    final agent = agentsBySession[item.sessionId];
    listed.update(
      (agent?.id, item.watch.repository, item.watch.number),
      // The bridge merges when any of them has auto-merge on, so the row
      // shows such a session's watch, whose stage and reasons count it.
      (pullRequest) => pullRequest.copyWith(
        watch: item.watch.autoMerge && !pullRequest.watch.autoMerge ? item.watch : pullRequest.watch,
        otherSessionIds: [...pullRequest.otherSessionIds, item.sessionId],
      ),
      ifAbsent: () => SesoriPullRequest(
        watch: item.watch,
        owner: switch (agent) {
          final agent? => SesoriPullRequestOwner.agent(agentId: agent.id, name: agent.name),
          null => const SesoriPullRequestOwner.sesori(),
        },
        sessionId: item.sessionId,
        otherSessionIds: const [],
      ),
    );
  }
  return [...listed.values];
}

/// When each agent's next scheduled duty fires, by agent id. A script duty's
/// next check is not a time the user plans around, so it is left out.
Map<String, int> _nextScheduledFires({required SesoriCalendar calendar}) {
  final next = <String, int>{};
  for (final duty in calendar.duties) {
    final owner = duty.ownerAgentId;
    final dueAt = duty.nextDueAt;
    if (owner == null || dueAt == null || !duty.enabled || duty.cadence is! SesoriDutyCadenceScheduled) continue;
    final known = next[owner];
    if (known == null || dueAt < known) next[owner] = dueAt;
  }
  return next;
}

/// [skills] by who loads them. A retired agent loads nothing any more, so it
/// is left out.
SesoriProfileSkills _groupedSkills({required List<SesoriAgentSummary> agents, required List<SesoriSkill> skills}) {
  final newestFirst = [...skills]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final onRoster = [
    for (final agent in agents)
      if (agent.retiredAt == null) agent,
  ];
  return SesoriProfileSkills(
    agents: onRoster,
    everyone: [
      for (final skill in newestFirst)
        if (skill.audience is SesoriSkillAudienceEveryone) skill,
    ],
    sesoriOnly: [
      for (final skill in newestFirst)
        if (skill.audience is SesoriSkillAudienceSesori) skill,
    ],
    byAgent: {
      for (final agent in onRoster)
        agent.id: [
          for (final skill in newestFirst)
            if (skill.audience case SesoriSkillAudienceAgents(:final agentIds) when agentIds.contains(agent.id)) skill,
        ],
    },
  );
}
