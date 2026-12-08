import "dart:async";

import "package:collection/collection.dart";
import "package:get_it/get_it.dart";
import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/models/sse_event.dart";
import "../capabilities/server_connection/target_bridge_change_tracker.dart";
import "../logging/logging.dart";
import "models/session_activity_info.dart";
import "models/session_sending.dart";

@lazySingleton
class SseEventTracker(
  final ConnectionService _connectionService, {
  required final FailureReporter _failureReporter,
}) with Disposable {
  static const _runningCalculator = ActiveSessionRunningCalculator();

  late final StreamSubscription<SseEvent> _eventSubscription;
  late final StreamSubscription<ConnectionStatus> _connectionStatusSubscription;

  final BehaviorSubject<Map<String, int>> _projectActivity = BehaviorSubject.seeded(const {});

  /// Map of project ID -> (session ID -> activity info).
  final BehaviorSubject<Map<String, Map<String, SessionActivityInfo>>> _sessionActivity = BehaviorSubject.seeded(
    const {},
  );

  /// Map of project ID -> latest updated timestamp from complete
  /// [SesoriProjectUpdated] events seen for every project.
  ///
  /// Only emits complete updates where both the project ID and the activity
  /// time are non-null. Incomplete events are ignored so the stream does not
  /// advance with stale or partial data.
  final BehaviorSubject<Map<String, int>> _projectTimestampUpdates = BehaviorSubject.seeded(const {});

  this {
    _eventSubscription = _connectionService.events.listen(_handleEvent);
    _connectionStatusSubscription = _connectionService.status.listen(_handleConnectionStatus);
  }

  /// Map of project ID -> active session count.
  ///
  /// Only includes projects with active sessions (root sessions only).
  /// Late subscribers immediately receive the latest cached value.
  ValueStream<Map<String, int>> get projectActivity => _projectActivity.stream;

  /// Map of project ID -> (session ID -> activity info).
  ///
  /// Each entry describes a root session that is currently active — either
  /// because its main agent is running, or because it has active child tasks,
  /// or both. Only includes projects with active sessions.
  /// Late subscribers immediately receive the latest cached value.
  ValueStream<Map<String, Map<String, SessionActivityInfo>>> get sessionActivity => _sessionActivity.stream;

  /// The latest session activity map, synchronously available.
  Map<String, Map<String, SessionActivityInfo>> get currentSessionActivity => _sessionActivity.value;

  /// Map of project ID -> latest updated timestamp from complete
  /// [SesoriProjectUpdated] events.
  ///
  /// Late subscribers immediately receive the latest cached value.
  ValueStream<Map<String, int>> get projectTimestampUpdates => _projectTimestampUpdates.stream;

  /// The latest project timestamp update map, synchronously available.
  Map<String, int> get currentProjectTimestampUpdates => _projectTimestampUpdates.value;

  final TargetBridgeChangeTracker _targetChange = TargetBridgeChangeTracker(
    initialStatus: _connectionService.currentStatus,
  );

  void _handleConnectionStatus(ConnectionStatus status) {
    if (_targetChange.changed(status: status)) {
      // Another computer: nothing the previous one reported applies anymore.
      _projectActivity.add(const {});
      _sessionActivity.add(const {});
      _projectTimestampUpdates.add(const {});
      return;
    }
    switch (status) {
      case ConnectionDisconnected():
        if (_projectTimestampUpdates.value.isNotEmpty) {
          _projectTimestampUpdates.add(const {});
        }
      case ConnectionConnected() || ConnectionReconnecting() || ConnectionLost() || ConnectionBridgeOffline():
        break;
    }
  }

  void _handleEvent(SseEvent event) {
    try {
      final data = event.data;
      switch (data) {
        case SesoriProjectsSummary(:final projects):
          _updateActivityFromSummary(projects);
        case SesoriProjectUpdated(:final projectID, :final updatedAt):
          if (projectID != null && updatedAt != null) {
            final currentUpdates = _projectTimestampUpdates.value;
            final currentUpdatedAt = currentUpdates[projectID];
            if (currentUpdatedAt == null || updatedAt > currentUpdatedAt) {
              _projectTimestampUpdates.add({...currentUpdates, projectID: updatedAt});
            }
          }
        case SesoriSessionCreated() ||
            SesoriSessionUpdated() ||
            SesoriSessionDeleted() ||
            SesoriServerConnected() ||
            SesoriServerHeartbeat() ||
            SesoriServerInstanceDisposed() ||
            SesoriGlobalDisposed() ||
            SesoriCatalogImportProgress() ||
            SesoriMcpInventoryChanged() ||
            SesoriMcpAuthenticationChanged() ||
            SesoriScheduledTasksChanged() ||
            SesoriPullRequestWatchesChanged() ||
            SesoriDesktopUpdateChanged() ||
            SesoriPluginManagementChanged() ||
            SesoriPluginInstallProgress() ||
            SesoriPluginAuthenticationProgress() ||
            SesoriSessionOptionsUpdated() ||
            SesoriSessionDiff() ||
            SesoriSessionError() ||
            SesoriSessionCompacted() ||
            SesoriSessionHistoryRefreshed() ||
            SesoriSessionPromptSettled() ||
            SesoriSessionStatus() ||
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
            SesoriCommandExecuted() ||
            SesoriTodoUpdated() ||
            SesoriSessionPromptDefaultsChanged() ||
            SesoriSessionQueuedPrompts() ||
            SesoriSessionEditsAutoAccepted() ||
            SesoriVcsBranchUpdated() ||
            SesoriSessionUnseenChanged() ||
            SesoriFileEdited() ||
            SesoriInstallationUpdateAvailable() ||
            SesoriTuiToastShow():
          break;
      }
    } catch (e, st) {
      loge("SSE event handler error", e, st);
      unawaited(
        _failureReporter
            .recordFailure(
              error: e,
              stackTrace: st,
              uniqueIdentifier: "sse_event_tracker:${event.data.runtimeType.toString()}",
              fatal: false,
              reason: "Failed to handle SSE event in tracker",
              information: [event.data.runtimeType.toString()],
            )
            .catchError((Object error, StackTrace stackTrace) {
              loge("Failed to report SSE event handler error", error, stackTrace);
            }),
      );
    }
  }

  void _updateActivityFromSummary(List<ProjectActivitySummary> projects) {
    final projectMap = <String, int>{};
    final sessionMap = <String, Map<String, SessionActivityInfo>>{};
    for (final summary in projects) {
      if (summary.activeSessions.isNotEmpty) {
        projectMap[summary.id] = summary.activeSessions.length;
        final infoMap = <String, SessionActivityInfo>{};
        for (final session in summary.activeSessions) {
          infoMap[session.id] = SessionActivityInfo(
            mainAgentRunning: session.mainAgentRunning,
            awaitingInput: session.awaitingInput,
            backgroundTaskCount: session.childSessionIds.length + session.backgroundCommands.length,
            backgroundCommands: session.backgroundCommands,
            isRetrying: session.isRetrying,
            isRunning: _runningCalculator.isRunning(session: session),
            lastUserActivityAt: session.lastUserActivityAt,
            updatedAt: session.updatedAt,
            sending: switch (session.sending) {
              ActiveSessionSending(:final targetTitle) => SessionSending(targetTitle: targetTitle),
              null => null,
            },
          );
        }
        sessionMap[summary.id] = infoMap;
      }
    }
    // The bridge repeats a summary that changed nothing; listeners rebuild
    // only on a change.
    const equality = DeepCollectionEquality();
    if (!equality.equals(projectMap, _projectActivity.value)) _projectActivity.add(projectMap);
    if (!equality.equals(sessionMap, _sessionActivity.value)) _sessionActivity.add(sessionMap);
  }

  @override
  Future<void> onDispose() async {
    try {
      await Future.wait([
        _eventSubscription.cancel(),
        _connectionStatusSubscription.cancel(),
      ]);
    } finally {
      await Future.wait([
        _projectActivity.close(),
        _sessionActivity.close(),
        _projectTimestampUpdates.close(),
      ]);
    }
  }
}
