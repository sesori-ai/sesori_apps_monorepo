import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockIssueReportService() extends Mock implements IssueReportService;

const _versions = IssueReportVersionsAttachment(
  appVersion: "2.0.0",
  os: "iOS 18.2",
  bridgeVersion: null,
  harness: null,
  harnessVersion: null,
);

IssueReportSubmitRequest _request({required String submissionId}) => IssueReportSubmitRequest(
  submissionId: submissionId,
  title: "Redacted title",
  description: "Redacted description",
  source: IssueReportSource.settings,
  platform: DevicePlatform.ios,
  contactAllowed: false,
  contactEmail: null,
  versions: _versions,
  excerpt: null,
);

void main() {
  late _MockIssueReportService service;

  setUpAll(() {
    registerFallbackValue(const IssueReportFromSettings());
    registerFallbackValue(_request(submissionId: "fallback"));
  });

  setUp(() {
    service = _MockIssueReportService();
    when(() => service.readVersions(origin: any(named: "origin"))).thenAnswer((_) async => _versions);
    when(service.accountHasNoEmail).thenAnswer((_) async => false);
    when(
      () => service.prepare(
        origin: any(named: "origin"),
        submissionId: any(named: "submissionId"),
        title: any(named: "title"),
        description: any(named: "description"),
        excerpt: any(named: "excerpt"),
        includeVersions: any(named: "includeVersions"),
        contactAllowed: any(named: "contactAllowed"),
        contactEmail: any(named: "contactEmail"),
      ),
    ).thenAnswer((invocation) async => _request(submissionId: invocation.namedArguments[#submissionId] as String));
  });

  IssueReportCubit settingsCubit() => IssueReportCubit(service: service, origin: const IssueReportFromSettings());

  test("a Settings report starts empty, versions ticked, contact unticked, and reads the versions", () async {
    final cubit = settingsCubit();
    addTearDown(cubit.close);

    expect(cubit.state.title, isEmpty);
    expect(cubit.state.excerpt, isNull);
    expect(cubit.state.includeVersions, isTrue);
    expect(cubit.state.includeExcerpt, isFalse);
    expect(cubit.state.contactAllowed, isFalse);
    expect(cubit.state.submissionId, startsWith("isr_"));
    await pumpEventQueue();
    expect(cubit.state.versions, _versions);
  });

  test("an agent draft opens pre-filled, its excerpt unticked and its To-do id as submission id", () {
    final cubit = IssueReportCubit(
      service: service,
      origin: const IssueReportFromAgent(
        computer: OnlyComputer(bridgeId: "bridge-a"),
        todoId: "todo-1",
        title: "Draft title",
        description: "Draft description",
        report: SesoriInboxIssueReport(
          excerpt: "Error: fixture",
          versions: IssueReportVersions(bridgeVersion: "2.0.1", harness: "claude", harnessVersion: null, os: "macOS"),
        ),
      ),
    );
    addTearDown(cubit.close);

    expect(cubit.state.submissionId, "todo-1");
    expect(cubit.state.title, "Draft title");
    expect(cubit.state.description, "Draft description");
    expect(cubit.state.excerpt, "Error: fixture");
    expect(cubit.state.includeExcerpt, isFalse);
  });

  test("review prepares the payload from the edits, and send delivers exactly it", () async {
    final cubit = settingsCubit();
    addTearDown(cubit.close);
    when(
      () => service.send(
        origin: any(named: "origin"),
        request: any(named: "request"),
      ),
    ).thenAnswer((_) async => const IssueReportSent());

    cubit
      ..updateTitle(title: "Title")
      ..updateDescription(description: "Description")
      ..setIncludeVersions(include: false)
      ..setContactAllowed(allowed: true);
    await cubit.review();

    verify(
      () => service.prepare(
        origin: const IssueReportFromSettings(),
        submissionId: cubit.state.submissionId,
        title: "Title",
        description: "Description",
        excerpt: null,
        includeVersions: false,
        contactAllowed: true,
        contactEmail: null,
      ),
    ).called(1);
    final confirming = cubit.state.send;
    expect(confirming, isA<IssueReportConfirming>());

    await cubit.send();

    final request = (confirming as IssueReportConfirming).request;
    verify(() => service.send(origin: const IssueReportFromSettings(), request: request)).called(1);
    expect(cubit.state.send, isA<IssueReportSentStatus>());
  });

  test("a typed address goes along only while the account has none and contact is allowed", () async {
    when(service.accountHasNoEmail).thenAnswer((_) async => true);
    final cubit = settingsCubit();
    addTearDown(cubit.close);
    await pumpEventQueue();
    cubit
      ..setContactAllowed(allowed: true)
      ..updateContactEmail(email: "maya@example.com");
    expect(cubit.state.asksForContactEmail, isTrue);
    await cubit.review();
    cubit
      ..cancelReview()
      ..setContactAllowed(allowed: false);
    await cubit.review();

    verify(service.accountHasNoEmail).called(1);
    expect(
      verify(
        () => service.prepare(
          origin: any(named: "origin"),
          submissionId: any(named: "submissionId"),
          title: any(named: "title"),
          description: any(named: "description"),
          excerpt: any(named: "excerpt"),
          includeVersions: any(named: "includeVersions"),
          contactAllowed: any(named: "contactAllowed"),
          contactEmail: captureAny(named: "contactEmail"),
        ),
      ).captured,
      ["maya@example.com", null],
    );
  });

  test("a failed send keeps the draft and the submission id for the retry", () async {
    final cubit = settingsCubit();
    addTearDown(cubit.close);
    when(
      () => service.send(
        origin: any(named: "origin"),
        request: any(named: "request"),
      ),
    ).thenAnswer((_) async => const IssueReportSendFailed(failure: IssueReportSendFailure.rateLimited));
    cubit
      ..updateTitle(title: "Title")
      ..updateDescription(description: "Description");
    final submissionId = cubit.state.submissionId;

    await cubit.review();
    await cubit.send();

    expect(
      cubit.state.send,
      isA<IssueReportFailed>().having((failed) => failed.failure, "failure", IssueReportSendFailure.rateLimited),
    );
    expect(cubit.state.title, "Title");
    expect(cubit.state.description, "Description");

    when(
      () => service.send(
        origin: any(named: "origin"),
        request: any(named: "request"),
      ),
    ).thenAnswer((_) async => const IssueReportSent());
    await cubit.review();
    await cubit.send();

    expect(cubit.state.send, isA<IssueReportSentStatus>());
    final sent = verify(
      () => service.send(
        origin: any(named: "origin"),
        request: captureAny(named: "request"),
      ),
    ).captured;
    expect(sent.map((request) => (request as IssueReportSubmitRequest).submissionId), [submissionId, submissionId]);
  });

  test("a failed preparation is a failure the editor shows", () async {
    final cubit = settingsCubit();
    addTearDown(cubit.close);
    when(
      () => service.prepare(
        origin: any(named: "origin"),
        submissionId: any(named: "submissionId"),
        title: any(named: "title"),
        description: any(named: "description"),
        excerpt: any(named: "excerpt"),
        includeVersions: any(named: "includeVersions"),
        contactAllowed: any(named: "contactAllowed"),
        contactEmail: any(named: "contactEmail"),
      ),
    ).thenThrow(StateError("no version"));

    await cubit.review();

    expect(
      cubit.state.send,
      isA<IssueReportFailed>().having((failed) => failed.failure, "failure", IssueReportSendFailure.unavailable),
    );
  });

  test("cancelling the confirmation returns to editing; edits are refused while sending", () async {
    final cubit = settingsCubit();
    addTearDown(cubit.close);
    final pending = Completer<IssueReportSendResult>();
    when(
      () => service.send(
        origin: any(named: "origin"),
        request: any(named: "request"),
      ),
    ).thenAnswer((_) => pending.future);
    cubit.updateTitle(title: "Title");

    await cubit.review();
    cubit.cancelReview();
    expect(cubit.state.send, isA<IssueReportEditing>());

    await cubit.review();
    final sending = cubit.send();
    expect(cubit.state.send, isA<IssueReportSending>());
    cubit.updateTitle(title: "Changed");
    expect(cubit.state.title, "Title");

    pending.complete(const IssueReportSent());
    await sending;
    expect(cubit.state.send, isA<IssueReportSentStatus>());
  });
}
