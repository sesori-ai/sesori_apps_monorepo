import "dart:async";
import "dart:io";

import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart" show AppLocalizations;
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/core/di/injection.dart";
import "package:sesori_mobile/features/sesori/onboarding/bridge_onboarding.dart" show DesktopLinkEmailAction;
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../helpers/test_helpers.dart";

/// The connect screen's "Email me the link", through the real api,
/// repository, service and cubit against a fake authenticated HTTP client:
/// each server answer shows as the user would see it.
void main() {
  late MockAuthenticatedHttpApiClient client;
  late MockProductAnalyticsService analytics;
  late MockFailureReporter failureReporter;

  setUpAll(registerAllFallbackValues);

  setUp(() {
    client = MockAuthenticatedHttpApiClient();
    analytics = MockProductAnalyticsService();
    stubProductAnalyticsService(service: analytics);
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
    getIt.registerSingleton<DesktopLinkEmailService>(
      DesktopLinkEmailService(
        repository: DesktopLinkEmailRepository(api: DesktopLinkEmailApi(client: client)),
        productAnalyticsService: analytics,
        failureReporter: failureReporter,
      ),
    );
  });

  tearDown(getIt.reset);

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

  void verifyPosted({required int times}) => verify(
    () => client.post<DesktopLinkEmailApiResponse>(
      any(),
      fromJson: any(named: "fromJson"),
      headers: any(named: "headers"),
      body: any(named: "body"),
      contentType: any(named: "contentType"),
      logBody: any(named: "logBody"),
    ),
  ).called(times);

  /// A 2xx whose decoded body is [json]; null is an empty body, which the
  /// shared client hands to the parser outside its parse guard.
  void succeed({required Object? json}) => whenPost().thenAnswer((invocation) async {
    final fromJson = invocation.namedArguments[#fromJson] as DesktopLinkEmailApiResponse Function(dynamic);
    return ApiResponse.success(fromJson(json));
  });

  void answer(ApiResponse<DesktopLinkEmailApiResponse> response) => whenPost().thenAnswer((_) async => response);

  void refuse({required int status, required String body}) =>
      answer(ApiResponse.error(ApiError.nonSuccessCode(errorCode: status, rawErrorString: body)));

  Future<void> pumpAction(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: Padding(padding: EdgeInsets.all(24), child: DesktopLinkEmailAction()),
        ),
      ),
    );
  }

  Future<void> tapEmail(WidgetTester tester) async {
    await tester.tap(find.byType(PregoButtonsSolid));
    await tester.pumpAndSettle();
  }

  bool isLoading(WidgetTester tester) => tester.widget<PregoButtonsSolid>(find.byType(PregoButtonsSolid)).isLoading;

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

  testWidgets("idle, the button is ready and nothing is said yet", (tester) async {
    await pumpAction(tester);

    expect(find.text("Email me the link"), findsOneWidget);
    expect(isLoading(tester), isFalse);
    expect(find.byType(PregoInlineAlertsNotifications), findsNothing);
  });

  testWidgets("while sending the button waits and a second tap sends nothing more", (tester) async {
    final pending = Completer<ApiResponse<DesktopLinkEmailApiResponse>>();
    whenPost().thenAnswer((_) => pending.future);
    await pumpAction(tester);

    await tester.tap(find.byType(PregoButtonsSolid));
    await tester.pump();
    expect(isLoading(tester), isTrue);
    await tester.tap(find.byType(PregoButtonsSolid), warnIfMissed: false);
    await tester.pump();

    pending.complete(ApiResponse.success(const DesktopLinkEmailApiResponse(email: "ada@example.com")));
    await tester.pumpAndSettle();
    expect(isLoading(tester), isFalse);
    verifyPosted(times: 1);
  });

  testWidgets("a sent email names the address and logs desktop_link_emailed", (tester) async {
    succeed(json: {"email": "ada@example.com"});
    await pumpAction(tester);

    await tapEmail(tester);

    expect(find.text("Email sent"), findsOneWidget);
    expect(find.text("We sent the link to ada@example.com. Open it on your computer."), findsOneWidget);
    verify(
      () => analytics.logEvent(
        event: const ProductAnalyticsEvent.desktopLinkEmailed(),
        occurredAtUtc: any(named: "occurredAtUtc"),
      ),
    ).called(1);
    verifyNoFailureReported();
  });

  for (final (description, status, errorBody, title, body) in [
    (
      "an account without an email",
      409,
      '{"error":"account_email_missing"}',
      "No email on your account",
      "Your account has no email address to send to. Send or copy the link above instead.",
    ),
    (
      "the daily limit",
      429,
      '{"error":"quota_exceeded","service":"desktop_link_email"}',
      "Daily limit reached",
      "You can't get more emails with the link today. Try again tomorrow, or send or copy the link above.",
    ),
    (
      "an email provider failure",
      502,
      '{"error":"bad_gateway"}',
      "Couldn't send the email",
      "Something went wrong. Try again in a moment.",
    ),
  ]) {
    testWidgets("$description says why, logs no event and reports nothing", (tester) async {
      refuse(status: status, body: errorBody);
      await pumpAction(tester);

      await tapEmail(tester);

      expect(find.text(title), findsOneWidget);
      expect(find.text(body), findsOneWidget);
      verifyNever(
        () => analytics.logEvent(
          event: any(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      );
      verifyNoFailureReported();
    });
  }

  testWidgets("a network failure says the email could not be sent", (tester) async {
    answer(ApiResponse.error(ApiError.dartHttpClient(const SocketException("offline"))));
    await pumpAction(tester);

    await tapEmail(tester);

    expect(find.text("Couldn't send the email"), findsOneWidget);
    verifyNoFailureReported();
  });

  testWidgets("an answer the app does not know is reported and still answers the tap", (tester) async {
    refuse(status: 500, body: '{"error":"internal_server_error"}');
    await pumpAction(tester);

    await tapEmail(tester);

    expect(find.text("Couldn't send the email"), findsOneWidget);
    verify(
      () => failureReporter.recordFailure(
        error: any(named: "error"),
        stackTrace: any(named: "stackTrace"),
        uniqueIdentifier: "desktop_link_email:unexpected",
        fatal: false,
        reason: any(named: "reason"),
        information: any(named: "information"),
      ),
    ).called(1);
  });

  testWidgets("trying again after a failure sends and confirms", (tester) async {
    refuse(status: 502, body: '{"error":"bad_gateway"}');
    await pumpAction(tester);
    await tapEmail(tester);
    expect(find.text("Couldn't send the email"), findsOneWidget);

    succeed(json: {"email": "ada@example.com"});
    await tapEmail(tester);

    expect(find.text("Couldn't send the email"), findsNothing);
    expect(find.text("Email sent"), findsOneWidget);
  });

  void verifyUnexpectedReported() => verify(
    () => failureReporter.recordFailure(
      error: any(named: "error"),
      stackTrace: any(named: "stackTrace"),
      uniqueIdentifier: "desktop_link_email:unexpected",
      fatal: false,
      reason: any(named: "reason"),
      information: any(named: "information"),
    ),
  ).called(1);

  void verifyNoEventLogged() => verifyNever(
    () => analytics.logEvent(
      event: any(named: "event"),
      occurredAtUtc: any(named: "occurredAtUtc"),
    ),
  );

  // The shared client hands an empty 200 and an empty 204 alike to the parser.
  for (final status in [200, 204]) {
    testWidgets("an empty $status ends the wait, says it couldn't send and a retry works", (tester) async {
      succeed(json: null);
      await pumpAction(tester);

      await tapEmail(tester);

      expect(isLoading(tester), isFalse);
      expect(find.text("Couldn't send the email"), findsOneWidget);
      verifyUnexpectedReported();
      verifyNoEventLogged();

      succeed(json: {"email": "ada@example.com"});
      await tapEmail(tester);

      expect(find.text("Email sent"), findsOneWidget);
      verifyPosted(times: 2);
    });
  }

  testWidgets("a success with a blank address is not a sent email", (tester) async {
    succeed(json: {"email": " "});
    await pumpAction(tester);

    await tapEmail(tester);

    expect(find.text("Email sent"), findsNothing);
    expect(find.text("Couldn't send the email"), findsOneWidget);
    verifyUnexpectedReported();
    verifyNoEventLogged();
  });
}
