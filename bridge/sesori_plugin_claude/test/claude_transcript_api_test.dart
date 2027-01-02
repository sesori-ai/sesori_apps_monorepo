import "dart:convert";
import "dart:io";

import "package:claude_plugin/claude_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, LogLevel;
import "package:test/test.dart";

void main() {
  group("ClaudeTranscriptApi", () {
    late Directory claudeHome;
    late ClaudeTranscriptApi api;

    setUp(() {
      claudeHome = Directory.systemTemp.createTempSync("claude-home-");
      api = ClaudeTranscriptApi(environment: {"CLAUDE_CONFIG_DIR": claudeHome.path});
    });

    tearDown(() {
      try {
        claudeHome.deleteSync(recursive: true);
      } on Object {
        // Best-effort cleanup.
      }
    });

    test("prefers CLAUDE_CONFIG_DIR over the user home", () {
      final api = ClaudeTranscriptApi(
        environment: {"CLAUDE_CONFIG_DIR": "/pinned/config", "HOME": "/user/home"},
      );

      expect(api.claudeHome, "/pinned/config");
      expect(api.projectsDirectory, p.join("/pinned/config", "projects"));
    });

    test("keeps environment lookup pinned to the injected snapshot", () {
      final environment = {"CLAUDE_CONFIG_DIR": "/pinned/config"};
      final api = ClaudeTranscriptApi(environment: environment);

      environment["CLAUDE_CONFIG_DIR"] = "/mutated/config";

      expect(api.claudeHome, "/pinned/config");
    });

    test("falls back to the user home when no config dir is set", () {
      final api = ClaudeTranscriptApi(environment: {"HOME": "/user/home", "USERPROFILE": "/user/home"});

      expect(api.claudeHome, p.join("/user/home", ".claude"));
    });

    test("resolves nothing when no home is discoverable", () {
      final api = ClaudeTranscriptApi(environment: const {});

      expect(api.claudeHome, isNull);
      expect(api.projectsDirectory, isNull);
      expect(api.listTranscriptPaths(), isEmpty);
    });

    test("enumerates transcripts across project directories", () {
      _writeTranscript(claudeHome, project: "-work-alpha", name: "$_sessionA.jsonl", records: [_userRecord(_sessionA)]);
      _writeTranscript(claudeHome, project: "-work-beta", name: "$_sessionB.jsonl", records: [_userRecord(_sessionB)]);
      // Not a transcript.
      File(p.join(claudeHome.path, "projects", "-work-alpha", "notes.txt")).writeAsStringSync("x");

      final paths = api.listTranscriptPaths();

      expect(paths, hasLength(2));
      expect(paths.map(p.basename), containsAll(["$_sessionA.jsonl", "$_sessionB.jsonl"]));
    });

    test("reports subagent transcripts too, leaving the filter to the catalog", () {
      _writeTranscript(claudeHome, project: "-work-alpha", name: "$_sessionA.jsonl", records: [_userRecord(_sessionA)]);
      _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "agent-review-abc123.jsonl",
        records: [_userRecord(_sessionA)],
      );

      expect(api.listTranscriptPaths(), hasLength(2));
    });

    test("decodes the record types the catalog consumes", () {
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [
          _userRecord(_sessionA, cwd: "/work/alpha"),
          {"type": "ai-title", "aiTitle": "Refactor the parser", "sessionId": _sessionA},
          {"type": "pr-link", "sessionId": _sessionA, "prNumber": 12},
        ],
      );

      final records = api.readTranscript(transcriptPath: path);

      expect(records, hasLength(3));
      final content = records[0];
      expect(content.type, "user");
      expect(content.cwd, "/work/alpha");
      expect(content.isSidechain, isFalse);
      expect(content.timestamp, DateTime.utc(2026, 8, 4, 10));
      expect(records[1].aiTitle, "Refactor the parser");
      expect(records[2].type, "pr-link");
    });

    test("absorbs a record type this build does not model", () {
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [
          {"type": "some-future-record", "sessionId": _sessionA, "payload": 1},
          {"sessionId": _sessionA},
        ],
      );

      final records = api.readTranscript(transcriptPath: path);

      expect(records, hasLength(2));
      expect(records[0].type, "some-future-record");
      expect(records[1].type, isNull);
    });

    test("tolerates wrong-typed catalog fields without dropping the record", () {
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [
          {
            "type": "user",
            "sessionId": 1,
            "cwd": false,
            "isSidechain": "false",
            "timestamp": 2,
          },
        ],
      );

      final record = api.readTranscript(transcriptPath: path).single;

      expect(record.sessionId, isNull);
      expect(record.cwd, isNull);
      expect(record.isSidechain, isNull);
      expect(record.timestamp, isNull);
    });

    test("keeps a blank title for repository validation", () {
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [
          {"type": "ai-title", "aiTitle": "   ", "sessionId": _sessionA},
        ],
      );

      expect(api.readTranscript(transcriptPath: path).single.aiTitle, "   ");
    });

    test("stops the header read at the line budget", () {
      final records = [
        for (var i = 0; i < ClaudeTranscriptApi.headerLineBudget + 20; i++) _userRecord(_sessionA),
      ];
      final path = _writeTranscript(claudeHome, project: "-work-alpha", name: "$_sessionA.jsonl", records: records);

      expect(api.readHeader(transcriptPath: path), hasLength(ClaudeTranscriptApi.headerLineBudget));
      expect(api.readTranscript(transcriptPath: path), hasLength(records.length));
    });

    test("decodes only whole title records within the tail budget", () {
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [
          {"type": "ai-title", "aiTitle": "Too old", "sessionId": _sessionA},
          for (var i = 0; i < ClaudeTranscriptApi.tailByteBudget ~/ 1000 + 10; i++)
            {"type": "ai-title", "aiTitle": "x" * 1000, "sessionId": _sessionA},
          _userRecord(_sessionA),
          {"type": "custom-title", "customTitle": "Renamed", "sessionId": _sessionA},
        ],
      );

      late List<ClaudeTranscriptRecordDto> records;
      final warnings = _captureWarnings(
        () => records = api.readTailRecords(transcriptPath: path, sessionId: _sessionA),
      );
      final titles = records.where((record) => record.type != "user").toList();

      expect(warnings, isEmpty);
      expect(titles.map((record) => record.type).toSet(), {"ai-title", "custom-title"});
      expect(titles.map((record) => record.aiTitle), isNot(contains("Too old")));
      expect(titles.last.customTitle, "Renamed");
    });

    test("keeps a title record that starts exactly at the tail window's edge", () {
      final title = "${jsonEncode({"type": "ai-title", "aiTitle": "At the edge", "sessionId": _sessionA})}\n";
      final paddingOverhead = "${jsonEncode({"type": "progress", "data": ""})}\n".length;
      final padding =
          "${jsonEncode({"type": "progress", "data": "x" * (ClaudeTranscriptApi.tailByteBudget - title.length - paddingOverhead)})}\n";
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [_userRecord(_sessionA)],
      );
      File(path).writeAsStringSync("$title$padding", mode: FileMode.append);
      expect(title.length + padding.length, ClaudeTranscriptApi.tailByteBudget);

      expect(
        api.readTailRecords(transcriptPath: path, sessionId: _sessionA).map((record) => record.aiTitle).nonNulls,
        ["At the edge"],
      );
    });

    test("keeps the first record of a transcript smaller than the tail budget", () {
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [
          {"type": "ai-title", "aiTitle": "Only title", "sessionId": _sessionA},
          _userRecord(_sessionA),
        ],
      );

      expect(api.readTailRecords(transcriptPath: path, sessionId: _sessionA).map((record) => record.type), [
        "ai-title",
        "user",
      ]);
    });

    test("ends with the newest timestamped record, skipping exit metadata after it", () {
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [
          _userRecord(_sessionA),
          {"type": "assistant", "sessionId": _sessionA, "timestamp": "2026-08-04T11:30:00.000Z"},
          {"type": "last-prompt", "lastPrompt": "done", "sessionId": _sessionA},
          {"type": "cost-state", "sessionId": _sessionA, "totalCostUSD": 0.1},
        ],
      );

      final newest = api.readTailRecords(transcriptPath: path, sessionId: _sessionA).single;

      expect(newest.type, "assistant");
      expect(newest.timestamp, DateTime.utc(2026, 8, 4, 11, 30));
    });

    test("dates the root by the newest record the chat shows, not by bookkeeping after it", () {
      Map<String, Object?> at(String time, Map<String, Object?> record) => {
        "sessionId": _sessionA,
        "timestamp": "2026-08-04T${time}Z",
        ...record,
      };
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [
          _userRecord(_sessionA),
          at("11:30:00.000", {
            "type": "attachment",
            "attachment": {"type": "queued_command", "prompt": "And then?"},
          }),
          at("11:30:00.070", {"type": "system", "subtype": "stop_hook_summary"}),
          at("11:30:00.080", {"type": "system", "subtype": "turn_duration"}),
          at("11:30:00.090", {"type": "queue-operation", "operation": "enqueue"}),
          at("11:30:00.100", {"type": "pr-link", "prNumber": 12}),
          at("11:30:00.110", {
            "type": "attachment",
            "attachment": {"type": "prompt_snapshot"},
          }),
        ],
      );

      final newest = api.readTailRecords(transcriptPath: path, sessionId: _sessionA).single;

      expect(newest.attachment?.type, "queued_command");
      expect(newest.timestamp, DateTime.utc(2026, 8, 4, 11, 30));
    });

    test("dates the root by its own newest turn, not a later sidechain or foreign record", () {
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [
          _userRecord(_sessionA),
          {"type": "assistant", "sessionId": _sessionA, "timestamp": "2026-08-04T11:30:00.000Z"},
          {"type": "assistant", "sessionId": _sessionA, "isSidechain": true, "timestamp": "2026-08-04T12:00:00.000Z"},
          {"type": "assistant", "sessionId": _sessionB, "timestamp": "2026-08-04T12:30:00.000Z"},
        ],
      );

      expect(
        api.readTailRecords(transcriptPath: path, sessionId: _sessionA).single.timestamp,
        DateTime.utc(2026, 8, 4, 11, 30),
      );
    });

    test("looks further back when the last turn outgrows the tail window", () {
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [
          _userRecord(_sessionA),
          {
            "type": "user",
            "sessionId": _sessionA,
            "timestamp": "2026-08-04T11:30:00.000Z",
            "toolUseResult": {"stdout": "x" * (ClaudeTranscriptApi.tailByteBudget * 2)},
          },
          {"type": "cost-state", "sessionId": _sessionA, "totalCostUSD": 0.1},
        ],
      );

      expect(
        api.readTailRecords(transcriptPath: path, sessionId: _sessionA).single.timestamp,
        DateTime.utc(2026, 8, 4, 11, 30),
      );
    });

    test("warns about a malformed timestamped record inside the tail window", () {
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [
          _userRecord(_sessionA),
          {"type": "cost-state", "sessionId": _sessionA, "totalCostUSD": 0.1},
        ],
      );
      final lines = File(path).readAsLinesSync();
      final corrupt = jsonEncode({"type": "assistant", "timestamp": "2026-08-04T11:30:00.000Z"})
          .replaceFirst("{", "{{");
      File(path).writeAsStringSync("${lines.first}\n$corrupt\n${lines.last}\n");

      late List<ClaudeTranscriptRecordDto> records;
      final output = _captureWarnings(
        () => records = api.readTailRecords(transcriptPath: path, sessionId: _sessionA),
      );

      expect(records.single.timestamp, DateTime.utc(2026, 8, 4, 10));
      expect("skipping malformed transcript record".allMatches(output), hasLength(1));
    });

    test("keeps every complete record when the file ends mid-write", () {
      final path = p.join(claudeHome.path, "projects", "-work-alpha", "$_sessionA.jsonl");
      Directory(p.dirname(path)).createSync(recursive: true);
      final complete = jsonEncode(_userRecord(_sessionA));
      final partial = jsonEncode(_userRecord(_sessionA));
      File(path).writeAsStringSync("$complete\n${partial.substring(0, partial.length ~/ 2)}");

      final output = _captureWarnings(() {
        expect(api.readTranscript(transcriptPath: path), hasLength(1));
      });

      expect(output, isEmpty, reason: "a half-written trailing line is expected, not a fault");
    });

    test("keeps complete records when the final write splits a UTF-8 rune", () {
      final path = p.join(claudeHome.path, "projects", "-work-alpha", "$_sessionA.jsonl");
      Directory(p.dirname(path)).createSync(recursive: true);
      final complete = utf8.encode("${jsonEncode(_userRecord(_sessionA))}\n");
      File(path).writeAsBytesSync([...complete, ...utf8.encode('{"type":"user","message":"'), 0xF0, 0x9F]);

      expect(api.readTranscript(transcriptPath: path), hasLength(1));
    });

    group("reading across its 64 KiB buffer", () {
      const bufferSize = 64 * 1024;

      /// A record of exactly [length] UTF-8 bytes whose JSON ends in a rune.
      String recordOf({required int length}) {
        const head = '{"type":"user","cwd":"';
        const tail = '🧁"}';
        return "$head${"x" * (length - utf8.encode("$head$tail").length)}$tail";
      }

      String write(List<int> bytes) {
        final path = p.join(claudeHome.path, "projects", "-work-alpha", "$_sessionA.jsonl");
        Directory(p.dirname(path)).createSync(recursive: true);
        File(path).writeAsBytesSync(bytes);
        return path;
      }

      test("decodes the same records wherever the border falls", () {
        final next = jsonEncode(_userRecord(_sessionA, cwd: "/work/é"));
        // The border falls on every byte of the rune, the JSON end, the CR LF
        // and the start of the next record.
        for (var length = bufferSize - 4; length <= bufferSize + 8; length++) {
          final first = recordOf(length: length);
          final path = write(utf8.encode("$first\r\n$next"));

          late List<ClaudeTranscriptRecordDto> records;
          final output = _captureWarnings(() => records = api.readTranscript(transcriptPath: path));

          expect(output, isEmpty, reason: "first record of $length bytes");
          expect(records.map((record) => record.cwd), [endsWith("x🧁"), "/work/é"], reason: "$length bytes");
          expect(
            api.readTranscriptEntries(transcriptPath: path).map((entry) => entry.json),
            [jsonDecode(first), jsonDecode(next)],
            reason: "$length bytes",
          );
        }
      });

      test("joins a record longer than several buffers", () {
        final long = recordOf(length: bufferSize * 3 + 17);
        final next = jsonEncode(_userRecord(_sessionA));
        final path = write(utf8.encode("$long\n$next\n"));

        expect(
          api.readTranscriptEntries(transcriptPath: path).map((entry) => entry.json),
          [jsonDecode(long), jsonDecode(next)],
        );
      });

      test("ignores only the real last line when it is half-written", () {
        // The first broken record ends the first buffer, so it is the last line
        // that buffer completes, but not the last of the file.
        final broken = "{${recordOf(length: bufferSize - 2)}";
        final half = utf8.encode(recordOf(length: bufferSize * 2)).sublist(0, bufferSize * 2 - 4);
        final path = write([...utf8.encode("$broken\n${jsonEncode(_userRecord(_sessionA))}\n"), ...half]);

        late List<ClaudeTranscriptRecordDto> records;
        final output = _captureWarnings(() => records = api.readTranscript(transcriptPath: path));

        expect(records.single.cwd, "/work/alpha");
        expect("skipping malformed transcript record".allMatches(output), hasLength(1));
        expect(output, contains("recordIndex=1"));
      });
    });

    test("warns once per malformed interior record without quoting it", () {
      final path = p.join(claudeHome.path, "projects", "-work-alpha", "$_sessionA.jsonl");
      Directory(p.dirname(path)).createSync(recursive: true);
      File(path).writeAsStringSync(
        [
          jsonEncode({"type": "user", "sessionId": _sessionA, "message": "secret-prompt-text"}).replaceFirst("{", "{{"),
          jsonEncode(_userRecord(_sessionA)),
        ].join("\n"),
      );

      final output = _captureWarnings(() {
        expect(api.readTranscript(transcriptPath: path), hasLength(1));
      });

      expect("skipping malformed transcript record".allMatches(output), hasLength(1));
      expect(output, contains("recordIndex=1"));
      expect(output, isNot(contains("secret-prompt-text")));
    });

    test("reports a record shape without leaking values", () {
      final path = p.join(claudeHome.path, "projects", "-work-alpha", "$_sessionA.jsonl");
      Directory(p.dirname(path)).createSync(recursive: true);
      // A JSON array decodes cleanly but is not a record map.
      File(path).writeAsStringSync('["secret-prompt-text"]\n${jsonEncode(_userRecord(_sessionA))}');

      final output = _captureWarnings(() {
        expect(api.readTranscript(transcriptPath: path), hasLength(1));
      });

      expect(output, contains("shape=unparseable-json"));
      expect(output, isNot(contains("secret-prompt-text")));
    });

    test("surfaces a missing transcript read", () {
      final path = p.join(claudeHome.path, "nope.jsonl");

      expect(() => api.readTranscript(transcriptPath: path), throwsA(isA<FileSystemException>()));
      expect(() => api.readHeader(transcriptPath: path), throwsA(isA<FileSystemException>()));
      expect(api.statFile(path: path), isNull);
    });

    test("deletes a transcript and tolerates a repeat delete", () {
      final path = _writeTranscript(
        claudeHome,
        project: "-work-alpha",
        name: "$_sessionA.jsonl",
        records: [_userRecord(_sessionA)],
      );

      api.deleteTranscript(transcriptPath: path);
      expect(File(path).existsSync(), isFalse);
      expect(() => api.deleteTranscript(transcriptPath: path), returnsNormally);
    });
  });
}

const String _sessionA = "11111111-2222-4333-8444-555555555555";
const String _sessionB = "66666666-7777-4888-8999-aaaaaaaaaaaa";

Map<String, Object?> _userRecord(
  String sessionId, {
  String cwd = "/work/alpha",
  bool isSidechain = false,
  String timestamp = "2026-08-04T10:00:00.000Z",
}) => {
  "type": "user",
  "sessionId": sessionId,
  "cwd": cwd,
  "isSidechain": isSidechain,
  "timestamp": timestamp,
};

String _writeTranscript(
  Directory claudeHome, {
  required String project,
  required String name,
  required List<Map<String, Object?>> records,
}) {
  final path = p.join(claudeHome.path, "projects", project, name);
  Directory(p.dirname(path)).createSync(recursive: true);
  File(path).writeAsStringSync("${records.map(jsonEncode).join("\n")}\n");
  return path;
}

String _captureWarnings(void Function() action) {
  final previousLevel = Log.level;
  final stderr = BufferingStdout();
  try {
    Log.level = LogLevel.warning;
    IOOverrides.runZoned(action, stderr: () => stderr);
  } finally {
    Log.level = previousLevel;
  }
  return stderr.text;
}
