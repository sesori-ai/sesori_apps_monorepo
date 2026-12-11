import "dart:io" show Directory;

import "package:acp_plugin/acp_plugin.dart"
    show AcpNewSessionResult, AcpSessionConfigRepository, AcpSessionConfigurationTracker;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show normalizeProjectDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../models/omp_catalog_models.dart";
import "../omp_identity.dart";
import "../repositories/omp_catalog_repository.dart";
import "../trackers/omp_catalog_tracker.dart";
import "omp_catalog_service.dart";

/// Owns OMP's project-scoped options and exact turn-selection writes.
class OmpSessionOptionsService({
  required final OmpCatalogService _catalogService,
  required final OmpCatalogTracker _tracker,
  required final OmpCatalogRepository _repository,
  required final AcpSessionConfigurationTracker _configurationTracker,
  required String launchDirectory,
}) {
  final String _launchDirectory = normalizeProjectDirectory(directory: launchDirectory);
  final Map<String, OmpSessionConfigSnapshot> _sessionConfigs = {};

  void captureSessionConfig(
    AcpNewSessionResult result, {
    required String? sessionId,
    required bool fromNewSession,
  }) {
    final snapshot = _repository.mapSessionResult(result: result);
    if (sessionId != null) _sessionConfigs[sessionId] = snapshot;
    final modelValue = snapshot.currentModelValue;
    if (fromNewSession) {
      _configurationTracker.setProcessDefaults(
        modelId: modelValue,
        providerId: modelValue == null ? null : _providerId(modelValue),
      );
    }
    if (sessionId != null && modelValue != null) {
      _setSessionConfiguration(sessionId: sessionId, modelValue: modelValue);
    }
  }

  Future<OmpOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) async {
    final result = await _discover(scope: _scope(projectId), discoveryMode: discoveryMode);
    return switch (result) {
      OmpCatalogObserved(:final catalog) => OmpOptionsObserved(options: _options(catalog)),
      OmpCatalogNoModels() => const OmpOptionsNoModels(),
      OmpCatalogDiscoveryFailed() => const OmpOptionsDiscoveryFailed(),
    };
  }

  /// A project folder deleted after its sessions ran fails to launch OMP, so
  /// its old sessions fall back to the launch directory's options instead of
  /// failing to open. The folder is checked only after a failed probe.
  Future<OmpCatalogDiscoveryResult> _discover({
    required String scope,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) async {
    final result = await _probe(scope: scope, discoveryMode: discoveryMode);
    if (result is! OmpCatalogDiscoveryFailed || scope == _launchDirectory || Directory(scope).existsSync()) {
      return result;
    }
    Log.w("[${OmpPluginIdentity.id}] project folder $scope is gone; using the launch directory's options");
    return await _probe(scope: _launchDirectory, discoveryMode: discoveryMode);
  }

  Future<OmpCatalogDiscoveryResult> _probe({
    required String scope,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => switch (discoveryMode) {
    PluginSessionOptionsDiscoveryMode.reuse => _catalogService.ensureCatalog(projectId: scope),
    PluginSessionOptionsDiscoveryMode.refresh => _catalogService.refreshCatalog(projectId: scope),
  };

  Future<List<PluginCommand>> listCommands({required String? projectId}) async {
    final result = await _catalogService.ensureCatalog(projectId: _scope(projectId));
    return result is OmpCatalogObserved ? result.catalog.commands : const [];
  }

  Future<List<PluginAgent>> listAgents({required String projectId}) async {
    final result = await _catalogService.ensureCatalog(projectId: _scope(projectId));
    return result is OmpCatalogObserved ? _agents(result.catalog) : const [];
  }

  Future<PluginProvidersResult> listProviders({required String projectId}) async {
    final result = await _catalogService.ensureCatalog(projectId: _scope(projectId));
    return PluginProvidersResult(
      providers: result is OmpCatalogObserved ? _providers(result.catalog) : const [],
    );
  }

  Future<OmpSessionConfigSnapshot?> applyTurnSelection({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required String projectId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async {
    if (model == null && variant == null && (agent == null || agent.isEmpty)) {
      return _sessionConfigs[sessionId];
    }
    final catalog = _tracker.snapshotFor(projectId: projectId);
    var current = _sessionConfigs[sessionId];
    final requestedModel = model?.modelID;
    if (requestedModel != null && requestedModel.isNotEmpty) {
      final configId = current?.modelConfigId ?? catalog?.modelConfigId;
      final models = switch (current?.models) {
        final models? when models.isNotEmpty => models,
        _ => catalog?.models ?? const [],
      };
      if (configId == null || !models.any((entry) => entry.value == requestedModel)) {
        throw const PluginOperationException(
          operation: "session/set_config_option",
          message: "Requested OMP model is unavailable",
        );
      }
      current = await _writeAndVerify(
        configRepository: configRepository,
        sessionId: sessionId,
        configId: configId,
        value: requestedModel,
      );
    }

    if (agent != null && agent.isNotEmpty) {
      final mode = _resolveMode(agent: agent, snapshot: current, catalog: catalog);
      final configId = current?.modeConfigId ?? catalog?.modeConfigId;
      if (mode == null || configId == null) {
        throw const PluginOperationException(
          operation: "session/set_config_option",
          message: "Requested OMP mode is unavailable",
        );
      }
      current = await _writeAndVerify(
        configRepository: configRepository,
        sessionId: sessionId,
        configId: configId,
        value: mode,
      );
    }

    final requestedVariant = variant?.id;
    if (requestedVariant != null && requestedVariant.isNotEmpty) {
      final selectedModel = current?.currentModelValue ?? requestedModel;
      final thinking = current?.thinking ?? (selectedModel == null ? null : catalog?.thinkingByModel[selectedModel]);
      if (thinking == null || !thinking.variants.contains(requestedVariant)) {
        throw const PluginOperationException(
          operation: "session/set_config_option",
          message: "Requested OMP thinking level is unavailable",
        );
      }
      current = await _writeAndVerify(
        configRepository: configRepository,
        sessionId: sessionId,
        configId: thinking.configId,
        value: requestedVariant,
      );
    }
    if (current != null) {
      _sessionConfigs[sessionId] = current;
      final modelValue = current.currentModelValue;
      if (modelValue != null) {
        _setSessionConfiguration(sessionId: sessionId, modelValue: modelValue);
      }
    }
    return current;
  }

  /// Refuses a send whose [model], [agent] or [variant] OMP no longer offers,
  /// by the rules [applyTurnSelection] applies, so the send fails before it
  /// is accepted rather than as a dropped turn. It checks what OMP last
  /// reported for [sessionId], else the catalog of [projectId], the session's
  /// known directory (null while unknown, so no other project's catalog is
  /// used). An option kind OMP has reported nothing for is left for the turn
  /// to check.
  void validateTurnSelection({
    required String operation,
    required String sessionId,
    required String? projectId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) {
    final session = _sessionConfigs[sessionId];
    final catalog = projectId == null ? null : _tracker.snapshotFor(projectId: projectId);
    if (session == null && catalog == null) return;
    final requestedModel = model?.modelID;
    if (requestedModel != null && requestedModel.isNotEmpty) {
      final models = switch (session?.models) {
        final models? when models.isNotEmpty => models,
        _ => catalog?.models ?? const [],
      };
      if (models.isNotEmpty && !models.any((entry) => entry.value == requestedModel)) {
        throw PluginStaleOptionsException(
          operation: operation,
          message: "OMP no longer offers the selected model",
        );
      }
    }
    final hasModes = (session?.modes.isNotEmpty ?? false) || (catalog?.modes.isNotEmpty ?? false);
    if (agent != null &&
        agent.isNotEmpty &&
        hasModes &&
        _resolveMode(agent: agent, snapshot: session, catalog: catalog) == null) {
      throw PluginStaleOptionsException(
        operation: operation,
        message: "OMP no longer offers the selected mode",
      );
    }
    final requestedVariant = variant?.id;
    if (requestedVariant == null || requestedVariant.isEmpty) return;
    final currentModel = session?.currentModelValue;
    final selectedModel = requestedModel == null || requestedModel.isEmpty ? currentModel : requestedModel;
    final thinking = selectedModel == currentModel
        ? session?.thinking ?? catalog?.thinkingByModel[selectedModel]
        : catalog?.thinkingByModel[selectedModel];
    if (thinking != null && !thinking.variants.contains(requestedVariant)) {
      throw PluginStaleOptionsException(
        operation: operation,
        message: "OMP no longer offers the selected thinking level",
      );
    }
  }

  void forgetSession({required String sessionId}) => _sessionConfigs.remove(sessionId);

  void resetConnection() {
    _sessionConfigs.clear();
    _configurationTracker.clear();
  }

  Future<OmpSessionConfigSnapshot> _writeAndVerify({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required String configId,
    required String value,
  }) async {
    try {
      final result = await configRepository.setConfigOption(
        sessionId: sessionId,
        configId: configId,
        value: value,
      );
      if (result == null) throw StateError("OMP returned no config state");
      final snapshot = _repository.mapSessionResult(result: result);
      final applied = switch (configId) {
        final id when id == snapshot.modelConfigId => snapshot.currentModelValue,
        final id when id == snapshot.modeConfigId => snapshot.currentModeValue,
        final id when id == snapshot.thinking?.configId => snapshot.thinking?.currentValue,
        _ => null,
      };
      if (applied != value) throw StateError("OMP returned a different config value");
      return snapshot;
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(
        PluginOperationException(
          operation: "session/set_config_option",
          message: "OMP rejected the requested session option",
          cause: error,
        ),
        stack,
      );
    }
  }

  PluginSessionOptions _options(OmpProjectCatalog catalog) => PluginSessionOptions(
    agents: _agents(catalog),
    providers: PluginProvidersResult(providers: _providers(catalog)),
    commands: catalog.commands,
    completeness: catalog.completeness,
  );

  List<PluginAgent> _agents(OmpProjectCatalog catalog) {
    // Only the default mode is advertised: the CLI's other modes are harness
    // modes, not agents.
    final modes = catalog.modes;
    final mode = modes.where((mode) => mode.value == catalog.defaultModeValue).firstOrNull ?? modes.firstOrNull;
    if (mode == null) return const [];
    return [
      PluginAgent(
        name: mode.name,
        description: mode.description,
        model: null,
        mode: PluginAgentMode.primary,
        hidden: false,
      ),
    ];
  }

  List<PluginProvider> _providers(OmpProjectCatalog catalog) {
    final modelsByProvider = <String, List<OmpCatalogModel>>{};
    for (final model in catalog.models) {
      (modelsByProvider[model.providerId] ??= []).add(model);
    }
    final defaultProvider = catalog.models
        .where((model) => model.value == catalog.defaultModelValue)
        .firstOrNull
        ?.providerId;
    final providers = modelsByProvider.entries.toList(growable: true);
    if (defaultProvider != null) {
      final index = providers.indexWhere((entry) => entry.key == defaultProvider);
      if (index > 0) providers.insert(0, providers.removeAt(index));
    }
    return [
      for (final entry in providers)
        PluginProvider(
          id: entry.key,
          name: entry.key,
          authType: PluginProviderAuthType.unknown,
          models: CatalogStrengthOrder.models(
            [
              for (final model in entry.value)
                PluginModel(
                  fastMode: null,
                  id: model.value,
                  name: model.name,
                  // Strongest first; the level OMP's session selects stays the default.
                  variants: CatalogStrengthOrder.variants(catalog.thinkingByModel[model.value]?.variants ?? const []),
                  defaultVariant: CatalogStrengthOrder.selectedOrBackendDefault(
                    variants: catalog.thinkingByModel[model.value]?.variants ?? const [],
                    selected: catalog.thinkingByModel[model.value]?.currentValue,
                  ),
                  family: null,
                  isAvailable: true,
                  releaseDate: null,
                ),
            ],
            idOf: (model) => model.id,
          ),
          defaultModelID: entry.key == defaultProvider ? catalog.defaultModelValue : entry.value.first.value,
        ),
    ];
  }

  String? _resolveMode({
    required String agent,
    required OmpSessionConfigSnapshot? snapshot,
    required OmpProjectCatalog? catalog,
  }) {
    final modes = switch (snapshot?.modes) {
      final modes? when modes.isNotEmpty => modes,
      _ => catalog?.modes ?? const [],
    };
    // COMPATIBILITY 2026-09-21 (v1.9.0): Only the default mode is advertised, but
    // stored session and new-session defaults can still name another mode, and
    // public apps older than v1.8.3 send a stored agent without checking the
    // catalog. It is honoured rather than run in the default. Match only the
    // default once those apps are unsupported and no stored default can still
    // name another mode.
    for (final mode in modes) {
      if (mode.value == agent || mode.name == agent) return mode.value;
    }
    return null;
  }

  String _scope(String? projectId) {
    final trimmed = projectId?.trim();
    return trimmed == null || trimmed.isEmpty ? _launchDirectory : normalizeProjectDirectory(directory: trimmed);
  }

  void _setSessionConfiguration({required String sessionId, required String modelValue}) {
    _configurationTracker.setSessionOverride(
      sessionId: sessionId,
      modelId: modelValue,
      providerId: _providerId(modelValue),
    );
  }

  static String _providerId(String modelValue) {
    final separator = modelValue.indexOf("/");
    return separator > 0 ? modelValue.substring(0, separator) : "omp";
  }
}
