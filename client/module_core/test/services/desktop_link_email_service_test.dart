import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

class _MockDesktopLinkEmailRepository() extends Mock implements DesktopLinkEmailRepository;

void main() {
  late _MockDesktopLinkEmailRepository repository;
  late MockProductAnalyticsService analytics;
  late MockFailureReporter failureReporter;
  late DesktopLinkEmailService service;

  setUpAll(registerAllFallbackValues);

  setUp(() {
    repository = _MockDesktopLinkEmailRepository();
    analytics = stubbedProductAnalyticsService();
    failureReporter = MockFailureReporter();
    when(
      () => failureReporter.recordFailure(
        error: any(named: "error"),
        stackTrace: any(named: "stackTrace"),
        uniqueIdentifier: any(named: "uniqueIdentifier"),
        fatal: any(named: "fatal"),
        reason: any(named: "reason"),
        information: any(named: "information"),
      ),
    ).thenAnswer((_) async {});
    service = DesktopLinkEmailService(
      repository: repository,
      productAnalyticsService: analytics,
      failureReporter: failureReporter,
    );
  });

  void verifyNoFailureReported() => verifyNever(
    () => failureReporter.recordFailure(
      error: any(named: "error"),
      stackTrace: any(named: "stackTrace"),
      uniqueIdentifier: any(named: "uniqueIdentifier"),
      fatal: any(named: "fatal"),
      reason: any(named: "reason"),
      information: any(named: "information"),
    ),
  );

  void verifyNoEventLogged() => verifyNever(
    () => analytics.logEvent(
      event: any(named: "event"),
      occurredAtUtc: any(named: "occurredAtUtc"),
    ),
  );

  test("a sent email logs desktop_link_emailed and returns the address", () async {
    when(repository.send).thenAnswer((_) async => const DesktopLinkEmailSent(email: "ada@example.com"));

    final result = await service.send();

    expect(result, isA<DesktopLinkEmailSent>().having((sent) => sent.email, "email", "ada@example.com"));
    verify(
      () => analytics.logEvent(
        event: const ProductAnalyticsEvent.desktopLinkEmailed(),
        occurredAtUtc: any(named: "occurredAtUtc"),
      ),
    ).called(1);
    verifyNoFailureReported();
  });

  for (final reason in DesktopLinkEmailNotSentReason.values) {
    test("a send not made for ${reason.name} logs no event and reports nothing", () async {
      when(repository.send).thenAnswer((_) async => DesktopLinkEmailNotSent(reason: reason));

      final result = await service.send();

      expect(result, isA<DesktopLinkEmailNotSent>().having((notSent) => notSent.reason, "reason", reason));
      verifyNoEventLogged();
      verifyNoFailureReported();
    });
  }

  test("an unexpected answer is reported as a handled failure and logs no event", () async {
    final error = ApiError.nonSuccessCode(errorCode: 500, rawErrorString: '{"error":"internal_server_error"}');
    when(repository.send).thenAnswer(
      (_) async => DesktopLinkEmailUnexpected(error: error, stackTrace: StackTrace.empty),
    );

    final result = await service.send();

    expect(result, isA<DesktopLinkEmailUnexpected>());
    verify(
      () => failureReporter.recordFailure(
        error: error,
        stackTrace: StackTrace.empty,
        uniqueIdentifier: "desktop_link_email:unexpected",
        fatal: false,
        reason: any(named: "reason"),
        information: any(named: "information"),
      ),
    ).called(1);
    verifyNoEventLogged();
  });
}
