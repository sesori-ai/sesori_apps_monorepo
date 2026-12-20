import "dart:async";
import "dart:math";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show ParallelLock;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/project_activity.dart";
import "../repositories/models/project_activity_evidence.dart";
import "../repositories/project_activity_repository.dart";
import "../repositories/project_repository.dart";

class ProjectActivityService({
  required final ProjectRepository _projectRepository,
  required final ProjectActivityRepository _projectActivityRepository,
  required final int Function() _now,
}) {
  final StreamController<ProjectActivityChange> _changes = StreamController<ProjectActivityChange>.broadcast();

  final ParallelLock _writeLock = ParallelLock(maxParallelOperations: 1);
  bool _disposing = false;

  Stream<ProjectActivityChange> get changes => _changes.stream;

  Future<List<ProjectSummary>> getProjects() {
    return _projectRepository.getProjects();
  }

  Future<Project> openProject({required String path}) async {
    final target = await _projectRepository.resolveProjectOpenTarget(path: path);
    return await _serialize(() async {
      final result = await _projectRepository.persistOpenedProject(
        target: target,
        observedAt: _now(),
      );
      if (result.updatedAtAdvanced) {
        _emit(
          projectId: result.committedProject.id,
          updatedAt: result.committedActivity.updated,
        );
      }
      return await _projectRepository.mapOpenedProject(
        project: result.committedProject,
        committedActivity: result.committedActivity,
      );
    });
  }

  Future<void> handleEvent({required SesoriSseEvent event}) async {
    switch (event) {
      case SesoriMessageUpdated(:final info):
        final int? occurredAt;
        switch (info) {
          case MessageUser(:final time):
            occurredAt = time?.created ?? _now();
          case MessageAssistant(:final time):
            occurredAt = time?.completed;
            if (occurredAt == null) return;
          case MessageError(:final time):
            occurredAt = time?.completed ?? time?.created ?? _now();
        }
        await _touchStoredSession(sessionId: info.sessionID, occurredAt: occurredAt);
      case SesoriQuestionAsked(:final sessionID, :final displaySessionId) ||
          SesoriQuestionReplied(:final sessionID, :final displaySessionId) ||
          SesoriQuestionRejected(:final sessionID, :final displaySessionId) ||
          SesoriPermissionAsked(:final sessionID, :final displaySessionId) ||
          SesoriPermissionReplied(:final sessionID, :final displaySessionId):
        if (displaySessionId != null) return;
        await _touchStoredSession(sessionId: sessionID, occurredAt: _now());
      case SesoriServerConnected() ||
          SesoriServerHeartbeat() ||
          SesoriServerInstanceDisposed() ||
          SesoriGlobalDisposed() ||
          SesoriCatalogImportProgress() ||
          SesoriPluginManagementChanged() ||
          SesoriMcpInventoryChanged() ||
          SesoriMcpAuthenticationChanged() ||
          SesoriScheduledTasksChanged() ||
          SesoriPullRequestWatchesChanged() ||
          SesoriWorkListChanged() ||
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
          SesoriSessionHistoryRefreshed() ||
          SesoriSessionPromptSettled() ||
          SesoriSessionPromptDefaultsChanged() ||
          SesoriSessionEditsAutoAccepted() ||
          SesoriSessionStatus() ||
          SesoriCommandExecuted() ||
          SesoriSessionQueuedPrompts() ||
          SesoriMessageRemoved() ||
          SesoriMessagePartUpdated() ||
          SesoriMessagePartDelta() ||
          SesoriMessagePartRemoved() ||
          SesoriPermissionUpdated() ||
          SesoriTodoUpdated() ||
          SesoriProjectsSummary() ||
          SesoriProjectUpdated() ||
          SesoriVcsBranchUpdated() ||
          SesoriSessionUnseenChanged() ||
          SesoriFileEdited() ||
          SesoriInstallationUpdateAvailable() ||
          SesoriTuiToastShow():
        return;
    }
  }

  Future<void> _touchStoredSession({required String sessionId, required int occurredAt}) {
    return _serialize(() async {
      final stored = await _projectRepository.getStoredSessionActivity(sessionId: sessionId);
      if (stored == null) return;
      final activity = ProjectTime(
        created: stored.activity.created,
        updated: max(stored.activity.updated, occurredAt),
      );
      if (activity == stored.activity) return;
      await _projectRepository.writeActivity(projectId: stored.projectId, activity: activity);
      if (activity.updated > stored.activity.updated) {
        _emit(projectId: stored.projectId, updatedAt: activity.updated);
      }
    });
  }

  Future<void> reconcile({required String? pluginId}) async {
    final pluginIds = pluginId == null ? _projectActivityRepository.operationalPluginIds : <String>{pluginId};
    await Future.wait(pluginIds.map(_reconcileSource));
  }

  Future<void> _reconcileSource(String pluginId) async {
    try {
      final observation = await _projectActivityRepository.listProjectActivityEvidence(pluginId: pluginId);
      if (observation == null) return;
      await _serialize(() => _mergeEvidence(observation));
    } on Object catch (error, stackTrace) {
      Log.w("Project activity reconciliation failed for plugin $pluginId", error, stackTrace);
    }
  }

  Future<void> _mergeEvidence(ProjectActivityObservation observation) async {
    final evidence = observation.evidence;
    final storedActivities = await _projectRepository.getActivities(
      projectIds: {for (final item in evidence) item.projectId},
    );
    final updates = <String, ProjectTime>{};
    final advances = <ProjectActivityChange>[];

    for (final item in evidence) {
      final activity = _reconciledActivity(
        current: storedActivities[item.projectId],
        evidence: item,
      );
      if (activity == null) continue;
      final current = storedActivities[item.projectId];
      if (activity == current) continue;
      updates[item.projectId] = activity;
      if (current == null || activity.updated > current.updated) {
        advances.add(ProjectActivityChange(projectId: item.projectId, updatedAt: activity.updated));
      }
    }

    if (updates.isEmpty) return;
    await _projectActivityRepository.commitActivities(
      observation: observation,
      activities: {
        for (final entry in updates.entries)
          entry.key: (
            createdAt: entry.value.created,
            updatedAt: entry.value.updated,
          ),
      },
    );
    for (final change in advances) {
      _emit(projectId: change.projectId, updatedAt: change.updatedAt);
    }
  }

  ProjectTime? _reconciledActivity({
    required ProjectTime? current,
    required ProjectActivityEvidence evidence,
  }) {
    int? createdAt;
    int? updatedAt;

    final direct = evidence.pluginActivity;
    if (direct != null) {
      createdAt = direct.createdAt;
      updatedAt = direct.updatedAt;
    }
    for (final session in evidence.sessionActivities) {
      createdAt = createdAt == null ? session.created : min(createdAt, session.created);
      updatedAt = updatedAt == null ? session.updated : max(updatedAt, session.updated);
    }
    if (createdAt == null || updatedAt == null) return null;
    if (current != null) {
      createdAt = min(current.created, createdAt);
      updatedAt = max(current.updated, updatedAt);
    }
    return ProjectTime(created: createdAt, updated: updatedAt);
  }

  Future<T> _serialize<T>(Future<T> Function() operation) {
    if (_disposing) {
      return Future<T>.error(StateError("ProjectActivityService is disposed"));
    }
    return _writeLock.use(operation: operation);
  }

  void _emit({required String projectId, required int updatedAt}) {
    _changes.add(ProjectActivityChange(projectId: projectId, updatedAt: updatedAt));
  }

  Future<void> dispose() async {
    if (_disposing) return;
    _disposing = true;
    await _writeLock.idle;
    await _changes.close();
  }
}
