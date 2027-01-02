import "dart:convert";
import "dart:io";

import "package:claude_plugin/claude_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show MessagePartText;
import "package:test/test.dart";

import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

/// What Claude Code appends after a turn without changing what the chat shows.
const Map<String, List<Map<String, Object?>>> _bookkeeping = {
  "a stop hook summary": [
    {"type": "system", "subtype": "stop_hook_summary"},
  ],
  "a turn duration": [
    {"type": "system", "subtype": "turn_duration", "durationMs": 1200},
  ],
  "queue operations": [
    {"type": "queue-operation", "operation": "enqueue"},
    {"type": "queue-operation", "operation": "dequeue"},
    {"type": "queue-operation", "operation": "remove"},
  ],
  "a pull request link": [
    {"type": "pr-link", "prNumber": 12},
  ],
  "a prompt snapshot": [
    {
      "type": "attachment",
      "attachment": {"type": "prompt_snapshot"},
    },
  ],
};

/// Opening a stored chat asks Claude's transcript, through the real catalog,
/// whether the chat moved on outside Sesori, and re-reads the whole transcript
/// when it did.
void main() {
  late FakeBridgePlugin plugin;
  late TestPluginRuntime runtime;
  late TestChatHistory history;
  late ClaudeTranscriptCatalogRepository catalog;
  late File transcript;
  late DateTime lastRecordAt;
  late int recordCount;
  String? lastRecordId;

  /// Appends [records], each continuing the one before it.
  void append(List<Map<String, Object?>> records) {
    for (final record in records) {
      final id = "record-${++recordCount}";
      lastRecordAt = lastRecordAt.add(const Duration(milliseconds: 70));
      final line = jsonEncode({
        "sessionId": _sessionId,
        "cwd": "/work/alpha",
        "timestamp": lastRecordAt.toIso8601String(),
        "uuid": id,
        "parentUuid": lastRecordId,
        ...record,
      });
      transcript.writeAsStringSync("$line\n", mode: FileMode.append);
      lastRecordId = id;
    }
  }

  /// Opens the chat as the app does, lets a background re-read land, and
  /// returns whether the whole transcript was read.
  Future<bool> open() async {
    switch (await catalog.readRootSessionActivity(sessionId: _sessionId)) {
      case PluginSessionActivityAvailable(:final updatedAt):
        runtime.sessionActivityById[_sessionId] = updatedAt;
      case PluginSessionActivityUnavailable():
        fail("the transcript has no activity time");
    }
    plugin
      ..lastGetMessagesSessionId = null
      ..messagesResult = const ClaudeHistoryMapper(content: ClaudeContentMapper()).map(
        sessionId: _sessionId,
        agentId: null,
        records: await catalog.readTranscriptRecordsInIsolate(sessionId: _sessionId),
        residentTaskToolUseIds: const {},
        catalogModelId: null,
        commands: const [],
      );
    await history.service.getSessionMessages(sessionId: "ses_a", backgroundRefresh: true);
    await history.service.drain();
    return plugin.lastGetMessagesSessionId != null;
  }

  setUp(() async {
    final claudeHome = Directory.systemTemp.createTempSync("claude-home-");
    addTearDown(() => claudeHome.deleteSync(recursive: true));
    transcript = File(p.join(claudeHome.path, "projects", "-work-alpha", "$_sessionId.jsonl"))
      ..createSync(recursive: true);
    catalog = ClaudeTranscriptCatalogRepository(
      transcriptApi: ClaudeTranscriptApi(environment: {"CLAUDE_CONFIG_DIR": claudeHome.path}),
    );
    lastRecordAt = DateTime.utc(2026, 8, 4, 10);
    recordCount = 0;
    lastRecordId = null;

    final database = createTestDatabase();
    addTearDown(database.close);
    plugin = FakeBridgePlugin();
    addTearDown(plugin.close);
    runtime = createTestPluginRuntime(plugins: [plugin]);
    final sessionRepository = singlePluginSessionRepository(
      plugin: plugin,
      sessionDao: database.sessionDao,
      projectsDao: database.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
      runtime: runtime,
    );
    addTearDown(sessionRepository.dispose);
    history = createTestChatHistory(sessionRepository: sessionRepository);
    await recordSessionBinding(
      database: database,
      sessionId: "ses_a",
      backendSessionId: _sessionId,
      pluginId: plugin.id,
      projectId: "project-a",
      parentSessionId: null,
    );
    append([_user(content: "First prompt"), _reply(id: "first-reply")]);
    expect(await open(), isTrue, reason: "the first open imports the chat");
  });

  for (final MapEntry(key: name, value: records) in _bookkeeping.entries) {
    test("a stored chat is not read again for $name after its last reply", () async {
      append(records);

      expect([await open(), await open(), await open()], [false, false, false]);
    });
  }

  test("a turn run in the terminal is still read and shown, whatever follows it", () async {
    append([
      _user(content: "Terminal prompt"),
      _reply(id: "terminal-reply"),
      ..._bookkeeping.values.expand((records) => records),
    ]);

    expect([await open(), await open()], [true, false]);
    final page = await history.service.getSessionMessages(sessionId: "ses_a", storedOnly: true);
    expect(
      [
        for (final message in page.messages)
          for (final part in message.parts)
            if (part case MessagePartText(:final text)) text,
      ],
      ["First prompt", "Text of first-reply", "Terminal prompt", "Text of terminal-reply"],
    );
  });

  for (final MapEntry(key: name, value: record) in _terminalEndings.entries) {
    test("a terminal turn that ends in $name is still read", () async {
      append([record, ..._bookkeeping.values.expand((records) => records)]);

      expect([await open(), await open()], [true, false]);
    });
  }
}

/// The last record a terminal turn can leave besides a reply.
final Map<String, Map<String, Object?>> _terminalEndings = {
  "a tool result": _user(
    content: [
      {"type": "tool_result", "tool_use_id": "toolu_1", "content": "done"},
    ],
  ),
  "an interruption": _user(
    content: [
      {"type": "text", "text": "[Request interrupted by user]"},
    ],
  ),
  "a compaction": {..._user(content: "This session is being continued."), "isCompactSummary": true},
  "a queued prompt": {
    "type": "attachment",
    "attachment": {"type": "queued_command", "prompt": "And then?", "commandMode": "prompt"},
  },
};

const String _sessionId = "11111111-2222-4333-8444-555555555555";

Map<String, Object?> _user({required Object content}) => {
  "type": "user",
  "message": {"role": "user", "content": content},
};

Map<String, Object?> _reply({required String id}) => {
  "type": "assistant",
  "message": {
    "id": id,
    "role": "assistant",
    "model": "claude",
    "content": [
      {"type": "text", "text": "Text of $id"},
    ],
  },
};
