import "dart:convert" show utf8;
import "dart:io";
import "dart:isolate";
import "dart:typed_data" show BytesBuilder;

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show resolveUserHomeDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PathAccessGuard;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "models/pi_session_history_dto.dart";
import "models/pi_session_metadata_dto.dart";
import "pi_launch_spec.dart";

/// Where a session directory setting came from, in Pi's precedence order.
enum PiSessionDirectorySource() {
  /// `$PI_CODING_AGENT_SESSION_DIR`, which wins over every settings file.
  environment,

  /// The agent directory's `settings.json`; a project's own
  /// `.pi/settings.json` overrides it.
  globalSettings;

  /// Whether a project's own `sessionDir` still moves that project's sessions.
  bool get projectSettingsOverride => switch (this) {
    environment => false,
    globalSettings => true,
  };
}

/// Where Pi keeps sessions outside any project's own settings, and what
/// decided it. [path] is the store to scan.
sealed class const PiSessionsRoot({required final String path});

/// No session directory is configured: Pi's default tree, one folder per
/// project named after its path. A project's own `sessionDir` overrides it.
final class const PiDefaultSessionsRoot({required super.path}) extends PiSessionsRoot;

/// An absolute session directory from [source], holding every project's
/// session files directly; each file's header names its project.
final class const PiFlatSessionsRoot({
  required super.path,
  required final PiSessionDirectorySource source,
}) extends PiSessionsRoot;

/// A relative session directory from [source]. Pi resolves it against the
/// folder it runs in, so new sessions land in [relativeDirectory] inside
/// each project, flat. [path] stays Pi's default tree, which still holds
/// whatever Pi wrote there before.
final class const PiProjectRelativeSessionsRoot({
  required super.path,
  required final String relativeDirectory,
  required final PiSessionDirectorySource source,
}) extends PiSessionsRoot;

final class const PiSessionMetadata({
  required final String id,
  required final String cwd,
  required final String? parentId,
  required final String? title,
  required final DateTime? createdAt,
  required final DateTime updatedAt,
});

final class const PiResolvedSession({
  required final PiSessionMetadata metadata,
  required final String path,
});

/// A file's size and modification time. A changed stamp means the file is
/// read again.
typedef PiFileStamp = ({int size, DateTime modified});

/// What a scan needs about a file it already read: its stamp, and its parent
/// path, so a parent outside the scanned roots is still found.
typedef PiKnownSessionFile = ({PiFileStamp stamp, String? parentPath});

/// One session file's metadata. [parentPath] is the parent's resolved file.
final class const PiSessionFile({
  required final String path,
  required final String id,
  required final String cwd,
  required final String? parentPath,
  required final String? title,
  required final DateTime? createdAt,
  required final DateTime updatedAt,
});

/// One candidate file as of [stamp]; [session] is null when the file is not a
/// readable Pi session.
final class const PiScannedSessionFile({required final PiFileStamp stamp, required final PiSessionFile? session});

final class const PiSessionFileScan({
  /// Every candidate file under the scanned roots that still exists.
  required final Set<String> present,

  /// The new or changed candidates.
  required final Map<String, PiScannedSessionFile> parsed,

  /// Parents outside the scanned roots, read header-only on every scan.
  required final List<PiSessionFile> externalParents,
});

final class const PiPendingNewSession({
  required final String id,
  required final String cwd,
  required final String? parentSessionPath,
});

final class const PiInvalidPendingNewSessionException({
  required final String sessionId,
  required final Object cause,
}) implements Exception {
  @override
  String toString() => "Invalid pending Pi session marker";
}

final class const PiInvalidSessionHistoryException({
  required final String path,
  required final Object cause,
}) implements Exception {
  @override
  String toString() => "Invalid Pi session history";
}

final class const PiSessionStorageConflictException({
  required final String sessionId,
  required final String firstPath,
  required final String secondPath,
}) implements Exception {
  @override
  String toString() => "More than one Pi session file declares session id $sessionId: '$firstPath' and '$secondPath'";
}

class PiSessionStorageApi({required Map<String, String> environment}) {
  static const int metadataRecordByteLimit = 1024 * 1024;
  static const int metadataDiscriminatorByteLimit = 256;
  static const int settingsByteLimit = 1024 * 1024;
  static const int externalParentLimit = 256;
  static const int externalParentHeaderByteLimit = 1024 * 1024;
  static const int diagnosticFailureLimit = 32;

  final Map<String, String> _environment = Map.unmodifiable(environment);

  /// Where Pi keeps sessions outside any project's own settings:
  /// `$PI_CODING_AGENT_SESSION_DIR` when set, else the `sessionDir` of the
  /// agent directory's `settings.json`, else the agent directory's
  /// `sessions`. Null when no home directory resolves.
  PiSessionsRoot? get sessionsRoot {
    final home = resolveUserHomeDirectory(environment: _environment);
    final agentDirectory = _resolveAgentDirectory(environment: _environment, home: home, baseDirectory: null);
    final defaultTree = agentDirectory == null ? null : _absolute(p.join(agentDirectory, "sessions"));
    final environmentValue = _pathValue(_environment["PI_CODING_AGENT_SESSION_DIR"]);
    final (String, PiSessionDirectorySource)? configured;
    if (environmentValue != null) {
      configured = (environmentValue, PiSessionDirectorySource.environment);
    } else if (agentDirectory != null) {
      final diagnostics = _PiScanDiagnostics();
      final settings = _readSettings(path: p.join(agentDirectory, "settings.json"), diagnostics: diagnostics);
      _logDiagnostics(diagnostics);
      final settingsValue = switch (settings) {
        _PiSettingsConfigured(:final sessionDirectory) => _pathValue(sessionDirectory),
        _PiSettingsAbsent() => null,
      };
      configured = settingsValue == null ? null : (settingsValue, PiSessionDirectorySource.globalSettings);
    } else {
      configured = null;
    }
    switch (configured) {
      case null:
        return defaultTree == null ? null : PiDefaultSessionsRoot(path: defaultTree);
      case (final value, final source):
        final absolute = _resolvePath(value: value, home: home, baseDirectory: null);
        if (absolute != null) return PiFlatSessionsRoot(path: absolute, source: source);
        if (defaultTree == null) return null;
        return PiProjectRelativeSessionsRoot(path: defaultTree, relativeDirectory: value, source: source);
    }
  }

  /// Lists and stats every session file in an isolate that reads only the
  /// files whose stamp differs from [known].
  ///
  /// The isolate asks [pathAccess] right before it reads a settings file,
  /// lists a session folder or reads a parent session outside them, and skips
  /// what it refuses: on macOS such a read in a folder the user has not let
  /// the app into raises a privacy prompt.
  Future<PiSessionFileScan> scanSessionFiles({
    required Set<String> knownDirectories,
    required Map<String, PiKnownSessionFile> known,
    required PathAccessGuard pathAccess,
  }) async {
    final requests = ReceivePort();
    final answers = requests.listen((message) async {
      if (message case (final String path, final SendPort reply)) {
        try {
          reply.send(await pathAccess.mayRead(path: path));
        } on Object catch (error, stackTrace) {
          // The isolate waits for an answer, so a failed check still gets one.
          Log.e("[pi] could not check access to $path; skipping it", error, stackTrace);
          reply.send(false);
        }
      }
    });
    try {
      final result = await _scanInIsolate(
        environment: _environment,
        knownDirectories: Set<String>.of(knownDirectories),
        known: known,
        access: requests.sendPort,
      );
      _logDiagnostics(result.diagnostics);
      return result.scan;
    } finally {
      await answers.cancel();
      requests.close();
    }
  }

  /// Links session files into sessions, newest first: a parent path becomes
  /// the parent's id when that file is a session.
  ///
  /// Throws [PiSessionStorageConflictException] when two files declare one
  /// session id.
  List<PiResolvedSession> linkSessionFiles({required Iterable<PiSessionFile> files}) {
    final byPath = {for (final file in files) file.path: file};
    final pathsById = <String, String>{};
    for (final file in byPath.values) {
      final previous = pathsById[file.id];
      if (previous != null && previous != file.path) {
        throw PiSessionStorageConflictException(sessionId: file.id, firstPath: previous, secondPath: file.path);
      }
      pathsById[file.id] = file.path;
    }
    final sessions = [
      for (final file in byPath.values)
        PiResolvedSession(
          metadata: PiSessionMetadata(
            id: file.id,
            cwd: file.cwd,
            parentId: file.parentPath == null ? null : byPath[file.parentPath]?.id,
            title: file.title,
            createdAt: file.createdAt,
            updatedAt: file.updatedAt,
          ),
          path: file.path,
        ),
    ];
    sessions.sort((left, right) {
      final timeOrder = right.metadata.updatedAt.compareTo(left.metadata.updatedAt);
      return timeOrder == 0 ? left.metadata.id.compareTo(right.metadata.id) : timeOrder;
    });
    return sessions;
  }

  /// Deletes one session file; a file that is already gone is not an error.
  void deleteSessionFile({required String path}) {
    final file = File(path);
    try {
      file.deleteSync();
    } on FileSystemException {
      if (file.existsSync()) rethrow;
    }
  }

  /// The modification time of [sessionId]'s file in the directory Pi stores
  /// [directory]'s sessions in.
  ///
  /// Lists that one directory instead of scanning every session root, and
  /// resolves only the matching entry. Pi names every session file
  /// `<timestamp>_<id>.jsonl`. Null when no file there is named for the
  /// session.
  DateTime? readSessionModified({required String sessionId, required String directory}) {
    if (!isValidPiSessionId(sessionId: sessionId)) return null;
    final resolved = _resolveEffectiveSessionDirectory(environment: _environment, directory: directory);
    _logDiagnostics(resolved.diagnostics);
    final root = resolved.path;
    if (root == null) return null;
    final diagnostics = _PiScanDiagnostics();
    try {
      final directoryEntity = Directory(root);
      if (!directoryEntity.existsSync()) return null;
      for (final entity in directoryEntity.listSync(followLinks: false)) {
        if (!p.basename(entity.path).endsWith("_$sessionId.jsonl")) continue;
        final path = _resolveExistingFilePath(
          path: _absolute(entity.path),
          operation: "resolve Pi session file",
          diagnostics: diagnostics,
        );
        return path == null ? null : _statFile(path: path, diagnostics: diagnostics)?.modified.toUtc();
      }
      return null;
    } on Object catch (error, stackTrace) {
      diagnostics.recordStorageFailure(
        operation: "list Pi session files",
        path: root,
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    } finally {
      _logDiagnostics(diagnostics);
    }
  }

  Future<void> writePendingNewSession({
    required String sessionId,
    required String cwd,
    required String? parentSessionPath,
  }) async {
    if (!isValidPiSessionId(sessionId: sessionId)) {
      throw ArgumentError.value(sessionId, "sessionId", "must be a valid Pi session ID");
    }
    if (cwd.contains("\n") || cwd.contains("\r")) {
      throw ArgumentError.value(cwd, "cwd", "must not contain CR or LF");
    }
    if ((parentSessionPath?.contains("\n") ?? false) || (parentSessionPath?.contains("\r") ?? false)) {
      throw ArgumentError.value(parentSessionPath, "parentSessionPath", "must not contain CR or LF");
    }
    final normalizedCwd = _absolute(cwd);
    final normalizedParent = parentSessionPath == null ? null : _absolute(parentSessionPath);
    final marker = _pendingMarkerPath(environment: _environment, sessionId: sessionId, cwd: normalizedCwd);
    _logDiagnostics(marker.diagnostics);
    await Isolate.run(
      () => _writePendingMarker(path: marker.path, cwd: normalizedCwd, parentSessionPath: normalizedParent),
    );
  }

  Future<PiPendingNewSession?> readPendingNewSession({
    required String sessionId,
    required Set<String> knownDirectories,
  }) async {
    if (!isValidPiSessionId(sessionId: sessionId)) return null;
    final environment = _environment;
    final directories = Set<String>.of(knownDirectories);
    final result = await Isolate.run(
      () => _readPendingMarker(environment: environment, sessionId: sessionId, knownDirectories: directories),
    );
    result.diagnostics.forEach(_logDiagnostics);
    switch (result.marker) {
      case _PiPendingMarkerAbsent():
        return null;
      case _PiPendingMarkerFound(:final cwd, :final parentSessionPath):
        return PiPendingNewSession(id: sessionId, cwd: cwd, parentSessionPath: parentSessionPath);
      case _PiPendingMarkerInvalid(:final path, :final error, :final stackTrace):
        Log.w("[pi] invalid pending session marker session_id=$sessionId path=$path", error, stackTrace);
        Error.throwWithStackTrace(
          PiInvalidPendingNewSessionException(sessionId: sessionId, cause: error),
          stackTrace,
        );
    }
  }

  Future<void> clearPendingNewSession({required String sessionId, required Set<String> knownDirectories}) async {
    if (!isValidPiSessionId(sessionId: sessionId)) return;
    final environment = _environment;
    final directories = Set<String>.of(knownDirectories);
    final cleared = await Isolate.run(
      () => _clearPendingMarkers(environment: environment, sessionId: sessionId, knownDirectories: directories),
    );
    cleared.diagnostics.forEach(_logDiagnostics);
    for (final path in cleared.alreadyRemoved) {
      Log.d("[pi] pending marker $path was already cleared by an overlapping turn end");
    }
  }

  Future<PiSessionEntriesDto> _readSessionHistory({required String path}) async {
    final result = await Isolate.run(() => _readPiSessionHistory(path: path));
    if (result.malformedLineCount > 0) {
      Log.w(
        "[pi] skipped ${result.malformedLineCount} malformed session history record(s) at '${result.path}'",
        result.firstMalformedRecordError,
        result.firstMalformedRecordStack,
      );
    }
    switch (result) {
      case _PiHistoryReadSuccess(:final history):
        return history;
      case _PiHistoryReadFailure(:final error, :final stackTrace):
        Error.throwWithStackTrace(error, stackTrace);
    }
  }

  void _logDiagnostics(_PiScanDiagnostics diagnostics) {
    for (final failure in diagnostics.malformedMetadataFailures) {
      final validationReason = switch (failure.error) {
        _PiInvalidSessionHeaderException(:final reason) => ": $reason",
        _ => "",
      };
      Log.w(
        "[pi] skipped malformed session metadata$validationReason at '${failure.path}'",
        _PiMetadataParseException(cause: failure.error),
        failure.stackTrace,
      );
    }
    final unreportedMalformedMetadata =
        diagnostics.malformedMetadataRecords - diagnostics.malformedMetadataFailures.length;
    if (unreportedMalformedMetadata > 0) {
      Log.w("[pi] skipped $unreportedMalformedMetadata additional malformed session metadata record(s)");
    }
    for (final path in diagnostics.oversizedMetadataPaths) {
      Log.w("[pi] skipped oversized session metadata record at '$path'");
    }
    final unreportedOversizedMetadata =
        diagnostics.oversizedMetadataRecords - diagnostics.oversizedMetadataPaths.length;
    if (unreportedOversizedMetadata > 0) {
      Log.w("[pi] skipped $unreportedOversizedMetadata additional oversized session metadata record(s)");
    }
    for (final failure in diagnostics.storageFailures) {
      Log.w(
        "[pi] failed to ${failure.operation} at '${failure.path}'; continuing",
        failure.error,
        failure.stackTrace,
      );
    }
    final unreportedFailures = diagnostics.unreadableStorageEntries - diagnostics.storageFailures.length;
    if (unreportedFailures > 0) {
      Log.w("[pi] skipped $unreportedFailures additional unreadable session storage entry/entries");
    }
    for (final failure in diagnostics.malformedSettingsFailures) {
      Log.w(
        "[pi] ignored malformed session settings at '${failure.path}'",
        _PiSettingsParseException(cause: failure.error),
        failure.stackTrace,
      );
    }
    final unreportedMalformedSettings =
        diagnostics.malformedSettingsFiles - diagnostics.malformedSettingsFailures.length;
    if (unreportedMalformedSettings > 0) {
      Log.w("[pi] ignored $unreportedMalformedSettings additional malformed session settings file(s)");
    }
    for (final path in diagnostics.oversizedSettingsPaths) {
      Log.w("[pi] ignored oversized session settings at '$path'");
    }
    final unreportedOversizedSettings = diagnostics.oversizedSettingsFiles - diagnostics.oversizedSettingsPaths.length;
    if (unreportedOversizedSettings > 0) {
      Log.w("[pi] ignored $unreportedOversizedSettings additional oversized session settings file(s)");
    }
    if (diagnostics.externalParentLimitReached) {
      Log.w("[pi] stopped resolving external session parents at metadata scan bound");
    }
    if (diagnostics.oversizedExternalParentHeaders > 0) {
      Log.w(
        "[pi] skipped ${diagnostics.oversizedExternalParentHeaders} external parent session header(s) "
        "beyond the byte scan bound",
      );
    }
  }
}

class PiSessionHistoryStorageApi({required final PiSessionStorageApi storageApi}) {
  static const int historyRecordByteLimit = 72 * 1024 * 1024;

  Future<PiSessionEntriesDto> readSessionHistory({required String path}) => storageApi._readSessionHistory(path: path);
}

({String path, _PiScanDiagnostics diagnostics}) _pendingMarkerPath({
  required Map<String, String> environment,
  required String sessionId,
  required String cwd,
}) {
  final result = _resolveEffectiveSessionDirectory(environment: environment, directory: cwd);
  final root = result.path;
  if (root == null) throw StateError("Pi session directory could not be resolved");
  return (path: p.join(root, ".sesori-pending", "$sessionId.pending"), diagnostics: result.diagnostics);
}

void _writePendingMarker({required String path, required String cwd, required String? parentSessionPath}) {
  final directory = Directory(p.dirname(path));
  directory.createSync(recursive: true);
  final temporary = File("$path.tmp");
  try {
    temporary.writeAsStringSync("$cwd\n${parentSessionPath == null ? "" : "$parentSessionPath\n"}", flush: true);
    temporary.renameSync(path);
  } finally {
    if (temporary.existsSync()) temporary.deleteSync();
  }
}

({_PiPendingMarkerResult marker, List<_PiScanDiagnostics> diagnostics}) _readPendingMarker({
  required Map<String, String> environment,
  required String sessionId,
  required Set<String> knownDirectories,
}) {
  ({String cwd, String? parentSessionPath})? found;
  final markers = _pendingMarkerPaths(
    environment: environment,
    sessionId: sessionId,
    knownDirectories: knownDirectories,
  );
  for (final markerPath in markers.paths) {
    final file = File(markerPath);
    if (!file.existsSync()) continue;
    try {
      final bytes = file.openSync(mode: FileMode.read)..setPositionSync(0);
      late final List<int> content;
      try {
        content = bytes.readSync(16 * 1024 + 1);
      } finally {
        bytes.closeSync();
      }
      if (content.length > 16 * 1024) throw const FormatException("Pending marker exceeds byte limit");
      final lines = utf8.decode(content, allowMalformed: false).split("\n");
      if (lines.isNotEmpty && lines.last.isEmpty) lines.removeLast();
      if (lines.isEmpty || lines.length > 2 || lines.any((line) => line.contains("\r"))) {
        throw const FormatException("Pending marker is invalid");
      }
      final cwd = lines.first;
      if (cwd.isEmpty || !p.isAbsolute(cwd)) throw const FormatException("Pending marker cwd is invalid");
      final parent = lines.length == 2 ? lines.last : null;
      if (parent != null && (parent.isEmpty || !p.isAbsolute(parent))) {
        throw const FormatException("Pending marker parent is invalid");
      }
      final normalized = (cwd: _absolute(cwd), parentSessionPath: parent == null ? null : _absolute(parent));
      if (found != null && found != normalized) throw const FormatException("Conflicting pending markers");
      found = normalized;
    } on Object catch (error, stackTrace) {
      return (
        marker: _PiPendingMarkerInvalid(path: markerPath, error: error, stackTrace: stackTrace),
        diagnostics: markers.diagnostics,
      );
    }
  }
  return (
    marker: found == null
        ? const _PiPendingMarkerAbsent()
        : _PiPendingMarkerFound(cwd: found.cwd, parentSessionPath: found.parentSessionPath),
    diagnostics: markers.diagnostics,
  );
}

/// Also returns the markers another clear removed while this one ran.
({List<_PiScanDiagnostics> diagnostics, List<String> alreadyRemoved}) _clearPendingMarkers({
  required Map<String, String> environment,
  required String sessionId,
  required Set<String> knownDirectories,
}) {
  final markers = _pendingMarkerPaths(
    environment: environment,
    sessionId: sessionId,
    knownDirectories: knownDirectories,
  );
  final alreadyRemoved = <String>[];
  for (final markerPath in markers.paths) {
    final file = File(markerPath);
    if (!file.existsSync()) continue;
    try {
      file.deleteSync();
    } on PathNotFoundException {
      // Each turn that ends before the bridge sees the session persisted
      // clears the marker, so a turn ending close behind another can find it
      // gone between the check and the delete.
      alreadyRemoved.add(markerPath);
    }
  }
  return (diagnostics: markers.diagnostics, alreadyRemoved: alreadyRemoved);
}

({Set<String> paths, List<_PiScanDiagnostics> diagnostics}) _pendingMarkerPaths({
  required Map<String, String> environment,
  required String sessionId,
  required Set<String> knownDirectories,
}) {
  final paths = <String>{};
  final diagnostics = <_PiScanDiagnostics>[];
  for (final directory in knownDirectories) {
    final marker = _pendingMarkerPath(environment: environment, sessionId: sessionId, cwd: directory);
    paths.add(marker.path);
    diagnostics.add(marker.diagnostics);
  }
  return (paths: paths, diagnostics: diagnostics);
}

/// How a session file identifies its entries, read from its header.
enum _PiHistoryEntryIds() {
  /// Version 1 files predate entry ids, so entries get ids chained in file order.
  synthesized,
  persisted;

  /// Throws when the file's first record is not a session header with an id.
  static _PiHistoryEntryIds fromHeader({required PiSessionMetadataDto header}) => switch (header) {
    PiSessionHeaderDto(id: String(), :final int version) when version >= 2 => persisted,
    PiSessionHeaderDto(id: String()) => synthesized,
    PiSessionHeaderDto() || PiSessionInfoDto() => throw const FormatException("Expected session header"),
  };
}

/// The role older session files use for what RPC history reports as `custom`.
const String _hookMessageRole = "hookMessage";
const String _customMessageRole = "custom";

/// Decodes a session file entry into the same DTO that RPC `get_entries` returns,
/// or null for an id-less entry in a file whose entries carry ids.
PiSessionEntryDto? _decodeHistoryEntry({
  required Map<String, dynamic> json,
  required _PiHistoryEntryIds ids,
  required PiSessionEntryDto? previous,
  required int position,
}) {
  final withIds = switch (ids) {
    _PiHistoryEntryIds.synthesized => {...json, "id": "sesori-v1-$position", "parentId": previous?.id},
    _PiHistoryEntryIds.persisted => json,
  };
  if (withIds["id"] == null) return null;
  return PiSessionEntryDto.fromJson(switch (withIds["message"]) {
    final Map<String, dynamic> message when message["role"] == _hookMessageRole => {
      ...withIds,
      "message": {...message, "role": _customMessageRole},
    },
    _ => withIds,
  });
}

_PiHistoryReadResult _readPiSessionHistory({required String path}) {
  var resolvedPath = _absolute(path);
  final entries = <PiSessionEntryDto>[];
  _PiHistoryEntryIds? ids;
  Object? firstFailure;
  StackTrace? firstFailureStack;
  Object? fatalFailure;
  StackTrace? fatalFailureStack;
  var invalidFirstParsedRecord = false;
  var malformedLineCount = 0;
  RandomAccessFile? handle;
  try {
    resolvedPath = _absolute(File(path).resolveSymbolicLinksSync());
    final file = File(resolvedPath);
    handle = file.openSync();
    final decoder = _PiHistoryByteSink(
      maxRecordBytes: PiSessionHistoryStorageApi.historyRecordByteLimit,
      onLine: (line, {required isFinal}) {
        if (line.trim().isEmpty) return;
        try {
          final json = jsonDecodeMap(line);
          final headerIds = ids;
          if (headerIds == null) {
            if (invalidFirstParsedRecord) return;
            try {
              ids = _PiHistoryEntryIds.fromHeader(header: PiSessionMetadataDto.fromJson(json));
            } on Object {
              invalidFirstParsedRecord = true;
              rethrow;
            }
            return;
          }
          final entry = _decodeHistoryEntry(
            json: json,
            ids: headerIds,
            previous: entries.lastOrNull,
            position: entries.length + 1,
          );
          if (entry != null) entries.add(entry);
        } on Object catch (error, stackTrace) {
          firstFailure ??= error;
          firstFailureStack ??= stackTrace;
          if (!isFinal) malformedLineCount += 1;
        }
      },
    );
    while (true) {
      final bytes = handle.readSync(8192);
      if (bytes.isEmpty) break;
      decoder.add(bytes);
    }
    decoder.close();
  } on Object catch (error, stackTrace) {
    fatalFailure = error;
    fatalFailureStack = stackTrace;
  } finally {
    handle?.closeSync();
  }

  if (ids == null || fatalFailure != null) {
    final cause = fatalFailure ?? firstFailure ?? const FormatException("Missing session header");
    return _PiHistoryReadFailure(
      path: resolvedPath,
      error: PiInvalidSessionHistoryException(path: resolvedPath, cause: cause),
      stackTrace: fatalFailureStack ?? firstFailureStack ?? StackTrace.current,
      malformedLineCount: malformedLineCount,
      firstMalformedRecordError: switch (firstFailure) {
        final failure? => _PiHistoryRecordParseException(cause: failure),
        null => null,
      },
      firstMalformedRecordStack: firstFailureStack,
    );
  }
  return _PiHistoryReadSuccess(
    path: resolvedPath,
    history: PiSessionEntriesDto(entries: List.unmodifiable(entries), leafId: entries.lastOrNull?.id),
    malformedLineCount: malformedLineCount,
    firstMalformedRecordError: switch (firstFailure) {
      final failure? => _PiHistoryRecordParseException(cause: failure),
      null => null,
    },
    firstMalformedRecordStack: firstFailureStack,
  );
}

/// A function of its own, so the isolate's closure captures only what it can
/// be sent.
Future<({PiSessionFileScan scan, _PiScanDiagnostics diagnostics})> _scanInIsolate({
  required Map<String, String> environment,
  required Set<String> knownDirectories,
  required Map<String, PiKnownSessionFile> known,
  required SendPort access,
}) => Isolate.run(
  () => _scanPiSessionFiles(
    environment: environment,
    knownDirectories: knownDirectories,
    known: known,
    access: _PiReadAccess(ask: access),
  ),
);

/// Asks the main isolate's path-access guard about one path.
final class const _PiReadAccess({required final SendPort _ask}) {
  Future<bool> mayRead({required String path}) async {
    final reply = ReceivePort();
    _ask.send((path, reply.sendPort));
    final answer = await reply.first;
    reply.close();
    return answer == true;
  }
}

Future<({PiSessionFileScan scan, _PiScanDiagnostics diagnostics})> _scanPiSessionFiles({
  required Map<String, String> environment,
  required Set<String> knownDirectories,
  required Map<String, PiKnownSessionFile> known,
  required _PiReadAccess access,
}) async {
  final diagnostics = _PiScanDiagnostics();
  final layout = await _buildStorageLayout(
    environment: environment,
    knownDirectories: knownDirectories,
    access: access,
    diagnostics: diagnostics,
  );
  final candidatePaths = <String>{};
  for (final root in layout.roots) {
    if (!await access.mayRead(path: root.path)) continue;
    switch (root.kind) {
      case _PiScanRootKind.flat:
        candidatePaths.addAll(
          await _listJsonlFiles(directoryPath: root.path, access: access, diagnostics: diagnostics),
        );
      case _PiScanRootKind.defaultTree:
        for (final child in await _listDirectories(
          directoryPath: root.path,
          access: access,
          diagnostics: diagnostics,
        )) {
          candidatePaths.addAll(await _listJsonlFiles(directoryPath: child, access: access, diagnostics: diagnostics));
        }
    }
  }

  final present = <String>{};
  final parsed = <String, PiScannedSessionFile>{};
  final pendingParents = <String>[];
  for (final path in candidatePaths) {
    final stamp = _statFile(path: path, diagnostics: diagnostics);
    if (stamp == null) continue;
    present.add(path);
    final cached = known[path];
    if (cached != null && cached.stamp == stamp) {
      if (cached.parentPath case final parentPath?) pendingParents.add(parentPath);
      continue;
    }
    final session = _readSessionMetadata(path: path, scanSessionInfo: true, diagnostics: diagnostics);
    parsed[path] = PiScannedSessionFile(stamp: stamp, session: session);
    if (session?.parentPath case final parentPath?) pendingParents.add(parentPath);
  }

  final externalParents = <String, PiSessionFile>{};
  var externalParentsRead = 0;
  while (pendingParents.isNotEmpty) {
    final parentPath = pendingParents.removeLast();
    if (present.contains(parentPath) || externalParents.containsKey(parentPath)) continue;
    if (!await access.mayRead(path: parentPath)) continue;
    if (externalParentsRead == PiSessionStorageApi.externalParentLimit) {
      diagnostics.externalParentLimitReached = true;
      break;
    }
    externalParentsRead += 1;
    final parent = _readSessionMetadata(path: parentPath, scanSessionInfo: false, diagnostics: diagnostics);
    if (parent == null) continue;
    externalParents[parent.path] = parent;
    if (parent.parentPath case final ancestorPath?) pendingParents.add(ancestorPath);
  }

  return (
    scan: PiSessionFileScan(
      present: present,
      parsed: parsed,
      externalParents: List.unmodifiable(externalParents.values),
    ),
    diagnostics: diagnostics,
  );
}

PiFileStamp? _statFile({required String path, required _PiScanDiagnostics diagnostics}) {
  try {
    final stat = File(path).statSync();
    // A file deleted since the listing is simply gone.
    if (stat.type == FileSystemEntityType.notFound) return null;
    return (size: stat.size, modified: stat.modified);
  } on Object catch (error, stackTrace) {
    diagnostics.recordStorageFailure(
      operation: "stat Pi session file",
      path: path,
      error: error,
      stackTrace: stackTrace,
    );
    return null;
  }
}

_PiEffectiveDirectoryResult _resolveEffectiveSessionDirectory({
  required Map<String, String> environment,
  required String directory,
}) {
  final diagnostics = _PiScanDiagnostics();
  final home = resolveUserHomeDirectory(environment: environment);
  final cwd = _absolute(directory);
  final environmentSessionDirectory = _pathValue(environment["PI_CODING_AGENT_SESSION_DIR"]);
  if (environmentSessionDirectory != null) {
    return _PiEffectiveDirectoryResult(
      path: _resolvePath(value: environmentSessionDirectory, home: home, baseDirectory: cwd),
      diagnostics: diagnostics,
    );
  }

  final projectSettings = _readSettings(
    path: p.join(cwd, ".pi", "settings.json"),
    diagnostics: diagnostics,
  );
  if (projectSettings case _PiSettingsConfigured(:final sessionDirectory)) {
    final configuredPath = _pathValue(sessionDirectory);
    if (configuredPath != null) {
      return _PiEffectiveDirectoryResult(
        path: _resolvePath(value: configuredPath, home: home, baseDirectory: cwd),
        diagnostics: diagnostics,
      );
    }
  }
  final agentDirectory = _resolveAgentDirectory(
    environment: environment,
    home: home,
    baseDirectory: cwd,
  );
  if (agentDirectory == null) {
    return _PiEffectiveDirectoryResult(path: null, diagnostics: diagnostics);
  }
  final globalSettings = _readSettings(
    path: p.join(agentDirectory, "settings.json"),
    diagnostics: diagnostics,
  );
  final configured = switch (projectSettings) {
    _PiSettingsConfigured(:final sessionDirectory) => sessionDirectory,
    _PiSettingsAbsent() => switch (globalSettings) {
      _PiSettingsConfigured(:final sessionDirectory) => sessionDirectory,
      _PiSettingsAbsent() => null,
    },
  };
  final configuredPath = _pathValue(configured);
  return _PiEffectiveDirectoryResult(
    path: configuredPath == null
        ? _defaultSessionDirectory(cwd: cwd, agentDirectory: agentDirectory)
        : _resolvePath(value: configuredPath, home: home, baseDirectory: cwd),
    diagnostics: diagnostics,
  );
}

Future<_PiStorageLayout> _buildStorageLayout({
  required Map<String, String> environment,
  required Set<String> knownDirectories,
  required _PiReadAccess access,
  required _PiScanDiagnostics diagnostics,
}) async {
  final home = resolveUserHomeDirectory(environment: environment);
  final bases = knownDirectories.map(_absolute).toSet().toList()..sort();
  final scopes = <_PiAgentScope>[];
  final scopeKeys = <String>{};
  final scopeBases = bases.isEmpty ? const <String?>[null] : bases;
  for (final base in scopeBases) {
    final agentDirectory = _resolveAgentDirectory(
      environment: environment,
      home: home,
      baseDirectory: base,
    );
    if (agentDirectory == null) continue;
    final key = "$agentDirectory\u0000${base ?? ""}";
    if (scopeKeys.add(key)) scopes.add(_PiAgentScope(agentDirectory: agentDirectory, baseDirectory: base));
  }

  final roots = <_PiScanRoot>[];
  final rootKeys = <String>{};
  void addRoot({required String? path, required _PiScanRootKind kind}) {
    if (path == null) return;
    final key = "${kind.name}\u0000$path";
    if (rootKeys.add(key)) roots.add(_PiScanRoot(path: path, kind: kind));
  }

  final environmentSessionDirectory = _pathValue(environment["PI_CODING_AGENT_SESSION_DIR"]);
  if (environmentSessionDirectory != null) {
    if (bases.isEmpty) {
      addRoot(
        path: _resolvePath(value: environmentSessionDirectory, home: home, baseDirectory: null),
        kind: _PiScanRootKind.flat,
      );
    } else {
      for (final base in bases) {
        addRoot(
          path: _resolvePath(value: environmentSessionDirectory, home: home, baseDirectory: base),
          kind: _PiScanRootKind.flat,
        );
      }
    }
  }

  final globalSettingsByPath = <String, _PiSettingsValue>{};
  for (final base in bases) {
    final projectSettingsPath = p.join(base, ".pi", "settings.json");
    if (!await access.mayRead(path: projectSettingsPath)) continue;
    final projectSettings = _readSettings(path: projectSettingsPath, diagnostics: diagnostics);
    if (projectSettings case _PiSettingsConfigured(:final sessionDirectory)) {
      addRoot(
        path: _resolvePath(
          value: _pathValue(sessionDirectory),
          home: home,
          baseDirectory: base,
        ),
        kind: _PiScanRootKind.flat,
      );
    }
  }
  for (final scope in scopes) {
    final settingsPath = p.join(scope.agentDirectory, "settings.json");
    final settings = globalSettingsByPath[settingsPath] ??= await access.mayRead(path: settingsPath)
        ? _readSettings(path: settingsPath, diagnostics: diagnostics)
        : const _PiSettingsAbsent();
    if (settings case _PiSettingsConfigured(:final sessionDirectory)) {
      addRoot(
        path: _resolvePath(
          value: _pathValue(sessionDirectory),
          home: home,
          baseDirectory: scope.baseDirectory,
        ),
        kind: _PiScanRootKind.flat,
      );
    }
  }
  for (final agentDirectory in scopes.map((scope) => scope.agentDirectory).toSet()) {
    addRoot(path: p.join(agentDirectory, "sessions"), kind: _PiScanRootKind.defaultTree);
  }
  for (final scope in scopes) {
    final base = scope.baseDirectory;
    if (base == null) continue;
    addRoot(
      path: _defaultSessionDirectory(cwd: base, agentDirectory: scope.agentDirectory),
      kind: _PiScanRootKind.flat,
    );
  }
  return _PiStorageLayout(roots: List.unmodifiable(roots));
}

PiSessionFile? _readSessionMetadata({
  required String path,
  required bool scanSessionInfo,
  required _PiScanDiagnostics diagnostics,
}) {
  final normalizedPath = _absolute(path);
  final resolvedPath = _resolveExistingFilePath(
    path: normalizedPath,
    operation: "resolve Pi session file",
    diagnostics: diagnostics,
  );
  if (resolvedPath == null) return null;
  final file = File(resolvedPath);
  RandomAccessFile? handle;
  try {
    final updatedAt = file.lastModifiedSync().toUtc();
    handle = file.openSync();
    final scanner = _PiMetadataLineScanner();
    PiSessionHeaderDto? header;
    String? title;
    var invalidBeforeHeader = false;
    var externalHeaderBytesRemaining = PiSessionStorageApi.externalParentHeaderByteLimit;
    var externalHeaderLimitReached = false;

    void consume(_PiScannedLine line, {required bool isFinal}) {
      switch (line) {
        case _PiScannedLineIgnored():
          return;
        case _PiScannedLineNonMetadata():
          if (header == null) invalidBeforeHeader = true;
          return;
        case _PiScannedLineOversizedMetadata():
          diagnostics.recordOversizedMetadata(path: resolvedPath);
          if (header == null) invalidBeforeHeader = true;
          return;
        case _PiScannedLineMetadata(:final bytes):
          final PiSessionMetadataDto record;
          try {
            record = PiSessionMetadataDto.fromJson(jsonDecodeMap(utf8.decode(bytes)));
          } on Object catch (error, stackTrace) {
            if (!isFinal) {
              diagnostics.recordMalformedMetadata(
                path: resolvedPath,
                error: error,
                stackTrace: stackTrace,
              );
            }
            return;
          }
          switch (record) {
            case PiSessionHeaderDto():
              if (header != null || invalidBeforeHeader) return;
              final id = _pathValue(record.id);
              final cwd = _pathValue(record.cwd);
              if (id == null || cwd == null || !p.isAbsolute(cwd)) {
                diagnostics.recordMalformedMetadata(
                  path: resolvedPath,
                  error: _PiInvalidSessionHeaderException(
                    reason: id == null
                        ? "invalid session id"
                        : cwd == null
                        ? "invalid working directory"
                        : "non-absolute working directory",
                  ),
                  stackTrace: StackTrace.current,
                );
                invalidBeforeHeader = true;
                return;
              }
              header = record;
            case PiSessionInfoDto():
              if (header == null) {
                invalidBeforeHeader = true;
                return;
              }
              title = _trimmedNonEmpty(record.name);
          }
      }
    }

    scan:
    while (true) {
      final readLength = scanSessionInfo ? 8192 : (externalHeaderBytesRemaining + 1).clamp(1, 8192);
      final chunk = handle.readSync(readLength);
      if (chunk.isEmpty) break;
      final consumedLength = scanSessionInfo ? chunk.length : chunk.length.clamp(0, externalHeaderBytesRemaining);
      for (var index = 0; index < consumedLength; index += 1) {
        final byte = chunk[index];
        if (byte == 0x0A) {
          consume(scanner.finish(), isFinal: false);
          if (!scanSessionInfo && header != null) break scan;
        } else {
          scanner.add(byte);
        }
      }
      if (!scanSessionInfo) {
        externalHeaderBytesRemaining -= consumedLength;
        if (chunk.length > consumedLength) {
          externalHeaderLimitReached = true;
          break;
        }
      }
    }
    if (externalHeaderLimitReached) {
      diagnostics.oversizedExternalParentHeaders += 1;
      return null;
    }
    if (scanner.hasBytes) consume(scanner.finish(), isFinal: true);
    final parsedHeader = header;
    final id = _pathValue(parsedHeader?.id);
    final cwd = _pathValue(parsedHeader?.cwd);
    if (parsedHeader == null || id == null || cwd == null || !p.isAbsolute(cwd) || invalidBeforeHeader) return null;
    final parentValue = _pathValue(parsedHeader.parentSession);
    return PiSessionFile(
      path: resolvedPath,
      id: id,
      cwd: _absolute(cwd),
      parentPath: parentValue == null || !p.isAbsolute(parentValue)
          ? null
          : _resolveExistingFilePath(
              path: parentValue,
              operation: "resolve Pi parent session file",
              diagnostics: diagnostics,
            ),
      title: title,
      createdAt: parsedHeader.timestamp,
      updatedAt: updatedAt,
    );
  } on Object catch (error, stackTrace) {
    diagnostics.recordStorageFailure(
      operation: "read Pi session metadata",
      path: resolvedPath,
      error: error,
      stackTrace: stackTrace,
    );
    return null;
  } finally {
    try {
      handle?.closeSync();
    } on Object catch (error, stackTrace) {
      diagnostics.recordStorageFailure(
        operation: "close Pi session file",
        path: resolvedPath,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

/// A listed link is followed only when [access] allows its path, as its
/// target may lie in a gated folder.
Future<List<String>> _listJsonlFiles({
  required String directoryPath,
  required _PiReadAccess access,
  required _PiScanDiagnostics diagnostics,
}) async {
  final directory = Directory(directoryPath);
  try {
    if (!directory.existsSync()) return const [];
    final paths = <String>[];
    for (final entity in directory.listSync(followLinks: false)) {
      final path = _absolute(entity.path);
      if (!p.basename(path).endsWith(".jsonl")) continue;
      if (entity is Link && !await access.mayRead(path: path)) continue;
      final resolvedPath = _resolveExistingFilePath(
        path: path,
        operation: "resolve Pi session file",
        diagnostics: diagnostics,
      );
      if (resolvedPath != null) paths.add(resolvedPath);
    }
    paths.sort();
    return paths;
  } on Object catch (error, stackTrace) {
    diagnostics.recordStorageFailure(
      operation: "list Pi session files",
      path: directoryPath,
      error: error,
      stackTrace: stackTrace,
    );
    return const [];
  }
}

Future<List<String>> _listDirectories({
  required String directoryPath,
  required _PiReadAccess access,
  required _PiScanDiagnostics diagnostics,
}) async {
  final directory = Directory(directoryPath);
  try {
    if (!directory.existsSync()) return const [];
    final paths = <String>[];
    for (final entity in directory.listSync(followLinks: false)) {
      final path = _absolute(entity.path);
      if (entity is Link && !await access.mayRead(path: path)) continue;
      if (FileSystemEntity.typeSync(path, followLinks: true) == FileSystemEntityType.directory) paths.add(path);
    }
    paths.sort();
    return paths;
  } on Object catch (error, stackTrace) {
    diagnostics.recordStorageFailure(
      operation: "list Pi session directories",
      path: directoryPath,
      error: error,
      stackTrace: stackTrace,
    );
    return const [];
  }
}

_PiSettingsValue _readSettings({required String path, required _PiScanDiagnostics diagnostics}) {
  final normalizedPath = _absolute(path);
  final file = File(normalizedPath);
  RandomAccessFile? handle;
  late final List<int> bytes;
  try {
    if (!file.existsSync()) return const _PiSettingsAbsent();
    handle = file.openSync();
    bytes = handle.readSync(PiSessionStorageApi.settingsByteLimit + 1);
  } on Object catch (error, stackTrace) {
    diagnostics.recordStorageFailure(
      operation: "read Pi session settings",
      path: normalizedPath,
      error: error,
      stackTrace: stackTrace,
    );
    return const _PiSettingsAbsent();
  } finally {
    try {
      handle?.closeSync();
    } on Object catch (error, stackTrace) {
      diagnostics.recordStorageFailure(
        operation: "close Pi session settings",
        path: normalizedPath,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
  if (bytes.length > PiSessionStorageApi.settingsByteLimit) {
    diagnostics.recordOversizedSettings(path: normalizedPath);
    return const _PiSettingsAbsent();
  }
  try {
    final json = jsonDecodeMap(utf8.decode(bytes));
    final settings = PiSettingsDto.fromJson(json);
    return json.containsKey("sessionDir")
        ? _PiSettingsConfigured(sessionDirectory: settings.sessionDir)
        : const _PiSettingsAbsent();
  } on Object catch (error, stackTrace) {
    diagnostics.recordMalformedSettings(
      path: normalizedPath,
      error: error,
      stackTrace: stackTrace,
    );
    return const _PiSettingsAbsent();
  }
}

String? _resolveExistingFilePath({
  required String path,
  required String operation,
  required _PiScanDiagnostics diagnostics,
}) {
  final normalizedPath = _absolute(path);
  try {
    final type = FileSystemEntity.typeSync(normalizedPath, followLinks: true);
    if (type != FileSystemEntityType.file) {
      if (type != FileSystemEntityType.notFound ||
          FileSystemEntity.typeSync(normalizedPath, followLinks: false) != FileSystemEntityType.link) {
        return null;
      }
    }
    return _absolute(File(normalizedPath).resolveSymbolicLinksSync());
  } on Object catch (error, stackTrace) {
    diagnostics.recordStorageFailure(
      operation: operation,
      path: normalizedPath,
      error: error,
      stackTrace: stackTrace,
    );
    return null;
  }
}

String? _resolveAgentDirectory({
  required Map<String, String> environment,
  required String? home,
  required String? baseDirectory,
}) {
  final explicit = _pathValue(environment["PI_CODING_AGENT_DIR"]);
  if (explicit != null) return _resolvePath(value: explicit, home: home, baseDirectory: baseDirectory);
  return home == null ? null : _absolute(p.join(home, ".pi", "agent"));
}

String _defaultSessionDirectory({required String cwd, required String agentDirectory}) {
  final resolvedCwd = _absolute(cwd);
  final withoutLeadingSeparator = resolvedCwd.startsWith("/") || resolvedCwd.codeUnitAt(0) == 0x5C
      ? resolvedCwd.substring(1)
      : resolvedCwd;
  final safePath = "--${withoutLeadingSeparator.replaceAll(RegExp(r"[/\\:]"), "-")}--";
  return _absolute(p.join(agentDirectory, "sessions", safePath));
}

String? _resolvePath({required String? value, required String? home, required String? baseDirectory}) {
  if (value == null) return null;
  var expanded = value;
  if (expanded == "~") {
    if (home == null) return null;
    expanded = home;
  } else if (expanded.startsWith("~/") ||
      (expanded.length >= 2 && expanded.codeUnitAt(0) == 0x7E && expanded.codeUnitAt(1) == 0x5C)) {
    if (home == null) return null;
    expanded = p.join(home, expanded.substring(2));
  }
  if (p.isAbsolute(expanded)) return _absolute(expanded);
  return baseDirectory == null ? null : _absoluteFrom(value: expanded, baseDirectory: baseDirectory);
}

String _absolute(String value) => p.normalize(p.absolute(value));

String _absoluteFrom({required String value, required String baseDirectory}) =>
    p.normalize(p.join(p.absolute(baseDirectory), value));

String? _pathValue(String? value) => value == null || value.trim().isEmpty ? null : value;

String? _trimmedNonEmpty(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

enum _PiScanRootKind() {
  flat,
  defaultTree,
}

enum _PiLineClassification() {
  pending,
  ignored,
  nonMetadata,
  metadata,
}

final class const _PiScanRoot({required final String path, required final _PiScanRootKind kind});

final class const _PiStorageLayout({required final List<_PiScanRoot> roots});

final class const _PiAgentScope({required final String agentDirectory, required final String? baseDirectory});

sealed class const _PiSettingsValue();

sealed class const _PiPendingMarkerResult();

final class const _PiPendingMarkerAbsent() extends _PiPendingMarkerResult;

final class const _PiPendingMarkerFound({required final String cwd, required final String? parentSessionPath})
    extends _PiPendingMarkerResult;

final class const _PiPendingMarkerInvalid({
  required final String path,
  required final Object error,
  required final StackTrace stackTrace,
}) extends _PiPendingMarkerResult;

final class const _PiSettingsAbsent() extends _PiSettingsValue;

final class const _PiSettingsConfigured({required final String? sessionDirectory}) extends _PiSettingsValue;

sealed class const _PiScannedLine();

final class const _PiScannedLineIgnored() extends _PiScannedLine;

final class const _PiScannedLineNonMetadata() extends _PiScannedLine;

final class const _PiScannedLineMetadata({required final List<int> bytes}) extends _PiScannedLine;

final class const _PiScannedLineOversizedMetadata() extends _PiScannedLine;

sealed class const _PiHistoryReadResult({
  required final String path,
  required final int malformedLineCount,
  required final _PiHistoryRecordParseException? firstMalformedRecordError,
  required final StackTrace? firstMalformedRecordStack,
});

final class const _PiHistoryReadSuccess({
  required super.path,
  required super.malformedLineCount,
  required super.firstMalformedRecordError,
  required super.firstMalformedRecordStack,
  required final PiSessionEntriesDto history,
}) extends _PiHistoryReadResult;

final class const _PiHistoryReadFailure({
  required super.path,
  required super.malformedLineCount,
  required super.firstMalformedRecordError,
  required super.firstMalformedRecordStack,
  required final PiInvalidSessionHistoryException error,
  required final StackTrace stackTrace,
}) extends _PiHistoryReadResult;

final class const _PiHistoryRecordParseException({required final Object cause}) implements Exception {
  @override
  String toString() => "Invalid Pi session history record";
}

final class _PiHistoryByteSink({
  required final int maxRecordBytes,
  required void Function(String line, {required bool isFinal}) onLine,
}) implements Sink<List<int>> {
  final int _maxRecordBytes = maxRecordBytes;
  final void Function(String line, {required bool isFinal}) _onLine = onLine;
  BytesBuilder _pending = BytesBuilder(copy: false);

  @override
  void add(List<int> data) {
    var start = 0;
    while (true) {
      final newline = data.indexOf(0x0A, start);
      if (newline < 0) break;
      _addSegment(data, start: start, end: newline);
      _emit(isFinal: false);
      start = newline + 1;
    }
    _addSegment(data, start: start, end: data.length);
  }

  @override
  void close() {
    if (_pending.length > 0) _emit(isFinal: true);
  }

  void _addSegment(List<int> data, {required int start, required int end}) {
    final segmentLength = end - start;
    if (_pending.length + segmentLength > _maxRecordBytes) {
      throw const _PiHistoryRecordLimitException();
    }
    if (segmentLength > 0) _pending.add(data.sublist(start, end));
  }

  void _emit({required bool isFinal}) {
    final bytes = _pending.takeBytes();
    _pending = BytesBuilder(copy: false);
    _onLine(utf8.decode(bytes, allowMalformed: false), isFinal: isFinal);
  }
}

final class const _PiHistoryRecordLimitException() implements Exception {
  @override
  String toString() => "Pi session history record exceeds byte limit";
}

final class const _PiEffectiveDirectoryResult({
  required final String? path,
  required final _PiScanDiagnostics diagnostics,
});

final class _PiScanDiagnostics() {
  int malformedMetadataRecords = 0;
  int oversizedMetadataRecords = 0;
  int unreadableStorageEntries = 0;
  int malformedSettingsFiles = 0;
  int oversizedSettingsFiles = 0;
  int oversizedExternalParentHeaders = 0;
  bool externalParentLimitReached = false;
  final List<_PiStorageFailure> storageFailures = [];
  final List<_PiStorageFailure> malformedMetadataFailures = [];
  final List<String> oversizedMetadataPaths = [];
  final List<_PiStorageFailure> malformedSettingsFailures = [];
  final List<String> oversizedSettingsPaths = [];

  void recordStorageFailure({
    required String operation,
    required String path,
    required Object error,
    required StackTrace stackTrace,
  }) {
    unreadableStorageEntries += 1;
    if (storageFailures.length >= PiSessionStorageApi.diagnosticFailureLimit) return;
    storageFailures.add(
      _PiStorageFailure(
        operation: operation,
        path: path,
        error: error,
        stackTrace: stackTrace,
      ),
    );
  }

  void recordMalformedSettings({
    required String path,
    required Object error,
    required StackTrace stackTrace,
  }) {
    malformedSettingsFiles += 1;
    if (malformedSettingsFailures.length >= PiSessionStorageApi.diagnosticFailureLimit) return;
    malformedSettingsFailures.add(
      _PiStorageFailure(
        operation: "parse Pi session settings",
        path: path,
        error: error,
        stackTrace: stackTrace,
      ),
    );
  }

  void recordMalformedMetadata({
    required String path,
    required Object error,
    required StackTrace stackTrace,
  }) {
    malformedMetadataRecords += 1;
    if (malformedMetadataFailures.length >= PiSessionStorageApi.diagnosticFailureLimit) return;
    malformedMetadataFailures.add(
      _PiStorageFailure(
        operation: "parse Pi session metadata",
        path: path,
        error: error,
        stackTrace: stackTrace,
      ),
    );
  }

  void recordOversizedMetadata({required String path}) {
    oversizedMetadataRecords += 1;
    if (oversizedMetadataPaths.length < PiSessionStorageApi.diagnosticFailureLimit) {
      oversizedMetadataPaths.add(path);
    }
  }

  void recordOversizedSettings({required String path}) {
    oversizedSettingsFiles += 1;
    if (oversizedSettingsPaths.length < PiSessionStorageApi.diagnosticFailureLimit) {
      oversizedSettingsPaths.add(path);
    }
  }
}

final class const _PiStorageFailure({
  required final String operation,
  required final String path,
  required final Object error,
  required final StackTrace stackTrace,
});

final class const _PiSettingsParseException({required final Object cause}) implements Exception {
  @override
  String toString() => "Invalid Pi session settings";
}

final class const _PiMetadataParseException({required final Object cause}) implements Exception {
  @override
  String toString() => "Invalid Pi session metadata";
}

final class const _PiInvalidSessionHeaderException({required final String reason}) implements Exception {
  @override
  String toString() => "Invalid Pi session header: $reason";
}

final class _PiMetadataLineScanner() {
  final List<int> _prefix = [];
  final List<int> _metadataBytes = [];
  _PiLineClassification _classification = _PiLineClassification.pending;
  bool _oversized = false;
  bool _sawByte = false;

  bool get hasBytes => _sawByte;

  void add(int byte) {
    _sawByte = true;
    if (_classification == _PiLineClassification.pending) {
      if (_prefix.length == PiSessionStorageApi.metadataDiscriminatorByteLimit) {
        _classification = _PiLineClassification.ignored;
        return;
      }
      _prefix.add(byte);
      _classification = _classifyPrefix(_prefix);
      if (_classification == _PiLineClassification.metadata) {
        _metadataBytes.addAll(_prefix);
      }
      return;
    }
    if (_classification != _PiLineClassification.metadata || _oversized) return;
    if (_metadataBytes.length == PiSessionStorageApi.metadataRecordByteLimit) {
      _oversized = true;
      _metadataBytes.clear();
      return;
    }
    _metadataBytes.add(byte);
  }

  _PiScannedLine finish() {
    final result = switch ((_classification, _oversized)) {
      (_, true) => const _PiScannedLineOversizedMetadata(),
      (_PiLineClassification.metadata, false) => _PiScannedLineMetadata(
        bytes: List<int>.unmodifiable(_metadataBytes),
      ),
      (_PiLineClassification.nonMetadata, false) => const _PiScannedLineNonMetadata(),
      (_PiLineClassification.pending || _PiLineClassification.ignored, false) => const _PiScannedLineIgnored(),
    };
    _prefix.clear();
    _metadataBytes.clear();
    _classification = _PiLineClassification.pending;
    _oversized = false;
    _sawByte = false;
    return result;
  }

  _PiLineClassification _classifyPrefix(List<int> bytes) {
    var index = 0;
    while (index < bytes.length && _isJsonWhitespace(bytes[index])) {
      index += 1;
    }
    if (index == bytes.length) return _PiLineClassification.pending;
    if (bytes[index] != 0x7B) return _PiLineClassification.ignored;
    index += 1;
    while (index < bytes.length && _isJsonWhitespace(bytes[index])) {
      index += 1;
    }
    if (index == bytes.length) return _PiLineClassification.pending;
    if (bytes[index] != 0x22) return _PiLineClassification.ignored;
    index += 1;
    const key = [0x74, 0x79, 0x70, 0x65];
    for (final expected in key) {
      if (index == bytes.length) return _PiLineClassification.pending;
      if (bytes[index] != expected) return _PiLineClassification.ignored;
      index += 1;
    }
    if (index == bytes.length) return _PiLineClassification.pending;
    if (bytes[index] != 0x22) return _PiLineClassification.ignored;
    index += 1;
    while (index < bytes.length && _isJsonWhitespace(bytes[index])) {
      index += 1;
    }
    if (index == bytes.length) return _PiLineClassification.pending;
    if (bytes[index] != 0x3A) return _PiLineClassification.ignored;
    index += 1;
    while (index < bytes.length && _isJsonWhitespace(bytes[index])) {
      index += 1;
    }
    if (index == bytes.length) return _PiLineClassification.pending;
    if (bytes[index] != 0x22) return _PiLineClassification.ignored;
    index += 1;
    final value = <int>[];
    while (index < bytes.length && bytes[index] != 0x22) {
      if (bytes[index] == 0x5C) return _PiLineClassification.nonMetadata;
      value.add(bytes[index]);
      index += 1;
    }
    if (index == bytes.length) return _PiLineClassification.pending;
    final type = String.fromCharCodes(value);
    return type == "session" || type == "session_info"
        ? _PiLineClassification.metadata
        : _PiLineClassification.nonMetadata;
  }

  bool _isJsonWhitespace(int byte) => byte == 0x20 || byte == 0x09 || byte == 0x0D;
}
