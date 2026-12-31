import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

const _sessionId = "s-1";

/// Fails on an update marked damaged, live and in a history replay.
class _FailingMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
}) extends AcpEventMapper {
  @override
  Map<String, dynamic> normalizeSessionUpdate({required Map<String, dynamic> params}) =>
      params["damaged"] == true ? throw const FormatException("private words") : params;
}

/// Fails on a request marked damaged.
class _FailingRegistry({
  required super.emit,
  required super.respond,
  required super.respondError,
  required super.idGenerator,
  required super.activeSessionResolver,
}) extends AcpApprovalRegistry {
  @override
  bool preAllowsPermission({required String sessionId, required Map<String, dynamic> params}) =>
      params["damaged"] == true ? throw const FormatException("private words") : false;
}

class _Plugin({
  required super.id,
  required super.agentDisplayName,
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required super.processFactory,
  required super.sesoriMcp,
}) extends TestAcpPlugin {
  @override
  AcpPendingRegistry<Object> buildApprovalRegistry({required AcpStdioClient client}) => _FailingRegistry(
    emit: emitActivityEvent,
    respond: (id, result) => client.respondToServerRequest(id: id, result: result),
    respondError: (id, code, message) => client.respondToServerRequestWithError(id: id, code: code, message: message),
    idGenerator: null,
    activeSessionResolver: null,
  );
}

/// An error that escapes a listener fails these tests as an uncaught one.
void main() {
  late FakeAcpProcess fake;
  late AcpPlugin plugin;
  late List<String> logs;

  Future<Map<String, dynamic>> frame({required bool Function(Map<String, dynamic> frame) where}) async {
    for (var i = 0; i < 400; i++) {
      if (fake.written.where(where).firstOrNull case final frame?) return frame;
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    throw StateError("The expected frame was never written");
  }

  Future<void> handshake() async {
    final initialize = await frame(where: (frame) => frame["method"] == "initialize");
    fake.emit({
      "jsonrpc": "2.0",
      "id": initialize["id"],
      "result": {
        "protocolVersion": 1,
        "agentCapabilities": {"loadSession": true},
        "authMethods": <Object?>[],
      },
    });
  }

  Map<String, dynamic> chunk({required String text, required bool damaged}) => {
    "jsonrpc": "2.0",
    "method": "session/update",
    "params": {
      "sessionId": _sessionId,
      "damaged": damaged,
      "update": {
        "sessionUpdate": "agent_message_chunk",
        "content": {"type": "text", "text": text},
      },
    },
  };

  setUp(() {
    logs = [];
    final previousSink = Log.sink;
    addTearDown(() => Log.sink = previousSink);
    Log.sink = logs.add;
    fake = FakeAcpProcess();
    final configuration = AcpSessionConfigurationTracker();
    final children = AcpChildSessionTracker();
    plugin = _Plugin(
      id: "acp",
      agentDisplayName: "ACP",
      launchSpec: const AcpLaunchSpec(command: "agent", args: [], includeParentEnvironment: false),
      launchDirectory: "/repo",
      eventMapper: _FailingMapper(
        launchDirectory: "/repo",
        pluginId: "acp",
        configurationTracker: configuration,
        childSessions: children,
      ),
      childSessionTracker: children,
      commandTracker: AcpCommandTracker(selectionCommands: const {}),
      processFactory: (_) async => fake,
      sesoriMcp: null,
    )..primeSessionDirectory(sessionId: _sessionId, directory: "/repo");
  });

  tearDown(() async {
    await plugin.dispose();
    await fake.close();
    expect(logs.join(), contains("dropped a message while"));
    expect(logs.join(), isNot(contains("private words")));
  });

  test("a damaged live update is dropped alone", () async {
    final connecting = plugin.ensureConnected();
    await handshake();
    await connecting;
    final shown = plugin.events.firstWhere((event) => event is BridgeSseMessagePartDelta);

    fake.emitChunk(
      messages: [
        chunk(text: "damaged", damaged: true),
        chunk(text: "next", damaged: false),
      ],
    );

    expect(
      await shown.timeout(const Duration(seconds: 5)),
      isA<BridgeSseMessagePartDelta>().having((event) => event.delta, "delta", "next"),
    );
  });

  test("a damaged request gets an error answer, and the next one still asks", () async {
    final connecting = plugin.ensureConnected();
    await handshake();
    await connecting;
    final asked = plugin.events.firstWhere((event) => event is BridgeSsePermissionAsked);
    Map<String, dynamic> request({required int id, required bool damaged}) => {
      "jsonrpc": "2.0",
      "id": id,
      "method": "session/request_permission",
      "params": {"sessionId": _sessionId, "damaged": damaged, "options": <Object?>[]},
    };

    fake.emitChunk(
      messages: [
        request(id: 901, damaged: true),
        request(id: 902, damaged: false),
      ],
    );

    final answer = await frame(where: (frame) => frame["id"] == 901);
    expect(answer["error"], containsPair("code", -32602));
    await asked.timeout(const Duration(seconds: 5));
    expect(await plugin.getPendingPermissions(sessionId: _sessionId), hasLength(1));
  });

  test("a damaged update in a history replay leaves the rest of the history", () async {
    final loading = plugin.getSessionMessages(_sessionId);
    await handshake();
    final load = await frame(where: (frame) => frame["method"] == "session/load");

    fake.emitChunk(
      messages: [
        chunk(text: "damaged", damaged: true),
        // The command list goes through the live mapper as well as the replay.
        {
          "jsonrpc": "2.0",
          "method": "session/update",
          "params": {
            "sessionId": _sessionId,
            "damaged": true,
            "update": {"sessionUpdate": "available_commands_update", "availableCommands": <Object?>[]},
          },
        },
        chunk(text: "next", damaged: false),
        {
          "jsonrpc": "2.0",
          "id": load["id"],
          "result": {"sessionId": _sessionId},
        },
      ],
    );

    final parts = (await loading).single.parts;
    expect(parts.whereType<PluginMessagePartText>().map((part) => part.text), ["next"]);
  });
}
