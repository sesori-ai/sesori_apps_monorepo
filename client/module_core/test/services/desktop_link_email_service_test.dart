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
    const failure = DesktopLinkEmailUnknownRefusal(status: 500, serverError: "unknown", stackTrace: StackTrace.empty);
    when(repository.send).thenAnswer((_) async => failure);

    final result = await service.send();

    expect(result, isA<DesktopLinkEmailUnexpected>());
    verify(
      () => failureReporter.recordFailure(
        error: failure,
        stackTrace: StackTrace.empty,
        uniqueIdentifier: "desktop_link_email:unexpected",
        fatal: false,
        reason: any(named: "reason"),
        information: any(named: "information"),
      ),
    ).called(1);
    verifyNoEventLogged();
  });

  group("privacy", () {
    const address = "ada@example.com";
    late _MockDesktopLinkEmailApi api;
    late _RecordingLogSink logs;
    late List<Object?> reported;

    setUp(() {
      reported = [];
      when(
        () => failureReporter.recordFailure(
          error: any(named: "error"),
          stackTrace: any(named: "stackTrace"),
          uniqueIdentifier: any(named: "uniqueIdentifier"),
          fatal: any(named: "fatal"),
          reason: any(named: "reason"),
          information: any(named: "information"),
        ),
      ).thenAnswer((invocation) async => reported.addAll(invocation.namedArguments.values));
      api = _MockDesktopLinkEmailApi();
      logs = _RecordingLogSink();
      setLogSink(sink: logs);
      addTearDown(() => setLogSink(sink: const StdoutLogSink()));
      service = DesktopLinkEmailService(
        repository: DesktopLinkEmailRepository(api: api),
        productAnalyticsService: analytics,
        failureReporter: failureReporter,
      );
    });

    // A recognized 502 is a known refusal, so it is logged but not reported.
    for (final (status, body, isReported) in [
      (503, '{"error":"service_unavailable","email":"$address"}', true),
      (502, '{"error":"bad_gateway","email":"$address"}', false),
      (500, "not json, mentions $address", true),
    ]) {
      test("a $status whose body holds an address never logs or reports it", () async {
        when(api.send).thenAnswer(
          (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: status, rawErrorString: body)),
        );

        await service.send();

        expect(reported, isReported ? isNotEmpty : isEmpty);
        expect(reported.map((value) => value.toString()), everyElement(isNot(contains(address))));
        expect(logs.records, isNotEmpty);
        for (final record in logs.records) {
          expect(record.message, isNot(contains(address)));
          expect(record.diagnosticError ?? "", isNot(contains(address)));
        }
      });
    }

    test("a thrown cause that quotes an address is reported with it kept but never rendered", () async {
      const cause = FormatException('Unexpected body {"email":"$address"}');
      when(api.send).thenThrow(cause);

      await service.send();

      expect(reported, contains(isA<DesktopLinkEmailThrown>().having((thrown) => thrown.cause, "cause", same(cause))));
      expect(reported.map((value) => value.toString()), everyElement(isNot(contains(address))));
      expect(logs.records, isNotEmpty);
      for (final record in logs.records) {
        expect(record.message, isNot(contains(address)));
        expect(record.diagnosticError ?? "", isNot(contains(address)));
      }
    });
  });
}

class _MockDesktopLinkEmailApi() extends Mock implements DesktopLinkEmailApi;

class _RecordingLogSink() implements LogSink {
  final List<LogRecord> records = [];

  @override
  void write({required LogRecord record}) => records.add(record);

  @override
  Future<void> flush() async {}
}
