import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "../repositories/catalog_import_repository.dart";
import "../repositories/home_folder_access_repository.dart";
import "../repositories/models/catalog_import_control.dart";
import "../repositories/sesori_agent_repository.dart";

/// Both triggers discover projects using the same visibility defaults.
/// A rescan bypasses the startup hydration marker, not project hiding.
enum CatalogImportTrigger() {
  automatic,
  rescan,
}

enum CatalogEmptyHydrationPolicy() {
  complete,
  retry,
}

class CatalogImportPluginUnknownException({required final String pluginId}) implements Exception;

class CatalogImportPluginNotEnabledException({required final String pluginId}) implements Exception;

class CatalogImportPluginUnavailableException({required final String pluginId}) implements Exception;

class CatalogImportService({
  required final CatalogImportRepository _repository,
  required final SesoriAgentRepository _sesoriAgents,
  required final HomeFolderAccessRepository _homeAccess,
  required List<String> orderedPluginIds,
  required Map<String, CatalogEmptyHydrationPolicy> emptyHydrationPolicies,
}) {
  final List<String> _orderedPluginIds = List<String>.unmodifiable(orderedPluginIds);
  final Set<String> _knownPluginIds = Set<String>.unmodifiable(orderedPluginIds);
  final Map<String, CatalogEmptyHydrationPolicy> _emptyHydrationPolicies =
      Map<String, CatalogEmptyHydrationPolicy>.unmodifiable(emptyHydrationPolicies);
  final StreamController<CatalogImportProgress> _progressController = StreamController<CatalogImportProgress>.broadcast(
    sync: true,
  );
  final Map<String, CatalogImportControl> _controls = <String, CatalogImportControl>{};
  final Map<String, Future<void>> _operations = <String, Future<void>>{};
  final Map<String, CatalogImportProgress> _latestStatuses = <String, CatalogImportProgress>{};
  bool _disposing = false;
  Future<void>? _drainFuture;

  Stream<CatalogImportProgress> get progress => _progressController.stream;

  /// Whether [pluginId] is one of the bridge's harnesses, imported or not.
  bool knowsPlugin({required String pluginId}) => _knownPluginIds.contains(pluginId);

  List<CatalogImportProgress> get latestStatuses {
    final eligiblePluginIds = _repository.eligiblePluginIds;
    return List<CatalogImportProgress>.unmodifiable([
      for (final pluginId in _orderedPluginIds)
        if (eligiblePluginIds.contains(pluginId)) ?_latestStatuses[pluginId],
    ]);
  }

  void start({required String pluginId, required CatalogImportTrigger trigger}) {
    _validatePlugin(pluginId);
    if (_disposing) throw StateError("catalog import service is disposed");

    final activeControl = _controls[pluginId];
    if (activeControl != null) {
      _applyTrigger(control: activeControl, trigger: trigger);
      return;
    }

    final control = CatalogImportControl(
      rescanRequested: trigger == CatalogImportTrigger.rescan,
      hydrationMarkerRequested: trigger == CatalogImportTrigger.automatic,
    );
    _controls[pluginId] = control;
    final operation = _run(pluginId: pluginId, control: control);
    _operations[pluginId] = operation;
    unawaited(operation);
  }

  /// Rescans every harness that can import now, as [start] with
  /// [CatalogImportTrigger.rescan] does for one, and completes when those
  /// imports end, however each ends. A harness already importing finishes
  /// that import first and is then scanned again, since it may have read its
  /// catalog before the newest sessions.
  Future<void> rescanAll() async {
    final eligible = _repository.eligiblePluginIds;
    final importEligible = _repository.importEligiblePluginIds;
    await Future.wait([
      for (final pluginId in _orderedPluginIds)
        if (eligible.contains(pluginId) && importEligible.contains(pluginId)) _rescanAfterCurrent(pluginId: pluginId),
    ]);
  }

  Future<void> _rescanAfterCurrent({required String pluginId}) async {
    // _run never throws.
    await _operations[pluginId];
    // The harness may have stopped or been turned off while that ran.
    if (_disposing ||
        !_repository.eligiblePluginIds.contains(pluginId) ||
        !_repository.importEligiblePluginIds.contains(pluginId)) {
      return;
    }
    start(pluginId: pluginId, trigger: CatalogImportTrigger.rescan);
    await _operations[pluginId];
  }

  void cancel({required String pluginId}) {
    final control = _controls[pluginId];
    if (control != null) {
      control.cancel();
      return;
    }
    _validateEnabledPlugin(pluginId);
    if (!_repository.importEligiblePluginIds.contains(pluginId)) {
      throw CatalogImportPluginUnavailableException(pluginId: pluginId);
    }
  }

  void beginShutdown() {
    if (_disposing) return;
    _disposing = true;
    for (final control in _controls.values) {
      control.cancel();
    }
  }

  Future<void> drain() => _drainFuture ??= _drain();

  Future<void> dispose() {
    beginShutdown();
    return drain();
  }

  Future<void> _drain() async {
    await Future.wait(_operations.values.toList(growable: false));
    await _progressController.close();
    await _repository.dispose();
  }

  Future<void> _run({required String pluginId, required CatalogImportControl control}) async {
    try {
      if (!control.rescanRequested) {
        final completion = await _repository.getHydrationCompletion(pluginId: pluginId);
        if (control.isCancelled) {
          _publish(CatalogImportProgress.cancelled(pluginId: pluginId));
          return;
        }
        if (!control.rescanRequested && completion != null) return;
      }

      await for (final progress in _repository.importCatalog(
        pluginId: pluginId,
        control: control,
        keepsStoredModel: _sesoriAgents.isPivotSession,
        // Checked per import, so access granted while the bridge runs counts.
        unreadableFolders: await _homeAccess.unreadableFolders(),
      )) {
        if (progress
            case CatalogImportCommitting(
              sessionsSeen: 0,
            )
            when _emptyHydrationPolicies[pluginId] == CatalogEmptyHydrationPolicy.retry) {
          control.hydrationMarkerRequested = false;
        }
        _publish(progress);
      }
    } on Object catch (error) {
      _publish(CatalogImportProgress.failed(pluginId: pluginId, message: error.toString()));
    } finally {
      if (identical(_controls[pluginId], control)) {
        _controls.remove(pluginId);
        unawaited(_operations.remove(pluginId));
      }
    }
  }

  void _applyTrigger({required CatalogImportControl control, required CatalogImportTrigger trigger}) {
    switch (trigger) {
      case CatalogImportTrigger.automatic:
        control.hydrationMarkerRequested = true;
      case CatalogImportTrigger.rescan:
        control.rescanRequested = true;
    }
  }

  void _publish(CatalogImportProgress status) {
    _latestStatuses[status.pluginId] = status;
    if (!_progressController.isClosed) _progressController.add(status);
  }

  void _validatePlugin(String pluginId) {
    _validateEnabledPlugin(pluginId);
    if (!_repository.importEligiblePluginIds.contains(pluginId)) {
      throw CatalogImportPluginUnavailableException(pluginId: pluginId);
    }
  }

  void _validateEnabledPlugin(String pluginId) {
    if (!_knownPluginIds.contains(pluginId)) {
      throw CatalogImportPluginUnknownException(pluginId: pluginId);
    }
    if (!_repository.eligiblePluginIds.contains(pluginId)) {
      throw CatalogImportPluginNotEnabledException(pluginId: pluginId);
    }
  }
}
