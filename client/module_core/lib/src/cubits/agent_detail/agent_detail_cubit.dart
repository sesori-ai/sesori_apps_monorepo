import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/models/sse_event.dart";
import "../../capabilities/server_connection/request_computer.dart";
import "../../logging/logging.dart";
import "../../repositories/agents_repository.dart";
import "../../services/models/sesori_agent_activity.dart";
import "../../services/models/sesori_agent_loads.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/models/sesori_pull_request.dart";
import "../../services/models/session_activity_info.dart";
import "../../services/sesori_agents_service.dart";
import "../../services/sesori_ai_write_service.dart";
import "../../services/sesori_profile_service.dart";
import "../../services/session_abort_service.dart";
import "../../services/sse_event_tracker.dart";
import "agent_detail_state.dart";

/// The page of agent [_agentId] in the open profile. It loads again on every
/// connect, when another profile opens, each time a turn of the agent or of
/// Sesori ends, since a turn is what changes its work and skills,
/// and when a watched pull request changes. Its work alone loads again when
/// the bridge says its list changed, such as a wait that ended or an edit
/// mid-turn; older bridges never say so.
class AgentDetailCubit({
  required final String _agentId,
  required final SesoriProfileService _profileService,
  required final SesoriAgentsService _agentsService,
  required final SseEventTracker _sseEventTracker,
  required final ConnectionService _connectionService,
  required final SessionAbortService _abortService,

  /// Holds what the agent runs on, which the page shows; its own loads never
  /// read or set that.
  required final SesoriAiWriteService _aiWriteService,
}) extends Cubit<AgentDetailState> {
  OnlyComputer? _foundOn;

  /// The computer the agent was last found on, or the connected one until then.
  OnlyComputer get _computer => _foundOn ?? _connectionService.currentComputer;
  late final SesoriAiWrites _ai = _aiWriteService.of(target: _agentId);
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<Map<String, Map<String, SessionActivityInfo>>> _activitySubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;
  late final StreamSubscription<SseEvent> _agentsSubscription;
  late final StreamSubscription<SseEvent> _pullRequestsSubscription;
  late final StreamSubscription<SseEvent> _workSubscription;
  late final StreamSubscription<SesoriAiShown> _aiSubscription;
  late final StreamSubscription<SesoriAgentSummary> _movedSubscription;

  /// Follows the added account the agent's session runs on, so its label
  /// shows once the harness snapshots list it.
  StreamSubscription<HarnessAccountSummary?>? _accountSubscription;
  ({String pluginId, String? accountId})? _accountKey;
  HarnessAccountSummary? _account;

  /// The open profile's id, or null while the computer has none.
  String? _profileId;

  /// Bumped by every load, so only the newest one lands.
  int _loads = 0;

  /// Bumped by every load of the pull requests alone, and by every full load,
  /// so an older list never replaces a newer one.
  int _pullRequestLoads = 0;

  /// Bumped by every load of the work alone, and by every full load, so an
  /// older list never replaces a newer one.
  int _workLoads = 0;

  /// Set when the work or the pull requests changed before the page first
  /// showed, so they load again once it does instead of the page showing
  /// what its load read earlier. Each stays set until its reload lands, so a
  /// failed one runs again after the next full load.
  bool _workChangedWhileLoading = false;
  bool _pullRequestsChangedWhileLoading = false;

  /// Bumped by every full load and every cancelled wake-up, so a load that
  /// read the wake-ups before a cancel never brings the cancelled one back.
  int _wakeUpLoads = 0;

  /// Bumped by every full load, every pause or resume and every move, so a
  /// load that read the agent before them never undoes them.
  int _agentLoads = 0;

  /// Bumped by every load of the worktrees and every remove, so an older
  /// list never replaces a newer one.
  int _worktreeLoads = 0;

  /// The session activity last seen, to tell when a turn ends.
  late Map<String, Map<String, SessionActivityInfo>> _activity = _sseEventTracker.currentSessionActivity;

  this : super(const AgentDetailState.loading()) {
    _computerSubscription = _profileService.computer.listen(_onComputer);
    _activitySubscription = _sseEventTracker.sessionActivity.listen(_onActivity);
    // Changes made while the app was away are not replayed.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => unawaited(_load()));
    _agentsSubscription = _connectionService.events
        .where((event) => event.data is SesoriProfilesChanged)
        .listen((_) => unawaited(_load()));
    _pullRequestsSubscription = _connectionService.events
        .where((event) => event.data is SesoriPullRequestWatchesChanged)
        .listen((_) => unawaited(_loadPullRequests()));
    _workSubscription = _connectionService.events
        .where(
          (event) => switch (event.data) {
            SesoriWorkListChanged(:final agentId) => agentId == _agentId,
            SesoriServerConnected() ||
            SesoriServerHeartbeat() ||
            SesoriServerInstanceDisposed() ||
            SesoriGlobalDisposed() ||
            SesoriCatalogImportProgress() ||
            SesoriPluginManagementChanged() ||
            SesoriMcpInventoryChanged() ||
            SesoriMcpAuthenticationChanged() ||
            SesoriScheduledTasksChanged() ||
            SesoriPullRequestWatchesChanged() ||
            SesoriInboxCounts() ||
            SesoriProfilesChanged() ||
            SesoriDesktopUpdateChanged() ||
            SesoriDesktopUpdateRestartStarted() ||
            SesoriHostUpdateChanged() ||
            SesoriPluginInstallProgress() ||
            SesoriWeeklyAllowanceChanged() ||
            SesoriPluginAuthenticationProgress() ||
            SesoriSessionOptionsUpdated() ||
            SesoriSessionCreated() ||
            SesoriSessionUpdated() ||
            SesoriSessionDeleted() ||
            SesoriSessionError() ||
            SesoriSessionCompacted() ||
            SesoriSessionPromptSettled() ||
            SesoriSessionPromptDefaultsChanged() ||
            SesoriSessionHistoryRefreshed() ||
            SesoriSessionStatus() ||
            SesoriCommandExecuted() ||
            SesoriSessionQueuedPrompts() ||
            SesoriSessionEditsAutoAccepted() ||
            SesoriMessageUpdated() ||
            SesoriMessageRemoved() ||
            SesoriMessagePartUpdated() ||
            SesoriMessagePartDelta() ||
            SesoriMessagePartRemoved() ||
            SesoriPermissionAsked() ||
            SesoriPermissionReplied() ||
            SesoriPermissionUpdated() ||
            SesoriQuestionAsked() ||
            SesoriQuestionReplied() ||
            SesoriQuestionRejected() ||
            SesoriTodoUpdated() ||
            SesoriProjectsSummary() ||
            SesoriProjectUpdated() ||
            SesoriVcsBranchUpdated() ||
            SesoriSessionUnseenChanged() ||
            SesoriFileEdited() ||
            SesoriInstallationUpdateAvailable() ||
            SesoriTuiToastShow() => false,
          },
        )
        .listen((_) => unawaited(_loadWork()));
    _aiSubscription = _ai.changes.listen(_onAi);
    _movedSubscription = _ai.moved.listen(_onMoved);
  }

  /// Loads the page again, such as after a failed first load. A failed first
  /// load shows as [AgentDetailLoadFailed], so it refreshes without a word.
  /// The worktrees load again too, which a page's first showing does itself.
  Future<AgentDetailRefresh> refresh() async {
    if (state is AgentDetailLoadFailed) emit(const AgentDetailState.loading());
    final wasLoaded = state is AgentDetailLoaded;
    final refreshed = await _load();
    if (wasLoaded) unawaited(_loadWorktrees());
    return refreshed;
  }

  /// Removes the agent's worktree [worktreeId] when the bridge's cleanup rule
  /// lets it go, never forced, and says what the bridge did. The answer is
  /// applied to the latest list by id, so removals answered out of order
  /// never bring a removed row back.
  Future<AgentWorktreeRemoveOutcome> removeWorktree({required String worktreeId}) async {
    switch (await _agentsService.removeWorktree(computer: _computer, agentId: _agentId, worktreeId: worktreeId)) {
      case SuccessResponse(data: SesoriAgentWorktreeRemoval(:final verdict)):
        // A list asked for before the removal may still show the row.
        _worktreeLoads++;
        final gone =
            verdict == SesoriAgentWorktreeVerdict.removable || verdict == SesoriAgentWorktreeVerdict.folderGone;
        final latest = state;
        if (!isClosed && latest is AgentDetailLoaded) {
          emit(
            latest.copyWith(
              worktrees: [
                for (final worktree in latest.worktrees)
                  if (worktree.id != worktreeId) worktree else if (!gone) worktree.copyWith(verdict: verdict),
              ],
            ),
          );
        }
        return AgentWorktreeRemoveAnswered(verdict: verdict);
      case ErrorResponse(:final error):
        logw("Could not remove worktree $worktreeId of Sesori's agent $_agentId", error);
        // The pass may have removed it already; the list says so.
        if (!isClosed) unawaited(_loadWorktrees());
        return const AgentWorktreeRemoveFailed();
    }
  }

  /// Cancels the agent's wake-up [wakeUpId], and says whether that took. The
  /// page then shows the wake-ups the bridge has left.
  Future<bool> cancelWakeUp({required String wakeUpId}) async {
    final current = state;
    if (current is! AgentDetailLoaded) return false;
    final response = await _agentsService.cancelWakeUp(
      computer: _computer,
      sessionId: current.agent.sessionId,
      wakeUpId: wakeUpId,
    );
    switch (response) {
      case SuccessResponse(data: final wakeUps):
        _wakeUpLoads++;
        final latest = state;
        if (!isClosed && latest is AgentDetailLoaded) emit(latest.copyWith(wakeUps: wakeUps));
        return true;
      case ErrorResponse(:final error):
        logw("Could not cancel wake-up $wakeUpId of Sesori's agent $_agentId", error);
        return false;
    }
  }

  /// Stops the agent's running turn and its sub-agents, as Stop in a chat
  /// does, and says whether that took. A paused agent stays paused; one that
  /// runs may start again when Sesori messages it.
  Future<bool> stop() async {
    final current = state;
    if (current is! AgentDetailLoaded) return false;
    try {
      await _abortService.abortSession(
        computer: _computer,
        sessionId: current.agent.sessionId,
        subAgents: SessionAbortSubAgentPolicy.stop,
      );
      return true;
    } on Object catch (error, stackTrace) {
      logw("Could not stop Sesori's agent $_agentId", error, stackTrace);
      return false;
    }
  }

  /// Pauses the agent, which stops its running turn, or resumes it. A paused
  /// agent takes no messages and starts no turn until it is resumed.
  Future<AgentPauseOutcome> setPaused({required bool paused}) async {
    try {
      switch (await _agentsService.setPaused(computer: _computer, agentId: _agentId, paused: paused)) {
        case SuccessResponse(data: final agent):
          _agentLoads++;
          final latest = state;
          if (!isClosed && latest is AgentDetailLoaded) emit(latest.copyWith(agent: agent));
          return AgentPauseOutcome.done;
        case ErrorResponse(:final error):
          logw("Could not ${paused ? "pause" : "resume"} Sesori's agent $_agentId", error);
          return AgentPauseOutcome.failed;
      }
    } on SesoriAgentPauseUnavailableException {
      return AgentPauseOutcome.olderBridge;
    }
  }

  /// What the agent runs on, for an AI chip tap: read first when no read
  /// has landed yet. Null when it could not be read or the page closed.
  Future<SesoriAiShown?> readAi() async {
    if (_ai.shown == null) await _ai.reload();
    if (isClosed) return null;
    return _ai.shown;
  }

  void _onAi(SesoriAiShown shown) {
    if (state case final AgentDetailLoaded loaded) {
      emit(
        loaded.copyWith(
          ai: shown,
          account: _accountOf(ai: shown.current),
        ),
      );
    }
  }

  /// After a move the page loads again for the new session, also when one
  /// still on its way read the old one; until that lands, or when it fails,
  /// it shows the new session.
  void _onMoved(SesoriAgentSummary agent) {
    _agentLoads++;
    if (state case final AgentDetailLoaded loaded) emit(loaded.copyWith(agent: agent));
    unawaited(_loadAfterMove());
  }

  HarnessAccountSummary? _accountOf({required SesoriAiCurrent? ai}) => switch (ai) {
    final ai? => _followAccount(pluginId: ai.pluginId, accountId: ai.accountId),
    null => null,
  };

  Future<void> _loadAfterMove() async {
    try {
      await _load();
    } on Object catch (error, stackTrace) {
      logw("Could not load Sesori's agent $_agentId after its move", error, stackTrace);
    }
  }

  void _onComputer(SesoriComputerState computer) {
    final profileId = switch (computer) {
      SesoriComputerReady(:final openProfile) => openProfile.id,
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => null,
    };
    if (profileId == _profileId) return;
    _profileId = profileId;
    emit(const AgentDetailState.loading());
    // A load still on its way belongs to the profile that closed.
    if (profileId == null) {
      _loads++;
      return;
    }
    unawaited(_load());
  }

  void _onActivity(Map<String, Map<String, SessionActivityInfo>> activity) {
    final previous = _activity;
    _activity = activity;
    final current = state;
    if (current is! AgentDetailLoaded) return;
    final next = activity.activityOf(sessionId: current.agent.sessionId);
    if (next != current.activity) emit(current.copyWith(activity: next));
    // Sesori's turns message the agent and change its work, even while it is
    // paused and so never runs a turn of its own.
    final sessionIds = [current.agent.sessionId, ?_orchestratorSessionId];
    if (activity.endsTurnOf(previous: previous, sessionIds: sessionIds)) unawaited(_load());
  }

  String? get _orchestratorSessionId => switch (_profileService.computer.value) {
    SesoriComputerReady(openProfile: SesoriProfileSummary(:final orchestrator?)) => orchestrator.sessionId,
    SesoriComputerPending() ||
    SesoriComputerBridgeOutdated() ||
    SesoriComputerLoadFailed() ||
    SesoriComputerNotSetUp() ||
    SesoriComputerReady() => null,
  };

  /// The account the session runs on as last seen, following it from now on.
  HarnessAccountSummary? _followAccount({required String pluginId, required String? accountId}) {
    final key = (pluginId: pluginId, accountId: accountId);
    if (key == _accountKey) return _account;
    _accountKey = key;
    _account = null;
    unawaited(_accountSubscription?.cancel());
    _accountSubscription = _agentsService.account(pluginId: pluginId, accountId: accountId).listen((account) {
      _account = account;
      if (state case final AgentDetailLoaded loaded when loaded.account != account) {
        emit(loaded.copyWith(account: account));
      }
    });
    return null;
  }

  Future<AgentDetailRefresh> _load() async {
    final profileId = _profileId;
    if (profileId == null) return AgentDetailRefresh.refreshed;
    final load = ++_loads;
    final pullRequestLoad = ++_pullRequestLoads;
    final workLoad = ++_workLoads;
    final wakeUpLoad = ++_wakeUpLoads;
    final agentLoad = ++_agentLoads;
    // What the agent runs on is the AI state's to read, apart from the page.
    unawaited(_ai.reload());
    final askedOn = _connectionService.currentComputer;
    final page = await _agentsService.loadAgentPage(computer: askedOn, profileId: profileId, agentId: _agentId);
    if (isClosed || load != _loads) return AgentDetailRefresh.refreshed;
    final current = state;
    switch (page) {
      case SuccessResponse(data: SesoriAgentPageMissing()):
        // Another computer not knowing the agent says nothing about it.
        if (_foundOn case final foundOn? when foundOn.bridgeId != askedOn.bridgeId) {
          if (current is AgentDetailLoaded) return AgentDetailRefresh.failed;
          emit(const AgentDetailState.loadFailed());
          return AgentDetailRefresh.refreshed;
        }
        emit(const AgentDetailState.missing());
        return AgentDetailRefresh.refreshed;
      case SuccessResponse(
        data: SesoriAgentPageFound(
          :final agent,
          :final projectId,
          :final canSetModel,
          :final accounts,
          :final harnesses,
          :final work,
          :final wakeUps,
          :final pullRequests,
          :final recurring,
          :final skills,
        ),
      ):
        _foundOn = askedOn;
        if (pullRequests case ErrorResponse(:final error)) {
          logw("Could not load the pull requests of Sesori's agent $_agentId", error);
        }
        // Work that a newer load of the work alone already changed keeps
        // showing as it is.
        final items = switch (current) {
          AgentDetailLoaded(:final openItems, :final blockedItems, :final doneItems) when workLoad != _workLoads => (
            open: openItems,
            blocked: blockedItems,
            done: doneItems,
          ),
          AgentDetailLoading() ||
          AgentDetailLoadFailed() ||
          AgentDetailMissing() ||
          AgentDetailLoaded() => _split(work: work),
        };
        emit(
          AgentDetailState.loaded(
            // An agent a newer pause or resume already changed keeps showing
            // as it is.
            agent: switch (current) {
              AgentDetailLoaded(agent: final shown) when agentLoad != _agentLoads => shown,
              AgentDetailLoading() || AgentDetailLoadFailed() || AgentDetailMissing() || AgentDetailLoaded() => agent,
            },
            projectId: projectId,
            ai: _ai.shown,
            account: _accountOf(ai: _ai.shown?.current),
            // A model a newer pick already set keeps showing as it is.
            canSetModel: canSetModel,
            accounts: accounts,
            harnesses: harnesses,
            activity: _sseEventTracker.currentSessionActivity.activityOf(sessionId: agent.sessionId),
            openItems: items.open,
            blockedItems: items.blocked,
            doneItems: items.done,
            // Wake-ups that a newer cancel already changed keep showing as
            // they are.
            wakeUps: switch (current) {
              AgentDetailLoaded(wakeUps: final shown) when wakeUpLoad != _wakeUpLoads => shown,
              AgentDetailLoading() || AgentDetailLoadFailed() || AgentDetailMissing() || AgentDetailLoaded() => wakeUps,
            },
            // Pull requests that cannot load, or that a newer watch change
            // already loaded, keep showing as they are.
            pullRequests: switch ((pullRequests, current)) {
              (_, AgentDetailLoaded(:final pullRequests)) when pullRequestLoad != _pullRequestLoads => pullRequests,
              (SuccessResponse(:final data), _) => data,
              (ErrorResponse(), AgentDetailLoaded(:final pullRequests)) => pullRequests,
              (ErrorResponse(), _) => const [],
            },
            recurring: recurring,
            skills: skills,
            worktrees: switch (current) {
              AgentDetailLoaded(:final worktrees) => worktrees,
              AgentDetailLoading() || AgentDetailLoadFailed() || AgentDetailMissing() => const [],
            },
          ),
        );
        // The worktrees ask GitHub about their branches, so they load apart,
        // when the page first shows, rather than with every turn that ends.
        if (current is! AgentDetailLoaded) unawaited(_loadWorktrees());
        if (_workChangedWhileLoading) unawaited(_loadWork());
        if (_pullRequestsChangedWhileLoading) unawaited(_loadPullRequests());
        return switch ((pullRequests, current)) {
          (ErrorResponse(), AgentDetailLoaded()) => AgentDetailRefresh.pullRequestsFailed,
          _ => AgentDetailRefresh.refreshed,
        };
      case ErrorResponse(:final error):
        logw("Could not load Sesori's agent $_agentId", error);
        if (current is AgentDetailLoaded) return AgentDetailRefresh.failed;
        emit(const AgentDetailState.loadFailed());
        return AgentDetailRefresh.refreshed;
    }
  }

  /// A watch changing touches only the pull requests, so only they load again.
  Future<void> _loadPullRequests() async {
    final profileId = _profileId;
    if (profileId == null) return;
    if (state is! AgentDetailLoaded) {
      _pullRequestsChangedWhileLoading = true;
      return;
    }
    final load = ++_pullRequestLoads;
    final response = await _agentsService.loadPullRequests(profileId: profileId);
    final current = state;
    if (isClosed || load != _pullRequestLoads || current is! AgentDetailLoaded) return;
    switch (response) {
      case SuccessResponse(data: final pullRequests):
        _pullRequestsChangedWhileLoading = false;
        emit(
          current.copyWith(
            pullRequests: [
              for (final pullRequest in pullRequests)
                if (pullRequest.owner case SesoriPullRequestOwnerAgent(:final agentId) when agentId == _agentId)
                  pullRequest,
            ],
          ),
        );
      case ErrorResponse(:final error):
        logw("Could not load the pull requests of Sesori's agent $_agentId", error);
    }
  }

  Future<void> _loadWorktrees() async {
    final load = ++_worktreeLoads;
    final response = await _agentsService.loadWorktrees(computer: _computer, agentId: _agentId);
    final current = state;
    if (isClosed || load != _worktreeLoads || current is! AgentDetailLoaded) return;
    switch (response) {
      case SuccessResponse(data: final worktrees):
        emit(current.copyWith(worktrees: worktrees));
      case ErrorResponse(:final error):
        logw("Could not load the worktrees of Sesori's agent $_agentId", error);
    }
  }

  /// A list change touches only the work, so only it loads again.
  Future<void> _loadWork() async {
    if (state is! AgentDetailLoaded) {
      _workChangedWhileLoading = true;
      return;
    }
    final load = ++_workLoads;
    final response = await _agentsService.loadWork(computer: _computer, agentId: _agentId);
    final current = state;
    if (isClosed || load != _workLoads || current is! AgentDetailLoaded) return;
    switch (response) {
      case SuccessResponse(data: final work):
        _workChangedWhileLoading = false;
        final items = _split(work: work);
        emit(current.copyWith(openItems: items.open, blockedItems: items.blocked, doneItems: items.done));
      case ErrorResponse(:final error):
        logw("Could not load the work of Sesori's agent $_agentId", error);
    }
  }

  static ({List<SesoriWorkItem> open, List<SesoriWorkItem> blocked, List<SesoriWorkItem> done}) _split({
    required List<SesoriWorkItem> work,
  }) => (
    open: [
      for (final item in work)
        if (item.state is SesoriWorkItemOpen) item,
    ],
    blocked: [
      for (final item in work)
        if (item.state is SesoriWorkItemBlocked) item,
    ],
    done: [
      for (final item in work)
        if (item.state is SesoriWorkItemCompleted) item,
    ],
  );

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _accountSubscription?.cancel();
    await _activitySubscription.cancel();
    await _statusSubscription.cancel();
    await _agentsSubscription.cancel();
    await _pullRequestsSubscription.cancel();
    await _workSubscription.cancel();
    await _aiSubscription.cancel();
    await _movedSubscription.cancel();
    await super.close();
  }
}
