import "package:freezed_annotation/freezed_annotation.dart" show CheckedFromJsonException;
import "package:sesori_auth/sesori_auth.dart";

/// How [error] reads in a crash report, which leaves the device. Errors whose
/// text quotes the data they failed on, and so what the user or an agent wrote,
/// keep only their type and where it went wrong. The local log keeps the text.
String describeErrorForCrashReport({required Object error}) => switch (error) {
  NonSuccessCodeError(:final errorCode) => "ApiError.nonSuccessCode(errorCode: $errorCode)",
  DartHttpClientError(:final innerError) =>
    "ApiError.dartHttpClient(innerError: ${describeErrorForCrashReport(error: innerError)})",
  CheckedFromJsonException(:final className, :final key, :final innerError) =>
    "CheckedFromJsonException(class: $className, key: $key, innerType: ${innerError.runtimeType.toString()})",
  FormatException(:final offset) => "${error.runtimeType.toString()}(offset: $offset)",
  // Its message or value is what the caller passed; a RangeError holds numbers.
  ArgumentError(:final name) when error is! RangeError => "${error.runtimeType.toString()}(name: $name)",
  _ => error.toString(),
};
