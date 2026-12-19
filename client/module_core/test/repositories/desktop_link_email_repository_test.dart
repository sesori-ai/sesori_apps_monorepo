import "dart:async";
import "dart:io";

import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockAuthenticatedHttpApiClient() extends Mock implements AuthenticatedHttpApiClient;

/// Runs through the real [DesktopLinkEmailApi]; the mocked client hands the
/// API's parser what the shared HTTP client would.
void main() {
  late _MockAuthenticatedHttpApiClient client;
  late DesktopLinkEmailRepository repository;

  setUpAll(() => registerFallbackValue(Uri()));

  setUp(() {
    client = _MockAuthenticatedHttpApiClient();
    repository = DesktopLinkEmailRepository(api: DesktopLinkEmailApi(client: client));
  });

  When<Future<ApiResponse<DesktopLinkEmailApiResponse>>> whenPost() => when(
    () => client.post<DesktopLinkEmailApiResponse>(
      any(),
      fromJson: any(named: "fromJson"),
      headers: any(named: "headers"),
      body: any(named: "body"),
      contentType: any(named: "contentType"),
      logBody: any(named: "logBody"),
    ),
  );

  /// A 2xx with [json] as its decoded body; null is an empty body, which the
  /// shared client passes to the parser outside its parse guard.
  void succeed({required Object? json}) => whenPost().thenAnswer((invocation) async {
    final fromJson = invocation.namedArguments[#fromJson] as DesktopLinkEmailApiResponse Function(dynamic);
    return ApiResponse.success(fromJson(json));
  });

  void answerError(ApiError error) => whenPost().thenAnswer((_) async => ApiResponse.error(error));

  ApiError refused({required int status, required String body}) =>
      ApiError.nonSuccessCode(errorCode: status, rawErrorString: body);

  Matcher unexpected({required DesktopLinkEmailUnexpectedKind kind}) =>
      isA<DesktopLinkEmailUnexpected>().having((result) => result.answer.kind, "kind", kind);

  test("a sent email carries the address the server used", () async {
    succeed(json: {"email": "ada@example.com"});

    expect(
      await repository.send(),
      isA<DesktopLinkEmailSent>().having((result) => result.email, "email", "ada@example.com"),
    );
  });

  test("an empty success body is unexpected rather than thrown", () async {
    succeed(json: null);

    expect(await repository.send(), unexpected(kind: DesktopLinkEmailUnexpectedKind.thrown));
  });

  for (final blank in ["", "   "]) {
    test("a success with a blank address '$blank' is unexpected", () async {
      succeed(json: {"email": blank});

      expect(await repository.send(), unexpected(kind: DesktopLinkEmailUnexpectedKind.blankEmail));
    });
  }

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
    whenPost().thenThrow(TimeoutException("stalled"));

    expect(
      await repository.send(),
      isA<DesktopLinkEmailNotSent>().having(
        (result) => result.reason,
        "reason",
        DesktopLinkEmailNotSentReason.sendFailed,
      ),
    );
  });

  for (final (description, error, kind, status, serverError) in [
    (
      "a known error under another status",
      refused(status: 409, body: '{"error":"quota_exceeded"}'),
      DesktopLinkEmailUnexpectedKind.refusal,
      409,
      "quota_exceeded",
    ),
    (
      "an error this client does not know",
      refused(status: 409, body: '{"error":"something_new"}'),
      DesktopLinkEmailUnexpectedKind.refusal,
      409,
      "unknown",
    ),
    (
      "a status this client does not know",
      refused(status: 500, body: '{"error":"internal_server_error"}'),
      DesktopLinkEmailUnexpectedKind.refusal,
      500,
      "unknown",
    ),
    (
      "a body that is not the server's error",
      refused(status: 502, body: "<html>Bad Gateway</html>"),
      DesktopLinkEmailUnexpectedKind.refusal,
      502,
      null,
    ),
    (
      "a refusal with no body",
      ApiError.nonSuccessCode(errorCode: 429, rawErrorString: null),
      DesktopLinkEmailUnexpectedKind.refusal,
      429,
      null,
    ),
    ("a lost sign-in", ApiError.notAuthenticated(), DesktopLinkEmailUnexpectedKind.notAuthenticated, null, null),
    (
      "an unreadable success body",
      ApiError.jsonParsing(jsonString: "{}", innerError: null),
      DesktopLinkEmailUnexpectedKind.unreadableResponse,
      null,
      null,
    ),
  ]) {
    test("$description is unexpected, described by status and known error only", () async {
      answerError(error);

      expect(
        await repository.send(),
        isA<DesktopLinkEmailUnexpected>().having(
          (result) => result.answer,
          "answer",
          isA<DesktopLinkEmailUnexpectedAnswer>()
              .having((answer) => answer.kind, "kind", kind)
              .having((answer) => answer.status, "status", status)
              .having((answer) => answer.serverError, "serverError", serverError),
        ),
      );
    });
  }
}
