import "dart:async";
import "dart:convert";
import "dart:io";

import "package:sesori_bridge/src/foundation/sesori_mcp_server.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/sesori_mcp_request_dispatcher.dart";
import "package:sesori_bridge/src/services/sesori_mcp_access_service.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, LogLevel;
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
      expect(jsonEncode(result["content"]), allOf(contains("shutting down"), contains("may have gone through")));

      // The stalled call failing later, as one does once the bridge closes
      // what it was using, raises nothing.
      group.release.completeError(StateError("database closed"));
      await Future<void>.delayed(Duration.zero);
    });

    test("tracks only the tool calls still running, not those that finished", () async {
      final group = _StalledToolGroup();
      final dispatcher = SesoriMcpRequestDispatcher(
        access: _GrantingAccess(group: group.id),
        groups: [group],
        drainTimeout: const Duration(milliseconds: 50),
      );
      String call({required String tool}) => jsonEncode({
        "jsonrpc": "2.0",
        "id": 1,
        "method": "tools/call",
        "params": {"name": tool, "arguments": <String, Object?>{}},
      });

      await dispatcher.dispatch(
        token: "token",
        body: call(tool: _StalledToolGroup.quickToolName),
      );
      unawaited(
        dispatcher.dispatch(
          token: "token",
          body: call(tool: _StalledToolGroup.toolName),
        ),
      );
      await group.started.future;

      final stderr = BufferingStdout();
      final previousLevel = Log.level;
      try {
        Log.level = LogLevel.info;
        await IOOverrides.runZoned(dispatcher.drain, stderr: () => stderr);
      } finally {
        Log.level = previousLevel;
      }

      expect(stderr.text, contains("answered 1 Sesori MCP request(s) still running"));
      expect(stderr.text, contains("tool call(s): ${_StalledToolGroup.toolName}\n"));
      expect(stderr.text, isNot(contains(_StalledToolGroup.quickToolName)));
    });

    for (final stalled in _Lookup.values) {
      test("answers a call whose ${stalled.name} lookup outlasts the drain, and never starts its tool", () async {
        final group = _StalledToolGroup();
        final access = _DelayedAccess(group: group.id, stalled: stalled);
        final dispatcher = SesoriMcpRequestDispatcher(
          access: access,
          groups: [group],
          drainTimeout: const Duration(milliseconds: 50),
        );

        final reply = dispatcher.dispatch(
          token: "token",
          body: jsonEncode({
            "jsonrpc": "2.0",
            "id": 3,
            "method": "tools/call",
            "params": {"name": _StalledToolGroup.quickToolName, "arguments": <String, Object?>{}},
          }),
        );
        await access.waiting.future;

        await dispatcher.drain();

        // Answered by the time the drain ends, lookup still pending.
        expect(access.release.isCompleted, isFalse);
        final decoded = jsonDecode((await reply as SesoriMcpJsonReply).body) as Map<String, dynamic>;
        expect(decoded["id"], 3);
        final result = decoded["result"] as Map<String, dynamic>;
        expect(result["isError"], isTrue);
        expect(jsonEncode(result["content"]), contains("shutting down"));

        // The groups are disposed now; the lookup ends only afterwards.
        access.release.complete();
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(group.calls, 0);
      });
    }

    test("never answers a notification, whether the sweep or the closed drain ends it", () async {
      final group = _StalledToolGroup();
      final access = _DelayedAccess(group: group.id, stalled: _Lookup.groupsFor);
      final dispatcher = SesoriMcpRequestDispatcher(
        access: access,
        groups: [group],
        drainTimeout: const Duration(milliseconds: 50),
      );

      final swept = dispatcher.dispatch(
        token: "token",
        body: jsonEncode({"jsonrpc": "2.0", "method": "notifications/initialized"}),
      );
      await access.waiting.future;
      await dispatcher.drain();
      expect(await swept, isA<SesoriMcpAcceptedReply>());

      access.release.complete();
      final afterDrain = await dispatcher.dispatch(
        token: "token",
        body: jsonEncode({
          "jsonrpc": "2.0",
          "method": "tools/call",
          "params": {"name": _StalledToolGroup.quickToolName, "arguments": <String, Object?>{}},
        }),
      );
      expect(afterDrain, isA<SesoriMcpAcceptedReply>());
      expect(group.calls, 0);
    });

    test("logs a tool name only when a group registers it", () async {
      final group = _StalledToolGroup();
      final access = _DelayedAccess(group: group.id, stalled: _Lookup.groupsFor);
      final dispatcher = SesoriMcpRequestDispatcher(
        access: access,
        groups: [group],
        drainTimeout: const Duration(milliseconds: 50),
      );
      String call({required String tool}) => jsonEncode({
        "jsonrpc": "2.0",
        "id": 1,
        "method": "tools/call",
        "params": {"name": tool, "arguments": <String, Object?>{}},
      });

      unawaited(
        dispatcher.dispatch(
          token: "token",
          body: call(tool: "caller_supplied_secret"),
        ),
      );
      unawaited(
        dispatcher.dispatch(
          token: "token",
          body: call(tool: _StalledToolGroup.quickToolName),
        ),
      );
      await access.waiting.future;

      final stderr = BufferingStdout();
      final previousLevel = Log.level;
      try {
        Log.level = LogLevel.info;
        await IOOverrides.runZoned(dispatcher.drain, stderr: () => stderr);
      } finally {
        Log.level = previousLevel;
      }

      expect(stderr.text, isNot(contains("caller_supplied_secret")));
      expect(stderr.text, contains("tool call(s): unknown tool, ${_StalledToolGroup.quickToolName}\n"));
      access.release.complete();
    });

    test("a notification whose grant cannot be read gets no response, and the failure is logged", () async {
      final dispatcher = SesoriMcpRequestDispatcher(
        access: _UnreadableAccess(),
        groups: const [],
        drainTimeout: const Duration(minutes: 1),
      );

      final stderr = BufferingStdout();
      final previousLevel = Log.level;
      final SesoriMcpReply reply;
      try {
        Log.level = LogLevel.info;
        reply = await IOOverrides.runZoned(
          () => dispatcher.dispatch(
            token: "token",
            body: jsonEncode({"jsonrpc": "2.0", "method": "notifications/initialized"}),
          ),
          stderr: () => stderr,
        );
      } finally {
        Log.level = previousLevel;
      }

      expect(reply, isA<SesoriMcpAcceptedReply>());
      expect(stderr.text, contains("Sesori MCP could not read a token's grant"));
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
  void recordInitialized({required String token}) {}

  @override
  void recordToolsListed({required String token}) {}
}

class _UnreadableAccess() implements SesoriMcpAccessService {
  @override
  Future<Set<SesoriToolGroupId>?> groupsFor({required String token}) => Future.error(StateError("database closed"));

  @override
  Future<SesoriToolCaller?> resolve({required String token}) async => null;

  @override
  void recordInitialized({required String token}) {}

  @override
  void recordToolsListed({required String token}) {}
}

enum _Lookup() {
  groupsFor,
  resolve,
}

/// Access whose [stalled] lookup waits until [release] completes.
class _DelayedAccess({required final SesoriToolGroupId _group, required final _Lookup _stalled})
    implements SesoriMcpAccessService {
  final Completer<void> waiting = Completer<void>();
  final Completer<void> release = Completer<void>();

  Future<void> _maybeStall(_Lookup lookup) async {
    if (lookup != _stalled) return;
    if (!waiting.isCompleted) waiting.complete();
    await release.future;
  }

  @override
  Future<Set<SesoriToolGroupId>?> groupsFor({required String token}) async {
    await _maybeStall(_Lookup.groupsFor);
    return {_group};
  }

  @override
  Future<SesoriToolCaller?> resolve({required String token}) async {
    await _maybeStall(_Lookup.resolve);
    return const SesoriToolCaller(sessionId: "s1");
  }

  @override
  void recordInitialized({required String token}) {}

  @override
  void recordToolsListed({required String token}) {}
}

class _StalledToolGroup() implements SesoriToolGroup {
  static const String toolName = "stalled_tool";
  static const String quickToolName = "quick_tool";

  final Completer<void> started = Completer<void>();
  final Completer<SesoriToolResult> release = Completer<SesoriToolResult>();
  int calls = 0;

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
    SesoriToolDefinition(
      name: quickToolName,
      description: "Answers at once.",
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
    calls++;
    if (tool == quickToolName) return Future.value(const SesoriToolSuccess(text: "done"));
    started.complete();
    return release.future;
  }

  @override
  Future<void> dispose() async {}
}
