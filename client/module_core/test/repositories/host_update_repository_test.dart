import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockHostUpdateApi() extends Mock implements HostUpdateApi;

void main() {
  late _MockHostUpdateApi api;
  late HostUpdateRepository repository;

  ApiResponse<T> refused<T>({required int code}) =>
      ApiResponse.error(ApiError.nonSuccessCode(errorCode: code, rawErrorString: null));

  setUp(() {
    api = _MockHostUpdateApi();
    repository = HostUpdateRepository(api: api);
  });

  test("an answer carries the status", () async {
    when(api.getStatus).thenAnswer((_) async => ApiResponse.success(const HostUpdateStatus.upToDate()));

    final result = await repository.load();

    expect(result, isA<HostUpdateLoaded>().having((r) => r.status, "status", const HostUpdateStatus.upToDate()));
  });

  test("a 404 means the bridge predates the routes", () async {
    when(api.getStatus).thenAnswer((_) async => refused(code: 404));
    when(api.startCheck).thenAnswer((_) async => refused(code: 404));

    expect(await repository.load(), isA<HostUpdateLoadUnsupported>());
    expect(await repository.startCheck(), isA<HostUpdateCheckUnsupported>());
  });

  test("a bodiless 202 starts a check", () async {
    when(api.startCheck).thenAnswer((_) async => ApiResponse.error(ApiError.emptyResponse()));

    expect(await repository.startCheck(), isA<HostUpdateCheckStarted>());
  });

  test("any other error is a failure", () async {
    when(api.getStatus).thenAnswer((_) async => refused(code: 500));
    when(api.startCheck).thenAnswer((_) async => refused(code: 503));

    expect(await repository.load(), isA<HostUpdateLoadFailure>());
    expect(await repository.startCheck(), isA<HostUpdateCheckFailure>());
  });

  test("a restart is accepted with a bodiless 202, unavailable on 404 or 409, and failed otherwise", () async {
    when(api.requestRestart).thenAnswer((_) async => ApiResponse.error(ApiError.emptyResponse()));
    expect(await repository.requestRestart(), HostRestartResult.accepted);

    for (final code in [404, 409]) {
      when(api.requestRestart).thenAnswer((_) async => refused(code: code));
      expect(await repository.requestRestart(), HostRestartResult.unavailable);
    }

    when(api.requestRestart).thenAnswer((_) async => refused(code: 500));
    expect(await repository.requestRestart(), HostRestartResult.failed);
  });

  test("the running version comes from a fresh health read", () async {
    when(api.getHealth).thenAnswer(
      (_) async => ApiResponse.success(
        const HealthResponse(healthy: true, version: "2.0.1", filesystemAccessDegraded: false),
      ),
    );
    final loaded = await repository.loadRunningVersion();
    expect(loaded, isA<HostRunningVersionLoaded>().having((it) => it.version, "version", "2.0.1"));

    when(api.getHealth).thenAnswer((_) async => refused(code: 503));
    expect(await repository.loadRunningVersion(), isA<HostRunningVersionFailure>());
  });
}
