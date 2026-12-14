import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "desktop_crashlytics_sdk.dart";
import "desktop_failure_reporter.dart";

/// The macOS failure reporter: everything still reaches the local log, and once
/// [initialize] succeeds it also goes to Crashlytics, the same way the mobile
/// `CrashlyticsFailureReporter` reports (fatal always, non-fatal once per id),
/// with `information` reduced to type/shape like the local log.
@lazySingleton
class DesktopCrashlyticsFailureReporter({
  required final DesktopFailureReporter _localLog,
  required final DesktopCrashlyticsSdk _sdk,
}) implements FailureReporter {
  static const int maxNonFatalDedupEntries = 128;

  final Set<String> _reportedNonFatalIds = {}; // LinkedHashSet by default — insertion-ordered
  bool _active = false;

  /// Called only after primary-process admission, so secondary launches
  /// never configure Firebase. Until it succeeds, reports stay local.
  Future<void> initialize() async {
    try {
      await _sdk.initialize();
      _active = true;
    } on Object catch (error, stackTrace) {
      logw("Failed to initialize desktop Crashlytics", error, stackTrace);
    }
  }

  @override
  void setGlobalKey({required String key, required Object value}) {
    _localLog.setGlobalKey(key: key, value: value);
    if (_active) {
      _send(
        operation: "setCustomKey",
        call: _sdk.setCustomKey(key: key, value: value.toString()),
      );
    }
  }

  @override
  void log({required String message}) {
    _localLog.log(message: message);
    if (_active) {
      _send(
        operation: "log",
        call: _sdk.log(message: message),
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
    await _localLog.recordFailure(
      error: error,
      stackTrace: stackTrace,
      uniqueIdentifier: uniqueIdentifier,
      fatal: fatal,
      reason: reason,
      information: information,
    );
    if (!_active) return;

    if (!fatal) {
      if (_reportedNonFatalIds.contains(uniqueIdentifier)) return;
      if (_reportedNonFatalIds.length >= maxNonFatalDedupEntries) {
        _reportedNonFatalIds.remove(_reportedNonFatalIds.first);
      }
      _reportedNonFatalIds.add(uniqueIdentifier);
    }
    try {
      await _sdk.recordError(
        exception: error.toString(),
        reason: reason,
        // Only type/shape leaves the device: callers may pass event fields such as transcript text.
        information: information.map((value) => DesktopFailureReporter.describeInformation(value: value)).join("\n"),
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
}
