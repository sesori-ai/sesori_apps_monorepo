import "dart:convert";
import "dart:io" as io;
import "dart:math";

import "package:crypto/crypto.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show createLoopbackDirectHttpClient;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginHost, ProcessLifetime, SpawnedProcess;
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";
import "package:web_socket_channel/io.dart";

import "../codex_app_server_client.dart" show CodexWebSocketChannelFactory;
import "codex_ownership_record.dart";

/// Codex runtime policy: everything that decides *how* `codex app-server` is
/// launched, probed, and recorded, expressed over the [PluginHost] services and
/// the shared `sesori_plugin_runtime` supervisor — the same shape the OpenCode
/// plugin uses, adapted for codex's loopback-WebSocket transport.

/// The loopback host `codex app-server` binds its WebSocket listener to and is
/// probed on.
const String codexLoopbackHost = "127.0.0.1";

/// Inclusive bounds of the dynamic (ephemeral) port range used when no explicit
/// `--port` is requested. Codex itself picks an ephemeral port when asked to
/// listen on `:0`, but the supervisor model owns port selection so it can
/// pre-probe bindability and pin the address for ownership/restart bookkeeping.
const int dynamicCodexPortMin = 49152;
const int dynamicCodexPortMax = 65535;

/// Maximum number of dynamic candidates examined before giving up.
const int dynamicCodexMaxAttempts = 5;

/// A sentinel "no reserved port" value for the dynamic policy: codex has no
/// well-known default port to exclude, and 0 never appears in the ephemeral
/// range, so nothing is filtered out.
const int codexNoReservedPort = 0;

/// How long a graceful (SIGTERM) stop waits before escalating to SIGKILL.
const Duration codexGracefulShutdownWait = Duration(seconds: 5);

/// Total budget for the post-spawn health confirmation, probed every
/// [codexHealthPollInterval].
const Duration codexHealthDeadline = Duration(seconds: 30);

/// How often the supervisor re-probes the listening port within
/// [codexHealthDeadline].
const Duration codexHealthPollInterval = Duration(milliseconds: 250);

/// Per-attempt timeout for a single TCP readiness probe.
const Duration codexHealthProbeTimeout = Duration(seconds: 2);

/// Budget for the awaited cold-start in `descriptor.start()`: a server that
/// accepted a TCP connection but stalls the `initialize` handshake must surface
/// as degraded, not hang `start()` under the bridge's cross-instance startup
/// mutex. The cold-start keeps running in the background after the budget.
const Duration codexColdStartBudget = Duration(seconds: 15);

/// Total budget for the pre-start `codex --version` availability probe.
const Duration codexVersionProbeTimeout = Duration(seconds: 20);

/// Crash-restart is disabled for codex: the WebSocket client does not
/// auto-reconnect (a dropped socket fails its in-flight calls), so a restarted
/// `codex app-server` on the same port would not be re-attached. An unexpected
/// child exit therefore surfaces as `PluginFailed` rather than a futile
/// restart loop. Clean shutdowns disarm the monitor first and never fail.
RuntimeRestartPolicy buildCodexRestartPolicy() => const RuntimeRestartPolicy.disabled();

/// The dynamic port candidates the supervisor probes when no explicit port is
/// requested.
Iterable<int> codexDynamicCandidates({required Iterable<int>? candidates, required Random? random}) {
  return dynamicPortCandidates(
    minPort: dynamicCodexPortMin,
    maxPort: dynamicCodexPortMax,
    maxDraws: dynamicCodexMaxAttempts,
    reservedPort: codexNoReservedPort,
    candidates: candidates,
    random: random,
  );
}

/// A new random connection key for one `codex app-server`. It stays in memory.
String generateCodexConnectionKey() {
  final random = Random.secure();
  return base64Url.encode(List<int>.generate(32, (_) => random.nextInt(256)));
}

/// Connects directly, with the [connectionKey] the app-server was started for.
CodexWebSocketChannelFactory codexChannelFactory({required String connectionKey}) =>
    (uri) => IOWebSocketChannel.connect(
      uri,
      headers: {io.HttpHeaders.authorizationHeader: "Bearer $connectionKey"},
      customClient: createLoopbackDirectHttpClient(),
    );

/// The argument vector `codex app-server` is spawned with for a chosen [port].
/// Codex takes [connectionKey] as its SHA-256 hash.
/// Kept in one place so the spawn and the ownership record agree byte-for-byte
/// (the supervisor matches a record to a live process by its command line).
List<String> codexAppServerArgs({required int port, required String connectionKey}) => <String>[
  "app-server",
  "--listen",
  "ws://$codexLoopbackHost:$port",
  "--ws-auth",
  "capability-token",
  "--ws-token-sha256",
  sha256.convert(utf8.encode(connectionKey)).toString(),
];

/// The `ws://` URL the [CodexAppServerClient] connects to for a chosen [port].
String codexServerUrl({required int port}) => "ws://$codexLoopbackHost:$port";

/// Spawns `codex app-server` on [port] through the host's process service,
/// which captures the child's identity. The returned process is wrapped so its
/// stdout/stderr are drained from the moment of spawn — codex logs its listen
/// banner and progress on those streams, and the exit monitor only attaches
/// after `start()` confirms readiness, so without an immediate drain a verbose
/// child could fill the OS pipe and block before answering a probe.
Future<SpawnedProcess> spawnCodexProcess({
  required PluginHost host,
  required String executablePath,
  required int port,
  required String connectionKey,
}) async {
  final process = await host.processes.spawn(
    includeParentEnvironment: true,
    executable: executablePath,
    arguments: codexAppServerArgs(port: port, connectionKey: connectionKey),
    environment: host.environment,
    workingDirectory: null,
    runInShell: io.Platform.isWindows,
    lifetime: const ProcessLifetime.endsWithBridge(sharedHelperArguments: <String>{}),
  );
  return DrainingSpawnedProcess(inner: process);
}

/// Probes codex readiness on [port] by opening a loopback TCP connection: a
/// successful connect means the WebSocket listener is bound and accepting, which
/// is the readiness gate before the descriptor's cold-start performs the actual
/// `initialize` handshake. Reports unhealthy rather than throwing on any error.
Future<RuntimeHealthProbe> probeCodexHealth({
  required int port,
  required Duration timeout,
}) async {
  try {
    final socket = await io.Socket.connect(codexLoopbackHost, port, timeout: timeout);
    socket.destroy();
    return const RuntimeHealthProbe(healthy: true);
  } on Object catch (error) {
    return RuntimeHealthProbe.unhealthy(error: error);
  }
}

/// Builds the "starting" ownership record from the post-spawn facts. The args
/// mirror [codexAppServerArgs] so the persisted command line matches the live
/// process for supervisor identity matching.
///
/// Throws a [StateError] when the spawned identity has no executable path.
/// The host always records the path it spawned, and a record without one
/// could never match the child again, so the bridge could not stop it. The
/// supervisor stops the untracked child when this throws.
CodexOwnershipRecord buildCodexOwnershipRecord({required RuntimeRecordDraft draft, required String connectionKey}) {
  final executablePath = draft.runtimeIdentity.executablePath;
  if (executablePath == null) {
    throw StateError("The spawned Codex process ${draft.runtimeIdentity.pid} has no executable path");
  }
  return CodexOwnershipRecord(
    ownerSessionId: draft.ownerSessionId,
    codexPid: draft.runtimeIdentity.pid,
    codexStartMarker: draft.runtimeIdentity.startMarker,
    codexExecutablePath: executablePath,
    codexCommand: executablePath,
    codexArgs: codexAppServerArgs(port: draft.port, connectionKey: connectionKey),
    port: draft.port,
    bridgePid: draft.bridgeIdentity.pid,
    bridgeStartMarker: draft.bridgeIdentity.startMarker,
    startedAt: draft.startedAt,
    status: CodexOwnershipStatus.starting,
  );
}

/// Assembles the [ManagedRuntimeSpec] for `codex app-server` with the hardened
/// policy knobs active: deadline-paced health confirmation and a child exit
/// before the first healthy probe treated as authoritative failure.
ManagedRuntimeSpec<CodexOwnershipRecord> buildCodexManagedRuntimeSpec({
  required PluginHost host,
  required String executablePath,
  required RuntimePortPolicy portPolicy,
  required String connectionKey,
}) {
  return ManagedRuntimeSpec<CodexOwnershipRecord>(
    spawn: ({required int port}) =>
        spawnCodexProcess(host: host, executablePath: executablePath, port: port, connectionKey: connectionKey),
    probeHealth: ({required int port}) => probeCodexHealth(port: port, timeout: codexHealthProbeTimeout),
    probePortBindable: ({required int port}) => host.ports.isBindable(host: codexLoopbackHost, port: port),
    buildRecord: (draft) => buildCodexOwnershipRecord(draft: draft, connectionKey: connectionKey),
    portPolicy: portPolicy,
    healthPolicy: RuntimeHealthPolicy(
      deadline: codexHealthDeadline,
      pollInterval: codexHealthPollInterval,
    ),
  );
}
