import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockIssueReportApi() extends Mock implements IssueReportApi;

class _MockInstalledAppBuildApi() extends Mock implements InstalledAppBuildApi;

class _MockOAuthDeviceDescriptorProvider() extends Mock implements OAuthDeviceDescriptorProvider;

const _request = IssueReportSubmitRequest(
  submissionId: "isr_1",
  title: "Title",
  description: "Description",
  source: IssueReportSource.settings,
  platform: DevicePlatform.ios,
  contactAllowed: false,
  contactEmail: null,
  versions: null,
  excerpt: null,
);

void main() {
  late _MockIssueReportApi api;
  late IssueReportRepository repository;

  setUpAll(() => registerFallbackValue(_request));

  setUp(() {
    api = _MockIssueReportApi();
    repository = IssueReportRepository(
      api: api,
      installedAppBuildApi: _MockInstalledAppBuildApi(),
      deviceDescriptorProvider: _MockOAuthDeviceDescriptorProvider(),
    );
  });

  for (final duplicate in [false, true]) {
    test("submit completes when the server answers duplicate: $duplicate", () async {
      when(
        () => api.submit(request: any(named: "request")),
      ).thenAnswer((_) async => IssueReportSubmitResponse(duplicate: duplicate));

      await expectLater(repository.submit(request: _request), completes);
      verify(() => api.submit(request: _request)).called(1);
    });
  }
}
