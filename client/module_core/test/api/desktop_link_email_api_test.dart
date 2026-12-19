import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockAuthenticatedHttpApiClient() extends Mock implements AuthenticatedHttpApiClient;

void main() {
  late _MockAuthenticatedHttpApiClient client;
  late DesktopLinkEmailApi api;

  setUpAll(() {
    registerFallbackValue(Uri());
  });

  setUp(() {
    client = _MockAuthenticatedHttpApiClient();
    api = DesktopLinkEmailApi(client: client);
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

  test("posts no body to the desktop link email route and reads the address", () async {
    whenPost().thenAnswer((invocation) async {
      final fromJson = invocation.namedArguments[#fromJson] as DesktopLinkEmailApiResponse Function(dynamic);
      return ApiResponse.success(fromJson({"email": "ada@example.com"}));
    });

    final response = await api.send();

    expect(response, isA<SuccessResponse<DesktopLinkEmailApiResponse>>());
    expect((response as SuccessResponse<DesktopLinkEmailApiResponse>).data.email, "ada@example.com");
    verify(
      () => client.post<DesktopLinkEmailApiResponse>(
        Uri.parse("$authBaseUrl/desktop-link/email"),
        fromJson: any(named: "fromJson"),
        headers: any(named: "headers"),
        body: null,
        contentType: any(named: "contentType"),
        logBody: any(named: "logBody"),
      ),
    ).called(1);
  });

  test("a stalled request times out instead of waiting forever", () {
    fakeAsync((async) {
      whenPost().thenAnswer((_) => Completer<ApiResponse<DesktopLinkEmailApiResponse>>().future);
      Object? failure;
      unawaited(api.send().then<void>((_) {}, onError: (Object error) => failure = error));
      async.elapse(const Duration(seconds: 15));
      expect(failure, isA<TimeoutException>());
    });
  });

  group("error body", () {
    for (final (wire, kind) in [
      ("account_email_missing", DesktopLinkEmailApiErrorKind.accountEmailMissing),
      ("quota_exceeded", DesktopLinkEmailApiErrorKind.quotaExceeded),
      ("bad_gateway", DesktopLinkEmailApiErrorKind.badGateway),
      ("something_new", DesktopLinkEmailApiErrorKind.unknown),
    ]) {
      test("reads `$wire` as ${kind.name}", () {
        expect(DesktopLinkEmailApiError.fromJson({"error": wire, "service": "desktop_link_email"}).error, kind);
      });
    }
  });
}
