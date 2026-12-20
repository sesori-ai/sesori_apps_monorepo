import "dart:async";
import "dart:convert";

import "package:sesori_bridge/src/foundation/sesori_mcp_server.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/sesori_mcp_request_dispatcher.dart";
import "package:sesori_bridge/src/services/sesori_mcp_access_service.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

void main() {
  group("SesoriMcpRequestDispatcher", () {
    test("answers a tool call still running when the drain times out and ends the drain", () async {
      final group = _StalledToolGroup();
      final dispatcher = SesoriMcpRequestDispatcher(
        access: _GrantingAccess(group: group.id),
        groups: [group],
        drainTimeout: const Duration(milliseconds: 50),
      );

      final reply = dispatcher.dispatch(
        token: "token",
        body: jsonEncode({
          "jsonrpc": "2.0",
          "id": 7,
          "method": "tools/call",
          "params": {"name": _StalledToolGroup.toolName, "arguments": <String, Object?>{}},
        }),
      );
      await group.started.future;

      await dispatcher.drain();

      final answered = await reply;
      expect(answered, isA<SesoriMcpJsonReply>());
      final decoded = jsonDecode((answered as SesoriMcpJsonReply).body) as Map<String, dynamic>;
      expect(decoded["id"], 7);
      final result = decoded["result"] as Map<String, dynamic>;
      expect(result["isError"], isTrue);
      expect(jsonEncode(result["content"]), contains("shutting down"));

      // The stalled call failing later, as one does once the bridge closes
      // what it was using, raises nothing.
      group.release.completeError(StateError("database closed"));
      await Future<void>.delayed(Duration.zero);
    });

    test("ends the drain at once with nothing in flight", () async {
      final group = _StalledToolGroup();
      final dispatcher = SesoriMcpRequestDispatcher(
        access: _GrantingAccess(group: group.id),
        groups: [group],
        drainTimeout: const Duration(minutes: 1),
      );

      await dispatcher.drain();
    });
  });
}

class _GrantingAccess({required final SesoriToolGroupId _group}) implements SesoriMcpAccessService {
  @override
  Future<Set<SesoriToolGroupId>?> groupsFor({required String token}) async => {_group};

  @override
  Future<SesoriToolCaller?> resolve({required String token}) async => const SesoriToolCaller(sessionId: "s1");

  @override
  void recordConnected({required String token}) {}
}

class _StalledToolGroup() implements SesoriToolGroup {
  static const String toolName = "stalled_tool";

  final Completer<void> started = Completer<void>();
  final Completer<SesoriToolResult> release = Completer<SesoriToolResult>();

  @override
  SesoriToolGroupId get id => const SesoriToolGroupId("stalled");

  @override
  String get title => "Stalled";

  @override
  String get summary => "A tool that never answers.";

  @override
  String get instructions => "Test only.";

  @override
  List<SesoriToolDefinition> get tools => const [
    SesoriToolDefinition(
      name: toolName,
      description: "Never answers.",
      readOnly: true,
      inputSchema: {"type": "object"},
    ),
  ];

  @override
  SesoriToolGuide? get guide => null;

  @override
  Future<void> start() async {}

  @override
  Future<SesoriToolResult> call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) {
    started.complete();
    return release.future;
  }

  @override
  Future<void> dispose() async {}
}
