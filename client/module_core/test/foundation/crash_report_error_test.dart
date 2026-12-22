import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/foundation/crash_report_error.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _userText = "what the user wrote";

Object _errorOf(void Function() run) {
  try {
    run();
  } on Object catch (error) {
    return error;
  }
  throw StateError("nothing was thrown");
}

void main() {
  final errors = <String, Object>{
    "a refused request": ApiError.nonSuccessCode(errorCode: 500, rawErrorString: _userText),
    "a failed request": ApiError.dartHttpClient(const FormatException("bad", _userText, 2)),
    "malformed JSON": _errorOf(() => jsonDecodeMap("{$_userText")),
    "a malformed date": _errorOf(() => DateTime.parse(_userText)),
    "an unreadable event": _errorOf(
      () => SesoriSseEvent.fromJson({
        "type": "session.status",
        "sessionID": "s1",
        "status": <String, Object?>{"type": _userText},
      }),
    ),
    "a bad argument": ArgumentError.value(_userText, "text", "not accepted: $_userText"),
  };

  for (final MapEntry(key: name, value: error) in errors.entries) {
    test("$name is described without the data it failed on", () {
      final description = describeErrorForCrashReport(error: error);
      expect(description, isNot(contains(_userText)));
      expect(description, isNotEmpty);
    });
  }

  test("other errors keep their text", () {
    expect(describeErrorForCrashReport(error: StateError("no route")), "Bad state: no route");
    expect(describeErrorForCrashReport(error: RangeError.index(3, [1])), contains("3"));
  });
}
