import "package:firebase_crashlytics/firebase_crashlytics.dart";
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../di/firebase_register_module.dart";

@firebaseEnabledEnvironment
@LazySingleton(as: FailureReporter)
class CrashlyticsFailureReporter(final FirebaseCrashlytics _crashlytics) implements FailureReporter {
  static const int maxNonFatalDedupEntries = 128;

  final Set<String> _reportedNonFatalIds = {}; // LinkedHashSet by default — insertion-ordered

  @override
  void setGlobalKey({required String key, required Object value}) => _crashlytics.setCustomKey(key, value);

  @override
  void log({required String message}) => _crashlytics.log(message);

  @override
  Future<void> recordFailure({
    required Object error,
    required StackTrace stackTrace,
    required String uniqueIdentifier,
    required bool fatal,
    required String? reason,
    required Iterable<Object> information,
  }) async {
    if (fatal) {
      await _crashlytics.recordError(
        describeErrorForCrashReport(error: error),
        stackTrace,
        reason: reason,
        information: information.toList(),
        fatal: true,
      );
      return;
    }

    if (_reportedNonFatalIds.contains(uniqueIdentifier)) {
      return;
    }
    if (_reportedNonFatalIds.length >= maxNonFatalDedupEntries) {
      _reportedNonFatalIds.remove(_reportedNonFatalIds.first);
    }
    _reportedNonFatalIds.add(uniqueIdentifier);
    await _crashlytics.recordError(
      describeErrorForCrashReport(error: error),
      stackTrace,
      reason: reason,
      information: information.toList(),
      fatal: false,
    );
  }
}
