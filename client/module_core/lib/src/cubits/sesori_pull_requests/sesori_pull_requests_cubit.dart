import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/models/sse_event.dart";
import "../../logging/logging.dart";
import "../../repositories/models/pull_request_watch_auto_merge_result.dart";
import "../../repositories/session_repository.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/models/sesori_pull_request.dart";
import "../../services/sesori_agents_service.dart";
import "../../services/sesori_profile_service.dart";
import "sesori_pull_requests_state.dart";

/// The pull requests the open profile's orchestrator and agents watch, for
/// its PRs page and for whether Sesori's home offers that page. It loads
/// again on every connect, when another profile opens, and when a watch
/// starts, changes or ends. The page turns a watch's auto-merge on or off and
/// stops it through here.
class SesoriPullRequestsCubit({
  required final SesoriProfileService _profileService,
  required final SesoriAgentsService _agentsService,
  required final SessionRepository _sessionRepository,
  required final ConnectionService _connectionService,
}) extends Cubit<SesoriPullRequestsState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;
  late final StreamSubscription<SseEvent> _changesSubscription;

  /// The open profile's id, or null while the computer has none.
  String? _profileId;

  /// Bumped by every profile change, so an answer for a list left behind
  /// touches nothing, even after a switch back.
  int _profileChanges = 0;

  /// Bumped by every load, so only the newest one lands.
  int _loads = 0;

  /// The newest load, whose outcome a load it replaced reports instead.
  Future<bool>? _latest;

  /// The pull requests as the bridge last listed them.
  List<SesoriPullRequest> _pullRequests = const [];

  /// Auto-merge positions sent but not yet answered, by
  /// [sesoriPullRequestKey]. They override [_pullRequests], so a reload that
  /// lands meanwhile does not flick the switch back. Each change's [request]
  /// number tells its answer whether a newer change followed.
  final Map<String, ({bool enabled, int request})> _pendingAutoMerge = {};
  int _autoMergeRequests = 0;

  /// Pull requests whose stop is on its way, by [sesoriPullRequestKey]. They
  /// leave the list at once and come back if the stop fails.
  final Set<String> _stopping = {};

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
    _profileChanges++;
    _pullRequests = const [];
    _pendingAutoMerge.clear();
    _stopping.clear();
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
        _pullRequests = data;
        _emitLoaded();
        return true;
      case ErrorResponse(:final error):
        logw("Could not load the pull requests of Sesori profile $profileId", error);
        if (state is SesoriPullRequestsLoaded) return false;
        emit(SesoriPullRequestsState.loadFailed(showedTab: state.showsTab));
        return true;
    }
  }

  /// Turns auto-merge for [pullRequest] on or off on each of the owner's
  /// sessions that watch it. The switch moves at once; the bridge's answer
  /// decides where it ends. Turning it on for a ready pull request merges it,
  /// and a failed merge puts the switch back.
  Future<PullRequestWatchAutoMergeResult> setAutoMerge({
    required SesoriPullRequest pullRequest,
    required bool enabled,
  }) async {
    final key = sesoriPullRequestKey(pullRequest: pullRequest);
    final pending = (enabled: enabled, request: ++_autoMergeRequests);
    _pendingAutoMerge[key] = pending;
    _emitChanged();
    final SesoriPullRequest(:watch, :sessionId, :otherSessionIds) = pullRequest;
    Future<PullRequestWatchAutoMergeResult> setOn({required String sessionId}) =>
        _sessionRepository.setPullRequestWatchAutoMerge(
          sessionId: sessionId,
          repository: watch.repository,
          number: watch.number,
          enabled: enabled,
        );
    var outcome = await setOn(sessionId: sessionId);
    for (final other in otherSessionIds) {
      if (outcome is! PullRequestWatchAutoMergeUpdated) break;
      outcome = await setOn(sessionId: other);
    }
    if (isClosed) return outcome;
    if (outcome case PullRequestWatchAutoMergeFailure(:final error)) {
      logw("Failed to turn auto-merge ${enabled ? "on" : "off"} for ${watch.repository}#${watch.number}", error);
    }
    // A newer change owns the switch until its own answer settles it.
    if (_pendingAutoMerge[key] != pending) return outcome;
    _pendingAutoMerge.remove(key);
    if (outcome case PullRequestWatchAutoMergeUpdated(:final session)) {
      final updated = session.pullRequestWatches.where(
        (listed) => listed.repository == watch.repository && listed.number == watch.number,
      );
      _pullRequests = [
        for (final listed in _pullRequests)
          if (sesoriPullRequestKey(pullRequest: listed) == key && updated.isNotEmpty)
            listed.copyWith(watch: updated.first)
          else
            listed,
      ];
    }
    _emitChanged();
    return outcome;
  }

  /// Stops each of the owner's watches of [pullRequest]. It leaves the list
  /// at once; false means the bridge refused and it is back.
  Future<bool> stop({required SesoriPullRequest pullRequest}) async {
    final key = sesoriPullRequestKey(pullRequest: pullRequest);
    // A stop already on its way answers for this one.
    if (!_stopping.add(key)) return true;
    final profileChanges = _profileChanges;
    _emitChanged();
    final SesoriPullRequest(:watch, :sessionId, :otherSessionIds) = pullRequest;
    final responses = await [
      for (final id in [sessionId, ...otherSessionIds])
        _sessionRepository.stopPullRequestWatch(sessionId: id, repository: watch.repository, number: watch.number),
    ].wait;
    var stopped = true;
    for (final response in responses) {
      if (response case ErrorResponse(:final error)) {
        logw("Failed to stop watching ${watch.repository}#${watch.number}", error);
        stopped = false;
      }
    }
    // A profile switch meanwhile already left this list behind.
    if (isClosed || profileChanges != _profileChanges) return stopped;
    _stopping.remove(key);
    if (stopped) {
      _pullRequests = [
        for (final listed in _pullRequests)
          if (sesoriPullRequestKey(pullRequest: listed) != key) listed,
      ];
    }
    _emitChanged();
    return stopped;
  }

  /// Shows [_pullRequests] again after a change, while a list shows: a
  /// profile switch meanwhile left the old profile's list behind.
  void _emitChanged() {
    if (!isClosed && state is SesoriPullRequestsLoaded) _emitLoaded();
  }

  /// Shows [_pullRequests] with the auto-merge positions and stops still on
  /// their way.
  void _emitLoaded() {
    emit(
      SesoriPullRequestsState.loaded(
        pullRequests: [
          for (final pullRequest in _pullRequests)
            if (!_stopping.contains(sesoriPullRequestKey(pullRequest: pullRequest)))
              switch (_pendingAutoMerge[sesoriPullRequestKey(pullRequest: pullRequest)]) {
                (:final enabled, request: _) => pullRequest.copyWith(
                  watch: pullRequest.watch.copyWith(autoMerge: enabled),
                ),
                null => pullRequest,
              },
        ],
      ),
    );
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _statusSubscription.cancel();
    await _changesSubscription.cancel();
    await super.close();
  }
}
