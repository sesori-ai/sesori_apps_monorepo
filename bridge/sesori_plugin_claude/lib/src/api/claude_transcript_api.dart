import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show resolveUserHomeDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../foundation/claude_config_directory.dart";
import "models/claude_subagent_meta_dto.dart";
import "models/claude_transcript_record_dto.dart";

/// A file's size and last-modified time; a change in either means the file
/// changed.
typedef ClaudeFileStat = ({int size, DateTime modified});

/// One transcript line: its raw JSON and its decoded record.
typedef ClaudeTranscriptEntry = ({Map<String, dynamic> json, ClaudeTranscriptRecordDto record});

/// Layer-1 filesystem boundary for Claude Code's on-disk transcripts.
///
/// The environment map is injected so tests can pin the root without touching
/// the developer's real `~/.claude`. `HOME` is resolved through
/// [resolveUserHomeDirectory] and is **never overridden** by this package —
/// doing so breaks the CLI's macOS keychain lookup and reports a logged-in user
/// as logged out. `CLAUDE_CONFIG_DIR` is the supported isolation knob.
///
/// Every read is synchronous so the catalog can hoist the whole call tree into
/// `Isolate.run`.
class ClaudeTranscriptApi({required Map<String, String> environment}) {
  final Map<String, String> _environment = Map.unmodifiable(environment);

  /// How many leading lines [readHeader] decodes.
  ///
  /// Everything the catalog needs — working directory, session id, creation
  /// time, and the `ai-title` record — sits in the first few lines. Measured
  /// across 60 real transcripts the title record's line number was at most 50
  /// (median 13), so 64 clears the observed range with margin. A title written
  /// past the bound is still found by [readTailRecords] once the CLI
  /// re-appends it.
  ///
  /// The bound is what makes enumeration affordable: reading these transcripts
  /// in full meant 1,060 MiB across 1,888 files on the machine this was
  /// measured on.
  static const int headerLineBudget = 64;

  /// How many trailing bytes [readTailRecords] scans.
  ///
  /// The CLI keeps re-appending a session's title records as its transcript
  /// grows, so a `/rename` made long after the header still sits near the end.
  /// Across real transcripts of up to 400 MB the newest title record was at
  /// most 31 KB from the end on CLI 2.1.310.
  static const int tailByteBudget = 64 * 1024;

  /// `$CLAUDE_CONFIG_DIR`, else `<home>/.claude`. Null when no home resolves.
  String? get claudeHome => claudeConfigDirectory(environment: _environment);

  String? get projectsDirectory {
    final home = claudeHome;
    return home == null ? null : p.join(home, "projects");
  }

  /// Every `*.jsonl` under `projects/`, including subagent transcripts.
  ///
  /// Filtering those out is the catalog's job, not this layer's: the filename
  /// convention is a catalog concern and this layer reports what is on disk.
  List<String> listTranscriptPaths() {
    final root = projectsDirectory;
    if (root == null) return const [];
    final directory = Directory(root);
    if (!directory.existsSync()) return const [];

    final paths = <String>[];
    for (final entity in directory.listSync(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      if (!entity.path.endsWith(".jsonl")) continue;
      paths.add(entity.path);
    }
    return paths;
  }

  /// The root transcript `projects/<project>/<sessionId>.jsonl`, found with one
  /// stat per project directory rather than a walk of every transcript. Null
  /// when no project holds it.
  String? findRootTranscriptPath({required String sessionId}) {
    final root = projectsDirectory;
    if (root == null) return null;
    final directory = Directory(root);
    if (!directory.existsSync()) return null;
    for (final project in directory.listSync(followLinks: false)) {
      if (project is! Directory) continue;
      final path = p.join(project.path, "$sessionId.jsonl");
      if (FileSystemEntity.isFileSync(path)) return path;
    }
    return null;
  }

  /// Decodes at most [headerLineBudget] leading records.
  List<ClaudeTranscriptRecordDto> readHeader({required String transcriptPath}) {
    final file = File(transcriptPath);
    final lines = _readPrefixLines(file: file, maxLines: headerLineBudget);
    // The budget can cut the last line mid-record, exactly like a transcript
    // still being appended to, so the same suppression applies.
    return _decodeRecords(lines, ignoreMalformedLastLine: true);
  }

  /// How far back from the end [readTailRecords] looks for the newest turn
  /// when [tailByteBudget] holds only part of it, as when the last turn is a
  /// large tool result.
  static const int turnSearchByteBudget = 1024 * 1024;

  /// Decodes the `custom-title` and `ai-title` records within the last
  /// [tailByteBudget] bytes, then [sessionId]'s newest turn.
  ///
  /// The tail is mostly tool output, so other lines are dropped before they
  /// are decoded. The CLI writes compact JSON, which makes the type a plain
  /// substring; the same text inside a prompt is escaped and never matches.
  List<ClaudeTranscriptRecordDto> readTailRecords({required String transcriptPath, required String sessionId}) {
    final tail = _readTailLines(transcriptPath: transcriptPath, budget: tailByteBudget);
    final titles = [
      for (final line in tail.lines)
        if (_titleTypes.any(line.contains)) line,
    ];
    final newestTurn =
        _newestTurn(lines: tail.lines, sessionId: sessionId) ??
        (tail.truncated
            ? _newestTurn(
                lines: _readTailLines(transcriptPath: transcriptPath, budget: turnSearchByteBudget).lines,
                sessionId: sessionId,
              )
            : null);
    return [..._decodeRecords(titles, ignoreMalformedLastLine: true), ?newestTurn];
  }

  static const List<String> _titleTypes = ['"type":"custom-title"', '"type":"ai-title"'];

  /// Decodes the records within the last [tailByteBudget] bytes whose line
  /// contains [text], oldest first. Like [readTailRecords], other lines are
  /// dropped before they are decoded.
  List<ClaudeTranscriptRecordDto> readTailRecordsContaining({required String transcriptPath, required String text}) =>
      _decodeRecords(
        [
          for (final line in _readTailLines(transcriptPath: transcriptPath, budget: tailByteBudget).lines)
            if (line.contains(text)) line,
        ],
        ignoreMalformedLastLine: true,
      );

  /// The whole lines within the last [budget] bytes; [truncated] when the file
  /// is longer.
  ({List<String> lines, bool truncated}) _readTailLines({required String transcriptPath, required int budget}) {
    final handle = File(transcriptPath).openSync();
    final int start;
    final List<int> bytes;
    try {
      final length = handle.lengthSync();
      // One byte before the window, so a record starting exactly at the
      // window's edge stays whole.
      start = length > budget ? length - budget - 1 : 0;
      handle.setPositionSync(start);
      bytes = handle.readSync(length - start);
    } finally {
      handle.closeSync();
    }
    final lines = const LineSplitter().convert(const Utf8Decoder(allowMalformed: true).convert(bytes));
    // The first line is the end of a record before the window, or empty.
    return (lines: start > 0 ? lines.skip(1).toList(growable: false) : lines, truncated: start > 0);
  }

  /// [sessionId]'s last own turn in [lines]: the newest timestamped record the
  /// chat shows that is neither a sub-agent's nor another session's. What the
  /// CLI appends around a turn, such as a `stop_hook_summary`, carries a later
  /// timestamp but must not make an unchanged chat look changed.
  ClaudeTranscriptRecordDto? _newestTurn({required List<String> lines, required String sessionId}) {
    for (var i = lines.length - 1; i >= 0; i--) {
      final line = lines[i];
      if (!line.contains('"timestamp":"')) continue;
      // Only the final line can be a half-written append.
      final record = _decodeRecords([line], ignoreMalformedLastLine: i == lines.length - 1).firstOrNull;
      if (record == null || record.timestamp == null || (record.isSidechain ?? false)) continue;
      if (!_isChatRecord(record)) continue;
      if (record.sessionId == null || record.sessionId == sessionId) return record;
    }
    return null;
  }

  /// Whether [record] is of a type history turns into messages. Every other
  /// type, also one the CLI adds later, is not shown in the chat. A
  /// `compact_boundary` shows only through the `user` summary after it.
  static bool _isChatRecord(ClaudeTranscriptRecordDto record) => switch (record.type) {
    "user" || "assistant" => true,
    "attachment" => record.attachment?.type == "queued_command",
    _ => false,
  };

  /// Decodes every record in a transcript.
  List<ClaudeTranscriptRecordDto> readTranscript({required String transcriptPath}) =>
      _decodeRecords(_readLines(transcriptPath: transcriptPath), ignoreMalformedLastLine: true);

  /// Decodes every record in a transcript together with its raw JSON, which
  /// keeps the fields the DTO does not model, for copying records verbatim.
  List<ClaudeTranscriptEntry> readTranscriptEntries({required String transcriptPath}) => _decode(
    _readLines(transcriptPath: transcriptPath),
    ignoreMalformedLastLine: true,
    keep: (json, record) => (json: json, record: record),
  );

  /// The lines of a transcript, read [_readBufferSize] bytes at a time so
  /// neither its bytes, its text nor its list of lines is ever held whole.
  Iterable<String> _readLines({required String transcriptPath}) sync* {
    final lines = <String>[];
    // The converters carry a rune, a CR LF pair or a line split between two
    // reads over to the next one.
    final decoder = const Utf8Decoder(allowMalformed: true).startChunkedConversion(
      const LineSplitter().startChunkedConversion(_LineSink(lines: lines)),
    );
    final buffer = Uint8List(_readBufferSize);
    final handle = File(transcriptPath).openSync();
    try {
      for (var count = handle.readIntoSync(buffer); count > 0; count = handle.readIntoSync(buffer)) {
        decoder.addSlice(buffer, 0, count, false);
        yield* lines;
        lines.clear();
      }
    } finally {
      handle.closeSync();
    }
    decoder.close();
    yield* lines;
  }

  static const int _readBufferSize = 64 * 1024;

  /// Writes a new transcript holding [records], one compact JSON line each.
  ///
  /// The lines go to a sibling file the catalog does not list, which is then
  /// renamed into place, so a scan never sees a partial transcript.
  void writeTranscript({required String transcriptPath, required List<Map<String, dynamic>> records}) {
    final partial = File("$transcriptPath.partial");
    try {
      final sink = partial.openSync(mode: FileMode.write);
      try {
        for (final record in records) {
          sink.writeStringSync("${jsonEncode(record)}\n");
        }
        sink.flushSync();
      } finally {
        sink.closeSync();
      }
      partial.renameSync(transcriptPath);
    } finally {
      if (partial.existsSync()) partial.deleteSync();
    }
  }

  /// Size and last-modified time, which for an append-only transcript is the
  /// session's last activity. Null when the file is gone.
  ClaudeFileStat? statFile({required String path}) {
    final stat = FileStat.statSync(path);
    if (stat.type == FileSystemEntityType.notFound) return null;
    return (size: stat.size, modified: stat.modified.toUtc());
  }

  void deleteTranscript({required String transcriptPath}) {
    final file = File(transcriptPath);
    if (!file.existsSync()) return;
    file.deleteSync();
  }

  /// Removes a directory tree, e.g. a root session's `<session-id>/` folder
  /// holding its `subagents/`. A missing directory is not an error.
  void deleteDirectory({required String directoryPath}) {
    final directory = Directory(directoryPath);
    if (!directory.existsSync()) return;
    directory.deleteSync(recursive: true);
  }

  /// The `<stem>.meta.json` beside a sub-agent transcript, or null when there
  /// is none. Read and decode failures throw; what a missing or broken meta
  /// *means* is the catalog's decision.
  ClaudeSubagentMetaDto? readSubagentMeta({required String transcriptPath}) {
    final file = File(subagentMetaPath(transcriptPath: transcriptPath));
    if (!file.existsSync()) return null;
    return ClaudeSubagentMetaDto.fromJson(jsonDecodeMap(file.readAsStringSync()));
  }

  static String subagentMetaPath({required String transcriptPath}) =>
      "${transcriptPath.substring(0, transcriptPath.length - ".jsonl".length)}.meta.json";

  /// Reads whole lines until [maxLines] newlines have been seen, so a bounded
  /// header read of a 17 MiB transcript touches only its first few kilobytes.
  List<String> _readPrefixLines({required File file, required int maxLines}) {
    final bytes = <int>[];
    final handle = file.openSync();
    try {
      var lineCount = 0;
      while (lineCount < maxLines) {
        final chunk = handle.readSync(8192);
        if (chunk.isEmpty) break;
        for (final byte in chunk) {
          bytes.add(byte);
          if (byte == 0x0A) {
            lineCount += 1;
            if (lineCount == maxLines) break;
          }
        }
      }
    } finally {
      handle.closeSync();
    }
    // A bounded read can split a multi-byte rune, and a transcript can hold any
    // UTF-8 the user typed, so decoding must not throw on the boundary.
    return const LineSplitter().convert(const Utf8Decoder(allowMalformed: true).convert(bytes));
  }

  List<ClaudeTranscriptRecordDto> _decodeRecords(
    Iterable<String> lines, {
    required bool ignoreMalformedLastLine,
  }) => _decode(lines, ignoreMalformedLastLine: ignoreMalformedLastLine, keep: (json, record) => record);

  /// Decodes each line and keeps what [keep] returns, so a caller that needs
  /// only the records does not hold every raw map until the list is built.
  List<T> _decode<T>(
    Iterable<String> lines, {
    required bool ignoreMalformedLastLine,
    required T Function(Map<String, dynamic> json, ClaudeTranscriptRecordDto record) keep,
  }) {
    final entries = <T>[];
    final iterator = lines.iterator;
    var hasLine = iterator.moveNext();
    for (var recordIndex = 1; hasLine; recordIndex++) {
      final line = iterator.current;
      hasLine = iterator.moveNext();
      if (line.trim().isEmpty) continue;
      Map<String, dynamic>? json;
      try {
        json = jsonDecodeMap(line);
        entries.add(keep(json, ClaudeTranscriptRecordDto.fromJson(json)));
      } on Object catch (error) {
        // The CLI appends to a live transcript, so a half-written final line is
        // expected rather than a fault, and is not warned about.
        if (ignoreMalformedLastLine && !hasLine) continue;
        Log.w(
          "[claude] skipping malformed transcript record "
          "(recordIndex=$recordIndex, ${_shapeForLog(json)}, error=${_decodeErrorForLog(error)})",
        );
      }
    }
    return entries;
  }
}

/// Collects the lines a chunked [LineSplitter] completes.
final class _LineSink({required final List<String> _lines}) implements Sink<String> {
  @override
  void add(String line) => _lines.add(line);

  @override
  void close() {}
}

/// Describes a record without quoting it.
///
/// Transcript records hold prompts, file contents, and tool output — all user
/// data with no debugging value here. Only `type` is reported, and only when it
/// is a plain identifier, because it is a closed protocol vocabulary rather
/// than user input. Everything else is reduced to a key count.
String _shapeForLog(Map<String, dynamic>? json) {
  if (json == null) return "shape=unparseable-json";
  final type = json["type"];
  final safeType = type is String && _typePattern.hasMatch(type) ? type : "<redacted>";
  return "type=$safeType, keys=${json.length}";
}

final RegExp _typePattern = RegExp(r"^[a-zA-Z0-9_-]{1,40}$");

/// Strips the offending text out of decode failures.
///
/// A [FormatException] echoes the source it failed on, which for a transcript
/// is user data, so only its offset survives.
String _decodeErrorForLog(Object error) {
  if (error is FormatException) return "FormatException(offset=${error.offset ?? "unknown"})";
  if (error is TypeError) return "TypeError";
  return error.runtimeType.toString();
}
