import "dart:async";

/// A supervised bridge crash as reported to the crash sweep.
///
/// It carries only the exception type: the bridge's exception message can
/// contain secret-derived text, so it never leaves the local log.
final class const BridgeCrash({required final String type}) implements Exception {
  @override
  String toString() => "BridgeCrash: $type";
}

/// The redacted shape of a Dart VM "Unhandled exception:" report.
class const BridgeCrashTrace({
  required final String type,
  required final List<String> frames,
}) {
  StackTrace get stackTrace => StackTrace.fromString(frames.join("\n"));
}

/// Parses the bridge's stderr line by line and keeps only the exception type
/// and the numbered stack frames of the last unhandled exception.
///
/// The VM prints:
/// ```text
/// Unhandled exception:
/// <Type>: <message, may span lines>
/// #0 ...
/// ```
/// The message and its continuation lines are dropped, never stored.
class BridgeCrashTraceParser() {
  static const String unhandledExceptionMarker = "Unhandled exception:";

  /// Used when the line after the marker does not start with a type name,
  /// for example when a plain string was thrown or for "Bad state: ...".
  static const String unknownType = "UnknownError";

  static const int maxFrames = 64;

  static final RegExp _frame = RegExp(r"^#\d+\s");
  static final RegExp _typeName = RegExp(r"^[A-Za-z_$][\w$<>,?]*$");

  final Completer<void> _closed = Completer<void>();
  final List<String> _frames = <String>[];
  String? _type;
  bool _expectingType = false;

  /// The last unhandled exception seen, or null when there was none.
  BridgeCrashTrace? get trace {
    final String? type = _type;
    if (type == null) return null;
    return BridgeCrashTrace(type: type, frames: List<String>.unmodifiable(_frames));
  }

  /// Completes once the parsed stream has ended.
  Future<void> get closed => _closed.future;

  void addLine({required String line}) {
    if (line.trim() == unhandledExceptionMarker) {
      _expectingType = true;
      _type = null;
      _frames.clear();
      return;
    }
    if (_expectingType) {
      _expectingType = false;
      _type = typeOf(line: line);
      return;
    }
    if (_type != null && _frames.length < maxFrames && _frame.hasMatch(line)) {
      _frames.add(line);
    }
  }

  void close() {
    if (!_closed.isCompleted) _closed.complete();
  }

  /// The token before the first ':', when it is a type name. A line without a
  /// ':' is a bare thrown value, which may itself be secret.
  static String typeOf({required String line}) {
    final int colon = line.indexOf(":");
    if (colon < 0) return unknownType;
    final String token = line.substring(0, colon).trim();
    return _typeName.hasMatch(token) ? token : unknownType;
  }
}
