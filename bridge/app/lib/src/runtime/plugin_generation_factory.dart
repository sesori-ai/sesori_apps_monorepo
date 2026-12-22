import "dart:async";
import "dart:io" as io;

import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolGroupId;

import "../repositories/sesori_mcp_grant_repository.dart";
import "../repositories/sesori_skill_bundle_repository.dart";
import "../server/api/loopback_port_api.dart";
import "../server/host/bridge_host_info_impl.dart";
import "../server/host/bridge_host_port_service.dart";
import "../server/host/bridge_plugin_host_impl.dart";
import "../server/host/bridge_sesori_mcp_access_impl.dart";
import "../server/host/plugin_state_directory.dart";
import "../server/repositories/process_repository.dart";
import "../server/repositories/startup_mutex_repository.dart";
import "../server/services/bridge_instance_service.dart";
import "../updater/models/managed_runtime_paths.dart";
import "bridge_runtime_server_exception.dart";
import "plugin_generation_residency.dart";

class const PluginRuntimeRegistration({
  required final BridgePluginDescriptor descriptor,
  required final PluginConfig config,
  required final String stateDirectory,
  required final HostJsonStore store,
});

/// A failure isolated to one descriptor's runtime resolution or start attempt.
///
/// Shared startup infrastructure failures, such as bridge ownership or mutex
/// contention, are deliberately not wrapped so the composition root can abort
/// the whole bridge with their original typed exception.
class const PluginGenerationStartFailedException({
  required final String pluginId,
  required final Object cause,
}) implements Exception {
  @override
  String toString() => 'PluginGenerationStartFailedException: Plugin "$pluginId" failed to start: $cause';
}

sealed class const PluginGenerationStartEvent();

final class const PluginGenerationProvisionProgress({required final RuntimeProvisionProgress event})
    extends PluginGenerationStartEvent;

final class const PluginGenerationStarted({required final BridgePlugin plugin}) extends PluginGenerationStartEvent;

class PluginGenerationFactory({
  required final ManagedRuntimePaths _managedRuntimePaths,
  required final ProcessIdentity _currentBridgeIdentity,
  required final String _ownerSessionId,
  required final StartupMutexRepository _startupMutexRepository,
  required final BridgeInstanceService _bridgeInstanceService,
  required final ProcessRepository _processRepository,
  required final ServerClock _clock,
  required Map<String, String> environment,

  /// The process service of a plugin. All share one Windows job object.
  required final HostProcessService Function({required String pluginId}) _processesOf,

  /// Resolves the currently configured idle timeout for a plugin, in minutes.
  /// Read live at each [PluginHost.pluginIdleTimeout] access so runtime
  /// settings changes reach plugins without a restart.
  required final int Function({required String pluginId}) _resolveIdleTimeoutMins,
  required final Stream<Object?> _settingsChanges,

  /// Sesori's MCP endpoint and its token map, which every plugin host offers
  /// through [PluginHost.sesoriMcp].
  required final Uri _sesoriMcpUrl,
  required final SesoriMcpGrantRepository _sesoriMcpGrants,

  /// The tool groups on in bridge settings, read at each launch.
  required final Set<SesoriToolGroupId> Function() _enabledToolGroups,

  /// Whether Sesori is set up with any profile, read at each launch.
  required final bool Function() _hasSesoriProfiles,
  required final SesoriSkillBundleRepository _skillBundles,

  /// What a plugin may read without an OS privacy prompt, offered through
  /// [PluginHost.pathAccess].
  required final PathAccessGuard _pathAccess,
}) {
  final Map<String, String> _environment = Map<String, String>.unmodifiable(environment);
  final List<_GenerationStartRequest> _pending = <_GenerationStartRequest>[];
  bool _drainScheduled = false;
  bool _draining = false;

  Duration? _idleTimeoutForPlugin({
    required String pluginId,
    required PluginGenerationResidency residency,
  }) {
    final configured = _resolveIdleTimeoutMins(pluginId: pluginId);
    final minutes = configured > 0 && residency == PluginGenerationResidency.transient
        ? configured.clamp(1, 5)
        : configured;
    return minutes > 0 ? Duration(minutes: minutes) : null;
  }

  Stream<Duration?> _idleTimeoutChangesForPlugin({
    required String pluginId,
    required PluginGenerationResidencyController residency,
  }) {
    var previous = _idleTimeoutForPlugin(pluginId: pluginId, residency: residency.value);
    return Rx.merge<Object?>([_settingsChanges, residency.changes])
        .map<Duration?>(
          (_) => _idleTimeoutForPlugin(pluginId: pluginId, residency: residency.value),
        )
        .where((current) {
          if (current == previous) return false;
          previous = current;
          return true;
        });
  }

  Future<void> enforceBridgeOwnership() => _attemptBatch(attempt: 1, batch: const []);

  Stream<PluginGenerationStartEvent> start({
    required PluginRuntimeRegistration registration,
    required StartAbortSignal startAborted,
    required PluginGenerationResidencyController residency,
  }) {
    late final StreamController<PluginGenerationStartEvent> controller;
    controller = StreamController<PluginGenerationStartEvent>(
      onListen: () {
        _pending.add(
          _GenerationStartRequest(
            registration: registration,
            startAborted: startAborted,
            residency: residency,
            controller: controller,
          ),
        );
        _scheduleDrain();
      },
    );
    return controller.stream;
  }

  void _scheduleDrain() {
    if (_drainScheduled || _draining) return;
    _drainScheduled = true;
    scheduleMicrotask(_drainPending);
  }

  Future<void> _drainPending() async {
    _drainScheduled = false;
    if (_draining || _pending.isEmpty) return;
    _draining = true;
    try {
      while (_pending.isNotEmpty) {
        final batch = List<_GenerationStartRequest>.of(_pending);
        _pending.clear();
        try {
          await _attemptBatch(attempt: 1, batch: batch);
        } on Object catch (error, stackTrace) {
          if (batch.every((request) => request.controller.isClosed)) {
            Log.w("Plugin startup infrastructure failed after all requests settled", error, stackTrace);
          }
          for (final request in batch) {
            _addError(request: request, error: error, stackTrace: stackTrace);
            await _closeRequest(request: request);
          }
        }
      }
    } finally {
      _draining = false;
      if (_pending.isNotEmpty) _scheduleDrain();
    }
  }

  Future<void> _attemptBatch({
    required int attempt,
    required List<_GenerationStartRequest> batch,
  }) {
    return _startupMutexRepository.withLock<void>(
      bridgePid: _currentBridgeIdentity.pid,
      bridgeStartMarker: _currentBridgeIdentity.startMarker,
      onLockAcquired: () async {
        Log.d("acquired startup lock");
        final resolution = await _bridgeInstanceService.enforceSingleLiveBridge(
          currentPid: _currentBridgeIdentity.pid,
        );
        switch (resolution.status) {
          case BridgeInstanceResolutionStatus.allowed:
            await Future.wait<void>(
              [
                for (final request in batch) _startRequest(request: request, resolution: resolution),
              ],
              eagerError: false,
            );
          case BridgeInstanceResolutionStatus.declined:
            throw const BridgeRuntimeServerException(
              message: "Startup aborted because another Sesori bridge is already running and replacement was declined.",
            );
          case BridgeInstanceResolutionStatus.nonInteractive:
            throw const BridgeRuntimeServerException(
              message: "Startup aborted because another Sesori bridge is already running and this session is non-interactive.",
            );
        }
      },
      onLockRejected: (rejection) async {
        final lock = rejection.lock;
        final holderMatch = rejection.holderMatch;
        if (lock == null || holderMatch == null) {
          throw BridgeRuntimeServerException(
            message:
                "Startup aborted because another Sesori bridge startup is already in progress. If this persists, delete ${rejection.lockFilePath} and retry.",
          );
        }
        final status = await _bridgeInstanceService.resolveStartupLockContention(
          lock: lock,
          holder: holderMatch,
          currentPid: _currentBridgeIdentity.pid,
        );
        switch (status) {
          case BridgeInstanceResolutionStatus.allowed:
            if (attempt < 2) return await _attemptBatch(attempt: attempt + 1, batch: batch);
            throw const BridgeRuntimeServerException(
              message: "Startup aborted because another Sesori bridge startup is still in progress after attempting replacement.",
            );
          case BridgeInstanceResolutionStatus.declined:
            throw const BridgeRuntimeServerException(
              message: "Startup aborted because another Sesori bridge startup is already in progress and replacement was declined.",
            );
          case BridgeInstanceResolutionStatus.nonInteractive:
            throw BridgeRuntimeServerException(
              message:
                  "Startup aborted because another Sesori bridge startup is already in progress and this session is non-interactive. Bridge pid ${holderMatch.identity.pid} holds ${rejection.lockFilePath}; kill that process or delete the file to recover.",
            );
        }
      },
    );
  }

  Future<void> _startRequest({
    required _GenerationStartRequest request,
    required BridgeInstanceResolution resolution,
  }) async {
    try {
      final host = await _buildHost(request: request, resolution: resolution);
      await for (final event in request.registration.descriptor.ensureRuntime(host: host)) {
        request.controller.add(PluginGenerationProvisionProgress(event: event));
        if (event case ProvisionReady(:final binaryPath)) {
          host.recordProvisionedRuntimePath(path: binaryPath);
        }
      }
      final plugin = await request.registration.descriptor.start(host);
      request.controller.add(PluginGenerationStarted(plugin: plugin));
    } on PluginStartAbortedException catch (error, stackTrace) {
      _addError(request: request, error: error, stackTrace: stackTrace);
    } on Object catch (error, stackTrace) {
      _addError(
        request: request,
        error: PluginGenerationStartFailedException(
          pluginId: request.registration.descriptor.id,
          cause: error,
        ),
        stackTrace: stackTrace,
      );
    } finally {
      await _closeRequest(request: request);
    }
  }

  void _addError({
    required _GenerationStartRequest request,
    required Object error,
    required StackTrace stackTrace,
  }) {
    if (request.controller.isClosed) return;
    request.controller.addError(error, stackTrace);
  }

  Future<void> _closeRequest({required _GenerationStartRequest request}) {
    if (request.controller.isClosed) return Future<void>.value();
    return request.controller.close();
  }

  Future<BridgePluginHostImpl> _buildHost({
    required _GenerationStartRequest request,
    required BridgeInstanceResolution resolution,
  }) async {
    final descriptor = request.registration.descriptor;
    final expectedStateDirectory = pluginStateDirectoryPath(
      paths: _managedRuntimePaths,
      pluginId: descriptor.id,
      stateStorage: descriptor.stateStorage,
    );
    final stateDirectory = request.registration.stateDirectory;
    if (stateDirectory != expectedStateDirectory) {
      throw StateError('Plugin "${descriptor.id}" registration has an unexpected state directory.');
    }
    await io.Directory(stateDirectory).create(recursive: true);
    return BridgePluginHostImpl(
      config: request.registration.config,
      stateDirectory: stateDirectory,
      environment: _environment,
      clock: _clock,
      startAborted: request.startAborted,
      bridge: BridgeHostInfoImpl(
        identity: _currentBridgeIdentity,
        ownerSessionId: _ownerSessionId,
        terminatedBridgeIdentities: resolution.terminatedBridges,
        processRepository: _processRepository,
      ),
      processes: _processesOf(pluginId: descriptor.id),
      ports: const BridgeHostPortService(loopbackPortApi: LoopbackPortApi()),
      store: request.registration.store,
      sesoriMcp: BridgeSesoriMcpAccessImpl(
        pluginId: descriptor.id,
        url: _sesoriMcpUrl,
        grants: _sesoriMcpGrants,
        enabledToolGroups: _enabledToolGroups,
        hasSesoriProfiles: _hasSesoriProfiles,
        skillBundles: _skillBundles,
      ),
      pathAccess: _pathAccess,
      resolveIdleTimeout: () => _idleTimeoutForPlugin(
        pluginId: descriptor.id,
        residency: request.residency.value,
      ),
      pluginIdleTimeoutChanges: _idleTimeoutChangesForPlugin(
        pluginId: descriptor.id,
        residency: request.residency,
      ),
    );
  }
}

class const _GenerationStartRequest({
  required final PluginRuntimeRegistration registration,
  required final StartAbortSignal startAborted,
  required final PluginGenerationResidencyController residency,
  required final StreamController<PluginGenerationStartEvent> controller,
});
