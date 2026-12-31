import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/sesori_skill_bundle_storage.dart";
import "package:sesori_bridge/src/repositories/sesori_mcp_grant_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_skill_bundle_repository.dart";
import "package:sesori_bridge/src/runtime/plugin_generation_factory.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_bridge/src/server/api/runtime_file_api.dart";
import "package:sesori_bridge/src/server/host/bridge_host_json_store.dart";
import "package:sesori_bridge/src/server/host/plugin_state_directory.dart";
import "package:sesori_bridge/src/server/repositories/process_repository.dart";
import "package:sesori_bridge/src/server/repositories/startup_mutex_repository.dart";
import "package:sesori_bridge/src/server/services/bridge_instance_service.dart";
import "package:sesori_bridge/src/updater/models/managed_runtime_paths.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart" show AllPathsReadable;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

Future<void> main(List<String> args) async {
  final selectedCount = _readInt(args: args, name: "plugins", fallback: 1);
  final warmupCount = _readInt(args: args, name: "warmup", fallback: 3);
  final sampleCount = _readInt(args: args, name: "samples", fallback: 20);
  if (![1, 3, 8].contains(selectedCount)) {
    throw ArgumentError.value(selectedCount, "plugins", "must be 1, 3, or 8");
  }
  if (warmupCount < 0) {
    throw const FormatException("--warmup must be a non-negative integer");
  }
  if (sampleCount < 1) {
    throw const FormatException("--samples must be a positive integer");
  }

  for (var index = 0; index < warmupCount; index++) {
    await _runFixture(selectedCount: selectedCount);
  }
  final samples = <_StartupSample>[];
  for (var index = 0; index < sampleCount; index++) {
    samples.add(await _runFixture(selectedCount: selectedCount));
  }

  final totalMicros = [for (final sample in samples) sample.totalMicros]..sort();
  final firstOperationalMicros = [for (final sample in samples) sample.firstOperationalMicros]..sort();
  final perPlugin = <String, List<int>>{};
  for (final sample in samples) {
    for (final entry in sample.startMicros.entries) {
      (perPlugin[entry.key] ??= <int>[]).add(entry.value);
    }
  }

  stdout.writeln(
    jsonEncode({
      "schemaVersion": 1,
      "benchmark": "multi_plugin_startup",
      "commit": Platform.environment["GIT_COMMIT"] ?? "working-tree",
      "os": Platform.operatingSystem,
      "osVersion": Platform.operatingSystemVersion,
      "cpu": Platform.environment["PROCESSOR_IDENTIFIER"] ?? Platform.environment["HOSTTYPE"] ?? "unknown",
      "warmupCount": warmupCount,
      "sampleCount": sampleCount,
      "selectedCount": selectedCount,
      "totalStartupMicros": _percentiles(totalMicros),
      "firstOperationalMicros": _percentiles(firstOperationalMicros),
      "perPluginStartMicros": {
        for (final entry in perPlugin.entries) entry.key: _percentiles(entry.value..sort()),
      },
      "maximumConcurrentStarts": samples.map((sample) => sample.maximumConcurrentStarts).reduce(max),
      "mutexAcquisitionCount": samples.map((sample) => sample.mutexAcquisitionCount).toSet().single,
      "singletonEnforcementCount": samples.map((sample) => sample.singletonEnforcementCount).toSet().single,
      "stateDirectories": samples.last.stateDirectories,
      "provisioningOrder": samples.last.provisioningOrder,
    }),
  );
}

Future<_StartupSample> _runFixture({required int selectedCount}) async {
  final runtimeDirectory = await Directory.systemTemp.createTemp(
    "sesori-multi-plugin-startup-benchmark-$selectedCount-",
  );

  final stopwatch = Stopwatch()..start();
  final probe = _StartupProbe(stopwatch: stopwatch);
  final descriptors = [
    for (var index = 0; index < selectedCount; index++) _FakeDescriptor(id: "plugin-$index", probe: probe),
  ];
  final startupMutexRepository = _FakeStartupMutexRepository();
  final bridgeInstanceService = _FakeBridgeInstanceService();
  final managedRuntimePaths = ManagedRuntimePaths(
    installRoot: runtimeDirectory.path,
    binaryPath: p.join(runtimeDirectory.path, "bin", "sesori-bridge"),
  );
  final generationFactory = PluginGenerationFactory(
    pathAccess: const AllPathsReadable(),
    skillBundles: SesoriSkillBundleRepository(
      storage: SesoriSkillBundleStorage(directoryPath: p.join(runtimeDirectory.path, "agent-skills")),
    ),
    managedRuntimePaths: managedRuntimePaths,
    currentBridgeIdentity: ProcessIdentity(
      pid: 1,
      startMarker: "benchmark",
      executablePath: "/fixture/sesori-bridge",
      commandLine: "/fixture/sesori-bridge",
      ownerUser: null,
      capturedAt: DateTime.utc(2026, 7, 17),
    ),
    ownerSessionId: "benchmark-owner",
    startupMutexRepository: startupMutexRepository,
    bridgeInstanceService: bridgeInstanceService,
    processRepository: _FakeProcessRepository(),
    clock: const ServerClock(),
    environment: const <String, String>{},
    processesOf: ({required pluginId}) => const _UnusedHostProcessService(),
    resolveIdleTimeoutMins: ({required pluginId}) => 10,
    settingsChanges: const Stream<Object?>.empty(),
    sesoriMcpUrl: Uri.parse("http://127.0.0.1:1/mcp"),
    sesoriMcpGrants: SesoriMcpGrantRepository(random: Random()),
    enabledToolGroups: () => const {},
    hasSesoriProfiles: () => false,
  );
  final runtime =
      PluginRuntime(
        registrations: [
          for (final descriptor in descriptors)
            PluginRuntimeRegistration(
              descriptor: descriptor,
              config: const PluginConfig(values: <String, Object?>{}),
              stateDirectory: pluginStateDirectoryPath(
                paths: managedRuntimePaths,
                pluginId: descriptor.id,
                stateStorage: descriptor.stateStorage,
              ),
              store: BridgeHostJsonStore(
                restrictedValues: null,
                fileApi: RuntimeFileApi(
                  runtimeDirectory: pluginStateDirectoryPath(
                    paths: managedRuntimePaths,
                    pluginId: descriptor.id,
                    stateStorage: descriptor.stateStorage,
                  ),
                ),
              ),
            ),
        ],
        generationFactory: generationFactory,
        setupProcesses: const _UnusedHostProcessService(),
        environment: const {},
        clock: const ServerClock(),
        shutdownBudget: const Duration(seconds: 1),
      )..applyAccess(
        entries: [
          for (final descriptor in descriptors)
            PluginRuntimeAccess(
              pluginId: descriptor.id,
              gate: PluginRuntimeAccessGate.enabled,
              startAllowed: true,
            ),
        ],
      );

  try {
    await generationFactory.enforceBridgeOwnership();
    await runtime.startEager(pluginIds: descriptors.map((descriptor) => descriptor.id).toList());
    final totalMicros = stopwatch.elapsedMicroseconds;

    if (startupMutexRepository.acquisitionCount != 1 || bridgeInstanceService.enforcementCount != 1) {
      throw StateError("startup fixture did not use one mutex/enforcement");
    }
    if (probe.stateDirectories.toSet().length != selectedCount) {
      throw StateError("plugin state directories are not unique");
    }
    final expectedStateDirectories = [
      for (final descriptor in descriptors) p.join(runtimeDirectory.path, "plugins", descriptor.id),
    ];
    if (!_equalLists(left: probe.stateDirectories, right: expectedStateDirectories)) {
      throw StateError("plugin state directories did not come from the production host composition");
    }
    if (!_equalLists(left: probe.provisioningOrder, right: descriptors.map((descriptor) => descriptor.id).toList())) {
      throw StateError("provisioning order changed");
    }
    final expectedOperations = [
      for (final descriptor in descriptors) ...[
        "provision:${descriptor.id}",
        "ready:${descriptor.id}",
        "start:${descriptor.id}",
      ],
    ];
    if (!_equalLists(left: probe.operations, right: expectedOperations)) {
      throw StateError("a plugin was not launched immediately after its provisioning phase");
    }
    if (selectedCount > 1 && probe.maximumConcurrentStarts < 2) {
      throw StateError("plugin starts did not overlap");
    }
    if (runtime.activePluginIds.length != selectedCount) {
      throw StateError("composition occurred before every lifecycle settlement");
    }
    final firstOperationalMicros = probe.firstOperationalMicros;
    if (firstOperationalMicros == null) throw StateError("no plugin became operational");
    return _StartupSample(
      totalMicros: totalMicros,
      firstOperationalMicros: firstOperationalMicros,
      startMicros: probe.startMicros,
      maximumConcurrentStarts: probe.maximumConcurrentStarts,
      mutexAcquisitionCount: startupMutexRepository.acquisitionCount,
      singletonEnforcementCount: bridgeInstanceService.enforcementCount,
      stateDirectories: probe.stateDirectories,
      provisioningOrder: probe.provisioningOrder,
    );
  } finally {
    await runtime.dispose();
    if (runtimeDirectory.existsSync()) {
      await runtimeDirectory.delete(recursive: true);
    }
  }
}

Map<String, int> _percentiles(List<int> sorted) => {
  "p50": sorted[_percentileIndex(length: sorted.length, percentile: 0.50)],
  "p95": sorted[_percentileIndex(length: sorted.length, percentile: 0.95)],
  "p99": sorted[_percentileIndex(length: sorted.length, percentile: 0.99)],
  "max": sorted.last,
};

int _percentileIndex({required int length, required double percentile}) {
  return ((length - 1) * percentile).ceil().clamp(0, length - 1);
}

int _readInt({required List<String> args, required String name, required int fallback}) {
  final prefix = "--$name=";
  for (final argument in args) {
    if (argument.startsWith(prefix)) return int.parse(argument.substring(prefix.length));
  }
  return fallback;
}

bool _equalLists<T>({required List<T> left, required List<T> right}) {
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

class const _UnusedHostProcessService() implements HostProcessService {
  @override
  Object? noSuchMethod(Invocation invocation) => throw UnsupportedError("setup inspection is not benchmarked");
}

class _StartupProbe({required final Stopwatch stopwatch}) {
  final List<String> provisioningOrder = <String>[];
  final List<String> operations = <String>[];
  final List<String> stateDirectories = <String>[];
  final Map<String, int> startMicros = <String, int>{};
  int concurrentStarts = 0;
  int maximumConcurrentStarts = 0;
  int? firstOperationalMicros;
}

class const _StartupSample({
  required final int totalMicros,
  required final int firstOperationalMicros,
  required final Map<String, int> startMicros,
  required final int maximumConcurrentStarts,
  required final int mutexAcquisitionCount,
  required final int singletonEnforcementCount,
  required final List<String> stateDirectories,
  required final List<String> provisioningOrder,
});

class const _FakeDescriptor({@override required final String id, required final _StartupProbe _probe})
    extends BridgePluginDescriptor {
  @override
  String get displayName => id;

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.native;

  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.project;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.steer;

  @override
  List<PluginOption> get options => const [];

  @override
  Stream<RuntimeProvisionProgress> ensureRuntime({required PluginHost host}) async* {
    _probe.provisioningOrder.add(id);
    _probe.operations.add("provision:$id");
    await Future<void>.delayed(const Duration(milliseconds: 1));
    _probe.operations.add("ready:$id");
  }

  @override
  Future<BridgePlugin> start(PluginHost host) async {
    _probe.operations.add("start:$id");
    _probe.stateDirectories.add(host.stateDirectory);
    final launchedAt = _probe.stopwatch.elapsedMicroseconds;
    _probe.concurrentStarts++;
    _probe.maximumConcurrentStarts = max(_probe.maximumConcurrentStarts, _probe.concurrentStarts);
    await Future<void>.delayed(const Duration(milliseconds: 3));
    _probe.concurrentStarts--;
    _probe.startMicros[id] = _probe.stopwatch.elapsedMicroseconds - launchedAt;
    _probe.firstOperationalMicros ??= _probe.stopwatch.elapsedMicroseconds;
    return _FakePlugin(id: id);
  }
}

class _FakePlugin({required String id}) implements BridgePlugin {
  this : _statusController = StreamController<PluginStatus>()..add(const PluginReady());

  final _FakePluginApi _api = _FakePluginApi(id);
  final StreamController<PluginStatus> _statusController;
  Future<void>? _shutdownFuture;

  @override
  BridgePluginApi get api => _api;

  @override
  PluginStatus get currentStatus => const PluginReady();

  @override
  Stream<PluginStatus> get status => _statusController.stream;

  @override
  PluginWorkState get currentWorkState => PluginWorkState.idle;

  @override
  Stream<PluginWorkState> get workState => Stream<PluginWorkState>.multi(
    (listener) => listener.add(PluginWorkState.idle),
    isBroadcast: true,
  );

  @override
  PluginDiagnostics describe() => PluginDiagnostics(pluginId: _api.id, endpoint: null, details: const {});

  @override
  Future<void> onStarted() async {}

  @override
  Future<Set<String>> interruptActiveWork({required Duration budget}) async => const {};

  @override
  Future<void> shutdown({required Duration? budget}) => _shutdownFuture ??= Future.wait([
    _statusController.close(),
    _api.dispose(),
  ]);
}

class _FakePluginApi(@override final String id) extends NativeProjectsPluginApi {
  final StreamController<BridgeSseEvent> _eventsController = StreamController<BridgeSseEvent>();

  @override
  Stream<BridgeSseEvent> get events => _eventsController.stream;

  Future<void> dispose() => _eventsController.close();

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => throw UnimplementedError();

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStartupMutexRepository() implements StartupMutexRepository {
  int acquisitionCount = 0;

  @override
  Future<T> withLock<T>({
    required int bridgePid,
    required String? bridgeStartMarker,
    required Future<T> Function() onLockAcquired,
    required Future<T> Function(StartupLockRejection rejection) onLockRejected,
  }) {
    acquisitionCount++;
    return onLockAcquired();
  }
}

class _FakeBridgeInstanceService() implements BridgeInstanceService {
  int enforcementCount = 0;

  @override
  Future<BridgeInstanceResolution> enforceSingleLiveBridge({required int currentPid}) async {
    enforcementCount++;
    return const BridgeInstanceResolution(
      status: BridgeInstanceResolutionStatus.allowed,
      existingBridges: <ProcessIdentity>[],
      terminatedBridges: <ProcessIdentity>[],
    );
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProcessRepository() implements ProcessRepository {
  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
