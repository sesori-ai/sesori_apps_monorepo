import "dart:async";

import "package:flutter/foundation.dart" show visibleForTesting;
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "desktop_crashlytics_sdk.dart";

/// Test seam for the desktop application's log-backed failure reporter.
@visibleForTesting
typedef DesktopFailureLogSink = void Function({
  required String message,
  required Object? error,
  required StackTrace? stackTrace,
});

/// The desktop [FailureReporter]: every failure goes to the local log, and
/// after [startCrashlytics] also to Crashlytics.
///
/// The shared module supplies [FailureReporter] to recoverable event handlers.
/// The local log keeps the useful error, stack, operation identifier, and
/// event-type context while reducing information to type/shape metadata.
/// The shell starts Crashlytics only in packaged macOS releases; it then
/// follows the mobile `CrashlyticsFailureReporter` rules (fatal always,
/// non-fatal once per id) and sends the same reduced information, since
/// callers may pass event fields such as transcript text.
@lazySingleton
class DesktopFailureReporter.forTesting({
  required final DesktopFailureLogSink _logSink,
  required final DesktopCrashlyticsSdk _crashlytics,
}) implements FailureReporter {
  new({required DesktopCrashlyticsSdk crashlytics})
    : this.forTesting(
        logSink: ({required String message, required Object? error, required StackTrace? stackTrace}) =>
            loge(message, error, stackTrace),
        crashlytics: crashlytics,
      );

  static const int maxNonFatalDedupEntries = 128;

  final Set<String> _reportedNonFatalIds = {}; // LinkedHashSet by default — insertion-ordered
  bool _crashlyticsActive = false;

  /// Called only after primary-process admission, so secondary launches never
  /// configure Firebase. Until it succeeds, reports stay local.
  Future<void> startCrashlytics() async {
    try {
      await _crashlytics.initialize();
      _crashlyticsActive = true;
    } on Object catch (error, stackTrace) {
      logw("Failed to initialize desktop Crashlytics", error, stackTrace);
    }
  }

  @override
  void setGlobalKey({required String key, required Object value}) {
    _logSink(
      message:
          "Failure reporter context updated: key=${_sanitizeContext(key)} valueType=${value.runtimeType.toString()}",
      error: null,
      stackTrace: null,
    );
    if (_crashlyticsActive) {
      _send(
        operation: "setCustomKey",
        call: _crashlytics.setCustomKey(key: key, value: value.toString()),
      );
    }
  }

  @override
  void log({required String message}) {
    _logSink(
      message: "Failure reporter log: ${_sanitizeContext(message)}",
      error: null,
      stackTrace: null,
    );
    if (_crashlyticsActive) {
      _send(
        operation: "log",
        call: _crashlytics.log(message: message),
      );
    }
  }

  @override
  Future<void> recordFailure({
    required Object error,
    required StackTrace stackTrace,
    required String uniqueIdentifier,
    required bool fatal,
    required String? reason,
    required Iterable<Object> information,
  }) async {
    final List<String> informationShape = information.map((value) => _describeInformation(value: value)).toList();
    _logSink(
      message:
          "Handled failure: identifier=${_sanitizeContext(uniqueIdentifier)} "
          "fatal=$fatal reason=${reason == null ? "<none>" : _sanitizeContext(reason)} "
          "information=[${informationShape.join(", ")}]",
      error: error,
      stackTrace: stackTrace,
    );
    if (!_crashlyticsActive) return;

    if (!fatal) {
      if (_reportedNonFatalIds.contains(uniqueIdentifier)) return;
      if (_reportedNonFatalIds.length >= maxNonFatalDedupEntries) {
        _reportedNonFatalIds.remove(_reportedNonFatalIds.first);
      }
      _reportedNonFatalIds.add(uniqueIdentifier);
    }
    try {
      await _crashlytics.recordError(
        exception: describeErrorForCrashReport(error: error),
        reason: reason,
        information: informationShape.join("\n"),
        stackTrace: stackTrace,
        fatal: fatal,
      );
    } on Object catch (sendError, sendStackTrace) {
      logw("Failed to report a failure to Crashlytics ($uniqueIdentifier)", sendError, sendStackTrace);
    }
  }

  void _send({required String operation, required Future<void> call}) {
    unawaited(
      call.catchError((Object error, StackTrace stackTrace) {
        logw("Failed to send $operation to Crashlytics", error, stackTrace);
      }),
    );
  }

  // ignore: no_slop_linter/prefer_specific_type, FailureReporter information is intentionally opaque at this boundary.
  static String _describeInformation({required Object value}) {
    if (value is String) {
      return "String(length=${value.length})";
    }
    return value.runtimeType.toString();
  }

  /// Keeps operation/event labels readable while preventing arbitrary values
  /// from becoming multiline or unbounded log records.
  static String _sanitizeContext(String value) {
    final String normalized = value.replaceAll(RegExp(r"\s+"), " ").trim();
    final String safe = normalized.replaceAll(RegExp("[^A-Za-z0-9_.:/=-]"), "_");
    if (safe.length <= 160) return safe;
    return "${safe.substring(0, 160)}…";
  }
}
