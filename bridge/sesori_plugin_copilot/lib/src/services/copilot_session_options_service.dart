import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../copilot_binary.dart";
import "../copilot_identity.dart";
import "../models/copilot_session_options.dart";
import "../repositories/copilot_catalog_repository.dart";

class CopilotSessionOptionsService({
  required final AcpCommandTracker _commandTracker,
  required final AcpSessionConfigurationTracker _configurationTracker,
  required final CopilotCatalogRepository _repository,
  required final String _launchDirectory,
  required final Duration _discoveryTimeout,
}) {
  static const String _providerId = CopilotPluginIdentity.id;

  CopilotSessionConfigSnapshot? _snapshot;
  String? _defaultModelValue;
  String? _defaultModeValue;
  final _reasoningByModel = <String, ({String? configId, List<CopilotCatalogOption> options, String? selected})>{};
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
    String? sessionId;
    var observed = false;
    try {
      await _repository.open(timeout: _remaining(stopwatch: stopwatch));
      final result = await _repository.createSession(
        cwd: _launchDirectory,
        timeout: _remaining(stopwatch: stopwatch),
      );
      sessionId = result.sessionId;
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
          "[${CopilotPluginIdentity.id}] option discovery got no command list before its deadline; "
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
    } on PluginAuthenticationRequiredException catch (error, stack) {
      Error.throwWithStackTrace(
        PluginAuthenticationRequiredException(
          operation: error.operation,
          actionHint: CopilotBinary.loginActionHint,
          recovery: PluginAuthenticationRecovery.login,
          message: error.message,
          cause: error,
        ),
        stack,
      );
    } on Object catch (error, stack) {
      _lastDiscoveryFailure = (
        error: PluginOperationException(
          operation: "session/options",
          message: "GitHub Copilot session options could not be discovered",
          cause: error,
        ),
        stack: stack,
      );
      Log.w("[${CopilotPluginIdentity.id}] session option discovery failed", error, stack);
    } finally {
      if (sessionId != null) {
        try {
          await _repository.closeSession(
            sessionId: sessionId,
            timeout: _remainingOrMinimum(stopwatch: stopwatch),
          );
        } on Object catch (error, stack) {
          Log.w("[${CopilotPluginIdentity.id}] failed to close the option discovery session", error, stack);
        }
      }
      try {
        await _repository.settle();
      } on Object catch (error, stack) {
        Log.w("[${CopilotPluginIdentity.id}] failed to settle option discovery", error, stack);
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
    final snapshot = CopilotCatalogRepository.mapSessionResult(result: result);
    _snapshot = snapshot;
    // A probe or a fresh session reports the model's default level; a loaded
    // session reports its own choice.
    _captureReasoning(snapshot, reportsDefault: sessionId == null || fromNewSession);
    final modelValue = snapshot.currentModelValue;
    if (fromNewSession) {
      _defaultModelValue = modelValue;
      _defaultModeValue = snapshot.currentModeValue;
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
    final modes = snapshot?.modes ?? const [];
    final fallbackAgent = modes.isEmpty && agent == CopilotPluginIdentity.displayName;
    if (requestedModel != null &&
        requestedModel.isNotEmpty &&
        (model?.providerID != _providerId ||
            snapshot?.modelConfigId == null ||
            !(snapshot?.models.any((option) => option.value == requestedModel) ?? false))) {
      throw PluginStaleOptionsException(
        operation: operation,
        message: "GitHub Copilot no longer offers the selected model",
      );
    }
    if (agent != null &&
        agent.isNotEmpty &&
        !fallbackAgent &&
        (snapshot?.modeConfigId == null || _resolveOption(valueOrName: agent, options: modes) == null)) {
      throw PluginStaleOptionsException(
        operation: operation,
        message: "GitHub Copilot no longer offers the selected mode",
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
        message: "GitHub Copilot no longer offers the selected reasoning level",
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
    // COMPATIBILITY 2026-09-21 (v1.9.0): Only the default mode is advertised, but
    // stored session and new-session defaults can still name another mode, and
    // public apps older than v1.8.3 send a stored agent without checking the
    // catalog. It is honoured rather than run in the default. Match only the
    // default once those apps are unsupported and no stored default can still
    // name another mode.
    final requestedMode = agent == null
        ? null
        : _resolveOption(valueOrName: agent, options: snapshot?.modes ?? const []);
    final reasoning = _reasoningByModel[model?.modelID ?? snapshot?.currentModelValue];
    final selections = [
      (configId: snapshot?.modelConfigId, value: model?.modelID, kind: CopilotConfigOptionKind.model),
      (configId: snapshot?.modeConfigId, value: requestedMode, kind: CopilotConfigOptionKind.mode),
      (
        configId: reasoning?.configId,
        value: variant?.id,
        kind: CopilotConfigOptionKind.thoughtLevel,
      ),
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

  List<PluginAgent> get agents => _agents();

  PluginProvidersResult get providers => _providers();

  void resetConnection() {
    _snapshot = null;
    _defaultModelValue = null;
    _defaultModeValue = null;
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
    required CopilotConfigOptionKind kind,
  }) async {
    try {
      final result = await configRepository.setConfigOption(
        sessionId: sessionId,
        configId: configId,
        value: value,
      );
      if (result == null) throw StateError("GitHub Copilot returned no session configuration");
      final updated = CopilotCatalogRepository.mapSessionResult(result: result);
      final applied = switch (kind) {
        CopilotConfigOptionKind.model => updated.currentModelValue,
        CopilotConfigOptionKind.mode => updated.currentModeValue,
        CopilotConfigOptionKind.thoughtLevel => updated.currentThoughtLevelValue,
      };
      if (applied != value) throw StateError("GitHub Copilot returned a different session option value");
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
          message: "GitHub Copilot rejected the requested session option",
          cause: error,
        ),
        stack,
      );
    }
  }

  PluginSessionOptions _options() => PluginSessionOptions(
    agents: _agents(),
    providers: _providers(),
    commands: commands,
    completeness: _snapshot != null && _commandTracker.hasSnapshot
        ? PluginSessionOptionsCompleteness.complete
        : PluginSessionOptionsCompleteness.partial,
  );

  List<PluginAgent> _agents() {
    final modes = _snapshot?.modes ?? const [];
    if (modes.isEmpty) {
      return const [
        PluginAgent(
          name: CopilotPluginIdentity.displayName,
          description: "GitHub Copilot CLI session",
          model: null,
          mode: PluginAgentMode.primary,
          hidden: false,
        ),
      ];
    }
    // Only the default mode is advertised: the CLI's other modes are harness
    // modes, not agents.
    final mode = modes.where((mode) => mode.value == _defaultModeValue).firstOrNull ?? modes.first;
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
          name: CopilotPluginIdentity.displayName,
          authType: PluginProviderAuthType.unknown,
          models: CatalogStrengthOrder.models(
            [
              for (final model in models)
                PluginModel(
                  fastMode: null,
                  id: model.value,
                  name: model.name,
                  // Strongest first; the level Copilot's session selects stays the default.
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
    for (final thoughtLevel in _reasoningByModel[modelValue]?.options ?? const <CopilotCatalogOption>[])
      thoughtLevel.value,
  ];

  /// Records [snapshot]'s reasoning levels for its model. Only a snapshot that
  /// [reportsDefault] sets the advertised default; a live turn's override keeps
  /// the default discovery saw.
  void _captureReasoning(CopilotSessionConfigSnapshot snapshot, {required bool reportsDefault}) {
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
    if (remaining <= Duration.zero) throw TimeoutException("GitHub Copilot option discovery exceeded its deadline");
    return remaining;
  }

  Duration _remainingOrMinimum({required Stopwatch stopwatch}) {
    final remaining = _discoveryTimeout - stopwatch.elapsed;
    return remaining > Duration.zero ? remaining : const Duration(seconds: 1);
  }

  static String? _resolveOption({
    required String valueOrName,
    required List<CopilotCatalogOption> options,
  }) {
    for (final option in options) {
      if (option.value == valueOrName || option.name == valueOrName) return option.value;
    }
    return null;
  }
}
