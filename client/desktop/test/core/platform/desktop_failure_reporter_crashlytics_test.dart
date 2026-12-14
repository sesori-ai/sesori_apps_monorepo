import "dart:io";

import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:sesori_desktop/core/platform/desktop_crashlytics_sdk.dart";
import "package:sesori_desktop/core/platform/desktop_failure_reporter.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel("sesori/desktop_crashlytics");
  late List<MethodCall> calls;
  late List<String> logged;
  late bool failInitialize;
  late bool failRecord;
  late DesktopFailureReporter reporter;

  setUp(() {
    calls = [];
    logged = [];
    failInitialize = false;
    failRecord = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == "initialize" && failInitialize) {
        throw PlatformException(code: "firebase_configuration_missing");
      }
      if (call.method == "recordError" && failRecord) throw PlatformException(code: "native_failed");
      return null;
    });
    reporter = DesktopFailureReporter.forTesting(
      logSink: ({required String message, required Object? error, required StackTrace? stackTrace}) =>
          logged.add(message),
      crashlytics: DesktopCrashlyticsSdk(channel: channel),
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  Future<void> record({required String id, required bool fatal}) => reporter.recordFailure(
    error: StateError("boom"),
    stackTrace: StackTrace.current,
    uniqueIdentifier: id,
    fatal: fatal,
    reason: "while testing",
    information: const ["delta: secret transcript text", 7],
  );

  test("before Crashlytics starts every report stays in the local log", () async {
    reporter.log(message: "hello");
    reporter.setGlobalKey(key: "k", value: 1);
    await record(id: "a", fatal: true);

    expect(calls, isEmpty);
    expect(logged, hasLength(3));
  });

  test("after Crashlytics starts reports reach both the local log and Crashlytics", () async {
    await reporter.startCrashlytics();
    reporter.log(message: "hello");
    reporter.setGlobalKey(key: "k", value: 1);
    await record(id: "a", fatal: false);

    expect(calls.map((call) => call.method), ["initialize", "log", "setCustomKey", "recordError"]);
    expect(calls[1].arguments, {"message": "hello"});
    expect(calls[2].arguments, {"key": "k", "value": "1"});
    final Map<Object?, Object?> error = calls[3].arguments as Map<Object?, Object?>;
    expect(error["exception"], "Bad state: boom");
    expect(error["reason"], "while testing");
    // Payload values never reach Crashlytics, only their type/shape.
    expect(error["information"], "String(length=29)\nint");
    expect(error["fatal"], isFalse);
    expect(error["stackTrace"], isNotEmpty);
    expect(logged, hasLength(3));
  });

  test("non-fatal failures are sent once per identifier, fatal ones every time", () async {
    await reporter.startCrashlytics();
    await record(id: "a", fatal: false);
    await record(id: "a", fatal: false);
    await record(id: "b", fatal: false);
    await record(id: "a", fatal: true);
    await record(id: "a", fatal: true);

    final List<MethodCall> sent = calls.where((call) => call.method == "recordError").toList();
    expect(sent.map((call) => (call.arguments as Map<Object?, Object?>)["fatal"]), [false, false, true, true]);
    expect(logged, hasLength(5));
  });

  test("an initialization failure keeps reports local", () async {
    failInitialize = true;
    await expectLater(reporter.startCrashlytics(), completes);
    await record(id: "a", fatal: true);

    expect(calls.map((call) => call.method), ["initialize"]);
    expect(logged, hasLength(1));
  });

  test("a Crashlytics failure never fails the caller", () async {
    await reporter.startCrashlytics();
    failRecord = true;
    await expectLater(record(id: "a", fatal: true), completes);
  });

  test("Crashlytics starts only in packaged macOS releases, after primary admission and before rendering", () {
    final String code = File("lib/main.dart").readAsStringSync();
    const String gate = "if (defaultTargetPlatform == TargetPlatform.macOS && isDesktopPackagedRelease) {";
    const String start = "await failureReporter.startCrashlytics();";
    expect(start.allMatches(code), hasLength(1));
    expect(code.indexOf(gate), greaterThan(code.indexOf('logi("Desktop startup: primary process claimed")')));
    expect(code.indexOf(gate), lessThan(code.indexOf(start)));
    expect(code.indexOf(start), lessThan(code.indexOf("runApp(")));
  });

  test("stack frames use FlutterFire's file, line, class and method shape", () {
    final List<Map<String, String>> frames = DesktopCrashlyticsSdk.stackTraceElements(
      stackTrace: StackTrace.fromString(
        "#0      Foo.bar (package:sesori_desktop/foo.dart:12:3)\n"
        "#1      main (package:sesori_desktop/main.dart:4:5)\n",
      ),
    );
    expect(frames, [
      {"file": "package:sesori_desktop/foo.dart", "line": "12", "method": "bar", "class": "Foo"},
      {"file": "package:sesori_desktop/main.dart", "line": "4", "method": "main"},
    ]);
  });
}
