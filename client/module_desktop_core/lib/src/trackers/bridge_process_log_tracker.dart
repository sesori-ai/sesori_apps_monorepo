import "dart:async";
import "dart:collection";
import "dart:convert";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../api/bridge_process_log_storage.dart";
import "../foundation/bridge_crash_trace.dart";

/// Which child pipe produced a helper log line.
// WORKAROUND: dart_style 3.1.12 crashes on empty enhanced enum constructors in this file.
// ignore: use_primary_constructors
enum BridgeProcessLogSource { stdout, stderr }

/// One line captured from the supervised bridge process.
class const BridgeProcessLogEntry({
  required final DateTime timestamp,
  required final BridgeProcessLogSource source,
  required final String message,
});

/// Reports a local pipe or persistence warning without coupling tests to the
/// global logger implementation.
@visibleForTesting
typedef BridgeProcessLogWarningReporter = void Function({
  required String message,
  required Object error,
  required StackTrace stackTrace,
});

/// Layer-2 owner of the supervised helper's stdout/stderr drain.
///
/// Both pipes are continuously split under a byte cap and decoded with
/// malformed-byte tolerance, so a chatty or imperfect helper can never block
/// on a full OS pipe or grow one unterminated line without bound. Lines are
/// offered to rotating Layer-1 storage through a bounded queue;
/// storage failures are rate-limited in local logs and never
/// cancel either drain subscription.
@lazySingleton
class BridgeProcessLogTracker.forTesting({
  required final BridgeProcessLogStorage _storage,
  required final int _maxLineBytes,
  required final int _maxPendingPersistenceEntries,
  required final Duration _storageWarningInterval,
  required final DateTime Function() _now,
  required final BridgeProcessLogWarningReporter _reportWarning,
}) {
  new({required BridgeProcessLogStorage storage})
    : this.forTesting(
        storage: storage,
        maxLineBytes: defaultMaxLineBytes,
        maxPendingPersistenceEntries: defaultMaxPendingPersistenceEntries,
        storageWarningInterval: defaultStorageWarningInterval,
        now: DateTime.now,
        reportWarning: _logWarning,
      );

  @visibleForTesting
  this
    : assert(_maxLineBytes > 0, "maxLineBytes must be positive"),
      assert(_maxPendingPersistenceEntries > 0, "maxPendingPersistenceEntries must be positive");

  static const int defaultMaxLineBytes = 64 * 1024;
  static const int defaultMaxPendingPersistenceEntries = 200;
  static const Duration defaultStorageWarningInterval = Duration(minutes: 1);

  /// How long [takeCrashTrace] waits for a dead child's stderr to finish
  /// draining, since the exit can be observed before its last lines.
  static const Duration crashTraceDrainTimeout = Duration(seconds: 2);

  final ListQueue<BridgeProcessLogEntry> _pendingPersistenceEntries = ListQueue<BridgeProcessLogEntry>();
  CompositeSubscription _subscriptions = CompositeSubscription();
  Future<void>? _persistenceDrain;
  DateTime? _nextStorageWarningAt;
  DateTime? _nextQueueWarningAt;
  BridgeCrashTraceParser _crashTraceParser = BridgeCrashTraceParser();

  /// Replaces the current pipe subscriptions with a new child process's raw
  /// byte streams. Cancelling the old subscriptions is awaited before the new
  /// drain starts, so lines from two process generations cannot interleave.
  Future<void> attach({
    required Stream<List<int>> stdout,
    required Stream<List<int>> stderr,
  }) async {
    await _subscriptions.cancel();
    _subscriptions = CompositeSubscription();
    final BridgeCrashTraceParser crashTraceParser = BridgeCrashTraceParser();
    _crashTraceParser = crashTraceParser;
    _subscribe(stream: stdout, source: BridgeProcessLogSource.stdout, onDone: null).addTo(_subscriptions);
    _subscribe(
      stream: stderr,
      source: BridgeProcessLogSource.stderr,
      onDone: crashTraceParser.close,
    ).addTo(_subscriptions);
  }

  /// The redacted unhandled-exception trace the current child printed on
  /// stderr, if any. Waits up to [crashTraceDrainTimeout] for stderr to close.
  Future<BridgeCrashTrace?> takeCrashTrace() async {
    final BridgeCrashTraceParser parser = _crashTraceParser;
    await parser.closed.timeout(crashTraceDrainTimeout, onTimeout: () {});
    return parser.trace;
  }

  StreamSubscription<String> _subscribe({
    required Stream<List<int>> stream,
    required BridgeProcessLogSource source,
    required void Function()? onDone,
  }) => stream
      .transform(_boundedLineTransformer())
      .listen(
        (line) => _record(source: source, message: line),
        onError: (Object error, StackTrace stackTrace) => _reportWarning(
          message: "Supervised bridge ${source.name} stream failed",
          error: error,
          stackTrace: stackTrace,
        ),
        onDone: onDone,
        cancelOnError: false,
      );

  /// Splits raw child bytes before UTF-8 decoding so even a stream that never
  /// emits a newline retains at most [_maxLineBytes]. Oversized lines keep
  /// their leading diagnostic context and carry an explicit truncation marker.
  StreamTransformer<List<int>, String> _boundedLineTransformer() {
    const int carriageReturn = 0x0D;
    const int lineFeed = 0x0A;
    final List<int> lineBytes = <int>[];
    bool lineTruncated = false;
    bool previousDelimiterWasCarriageReturn = false;

    void emitLine(EventSink<String> sink) {
      final String line = const Utf8Decoder(allowMalformed: true).convert(lineBytes);
      sink.add(lineTruncated ? "$line [truncated after $_maxLineBytes bytes]" : line);
      lineBytes.clear();
      lineTruncated = false;
    }

    return StreamTransformer<List<int>, String>.fromHandlers(
      handleData: (chunk, sink) {
        for (final int byte in chunk) {
          if (previousDelimiterWasCarriageReturn) {
            previousDelimiterWasCarriageReturn = false;
            if (byte == lineFeed) {
              continue;
            }
          }
          if (byte == carriageReturn || byte == lineFeed) {
            emitLine(sink);
            previousDelimiterWasCarriageReturn = byte == carriageReturn;
            continue;
          }
          if (lineBytes.length < _maxLineBytes) {
            lineBytes.add(byte);
          } else {
            lineTruncated = true;
          }
        }
      },
      handleDone: (sink) {
        if (lineBytes.isNotEmpty || lineTruncated) {
          emitLine(sink);
        }
        sink.close();
      },
    );
  }

  void _record({required BridgeProcessLogSource source, required String message}) {
    if (source == BridgeProcessLogSource.stderr) {
      _crashTraceParser.addLine(line: message);
    }
    final BridgeProcessLogEntry entry = BridgeProcessLogEntry(
      timestamp: _now().toUtc(),
      source: source,
      message: message,
    );
    if (_pendingPersistenceEntries.length >= _maxPendingPersistenceEntries) {
      _pendingPersistenceEntries.removeFirst();
      _reportQueueOverflow();
    }
    _pendingPersistenceEntries.addLast(entry);
    _persistenceDrain ??= _drainPersistence();
  }

  /// Persists at most one in-flight batch while retaining a bounded queue for
  /// output that arrives during the write. One storage flush can therefore
  /// cover the entire backlog, and a verbose helper cannot build an unbounded
  /// future chain or make disposal await one write per captured line.
  Future<void> _drainPersistence() async {
    try {
      while (_pendingPersistenceEntries.isNotEmpty) {
        final List<BridgeProcessLogEntry> batch = List<BridgeProcessLogEntry>.of(
          _pendingPersistenceEntries,
          growable: false,
        );
        _pendingPersistenceEntries.clear();
        await _persist(entries: batch);
      }
    } finally {
      _persistenceDrain = null;
      if (_pendingPersistenceEntries.isNotEmpty) {
        _persistenceDrain = _drainPersistence();
      }
    }
  }

  Future<void> _persist({required List<BridgeProcessLogEntry> entries}) async {
    try {
      await _storage.appendLine(line: entries.map((entry) => _format(entry: entry)).join("\n"));
      _nextStorageWarningAt = null;
    } on Object catch (error, stackTrace) {
      final DateTime now = _now();
      final DateTime? nextWarningAt = _nextStorageWarningAt;
      if (nextWarningAt == null || !now.isBefore(nextWarningAt)) {
        _nextStorageWarningAt = now.add(_storageWarningInterval);
        _reportWarning(
          message: "Failed to persist supervised bridge output; continuing to drain child pipes",
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
  }

  void _reportQueueOverflow() {
    final DateTime now = _now();
    final DateTime? nextWarningAt = _nextQueueWarningAt;
    if (nextWarningAt != null && now.isBefore(nextWarningAt)) {
      return;
    }
    _nextQueueWarningAt = now.add(_storageWarningInterval);
    _reportWarning(
      message: "Supervised bridge output exceeded the bounded persistence queue; dropping oldest pending lines",
      error: StateError("Bridge log persistence queue reached $_maxPendingPersistenceEntries entries"),
      stackTrace: StackTrace.current,
    );
  }

  static String _format({required BridgeProcessLogEntry entry}) =>
      "${entry.timestamp.toUtc().toIso8601String()} [${entry.source.name}] ${entry.message}";

  static void _logWarning({
    required String message,
    required Object error,
    required StackTrace stackTrace,
  }) => logw(message, error, stackTrace);

  @disposeMethod
  Future<void> dispose() async {
    await _subscriptions.cancel();
    while (true) {
      final Future<void>? drain = _persistenceDrain;
      if (drain == null) {
        break;
      }
      await drain;
    }
  }
}
