import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_mobile/core/platform/startup_failure_reporter.dart";

import "../../helpers/test_helpers.dart";

void main() {
  late MockFirebaseCrashlytics crashlytics;

  setUp(() {
    crashlytics = MockFirebaseCrashlytics();
    when(
      () => crashlytics.recordError(any<dynamic>(), any<StackTrace?>(), reason: any<dynamic>(named: "reason")),
    ).thenAnswer((_) async {});
  });

  test("records the failure as a non-fatal when Firebase is ready", () {
    final error = StateError("startup failed");
    final stackTrace = StackTrace.current;

    StartupFailureReporter(isFirebaseReady: () => true, crashlytics: () => crashlytics).report(
      error: error,
      stackTrace: stackTrace,
    );

    verify(() => crashlytics.recordError("$error", stackTrace, reason: "Startup before first frame")).called(1);
  });

  test("does not touch Crashlytics when Firebase is not ready", () {
    var crashlyticsRequested = false;

    StartupFailureReporter(
      isFirebaseReady: () => false,
      crashlytics: () {
        crashlyticsRequested = true;
        return crashlytics;
      },
    ).report(error: StateError("startup failed"), stackTrace: StackTrace.current);

    expect(crashlyticsRequested, isFalse);
  });
}
