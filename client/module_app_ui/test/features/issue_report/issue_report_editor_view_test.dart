import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../support/voice_input_fixture.dart";

class _MockIssueReportService() extends Mock implements IssueReportService;

const _versions = IssueReportVersionsAttachment(
  appVersion: "2.0.0",
  os: "iOS 18.2",
  bridgeVersion: "1.4.0",
  harness: "codex",
  harnessVersion: "0.50.0",
);

IssueReportSubmitRequest _request({required String submissionId}) => IssueReportSubmitRequest(
  submissionId: submissionId,
  title: "Sessions vanish in <project-1>",
  description: "Opened ~/x and the list went empty.",
  source: IssueReportSource.settings,
  platform: DevicePlatform.ios,
  contactAllowed: true,
  contactEmail: null,
  versions: _versions,
  excerpt: null,
);

void main() {
  late _MockIssueReportService service;
  late int doneCalls;

  setUpAll(() {
    registerFallbackValue(const IssueReportFromSettings());
    registerFallbackValue(_request(submissionId: "fallback"));
  });

  setUp(() {
    service = _MockIssueReportService();
    doneCalls = 0;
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

  Future<void> pumpEditor({
    required WidgetTester tester,
    IssueReportOrigin origin = const IssueReportFromSettings(),
    String? spoken,
    bool isOffline = false,
  }) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.dark),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (_, child) => spoken == null && !isOffline
            ? child ?? const SizedBox()
            : voiceFieldsFixture(spoken: spoken, child: child ?? const SizedBox()),
        home: Scaffold(
          body: BlocProvider(
            // A new report each time.
            key: UniqueKey(),
            create: (_) => IssueReportCubit(service: service, origin: origin),
            child: IssueReportEditorView(
              chrome: SettingsPageInWindowSubpage(title: "Report an issue", onBack: () {}),
              onDone: () => doneCalls++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillAndSend({required WidgetTester tester}) async {
    await tester.enterText(find.byKey(const Key("issue-report-title")), "Sessions vanish");
    await tester.enterText(find.byKey(const Key("issue-report-description")), "The list went empty.");
    await tester.tap(find.byKey(const Key("issue-report-send")));
    await tester.pumpAndSettle();
  }

  testWidgets("an empty Send says what is missing instead of doing nothing", (tester) async {
    await pumpEditor(tester: tester);

    await tester.tap(find.byKey(const Key("issue-report-send")));
    await tester.pumpAndSettle();

    expect(find.text("Add a title."), findsOneWidget);
    expect(find.text("Describe what happened."), findsOneWidget);
    expect(find.text("Send this report?"), findsNothing);
  });

  testWidgets("the description is spoken, never the title or the log excerpt, and Send waits for the words", (
    tester,
  ) async {
    await pumpEditor(
      tester: tester,
      spoken: "It went empty.",
      origin: const IssueReportFromAgent(
        bridgeId: "bridge-a",
        todoId: "todo-1",
        title: "Sessions vanish",
        description: "Opened the list.",
        report: SesoriInboxIssueReport(
          excerpt: "Error: fixture",
          versions: IssueReportVersions(bridgeVersion: "2.0.1", harness: "claude", harnessVersion: null, os: "macOS"),
        ),
      ),
    );
    expect(find.byKey(const Key("issue-report-excerpt")), findsOneWidget);
    expect(find.byKey(const ValueKey("voice-field-microphone")), findsOneWidget);

    final gesture = await holdMicrophone(
      tester: tester,
      field: find.byKey(const Key("issue-report-description")),
    );
    await tester.tap(find.byKey(const Key("issue-report-send")));
    await tester.pump();
    expect(find.text("Finish recording first."), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    expect(find.text("Opened the list. It went empty."), findsOneWidget);
    expect(find.text("Send this report?"), findsNothing);

    await tester.tap(find.byKey(const Key("issue-report-send")));
    await tester.pumpAndSettle();
    verify(
      () => service.prepare(
        origin: any(named: "origin"),
        submissionId: any(named: "submissionId"),
        title: "Sessions vanish",
        description: "Opened the list. It went empty.",
        excerpt: any(named: "excerpt"),
        includeVersions: any(named: "includeVersions"),
        contactAllowed: any(named: "contactAllowed"),
        contactEmail: null,
      ),
    ).called(1);
  });

  const agentReport = SesoriInboxIssueReport(
    excerpt: "Error: fixture",
    versions: IssueReportVersions(bridgeVersion: "2.0.1", harness: "claude", harnessVersion: null, os: "macOS"),
  );
  for (final (description, first, second) in const [
    ("from Settings", IssueReportFromSettings(), IssueReportFromSettings()),
    (
      "of an agent",
      IssueReportFromAgent(
        bridgeId: "bridge-a",
        todoId: "todo-1",
        title: "Lost",
        description: "Opened it.",
        report: agentReport,
      ),
      IssueReportFromAgent(
        bridgeId: "bridge-a",
        todoId: "todo-2",
        title: "Frozen",
        description: "Closed it.",
        report: agentReport,
      ),
    ),
    (
      "of an agent, opened again,",
      IssueReportFromAgent(
        bridgeId: "bridge-a",
        todoId: "todo-1",
        title: "Lost",
        description: "Opened it.",
        report: agentReport,
      ),
      IssueReportFromAgent(
        bridgeId: "bridge-a",
        todoId: "todo-1",
        title: "Lost",
        description: "Opened it.",
        report: agentReport,
      ),
    ),
  ]) {
    testWidgets("words for a closed report $description never go into the next one", (tester) async {
      await pumpEditor(tester: tester, spoken: "It went empty.", origin: first);
      final gesture = await holdMicrophone(tester: tester, field: find.byKey(const Key("issue-report-description")));
      await pumpEditor(tester: tester, spoken: "It went empty.", origin: second);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.textContaining("It went empty."), findsNothing);
      expect(find.text("Copy text"), findsOneWidget);
    });
  }

  testWidgets("a recording that can't be written out stays in reach once its report closed, never in the next one", (
    tester,
  ) async {
    for (final closesWhileRecording in [true, false]) {
      await pumpEditor(tester: tester, isOffline: true);
      final gesture = await holdMicrophone(tester: tester, field: find.byKey(const Key("issue-report-description")));
      if (!closesWhileRecording) {
        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.text("Recording saved"), findsOneWidget);
      }
      await pumpEditor(tester: tester, isOffline: true);
      if (closesWhileRecording) await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text("Recording saved"), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key("issue-report-description")),
          matching: find.text("Recording saved"),
        ),
        findsNothing,
      );
      await tester.tap(find.text("Discard"));
      await tester.pumpAndSettle();
      expect(find.text("Recording saved"), findsNothing);
      await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    }
  });

  testWidgets("shows the versions attachment ticked, and the contact box unticked", (tester) async {
    await pumpEditor(tester: tester);

    expect(find.textContaining("2.0.0", findRichText: true), findsOneWidget);
    expect(find.textContaining("codex 0.50.0", findRichText: true), findsOneWidget);
    expect(find.text("Error excerpt"), findsNothing);
    expect(find.text("Your report goes to the Sesori team with your account."), findsOneWidget);
  });

  testWidgets("confirms the redacted payload, sends it, and closes from the sent panel", (tester) async {
    when(
      () => service.send(
        origin: any(named: "origin"),
        request: any(named: "request"),
      ),
    ).thenAnswer((_) async => const IssueReportSent());
    await pumpEditor(tester: tester);

    await fillAndSend(tester: tester);

    final confirmation = find.byKey(const Key("issue-report-confirmation"));
    expect(confirmation, findsOneWidget);
    expect(find.descendant(of: confirmation, matching: find.text("Sessions vanish in <project-1>")), findsOneWidget);
    expect(find.descendant(of: confirmation, matching: find.text("You may email me")), findsOneWidget);
    expect(find.descendant(of: confirmation, matching: find.text("iOS")), findsOneWidget);

    await tester.tap(find.byKey(const Key("issue-report-confirm-send")));
    await tester.pumpAndSettle();

    final sent = verify(
      () => service.send(
        origin: any(named: "origin"),
        request: captureAny(named: "request"),
      ),
    ).captured.single;
    expect((sent as IssueReportSubmitRequest).title, "Sessions vanish in <project-1>");
    expect(find.text("Report sent"), findsOneWidget);

    await tester.tap(find.byKey(const Key("issue-report-done")));
    expect(doneCalls, 1);
  });

  testWidgets("Keep editing returns to the draft without sending", (tester) async {
    await pumpEditor(tester: tester);
    await fillAndSend(tester: tester);

    await tester.tap(find.byKey(const Key("issue-report-confirm-back")));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("issue-report-confirmation")), findsNothing);
    expect(find.text("Sessions vanish"), findsOneWidget);
    verifyNever(
      () => service.send(
        origin: any(named: "origin"),
        request: any(named: "request"),
      ),
    );
  });

  testWidgets("a failed send keeps the draft and says why", (tester) async {
    when(
      () => service.send(
        origin: any(named: "origin"),
        request: any(named: "request"),
      ),
    ).thenAnswer((_) async => const IssueReportSendFailed(failure: IssueReportSendFailure.rateLimited));
    await pumpEditor(tester: tester);
    await fillAndSend(tester: tester);

    await tester.tap(find.byKey(const Key("issue-report-confirm-send")));
    await tester.pumpAndSettle();

    expect(find.text("You've sent several reports in the last hour. Try again later."), findsOneWidget);
    expect(find.text("Sessions vanish"), findsOneWidget);
    expect(find.text("The list went empty."), findsOneWidget);
  });

  for (final (failure, message) in [
    (IssueReportSendFailure.serverError, "The report wasn't sent because of a problem on our side. Try again later."),
    (IssueReportSendFailure.unavailable, "The report wasn't sent. Check your connection and try again."),
  ]) {
    testWidgets("a $failure send says so and keeps the draft", (tester) async {
      when(
        () => service.send(
          origin: any(named: "origin"),
          request: any(named: "request"),
        ),
      ).thenAnswer((_) async => IssueReportSendFailed(failure: failure));
      await pumpEditor(tester: tester);
      await fillAndSend(tester: tester);

      await tester.tap(find.byKey(const Key("issue-report-confirm-send")));
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(find.text("Sessions vanish"), findsOneWidget);
    });
  }

  group("an account without an address", () {
    const field = Key("issue-report-contact-email");
    late List<String?> typed;

    setUp(() {
      typed = [];
      when(service.accountHasNoEmail).thenAnswer((_) async => true);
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
      ).thenAnswer((invocation) async {
        final email = switch (invocation.namedArguments[#contactEmail]) {
          final String email when email.isNotEmpty => email,
          _ => null,
        };
        typed.add(email);
        return _request(submissionId: "isr_1").copyWith(contactEmail: email);
      });
    });

    testWidgets("is asked for one once contact is ticked, and sees it on the confirmation", (tester) async {
      await pumpEditor(tester: tester);
      expect(find.byKey(field), findsNothing);
      await tester.tap(find.byKey(const Key("issue-report-contact")));
      await tester.pumpAndSettle();
      expect(find.text("Your email address"), findsOneWidget);
      expect(
        find.text("Your account has no email address, so we can only answer if you add one here."),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(field), "maya@example");
      await fillAndSend(tester: tester);
      expect(find.text("Please enter a valid email"), findsOneWidget);
      expect(typed, isEmpty, reason: "nothing was prepared");
      expect(find.text("maya@example"), findsOneWidget);
      expect(find.text("The list went empty."), findsOneWidget);

      await tester.enterText(find.byKey(field), "maya@example.com");
      await fillAndSend(tester: tester);
      expect(typed, ["maya@example.com"]);
      expect(find.text("You may email me at maya@example.com"), findsOneWidget);
    });

    testWidgets("may leave it empty, and a hidden mistyped one holds nothing up", (tester) async {
      await pumpEditor(tester: tester);
      await tester.tap(find.byKey(const Key("issue-report-contact")));
      await tester.pumpAndSettle();
      await fillAndSend(tester: tester);
      expect(find.text("No email address given"), findsOneWidget);
      await tester.tap(find.byKey(const Key("issue-report-confirm-back")));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(field), "maya");
      await tester.tap(find.byKey(const Key("issue-report-contact")));
      await tester.pumpAndSettle();
      expect(find.byKey(field), findsNothing);
      await fillAndSend(tester: tester);
      expect(find.byKey(const Key("issue-report-confirmation")), findsOneWidget);
      expect(typed, hasLength(2));
    });
  });

  testWidgets("the confirmation lists the excerpt and the denied contact when present", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.dark),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: IssueReportConfirmation(
              request: _request(
                submissionId: "isr_1",
              ).copyWith(excerpt: "Error: <secret> rejected", contactAllowed: false, versions: null),
              accountHasNoEmail: true,
              onSend: () {},
              onBack: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text("Error: <secret> rejected"), findsOneWidget);
    expect(find.text("Don't email me"), findsOneWidget);
    expect(find.text("Versions"), findsNothing);
  });
}
