import "dart:async";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/target_bridge_change_tracker.dart";
import "../errors/api_error_remote_failure_x.dart";
import "../foundation/models/product_analytics/product_analytics_event.dart";
import "../logging/logging.dart";
import "../repositories/models/analytics_delivery_result.dart";
import "catalog_rescan_service.dart";
import "loaded_state_analytics_reporter.dart";
import "models/project_list_state.dart";
import "models/session_activity_info.dart";
import "product_analytics_service.dart";
import "project_list_service.dart";
import "registered_bridges_service.dart";
import "session_unseen_tracker.dart";
import "sse_event_tracker.dart";

@visibleForTesting
const initialProjectLoadConnectionWaitTimeout = Duration(seconds: 15);

/// The waits before each automatic reload after a load fails while the bridge
/// stays reachable. No project screen offers a retry any more, so without these
/// the list stays failed until the connection changes.
@visibleForTesting
const failedLoadRetryDelays = [Duration(seconds: 2), Duration(seconds: 10), Duration(seconds: 30)];

enum _ProjectFetchOutcome() {
  applied,
  failed,
  superseded,
}

/// Project inventory and its existing operations, scoped to a route or cockpit.
/// The caller owns this factory instance; presentation adapters only observe it.
@injectable
class ProjectInventoryService({
  required final ConnectionService _connectionService,
  required final SseEventTracker _sseEventTracker,
  required final ProjectListService _projectListService,
  required final SessionUnseenTracker _sessionUnseenTracker,
  required final RegisteredBridgesService _registeredBridgesService,
  required final ProductAnalyticsService _productAnalyticsService,
  required final FailureReporter _failureReporter,
  required final CatalogRescanService _catalogRescanService,
}) {
  // Keep optimistic intents and completed reads visible before their callers resume.
  final BehaviorSubject<ProjectListState> _state = BehaviorSubject.seeded(const ProjectListState.loading(), sync: true);
  final CompositeSubscription _subscriptions = CompositeSubscription();
  late final LoadedStateAnalyticsReporter _loadedStateAnalyticsReporter;

  ProjectListState get state => _state.value;
  ValueStream<ProjectListState> get stateStream => _state.stream;

  this {
    _loadedStateAnalyticsReporter = LoadedStateAnalyticsReporter.projectInventory(
      productAnalyticsService: _productAnalyticsService,
    );
    unawaited(_loadInitialProjects());

    // 1. Immediate session activity updates (no API call).
    _subscriptions.add(
      _sseEventTracker.sessionActivity.listen(_onSessionActivityUpdated),
    );

    // 1a. Immediate project timestamp updates from SSE events (no API call).
    _subscriptions.add(
      _sseEventTracker.projectTimestampUpdates.listen(_onProjectTimestampUpdated),
    );

    // 1a1. Projects opened elsewhere. The tracker's map is cumulative, so
    //      pairwise() isolates the projects each update advanced; an unlisted
    //      entry left in the map does not re-read the list on every later
    //      update for some other project.
    _subscriptions.add(
      _sseEventTracker.projectTimestampUpdates.pairwise().listen(
        (pair) => _onProjectTimestampsAdvanced(previous: pair.first, current: pair.last),
      ),
    );

    // 1a2. A committed catalog import raises no list invalidation of its own.
    _subscriptions.add(_catalogRescanService.catalogChanged.listen((_) => _onCatalogChanged()));

    // 1b. Session list-state updates reorder running projects (no API call).
    _subscriptions.add(
      _sessionUnseenTracker.sessionUnseen.listen((_) => _onSessionListStateUpdated()),
    );

    // 4. Connection reconnect: silent refresh when connection is restored.
    //    skip(1) ignores the BehaviorSubject replay of the current status —
    //    we only want to react to actual transitions (e.g. disconnected → connected).
    _subscriptions.add(
      _connectionService.status.skip(1).listen(_onConnectionStatusChanged),
    );

    // 5. Stale reconnect: refresh when the relay detects stale state.
    _subscriptions.add(
      _connectionService.dataMayBeStale.listen((_) => _onStaleReconnect()),
    );
  }

  void reportNeedHelpMenuOpened({required OnboardingSurface surface}) {
    _reportProductEvent(event: ProductAnalyticsEvent.needHelpMenuOpened(surface: surface));
  }

  void reportSupportLinkOpened({required SupportChannel channel, required OnboardingSurface surface}) {
    _reportProductEvent(
      event: ProductAnalyticsEvent.supportLinkOpened(channel: channel, surface: surface),
    );
  }

  void reportWhyBridgeOpened({required OnboardingSurface surface}) {
    _reportProductEvent(event: ProductAnalyticsEvent.whyBridgeOpened(surface: surface));
  }

  void reportInstallCommandCopied({
    required BridgeInstallMethod method,
    required BridgeInstallOs os,
    required OnboardingSurface surface,
  }) {
    _reportProductEvent(
      event: ProductAnalyticsEvent.installCommandCopied(method: method, os: os, surface: surface),
    );
  }

  void reportInstallCommandShared({
    required BridgeInstallMethod method,
    required BridgeInstallOs os,
    required OnboardingSurface surface,
  }) {
    _reportProductEvent(
      event: ProductAnalyticsEvent.installCommandShared(method: method, os: os, surface: surface),
    );
  }

  void reportRunCommandCopied({required OnboardingSurface surface}) {
    _reportProductEvent(event: ProductAnalyticsEvent.runCommandCopied(surface: surface));
  }

  void reportRunCommandShared({required OnboardingSurface surface}) {
    _reportProductEvent(event: ProductAnalyticsEvent.runCommandShared(surface: surface));
  }

  void reportDesktopLinkCopied({required OnboardingSurface surface}) {
    _reportProductEvent(event: ProductAnalyticsEvent.desktopLinkCopied(surface: surface));
  }

  void reportDesktopLinkShared({required OnboardingSurface surface}) {
    _reportProductEvent(event: ProductAnalyticsEvent.desktopLinkShared(surface: surface));
  }

  void _reportProductEvent({required ProductAnalyticsEvent event}) {
    unawaited(
      _productAnalyticsService.logEvent(event: event, occurredAtUtc: DateTime.now().toUtc()).then<void>((result) {
        if (result == AnalyticsDeliveryResult.failed && _productAnalyticsService.state.isActive) {
          logw("Failed to deliver onboarding analytics event");
        }
      }),
    );
  }

  void _onSessionActivityUpdated(Map<String, Map<String, SessionActivityInfo>> activityByProjectId) {
    if (_state.isClosed) return;
    if (state case final ProjectListLoaded loaded) {
      _emitOrdered(loaded: loaded, projects: loaded.projects, activityByProjectId: activityByProjectId);
    }
  }

  void _onSessionListStateUpdated() {
    if (_state.isClosed) return;
    if (state case final ProjectListLoaded loaded) {
      _emitOrdered(
        loaded: loaded,
        projects: loaded.projects,
        activityByProjectId: _sseEventTracker.currentSessionActivity,
      );
    }
  }

  void _onProjectTimestampUpdated(Map<String, int> timestampByProjectId) {
    try {
      if (_state.isClosed) return;
      if (state case final ProjectListLoaded loaded) {
        final merged = _projectListService.mergeTimestampUpdates(
          projects: loaded.projects,
          timestampByProjectId: timestampByProjectId,
        );
        if (!merged.changed) return;

        _emitOrdered(
          loaded: loaded,
          projects: merged.projects,
          activityByProjectId: _sseEventTracker.currentSessionActivity,
        );
      }
    } catch (e, st) {
      loge("Project timestamp update handler error", e, st);
      unawaited(
        _failureReporter
            .recordFailure(
              error: e,
              stackTrace: st,
              uniqueIdentifier: "project_list_timestamp_update",
              fatal: false,
              reason: "Failed to handle project timestamp update",
              information: [timestampByProjectId.toString()],
            )
            .catchError((Object error, StackTrace stackTrace) {
              loge("Failed to report project timestamp update error", error, stackTrace);
            }),
      );
    }
  }

  /// The timestamp merge can only move listed projects. An update for a project
  /// the list does not hold means the bridge opened, created or unhid it,
  /// possibly on another surface, or that a hidden project saw activity. Read the
  /// list again: it then holds the project, so its sessions can be listed.
  /// Forced, so a read started before the bridge committed
  /// the project cannot stand in for one started after.
  void _onProjectTimestampsAdvanced({required Map<String, int> previous, required Map<String, int> current}) {
    if (_state.isClosed) return;
    if (state case ProjectListLoaded(:final projects)) {
      final listedIds = {for (final project in projects) project.id};
      final advancedUnlisted = current.entries.any(
        (entry) => entry.value != previous[entry.key] && !listedIds.contains(entry.key),
      );
      if (advancedUnlisted) unawaited(_refreshProjects(force: true, catalogRefresh: false));
    }
  }

  /// Whether the bridge (the user's computer) is currently unreachable. With
  /// nothing loaded, the bridge-disconnected flow (setup onboarding or "turn
  /// on your bridge") is surfaced; a non-empty loaded list is kept instead.
  /// `ConnectionLost` is excluded: the list stays loaded so the inline
  /// connection banner (with its reconnect action) owns that state.
  bool get _isBridgeUnavailable => switch (_connectionService.currentStatus) {
    ConnectionDisconnected() || ConnectionBridgeOffline() => true,
    ConnectionConnected() || ConnectionReconnecting() || ConnectionLost() => false,
  };

  final TargetBridgeChangeTracker _targetChange = TargetBridgeChangeTracker(
    initialStatus: _connectionService.currentStatus,
  );

  void _onConnectionStatusChanged(ConnectionStatus status) {
    logd("[ProjectList] connection status: ${status.runtimeType}");
    if (_state.isClosed) return;
    // A connection change drives its own reload, which starts the retries over.
    _cancelFailedLoadRetries();
    if (_targetChange.changed(status: status)) {
      // Another computer: supersede reads from the previous one and load the
      // new list exactly as a first load does, waiting for its connection.
      _fetchGeneration++;
      _loadedStateAnalyticsReporter.clearCurrentOccurrence();
      _emit(state: const ProjectListState.loading());
      unawaited(_loadInitialProjects());
      return;
    }
    switch (status) {
      case ConnectionConnected():
        // A reconnect driven by reconnectBridge (the onboarding pull-to-
        // refresh) already owns the reload. Connecting emits this very
        // ConnectionConnected transition synchronously, so without this guard
        // we'd fire a second, non-coalesced fetch and flash a full-screen
        // loading state over the onboarding. Defer to reconnectBridge.
        if (_reconnectBridgeInFlight) break;
        switch (state) {
          case ProjectListLoaded():
            unawaited(refreshProjects());
          case ProjectListFailed():
          case ProjectListBridgeDisconnected():
            unawaited(loadProjects());
          case ProjectListLoading():
            break; // Load already in progress.
        }
      // The relay connection is fully torn down — nothing is reachable and no
      // banner represents this state, so surface the bridge-disconnected flow.
      case ConnectionDisconnected():
        unawaited(_emitBridgeDisconnected(fetchGeneration: null));
      case ConnectionBridgeOffline():
        // A non-empty loaded list stays browsable while the bridge is offline —
        // the top-nav connection banner owns the messaging. The full-screen
        // bridge-disconnected flow is reserved for when there is nothing to
        // show (launch before the bridge starts, or an empty list whose
        // onboarding checklist would contradict an offline banner).
        if (state case ProjectListLoaded(:final projects) when projects.isNotEmpty) break;
        unawaited(_emitBridgeDisconnected(fetchGeneration: null));
      // Keep the current UI. A loaded list keeps hosting the inline connection
      // banner, which owns the ConnectionLost reconnect action;
      // ConnectionReconnecting is a brief transient.
      case ConnectionReconnecting():
      case ConnectionLost():
        break;
    }
  }

  /// Emits [ProjectListBridgeDisconnected], resolving whether the account has
  /// any registered bridges so the UI can pick the right recovery flow (set
  /// up a bridge vs. turn the existing one on).
  ///
  /// The lookup is async, so the bridge may have come back while it was in
  /// flight — in that case the connected transition owns the next state and
  /// this emit is skipped. Presentation adapters deduplicate equal states.
  ///
  /// Which machine the recovery view is trying to reach is resolved separately
  /// by `BridgeIdentityCubit`, so this state is never held back by that fetch.
  Future<void> _emitBridgeDisconnected({required int? fetchGeneration}) async {
    final hasRegisteredBridges = await _registeredBridgesService.hasRegisteredBridges();
    if (_state.isClosed) return;
    if (fetchGeneration != null && fetchGeneration != _fetchGeneration) return;
    if (!_isBridgeUnavailable) return;
    _loadedStateAnalyticsReporter.clearCurrentOccurrence();
    _emit(state: ProjectListState.bridgeDisconnected(hasRegisteredBridges: hasRegisteredBridges));
  }

  void _onStaleReconnect() {
    if (_state.isClosed) return;
    if (state case final ProjectListLoaded loaded) {
      _emit(state: loaded.copyWith(isRefreshing: true));
      unawaited(
        refreshProjects().whenComplete(() {
          if (_state.isClosed) return;
          final current = state;
          if (current is ProjectListLoaded) {
            _emit(state: current.copyWith(isRefreshing: false));
          }
        }),
      );
    }
  }

  Future<void> loadProjects() async {
    _loadedStateAnalyticsReporter.clearCurrentOccurrence();
    _emit(state: const ProjectListState.loading());
    await _fetchProjects(silent: false, catalogRefresh: false);
  }

  Future<void> _loadInitialProjects() async {
    await _prepareInitialConnection();
    if (_state.isClosed) return;
    if (_isBridgeUnavailable) {
      await _emitBridgeDisconnected(fetchGeneration: null);
      return;
    }
    await _fetchProjects(silent: false, catalogRefresh: false);
  }

  Future<void> _prepareInitialConnection() async {
    switch (_connectionService.currentStatus) {
      case ConnectionConnected():
      case ConnectionLost():
      case ConnectionBridgeOffline():
        return;
      case ConnectionDisconnected():
        await _connectionService.connectWithFreshAuthToken();
      case ConnectionReconnecting():
        await _waitForInitialConnectionIfNeeded();
    }
  }

  Future<void> _waitForInitialConnectionIfNeeded() async {
    switch (_connectionService.currentStatus) {
      case ConnectionConnected():
      case ConnectionLost():
      case ConnectionBridgeOffline():
        return;
      case ConnectionDisconnected():
      case ConnectionReconnecting():
        break;
    }

    try {
      await _connectionService.status
          .where(
            (status) => status is ConnectionConnected || status is ConnectionLost || status is ConnectionBridgeOffline,
          )
          .first
          .timeout(initialProjectLoadConnectionWaitTimeout);
    } on TimeoutException catch (_) {
      logw("Initial project load continuing before relay connection is ready");
    }
  }

  /// True while [reconnectBridge] is re-establishing the connection. The
  /// connection-status listener ([_onConnectionStatusChanged]) defers its own
  /// reload to reconnectBridge during this window — see the guard there.
  bool _reconnectBridgeInFlight = false;

  /// In-flight bridge reconnect, used for coalescing.
  Future<void>? _activeReconnect;

  /// Re-attempts to reach the bridge from the disconnected state. Recovery from
  /// [ProjectListBridgeDisconnected] is otherwise passive — it waits for a
  /// [ConnectionConnected] transition that, for a never-connected bridge
  /// ([ConnectionDisconnected]), may never arrive on its own. This actively
  /// re-establishes the connection, then reloads.
  ///
  /// Does not emit a loading state: the caller (a [RefreshIndicator]) shows its
  /// own progress, so the disconnected body stays visible until a result is
  /// known.
  ///
  /// Concurrent calls are coalesced: the page's pull-to-refresh and the offline
  /// body's Reconnect button both land here and neither blocks the other, so a
  /// second attempt would fetch behind the first and release
  /// [_reconnectBridgeInFlight] while the first is still connecting.
  Future<void> reconnectBridge() {
    return _activeReconnect ??= _reconnectBridge().whenComplete(() => _activeReconnect = null);
  }

  /// [_reconnectBridgeInFlight] is held for the whole method so the
  /// ConnectionConnected transition emitted while connecting doesn't also drive
  /// [_onConnectionStatusChanged] into a duplicate (loading-flashing) reload —
  /// reconnectBridge owns the single, silent fetch below.
  Future<void> _reconnectBridge() async {
    _reconnectBridgeInFlight = true;
    try {
      if (_connectionService.currentStatus is ConnectionDisconnected) {
        // No active config yet — establish a fresh connection from scratch.
        await _connectionService.connectWithFreshAuthToken();
      } else {
        // An existing config dropped (e.g. bridge offline) — reconnect it.
        await _connectionService.reconnectAndAwaitOutcome(timeout: const Duration(seconds: 15));
      }
      if (_state.isClosed) return;
      if (_isBridgeUnavailable) {
        await _emitBridgeDisconnected(fetchGeneration: null);
        return;
      }
      await _fetchProjects(silent: false, catalogRefresh: false);
    } finally {
      _reconnectBridgeInFlight = false;
    }
  }

  /// The pending automatic reload after a failed load, and how many have run.
  Timer? _failedLoadRetry;
  int _failedLoadRetryCount = 0;

  /// Reloads after [failedLoadRetryDelays]'s next wait, if the list is still
  /// failed and the bridge connected then; after the last one the list stays
  /// failed until the connection changes or someone refreshes.
  void _scheduleFailedLoadRetry() {
    _failedLoadRetry?.cancel();
    final delay = failedLoadRetryDelays.elementAtOrNull(_failedLoadRetryCount);
    if (delay == null) return;
    _failedLoadRetryCount++;
    _failedLoadRetry = Timer(delay, () {
      _failedLoadRetry = null;
      // Any other status reloads by itself once it turns connected.
      if (_connectionService.currentStatus is! ConnectionConnected) return;
      unawaited(_retryFailedLoad());
    });
  }

  void _cancelFailedLoadRetries() {
    _failedLoadRetry?.cancel();
    _failedLoadRetry = null;
    _failedLoadRetryCount = 0;
  }

  /// Reloads a failed list through the shared silent refresh, so an automatic
  /// retry and a manual one join the same request instead of superseding each
  /// other. The read that ends it schedules the next retry ([_runFetchProjects]).
  Future<void> _retryFailedLoad() async {
    if (_state.isClosed || state is! ProjectListFailed) return;
    await _refreshProjects(force: false, catalogRefresh: false);
  }

  /// Reloads a failed list now, in place of the pending automatic retry; does
  /// nothing otherwise.
  Future<void> refreshIfFailed() async {
    if (state is! ProjectListFailed) return;
    _failedLoadRetry?.cancel();
    _failedLoadRetry = null;
    await _retryFailedLoad();
  }

  /// In-flight silent refresh, used for coalescing.
  Future<_ProjectFetchOutcome>? _activeRefresh;

  /// Most recently started read. This is not a coalescing barrier: a refresh
  /// whose response was superseded uses it only to observe the winning result.
  Future<_ProjectFetchOutcome>? _latestFetch;

  /// Monotonically orders list reads so an older response cannot overwrite a
  /// snapshot requested after it.
  int _fetchGeneration = 0;

  /// Durable catalog commits observed by this owner, and the newest commit a
  /// successfully applied list snapshot has covered.
  int _catalogChangeGeneration = 0;
  int _catalogChangeConsumedGeneration = 0;
  bool _catalogRefreshPausedAfterFailure = false;
  Future<void>? _catalogRefresh;

  /// Re-fetches projects without showing the full-screen loading indicator.
  /// Concurrent ordinary calls coalesce onto the current silent refresh.
  Future<bool> refreshProjects() {
    return _awaitRefreshResult(refresh: _refreshProjects(force: false, catalogRefresh: false));
  }

  /// Follow ownership after every completion, including a successor that applied
  /// before another read started but before this waiter resumed.
  Future<bool> _awaitRefreshResult({required Future<_ProjectFetchOutcome> refresh}) async {
    var latest = refresh;
    while (true) {
      final outcome = await latest;
      if (_state.isClosed) return false;
      final winningFetch = _latestFetch;
      if (winningFetch != null && !identical(winningFetch, latest)) {
        latest = winningFetch;
        continue;
      }
      return outcome == _ProjectFetchOutcome.applied;
    }
  }

  Future<_ProjectFetchOutcome> _refreshProjects({
    required bool force,
    required bool catalogRefresh,
  }) {
    final active = _activeRefresh;
    if (!force && active != null) return active;

    late final Future<_ProjectFetchOutcome> refresh;
    refresh = _fetchProjects(silent: true, catalogRefresh: catalogRefresh).whenComplete(() {
      if (identical(_activeRefresh, refresh)) _activeRefresh = null;
    });
    _activeRefresh = refresh;
    return refresh;
  }

  void _emitOrdered({
    required ProjectListLoaded loaded,
    required List<ProjectSummary> projects,
    required Map<String, Map<String, SessionActivityInfo>> activityByProjectId,
  }) {
    final ordered = _projectListService.orderProjects(
      projects: projects,
      activityByProjectId: activityByProjectId,
      listStateByProjectId: _sessionUnseenTracker.currentSessionUnseen,
    );
    _emit(
      state: loaded.copyWith(projects: ordered),
    );
  }

  Future<_ProjectFetchOutcome> _fetchProjects({
    required bool silent,
    required bool catalogRefresh,
  }) {
    final requestGeneration = ++_fetchGeneration;
    final catalogChangeGeneration = _catalogChangeGeneration;
    final fetch = _runFetchProjects(
      silent: silent,
      catalogRefresh: catalogRefresh,
      requestGeneration: requestGeneration,
      catalogChangeGeneration: catalogChangeGeneration,
    );
    _latestFetch = fetch;
    return fetch;
  }

  Future<_ProjectFetchOutcome> _runFetchProjects({
    required bool silent,
    required bool catalogRefresh,
    required int requestGeneration,
    required int catalogChangeGeneration,
  }) async {
    var didApplySnapshot = false;
    try {
      final projectResponse = await _projectListService.listProjects();
      if (_state.isClosed) return _ProjectFetchOutcome.superseded;
      if (requestGeneration != _fetchGeneration) {
        if (projectResponse case ErrorResponse(:final error)) {
          logw(
            "Discarded superseded project list response "
            "(request generation $requestGeneration, current $_fetchGeneration)",
            error,
          );
        }
        return _ProjectFetchOutcome.superseded;
      }

      switch (projectResponse) {
        case SuccessResponse(data: Projects(data: final projects)):
          final mergedProjects = _projectListService
              .mergeTimestampUpdates(
                projects: projects,
                timestampByProjectId: _sseEventTracker.currentProjectTimestampUpdates,
              )
              .projects;
          final sortedProjects = _projectListService.orderProjects(
            projects: mergedProjects,
            activityByProjectId: _sseEventTracker.currentSessionActivity,
            listStateByProjectId: _sessionUnseenTracker.currentSessionUnseen,
          );
          _emit(
            state: ProjectListState.loaded(projects: sortedProjects),
          );
          _loadedStateAnalyticsReporter.reportLoaded(
            isEmpty: sortedProjects.isEmpty,
            occurredAtUtc: DateTime.now().toUtc(),
          );
          _consumeCatalogChangesThrough(generation: catalogChangeGeneration);
          _cancelFailedLoadRetries();
          didApplySnapshot = true;
          return _ProjectFetchOutcome.applied;

        case ErrorResponse(:final error):
          if (silent && state is! ProjectListLoading) {
            logw("Failed to refresh projects: ${error.toString()}");
            return _ProjectFetchOutcome.failed;
          }
          if (_connectionService.currentStatus is ConnectionReconnecting) {
            // The read raced a connection that is still coming up, such as
            // right after switching computers. Wait for it once and read
            // again; a load already waiting on that connection (the switch's
            // own) resumes first and supersedes this one.
            logw("Project list load failed while reconnecting; retrying once connected", error);
            await _waitForInitialConnectionIfNeeded();
            if (_state.isClosed || requestGeneration != _fetchGeneration) {
              return _ProjectFetchOutcome.superseded;
            }
            if (_connectionService.currentStatus is! ConnectionReconnecting) {
              return await _fetchProjects(silent: silent, catalogRefresh: catalogRefresh);
            }
          }
          if (_isBridgeUnavailable) {
            // The fetch failed because the bridge isn't connected — show the
            // bridge-disconnected flow rather than a generic error.
            await _emitBridgeDisconnected(fetchGeneration: requestGeneration);
            if (_state.isClosed || requestGeneration != _fetchGeneration) {
              return _ProjectFetchOutcome.superseded;
            }
          } else {
            loge("Project list load failed", error);
            _loadedStateAnalyticsReporter.clearCurrentOccurrence();
            _emit(state: ProjectListState.failed(reason: error.remoteFailureReason));
          }
          return _ProjectFetchOutcome.failed;
      }
    } finally {
      if (!catalogRefresh && didApplySnapshot) _rearmCatalogRefreshAfterOrdinaryFetch();
      // The one place a retry is scheduled: whichever read ends last, a load,
      // a retry or a catalog read, leaves a failed list with a pending retry.
      if (!_state.isClosed &&
          requestGeneration == _fetchGeneration &&
          state is ProjectListFailed &&
          _failedLoadRetry == null) {
        _scheduleFailedLoadRetry();
      }
    }
  }

  void _onCatalogChanged() {
    if (_state.isClosed) return;
    _catalogChangeGeneration++;
    _catalogRefreshPausedAfterFailure = false;
    _ensureCatalogRefresh();
  }

  void _consumeCatalogChangesThrough({required int generation}) {
    if (generation > _catalogChangeConsumedGeneration) {
      _catalogChangeConsumedGeneration = generation;
    }
  }

  void _ensureCatalogRefresh() {
    if (_state.isClosed ||
        _catalogRefresh != null ||
        _catalogRefreshPausedAfterFailure ||
        _catalogChangeConsumedGeneration >= _catalogChangeGeneration) {
      return;
    }

    late final Future<void> refresh;
    refresh = _drainCatalogRefreshes().whenComplete(() {
      if (!identical(_catalogRefresh, refresh)) return;
      _catalogRefresh = null;
      _ensureCatalogRefresh();
    });
    _catalogRefresh = refresh;
    unawaited(refresh);
  }

  Future<void> _drainCatalogRefreshes() async {
    while (!_state.isClosed && _catalogChangeConsumedGeneration < _catalogChangeGeneration) {
      final targetGeneration = _catalogChangeGeneration;
      late final _ProjectFetchOutcome outcome;
      try {
        outcome = await _refreshProjects(force: true, catalogRefresh: true);
      } on Object catch (error, stackTrace) {
        loge("Catalog-change project refresh failed unexpectedly", error, stackTrace);
        _catalogRefreshPausedAfterFailure = true;
        return;
      }

      if (_catalogChangeConsumedGeneration >= _catalogChangeGeneration) return;
      switch (outcome) {
        case _ProjectFetchOutcome.applied:
        case _ProjectFetchOutcome.superseded:
          continue;
        case _ProjectFetchOutcome.failed:
          if (targetGeneration < _catalogChangeGeneration) continue;
          _catalogRefreshPausedAfterFailure = true;
          return;
      }
    }
  }

  void _rearmCatalogRefreshAfterOrdinaryFetch() {
    if (_state.isClosed || !_catalogRefreshPausedAfterFailure) return;
    _catalogRefreshPausedAfterFailure = false;
    _ensureCatalogRefresh();
  }

  void _emit({required ProjectListState state}) => _state.add(state);

  Future<void> dispose() async {
    _failedLoadRetry?.cancel();
    await _state.close();
    await _subscriptions.dispose();
    await _loadedStateAnalyticsReporter.close();
  }
}
