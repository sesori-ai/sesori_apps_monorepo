import "dart:async";

import "package:acp_plugin/acp_testing.dart";
import "package:muse_plugin/muse_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "fixtures/muse_acp_fixtures.dart";

void main() {
  group("MusePlugin", () {
    late FakeAcpProcess live;
    late List<FakeAcpProcess> catalogFakes;
    late MusePlugin plugin;
    late Set<Map<String, dynamic>> handledFrames;
    late List<List<String>> spawnedArgs;

    setUp(() {
      live = FakeAcpProcess();
      catalogFakes = [FakeAcpProcess(), FakeAcpProcess()];
      handledFrames = {};
      spawnedArgs = [];
      var spawnCount = 0;
      plugin = MusePlugin(
        sesoriMcp: null,
        binaryPath: "/opt/muse",
        launchDirectory: "/repo",
        environment: const {"HOME": "/home/user"},
        processFactory: (spec) async {
          spawnedArgs.add(spec.args);
          final index = spawnCount++;
          return index == 0 ? live : catalogFakes[index - 1];
        },
      );
    });

    tearDown(() async {
      await plugin.dispose();
      await live.close();
      await Future.wait(catalogFakes.map((fake) => fake.close()));
    });

    Future<void> pump() => Future<void>.delayed(Duration.zero);

    Future<Map<String, dynamic>> waitForFrame({required FakeAcpProcess process, required String method}) async {
      for (var i = 0; i < 50; i++) {
        final matches = process.written.where((frame) => frame["method"] == method && !handledFrames.contains(frame));
        if (matches.isNotEmpty) {
          final frame = matches.first;
          handledFrames.add(frame);
          return frame;
        }
        await pump();
      }
      throw StateError("agent never wrote a '$method' frame");
    }

    Future<void> answerInitialize({required FakeAcpProcess process}) async {
      final initialize = await waitForFrame(process: process, method: "initialize");
      process.emit({"jsonrpc": "2.0", "id": initialize["id"], "result": museInitializeResult});
    }

    Iterable<Map<String, dynamic>> authenticateFrames() => [
      live,
      ...catalogFakes,
    ].expand((process) => process.written).where((frame) => frame["method"] == "authenticate");

    Future<void> completeLoggedInDiscovery({required FakeAcpProcess process}) async {
      await answerInitialize(process: process);
      final newSession = await waitForFrame(process: process, method: "session/new");
      process.emit(museAvailableCommandsUpdate(sessionId: "catalog-session"));
      process.emit({
        "jsonrpc": "2.0",
        "id": newSession["id"],
        "result": museLoggedInSessionNewResult(
          sessionId: "catalog-session",
          model: "muse-spark-1.2",
          thoughtLevels: const ["low", "medium", "high"],
          selectedThoughtLevel: "medium",
        ),
      });
    }

    test("launches every `muse acp` process untrusted, with the registry's experimental switch", () async {
      expect(MusePluginIdentity.id, "muse");
      expect(MusePluginIdentity.displayName, "Muse Code");
      expect(plugin.id, MusePluginIdentity.id);
      expect(plugin.launchSpec.command, "/opt/muse");
      expect(plugin.launchSpec.args, ["acp"]);
      expect(plugin.launchSpec.cwd, "/repo");
      expect(plugin.launchSpec.environment, const {"HOME": "/home/user", "MUSE_EXPERIMENTAL_ACP": "on"});

      final connecting = plugin.ensureConnected();
      await answerInitialize(process: live);
      expect(await connecting, isTrue);
      final options = plugin.getSessionOptions(
        projectId: "/repo",
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      await completeLoggedInDiscovery(process: catalogFakes.first);
      await options;

      // A stored session the live process does not hold replays on its own process.
      plugin.primeSessionDirectory(sessionId: "stored-session", directory: "/repo");
      final replaying = plugin.getSessionMessages("stored-session");
      final replay = catalogFakes[1];
      await answerInitialize(process: replay);
      final load = await waitForFrame(process: replay, method: "session/load");
      replay.emit({"jsonrpc": "2.0", "id": load["id"], "result": <String, dynamic>{}});
      expect(await replaying, isEmpty);

      // `--trust-workspace` would run a checkout's hooks and `.mcp.json` servers
      // unsandboxed, so the live, catalog-probe and replay processes all run untrusted.
      expect(spawnedArgs, [
        ["acp"],
        ["acp"],
        ["acp"],
      ]);
    });

    test("replays a session's history on the process that holds it", () {
      expect(plugin.replaysResidentHistoryOnLiveProcess, isTrue);
    });

    test("logged out: connects without authenticate, and discovery asks for a local `muse login`", () async {
      final connecting = plugin.ensureConnected();
      await answerInitialize(process: live);
      expect(await connecting, isTrue);

      final providers = plugin.getProviders(projectId: "/repo");
      final catalog = catalogFakes.first;
      await answerInitialize(process: catalog);
      final newSession = await waitForFrame(process: catalog, method: "session/new");
      catalog.emit({"jsonrpc": "2.0", "id": newSession["id"], "error": museLoggedOutSessionNewError});

      await expectLater(
        providers,
        throwsA(
          isA<PluginAuthenticationRequiredException>()
              .having((error) => error.actionHint, "action hint", contains("muse login"))
              .having((error) => error.recovery, "recovery", PluginAuthenticationRecovery.login),
        ),
      );
      expect(authenticateFrames(), isEmpty);
    });

    test("logged in: discovers Muse's models and reasoning levels without authenticate", () async {
      final connecting = plugin.ensureConnected();
      await answerInitialize(process: live);
      expect(await connecting, isTrue);

      final options = plugin.getSessionOptions(
        projectId: "/repo",
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      await completeLoggedInDiscovery(process: catalogFakes.first);
      final result = await options;

      expect(result, isA<PluginSessionOptionsDiscoveryObserved>());
      final discovered = (result as PluginSessionOptionsDiscoveryObserved).options;
      expect(discovered.agents.map((agent) => agent.name), ["Muse Code"]);
      final provider = discovered.providers.providers.single;
      expect(provider.id, "muse");
      expect(provider.defaultModelID, "muse-spark-1.2");
      expect(provider.models.map((model) => model.id), containsAll(["muse-spark-1.2", "muse-spark-1.2-mini"]));
      final spark = provider.models.singleWhere((model) => model.id == "muse-spark-1.2");
      expect(spark.variants, containsAll(["low", "medium", "high"]));
      // The level the probe session selected, not the first-listed one.
      expect(spark.defaultVariant, "medium");
      expect(discovered.commands.map((command) => command.name), ["compact", "import", "resume-codex"]);
      expect(authenticateFrames(), isEmpty);
      expect(catalogFakes.first.written.where((frame) => frame["method"] == "session/close"), isEmpty);
    });

    test("logged out on the live process: creating a session asks for a local `muse login`", () async {
      final connecting = plugin.ensureConnected();
      await answerInitialize(process: live);
      expect(await connecting, isTrue);

      final creating = plugin.createSession(
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/repo",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      final newSession = await waitForFrame(process: live, method: "session/new");
      live.emit({"jsonrpc": "2.0", "id": newSession["id"], "error": museLoggedOutSessionNewError});

      await expectLater(
        creating,
        throwsA(
          isA<PluginAuthenticationRequiredException>().having(
            (error) => error.actionHint,
            "action hint",
            contains("muse login"),
          ),
        ),
      );
    });

    test("a refresh in flight keeps the published reasoning levels valid", () async {
      final connecting = plugin.ensureConnected();
      await answerInitialize(process: live);
      await connecting;
      final first = plugin.getSessionOptions(
        projectId: "/repo",
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      await completeLoggedInDiscovery(process: catalogFakes.first);
      await first;

      final refreshing = plugin.getSessionOptions(
        projectId: "/repo",
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      await waitForFrame(process: catalogFakes.last, method: "initialize");
      var validated = false;
      unawaited(
        plugin
            .validateTurnSelection(
              operation: "sendPrompt",
              sessionId: "session",
              model: (providerID: "muse", modelID: "muse-spark-1.2"),
              variant: const PluginSessionVariant(id: "high"),
              agent: null,
            )
            .then((_) => validated = true),
      );
      for (var i = 0; i < 10; i++) {
        await pump();
      }
      expect(validated, isTrue, reason: "the queued selection must not wait on or fail against the refresh");

      final initialize = catalogFakes.last.written.firstWhere((frame) => frame["method"] == "initialize");
      catalogFakes.last.emit({"jsonrpc": "2.0", "id": initialize["id"], "result": museInitializeResult});
      final newSession = await waitForFrame(process: catalogFakes.last, method: "session/new");
      catalogFakes.last.emit(museAvailableCommandsUpdate(sessionId: "catalog-session-2"));
      catalogFakes.last.emit({
        "jsonrpc": "2.0",
        "id": newSession["id"],
        "result": museLoggedInSessionNewResult(
          sessionId: "catalog-session-2",
          model: "muse-spark-1.2",
          thoughtLevels: const ["low", "medium", "high"],
          selectedThoughtLevel: "medium",
        ),
      });
      await refreshing;
    });

    test("a live turn's reasoning override does not move the advertised default", () async {
      final connecting = plugin.ensureConnected();
      await answerInitialize(process: live);
      await connecting;
      final discovering = plugin.getSessionOptions(
        projectId: "/repo",
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      await completeLoggedInDiscovery(process: catalogFakes.first);
      await discovering;

      Map<String, dynamic> sessionState({required String selected}) => museLoggedInSessionNewResult(
        sessionId: "session-a",
        model: "muse-spark-1.2",
        thoughtLevels: const ["low", "medium", "high"],
        selectedThoughtLevel: selected,
      );
      final creating = plugin.createSession(
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/repo",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      final newSession = await waitForFrame(process: live, method: "session/new");
      live.emit({"jsonrpc": "2.0", "id": newSession["id"], "result": sessionState(selected: "medium")});
      await creating;

      await plugin.sendPrompt(
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: "session-a",
        promptId: "prompt-1",
        parts: const [PluginPromptPart.text(text: "hello")],
        variant: const PluginSessionVariant(id: "high"),
        agent: null,
        model: (providerID: "muse", modelID: "muse-spark-1.2"),
      );
      final selectModel = await waitForFrame(process: live, method: "session/set_config_option");
      live.emit({"jsonrpc": "2.0", "id": selectModel["id"], "result": sessionState(selected: "medium")});
      final selectEffort = await waitForFrame(process: live, method: "session/set_config_option");
      expect((selectEffort["params"] as Map)["value"], "high");
      live.emit({"jsonrpc": "2.0", "id": selectEffort["id"], "result": sessionState(selected: "high")});
      await waitForFrame(process: live, method: "session/prompt");

      final providers = await plugin.getProviders(projectId: "/repo");
      final spark = providers.providers.single.models.singleWhere((model) => model.id == "muse-spark-1.2");
      expect(spark.defaultVariant, "medium");
    });

    test("an approval mode is not an agent: selecting one is stale", () async {
      final connecting = plugin.ensureConnected();
      await answerInitialize(process: live);
      await connecting;

      final validating = plugin.validateTurnSelection(
        operation: "sendPrompt",
        sessionId: "session",
        model: null,
        variant: null,
        agent: "Ask on request",
      );
      await completeLoggedInDiscovery(process: catalogFakes.first);

      await expectLater(validating, throwsA(isA<PluginStaleOptionsException>()));
    });
  });
}
