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
import "../../services/models/sesori_computer_state.dart";
import "../../services/models/session_activity_info.dart";
import "../../services/sesori_profile_service.dart";
import "../../services/sse_event_tracker.dart";
import "sesori_work_state.dart";

/// The open profile's Sesori's own work list, read-only. It loads again on
/// every connect, when another profile or a new Sesori opens, each time a
/// turn of Sesori ends, and when the bridge says the list changed, such as a
/// wait that ended or an edit mid-turn. Older bridges never say so.
class SesoriWorkCubit({
  required final SesoriProfileService _profileService,
  required final AgentsRepository _agentsRepository,
  required final SseEventTracker _sseEventTracker,
  required final ConnectionService _connectionService,
}) extends Cubit<SesoriWorkState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<Map<String, Map<String, SessionActivityInfo>>> _activitySubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;
  late final StreamSubscription<SseEvent> _workSubscription;

  /// The computer [_sesori] is on.
  OnlyComputer? _computer;

  /// The open profile's Sesori, or null while there is none to load.
  SesoriOrchestratorSummary? _sesori;

  /// Bumped by every load, so only the newest one lands.
  int _loads = 0;

  /// The session activity last seen, to tell when a turn ends.
  late Map<String, Map<String, SessionActivityInfo>> _activity = _sseEventTracker.currentSessionActivity;

  this : super(const SesoriWorkState.loading()) {
    _computerSubscription = _profileService.computer.listen(_onComputer);
    _activitySubscription = _sseEventTracker.sessionActivity.listen(_onActivity);
    // Changes made while the app was away are not replayed.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => unawaited(_load()));
    _workSubscription = _connectionService.events
        .where(
          (event) => switch (event.data) {
            SesoriWorkListChanged(:final agentId) => agentId == _sesori?.agentId,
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
        .listen((_) => unawaited(_load()));
  }

  /// Loads the list again, such as after a failed first load. False when the
  /// load failed while a list kept showing, for the page to say so; a failed
  /// first load shows as [SesoriWorkLoadFailed] instead.
  Future<bool> refresh() async {
    // Without a Sesori the computer's state failed, so that loads again.
    if (_sesori == null) {
      await _profileService.refresh();
      return true;
    }
    if (state is SesoriWorkLoadFailed) emit(const SesoriWorkState.loading());
    return await _load();
  }

  void _onComputer(SesoriComputerState computer) {
    final (sesori, next) = switch (computer) {
      SesoriComputerReady(openProfile: SesoriProfileSummary(:final orchestrator?)) => (
        orchestrator,
        const SesoriWorkState.loading(),
      ),
      SesoriComputerReady() => (null, const SesoriWorkState.restarting()),
      SesoriComputerPending() => (null, const SesoriWorkState.loading()),
      // Not set up, outdated or failed: say so, with Try again.
      SesoriComputerBridgeOutdated() ||
      SesoriComputerNotSetUp() ||
      SesoriComputerLoadFailed() => (null, const SesoriWorkState.loadFailed()),
    };
    if (sesori != null && sesori.agentId == _sesori?.agentId) return;
    _sesori = sesori;
    if (computer case SesoriComputerReady(:final bridgeId)) _computer = OnlyComputer(bridgeId: bridgeId);
    // A load still on its way belongs to the Sesori that left.
    _loads++;
    emit(next);
    if (sesori != null) unawaited(_load());
  }

  void _onActivity(Map<String, Map<String, SessionActivityInfo>> activity) {
    final previous = _activity;
    _activity = activity;
    final sessionId = _sesori?.sessionId;
    if (sessionId == null) return;
    if (activity.endsTurnOf(previous: previous, sessionIds: [sessionId])) unawaited(_load());
  }

  /// False when the load failed while a list kept showing.
  Future<bool> _load() async {
    final sesori = _sesori;
    final computer = _computer;
    if (sesori == null || computer == null) return true;
    final load = ++_loads;
    final work = await _agentsRepository.loadWork(computer: computer, agentId: sesori.agentId);
    if (isClosed || load != _loads) return true;
    switch (work) {
      case SuccessResponse(data: final work):
        emit(
          SesoriWorkState.loaded(
            openItems: [
              for (final item in work)
                if (item.state is SesoriWorkItemOpen) item,
            ],
            blockedItems: [
              for (final item in work)
                if (item.state is SesoriWorkItemBlocked) item,
            ],
            doneItems: [
              for (final item in work)
                if (item.state is SesoriWorkItemCompleted) item,
            ],
          ),
        );
        return true;
      case ErrorResponse(:final error):
        logw("Could not load Sesori's own work list", error);
        if (state is SesoriWorkLoaded) return false;
        emit(const SesoriWorkState.loadFailed());
        return true;
    }
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _activitySubscription.cancel();
    await _statusSubscription.cancel();
    await _workSubscription.cancel();
    await super.close();
  }
}
