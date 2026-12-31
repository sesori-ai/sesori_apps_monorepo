import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/models/sse_event.dart";
import "../../capabilities/server_connection/request_computer.dart";
import "../../logging/logging.dart";
import "../../repositories/models/pull_request_watch_auto_merge_result.dart";
import "../../repositories/session_repository.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/models/sesori_pull_request.dart";
import "../../services/sesori_agents_service.dart";
import "../../services/sesori_profile_service.dart";
import "sesori_auto_merge_outcome.dart";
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

  /// The newest load that landed; behind [_loads] while one is on its way.
  int _landed = 0;

  /// The newest load, whose outcome a load it replaced reports instead.
  Future<bool>? _latest;

  /// The pull requests as the bridge last listed them.
  List<SesoriPullRequest> _pullRequests = const [];

  /// The computer that listed [_pullRequests].
  OnlyComputer? _listedOn;
  OnlyComputer get _computer => _listedOn ?? _connectionService.currentComputer;

  /// Auto-merge positions sent but not yet answered, by
  /// [sesoriPullRequestKey]. They override [_pullRequests], so a reload that
  /// lands meanwhile does not flick the switch back. Each change's [request]
  /// number tells its answer whether a newer change followed.
  final Map<String, ({bool enabled, int request})> _pendingAutoMerge = {};
  int _autoMergeRequests = 0;

  /// The newest auto-merge change of each pull request, by
  /// [sesoriPullRequestKey]. The next one starts once it settles, so an older
  /// change never reaches a session after a newer one.
  final Map<String, Future<SesoriAutoMergeOutcome>> _autoMergeChanges = {};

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
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => null,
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
      _landed = ++_loads;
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
    final askedOn = _connectionService.currentComputer;
    final pullRequests = await _agentsService.loadPullRequests(profileId: profileId);
    if (isClosed) return true;
    // A newer load replaced this one; its outcome is the one that shows.
    if (load != _loads) return await _latest ?? true;
    _landed = load;
    switch (pullRequests) {
      case SuccessResponse(:final data):
        _pullRequests = data;
        _listedOn = askedOn;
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
  /// sessions that watch it, one after another, stopping at the first that
  /// does not take it. The switch moves at once; the bridge's answers decide
  /// where it ends. Turning it on for a ready pull request merges it, and a
  /// failed merge puts the switch back. A change starts once the one before
  /// it settles, and a newer change makes it stop sending.
  Future<SesoriAutoMergeOutcome> setAutoMerge({required SesoriPullRequest pullRequest, required bool enabled}) async {
    final key = sesoriPullRequestKey(pullRequest: pullRequest);
    final pending = (enabled: enabled, request: ++_autoMergeRequests);
    final profileChanges = _profileChanges;
    _pendingAutoMerge[key] = pending;
    _emitChanged();
    Future<SesoriAutoMergeOutcome> send() => _sendAutoMerge(
      key: key,
      pending: pending,
      profileChanges: profileChanges,
      pullRequest: pullRequest,
      enabled: enabled,
    );
    final change = switch (_autoMergeChanges[key]) {
      null => send(),
      final previous => previous.then((_) => send()),
    };
    _autoMergeChanges[key] = change;
    final outcome = await change;
    _autoMergeChanges.removeWhere((_, latest) => identical(latest, change));
    return outcome;
  }

  Future<SesoriAutoMergeOutcome> _sendAutoMerge({
    required String key,
    required ({bool enabled, int request}) pending,
    required int profileChanges,
    required SesoriPullRequest pullRequest,
    required bool enabled,
  }) async {
    final SesoriPullRequest(:watch, :sessionId, :otherSessionIds) = pullRequest;
    final sessionIds = [sessionId, ...otherSessionIds];
    final computer = _computer;
    var confirmed = 0;
    SesoriAutoMergeOutcome? stopped;
    for (final id in sessionIds) {
      // A newer change, or another profile, takes over from here.
      if (isClosed || profileChanges != _profileChanges || _pendingAutoMerge[key] != pending) break;
      stopped = _autoMergeFailure(
        answer: await _sessionRepository.setPullRequestWatchAutoMerge(
          computer: computer,
          sessionId: id,
          repository: watch.repository,
          number: watch.number,
          enabled: enabled,
        ),
        watch: watch,
        enabled: enabled,
      );
      if (stopped != null) break;
      confirmed++;
    }
    final outcome =
        stopped ?? (confirmed == sessionIds.length ? const SesoriAutoMergeChanged() : const SesoriAutoMergeReplaced());
    // A profile switch meanwhile already left this list behind.
    if (isClosed || profileChanges != _profileChanges) return outcome;
    // Every answer lands, newest or not: the bridge has taken it. When every
    // session took the change they all read [enabled]; a partial change is
    // on while any session is, so it never shows off while the bridge merges.
    final bool? changedTo = confirmed == sessionIds.length
        ? enabled
        : confirmed > 0 && enabled
        ? true
        : null;
    if (changedTo != null) {
      _pullRequests = [
        for (final listed in _pullRequests)
          if (sesoriPullRequestKey(pullRequest: listed) == key)
            listed.copyWith(watch: listed.watch.copyWith(autoMerge: changedTo))
          else
            listed,
      ];
    }
    // A change that stopped partway leaves the sessions as the bridge has
    // them, which a reload shows. A load asked for before the change landed
    // would put the old position back, so a newer one replaces it.
    if (stopped != null || _landed != _loads) unawaited(_load());
    // A newer change owns the switch until its own answer settles it.
    if (_pendingAutoMerge[key] != pending) {
      _emitChanged();
      return switch (outcome) {
        SesoriAutoMergeNotMerged() || SesoriAutoMergeNotWatched() => outcome,
        SesoriAutoMergeChanged() ||
        SesoriAutoMergeReplaced() ||
        SesoriAutoMergeFailed() => const SesoriAutoMergeReplaced(),
      };
    }
    _pendingAutoMerge.remove(key);
    _emitChanged();
    return outcome;
  }

  /// Why [answer] stops a change of [watch]'s auto-merge, or null when its
  /// session took it.
  SesoriAutoMergeOutcome? _autoMergeFailure({
    required PullRequestWatchAutoMergeResult answer,
    required SessionPullRequestWatch watch,
    required bool enabled,
  }) {
    switch (answer) {
      case PullRequestWatchAutoMergeUpdated(:final session):
        final watched = session.pullRequestWatches.any(
          (listed) => listed.repository == watch.repository && listed.number == watch.number,
        );
        return watched ? null : const SesoriAutoMergeNotWatched();
      case PullRequestWatchAutoMergeNotMerged(:final reason, :final detail):
        return SesoriAutoMergeNotMerged(reason: reason, detail: detail);
      case PullRequestWatchAutoMergeFailure(:final error):
        loge("Failed to turn auto-merge ${enabled ? "on" : "off"} for ${watch.repository}#${watch.number}", error);
        return const SesoriAutoMergeFailed();
    }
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
    final computer = _computer;
    final responses = await [
      for (final id in [sessionId, ...otherSessionIds])
        _sessionRepository.stopPullRequestWatch(
          computer: computer,
          sessionId: id,
          repository: watch.repository,
          number: watch.number,
        ),
    ].wait;
    var stopped = true;
    for (final response in responses) {
      if (response case ErrorResponse(:final error)) {
        loge("Failed to stop watching ${watch.repository}#${watch.number}", error);
        stopped = false;
      }
    }
    // A profile switch meanwhile already left this list behind.
    if (isClosed || profileChanges != _profileChanges) return stopped;
    _stopping.remove(key);
    // Sessions that started watching it after the stop was sent still do.
    var kept = false;
    if (stopped) {
      final sent = {sessionId, ...otherSessionIds};
      final remaining = <SesoriPullRequest>[];
      for (final listed in _pullRequests) {
        if (sesoriPullRequestKey(pullRequest: listed) != key) {
          remaining.add(listed);
          continue;
        }
        final left = [listed.sessionId, ...listed.otherSessionIds].where((id) => !sent.contains(id)).toList();
        if (left case [final first, ...final rest]) {
          kept = true;
          remaining.add(listed.copyWith(sessionId: first, otherSessionIds: rest));
        }
      }
      _pullRequests = remaining;
    }
    // A refused stop may have ended some sessions' watches, and a kept row
    // shows a stopped session's watch, which a reload sets right. A load
    // asked for before the stop landed would bring the row back, so a newer
    // one replaces it.
    if (!stopped || kept || _landed != _loads) unawaited(_load());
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
