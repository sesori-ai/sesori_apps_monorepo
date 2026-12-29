import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockDesktopUpdateOfferApi() extends Mock implements DesktopUpdateOfferApi;

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockDesktopUpdateOfferApi api;
  late DesktopUpdateOfferRepository repository;

  const offer = DesktopUpdateOffer.ready(
    update: DesktopUpdateVersion(version: "1.11.0", internalBuildNumber: 42),
  );

  ApiResponse<DesktopUpdateOffer> refused({required int code}) =>
      ApiResponse.error(ApiError.nonSuccessCode(errorCode: code, rawErrorString: null));

  setUp(() {
    api = _MockDesktopUpdateOfferApi();
    repository = DesktopUpdateOfferRepository(api: api);
  });

  test("an answer carries the offer", () async {
    when(api.getOffer).thenAnswer((_) async => ApiResponse.success(offer));

    expect(((await repository.load()) as DesktopUpdateOfferLoaded).offer, offer);
  });

  test("a 404 means the bridge has no Desktop update routes", () async {
    when(api.getOffer).thenAnswer((_) async => refused(code: 404));

    expect(await repository.load(), isA<DesktopUpdateOfferUnsupported>());
  });

  test("a 409 means the update is no longer ready", () async {
    when(
      () => api.requestRestart(
        timing: DesktopRestartTiming.whenIdle,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => refused(code: 409));

    expect(
      await repository.requestRestart(
        timing: DesktopRestartTiming.whenIdle,
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isA<DesktopUpdateNotReady>(),
    );
  });

  test("an unreachable Desktop is a failure that keeps its error", () async {
    final error = ApiError.nonSuccessCode(errorCode: 503, rawErrorString: null);
    when(
      () => api.requestRestart(
        timing: DesktopRestartTiming.now,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.error(error));

    final result = await repository.requestRestart(
      timing: DesktopRestartTiming.now,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    expect((result as DesktopUpdateOfferFailure).error, error);
  });

  test("cancelling answers the offer", () async {
    when(() => api.cancelPendingRestart(computer: any(named: "computer")))
        .thenAnswer((_) async => ApiResponse.success(offer));

    expect(
      ((await repository.cancelPendingRestart(
        computer: const OnlyComputer(bridgeId: "bridge"),
      )) as DesktopUpdateOfferLoaded).offer,
      offer,
    );
  });
}
