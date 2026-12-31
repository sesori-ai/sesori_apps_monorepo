import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/models/sse_event.dart";
import "../../logging/logging.dart";
import "../../services/models/sesori_agent_activity.dart";
import "../../services/models/sesori_agent_loads.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/models/session_activity_info.dart";
import "../../services/sesori_agents_service.dart";
import "../../services/sesori_profile_service.dart";
import "../../services/sse_event_tracker.dart";
import "agents_state.dart";

/// The open profile's Sesori and its agents, each with what it is doing and
/// when its next scheduled duty fires. It loads them again on every connect,
/// when another profile opens, when the bridge says its agents changed and,
/// for bridges that don't, when a turn of Sesori or an agent ends; what each
/// one is doing follows its session live.
class AgentsCubit({
  required final SesoriProfileService _profileService,
  required final SesoriAgentsService _agentsService,
  required final SseEventTracker _sseEventTracker,
  required final ConnectionService _connectionService,
}) extends Cubit<AgentsState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<Map<String, Map<String, SessionActivityInfo>>> _activitySubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;
  late final StreamSubscription<SseEvent> _eventsSubscription;

  /// The profile shown, or null while the computer has no open profile.
  SesoriProfileSummary? _profile;

  /// The profile's agents and their next fires, once loaded.
  SesoriAgentRoster? _roster;

  /// Bumped by every load, so only the newest one lands.
  int _loads = 0;

  /// The newest load, whose outcome a load it replaced reports instead.
  Future<bool>? _latest;

  /// The session activity last seen, to tell when a turn ends.
  late Map<String, Map<String, SessionActivityInfo>> _activity = _sseEventTracker.currentSessionActivity;

  this : super(const AgentsState.loading()) {
    _computerSubscription = _profileService.computer.listen(_onComputer);
    _activitySubscription = _sseEventTracker.sessionActivity.listen(_onActivity);
    // Changes made while the app was away are not replayed.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => unawaited(_load()));
    _eventsSubscription = _connectionService.events
        .where((event) => event.data is SesoriProfilesChanged)
        .listen((_) => unawaited(_load()));
  }

  /// Loads the list again, such as after a failed first load. False when the
  /// load failed while a list kept showing, for the page to say so; a failed
  /// first load shows as [AgentsLoadFailed] instead.
  Future<bool> refresh() {
    if (state is AgentsLoadFailed) emit(const AgentsState.loading());
    return _load();
  }

  void _onComputer(SesoriComputerState computer) {
    final profile = switch (computer) {
      SesoriComputerReady(:final openProfile) => openProfile,
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => null,
    };
    final sameProfile = profile?.id == _profile?.id;
    _profile = profile;
    // The same profile may have a new orchestrator after a restart.
    if (sameProfile) {
      _emitLoaded();
      return;
    }
    _roster = null;
    emit(const AgentsState.loading());
    // Without an open profile there is nothing to list, and a load still on
    // its way belongs to the profile that closed.
    if (profile == null) {
      _loads++;
      _latest = null;
      return;
    }
    unawaited(_load());
  }

  void _onActivity(Map<String, Map<String, SessionActivityInfo>> activity) {
    final previous = _activity;
    _activity = activity;
    _emitLoaded();
    final sessionIds = [
      ?_profile?.orchestrator?.sessionId,
      for (final agent in _roster?.agents ?? const <SesoriAgentSummary>[]) agent.sessionId,
    ];
    if (activity.endsTurnOf(previous: previous, sessionIds: sessionIds)) unawaited(_load());
  }

  /// False when the load failed while a list kept showing.
  Future<bool> _load() => _latest = _loadOnce();

  Future<bool> _loadOnce() async {
    final profileId = _profile?.id;
    if (profileId == null) return true;
    final load = ++_loads;
    final roster = await _agentsService.loadRoster(profileId: profileId);
    if (isClosed) return true;
    // A newer load replaced this one; its outcome is the one that shows.
    if (load != _loads) return await _latest ?? true;
    switch (roster) {
      case SuccessResponse(:final data):
        _roster = data;
        _emitLoaded();
        return true;
      case ErrorResponse(:final error):
        logw("Could not load the agents of Sesori profile $profileId", error);
        if (state is AgentsLoaded) return false;
        emit(const AgentsState.loadFailed());
        return true;
    }
  }

  void _emitLoaded() {
    final roster = _roster;
    final profile = _profile;
    if (isClosed || roster == null || profile == null) return;
    final activity = _sseEventTracker.currentSessionActivity;
    emit(
      AgentsState.loaded(
        sesori: switch (profile.orchestrator) {
          final orchestrator? => activity.activityOf(sessionId: orchestrator.sessionId),
          null => null,
        },
        sesoriOutage: roster.orchestratorOutage,
        agents: [
          for (final agent in roster.agents)
            if (agent.retiredAt == null)
              AgentsRow(
                agent: agent,
                activity: activity.activityOf(sessionId: agent.sessionId),
                nextDueAt: roster.nextDueAt[agent.id],
              ),
        ],
        retired: [
          for (final agent in roster.agents)
            if (agent.retiredAt != null) agent,
        ],
      ),
    );
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _activitySubscription.cancel();
    await _statusSubscription.cancel();
    await _eventsSubscription.cancel();
    await super.close();
  }
}
