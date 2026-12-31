import "dart:async";
import "dart:io";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

class _MockIssueReportRepository() extends Mock implements IssueReportRepository;

class _MockAuthSession() extends Mock implements AuthSession;

class _RecordingSink() implements LogSink {
  final List<LogRecord> records = [];

  @override
  void write({required LogRecord record}) => records.add(record);

  @override
  Future<void> flush() async {}
}

class _MockInboxRepository() extends Mock implements InboxRepository;

const _appVersions = IssueReportVersionsAttachment(
  appVersion: "2.0.0",
  os: "iOS 18.2",
  bridgeVersion: null,
  harness: null,
  harnessVersion: null,
);

const _connected = ConnectionStatus.connected(
  config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a"),
  health: HealthResponse(healthy: true, version: "2.0.0", filesystemAccessDegraded: false),
);

const _agentDraft = IssueReportFromAgent(
  computer: OnlyComputer(bridgeId: "bridge-a"),
  todoId: "todo-1",
  title: "Draft title",
  description: "Draft description",
  report: SesoriInboxIssueReport(
    excerpt: "Error: fixture",
    versions: IssueReportVersions(
      bridgeVersion: "2.0.1",
      harness: "claude",
      harnessVersion: "1.2.3",
      os: "macOS 15.1",
    ),
  ),
);

void main() {
  late _MockIssueReportRepository repository;
  late MockProjectRepository projectRepository;
  late MockConnectionService connectionService;
  late _MockInboxRepository inboxRepository;
  late MockProductAnalyticsService analytics;
  late IssueReportService service;

  setUpAll(() {
    registerAllFallbackValues();
    registerFallbackValue(
      const IssueReportSubmitRequest(
        submissionId: "fallback",
        title: "t",
        description: "d",
        source: IssueReportSource.settings,
        platform: DevicePlatform.ios,
        contactAllowed: false,
        contactEmail: null,
        versions: null,
        excerpt: null,
      ),
    );
  });

  setUp(() {
    repository = _MockIssueReportRepository();
    projectRepository = MockProjectRepository();
    connectionService = MockConnectionService();
    inboxRepository = _MockInboxRepository();
    analytics = stubbedProductAnalyticsService();
    when(() => repository.devicePlatform).thenReturn(DevicePlatform.ios);
    when(repository.readAppVersions).thenAnswer((_) async => _appVersions);
    when(() => connectionService.currentStatus).thenReturn(const ConnectionStatus.disconnected());
    service = IssueReportService(
      repository: repository,
      projectRepository: projectRepository,
      connectionService: connectionService,
      authSession: FakeAuthSession(initialState: AuthState.authenticated(user: testAuthUser())),
      inboxRepository: inboxRepository,
      productAnalyticsService: analytics,
    );
  });

  Future<IssueReportSubmitRequest> prepare({
    IssueReportOrigin origin = const IssueReportFromSettings(),
    String title = "Title",
    String description = "Description",
    String? excerpt,
    bool includeVersions = true,
    bool contactAllowed = true,
    String? contactEmail,
  }) => service.prepare(
    origin: origin,
    submissionId: "isr_1",
    title: title,
    description: description,
    excerpt: excerpt,
    includeVersions: includeVersions,
    contactAllowed: contactAllowed,
    contactEmail: contactEmail,
  );

  group("prepare", () {
    test("redacts the connected computer's projects and the sign-in name", () async {
      when(() => connectionService.currentStatus).thenReturn(_connected);
      when(projectRepository.listProjects).thenAnswer(
        (_) async => ApiResponse.success(
          const Projects(
            data: [ProjectSummary(id: "p1", name: "secret-app", path: "/work/secret-app", time: null)],
          ),
        ),
      );

      final request = await prepare(
        title: "  secret-app crashes for testuser ",
        description: "Opened /work/secret-app/lib/main.dart, mail me at a@b.example",
      );

      expect(request.title, "<project-1> crashes for <user>");
      expect(request.description, "Opened <project-1>/lib/main.dart, mail me at <email>");
      expect(request.submissionId, "isr_1");
      expect(request.source, IssueReportSource.settings);
      expect(request.platform, DevicePlatform.ios);
      expect(request.contactAllowed, isTrue);
      expect(request.versions, _appVersions);
      expect(request.excerpt, isNull);
    });

    test("applies only the patterns and the sign-in name with no computer connected", () async {
      final request = await prepare(description: "Token ghp_abcdefghijklmnopqrstuvwxyz0123456789 in /Users/alex/x");

      expect(request.description, "Token <secret> in ~/x");
      verifyNever(projectRepository.listProjects);
    });

    test("keeps a title within the server's limit when a placeholder makes it longer", () async {
      // 195 characters; each address grows by one as <email>.
      final request = await prepare(title: ("a@b.co " * 28).trim());

      expect(request.title.length, issueReportTitleMaxLength);
      expect(request.title, startsWith("<email> <email>"));
    });

    test("keeps a typed address as it is, while the text's addresses are replaced", () async {
      final request = await prepare(description: "From testuser@b.example", contactEmail: " testuser@b.example ");

      expect(request.description, "From <email>");
      expect(request.contactEmail, "testuser@b.example");
      expect((await prepare(contactEmail: "  ")).contactEmail, isNull);
      expect((await prepare(contactAllowed: false, contactEmail: "a@b.example")).contactEmail, isNull);
    });

    test("leaves out unticked versions and a blank excerpt", () async {
      final request = await prepare(origin: _agentDraft, excerpt: "  ", includeVersions: false);

      expect(request.versions, isNull);
      expect(request.excerpt, isNull);
      expect(request.source, IssueReportSource.agent);
    });

    test("an agent draft attaches its computer's versions beside the app's", () async {
      final request = await prepare(origin: _agentDraft, excerpt: "Error: fixture\n");

      expect(
        request.versions,
        const IssueReportVersionsAttachment(
          appVersion: "2.0.0",
          os: "iOS 18.2; computer: macOS 15.1",
          bridgeVersion: "2.0.1",
          harness: "claude",
          harnessVersion: "1.2.3",
        ),
      );
      expect(request.excerpt, "Error: fixture\n");
    });
  });

  test("asks for an address only when the auth server says the account has none", () async {
    final sink = _RecordingSink();
    setLogSink(sink: sink);
    addTearDown(() => setLogSink(sink: const StdoutLogSink()));
    for (final (lookup, asks) in [
      (() async => testAuthUser(), true),
      (() async => testAuthUser().copyWith(email: "a@b.example"), false),
      (() async => null, false),
      (() => Future<AuthUser?>.error(const FormatException("malformed body", "maya@example.com")), false),
    ]) {
      final session = _MockAuthSession();
      when(session.getCurrentUser).thenAnswer((_) => lookup());
      final service = IssueReportService(
        repository: repository,
        projectRepository: projectRepository,
        connectionService: connectionService,
        authSession: session,
        inboxRepository: inboxRepository,
        productAnalyticsService: analytics,
      );
      expect(await service.accountHasNoEmail(), asks);
    }
    final record = sink.records.single;
    expect(record.diagnosticError, "FormatException");
    expect(record.stackTrace, isNotNull);
    expect(record.formatted, isNot(contains("maya")));
  });

  test("accepts exactly the addresses the auth server does", () {
    for (final email in ["maya@example.com", "o'neil+x@a-b.co.uk", "a_b.c@x.io", "${"a" * 242}@example.com"]) {
      expect(isIssueReportContactEmail(email: email), isTrue, reason: email);
    }
    for (final email in ["maya", "maya@example", "a b@x.io", ".a@x.io", "a..b@x.io", "a.@x.io", "ä@x.io", "a@x.c"]) {
      expect(isIssueReportContactEmail(email: email), isFalse, reason: email);
    }
    expect(isIssueReportContactEmail(email: "${"a" * 243}@example.com"), isFalse);
  });

  group("send", () {
    test("logs a failure without the typed address", () async {
      when(() => repository.submit(request: any(named: "request"))).thenThrow(
        ApiError.nonSuccessCode(errorCode: 400, rawErrorString: null),
      );
      final request = await prepare(contactEmail: "maya@example.com");
      final printed = <String>[];
      await runZoned(
        () => service.send(origin: const IssueReportFromSettings(), request: request),
        zoneSpecification: ZoneSpecification(print: (_, _, _, line) => printed.add(line)),
      );
      expect(printed.join(), allOf(contains("Failed to send an issue report"), isNot(contains("maya"))));
    });

    const request = IssueReportSubmitRequest(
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

    test("a completed submit counts as sent", () async {
      when(() => repository.submit(request: any(named: "request"))).thenAnswer((_) async {});

      expect(await service.send(origin: const IssueReportFromSettings(), request: request), isA<IssueReportSent>());
      verifyZeroInteractions(inboxRepository);
    });

    group("from an agent's To-do", () {
      const sentOutcome = SesoriTodoOutcome.done(note: IssueReportService.sentTodoNote);

      test("settles the To-do once the report was sent", () async {
        when(() => repository.submit(request: any(named: "request"))).thenAnswer((_) async {});
        when(
          () => inboxRepository.settleTodo(
            computer: any(named: "computer"),
            todoId: "todo-1",
            outcome: sentOutcome,
          ),
        ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.accepted()));

        expect(await service.send(origin: _agentDraft, request: request), isA<IssueReportSent>());
        verify(
          () => inboxRepository.settleTodo(
            computer: any(named: "computer"),
            todoId: "todo-1",
            outcome: sentOutcome,
          ),
        ).called(1);
        final reported = verify(
          () => analytics.logEvent(
            event: captureAny(named: "event"),
            occurredAtUtc: any(named: "occurredAtUtc"),
          ),
        ).captured;
        expect(reported, [const ProductAnalyticsEvent.inboxTodoFinished(outcome: AnalyticsInboxTodoOutcome.done)]);
      });

      test("still counts as sent when the To-do cannot settle", () async {
        when(() => repository.submit(request: any(named: "request"))).thenAnswer((_) async {});
        when(
          () => inboxRepository.settleTodo(
            computer: any(named: "computer"),
            todoId: "todo-1",
            outcome: sentOutcome,
          ),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

        expect(await service.send(origin: _agentDraft, request: request), isA<IssueReportSent>());
      });

      test("leaves the To-do open when the report failed", () async {
        when(() => repository.submit(request: any(named: "request"))).thenThrow(ApiError.generic());

        expect(await service.send(origin: _agentDraft, request: request), isA<IssueReportSendFailed>());
        verifyZeroInteractions(inboxRepository);
      });
    });

    for (final (error, failure) in [
      (ApiError.nonSuccessCode(errorCode: 429, rawErrorString: null), IssueReportSendFailure.rateLimited),
      (ApiError.nonSuccessCode(errorCode: 400, rawErrorString: null), IssueReportSendFailure.rejected),
      (ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null), IssueReportSendFailure.serverError),
      (ApiError.nonSuccessCode(errorCode: 503, rawErrorString: null), IssueReportSendFailure.serverError),
      (ApiError.dartHttpClient(const SocketException("offline")), IssueReportSendFailure.unavailable),
      (ApiError.dartHttpClient(TimeoutException("slow")), IssueReportSendFailure.unavailable),
      (ApiError.generic(), IssueReportSendFailure.unavailable),
    ]) {
      test("maps $error to $failure", () async {
        when(() => repository.submit(request: any(named: "request"))).thenThrow(error);

        final result = await service.send(origin: const IssueReportFromSettings(), request: request);

        expect(result, isA<IssueReportSendFailed>().having((failed) => failed.failure, "failure", failure));
      });
    }
  });
}
