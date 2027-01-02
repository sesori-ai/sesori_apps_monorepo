import "dart:async";

import "package:rxdart/rxdart.dart";
import "package:sesori_bridge/src/runtime/plugin_generation_factory.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

TestPluginRuntime createTestPluginRuntime({
  required Iterable<BridgePluginApi> plugins,
  Set<String>? eligiblePluginIds,
}) {
  return TestPluginRuntime(
    plugins: {for (final plugin in plugins) plugin.id: plugin},
    eligiblePluginIds: eligiblePluginIds,
  );
}

PluginRuntime createAlwaysCurrentTestPluginRuntime() => _AlwaysCurrentTestPluginRuntime();

PluginRuntime createRegisteredTestPluginRuntime({
  required Iterable<String> pluginIds,
  Map<String, Set<PluginMcpCapability>> mcpCapabilities = const {},

  /// The setup check of each plugin here answers only once its gate completes.
  Map<String, Completer<PluginSetupStatus>> setupGates = const {},
}) {
  return PluginRuntime(
    registrations: [
      for (final pluginId in pluginIds)
        PluginRuntimeRegistration(
          descriptor: _TestDescriptor(
            id: pluginId,
            mcpCapabilities: mcpCapabilities[pluginId] ?? const {},
            setupGate: setupGates[pluginId],
          ),
          config: const PluginConfig(values: {}),
          stateDirectory: ".",
          store: const _UnusedHostJsonStore(),
        ),
    ],
    generationFactory: const _UnusedGenerationFactory(),
    setupProcesses: const _UnusedHostProcessService(),
    environment: const {},
    clock: const ServerClock(),
    shutdownBudget: const Duration(seconds: 1),
  );
}

/// A runtime whose only harness, [api], is enabled and not checked yet. Each
/// check of its setup takes the next of [checks]. Its start waits for
/// [startGate].
PluginRuntime createUncheckedTestPluginRuntime({
  required NativeProjectsPluginApi api,
  required List<PluginSetupStatus> checks,
  Future<void>? startGate,
}) =>
    PluginRuntime(
      registrations: [
        PluginRuntimeRegistration(
          descriptor: _CheckedDescriptor(id: api.id, checks: checks),
          config: const PluginConfig(values: {}),
          stateDirectory: ".",
          store: const _UnusedHostJsonStore(),
        ),
      ],
      generationFactory: _ApiGenerationFactory(api: api, startGate: startGate),
      setupProcesses: const _UnusedHostProcessService(),
      environment: const {},
      clock: const ServerClock(),
      shutdownBudget: const Duration(seconds: 1),
    )..applyAccess(
      entries: [PluginRuntimeAccess(pluginId: api.id, gate: PluginRuntimeAccessGate.enabled, startAllowed: false)],
    );

class const _CheckedDescriptor({
  required super.id,
  required final List<PluginSetupStatus> _checks,
}) extends _TestDescriptor {
  this : super(mcpCapabilities: const {}, setupGate: null);

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.native;

  @override
  bool get setupChecksLogin => true;

  @override
  Future<PluginSetupStatus> inspectSetup({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async => _checks.removeAt(0);
}

class const _ApiGenerationFactory({required final BridgePluginApi _api, required final Future<void>? _startGate})
    implements PluginGenerationFactory {
  @override
  Future<void> enforceBridgeOwnership() async {}

  @override
  Stream<PluginGenerationStartEvent> start({
    required PluginRuntimeRegistration registration,
    required StartAbortSignal startAborted,
    required PluginGenerationResidencyController residency,
  }) async* {
    await _startGate;
    yield PluginGenerationStarted(plugin: _ApiPlugin(api: _api));
  }
}

class _ApiPlugin({@override required final BridgePluginApi api}) implements BridgePlugin {
  final BehaviorSubject<PluginStatus> _status = BehaviorSubject.seeded(const PluginReady());
  final BehaviorSubject<PluginWorkState> _workState = BehaviorSubject.seeded(PluginWorkState.idle);

  @override
  Future<void> onStarted() async {}

  @override
  PluginStatus get currentStatus => _status.value;

  @override
  Stream<PluginStatus> get status => _status.stream;

  @override
  PluginWorkState get currentWorkState => _workState.value;

  @override
  Stream<PluginWorkState> get workState => _workState.stream;

  @override
  PluginDiagnostics describe() => PluginDiagnostics(pluginId: api.id, endpoint: null, details: const {});

  @override
  Future<Set<String>> interruptActiveWork({required Duration budget}) async => const {};

  /// Takes a moment, as a real process does; nothing can be sent meanwhile.
  @override
  Future<void> shutdown({required Duration? budget}) => Future<void>.delayed(const Duration(milliseconds: 100));
}

class TestPluginRuntime({
  required Map<String, BridgePluginApi> plugins,
  required Set<String>? eligiblePluginIds,
}) extends PluginRuntime {
  this
    : super(
        registrations: const [],
        generationFactory: const _UnusedGenerationFactory(),
        setupProcesses: const _UnusedHostProcessService(),
        environment: const {},
        clock: const ServerClock(),
        shutdownBudget: const Duration(seconds: 1),
      );

  final Map<String, BridgePluginApi> _plugins = Map<String, BridgePluginApi>.unmodifiable(plugins);
  final Set<String> _eligiblePluginIds = Set<String>.unmodifiable(eligiblePluginIds ?? plugins.keys);
  final Map<String, PluginRuntimeState> _states = {};
  final Map<String, PluginRuntimeTransition> _transitions = {};
  final Map<String, PluginSetupStatus> _setups = {};
  final StreamController<List<PluginRuntimeSnapshot>> _snapshotChanges = StreamController.broadcast(sync: true);
  final StreamController<SourcedPluginRuntimeEvent> _runtimeEvents = StreamController.broadcast(sync: true);

  /// Plugin ids that are registered but not running, so `useIfActive` reports
  /// them as unavailable while `use` would start them.
  final Set<String> stoppedPluginIds = {};
  final Map<String, PluginQuotaReportingSupport> quotaReportingSupportByPlugin = {};

  /// Plugin ids whose descriptor takes image parts inline: all of them unless
  /// a test removes one, as nearly every production plugin takes them.
  late final Set<String> promptAttachmentPluginIds = {..._plugins.keys};
  late final Set<String> invocationNamingPluginIds = {..._plugins.keys};

  /// Plugin ids whose descriptor declares side questions: none unless a test
  /// adds one, as no production plugin declares them by default.
  final Set<String> sideQuestionPluginIds = {};

  /// Plugin ids whose launches carry Sesori's tools: none unless a test adds
  /// one.
  final Set<String> sesoriToolsPluginIds = {};

  /// Plugin ids whose history proves a prompt: `history-<promptId>` is its
  /// message there. None unless a test adds one.
  final Set<String> historyProvingPluginIds = {};
  Completer<void>? useStarted;
  Future<void>? useGate;
  bool generationCurrent = true;
  bool eventGenerationCurrent = true;
  int currentGeneration = 1;

  /// When the interrupts of a bridge shutdown end.
  Future<void> shutdownInterrupts = Future<void>.value();

  @override
  Future<void> get shutdownInterruptsSettled => shutdownInterrupts;

  @override
  /// Mirrors production, where this reports only routable plugins — so a
  /// stopped one must not appear here, or a test could pass while the real
  /// runtime reports no active backend.
  Set<String> get activePluginIds =>
      Set<String>.unmodifiable(_plugins.keys.where((id) => !stoppedPluginIds.contains(id)));

  @override
  Set<String> get eligiblePluginIds => _eligiblePluginIds;

  @override
  Set<String> get startAllowedPluginIds => Set<String>.unmodifiable(_plugins.keys);

  @override
  String? historyMessageId({required String pluginId, required String promptId}) =>
      historyProvingPluginIds.contains(pluginId) ? "history-$promptId" : null;

  @override
  PluginQuotaReportingSupport quotaReportingSupport({required String pluginId}) =>
      quotaReportingSupportByPlugin[pluginId] ?? PluginQuotaReportingSupport.unavailable;

  @override
  bool supportsPromptAttachments({required String pluginId}) => promptAttachmentPluginIds.contains(pluginId);

  @override
  bool namesCommandInvocations({required String pluginId}) => invocationNamingPluginIds.contains(pluginId);

  @override
  bool supportsSideQuestions({required String pluginId}) => sideQuestionPluginIds.contains(pluginId);

  /// Plugin ids whose descriptor reports weekly allowances: none unless a
  /// test adds one.
  final Set<String> weeklyAllowancePluginIds = {};

  @override
  bool reportsWeeklyAllowance({required String pluginId}) => weeklyAllowancePluginIds.contains(pluginId);

  @override
  bool injectsSesoriTools({required String pluginId}) => sesoriToolsPluginIds.contains(pluginId);

  /// What [sessionHistoryStores] reports.
  List<HarnessSessionHistoryStore> historyStores = [];

  @override
  Future<List<HarnessSessionHistoryStore>> sessionHistoryStores() async => historyStores;

  /// Backend activity times by backend session id, as a dormant descriptor
  /// would read them. Absent sessions report unavailable.
  final Map<String, int> sessionActivityById = {};
  final List<String> sessionActivityReads = [];

  @override
  Future<PluginSessionActivityResult> readSessionActivity({
    required String pluginId,
    required String sessionId,
    required String directory,
  }) async {
    sessionActivityReads.add(sessionId);
    return switch (sessionActivityById[sessionId]) {
      final updatedAt? => PluginSessionActivityAvailable(updatedAt: updatedAt),
      null => const PluginSessionActivityUnavailable(),
    };
  }

  /// Mirrors a descriptor that declares exactly the MCP interfaces its plugin
  /// implements, so declared support holds while the plugin is stopped.
  @override
  Set<PluginMcpCapability> mcpCapabilities({required String pluginId, required Enum operation}) {
    final plugin = _plugins[pluginId];
    if (plugin == null) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin $pluginId is unknown",
      );
    }
    return {
      if (plugin is McpManagementPluginApi) PluginMcpCapability.management,
      if (plugin is McpAuthenticationPluginApi) PluginMcpCapability.authentication,
      if (plugin is McpConnectorSetupPluginApi) PluginMcpCapability.connectorSetup,
    };
  }

  @override
  bool isCurrentGeneration({required String pluginId, required int generation}) {
    return generationCurrent && generation == currentGeneration && _plugins.containsKey(pluginId);
  }

  bool _isCurrentEventGeneration({required String pluginId, required int generation}) {
    return eventGenerationCurrent && generation == currentGeneration && _plugins.containsKey(pluginId);
  }

  @override
  bool isCurrentEvent({
    required String pluginId,
    required int generation,
    required bool allowDuringStop,
  }) {
    return isCurrentGeneration(pluginId: pluginId, generation: generation) ||
        (allowDuringStop && _isCurrentEventGeneration(pluginId: pluginId, generation: generation));
  }

  @override
  void requireCurrentGeneration({
    required String pluginId,
    required int generation,
    required Enum operation,
  }) {
    if (!isCurrentGeneration(pluginId: pluginId, generation: generation)) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin generation changed during operation",
      );
    }
  }

  @override
  void applyAccess({required List<PluginRuntimeAccess> entries}) {}

  @override
  List<PluginRuntimeSnapshot> get snapshot => [
    for (final plugin in _plugins.values) _snapshotFor(plugin),
  ];

  @override
  Stream<List<PluginRuntimeSnapshot>> get snapshots => Rx.concat([Stream.value(snapshot), _snapshotChanges.stream]);

  void emitRuntimeState({
    required String pluginId,
    required PluginRuntimeState state,
    PluginRuntimeTransition transition = PluginRuntimeTransition.none,
    PluginSetupStatus setup = const PluginSetupReady(),
  }) {
    if (!_plugins.containsKey(pluginId)) throw ArgumentError.value(pluginId, "pluginId", "is not registered");
    _states[pluginId] = state;
    _setups[pluginId] = setup;
    _transitions[pluginId] = transition;
    _snapshotChanges.add(snapshot);
  }

  @override
  Stream<SourcedPluginRuntimeEvent> get backendEvents {
    return Rx.merge([
      for (final plugin in _plugins.values)
        plugin.events.map(
          (event) => (
            pluginId: plugin.id,
            generation: currentGeneration,
            event: event,
            allowDuringStop: false,
            terminalHandoffConsumed: null,
          ),
        ),
      _runtimeEvents.stream,
    ]);
  }

  void emitRuntimeEvent({
    required String pluginId,
    required BridgeSseEvent event,
    required bool allowDuringStop,
    required Completer<void>? terminalHandoffConsumed,
  }) {
    _runtimeEvents.add((
      pluginId: pluginId,
      generation: currentGeneration,
      event: event,
      allowDuringStop: allowDuringStop,
      terminalHandoffConsumed: terminalHandoffConsumed,
    ));
  }

  @override
  Stream<SourcedPluginProvisionProgress> get provisionProgress => const Stream.empty();

  @override
  Future<void> shutdownStartedPlugins() async {}

  @override
  Future<void> dispose() async {
    if (!_runtimeEvents.isClosed) await _runtimeEvents.close();
    if (!_snapshotChanges.isClosed) await _snapshotChanges.close();
  }

  @override
  Future<T> use<T>({
    required String pluginId,
    required Enum operation,
    required Future<T> Function(BridgePluginApi api) body,
  }) async {
    if (useStarted case final started? when !started.isCompleted) started.complete();
    if (useGate case final gate?) await gate;
    final plugin = _plugins[pluginId];
    if (plugin == null) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin $pluginId is not running",
      );
    }
    final result = await body(plugin);
    requireCurrentGeneration(pluginId: pluginId, generation: currentGeneration, operation: operation);
    return result;
  }

  @override
  Future<({T value, int generation})> useWithGeneration<T>({
    required String pluginId,
    required Enum operation,
    required PluginGenerationResidency residency,
    required Future<T> Function(BridgePluginApi api) body,
  }) async {
    final plugin = _plugins[pluginId];
    if (plugin == null) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin $pluginId is not running",
      );
    }
    final generation = currentGeneration;
    final value = await body(plugin);
    requireCurrentGeneration(pluginId: pluginId, generation: generation, operation: operation);
    return (value: value, generation: generation);
  }

  @override
  Future<R> useAndCommit<P, R>({
    required String pluginId,
    required Enum operation,
    required Future<P> Function(BridgePluginApi api) prepare,
    required Future<R> Function(P prepared, int generation) commit,
  }) async {
    final plugin = _plugins[pluginId];
    if (plugin == null) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin $pluginId is not running",
      );
    }
    final prepared = await prepare(plugin);
    requireCurrentGeneration(pluginId: pluginId, generation: currentGeneration, operation: operation);
    final result = await commit(prepared, currentGeneration);
    requireCurrentGeneration(pluginId: pluginId, generation: currentGeneration, operation: operation);
    return result;
  }

  @override
  Future<R> commitCurrentGeneration<R>({
    required String pluginId,
    required int generation,
    required Enum operation,
    required Future<R> Function() commit,
  }) async {
    requireCurrentGeneration(pluginId: pluginId, generation: generation, operation: operation);
    final result = await commit();
    requireCurrentGeneration(pluginId: pluginId, generation: generation, operation: operation);
    return result;
  }

  @override
  Stream<T> useCatalogImportStream<T>({
    required String pluginId,
    required Enum operation,
    required PluginCatalogCancellationSignal cancellation,
    required Stream<T> Function(PluginCatalogImportSource source) body,
  }) {
    final plugin = _plugins[pluginId];
    if (plugin == null) {
      return Stream.error(
        PluginOperationException(
          operation: operation.name,
          statusCode: 503,
          message: "plugin $pluginId is not running",
        ),
      );
    }
    return body(
      PluginCatalogImportLiveSource(
        authority: const _TestCatalogAuthority(),
        cancellation: cancellation,
        api: plugin,
      ),
    );
  }

  @override
  void requireCatalogImportAuthority({
    required PluginCatalogImportAuthority authority,
    required Enum operation,
  }) {
    requireCurrentGeneration(
      pluginId: _plugins.keys.single,
      generation: currentGeneration,
      operation: operation,
    );
  }

  @override
  Future<R> commitCatalogImport<R>({
    required PluginCatalogImportAuthority authority,
    required Enum operation,
    required Future<R> Function() commit,
  }) async {
    requireCurrentGeneration(
      pluginId: _plugins.keys.single,
      generation: currentGeneration,
      operation: operation,
    );
    final result = await commit();
    requireCurrentGeneration(
      pluginId: _plugins.keys.single,
      generation: currentGeneration,
      operation: operation,
    );
    return result;
  }

  @override
  Stream<T> useStreamIfActive<T>({
    required String pluginId,
    required Enum operation,
    required Stream<T> Function(BridgePluginApi api, int generation) body,
  }) {
    if (stoppedPluginIds.contains(pluginId)) return const Stream.empty();
    final plugin = _plugins[pluginId];
    if (plugin == null) {
      return Stream.error(
        PluginOperationException(
          operation: operation.name,
          statusCode: 503,
          message: "plugin $pluginId is not running",
        ),
      );
    }
    return body(plugin, currentGeneration);
  }

  @override
  Future<T?> useIfActive<T>({
    required String pluginId,
    required Enum operation,
    required Future<T> Function(BridgePluginApi api, int generation) body,
  }) async {
    // Mirrors the production guard: a registered but stopped plugin is not
    // routable, so callers that decline to start one receive null rather than
    // a live API. Without this a test could not distinguish "asked a running
    // backend" from "declined to start a stopped one".
    if (stoppedPluginIds.contains(pluginId)) return null;
    final plugin = _plugins[pluginId];
    return await (plugin == null ? null : body(plugin, currentGeneration));
  }

  PluginRuntimeSnapshot _snapshotFor(BridgePluginApi plugin) {
    return PluginRuntimeSnapshot(
      pluginId: plugin.id,
      projectOwnership: plugin is NativeProjectsPluginApi
          ? PluginProjectOwnership.native
          : PluginProjectOwnership.bridgeDerived,
      setup: _setups[plugin.id] ?? const PluginSetupReady(),
      setupSource: PluginSetupSource.inspection,
      accessGate: PluginRuntimeAccessGate.enabled,
      startAllowed: true,
      generation: currentGeneration,
      state: _states[plugin.id] ?? const PluginRuntimeActive(),
      workState: PluginWorkState.idle,
      leaseCount: 0,
      transition: _transitions[plugin.id] ?? PluginRuntimeTransition.none,
      generationResidency: PluginGenerationResidency.normal,
      signInCheckDue: false,
    );
  }
}

class _AlwaysCurrentTestPluginRuntime() extends TestPluginRuntime {
  this : super(plugins: const {}, eligiblePluginIds: null);

  @override
  bool isCurrentGeneration({required String pluginId, required int generation}) => generation == 1;

  @override
  bool isCurrentEvent({
    required String pluginId,
    required int generation,
    required bool allowDuringStop,
  }) => generation == 1;
}

class const _TestCatalogAuthority() implements PluginCatalogImportAuthority;

class const _UnusedGenerationFactory() implements PluginGenerationFactory {
  @override
  Future<void> enforceBridgeOwnership() async {}

  @override
  Stream<PluginGenerationStartEvent> start({
    required PluginRuntimeRegistration registration,
    required StartAbortSignal startAborted,
    required PluginGenerationResidencyController residency,
  }) => throw UnsupportedError("test runtime is already active");
}

class const _TestDescriptor({
  @override required final String id,
  @override required final Set<PluginMcpCapability> mcpCapabilities,
  required final Completer<PluginSetupStatus>? setupGate,
}) extends BridgePluginDescriptor {
  @override
  Future<PluginSetupStatus> inspectSetup({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async => await setupGate?.future ?? const PluginSetupReady();

  @override
  String get displayName => id;

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.bridgeDerived;

  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.project;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.steer;

  @override
  List<PluginOption> get options => const [];

  @override
  Future<BridgePlugin> start(PluginHost host) => throw UnsupportedError("unused");
}

class const _UnusedHostJsonStore() implements HostJsonStore {
  @override
  HostJsonStore scope({required String directoryName}) => throw UnsupportedError("Unused child store");

  @override
  Future<void> delete({required String name}) => throw UnsupportedError("unused");

  @override
  Future<void> quarantine({required String name, required String quarantinedName}) => throw UnsupportedError("unused");

  @override
  Future<String?> readRestricted({required String name}) => read(name: name);

  @override
  Future<String?> read({required String name}) => throw UnsupportedError("unused");

  @override
  Future<String?> update({
    required String name,
    required FutureOr<String?> Function(String? current) transform,
  }) => throw UnsupportedError("unused");

  @override
  Future<void> writeRestricted({required String name, required String contents}) =>
      write(name: name, contents: contents);

  @override
  Future<void> write({required String name, required String contents}) => throw UnsupportedError("unused");
}

class const _UnusedHostProcessService() implements HostProcessService {
  @override
  Future<ProcessIdentity?> inspect({required int pid}) => throw UnsupportedError("unused");

  @override
  Future<SignalResult> signalForce({required int pid}) => throw UnsupportedError("unused");

  @override
  Future<SignalResult> signalGraceful({required int pid}) => throw UnsupportedError("unused");

  @override
  Future<SpawnedProcess> spawn({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
    required ProcessLifetime lifetime,
  }) => throw UnsupportedError("unused");
}
