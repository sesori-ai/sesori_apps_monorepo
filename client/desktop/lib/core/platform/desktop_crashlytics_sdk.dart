import "package:flutter/services.dart";
import "package:stack_trace/stack_trace.dart";

/// The macOS-only Crashlytics channel, for the same reason as
/// `DesktopFirebaseSdk`: FlutterFire would pull Firebase's unsupported
/// Windows ARM64 C++ library into every desktop build.
class DesktopCrashlyticsSdk({required final MethodChannel _channel}) {
  Future<void> initialize() => _channel.invokeMethod<void>("initialize");

  Future<void> log({required String message}) => _channel.invokeMethod<void>("log", {"message": message});

  Future<void> setCustomKey({required String key, required String value}) =>
      _channel.invokeMethod<void>("setCustomKey", {"key": key, "value": value});

  Future<void> recordError({
    required String exception,
    required String? reason,
    required String information,
    required StackTrace stackTrace,
    required bool fatal,
  }) => _channel.invokeMethod<void>("recordError", {
    "exception": exception,
    "reason": reason,
    "information": information,
    "stackTrace": stackTraceElements(stackTrace: stackTrace),
    "fatal": fatal,
  });

  /// Splits a Dart stack trace into the frame shape FlutterFire sends, so
  /// Crashlytics groups desktop issues the same way as mobile ones.
  static List<Map<String, String>> stackTraceElements({required StackTrace stackTrace}) => [
    for (final Frame frame in Trace.parseVM(stackTrace.toString()).terse.frames)
      if (frame is! UnparsedFrame) _element(frame: frame),
  ];

  static Map<String, String> _element({required Frame frame}) {
    final List<String> members = (frame.member ?? "<fn>").split(".");
    return {
      "file": frame.library,
      "line": (frame.line ?? 0).toString(),
      "method": members.length > 1 ? members.sublist(1).join(".") : members.first,
      if (members.length > 1) "class": members.first,
    };
  }
}
