import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/plugin_api.dart";
import "../api/weekly_allowance_api.dart";
import "../capabilities/server_connection/connection_service.dart";
import "../logging/logging.dart";
import "models/harness_weekly_allowance.dart";

/// The computer login's weekly allowances of the harnesses that report one.
@lazySingleton
class WeeklyAllowanceRepository({
  required final PluginApi _pluginApi,
  required final WeeklyAllowanceApi _api,
  required final ConnectionService _connectionService,
}) {
  /// Display names of the harnesses that report allowances, from the newest
  /// [load]; readings from other harnesses are dropped.
  Map<String, String> _displayNames = const {};

  /// Bumped by every load, so an older one never replaces newer names.
  int _loads = 0;

  /// Empty when no harness reports an allowance or a read fails. A bridge
  /// before weekly allowances declares none, so its missing route is never
  /// called.
  Future<List<HarnessWeeklyAllowance>> load() async {
    final load = ++_loads;
    final plugins = await _pluginApi.listPlugins();
    final Map<String, String> displayNames;
    switch (plugins) {
      case SuccessResponse(:final data):
        displayNames = {
          for (final plugin in data.plugins)
            if (plugin.reportsWeeklyAllowance) plugin.id: plugin.displayName,
        };
      case ErrorResponse(:final error):
        logw("Could not list harnesses for weekly allowances", error);
        displayNames = const {};
    }
    if (load == _loads) _displayNames = displayNames;
    if (displayNames.isEmpty) return const [];
    switch (await _api.list()) {
      case SuccessResponse(:final data):
        return [
          for (final allowance in data.allowances) ?_map(allowance: allowance, displayNames: displayNames),
        ];
      case ErrorResponse(:final error):
        logw("Could not load weekly allowances", error);
        return const [];
    }
  }

  /// New readings, sent after turns.
  Stream<HarnessWeeklyAllowance> get changes => _connectionService.events.expand(
    (event) => switch (event.data) {
      SesoriWeeklyAllowanceChanged(:final allowance) => [?_map(allowance: allowance, displayNames: _displayNames)],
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
      SesoriWorkListChanged() ||
      SesoriInboxCounts() ||
      SesoriProfilesChanged() ||
      SesoriDesktopUpdateChanged() ||
      SesoriDesktopUpdateRestartStarted() ||
      SesoriHostUpdateChanged() ||
      SesoriPluginInstallProgress() ||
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
      SesoriTuiToastShow() => const <HarnessWeeklyAllowance>[],
    },
  );

  HarnessWeeklyAllowance? _map({required WeeklyAllowance allowance, required Map<String, String> displayNames}) {
    final displayName = displayNames[allowance.pluginId];
    final resetsAt = allowance.resetsAt;
    // Only the computer login shows for now.
    if (displayName == null || allowance.accountId != null) return null;
    return HarnessWeeklyAllowance(
      pluginId: allowance.pluginId,
      displayName: displayName,
      percentLeft: (100 - allowance.usedPercent).clamp(0, 100),
      resetsAt: resetsAt == null ? null : DateTime.fromMillisecondsSinceEpoch(resetsAt),
    );
  }
}
