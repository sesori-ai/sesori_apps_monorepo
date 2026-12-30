import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockAuthenticatedHttpApiClient() extends Mock implements AuthenticatedHttpApiClient;

void main() {
  late _MockAuthenticatedHttpApiClient client;
  late IssueReportApi api;

  setUpAll(() {
    registerFallbackValue(Uri());
    registerFallbackValue((_) => const IssueReportSubmitResponse(duplicate: false));
  });

  setUp(() {
    client = _MockAuthenticatedHttpApiClient();
    api = IssueReportApi(client: client);
  });

  void answer(ApiResponse<IssueReportSubmitResponse> Function(dynamic Function(dynamic) fromJson) respond) => when(
    () => client.post<IssueReportSubmitResponse>(
      any(),
      fromJson: any(named: "fromJson"),
      headers: any(named: "headers"),
      body: any(named: "body"),
      contentType: any(named: "contentType"),
      logBody: any(named: "logBody"),
    ),
  ).thenAnswer((invocation) async => respond(invocation.namedArguments[#fromJson] as dynamic Function(dynamic)));

  Map<String, dynamic> sentBody() =>
      verify(
            () => client.post<IssueReportSubmitResponse>(
              Uri.parse("$authBaseUrl/issue-reports"),
              fromJson: any(named: "fromJson"),
              headers: any(named: "headers"),
              body: captureAny(named: "body"),
              contentType: any(named: "contentType"),
              logBody: false,
            ),
          ).captured.single
          as Map<String, dynamic>;

  const settingsReport = IssueReportSubmitRequest(
    submissionId: "isr_1",
    title: "Fixture title",
    description: "Fixture description",
    source: IssueReportSource.settings,
    platform: DevicePlatform.ios,
    contactAllowed: false,
    contactEmail: null,
    versions: null,
    excerpt: null,
  );

  test("posts the server's wire values and omits unticked attachments", () async {
    answer((fromJson) => ApiResponse.success(fromJson({"ok": true, "duplicate": false}) as IssueReportSubmitResponse));

    final response = await api.submit(request: settingsReport);

    expect(response.duplicate, isFalse);
    expect(sentBody(), {
      "submissionId": "isr_1",
      "title": "Fixture title",
      "description": "Fixture description",
      "source": "settings",
      "platform": "ios",
      "contactAllowed": false,
    });
  });

  test("sends ticked attachments without their absent fields", () async {
    answer((fromJson) => ApiResponse.success(fromJson({"ok": true, "duplicate": true}) as IssueReportSubmitResponse));

    final response = await api.submit(
      request: settingsReport.copyWith(
        source: IssueReportSource.agent,
        platform: DevicePlatform.linux,
        contactAllowed: true,
        contactEmail: "maya@example.com",
        versions: const IssueReportVersionsAttachment(
          appVersion: "2.0.0",
          os: "Ubuntu 24.04 LTS",
          bridgeVersion: "2.0.1",
          harness: "claude",
          harnessVersion: null,
        ),
        excerpt: "  Error: fixture\n",
      ),
    );

    expect(response.duplicate, isTrue);
    expect(sentBody(), {
      "submissionId": "isr_1",
      "title": "Fixture title",
      "description": "Fixture description",
      "source": "agent",
      "platform": "linux",
      "contactAllowed": true,
      "contactEmail": "maya@example.com",
      "versions": {"appVersion": "2.0.0", "os": "Ubuntu 24.04 LTS", "bridgeVersion": "2.0.1", "harness": "claude"},
      "excerpt": "  Error: fixture\n",
    });
  });

  test("throws the API error on a failed response", () async {
    answer((_) => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 429, rawErrorString: "rate limited")));

    await expectLater(api.submit(request: settingsReport), throwsA(isA<NonSuccessCodeError>()));
  });
}
