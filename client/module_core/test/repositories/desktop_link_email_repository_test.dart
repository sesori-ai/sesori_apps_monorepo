import "dart:async";
import "dart:io";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockDesktopLinkEmailApi() extends Mock implements DesktopLinkEmailApi;

void main() {
  late _MockDesktopLinkEmailApi api;
  late DesktopLinkEmailRepository repository;

  setUp(() {
    api = _MockDesktopLinkEmailApi();
    repository = DesktopLinkEmailRepository(api: api);
  });

  void answerError(ApiError error) => when(api.send).thenAnswer((_) async => ApiResponse.error(error));

  ApiError refused({required int status, required String body}) =>
      ApiError.nonSuccessCode(errorCode: status, rawErrorString: body);

  test("a sent email carries the address the server used", () async {
    when(api.send).thenAnswer(
      (_) async => ApiResponse.success(const DesktopLinkEmailApiResponse(email: "ada@example.com")),
    );

    expect(
      await repository.send(),
      isA<DesktopLinkEmailSent>().having((result) => result.email, "email", "ada@example.com"),
    );
  });

  for (final (status, body, reason) in [
    (409, '{"error":"account_email_missing"}', DesktopLinkEmailNotSentReason.accountEmailMissing),
    (429, '{"error":"quota_exceeded","service":"desktop_link_email"}', DesktopLinkEmailNotSentReason.dailyLimitReached),
    (502, '{"error":"bad_gateway"}', DesktopLinkEmailNotSentReason.sendFailed),
  ]) {
    test("$status $body is not sent for ${reason.name}", () async {
      answerError(refused(status: status, body: body));

      expect(
        await repository.send(),
        isA<DesktopLinkEmailNotSent>().having((result) => result.reason, "reason", reason),
      );
    });
  }

  test("a network failure is a send that failed", () async {
    answerError(ApiError.dartHttpClient(const SocketException("offline")));

    expect(
      await repository.send(),
      isA<DesktopLinkEmailNotSent>().having(
        (result) => result.reason,
        "reason",
        DesktopLinkEmailNotSentReason.sendFailed,
      ),
    );
  });

  test("a stalled request is a send that failed", () async {
    when(api.send).thenThrow(TimeoutException("stalled"));

    expect(
      await repository.send(),
      isA<DesktopLinkEmailNotSent>().having(
        (result) => result.reason,
        "reason",
        DesktopLinkEmailNotSentReason.sendFailed,
      ),
    );
  });

  for (final (description, error) in [
    ("a known error under another status", refused(status: 409, body: '{"error":"quota_exceeded"}')),
    ("an error this client does not know", refused(status: 409, body: '{"error":"something_new"}')),
    ("a status this client does not know", refused(status: 500, body: '{"error":"internal_server_error"}')),
    ("a body that is not the server's error", refused(status: 502, body: "<html>Bad Gateway</html>")),
    ("a refusal with no body", ApiError.nonSuccessCode(errorCode: 429, rawErrorString: null)),
    ("a lost sign-in", ApiError.notAuthenticated()),
    ("an unreadable success body", ApiError.jsonParsing(jsonString: "{}", innerError: null)),
  ]) {
    test("$description is unexpected and keeps the error", () async {
      answerError(error);

      expect(
        await repository.send(),
        isA<DesktopLinkEmailUnexpected>().having((result) => result.error, "error", same(error)),
      );
    });
  }
}
