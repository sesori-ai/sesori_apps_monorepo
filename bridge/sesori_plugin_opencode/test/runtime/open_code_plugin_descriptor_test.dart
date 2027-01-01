import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math";

import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:opencode_plugin/src/runtime/open_code_managed_api.dart";
import "package:opencode_plugin/src/runtime/open_code_ownership_record.dart";
import "package:opencode_plugin/src/runtime/open_code_plugin_descriptor.dart";
import "package:opencode_plugin/src/runtime/open_code_protocol.dart";
import "package:opencode_plugin/src/runtime/open_code_runtime_manifest.dart";
import "package:opencode_plugin/src/runtime/open_code_runtime_policy.dart";
import "package:opencode_plugin/src/v2/opencode_v2_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show sesoriScratchDirectory;
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart" show RuntimeRecordDraft;
import "package:test/test.dart";

Future<PluginCatalogSnapshotResult> _unavailableCatalogSnapshot({
  required PluginConfig config,
  required Map<String, String> environment,
  required PluginCatalogCancellationSignal cancellation,
}) async => const PluginCatalogSnapshotUnavailable();

const String _v1HealthBody = '{"healthy":true,"version":"1.18.32"}';

/// An OpenCode 2.x server: an HTML 200 on `/global/health` and a JSON
/// `/api/info` reporting [version].
MockClient _v2ServerClient({required String version}) => MockClient((request) async {
  if (request.url.path == "/api/info") {
    return http.Response(jsonEncode({"version": version, "pid": 1, "urls": <String>[]}), 200);
  }
  return http.Response("<!doctype html>", 200);
});

void main() {
  group("OpenCodePluginDescriptor.needsManagedRuntimeUpgrade", () {
    final descriptor = OpenCodePluginDescriptor.production();
    const config = PluginConfig(values: {"no-auto-start": false, "bin": null});
    late Directory stateDir;

    setUp(() async {
      stateDir = await Directory.systemTemp.createTemp("opencode-upgrade");
    });

    tearDown(() async {
      if (stateDir.existsSync()) await stateDir.delete(recursive: true);
    });

    void installedVersion(String version) {
      Directory(p.join(stateDir.path, const OpenCodeRuntimeManifest().runtimeId, version)).createSync(recursive: true);
    }

    Future<bool> needsUpgrade({required PluginConfig candidateConfig}) => descriptor.needsManagedRuntimeUpgrade(
      config: candidateConfig,
      processes: const _MissingHostProcessService(),
      environment: const {"PATH": "/definitely/missing"},
      stateDirectory: stateDir.path,
    );

    test("repairs an incomplete pinned directory", () async {
      installedVersion(const OpenCodeRuntimeManifest().bundledVersion.raw);

      expect(await needsUpgrade(candidateConfig: config), isTrue);
    });

    test("asks for an upgrade when a superseded version exists and PATH is absent", () async {
      installedVersion("1.17.9");

      expect(await needsUpgrade(candidateConfig: config), isTrue);
    });

    test("declines with an explicit binary override", () async {
      installedVersion("1.17.9");

      expect(
        await needsUpgrade(
          candidateConfig: const PluginConfig(values: {"no-auto-start": false, "bin": "/custom/opencode"}),
        ),
        isFalse,
      );
    });

    test("declines in attach mode, where Sesori does not own the runtime", () async {
      installedVersion("1.17.9");

      expect(
        await needsUpgrade(candidateConfig: const PluginConfig(values: {"no-auto-start": true, "bin": null})),
        isFalse,
      );
    });
  });

  group("OpenCodePluginDescriptor static surface", () {
    final descriptor = OpenCodePluginDescriptor.production();

    test("declares the OpenCode CLI options with bare names", () {
      expect(descriptor.id, equals("opencode"));
      expect(descriptor.displayName, equals("OpenCode"));
      expect(descriptor.stateStorage, PluginStateStorage.legacySharedRuntime);
      expect(descriptor.sessionOptionsScope, PluginSessionOptionsScope.project);
      expect(descriptor.supportsPromptAttachments, isTrue);
      expect(descriptor.mcpCapabilities, {PluginMcpCapability.management, PluginMcpCapability.authentication});
      expect(
        descriptor.mcpScopes,
        {PluginMcpScopeKind.project, PluginMcpScopeKind.session},
        reason: "OpenCode reads MCP from a directory, which harness scope lacks",
      );
      expect(
        descriptor.options.map((o) => o.name).toList(),
        equals(<String>["port", "host", "no-auto-start", "password", "no-password", "bin", "no-shared-service"]),
      );
    });

    test("keeps attach mode resident and managed mode transient", () {
      expect(
        descriptor.residencyPolicy(
          config: const PluginConfig(values: {"no-auto-start": true}),
        ),
        PluginResidencyPolicy.resident,
      );
      expect(
        descriptor.residencyPolicy(
          config: const PluginConfig(values: {"no-auto-start": false}),
        ),
        PluginResidencyPolicy.transient,
      );
    });

    test("eagerly attaches only in no-auto-start mode", () {
      expect(
        descriptor.activationPolicy(
          config: const PluginConfig(values: {"no-auto-start": true}),
        ),
        PluginActivationPolicy.eager,
      );
      expect(
        descriptor.activationPolicy(
          config: const PluginConfig(values: {"no-auto-start": false}),
        ),
        PluginActivationPolicy.onDemand,
      );
    });

    test("allows only setup refresh in --no-auto-start mode", () {
      const config = PluginConfig(values: {"no-auto-start": true});
      expect(
        descriptor.managementCapabilities(config: config),
        const {PluginControlCapability.setupRefresh},
      );
    });

    test("allows every management capability plus install in managed mode", () {
      // Every CI/dev platform this test runs on has a published OpenCode
      // release asset, so the managed install capability is advertised.
      expect(
        descriptor.managementCapabilities(
          config: const PluginConfig(values: {"no-auto-start": false, "bin": null}),
        ),
        const {
          PluginControlCapability.lifecycle,
          PluginControlCapability.setupRefresh,
          PluginControlCapability.idleTimeout,
          PluginControlCapability.install,
        },
      );
    });

    test("does not advertise install with an explicit binary override", () {
      expect(
        descriptor.managementCapabilities(
          config: const PluginConfig(values: {"no-auto-start": false, "bin": "/usr/local/bin/opencode"}),
        ),
        const {
          PluginControlCapability.lifecycle,
          PluginControlCapability.setupRefresh,
          PluginControlCapability.idleTimeout,
        },
      );
    });

    test("validateConfig requires --port when --no-auto-start is set", () {
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": true,
              "port": null,
              "host": "127.0.0.1",
              "password": null,
              "bin": "opencode",
              "no-password": false,
            },
          ),
        ),
        throwsA(isA<PluginConfigException>()),
      );
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": true,
              "port": "4096",
              "host": "127.0.0.1",
              "password": null,
              "bin": "opencode",
              "no-password": false,
            },
          ),
        ),
        returnsNormally,
      );
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": false,
              "no-shared-service": false,
              "port": null,
              "host": "127.0.0.1",
              "password": null,
              "bin": "opencode",
              "no-password": false,
            },
          ),
        ),
        returnsNormally,
      );
    });

    test("validateConfig rejects --no-password together with --password", () {
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": true,
              "port": "4096",
              "host": "127.0.0.1",
              "password": "secret",
              "bin": "opencode",
              "no-password": true,
            },
          ),
        ),
        throwsA(isA<PluginConfigException>()),
      );
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": true,
              "port": "4096",
              "host": "127.0.0.1",
              "password": null,
              "bin": "opencode",
              "no-password": true,
            },
          ),
        ),
        returnsNormally,
      );
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": true,
              "port": "4096",
              "host": "127.0.0.1",
              "password": "secret",
              "bin": "opencode",
              "no-password": false,
            },
          ),
        ),
        returnsNormally,
      );
    });

    test("validateConfig rejects an empty or whitespace-only host", () {
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": false,
              "no-shared-service": false,
              "port": null,
              "host": "",
              "password": null,
              "bin": "opencode",
              "no-password": false,
            },
          ),
        ),
        throwsA(isA<PluginConfigException>()),
      );
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": false,
              "no-shared-service": false,
              "port": null,
              "host": "   ",
              "password": null,
              "bin": "opencode",
              "no-password": false,
            },
          ),
        ),
        throwsA(isA<PluginConfigException>()),
      );
    });

    test("validateConfig rejects a host that carries a scheme, path, or whitespace", () {
      for (final badHost in <String>[
        "http://127.0.0.1",
        "localhost/api",
        "example.com/path",
        "127.0.0.1:9",
        "local host",
      ]) {
        expect(
          () => descriptor.validateConfig(
            PluginConfig(
              values: {
                "no-auto-start": false,
                "no-shared-service": false,
                "port": null,
                "host": badHost,
                "password": null,
                "bin": "opencode",
                "no-password": false,
              },
            ),
          ),
          throwsA(isA<PluginConfigException>()),
          reason: "host '$badHost' should be rejected",
        );
      }
    });

    test("validateConfig rejects --no-password with a non-loopback managed bind", () {
      // 0.0.0.0 + auth disabled would expose an unauthenticated server.
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": false,
              "no-shared-service": false,
              "port": null,
              "host": "0.0.0.0",
              "password": null,
              "bin": "opencode",
              "no-password": true,
            },
          ),
        ),
        throwsA(isA<PluginConfigException>()),
      );
      // Loopback + no-password is fine (not network-exposed).
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": false,
              "no-shared-service": false,
              "port": null,
              "host": "127.0.0.1",
              "password": null,
              "bin": "opencode",
              "no-password": true,
            },
          ),
        ),
        returnsNormally,
      );
      // 0.0.0.0 with auth (no --no-password) stays allowed — the Docker case.
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": false,
              "no-shared-service": false,
              "port": null,
              "host": "0.0.0.0",
              "password": null,
              "bin": "opencode",
              "no-password": false,
            },
          ),
        ),
        returnsNormally,
      );
      // Attach mode does not bind, so a non-loopback host + no-password is fine.
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": true,
              "port": "4096",
              "host": "10.0.0.5",
              "password": null,
              "bin": "opencode",
              "no-password": true,
            },
          ),
        ),
        returnsNormally,
      );
      // A DNS name that merely starts with "127." is NOT loopback and must not
      // bypass the guard.
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": false,
              "no-shared-service": false,
              "port": null,
              "host": "127.evil.com",
              "password": null,
              "bin": "opencode",
              "no-password": true,
            },
          ),
        ),
        throwsA(isA<PluginConfigException>()),
      );
      // A non-127.0.0.1 address in the loopback range is still loopback.
      expect(
        () => descriptor.validateConfig(
          const PluginConfig(
            values: {
              "no-auto-start": false,
              "no-shared-service": false,
              "port": null,
              "host": "127.0.0.2",
              "password": null,
              "bin": "opencode",
              "no-password": true,
            },
          ),
        ),
        returnsNormally,
      );
    });
  });

  group("OpenCodePluginDescriptor.start (managed)", () {
    late _FakeHost host;
    late _FakeApiRecorder apiRecorder;

    setUp(() {
      host = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": null,
            "host": "127.0.0.1",
            "no-auto-start": false,
            "no-shared-service": false,
            "password": null,
            "bin": "/bin/opencode",
            "no-password": false,
          },
        ),
      );
      apiRecorder = _FakeApiRecorder();
    });

    OpenCodePluginDescriptor descriptor({Object? initializeError}) {
      apiRecorder.initializeError = initializeError;
      return OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        probeClientFactory: () => MockClient((_) async => http.Response(_v1HealthBody, 200)),
        candidatePorts: const <int>[51000],
        random: Random(1),
        coldStartBudget: openCodeColdStartBudget,
      );
    }

    test("spawns, owns, becomes Ready, and persists a ready record", () async {
      host.ports.defaultBindable = true;
      final plugin = await descriptor().start(host);

      expect(plugin.currentStatus, isA<PluginReady>());
      expect(int.parse(plugin.describe().details["port"] ?? fail("expected a port detail")), equals(51000));
      expect(plugin.describe().endpoint, equals("http://127.0.0.1:51000"));
      expect(plugin.describe().details["mode"], equals("managed"));
      expect(plugin.describe().endpoint, equals("http://127.0.0.1:51000"));
      final api = apiRecorder.last ?? fail("expected an OpenCode API");
      expect(api.initializeCalled, isTrue);
      expect(api.onConnected, isNotNull);

      final record = host.ownershipRecord("owner-current") ?? fail("expected an ownership record");
      expect(record["status"], equals("ready"));
      expect(record["port"], equals(51000));
      expect(record["openCodePid"], equals(4242));

      await plugin.shutdown(budget: null);
    });

    test("binding 0.0.0.0 records the wildcard but connects over loopback", () async {
      final wildcardHost = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": null,
            "host": "0.0.0.0",
            "no-auto-start": false,
            "no-shared-service": false,
            "password": null,
            "bin": "/bin/opencode",
            "no-password": false,
          },
        ),
      );
      wildcardHost.ports.defaultBindable = true;

      final plugin = await descriptor().start(wildcardHost);

      // 0.0.0.0 is not a connectable target, so the bridge dials loopback.
      expect(plugin.describe().endpoint, equals("http://127.0.0.1:51000"));
      // ...while OpenCode is actually told to bind the wildcard.
      final record = wildcardHost.ownershipRecord("owner-current") ?? fail("expected an ownership record");
      expect(
        record["openCodeArgs"],
        equals(<String>["serve", "--port", "51000", "--hostname", "0.0.0.0"]),
      );

      await plugin.shutdown(budget: null);
    });

    test("binding a concrete host connects to that host verbatim", () async {
      final concreteHost = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": null,
            "host": "10.0.0.5",
            "no-auto-start": false,
            "no-shared-service": false,
            "password": null,
            "bin": "/bin/opencode",
            "no-password": false,
          },
        ),
      );
      concreteHost.ports.defaultBindable = true;

      final plugin = await descriptor().start(concreteHost);

      expect(plugin.describe().endpoint, equals("http://10.0.0.5:51000"));

      await plugin.shutdown(budget: null);
    });

    test("binding the IPv6 wildcard connects over IPv6 loopback", () async {
      final wildcardHost = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": null,
            "host": "::",
            "no-auto-start": false,
            "no-shared-service": false,
            "password": null,
            "bin": "/bin/opencode",
            "no-password": false,
          },
        ),
      );
      wildcardHost.ports.defaultBindable = true;

      final plugin = await descriptor().start(wildcardHost);

      // :: resolves to ::1 (same address family), bracketed in the URL.
      expect(plugin.describe().endpoint, equals("http://[::1]:51000"));
      final record = wildcardHost.ownershipRecord("owner-current") ?? fail("expected an ownership record");
      expect(
        record["openCodeArgs"],
        equals(<String>["serve", "--port", "51000", "--hostname", "::"]),
      );

      await plugin.shutdown(budget: null);
    });

    test("brackets an IPv6 literal host in the server URL", () async {
      final ipv6Host = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": null,
            "host": "::1",
            "no-auto-start": false,
            "no-shared-service": false,
            "password": null,
            "bin": "/bin/opencode",
            "no-password": false,
          },
        ),
      );
      ipv6Host.ports.defaultBindable = true;

      final plugin = await descriptor().start(ipv6Host);

      expect(plugin.describe().endpoint, equals("http://[::1]:51000"));

      await plugin.shutdown(budget: null);
    });

    test("trims surrounding whitespace on the configured host", () async {
      final paddedHost = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": null,
            "host": "  0.0.0.0  ",
            "no-auto-start": false,
            "no-shared-service": false,
            "password": null,
            "bin": "/bin/opencode",
            "no-password": false,
          },
        ),
      );
      paddedHost.ports.defaultBindable = true;

      final plugin = await descriptor().start(paddedHost);

      // Trimmed to the wildcard, which resolves to the loopback connect host.
      expect(plugin.describe().endpoint, equals("http://127.0.0.1:51000"));
      final record = paddedHost.ownershipRecord("owner-current") ?? fail("expected an ownership record");
      expect(
        record["openCodeArgs"],
        equals(<String>["serve", "--port", "51000", "--hostname", "0.0.0.0"]),
      );

      await plugin.shutdown(budget: null);
    });

    test("--no-password spawns without OPENCODE_SERVER_PASSWORD", () async {
      host = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": null,
            "host": "127.0.0.1",
            "no-auto-start": false,
            "no-shared-service": false,
            "password": null,
            "bin": "/bin/opencode",
            "no-password": true,
          },
        ),
      );
      host.ports.defaultBindable = true;
      host.processes.commandOutputs["--version"] = "1.17.11";
      final plugin = await descriptor().start(host);

      expect(plugin.currentStatus, isA<PluginReady>());
      expect(host.processes.commands, equals(["--version"]));
      expect((apiRecorder.last ?? fail("expected an OpenCode API")).password, isNull);
      expect(apiRecorder.scratchRoot, equals(sesoriScratchDirectory()));
      expect(host.processes.spawnedProcesses, hasLength(1));
      final environment = host.processes.spawnEnvironments.single ?? fail("expected a spawn environment");
      expect(environment.containsKey("OPENCODE_SERVER_PASSWORD"), isFalse);

      await plugin.shutdown(budget: null);
    });

    test("--no-password fails clearly before spawning a private OpenCode 2 server", () async {
      host = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": null,
            "host": "127.0.0.1",
            "no-auto-start": false,
            "no-shared-service": false,
            "password": null,
            "bin": "/bin/opencode",
            "no-password": true,
          },
        ),
      );
      host.processes.commandOutputs["--version"] = "opencode v2.2.7";

      await expectLater(
        descriptor().start(host),
        throwsA(
          isA<PluginStartException>().having(
            (error) => error.message,
            "message",
            allOf(contains("OpenCode 2.2.7"), contains("--opencode-no-password"), contains("--opencode-password")),
          ),
        ),
      );
      expect(host.processes.spawnedProcesses, isEmpty);
      expect(host.ownershipRecord("owner-current"), isNull);
    });

    test("maps a cold-start failure to Degraded without failing the bridge", () async {
      host.ports.defaultBindable = true;
      final plugin = await descriptor(initializeError: StateError("cold start failed")).start(host);

      expect(plugin.currentStatus, isA<PluginDegraded>());
      // The runtime is still owned and recorded — only the api cold-start failed.
      expect(host.ownershipRecord("owner-current"), isNotNull);

      await plugin.shutdown(budget: null);
    });

    test("an unexpected child exit restarts on the pinned port and recovers", () async {
      host.ports.defaultBindable = true;
      final plugin = await descriptor().start(host);
      expect(plugin.currentStatus, isA<PluginReady>());

      host.processes.spawnedProcesses.single.completeExit(1);
      await pumpEventQueue();

      expect(host.processes.spawnedProcesses, hasLength(2), reason: "the monitor must respawn the child");
      expect(plugin.currentStatus, isA<PluginReady>());
      final record = host.ownershipRecord("owner-current") ?? fail("expected an ownership record");
      expect(record["port"], equals(51000), reason: "restart is pinned to the original port");
      expect(record["status"], equals("ready"));

      await plugin.shutdown(budget: null);
    });

    test("an unexpected exit surfaces as Failed when the pinned port never frees", () async {
      host.ports.defaultBindable = true;
      final plugin = await descriptor().start(host);
      expect(plugin.currentStatus, isA<PluginReady>());

      host.ports.byPort[51000] = false;
      host.processes.spawnedProcesses.single.completeExit(1);
      await pumpEventQueue();

      expect(plugin.currentStatus, isA<PluginFailed>());
      expect(host.processes.spawnedProcesses, hasLength(1), reason: "no child can spawn while the port is held");
    });

    test("stale cleanup reclaims a runtime owned by a replaced bridge that still looks live", () async {
      host.ports.defaultBindable = true;
      _seedStaleRecord(host);
      // The replaced bridge's pid still classifies as a live bridge (pid reuse,
      // or the Windows no-start-marker path) — only the terminated-bridge
      // identities from the host authorize reclaiming its runtime.
      host.bridge.liveBridgePids.add(200);
      host.bridge.terminatedBridgeIdentitiesValue = <ProcessIdentity>[
        ProcessIdentity(
          pid: 200,
          startMarker: "old-bridge-start",
          executablePath: "/bin/sesori-bridge",
          commandLine: "sesori-bridge",
          ownerUser: null,
          capturedAt: DateTime.utc(2026, 6, 1),
        ),
      ];

      final plugin = await descriptor().start(host);

      expect(host.processes.signals, contains("graceful:7777"));
      expect(host.ownershipRecord("owner-old"), isNull, reason: "the reclaimed record is deleted");
      expect(host.ownershipRecord("owner-current"), isNotNull);

      await plugin.shutdown(budget: null);
    });

    test("stale cleanup spares a live other-owner bridge when it was not replaced", () async {
      host.ports.defaultBindable = true;
      _seedStaleRecord(host);
      host.bridge.liveBridgePids.add(200);

      final plugin = await descriptor().start(host);

      expect(host.processes.signals, isNot(contains("graceful:7777")));
      expect(host.ownershipRecord("owner-old"), isNotNull, reason: "a live owner's runtime must be spared");

      await plugin.shutdown(budget: null);
    });

    group("interpreter-shim child", () {
      test("shutdown stops it", () async {
        host.ports.defaultBindable = true;
        host.processes.spawnsNodeShim = true;
        final plugin = await descriptor().start(host);

        await plugin.shutdown(budget: null);

        expect(host.processes.signals, equals(<String>["graceful:4242"]));
        expect(host.ownershipRecord("owner-current"), isNull);
      });

      test("stale cleanup reclaims one a dead bridge left running", () async {
        host.ports.defaultBindable = true;
        final shim = _nodeShimIdentity(
          pid: 7777,
          startMarker: "old-run",
          spawnCommandLine: "/bin/opencode serve --port 50999 --hostname 127.0.0.1",
        );
        final record = buildOpenCodeOwnershipRecord(
          draft: RuntimeRecordDraft(
            ownerSessionId: "owner-old",
            runtimeIdentity: shim,
            port: 50999,
            bridgeIdentity: ProcessIdentity(
              pid: 200,
              startMarker: "old-bridge-start",
              executablePath: "/bin/sesori-bridge",
              commandLine: "sesori-bridge",
              ownerUser: null,
              capturedAt: DateTime.utc(2026, 5, 1),
            ),
            startedAt: DateTime.utc(2026, 5, 1),
          ),
          bindHost: "127.0.0.1",
        );
        host.store.files["opencode-processes.json"] = jsonEncode(<String, dynamic>{"owner-old": record.toJson()});
        host.processes.inspectResults[7777] = shim;

        final plugin = await descriptor().start(host);

        expect(host.processes.signals, contains("graceful:7777"));
        expect(host.ownershipRecord("owner-old"), isNull, reason: "the reclaimed record is deleted");

        await plugin.shutdown(budget: null);
      });
    });

    test("shutdown disposes the api, stops the owned runtime, and is idempotent", () async {
      host.ports.defaultBindable = true;
      final plugin = await descriptor().start(host);

      await plugin.shutdown(budget: null);
      await plugin.shutdown(budget: null);

      expect((apiRecorder.last ?? fail("expected an OpenCode API")).disposeCount, equals(1));
      expect(plugin.currentStatus, isA<PluginStopped>());
      // The owned runtime was stopped: its ownership record is gone.
      expect(host.ownershipRecord("owner-current"), isNull);
    });

    test("a child exit after shutdown does not flip the status to Failed", () async {
      host.ports.defaultBindable = true;
      final plugin = await descriptor().start(host);
      final child = host.processes.spawnedProcesses.single;

      await plugin.shutdown(budget: null);
      child.completeExit(1);
      await pumpEventQueue();

      expect(plugin.currentStatus, isA<PluginStopped>());
    });

    test("an aborted start throws PluginStartAbortedException and leaves no record", () async {
      host.ports.defaultBindable = true;
      host.abort.abort();

      await expectLater(descriptor().start(host), throwsA(isA<PluginStartAbortedException>()));
      expect(host.ownershipRecord("owner-current"), isNull);
    });

    test("an abort raised during cold-start rolls back the owned runtime and throws", () async {
      host.ports.defaultBindable = true;
      apiRecorder.onInitialize = host.abort.abort;

      await expectLater(descriptor().start(host), throwsA(isA<PluginStartAbortedException>()));

      // The api (and its SSE transport) was torn down and the owned child was
      // stopped: its ownership record is gone.
      expect((apiRecorder.last ?? fail("expected an OpenCode API")).disposeCount, equals(1));
      expect(host.ownershipRecord("owner-current"), isNull);
    });

    test("refuses a below-minimum v2 server and stops the owned runtime", () async {
      host.ports.defaultBindable = true;
      final descriptor = OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        probeClientFactory: () => _v2ServerClient(version: "2.0.10"),
        candidatePorts: const <int>[51000],
        random: Random(1),
        coldStartBudget: openCodeColdStartBudget,
      );

      await expectLater(
        descriptor.start(host),
        throwsA(
          isA<PluginStartException>().having((error) => error.message, "message", contains("2.0.11 or newer")),
        ),
      );
      // The owned runtime was spawned and then stopped: its record is gone.
      expect(host.processes.spawnedProcesses, hasLength(1));
      expect(host.ownershipRecord("owner-current"), isNull);
      expect(apiRecorder.last, isNull);
    });

    for (final (version, sesoriTools) in [("2.0.11", false), ("2.0.16", false), ("2.1.9", false), ("2.2.0", true)]) {
      test("selects the v2 adapter for owned $version, with Sesori tools: $sesoriTools", () async {
        host.ports.defaultBindable = true;
        final descriptor = OpenCodePluginDescriptor(
          catalogSnapshotReader: _unavailableCatalogSnapshot,
          buildApi: apiRecorder.build,
          probeClientFactory: () => _v2ServerClient(version: version),
          candidatePorts: const [51000],
          random: Random(1),
          coldStartBudget: openCodeColdStartBudget,
        );
        final plugin = await descriptor.start(host);
        expect(apiRecorder.protocol, isA<OpenCodeProtocolV2>());
        expect(apiRecorder.sesoriMcp, sesoriTools ? same(host.sesoriMcp) : isNull);
        expect(plugin.currentStatus, isA<PluginReady>());
        expect(host.ownershipRecord("owner-current"), isNotNull);
        await plugin.shutdown(budget: null);
      });
    }

    test("an abort raised during the protocol probe wins over the v2 minimum", () async {
      host.ports.defaultBindable = true;
      var infoRequests = 0;
      final descriptor = OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        // The health check reads `/api/info` first; the second read is the protocol probe.
        probeClientFactory: () => MockClient((request) async {
          if (request.url.path != "/api/info") return http.Response("<!doctype html>", 200);
          if (++infoRequests == 2) host.abort.abort();
          return http.Response(jsonEncode({"version": "2.0.10"}), 200);
        }),
        candidatePorts: const <int>[51000],
        random: Random(1),
        coldStartBudget: openCodeColdStartBudget,
      );

      await expectLater(descriptor.start(host), throwsA(isA<PluginStartAbortedException>()));
      expect(host.ownershipRecord("owner-current"), isNull);
    });
  });

  group("OpenCodePluginDescriptor.start (attach / --no-auto-start)", () {
    late _FakeApiRecorder apiRecorder;

    test("the unreachable-server warning is version-neutral and names the password flag only when needed", () {
      final withoutPassword = OpenCodePluginDescriptor.attachUnreachableWarning(
        port: 4096,
        reason: "health probe failed",
        hasPassword: false,
      );
      expect(withoutPassword, contains("port 4096"));
      expect(withoutPassword, contains("health probe failed"));
      expect(withoutPassword, contains("OpenCode 1.x server is picked up automatically"));
      expect(withoutPassword, contains("for OpenCode 2.x restart the bridge"));
      expect(withoutPassword, isNot(contains("start OpenCode 1.x manually")));
      expect(withoutPassword, contains("--opencode-password"));

      final withPassword = OpenCodePluginDescriptor.attachUnreachableWarning(
        port: 4096,
        reason: "health probe failed",
        hasPassword: true,
      );
      expect(withPassword, isNot(contains("--opencode-password")));
    });

    setUp(() {
      apiRecorder = _FakeApiRecorder();
    });

    _FakeHost attachHost() => _FakeHost(
      config: const PluginConfig(
        values: {
          "port": "4096",
          "host": "127.0.0.1",
          "no-auto-start": true,
          "password": null,
          "bin": "opencode",
          "no-password": false,
        },
      ),
    );

    test("attaches to a reachable server as Ready without owning it", () async {
      final host = attachHost();
      final descriptor = OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        probeClientFactory: () => MockClient((_) async => http.Response(_v1HealthBody, 200)),
        candidatePorts: null,
        random: null,
        coldStartBudget: openCodeColdStartBudget,
      );

      final plugin = await descriptor.start(host);

      expect(plugin.currentStatus, isA<PluginReady>());
      expect(int.parse(plugin.describe().details["port"] ?? fail("expected a port detail")), equals(4096));
      expect(plugin.describe().details["mode"], equals("attached"));
      // The attached server may be remote, where the bridge's scratch root is missing.
      expect(apiRecorder.scratchRoot, isNull);
      expect(apiRecorder.outlivesBridge, isTrue);
      expect(host.ownershipRecord("owner-current"), isNull);
      expect(host.processes.spawnedProcesses, isEmpty);

      await plugin.shutdown(budget: null);
    });

    test("refuses an attached below-minimum v2 without signalling it", () async {
      final host = attachHost();
      final descriptor = OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        probeClientFactory: () => _v2ServerClient(version: "2.0.10"),
        candidatePorts: null,
        random: null,
        coldStartBudget: openCodeColdStartBudget,
      );

      await expectLater(descriptor.start(host), throwsA(isA<PluginStartException>()));
      expect(host.processes.signals, isEmpty);
      expect(apiRecorder.last, isNull);
    });

    test("production factory attaches the v2 facade and its event stream", () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final subscription = server.listen((request) async {
        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == "/api/event") {
          request.response.headers.set(HttpHeaders.contentTypeHeader, "text/event-stream");
          request.response.bufferOutput = false;
          request.response.write(": fixture\n\n");
          await request.response.flush();
          return;
        }
        request.response.write(
          jsonEncode(switch (request.uri.path) {
            "/api/info" => {
              "version": "2.0.16",
              "pid": 1,
              "urls": <String>[],
              "paths": {"tmp": "/fixture/tmp"},
            },
            "/api/project" => <Object?>[],
            "/api/debug/location" => <Object?>[],
            "/api/session" => {
              "data": <Object?>[],
              "cursor": {"next": null},
            },
            "/api/session/active" => {"data": <String, Object?>{}},
            _ => {"data": <Object?>[]},
          }),
        );
        await request.response.close();
      });
      addTearDown(subscription.cancel);
      final host = _FakeHost(
        config: PluginConfig(
          values: {
            "port": "${server.port}",
            "host": "127.0.0.1",
            "no-auto-start": true,
            "password": null,
            "bin": "opencode",
            "no-password": true,
          },
        ),
      );
      final plugin = await OpenCodePluginDescriptor.production().start(host);
      addTearDown(() => plugin.shutdown(budget: null));
      expect(plugin.api, isA<OpenCodeV2Plugin>());
      expect(plugin.currentStatus, isA<PluginReady>());
      expect(host.processes.spawnedProcesses, isEmpty);
      expect(host.processes.signals, isEmpty);
    });

    test("attaches to a non-loopback host at the configured address", () async {
      final remoteHost = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": "4096",
            "host": "10.0.0.5",
            "no-auto-start": true,
            "password": null,
            "bin": "opencode",
            "no-password": false,
          },
        ),
      );
      final descriptor = OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        probeClientFactory: () => MockClient((_) async => http.Response(_v1HealthBody, 200)),
        candidatePorts: null,
        random: null,
        coldStartBudget: openCodeColdStartBudget,
      );

      final plugin = await descriptor.start(remoteHost);

      expect(plugin.currentStatus, isA<PluginReady>());
      expect(plugin.describe().endpoint, equals("http://10.0.0.5:4096"));

      await plugin.shutdown(budget: null);
    });

    test("--no-password attaches with a null password", () async {
      final host = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": "4096",
            "host": "127.0.0.1",
            "no-auto-start": true,
            "password": null,
            "bin": "opencode",
            "no-password": true,
          },
        ),
      );
      final descriptor = OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        probeClientFactory: () => MockClient((_) async => http.Response(_v1HealthBody, 200)),
        candidatePorts: null,
        random: null,
        coldStartBudget: openCodeColdStartBudget,
      );

      final plugin = await descriptor.start(host);

      expect(plugin.currentStatus, isA<PluginReady>());
      expect((apiRecorder.last ?? fail("expected an OpenCode API")).password, isNull);

      await plugin.shutdown(budget: null);
    });

    test("starts degraded but does not throw when the existing server is unreachable", () async {
      final host = attachHost();
      apiRecorder.initializeError = const SocketException("connection refused");
      final descriptor = OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        probeClientFactory: () => MockClient((_) async => http.Response("nope", 503)),
        candidatePorts: null,
        random: null,
        coldStartBudget: openCodeColdStartBudget,
      );

      final plugin = await descriptor.start(host);

      expect(plugin.currentStatus, isA<PluginDegraded>());
      expect(plugin.describe().details["mode"], equals("attached"));
      expect(host.ownershipRecord("owner-current"), isNull);

      await plugin.shutdown(budget: null);
    });

    test("normalizes the password option like the legacy flow (trim, blank to null)", () async {
      final descriptor = OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        probeClientFactory: () => MockClient((_) async => http.Response(_v1HealthBody, 200)),
        candidatePorts: null,
        random: null,
        coldStartBudget: openCodeColdStartBudget,
      );

      final trimmedHost = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": "4096",
            "host": "127.0.0.1",
            "no-auto-start": true,
            "password": "  secret  ",
            "bin": "opencode",
            "no-password": false,
          },
        ),
      );
      final trimmedPlugin = await descriptor.start(trimmedHost);
      expect((apiRecorder.last ?? fail("expected an OpenCode API")).password, equals("secret"));
      await trimmedPlugin.shutdown(budget: null);

      final blankHost = _FakeHost(
        config: const PluginConfig(
          values: {
            "port": "4096",
            "host": "127.0.0.1",
            "no-auto-start": true,
            "password": "   ",
            "bin": "opencode",
            "no-password": false,
          },
        ),
      );
      final blankPlugin = await descriptor.start(blankHost);
      expect((apiRecorder.last ?? fail("expected an OpenCode API")).password, isNull);
      await blankPlugin.shutdown(budget: null);
    });

    test("a stalled cold-start after a healthy attach probe degrades within the budget instead of hanging", () async {
      final host = attachHost();
      // A wrong/wedged service that answers /global/health with 200 but stalls
      // a REST call inside the cold-start: the await must be bounded, or
      // start() hangs under the bridge's cross-instance startup mutex.
      apiRecorder.neverCompleteInitialize = true;
      final descriptor = OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        probeClientFactory: () => MockClient((_) async => http.Response(_v1HealthBody, 200)),
        candidatePorts: null,
        random: null,
        coldStartBudget: const Duration(milliseconds: 200),
      );

      final plugin = await descriptor.start(host).timeout(const Duration(seconds: 5));

      expect(plugin.currentStatus, isA<PluginDegraded>());
      expect(plugin.describe().details["mode"], equals("attached"));

      await plugin.shutdown(budget: null);
    });

    test("a failed attach probe does not block start on the cold-start", () async {
      final host = attachHost();
      // A pathological "server" that accepts connections but never answers: the
      // cold-start future never completes. start() must not await it once the
      // probe has already failed.
      apiRecorder.neverCompleteInitialize = true;
      final descriptor = OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        probeClientFactory: () => MockClient((_) async => http.Response("nope", 503)),
        candidatePorts: null,
        random: null,
        coldStartBudget: openCodeColdStartBudget,
      );

      final plugin = await descriptor.start(host).timeout(const Duration(seconds: 5));

      expect(plugin.currentStatus, isA<PluginDegraded>());
      expect((apiRecorder.last ?? fail("expected an OpenCode API")).initializeCalled, isTrue);

      await plugin.shutdown(budget: null);
    });
  });
  group("OpenCodePluginDescriptor.start (shared background service)", () {
    const sharedPassword = "service-secret";
    const sharedPid = 321;
    late Directory stateRoot;
    late _FakeApiRecorder apiRecorder;
    late List<http.Request> requests;

    setUp(() {
      stateRoot = Directory.systemTemp.createTempSync("opencode-shared-state-");
      apiRecorder = _FakeApiRecorder();
      requests = <http.Request>[];
    });

    tearDown(() => stateRoot.deleteSync(recursive: true));

    void registerService() {
      File(p.join(stateRoot.path, "opencode", "service.json"))
        ..createSync(recursive: true)
        ..writeAsStringSync(
          jsonEncode({"url": "http://127.0.0.1:49374", "pid": sharedPid, "password": sharedPassword}),
        );
    }

    _FakeHost sharedHost({bool noSharedService = false, String? bin, bool noPassword = false}) {
      final host = _FakeHost(
        config: PluginConfig(
          values: {
            "port": null,
            "host": "127.0.0.1",
            "no-auto-start": false,
            "password": null,
            "bin": bin,
            "no-password": noPassword,
            "no-shared-service": noSharedService,
          },
        ),
      )..environment = {"XDG_STATE_HOME": stateRoot.path};
      host.provisionedRuntimePath = "/bin/opencode";
      return host;
    }

    /// A v2 service: HTML on `/global/health`, JSON `/api/info` for
    /// [sharedPid]. [infoStatus] can turn later `/api/info` answers unhealthy.
    OpenCodePluginDescriptor descriptor({int Function(int infoCall)? infoStatus}) {
      var infoCalls = 0;
      return OpenCodePluginDescriptor(
        catalogSnapshotReader: _unavailableCatalogSnapshot,
        buildApi: apiRecorder.build,
        probeClientFactory: () => MockClient((request) async {
          requests.add(request);
          if (request.url.path != "/api/info") return http.Response("<!doctype html>", 200);
          final status = infoStatus?.call(infoCalls++) ?? 200;
          return http.Response(jsonEncode({"version": "2.0.25", "pid": sharedPid}), status);
        }),
        candidatePorts: const <int>[51000],
        random: Random(1),
        coldStartBudget: openCodeColdStartBudget,
      );
    }

    test("attaches to a running service without owning, spawning or interrupting it", () async {
      registerService();
      final host = sharedHost();

      final plugin = await descriptor().start(host);

      expect(plugin.currentStatus, isA<PluginReady>());
      expect(plugin.describe().details["mode"], equals("shared"));
      expect(plugin.describe().endpoint, equals("http://127.0.0.1:49374"));
      expect(plugin.describe().details.values, isNot(contains(sharedPassword)));
      expect(apiRecorder.protocol, isA<OpenCodeProtocolV2>().having((p) => p.version.raw, "version", "2.0.25"));
      expect((apiRecorder.last ?? fail("expected an OpenCode API")).password, equals(sharedPassword));
      expect(
        requests.map((request) => request.headers["Authorization"]).toSet(),
        equals({"Basic ${base64Encode(utf8.encode("opencode:$sharedPassword"))}"}),
      );
      expect(host.processes.spawnedProcesses, isEmpty);
      expect(host.ownershipRecord("owner-current"), isNull);

      expect(await plugin.interruptActiveWork(budget: const Duration(seconds: 1)), isEmpty);
      await plugin.shutdown(budget: null);
      expect(host.processes.signals, isEmpty);
    });

    test("ignores --no-password and authenticates with the service's own password", () async {
      registerService();
      final host = sharedHost(noPassword: true);

      final plugin = await descriptor().start(host);

      expect(plugin.currentStatus, isA<PluginReady>());
      expect(plugin.describe().details["mode"], equals("shared"));
      expect((apiRecorder.last ?? fail("expected an OpenCode API")).password, equals(sharedPassword));
      expect(host.processes.spawnedProcesses, isEmpty);
      await plugin.shutdown(budget: null);
    });

    void scriptCli({required _FakeHost host, required String version, required bool startSucceeds}) {
      host.processes.commandOutputs
        ..["--version"] = version
        ..["service get disabled"] = "false";
      if (startSucceeds) host.processes.commandOutputs["service start"] = "http://127.0.0.1:49374";
      host.processes.onServiceStart = registerService;
    }

    test("reclaims an orphan, starts the shared service and attaches without owning it", () async {
      final host = sharedHost();
      _seedStaleRecord(host);
      scriptCli(host: host, version: "opencode v2.0.25", startSucceeds: true);
      List<String>? signalsAtStart;
      host.processes.onServiceStart = () {
        signalsAtStart = List.of(host.processes.signals);
        registerService();
      };

      final plugin = await descriptor().start(host);

      expect(plugin.describe().details["mode"], equals("shared"));
      expect(host.processes.commands, equals(["--version", "service get disabled", "service start"]));
      expect(apiRecorder.outlivesBridge, isTrue);
      // The shared service must keep running, whatever happens to the command.
      expect(host.processes.commandLifetimes.last, isA<ProcessMayOutliveBridge>());
      expect(signalsAtStart, equals(<String>["graceful:7777"]), reason: "the orphan must stop before the start");
      expect(host.processes.spawnedProcesses, isEmpty);
      expect(host.ownershipRecord("owner-current"), isNull);
      await plugin.shutdown(budget: null);
      expect(host.processes.signals, equals(<String>["graceful:7777"]));
    });

    for (final variable in ["INVOCATION_ID", "NOTIFY_SOCKET"]) {
      test("a shared service may end with a bridge that systemd runs ($variable)", () async {
        registerService();
        final host = sharedHost();
        host.environment = {...host.environment, variable: "a1b2"};

        final plugin = await descriptor().start(host);

        expect(plugin.describe().details["mode"], equals("shared"));
        expect(apiRecorder.outlivesBridge, isFalse);
        await plugin.shutdown(budget: null);
      });
    }

    test("spawns a private server when OpenCode cannot start the shared service", () async {
      final host = sharedHost();
      scriptCli(host: host, version: "2.0.25", startSucceeds: false);

      final plugin = await descriptor().start(host);

      expect(plugin.describe().details["mode"], equals("managed"));
      expect(apiRecorder.outlivesBridge, isFalse);
      expect(host.processes.commands, contains("service start"));
      expect(host.processes.spawnedProcesses, hasLength(1));
      await plugin.shutdown(budget: null);
    });

    test("the opt-out flag and an explicit binary never read the registration or run the CLI", () async {
      registerService();
      for (final host in [sharedHost(noSharedService: true), sharedHost(bin: "/custom/opencode")]) {
        requests.clear();
        final plugin = await descriptor().start(host);

        expect(plugin.describe().details["mode"], equals("managed"));
        expect(host.processes.spawnedProcesses, hasLength(1));
        expect(host.processes.commands, isEmpty);
        expect(requests.map((request) => request.url.port), isNot(contains(49374)));
        await plugin.shutdown(budget: null);
      }
    });

    test("fails after the debounce when the service stops answering after discovery, so it can be re-found", () async {
      registerService();
      final host = sharedHost();

      final plugin = await descriptor(infoStatus: (call) => call == 0 ? 200 : 503).start(host);
      // The immediate clock elapses the debounce on the next turn.
      await pumpEventQueue();

      expect(plugin.currentStatus, isA<PluginFailed>());
      expect(plugin.describe().details["mode"], equals("shared"));
      expect(apiRecorder.protocol, isA<OpenCodeProtocolV2>());
      expect(host.processes.spawnedProcesses, isEmpty);
      await plugin.shutdown(budget: null);
      expect(host.processes.signals, isEmpty);
    });

    test("reclaims a private server orphaned by a terminated bridge before attaching", () async {
      registerService();
      final host = sharedHost();
      _seedStaleRecord(host);

      final plugin = await descriptor().start(host);

      expect(plugin.describe().details["mode"], equals("shared"));
      expect(host.processes.signals, equals(<String>["graceful:7777"]));
      expect(host.ownershipRecord("owner-old"), isNull);
      await plugin.shutdown(budget: null);
      expect(host.processes.signals, equals(<String>["graceful:7777"]));
    });
  });
}

/// Seeds the ownership file with a ready record owned by a *previous* bridge
/// (pid 200) whose `opencode serve` child (pid 7777) is still running and
/// matches the record identity.
void _seedStaleRecord(_FakeHost host) {
  final record = OpenCodeOwnershipRecord(
    ownerSessionId: "owner-old",
    openCodePid: 7777,
    openCodeStartMarker: "old-run",
    openCodeExecutablePath: "/bin/opencode",
    openCodeCommand: "/bin/opencode",
    openCodeArgs: const <String>["serve", "--port", "50999", "--hostname", "127.0.0.1"],
    port: 50999,
    bridgePid: 200,
    bridgeStartMarker: "old-bridge-start",
    startedAt: DateTime.utc(2026, 5, 1),
    status: OpenCodeOwnershipStatus.ready,
  );
  host.store.files["opencode-processes.json"] = jsonEncode(<String, dynamic>{"owner-old": record.toJson()});
  host.processes.inspectResults[7777] = ProcessIdentity(
    pid: 7777,
    startMarker: "old-run",
    executablePath: "/bin/opencode",
    commandLine: "/bin/opencode serve --port 50999 --hostname 127.0.0.1",
    ownerUser: null,
    capturedAt: DateTime.utc(2026, 6, 1),
  );
}

/// The identity `ps` reports for a `#!/usr/bin/env node` shim: the interpreter,
/// then the exact command line the shim was spawned with.
ProcessIdentity _nodeShimIdentity({required int pid, required String startMarker, required String spawnCommandLine}) {
  return ProcessIdentity(
    pid: pid,
    startMarker: startMarker,
    executablePath: "node",
    commandLine: "node $spawnCommandLine",
    ownerUser: null,
    capturedAt: DateTime.utc(2026, 6, 1),
  );
}

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

class _FakeApiRecorder() {
  Object? initializeError;
  void Function()? onInitialize;
  bool neverCompleteInitialize = false;
  final List<_FakeManagedApi> built = <_FakeManagedApi>[];
  OpenCodeProtocol? protocol;
  SesoriMcpAccess? sesoriMcp;
  String? scratchRoot;
  bool? outlivesBridge;

  _FakeManagedApi? get last => built.isEmpty ? null : built.last;

  OpenCodeManagedApi build({
    required OpenCodeProtocol protocol,
    required String serverUrl,
    required String? password,
    required String? scratchRoot,
    required bool outlivesBridge,
    required SesoriMcpAccess? sesoriMcp,
    required PathAccessGuard pathAccess,
    required void Function() onConnected,
    required void Function() onDisconnected,
  }) {
    this.protocol = protocol;
    this.sesoriMcp = sesoriMcp;
    this.scratchRoot = scratchRoot;
    this.outlivesBridge = outlivesBridge;
    final api = _FakeManagedApi(
      initializeError: initializeError,
      onInitialize: onInitialize,
      neverCompleteInitialize: neverCompleteInitialize,
      password: password,
      onConnected: onConnected,
      onDisconnected: onDisconnected,
    );
    built.add(api);
    return api;
  }
}

class _FakeManagedApi({
  required final Object? initializeError,
  required final void Function()? onInitialize,
  required final bool neverCompleteInitialize,
  required final String? password,
  required final void Function() onConnected,
  required final void Function() onDisconnected,
}) implements OpenCodeManagedApi {
  bool initializeCalled = false;
  int disposeCount = 0;

  @override
  PluginWorkState get currentWorkState => PluginWorkState.idle;

  @override
  Stream<PluginWorkState> get workState => Stream<PluginWorkState>.multi(
    (listener) => listener.add(PluginWorkState.idle),
    isBroadcast: true,
  );

  @override
  Future<void> initialize() async {
    initializeCalled = true;
    onInitialize?.call();
    if (neverCompleteInitialize) {
      return await Completer<void>().future;
    }
    final error = initializeError;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<void> dispose() async {
    disposeCount += 1;
  }

  @override
  String get id => "opencode";

  @override
  Stream<BridgeSseEvent> get events => const Stream<BridgeSseEvent>.empty();

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHost({@override required final PluginConfig config}) implements PluginHost {
  @override
  PathAccessGuard get pathAccess => const AllPathsReadable();

  @override
  final String stateDirectory = "/runtime";

  @override
  Duration? get pluginIdleTimeout => null;
  @override
  Stream<Duration?> get pluginIdleTimeoutChanges => const Stream<Duration?>.empty();

  @override
  String? provisionedRuntimePath;

  @override
  Map<String, String> environment = const <String, String>{"PATH": "/usr/bin"};

  @override
  final ServerClock clock = const _ImmediateClock();

  final StartAbortController abort = StartAbortController();

  @override
  StartAbortSignal get startAborted => abort.signal;

  @override
  final _FakeBridgeHostInfo bridge = _FakeBridgeHostInfo();

  @override
  final _FakeHostProcessService processes = _FakeHostProcessService();

  @override
  final _FakePortService ports = _FakePortService();

  @override
  final _MemoryJsonStore store = _MemoryJsonStore();

  @override
  final SesoriMcpAccess sesoriMcp = _UnusedSesoriMcpAccess();

  Map<String, dynamic>? ownershipRecord(String ownerSessionId) {
    final contents = store.files["opencode-processes.json"];
    if (contents == null) {
      return null;
    }
    final root = jsonDecode(contents) as Map<String, dynamic>;
    final record = root[ownerSessionId];
    return record == null ? null : Map<String, dynamic>.from(record as Map);
  }
}

class _UnusedSesoriMcpAccess() implements SesoriMcpAccess {
  @override
  SesoriMcpLaunch? mint() => throw UnimplementedError();

  @override
  bool connected({required SesoriMcpLaunch launch}) => throw UnimplementedError();

  @override
  void resetConnection({required SesoriMcpLaunch launch}) => throw UnimplementedError();

  @override
  void bind({required SesoriMcpLaunch launch, required String backendSessionId}) => throw UnimplementedError();

  @override
  SesoriSkillBundle? get skillBundle => throw UnimplementedError();
}

class const _ImmediateClock() implements ServerClock {
  @override
  DateTime now() => DateTime.utc(2026, 6, 1, 12);

  @override
  Future<void> delay({required Duration duration}) async {}
}

class _FakeBridgeHostInfo() implements BridgeHostInfo {
  List<ProcessIdentity> terminatedBridgeIdentitiesValue = <ProcessIdentity>[];
  final Set<int> liveBridgePids = <int>{};

  @override
  ProcessIdentity get identity => ProcessIdentity(
    pid: 900,
    startMarker: "bridge-marker",
    executablePath: "/bin/sesori-bridge",
    commandLine: "sesori-bridge",
    ownerUser: null,
    capturedAt: DateTime.utc(2026, 6, 1),
  );

  @override
  String get ownerSessionId => "owner-current";

  @override
  List<ProcessIdentity> get terminatedBridgeIdentities => terminatedBridgeIdentitiesValue;

  @override
  Future<bool> isLiveBridgeProcess({required int pid, required String? startMarker}) async =>
      liveBridgePids.contains(pid);
}

class _FakePortService() implements HostPortService {
  bool defaultBindable = true;
  final Map<int, bool> byPort = <int, bool>{};

  @override
  Future<bool> isBindable({required String host, required int port}) async => byPort[port] ?? defaultBindable;
}

class const _MissingHostProcessService() implements HostProcessService {
  @override
  Future<SpawnedProcess> spawn({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
    required ProcessLifetime lifetime,
  }) {
    throw ProcessException(executable, arguments, "missing", 2);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHostProcessService() implements HostProcessService {
  final List<_FakeSpawnedProcess> spawnedProcesses = <_FakeSpawnedProcess>[];
  final List<Map<String, String>?> spawnEnvironments = <Map<String, String>?>[];
  final List<String> signals = <String>[];
  final Map<int, ProcessIdentity> inspectResults = <int, ProcessIdentity>{};
  int nextPid = 4242;

  /// Spawns `opencode serve` as a `#!/usr/bin/env node` shim that `ps` reports
  /// until it is signalled.
  bool spawnsNodeShim = false;

  /// Short OpenCode CLI commands (`--version`, `service ...`), keyed by their
  /// arguments. Each prints its output and exits 0; an unscripted one exits 1.
  final List<String> commands = <String>[];
  final List<ProcessLifetime> commandLifetimes = <ProcessLifetime>[];
  final Map<String, String> commandOutputs = <String, String>{};
  void Function()? onServiceStart;

  @override
  Future<SpawnedProcess> spawn({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
    required ProcessLifetime lifetime,
  }) async {
    if (arguments.first == "--version" || arguments.first == "service") {
      final command = arguments.join(" ");
      commands.add(command);
      commandLifetimes.add(lifetime);
      if (command == "service start") onServiceStart?.call();
      final output = commandOutputs[command];
      return _FakeSpawnedProcess(
        pid: nextPid++,
        executablePath: executable,
        stdoutText: output ?? "",
        shimIdentity: null,
      )..completeExit(output == null ? 1 : 0);
    }
    spawnEnvironments.add(environment);
    final pid = nextPid++;
    final shimIdentity = spawnsNodeShim
        ? _nodeShimIdentity(
            pid: pid,
            startMarker: "shim-start",
            spawnCommandLine: <String>[executable, ...arguments].join(" "),
          )
        : null;
    if (shimIdentity != null) {
      inspectResults[pid] = shimIdentity;
    }
    final process = _FakeSpawnedProcess(
      pid: pid,
      executablePath: executable,
      stdoutText: "",
      shimIdentity: shimIdentity,
    );
    spawnedProcesses.add(process);
    return process;
  }

  @override
  Future<ProcessIdentity?> inspect({required int pid}) async => inspectResults[pid];

  @override
  Future<SignalResult> signalGraceful({required int pid}) async {
    signals.add("graceful:$pid");
    inspectResults.remove(pid);
    for (final process in spawnedProcesses) {
      if (process.pid == pid) {
        process.completeExit(0);
      }
    }
    return _signal(pid: pid, signal: ShutdownSignal.graceful);
  }

  @override
  Future<SignalResult> signalForce({required int pid}) async {
    signals.add("force:$pid");
    inspectResults.remove(pid);
    return _signal(pid: pid, signal: ShutdownSignal.force);
  }

  SignalResult _signal({required int pid, required ShutdownSignal signal}) {
    return SignalResult(
      pid: pid,
      requestedSignal: signal,
      deliveredSignal: signal == ShutdownSignal.graceful ? ProcessSignal.sigterm : ProcessSignal.sigkill,
      wasRequested: true,
      attemptedAt: DateTime.utc(2026, 6, 1),
    );
  }
}

class _FakeSpawnedProcess({
  @override required final int pid,
  required final String _executablePath,
  required final String _stdoutText,
  required final ProcessIdentity? _shimIdentity,
}) implements SpawnedProcess {
  final Completer<int> _exit = Completer<int>();

  void completeExit([int code = 0]) {
    if (!_exit.isCompleted) {
      _exit.complete(code);
    }
  }

  @override
  Future<int> get exitCode => _exit.future;

  @override
  ProcessIdentity get identity =>
      _shimIdentity ??
      ProcessIdentity(
        pid: pid,
        startMarker: null,
        executablePath: _executablePath,
        commandLine: "$_executablePath serve",
        ownerUser: null,
        capturedAt: DateTime.utc(2026, 6, 1),
      );

  @override
  IOSink get stdin => throw UnimplementedError();

  @override
  Stream<List<int>> get stdout => Stream<List<int>>.value(utf8.encode(_stdoutText));

  @override
  Stream<List<int>> get stderr => Stream<List<int>>.value(const <int>[]);
}

class _MemoryJsonStore() implements HostJsonStore {
  @override
  HostJsonStore scope({required String directoryName}) => throw UnsupportedError("Unused child store");

  final Map<String, String> files = <String, String>{};

  @override
  Future<String?> readRestricted({required String name}) => read(name: name);

  @override
  Future<String?> read({required String name}) async => files[name];

  @override
  Future<void> writeRestricted({required String name, required String contents}) =>
      write(name: name, contents: contents);

  @override
  Future<void> write({required String name, required String contents}) async {
    files[name] = contents;
  }

  @override
  Future<void> delete({required String name}) async {
    files.remove(name);
  }

  @override
  Future<void> quarantine({required String name, required String quarantinedName}) async {
    final contents = files.remove(name);
    if (contents != null) {
      files[quarantinedName] = contents;
    }
  }

  @override
  Future<String?> update({
    required String name,
    required FutureOr<String?> Function(String? current) transform,
  }) async {
    final next = await transform(files[name]);
    if (next == null) {
      files.remove(name);
    } else {
      files[name] = next;
    }
    return next;
  }
}
