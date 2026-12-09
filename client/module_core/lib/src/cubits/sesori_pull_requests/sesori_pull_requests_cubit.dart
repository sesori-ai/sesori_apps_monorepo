import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/models/sse_event.dart";
import "../../logging/logging.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/sesori_agents_service.dart";
import "../../services/sesori_profile_service.dart";
import "sesori_pull_requests_state.dart";

/// The pull requests the open profile's orchestrator and agents watch, for
/// its PRs page and for whether Sesori's home offers that page. It loads
/// again on every connect, when another profile opens, and when a watch
/// starts, changes or ends.
class SesoriPullRequestsCubit({
  required final SesoriProfileService _profileService,
  required final SesoriAgentsService _agentsService,
  required final ConnectionService _connectionService,
}) extends Cubit<SesoriPullRequestsState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;
  late final StreamSubscription<SseEvent> _changesSubscription;

  /// The open profile's id, or null while the computer has none.
  String? _profileId;

  /// Bumped by every load, so only the newest one lands.
  int _loads = 0;

  /// The newest load, whose outcome a load it replaced reports instead.
  Future<bool>? _latest;

  this : super(const SesoriPullRequestsState.loading(showedTab: false)) {
    _computerSubscription = _profileService.computer.listen(_onComputer);
    // Changes made while the app was away are not replayed.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => unawaited(_load()));
    _changesSubscription = _connectionService.events
        .where((event) => event.data is SesoriPullRequestWatchesChanged)
        .listen((_) => unawaited(_load()));
  }

  /// Loads the list again, such as after a failed first load. False when the
  /// load failed while a list kept showing, for the page to say so; a failed
  /// first load shows as [SesoriPullRequestsLoadFailed] instead.
  Future<bool> refresh() {
    if (state case SesoriPullRequestsLoadFailed(:final showedTab)) {
      emit(SesoriPullRequestsState.loading(showedTab: showedTab));
    }
    return _load();
  }

  void _onComputer(SesoriComputerState computer) {
    final profileId = switch (computer) {
      SesoriComputerReady(:final openProfile) => openProfile.id,
      _ => null,
    };
    if (profileId == _profileId) return;
    _profileId = profileId;
    emit(SesoriPullRequestsState.loading(showedTab: profileId != null && state.showsTab));
    // A load still on its way belongs to the profile that closed.
    if (profileId == null) {
      _loads++;
      _latest = null;
      return;
    }
    unawaited(_load());
  }

  /// False when the load failed while a list kept showing.
  Future<bool> _load() => _latest = _loadOnce();

  Future<bool> _loadOnce() async {
    final profileId = _profileId;
    if (profileId == null) return true;
    final load = ++_loads;
    final pullRequests = await _agentsService.loadPullRequests(profileId: profileId);
    if (isClosed) return true;
    // A newer load replaced this one; its outcome is the one that shows.
    if (load != _loads) return await _latest ?? true;
    switch (pullRequests) {
      case SuccessResponse(:final data):
        emit(SesoriPullRequestsState.loaded(pullRequests: data));
        return true;
      case ErrorResponse(:final error):
        logw("Could not load the pull requests of Sesori profile $profileId", error);
        if (state is SesoriPullRequestsLoaded) return false;
        emit(SesoriPullRequestsState.loadFailed(showedTab: state.showsTab));
        return true;
    }
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _statusSubscription.cancel();
    await _changesSubscription.cancel();
    await super.close();
  }
}
