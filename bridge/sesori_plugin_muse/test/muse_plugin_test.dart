import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:muse_plugin/muse_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "fixtures/muse_serve_fixtures.dart";
import "support/muse_serve_peer.dart";

void main() {
  group("MusePlugin", () {
    late List<MuseServePeer> peers;
    late MusePlugin plugin;
    late List<AcpLaunchSpec> spawned;

    MuseServePeer live() => peers[0];
    MuseServePeer catalog() => peers[1];

    setUp(() {
      peers = [MuseServePeer(), MuseServePeer(), MuseServePeer()];
      spawned = [];
      plugin = MusePlugin(
        sesoriMcp: null,
        binaryPath: "/opt/muse",
        launchDirectory: "/repo",
        environment: const {"HOME": "/home/user"},
        processFactory: (spec) async {
          spawned.add(spec);
          return peers[spawned.length - 1].process;
        },
      );
    });

    tearDown(() async {
      await plugin.dispose();
      await Future.wait(peers.map((peer) => peer.process.close()));
    });

    Future<void> connect() async {
      final connecting = plugin.ensureConnected();
      await live().initialize();
      expect(await connecting, isTrue);
    }

    /// The catalog probe: a throwaway session whose models Muse lists.
    Future<void> answerDiscovery({required MuseServePeer peer}) async {
      await peer.initialize();
      await peer.answer(method: "session/start", result: sessionStartResult());
      await peer.answer(method: "model/list", result: modelListResult());
    }

    Future<PluginSessionOptions> discover() async {
      final options = plugin.getSessionOptions(
        projectId: "/repo",
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      await answerDiscovery(peer: catalog());
      final result = await options;
      return (result as PluginSessionOptionsDiscoveryObserved).options;
    }

    test("launches every process as an untrusted `muse serve` with session MCP admission on", () async {
      expect(MusePluginIdentity.id, "muse");
      expect(MusePluginIdentity.displayName, "Muse Code");
      expect(plugin.id, MusePluginIdentity.id);
      await connect();
      await discover();

      // A stored session the live process does not hold is read on its own process.
      plugin.primeSessionDirectory(sessionId: fixtureSessionId, directory: "/repo");
      final replaying = plugin.getSessionMessages(fixtureSessionId);
      final replay = peers[2];
      await replay.initialize();
      final read = await replay.answer(method: "session/read", result: sessionReadResult());
      expect(read["excludeItems"], isFalse);
      expect(await replaying, hasLength(1));
      expect(replay.methods, isNot(contains("session/resume")));

      // `--trust-workspace` would run a checkout's hooks and `.mcp.json` servers
      // unsandboxed, so the live, catalog-probe and replay processes all run untrusted.
      for (final spec in spawned) {
        expect(spec.command, "/opt/muse");
        expect(spec.args, ["serve"]);
        expect(spec.environment, const {"HOME": "/home/user", "MUSE_EXPERIMENTAL_SESSION_MCP_ADMISSION": "on"});
      }
      expect(spawned, hasLength(3));
    });

    test("a logged-out turn comes with a login toast", () {
      final loggedOut = AcpRpcException(method: "<response>", code: AcpRpcException.authRequiredCode, message: "x");
      expect(plugin.mapPromptFailure(sessionId: "s1", error: loggedOut), [
        isA<BridgeSseSessionSignInFailed>()
            .having((e) => e.failsHarness, "failsHarness", isFalse)
            .having((event) => event.sessionID, "sessionID", "s1"),
        isA<BridgeSseTuiToastShow>().having((toast) => toast.message, "message", contains("muse login")),
      ]);
      expect(plugin.mapPromptFailure(sessionId: "s1", error: StateError("lost")), isEmpty);
    });

    test("reading a stored session's history keeps the model catalog", () async {
      await connect();
      await discover();

      plugin.primeSessionDirectory(sessionId: fixtureSessionId, directory: "/repo");
      final replaying = plugin.getSessionMessages(fixtureSessionId);
      await peers[2].initialize();
      await peers[2].answer(method: "session/read", result: sessionReadResult());
      await replaying;

      final providers = await plugin.getProviders(projectId: "/repo");
      expect(providers.providers.single.models.map((model) => model.id), ["test-oai"]);
      await plugin.validateTurnSelection(
        operation: "sendPrompt",
        sessionId: fixtureSessionId,
        model: (providerID: "muse", modelID: "test-oai"),
        variant: null,
        agent: null,
      );
    });

    test("replays a session's history on the process that holds it", () {
      expect(plugin.replaysResidentHistoryOnLiveProcess, isTrue);
    });

    test("discovers Muse's models, reasoning levels and the compact command", () async {
      await connect();
      final discovered = await discover();

      expect(discovered.agents.map((agent) => agent.name), ["Muse Code"]);
      final provider = discovered.providers.providers.single;
      expect(provider.id, "muse");
      expect(provider.defaultModelID, "test-oai");
      final model = provider.models.single;
      expect(model.variants, unorderedEquals(["minimal", "low", "medium", "high", "xhigh"]));
      expect(model.defaultVariant, "high");
      expect(discovered.commands.map((command) => command.name), ["compact"]);
    });

    test("a refresh in flight keeps the published reasoning levels valid", () async {
      await connect();
      await discover();

      final refreshing = plugin.getSessionOptions(
        projectId: "/repo",
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      final probe = peers[2];
      await probe.next(method: "initialize");
      var validated = false;
      unawaited(
        plugin
            .validateTurnSelection(
              operation: "sendPrompt",
              sessionId: "session",
              model: (providerID: "muse", modelID: "test-oai"),
              variant: const PluginSessionVariant(id: "low"),
              agent: null,
            )
            .then((_) => validated = true),
      );
      await pumpEventQueue();
      expect(validated, isTrue, reason: "the queued selection must not wait on or fail against the refresh");

      final initialize = probe.process.written.firstWhere((frame) => frame["method"] == "initialize");
      probe.process.emit({"jsonrpc": "2.0", "id": initialize["id"], "result": initializeResult()});
      await probe.next(method: "initialized");
      await probe.answer(method: "session/start", result: sessionStartResult());
      await probe.answer(method: "model/list", result: modelListResult());
      await refreshing;
    });

    test("a live turn's reasoning override does not move the advertised default", () async {
      await connect();
      await discover();

      final creating = plugin.createSession(
        accountId: null,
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
      await live().answer(method: "session/start", result: sessionStartResult());
      await live().answer(method: "model/list", result: modelListResult());
      await creating;

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: fixtureSessionId,
        promptId: "prompt-1",
        parts: const [PluginPromptPart.text(text: "hello")],
        variant: const PluginSessionVariant(id: "low"),
        agent: null,
        model: (providerID: "muse", modelID: "test-oai"),
      );
      await live().answer(method: "session/setModel", result: const <String, dynamic>{});
      await live().answer(method: "model/list", result: modelListResult());
      final effort = await live().answer(method: "session/setReasoningEffort", result: const <String, dynamic>{});
      expect(effort["reasoningEffort"], "low");
      await live().answer(method: "model/list", result: modelListResult());
      await live().next(method: "turn/start");

      final providers = await plugin.getProviders(projectId: "/repo");
      expect(providers.providers.single.models.single.defaultVariant, "high");
    });

    test("an approval mode is not an agent: selecting one is stale", () async {
      await connect();

      final validating = plugin.validateTurnSelection(
        operation: "sendPrompt",
        sessionId: "session",
        model: null,
        variant: null,
        agent: "Ask on request",
      );
      await answerDiscovery(peer: catalog());

      await expectLater(validating, throwsA(isA<PluginStaleOptionsException>()));
    });
  });
}
