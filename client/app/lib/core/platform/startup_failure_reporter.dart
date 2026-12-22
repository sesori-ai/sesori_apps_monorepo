import "dart:async";

import "package:firebase_crashlytics/firebase_crashlytics.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Reports a startup failure before the first frame. Dependency setup may not
/// have finished, so this cannot use the injected `FailureReporter`, and
/// Firebase itself may not be initialized yet.
class StartupFailureReporter({
  required final bool Function() _isFirebaseReady,
  required final FirebaseCrashlytics Function() _crashlytics,
}) {
  void report({required Object error, required StackTrace stackTrace}) {
    if (!_isFirebaseReady()) return;
    unawaited(
      _crashlytics()
          .recordError(describeErrorForCrashReport(error: error), stackTrace, reason: "Startup before first frame")
          .catchError((
            Object error,
            StackTrace stackTrace,
          ) {
            logw("Failed to report the startup failure", error, stackTrace);
          }),
    );
  }
}
