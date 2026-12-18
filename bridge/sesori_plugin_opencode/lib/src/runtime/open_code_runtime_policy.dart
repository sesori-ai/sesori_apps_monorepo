import "dart:async";
import "dart:convert";
import "dart:io" as io;
import "dart:math";
import "dart:typed_data";

import "package:freezed_annotation/freezed_annotation.dart" show CheckedFromJsonException;
import "package:http/http.dart" as http;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show SemanticVersion;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show HostPortService, Log, PluginHost, ProcessLifetime, SpawnedProcess;
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../models/open_code_probe_response.dart";
import "open_code_ownership_record.dart";
import "open_code_protocol.dart";

/// OpenCode-specific launch, health-probe, and ownership-record policy over
/// services exposed by [PluginHost].

/// The oldest OpenCode 2.x the v2 adapter supports. Older 2.x releases have
/// already migrated the database, so they are refused rather than downgraded.
final openCodeMinimumV2Version = SemanticVersion.parse(value: "2.0.11");

/// The oldest OpenCode with the client-MCP WebSocket that gives its sessions
/// Sesori's tools. Older servers run without them.
final openCodeClientMcpMinimumVersion = SemanticVersion.parse(value: "2.2.0");

/// The reserved default port OpenCode listens on, excluded from dynamic
/// discovery.
const int openCodeDefaultPort = 4096;

/// Inclusive bounds of the dynamic (ephemeral) port range used when no explicit
/// `--port` is given.
const int dynamicOpenCodePortMin = 49152;
const int dynamicOpenCodePortMax = 65535;

/// Maximum number of dynamic candidates examined before giving up — bounds
/// discovery exactly like the legacy five-candidate cap.
const int dynamicOpenCodeMaxAttempts = 5;

/// How long a graceful (SIGTERM) stop waits before escalating to SIGKILL.
const Duration openCodeGracefulShutdownWait = Duration(seconds: 5);

/// Total budget for the post-spawn health confirmation, probed every
/// [openCodeHealthPollInterval].
const Duration openCodeHealthDeadline = Duration(seconds: 30);

/// How often the supervisor re-probes `/global/health` within
/// [openCodeHealthDeadline].
const Duration openCodeHealthPollInterval = Duration(milliseconds: 500);

/// Health/info responses are tiny. Bound retained bytes when the configured
/// endpoint instead serves a large web page or another service's stream.
const int openCodeProbeMaxBodyBytes = 64 * 1024;

/// Per-request bound for the health, protocol and shared-service info probes,
/// covering the send and the body read together.
const Duration openCodeProbeTimeout = Duration(seconds: 5);

/// How long a lost connection must last before the plugin applies its
/// disconnect outcome, so a brief reconnect leaves the status unchanged.
const Duration openCodeDegradedDebounce = Duration(seconds: 5);

/// Budget for the awaited cold-start in `descriptor.start()`: a service that
/// passed the health probe but stalls a REST call must surface as degraded,
/// not hang `start()` under the bridge's cross-instance startup mutex. The
/// cold-start keeps running in the background after the budget elapses.
const Duration openCodeColdStartBudget = Duration(seconds: 15);

/// Total budget for the pre-start `opencode --version` availability probe. A
/// binary that hangs instead of promptly printing its version must not stall
/// bridge startup, so the probe is treated as unavailable once this elapses.
const Duration openCodeVersionProbeTimeout = Duration(seconds: 10);

/// The default host OpenCode binds to (and the loopback fallback used when the
/// bind host is a wildcard the bridge cannot connect to).
const String openCodeLoopbackHost = "127.0.0.1";

/// Resolves the host the bridge connects to (HTTP/SSE/health) from the host
/// OpenCode binds to.
///
/// A wildcard bind address is not a connectable client target, so the bridge
/// reaches the server over loopback in the **same address family** to avoid
/// failing on IPv6-only sockets: `0.0.0.0` -> `127.0.0.1`, `::` -> `::1`. Any
/// other value (loopback or a concrete interface address) is reachable directly
/// and is used verbatim.
String resolveOpenCodeConnectHost({required String bindHost}) {
  if (bindHost == "0.0.0.0") {
    return openCodeLoopbackHost;
  }
  if (bindHost == "::") {
    return "::1";
  }
  return bindHost;
}

/// Whether [port] is free for a managed OpenCode start, probed across both the
/// host OpenCode will bind and the host the bridge will dial.
///
/// A single-address bind probe is not enough when the two differ. With a
/// wildcard bind (`0.0.0.0`/`::`) the connect host is a specific loopback
/// (`127.0.0.1`/`::1`), and the OS lets a wildcard bind and a specific-address
/// listener on the same port coexist: a `ServerSocket.bind("0.0.0.0", port)`
/// probe succeeds even though something already holds `127.0.0.1:port`, and the
/// reverse is also true. Probing only one host therefore lets a foreign server
/// already listening on the *other* address slip through pre-start, after which
/// the spawned child co-binds the wildcard, never exits, and the health probe —
/// dialing the connect host — is answered by that foreign listener.
///
/// Requiring **every** distinct host to be bindable closes both gaps: the
/// connect-host probe catches a specific-address squatter and the bind-host
/// probe catches a wildcard squatter. When the two hosts are equal (loopback or
/// a concrete interface address) this collapses to a single probe.
///
/// The distinct hosts are probed **sequentially**, not concurrently. Each probe
/// opens a real `ServerSocket` for the duration of the bind check, and on
/// platforms where a wildcard bind and a same-port specific-address bind are
/// mutually exclusive (notably Linux, a bridge build target) a concurrent probe
/// would have one host's open socket make the other host's probe report `false`
/// — falsely rejecting a genuinely free port. Probing one host at a time means
/// no probe is ever live while another runs, so only a real foreign listener
/// (never our own probe) can fail a bind.
Future<bool> probeOpenCodePortBindable({
  required HostPortService ports,
  required int port,
  required String bindHost,
  required String connectHost,
}) async {
  final hosts = <String>{bindHost, connectHost};
  for (final host in hosts) {
    if (!await ports.isBindable(host: host, port: port)) {
      return false;
    }
  }
  return true;
}

/// Maximum crash-restarts attempted within one failure episode before the
/// monitor reports `PluginFailed`.
const int openCodeRestartMaxAttempts = 3;

/// Backoff before the first restart attempt; grows geometrically (capped at
/// [openCodeRestartMaxBackoff]) on subsequent attempts.
const Duration openCodeRestartInitialBackoff = Duration(seconds: 1);

/// Upper bound on the restart backoff.
const Duration openCodeRestartMaxBackoff = Duration(seconds: 15);

/// How long a restart waits for the address-frozen port to free before the
/// episode is treated as terminal (the HTTP/SSE stack is pinned to the port,
/// so a restart must reclaim that exact address).
const Duration openCodeRestartPortReleaseTimeout = Duration(seconds: 10);

/// How often the pinned port is re-probed while waiting for it to free.
const Duration openCodeRestartPortReleasePollInterval = Duration(milliseconds: 500);

/// Bounded crash-restart pacing for the exit monitor: restart on the pinned
/// port with exponential backoff, surfacing
/// `PluginFailed` only when the attempts are exhausted or the port never
/// frees. Clean shutdowns disarm the monitor first and never restart.
RuntimeRestartPolicy buildOpenCodeRestartPolicy() {
  return RuntimeRestartPolicy.bounded(
    maxAttempts: openCodeRestartMaxAttempts,
    initialBackoff: openCodeRestartInitialBackoff,
    maxBackoff: openCodeRestartMaxBackoff,
    portReleaseTimeout: openCodeRestartPortReleaseTimeout,
    portReleasePollInterval: openCodeRestartPortReleasePollInterval,
  );
}

/// Number of random bytes in a generated server password (hex-encoded).
const int openCodePasswordLength = 32;

/// Generates a server password: [openCodePasswordLength] random bytes,
/// lowercase hex-encoded. Set as the `OPENCODE_SERVER_PASSWORD` environment
/// variable (never a CLI flag) and used as the Basic-auth secret.
String generateOpenCodePassword({required Random? random}) {
  final rng = random ?? Random.secure();
  final bytes = List<int>.generate(openCodePasswordLength, (_) => rng.nextInt(256));
  return bytes.map((byte) => byte.toRadixString(16).padLeft(2, "0")).join();
}

/// The dynamic port candidates the supervisor probes when no explicit port is
/// requested.
Iterable<int> openCodeDynamicCandidates({required Iterable<int>? candidates, required Random? random}) {
  return dynamicPortCandidates(
    minPort: dynamicOpenCodePortMin,
    maxPort: dynamicOpenCodePortMax,
    maxDraws: dynamicOpenCodeMaxAttempts,
    reservedPort: openCodeDefaultPort,
    candidates: candidates,
    random: random,
  );
}

/// The environment of an OpenCode child the bridge starts: [environment]
/// without inherited server passwords. OpenCode v2 reads OPENCODE_PASSWORD
/// before OPENCODE_SERVER_PASSWORD, so an inherited value of either would
/// override the password the bridge sets. Spawn the child with
/// `includeParentEnvironment: false`, or inheriting would restore them.
Map<String, String> openCodeChildEnvironment({required Map<String, String> environment}) => {
  for (final entry in environment.entries)
    if (!const {"OPENCODE_SERVER_PASSWORD", "OPENCODE_PASSWORD"}.contains(entry.key.toUpperCase()))
      entry.key: entry.value,
};

/// Spawns `opencode serve` on [port] through the host's process service, which
/// captures the child's identity. The supervisor trusts the returned
/// [SpawnedProcess.identity] and never re-inspects it.
///
/// The returned process is wrapped so its stdout/stderr are drained from the
/// moment of spawn: the supervisor's exit
/// monitor only attaches *after* `start()` has confirmed health, so without an
/// immediate drain a verbose `opencode serve` could fill the OS pipe buffer and
/// block before it ever answers the health probe.
Future<SpawnedProcess> spawnOpenCodeProcess({
  required PluginHost host,
  required String executablePath,
  required int port,
  required String? password,
  required String bindHost,
}) async {
  final environment = openCodeChildEnvironment(environment: host.environment);
  if (password != null && password.isNotEmpty) {
    environment["OPENCODE_SERVER_PASSWORD"] = password;
  }
  final process = await host.processes.spawn(
    // [environment] already copies the bridge environment; inheriting it again
    // would restore the password variables removed above.
    includeParentEnvironment: false,
    executable: executablePath,
    arguments: <String>["serve", "--port", "$port", "--hostname", bindHost],
    environment: environment,
    workingDirectory: null,
    runInShell: io.Platform.isWindows,
    lifetime: const ProcessLifetime.endsWithBridge(sharedHelperArguments: <String>{}),
  );
  return DrainingSpawnedProcess(inner: process);
}

/// Probes OpenCode health on [port] with Basic auth `opencode:<password>` when
/// a password is supplied, or with no auth when [password] is null or empty.
///
/// Healthy iff `GET /global/health` returns HTTP 200 with a JSON object (1.x),
/// or, when that 200 is not JSON, `GET /api/info` does (2.x serves its web UI
/// as an HTML 200 on unknown paths and answers `503` on `/api/info` while
/// booting). Reports unhealthy rather than throwing on any error.
Future<RuntimeHealthProbe> probeOpenCodeHealth({
  required int port,
  required String? password,
  required http.Client Function() clientFactory,
  required String host,
  required Duration timeout,
}) async {
  final client = clientFactory();
  try {
    var response = await _getOpenCodeJson(
      client: client,
      host: host,
      port: port,
      path: "/global/health",
      password: password,
      timeout: timeout,
    );
    if (response case (statusCode: 200, body: null)) {
      response = await _getOpenCodeJson(
        client: client,
        host: host,
        port: port,
        path: "/api/info",
        password: password,
        timeout: timeout,
      );
    }
    return switch (response) {
      (statusCode: 200, body: _?) => const RuntimeHealthProbe(healthy: true),
      (statusCode: 200, body: null) => RuntimeHealthProbe.unhealthy(
        error: StateError("OpenCode health probe returned a non-JSON HTTP 200"),
      ),
      (:final statusCode, body: _) => RuntimeHealthProbe.unhealthy(
        error: StateError("OpenCode health probe returned HTTP $statusCode"),
      ),
    };
  } on Object catch (error) {
    return RuntimeHealthProbe.unhealthy(error: error);
  } finally {
    client.close();
  }
}

/// Detects the protocol of the OpenCode server on [port], which must already
/// have answered [probeOpenCodeHealth]: `GET /api/info` returning a JSON
/// object whose `version` parses as `>= 2.0.0` selects
/// [OpenCodeProtocolV2]; anything else, including a failed request, keeps
/// [OpenCodeProtocolV1].
Future<OpenCodeProtocol> probeOpenCodeProtocol({
  required int port,
  required String? password,
  required http.Client Function() clientFactory,
  required String host,
  required Duration timeout,
}) async {
  final client = clientFactory();
  try {
    final response = await _getOpenCodeJson(
      client: client,
      host: host,
      port: port,
      path: "/api/info",
      password: password,
      timeout: timeout,
    );
    if (response case (statusCode: 200, body: OpenCodeProbeResponse(version: final String rawVersion))) {
      final version = SemanticRuntimeVersion.tryParse(value: rawVersion);
      if (version != null && version.version.major >= 2) {
        return OpenCodeProtocolV2(version: version);
      }
    }
    return const OpenCodeProtocolV1();
  } on Object catch (error, stackTrace) {
    Log.w("[opencode] protocol probe failed; assuming OpenCode 1.x", error, stackTrace);
    return const OpenCodeProtocolV1();
  } finally {
    client.close();
  }
}

/// Sends an authenticated `GET /api/info` to an OpenCode 2.x server with the
/// same bounds as the health probe. Throws on a transport error or timeout.
Future<({int statusCode, OpenCodeProbeResponse? body})> probeOpenCodeInfo({
  required String host,
  required int port,
  required String? password,
  required http.Client Function() clientFactory,
  required Duration timeout,
}) async {
  final client = clientFactory();
  try {
    return await _getOpenCodeJson(
      client: client,
      host: host,
      port: port,
      path: "/api/info",
      password: password,
      timeout: timeout,
    );
  } finally {
    client.close();
  }
}

/// Sends an authenticated `GET [path]` and returns its status with the body
/// decoded through the probe DTO, or a null body when invalid or oversized.
Future<({int statusCode, OpenCodeProbeResponse? body})> _getOpenCodeJson({
  required http.Client client,
  required String host,
  required int port,
  required String path,
  required String? password,
  required Duration timeout,
}) {
  // Structured fields (not string interpolation) so an IPv6 literal host is
  // correctly bracketed (e.g. `http://[::1]:port`).
  final uri = Uri(scheme: "http", host: host, port: port, path: path);
  final request = http.Request("GET", uri);
  if (password != null && password.isNotEmpty) {
    request.headers["Authorization"] = "Basic ${base64Encode(utf8.encode("opencode:$password"))}";
  }
  // One timeout bounds the send AND the body read together (mirroring the
  // legacy probe): a service that returns headers but never closes the body
  // must fail the attempt, not hang the supervisor under the startup mutex.
  return () async {
    final response = await client.send(request);
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      if (bytes.length + chunk.length > openCodeProbeMaxBodyBytes) {
        // Returning cancels this response stream. An oversized v1-route HTML
        // page can still fall back to the small v2 /api/info response.
        return (statusCode: response.statusCode, body: null);
      }
      bytes.add(chunk);
    }
    try {
      final body = OpenCodeProbeResponse.fromJson(jsonDecodeMap(utf8.decode(bytes.takeBytes())));
      return (statusCode: response.statusCode, body: body);
    } on FormatException {
      return (statusCode: response.statusCode, body: null);
    } on CheckedFromJsonException {
      return (statusCode: response.statusCode, body: null);
    }
  }().timeout(timeout);
}

/// Builds the "starting" ownership record from the post-spawn facts.
///
/// Throws a [StateError] when the spawned identity has no executable path.
/// The host always records the path it spawned, and a record without one
/// could never match the child again, so the bridge could not stop it. The
/// supervisor stops the untracked child when this throws.
OpenCodeOwnershipRecord buildOpenCodeOwnershipRecord({required RuntimeRecordDraft draft, required String bindHost}) {
  final executablePath = draft.runtimeIdentity.executablePath;
  if (executablePath == null) {
    throw StateError("The spawned OpenCode process ${draft.runtimeIdentity.pid} has no executable path");
  }
  return OpenCodeOwnershipRecord(
    ownerSessionId: draft.ownerSessionId,
    openCodePid: draft.runtimeIdentity.pid,
    openCodeStartMarker: draft.runtimeIdentity.startMarker,
    openCodeExecutablePath: executablePath,
    openCodeCommand: executablePath,
    openCodeArgs: <String>["serve", "--port", "${draft.port}", "--hostname", bindHost],
    port: draft.port,
    bridgePid: draft.bridgeIdentity.pid,
    bridgeStartMarker: draft.bridgeIdentity.startMarker,
    startedAt: draft.startedAt,
    status: OpenCodeOwnershipStatus.starting,
  );
}

/// Assembles the [ManagedRuntimeSpec] for OpenCode with the **hardened** policy
/// knobs: deadline-paced health confirmation
/// ([openCodeHealthDeadline] probed every [openCodeHealthPollInterval]) and a
/// child exit before the first healthy probe treated as authoritative failure
/// (a healthy response after our child died would be an unrelated process
/// squatting the port).
///
/// [executablePath] is null in the modes that never spawn a child: attached,
/// shared, and degraded without a runtime. Their monitor is never armed.
ManagedRuntimeSpec<OpenCodeOwnershipRecord> buildOpenCodeManagedRuntimeSpec({
  required PluginHost host,
  required String? executablePath,
  required String? password,
  required RuntimePortPolicy portPolicy,
  required http.Client Function() probeClientFactory,
  required String bindHost,
  required String connectHost,
}) {
  return ManagedRuntimeSpec<OpenCodeOwnershipRecord>(
    spawn: ({required int port}) => switch (executablePath) {
      final executablePath? => spawnOpenCodeProcess(
        host: host,
        executablePath: executablePath,
        port: port,
        password: password,
        bindHost: bindHost,
      ),
      null => throw StateError("OpenCode has no executable to spawn in this mode"),
    },
    probeHealth: ({required int port}) => probeOpenCodeHealth(
      port: port,
      password: password,
      clientFactory: probeClientFactory,
      host: connectHost,
      timeout: openCodeProbeTimeout,
    ),
    probePortBindable: ({required int port}) =>
        probeOpenCodePortBindable(ports: host.ports, port: port, bindHost: bindHost, connectHost: connectHost),
    buildRecord: (draft) => buildOpenCodeOwnershipRecord(draft: draft, bindHost: bindHost),
    portPolicy: portPolicy,
    healthPolicy: RuntimeHealthPolicy(
      deadline: openCodeHealthDeadline,
      pollInterval: openCodeHealthPollInterval,
    ),
  );
}
