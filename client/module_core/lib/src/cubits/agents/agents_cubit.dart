import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../logging/logging.dart";
import "../../repositories/agents_repository.dart";
import "../../repositories/calendar_repository.dart";
import "../../services/models/sesori_agent_activity.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/models/session_activity_info.dart";
import "../../services/sesori_profile_service.dart";
import "../../services/sse_event_tracker.dart";
import "agents_state.dart";

/// The open profile's Sesori and its agents, each with what it is doing and
/// when its next scheduled duty fires. It loads them again on every connect
/// and when another profile opens; what each one is doing follows its
/// session live.
class AgentsCubit({
  required final SesoriProfileService _profileService,
  required final AgentsRepository _agentsRepository,
  required final CalendarRepository _calendarRepository,
  required final SseEventTracker _sseEventTracker,
  required final ConnectionService _connectionService,
}) extends Cubit<AgentsState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<Map<String, Map<String, SessionActivityInfo>>> _activitySubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;

  /// The profile shown, or null while the computer has no open profile.
  SesoriProfileSummary? _profile;

  /// The profile's agents, once loaded.
  List<SesoriAgentSummary>? _agents;

  /// When each agent's next scheduled duty fires, by agent id.
  Map<String, int> _nextDueAt = const {};

  /// Bumped by every load, so only the newest one lands.
  int _loads = 0;

  this : super(const AgentsState.loading()) {
    _computerSubscription = _profileService.computer.listen(_onComputer);
    _activitySubscription = _sseEventTracker.sessionActivity.listen((_) => _emitLoaded());
    // Changes made while the app was away are not replayed.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => unawaited(_load()));
  }

  /// Loads the list again, such as after a failed first load.
  Future<void> refresh() async {
    if (state is AgentsLoadFailed) emit(const AgentsState.loading());
    await _load();
  }

  void _onComputer(SesoriComputerState computer) {
    final profile = switch (computer) {
      SesoriComputerReady(:final openProfile) => openProfile,
      _ => null,
    };
    final sameProfile = profile?.id == _profile?.id;
    _profile = profile;
    // The same profile may have a new orchestrator after a restart.
    if (sameProfile) {
      _emitLoaded();
      return;
    }
    _agents = null;
    _nextDueAt = const {};
    emit(const AgentsState.loading());
    // Without an open profile there is nothing to list, and a load still on
    // its way belongs to the profile that closed.
    if (profile == null) {
      _loads++;
      return;
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    final profileId = _profile?.id;
    if (profileId == null) return;
    final load = ++_loads;
    final (agents, calendar) = await (
      _agentsRepository.listAgents(profileId: profileId),
      _calendarRepository.loadCalendar(profileId: profileId),
    ).wait;
    if (isClosed || load != _loads) return;
    switch (calendar) {
      case SuccessResponse(:final data):
        _nextDueAt = _nextScheduledFires(calendar: data);
      // The list still shows; only the next fires are missing.
      case ErrorResponse(:final error):
        logw("Could not load the calendar of Sesori profile $profileId for its agents", error);
    }
    switch (agents) {
      case SuccessResponse(:final data):
        _agents = data;
        _emitLoaded();
      case ErrorResponse(:final error):
        logw("Could not load the agents of Sesori profile $profileId", error);
        if (state is! AgentsLoaded) emit(const AgentsState.loadFailed());
    }
  }

  void _emitLoaded() {
    final agents = _agents;
    final profile = _profile;
    if (isClosed || agents == null || profile == null) return;
    final activity = _sseEventTracker.currentSessionActivity;
    emit(
      AgentsState.loaded(
        sesori: switch (profile.orchestrator) {
          final orchestrator? => activity.activityOf(sessionId: orchestrator.sessionId),
          null => null,
        },
        agents: [
          for (final agent in agents)
            AgentsRow(
              agent: agent,
              activity: activity.activityOf(sessionId: agent.sessionId),
              nextDueAt: _nextDueAt[agent.id],
            ),
        ],
      ),
    );
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _activitySubscription.cancel();
    await _statusSubscription.cancel();
    await super.close();
  }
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
