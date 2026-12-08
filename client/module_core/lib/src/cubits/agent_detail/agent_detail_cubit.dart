import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";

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
import "agent_detail_state.dart";

/// The page of agent [_agentId] in the open profile. It loads again on every
/// connect, when another profile opens, and each time one of the agent's
/// turns ends, since a turn is what changes its messages, work and skills.
class AgentDetailCubit({
  required final String _agentId,
  required final SesoriProfileService _profileService,
  required final AgentsRepository _agentsRepository,
  required final CalendarRepository _calendarRepository,
  required final SseEventTracker _sseEventTracker,
  required final ConnectionService _connectionService,
}) extends Cubit<AgentDetailState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<Map<String, Map<String, SessionActivityInfo>>> _activitySubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;

  /// The open profile's id, or null while the computer has none.
  String? _profileId;

  /// Bumped by every load, so only the newest one lands.
  int _loads = 0;

  this : super(const AgentDetailState.loading()) {
    _computerSubscription = _profileService.computer.listen(_onComputer);
    _activitySubscription = _sseEventTracker.sessionActivity.listen(_onActivity);
    // Changes made while the app was away are not replayed.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => unawaited(_load()));
  }

  /// Loads the page again, such as after a failed first load.
  Future<void> refresh() async {
    if (state is AgentDetailLoadFailed) emit(const AgentDetailState.loading());
    await _load();
  }

  void _onComputer(SesoriComputerState computer) {
    final profileId = switch (computer) {
      SesoriComputerReady(:final openProfile) => openProfile.id,
      _ => null,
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
    final current = state;
    if (current is! AgentDetailLoaded) return;
    final next = activity.activityOf(sessionId: current.agent.sessionId);
    if (next == current.activity) return;
    emit(current.copyWith(activity: next));
    if (current.activity is SesoriAgentWorking && next is SesoriAgentIdle) unawaited(_load());
  }

  Future<void> _load() async {
    final profileId = _profileId;
    if (profileId == null) return;
    final load = ++_loads;
    final (agents, messages, work, skills, calendar) = await (
      _agentsRepository.listAgents(profileId: profileId),
      _agentsRepository.loadMessages(agentId: _agentId),
      _agentsRepository.loadWork(agentId: _agentId),
      _agentsRepository.loadSkills(agentId: _agentId),
      _calendarRepository.loadCalendar(profileId: profileId),
    ).wait;
    if (isClosed || load != _loads) return;
    switch ((agents, messages, work, skills, calendar)) {
      case (
        SuccessResponse(data: final agents),
        SuccessResponse(data: final messages),
        SuccessResponse(data: final work),
        SuccessResponse(data: final skills),
        SuccessResponse(data: final calendar),
      ):
        final agent = agents.where((agent) => agent.id == _agentId).firstOrNull;
        if (agent == null) {
          emit(const AgentDetailState.missing());
          return;
        }
        emit(
          AgentDetailState.loaded(
            agent: agent,
            activity: _sseEventTracker.currentSessionActivity.activityOf(sessionId: agent.sessionId),
            messages: messages,
            openItems: [
              for (final item in work)
                if (item.completion == null) item,
            ],
            doneItems: [
              for (final item in work)
                if (item.completion != null) item,
            ],
            recurring: [
              for (final duty in calendar.duties)
                if (duty.ownerAgentId == _agentId) duty,
            ],
            skills: skills,
          ),
        );
      case _:
        final errors = [
          for (final response in [agents, messages, work, skills, calendar])
            if (response case ErrorResponse(:final error)) error,
        ];
        logw("Could not load Sesori's agent $_agentId", errors.first);
        if (state is! AgentDetailLoaded) emit(const AgentDetailState.loadFailed());
    }
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _activitySubscription.cancel();
    await _statusSubscription.cancel();
    await super.close();
  }
}
