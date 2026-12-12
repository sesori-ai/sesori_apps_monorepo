import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../models/muse_session_options.dart";
import "../muse_identity.dart";
import "../repositories/muse_catalog_repository.dart";

/// Discovers Muse's model and reasoning options from a probe session.
///
/// Muse's ACP `mode` option is an approval posture ("Ask on request", "Allow
/// all", ...), not an agent, so it is not offered: sessions keep Muse's default
/// and its permission requests go through Sesori's approvals.
class MuseSessionOptionsService({
  required final AcpCommandTracker _commandTracker,
  required final AcpSessionConfigurationTracker _configurationTracker,
  required final MuseCatalogRepository _repository,
  required final String _launchDirectory,
  required final Duration _discoveryTimeout,
}) {
  static const String _providerId = MusePluginIdentity.id;

  static const PluginAgent _agent = PluginAgent(
    name: MusePluginIdentity.displayName,
    description: "Muse Code session",
    model: null,
    mode: PluginAgentMode.primary,
    hidden: false,
  );

  MuseSessionConfigSnapshot? _snapshot;
  String? _defaultModelValue;
  final _reasoningByModel = <String, ({String? configId, List<MuseCatalogOption> options, String? selected})>{};
  ({String? reasoningModelId, Future<PluginSessionOptionsDiscoveryResult> operation})? _inFlight;
  ({PluginOperationException error, StackTrace stack})? _lastDiscoveryFailure;

  bool get hasSnapshot => _snapshot != null;
  ({PluginOperationException error, StackTrace stack})? get lastDiscoveryFailure => _lastDiscoveryFailure;

  bool hasReasoningForModel({required String? modelId}) =>
      _reasoningByModel.containsKey(modelId ?? _snapshot?.currentModelValue);

  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required PluginSessionOptionsDiscoveryMode discoveryMode,
    required String? reasoningModelId,
  }) {
    if (discoveryMode == PluginSessionOptionsDiscoveryMode.reuse && _snapshot != null) {
      return Future.value(PluginSessionOptionsDiscoveryResult.observed(options: _options()));
    }
    final pending = _inFlight;
    if (pending != null) {
      if (pending.reasoningModelId == reasoningModelId) return pending.operation;
      return pending.operation.then(
        (_) => getSessionOptions(discoveryMode: discoveryMode, reasoningModelId: reasoningModelId),
      );
    }
    late final Future<PluginSessionOptionsDiscoveryResult> operation;
    operation = _discover(reasoningModelId: reasoningModelId).whenComplete(() {
      if (identical(_inFlight?.operation, operation)) _inFlight = null;
    });
    _inFlight = (reasoningModelId: reasoningModelId, operation: operation);
    return operation;
  }

  Future<PluginSessionOptionsDiscoveryResult> _discover({required String? reasoningModelId}) async {
    _lastDiscoveryFailure = null;
    // Published reasoning levels stay usable while the probe runs, so a queued
    // turn's selection is not judged stale mid-refresh; each probed model's
    // entry is overwritten when its levels arrive.
    final stopwatch = Stopwatch()..start();
    final expectedCommandRevision = _commandTracker.revision;
    var observed = false;
    try {
      await _repository.open(timeout: _remaining(stopwatch: stopwatch));
      final result = await _repository.createSession(
        cwd: _launchDirectory,
        timeout: _remaining(stopwatch: stopwatch),
      );
      captureSessionConfig(result, sessionId: null, fromNewSession: true);
      final snapshot = _snapshot;
      final modelConfigId = snapshot?.modelConfigId;
      if (reasoningModelId != null &&
          reasoningModelId != snapshot?.currentModelValue &&
          modelConfigId != null &&
          (snapshot?.models.any((model) => model.value == reasoningModelId) ?? false)) {
        final selected = await _repository.setConfigOption(
          sessionId: result.sessionId,
          configId: modelConfigId,
          value: reasoningModelId,
          timeout: _remaining(stopwatch: stopwatch),
        );
        if (selected != null) captureSessionConfig(selected, sessionId: null, fromNewSession: false);
      }
      try {
        await _repository.waitForCommandSnapshot(timeout: _remaining(stopwatch: stopwatch));
      } on TimeoutException catch (error, stack) {
        // Commands are optional; the coherent config catalog remains usable.
        Log.w(
          "[${MusePluginIdentity.id}] option discovery got no command list before its deadline; "
          "continuing without commands",
          error,
          stack,
        );
      }
      if (_commandTracker.revision == expectedCommandRevision) {
        if (_repository.hasCommandSnapshot) _commandTracker.replaceSnapshot(commands: _repository.commands);
        if (!_repository.hasCommandSnapshot) _commandTracker.clear();
      }
      observed = true;
    } on PluginAuthenticationRequiredException {
      rethrow;
    } on Object catch (error, stack) {
      _lastDiscoveryFailure = (
        error: PluginOperationException(
          operation: "session/options",
          message: "Muse Code session options could not be discovered",
          cause: error,
        ),
        stack: stack,
      );
      Log.w("[${MusePluginIdentity.id}] session option discovery failed", error, stack);
    } finally {
      try {
        await _repository.settle();
      } on Object catch (error, stack) {
        Log.w("[${MusePluginIdentity.id}] failed to settle option discovery", error, stack);
      }
    }
    return observed
        ? PluginSessionOptionsDiscoveryResult.observed(options: _options())
        : const PluginSessionOptionsDiscoveryResult.failed();
  }

  void captureSessionConfig(
    AcpNewSessionResult result, {
    required String? sessionId,
    required bool fromNewSession,
  }) {
    // A read-only history replay reports no configuration; the catalog stays.
    if (result.configOptions.isEmpty) return;
    final snapshot = MuseCatalogRepository.mapSessionResult(result: result);
    _snapshot = snapshot;
    // A probe or a fresh session reports the model's default level; a loaded
    // session reports its own choice.
    _captureReasoning(snapshot, reportsDefault: sessionId == null || fromNewSession);
    final modelValue = snapshot.currentModelValue;
    if (fromNewSession) {
      _defaultModelValue = modelValue;
      _configurationTracker.setProcessDefaults(
        modelId: modelValue,
        providerId: modelValue == null ? null : _providerId,
      );
    }
    if (sessionId != null && modelValue != null) {
      _configurationTracker.setSessionOverride(
        sessionId: sessionId,
        modelId: modelValue,
        providerId: _providerId,
      );
    }
  }

  void validateTurnSelection({
    required String operation,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) {
    final snapshot = _snapshot;
    final requestedModel = model?.modelID;
    if (requestedModel != null &&
        requestedModel.isNotEmpty &&
        (model?.providerID != _providerId ||
            snapshot?.modelConfigId == null ||
            !(snapshot?.models.any((option) => option.value == requestedModel) ?? false))) {
      throw PluginStaleOptionsException(
        operation: operation,
        message: "Muse Code no longer offers the selected model",
      );
    }
    if (agent != null && agent.isNotEmpty && agent != _agent.name) {
      throw PluginStaleOptionsException(
        operation: operation,
        message: "Muse Code has no agent named $agent",
      );
    }
    final requestedVariant = variant?.id;
    final reasoning = _reasoningByModel[requestedModel ?? snapshot?.currentModelValue];
    if (requestedVariant != null &&
        requestedVariant.isNotEmpty &&
        (reasoning?.configId == null ||
            !(reasoning?.options.any((option) => option.value == requestedVariant) ?? false))) {
      throw PluginStaleOptionsException(
        operation: operation,
        message: "Muse Code no longer offers the selected reasoning level",
      );
    }
  }

  Future<void> applyTurnSelection({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async {
    validateTurnSelection(
      operation: "session/set_config_option",
      model: model,
      variant: variant,
      agent: agent,
    );
    final snapshot = _snapshot;
    final reasoning = _reasoningByModel[model?.modelID ?? snapshot?.currentModelValue];
    final selections = [
      (configId: snapshot?.modelConfigId, value: model?.modelID, kind: MuseConfigOptionKind.model),
      (configId: reasoning?.configId, value: variant?.id, kind: MuseConfigOptionKind.thoughtLevel),
    ];
    for (final selection in selections) {
      final configId = selection.configId;
      final value = selection.value;
      if (configId == null || value == null || value.isEmpty) continue;
      await _writeAndVerify(
        configRepository: configRepository,
        sessionId: sessionId,
        configId: configId,
        value: value,
        kind: selection.kind,
      );
    }
  }

  List<PluginCommand> get commands => _commandTracker.commands;

  List<PluginAgent> get agents => const [_agent];

  PluginProvidersResult get providers => _providers();

  void resetConnection() {
    _snapshot = null;
    _defaultModelValue = null;
    _reasoningByModel.clear();
    _configurationTracker.clear();
    _lastDiscoveryFailure = null;
  }

  Future<void> dispose() => _repository.dispose();

  Future<void> _writeAndVerify({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required String configId,
    required String value,
    required MuseConfigOptionKind kind,
  }) async {
    try {
      final result = await configRepository.setConfigOption(
        sessionId: sessionId,
        configId: configId,
        value: value,
      );
      if (result == null) throw StateError("Muse Code returned no session configuration");
      final updated = MuseCatalogRepository.mapSessionResult(result: result);
      final applied = switch (kind) {
        MuseConfigOptionKind.model => updated.currentModelValue,
        MuseConfigOptionKind.thoughtLevel => updated.currentThoughtLevelValue,
      };
      if (applied != value) throw StateError("Muse Code returned a different session option value");
      _snapshot = updated;
      _captureReasoning(updated, reportsDefault: false);
      final modelValue = updated.currentModelValue;
      if (modelValue != null) {
        _configurationTracker.setSessionOverride(
          sessionId: sessionId,
          modelId: modelValue,
          providerId: _providerId,
        );
      }
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(
        PluginOperationException(
          operation: "session/set_config_option",
          message: "Muse Code rejected the requested session option",
          cause: error,
        ),
        stack,
      );
    }
  }

  PluginSessionOptions _options() => PluginSessionOptions(
    agents: agents,
    providers: _providers(),
    commands: commands,
    completeness: _snapshot != null && _commandTracker.hasSnapshot
        ? PluginSessionOptionsCompleteness.complete
        : PluginSessionOptionsCompleteness.partial,
  );

  PluginProvidersResult _providers() {
    final models = _snapshot?.models ?? const [];
    if (models.isEmpty) return const PluginProvidersResult(providers: []);
    final defaultModel = models.any((model) => model.value == _defaultModelValue)
        ? _defaultModelValue
        : models.first.value;
    return PluginProvidersResult(
      providers: [
        PluginProvider(
          id: _providerId,
          name: MusePluginIdentity.displayName,
          authType: PluginProviderAuthType.unknown,
          models: CatalogStrengthOrder.models(
            [
              for (final model in models)
                PluginModel(
                  fastMode: null,
                  id: model.value,
                  name: model.name,
                  // Strongest first; the level Muse's session selects stays the default.
                  variants: CatalogStrengthOrder.variants(_reasoningLevels(modelValue: model.value)),
                  defaultVariant: CatalogStrengthOrder.selectedOrBackendDefault(
                    variants: _reasoningLevels(modelValue: model.value),
                    selected: _reasoningByModel[model.value]?.selected,
                  ),
                  family: null,
                  isAvailable: true,
                  releaseDate: null,
                ),
            ],
            idOf: (model) => model.id,
          ),
          defaultModelID: defaultModel,
        ),
      ],
    );
  }

  List<String> _reasoningLevels({required String modelValue}) => [
    for (final thoughtLevel in _reasoningByModel[modelValue]?.options ?? const <MuseCatalogOption>[])
      thoughtLevel.value,
  ];

  /// Records [snapshot]'s reasoning levels for its model. Only a snapshot that
  /// [reportsDefault] sets the advertised default; a live turn's override keeps
  /// the default discovery saw.
  void _captureReasoning(MuseSessionConfigSnapshot snapshot, {required bool reportsDefault}) {
    final model = snapshot.currentModelValue;
    if (model == null) return;
    _reasoningByModel[model] = (
      configId: snapshot.thoughtLevelConfigId,
      options: snapshot.thoughtLevels,
      selected: reportsDefault ? snapshot.currentThoughtLevelValue : _reasoningByModel[model]?.selected,
    );
  }

  Duration _remaining({required Stopwatch stopwatch}) {
    final remaining = _discoveryTimeout - stopwatch.elapsed;
    if (remaining <= Duration.zero) throw TimeoutException("Muse Code option discovery exceeded its deadline");
    return remaining;
  }
}
