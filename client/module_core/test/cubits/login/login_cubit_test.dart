import "dart:async";
import "dart:io" show HandshakeException;

import "package:bloc_test/bloc_test.dart";
import "package:http/http.dart" show ClientException;
import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart"
    show
        AuthLoginResult,
        EmailLoginMismatch,
        EmailLoginTooManyTries,
        OAuthFlowDenied,
        OAuthFlowExpired,
        OAuthFlowProvider,
        OAuthHandoff,
        SavedOAuthFlow;
import "package:sesori_dart_core/src/cubits/login/login_cubit.dart";
import "package:sesori_dart_core/src/cubits/login/login_failed_reason.dart";
import "package:sesori_dart_core/src/cubits/login/login_handoff.dart";
import "package:sesori_dart_core/src/cubits/login/login_state.dart";
import "package:sesori_dart_core/src/platform/url_launcher.dart";
import "package:sesori_dart_core/src/repositories/models/analytics_delivery_result.dart";
import "package:sesori_dart_core/src/routing/app_routes.dart";
import "package:sesori_dart_core/src/services/installation_analytics_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class MockOAuthFlowProvider() extends Mock implements OAuthFlowProvider;

class MockUrlLauncher() extends Mock implements UrlLauncher;

class MockInstallationAnalyticsService() extends Mock implements InstallationAnalyticsService;

final testHandoff = OAuthHandoff(
  authUrl: Uri.parse("https://accounts.google.com/o/oauth2/auth"),
  expiresAt: DateTime(2026, 9, 25, 12, 5),
  deviceName: "Test Mac",
);

const testAuthUser = AuthUser(
  id: "id",
  provider: AuthProvider.google,
  providerUserId: "user123",
  providerUsername: null,
  email: null,
);
const testAuthLoginResult = AuthLoginResult(user: testAuthUser, accountStatus: AccountStatus.existing);

void main() {
  setUpAll(() {
    registerFallbackValue(AuthProvider.google);
    registerFallbackValue(LoginAttemptFailureCause.unknown);
    registerFallbackValue(Uri.parse(redirectUri));
    registerFallbackValue(testAuthUser);
    registerFallbackValue(AccountStatus.existing);
  });

  group("LoginCubit", () {
    late MockOAuthFlowProvider mockOAuthFlowProvider;
    late MockUrlLauncher mockUrlLauncher;
    late MockAuthSession mockAuthSession;
    late MockInstallationAnalyticsService mockInstallationAnalyticsService;
    late MockFounderCallService mockFounderCallService;

    setUp(() {
      mockOAuthFlowProvider = MockOAuthFlowProvider();
      mockUrlLauncher = MockUrlLauncher();
      mockAuthSession = MockAuthSession();
      mockInstallationAnalyticsService = MockInstallationAnalyticsService();
      mockFounderCallService = MockFounderCallService();
      when(() => mockFounderCallService.recordFreshLogin()).thenAnswer((_) async {});
      when(() => mockUrlLauncher.launch(any())).thenAnswer((_) async => true);
      when(
        () => mockOAuthFlowProvider.startOAuthFlow(provider: any(named: "provider")),
      ).thenAnswer((_) async => testHandoff);
      when(() => mockOAuthFlowProvider.pollForResult()).thenAnswer((_) async => testAuthLoginResult);
      when(() => mockOAuthFlowProvider.savedOAuthFlow()).thenAnswer((_) async => null);
      when(
        () => mockInstallationAnalyticsService.loginAttemptStarted(provider: any(named: "provider")),
      ).thenAnswer((_) async => AnalyticsDeliveryResult.acceptedBySdk);
      when(
        () => mockInstallationAnalyticsService.loginAttemptCompleted(
          provider: any(named: "provider"),
          accountStatus: any(named: "accountStatus"),
        ),
      ).thenAnswer((_) async => AnalyticsDeliveryResult.acceptedBySdk);
      when(
        () => mockInstallationAnalyticsService.loginAttemptFailed(
          provider: any(named: "provider"),
          cause: any(named: "cause"),
        ),
      ).thenAnswer((_) async => AnalyticsDeliveryResult.acceptedBySdk);
    });

    LoginCubit buildCubit() => LoginCubit(
      oAuthFlowProvider: mockOAuthFlowProvider,
      urlLauncher: mockUrlLauncher,
      authSession: mockAuthSession,
      installationAnalyticsService: mockInstallationAnalyticsService,
      founderCallService: mockFounderCallService,
    );

    test("initial state is LoginState.idle", () {
      final cubit = buildCubit();
      expect(cubit.state, isA<LoginIdle>());
    });

    group("Google OAuth", () {
      test("reports one started and one completed installation outcome", () async {
        final cubit = buildCubit();

        await cubit.loginWithProvider(AuthProvider.google);

        verify(
          () => mockInstallationAnalyticsService.loginAttemptStarted(provider: AuthProvider.google),
        ).called(1);
        verify(
          () => mockInstallationAnalyticsService.loginAttemptCompleted(
            provider: AuthProvider.google,
            accountStatus: AccountStatus.existing,
          ),
        ).called(1);
        verifyNever(
          () => mockInstallationAnalyticsService.loginAttemptFailed(
            provider: any(named: "provider"),
            cause: any(named: "cause"),
          ),
        );
        verify(() => mockFounderCallService.recordFreshLogin()).called(1);
        await cubit.close();
      });

      test("reports timeout once as the terminal installation outcome", () async {
        when(() => mockOAuthFlowProvider.pollForResult()).thenThrow(TimeoutException("poll timeout"));
        final cubit = buildCubit();

        await cubit.loginWithProvider(AuthProvider.google);
        verifyNever(() => mockFounderCallService.recordFreshLogin());

        verify(
          () => mockInstallationAnalyticsService.loginAttemptStarted(provider: AuthProvider.google),
        ).called(1);
        verify(
          () => mockInstallationAnalyticsService.loginAttemptFailed(
            provider: AuthProvider.google,
            cause: LoginAttemptFailureCause.timeout,
          ),
        ).called(1);
        verifyNever(
          () => mockInstallationAnalyticsService.loginAttemptCompleted(
            provider: any(named: "provider"),
            accountStatus: any(named: "accountStatus"),
          ),
        );
        await cubit.close();
      });

      test("Apple native cancellation terminates its already-started attempt", () async {
        final cubit = buildCubit();

        final attempt = cubit.beginAppleLoginAttempt();
        expect(cubit.state, isA<LoginAuthenticating>());
        cubit.onAppleSignInCancelled(attempt: attempt);

        expect(cubit.state, isA<LoginIdle>());
        verify(
          () => mockInstallationAnalyticsService.loginAttemptStarted(provider: AuthProvider.apple),
        ).called(1);
        verify(
          () => mockInstallationAnalyticsService.loginAttemptFailed(
            provider: AuthProvider.apple,
            cause: LoginAttemptFailureCause.cancelled,
          ),
        ).called(1);
        await cubit.close();
      });

      test("Apple native errors use the platform-neutral unknown outcome", () async {
        final cubit = buildCubit();
        final attempt = cubit.beginAppleLoginAttempt();

        cubit.onAppleSignInError(attempt: attempt);

        expect(cubit.state, isA<LoginFailed>());
        verify(
          () => mockInstallationAnalyticsService.loginAttemptFailed(
            provider: AuthProvider.apple,
            cause: LoginAttemptFailureCause.unknown,
          ),
        ).called(1);
        await cubit.close();
      });

      test("a replacement terminates the displaced attempt and rejects its stale callbacks", () async {
        final authentication = Completer<AuthLoginResult>();
        when(
          () => mockAuthSession.loginWithApple(
            idToken: any(named: "idToken"),
            nonce: any(named: "nonce"),
          ),
        ).thenAnswer((_) => authentication.future);
        final cubit = buildCubit();
        final staleAttempt = cubit.beginAppleLoginAttempt();
        final staleLogin = cubit.loginWithApple(
          attempt: staleAttempt,
          idToken: "stale-token",
          nonce: "stale-nonce",
        );
        await untilCalled(
          () => mockAuthSession.loginWithApple(
            idToken: any(named: "idToken"),
            nonce: any(named: "nonce"),
          ),
        );

        cubit.beginAppleLoginAttempt();
        cubit.onAppleSignInError(attempt: staleAttempt);
        authentication.complete(testAuthLoginResult);

        expect(await staleLogin, isFalse);
        expect(cubit.state, isA<LoginAuthenticating>());
        verifyNever(
          () => mockInstallationAnalyticsService.loginAttemptCompleted(
            provider: AuthProvider.apple,
            accountStatus: AccountStatus.existing,
          ),
        );
        verify(
          () => mockInstallationAnalyticsService.loginAttemptFailed(
            provider: AuthProvider.apple,
            cause: LoginAttemptFailureCause.unknown,
          ),
        ).called(1);
        await cubit.close();
      });

      blocTest<LoginCubit, LoginState>(
        "loginWithProvider(AuthProvider.google) starts OAuth flow with AuthProvider.google",
        build: buildCubit,
        act: (cubit) async => await cubit.loginWithProvider(AuthProvider.google),
        expect: () => [
          isA<LoginAuthenticating>(),
          isA<LoginPolling>(),
          isA<LoginSuccess>(),
        ],
        verify: (_) {
          verify(
            () => mockOAuthFlowProvider.startOAuthFlow(provider: AuthProvider.google),
          ).called(1);
          verify(() => mockOAuthFlowProvider.pollForResult()).called(1);
        },
      );

      blocTest<LoginCubit, LoginState>(
        "loginWithProvider(AuthProvider.google) emits failed when startOAuthFlow throws",
        build: buildCubit,
        act: (cubit) async {
          when(
            () => mockOAuthFlowProvider.startOAuthFlow(provider: any(named: "provider")),
          ).thenThrow(Exception("network error"));
          await cubit.loginWithProvider(AuthProvider.google);
        },
        expect: () => [
          isA<LoginAuthenticating>(),
          isA<LoginFailed>(),
        ],
      );

      blocTest<LoginCubit, LoginState>(
        "loginWithProvider(AuthProvider.google) keeps polling when browser launch returns false",
        build: buildCubit,
        act: (cubit) async {
          when(() => mockUrlLauncher.launch(any())).thenAnswer((_) async => false);
          await cubit.loginWithProvider(AuthProvider.google);
        },
        expect: () => [
          isA<LoginAuthenticating>(),
          isA<LoginPolling>().having((state) => state.handoff.browser, "browser", LoginBrowserLaunch.opened),
          isA<LoginPolling>().having((state) => state.handoff.browser, "browser", LoginBrowserLaunch.failed),
          isA<LoginSuccess>(),
        ],
        verify: (_) {
          verify(() => mockOAuthFlowProvider.pollForResult()).called(1);
        },
      );

      blocTest<LoginCubit, LoginState>(
        "loginWithProvider(AuthProvider.google) emits timeout when polling times out",
        build: buildCubit,
        act: (cubit) async {
          when(() => mockOAuthFlowProvider.pollForResult()).thenThrow(TimeoutException("poll timeout"));
          await cubit.loginWithProvider(AuthProvider.google);
        },
        expect: () => [
          isA<LoginAuthenticating>(),
          isA<LoginPolling>(),
          isA<LoginTimeout>(),
        ],
      );

      blocTest<LoginCubit, LoginState>(
        "a poll error fails",
        build: buildCubit,
        act: (cubit) async {
          when(() => mockOAuthFlowProvider.pollForResult()).thenThrow(StateError("poll failed"));
          await cubit.loginWithProvider(AuthProvider.google);
        },
        expect: () => [
          isA<LoginAuthenticating>(),
          isA<LoginPolling>(),
          isA<LoginFailed>().having((state) => state.reason, "reason", LoginFailedReason.unknown),
        ],
      );
    });

    group("Saved sign-in", () {
      late Completer<AuthLoginResult> poll;

      setUp(() {
        poll = Completer<AuthLoginResult>();
        when(() => mockOAuthFlowProvider.pollForResult()).thenAnswer((_) => poll.future);
        when(() => mockOAuthFlowProvider.cancelOAuthFlow()).thenAnswer((_) async {});
        when(() => mockOAuthFlowProvider.savedOAuthFlow()).thenAnswer(
          (_) async => SavedOAuthFlow(provider: AuthProvider.github, handoff: testHandoff),
        );
      });

      test("is picked up without opening the browser and reported only once it ends", () async {
        final cubit = buildCubit();
        await Future<void>.delayed(Duration.zero);

        final state = cubit.state as LoginPolling;
        expect(state.handoff.provider, AuthProvider.github);
        expect(state.handoff.oauth, same(testHandoff));
        verifyNever(() => mockUrlLauncher.launch(any()));

        poll.complete(testAuthLoginResult);
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state, isA<LoginSuccess>());
        verifyNever(() => mockInstallationAnalyticsService.loginAttemptStarted(provider: any(named: "provider")));
        verify(
          () => mockInstallationAnalyticsService.loginAttemptCompleted(
            provider: AuthProvider.github,
            accountStatus: AccountStatus.existing,
          ),
        ).called(1);
        await cubit.close();
      });

      test("can be cancelled and opened again like any other", () async {
        final cubit = buildCubit();
        await Future<void>.delayed(Duration.zero);

        await cubit.reopenBrowser();
        verify(() => mockUrlLauncher.launch(testHandoff.authUrl)).called(1);
        await cubit.cancel();

        expect(cubit.state, isA<LoginIdle>());
        verify(() => mockOAuthFlowProvider.cancelOAuthFlow()).called(1);
        await cubit.close();
      });

      test("never takes over a sign-in started while it was read", () async {
        final read = Completer<SavedOAuthFlow?>();
        when(() => mockOAuthFlowProvider.savedOAuthFlow()).thenAnswer((_) => read.future);
        final cubit = buildCubit();
        cubit.beginAppleLoginAttempt();
        read.complete(SavedOAuthFlow(provider: AuthProvider.github, handoff: testHandoff));
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state, isA<LoginAuthenticating>());
        verifyNever(() => mockOAuthFlowProvider.pollForResult());
        await cubit.close();
      });

      test("that can't be read leaves the normal sign-in", () async {
        when(() => mockOAuthFlowProvider.savedOAuthFlow()).thenThrow(StateError("locked"));
        final cubit = buildCubit();
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state, isA<LoginIdle>());
        await cubit.close();
      });
    });

    group("Browser handoff", () {
      late Completer<AuthLoginResult> poll;

      setUp(() {
        poll = Completer<AuthLoginResult>();
        when(() => mockOAuthFlowProvider.pollForResult()).thenAnswer((_) => poll.future);
        when(() => mockOAuthFlowProvider.cancelOAuthFlow()).thenAnswer((_) async {});
      });

      Future<void> settle() => Future<void>.delayed(Duration.zero);

      void verifyFailedCause(LoginAttemptFailureCause cause) {
        verify(
          () => mockInstallationAnalyticsService.loginAttemptFailed(provider: AuthProvider.google, cause: cause),
        ).called(1);
      }

      test("polling carries the provider, link, expiry and device name", () async {
        final cubit = buildCubit();
        unawaited(cubit.loginWithProvider(AuthProvider.google));
        await settle();

        final state = cubit.state as LoginPolling;
        expect(state.handoff.provider, AuthProvider.google);
        expect(state.handoff.oauth.authUrl, testHandoff.authUrl);
        expect(state.handoff.oauth.expiresAt, testHandoff.expiresAt);
        expect(state.handoff.oauth.deviceName, "Test Mac");
        expect(state.handoff.browser, LoginBrowserLaunch.opened);
        await cubit.close();
      });

      test("cancel returns to idle, reports cancelled and ignores the late poll result", () async {
        final cubit = buildCubit();
        final login = cubit.loginWithProvider(AuthProvider.google);
        await settle();

        await cubit.cancel();
        expect(cubit.state, isA<LoginIdle>());
        verify(() => mockOAuthFlowProvider.cancelOAuthFlow()).called(1);
        verifyFailedCause(LoginAttemptFailureCause.cancelled);

        poll.complete(testAuthLoginResult);
        expect(await login, isFalse);
        expect(cubit.state, isA<LoginIdle>());
        verifyNever(
          () => mockInstallationAnalyticsService.loginAttemptCompleted(
            provider: any(named: "provider"),
            accountStatus: any(named: "accountStatus"),
          ),
        );
        await cubit.close();
      });

      test("a failed cancel is logged and still ends in idle", () async {
        when(() => mockOAuthFlowProvider.cancelOAuthFlow()).thenAnswer((_) async => throw StateError("storage failed"));
        final cubit = buildCubit();
        unawaited(cubit.loginWithProvider(AuthProvider.google));
        await settle();

        await cubit.cancel();

        expect(cubit.state, isA<LoginIdle>());
        await cubit.close();
      });

      test("a new attempt started right after cancel is not disturbed by the cancelled poll", () async {
        final cubit = buildCubit();
        unawaited(cubit.loginWithProvider(AuthProvider.google));
        await settle();
        await cubit.cancel();

        final oldPoll = poll;
        poll = Completer<AuthLoginResult>();
        final retry = cubit.loginWithProvider(AuthProvider.google);
        await settle();
        oldPoll.completeError(Exception("superseded"));
        await settle();
        expect(cubit.state, isA<LoginPolling>());

        poll.complete(testAuthLoginResult);
        expect(await retry, isTrue);
        expect(cubit.state, isA<LoginSuccess>());
        await cubit.close();
      });

      test("cancel after a failed launch reports launch", () async {
        when(() => mockUrlLauncher.launch(any())).thenAnswer((_) async => false);
        final cubit = buildCubit();
        unawaited(cubit.loginWithProvider(AuthProvider.google));
        await settle();
        expect((cubit.state as LoginPolling).handoff.browser, LoginBrowserLaunch.failed);

        await cubit.cancel();

        verifyFailedCause(LoginAttemptFailureCause.launch);
        await cubit.close();
      });

      test("a timeout after a failed launch reports launch", () async {
        when(() => mockUrlLauncher.launch(any())).thenAnswer((_) async => false);
        final cubit = buildCubit();
        final login = cubit.loginWithProvider(AuthProvider.google);
        await settle();

        poll.completeError(TimeoutException("OAuth authorization timed out"));
        await login;

        expect(cubit.state, isA<LoginTimeout>());
        verifyFailedCause(LoginAttemptFailureCause.launch);
        await cubit.close();
      });

      test("reopen launches the same link again and reports the new launch result", () async {
        when(() => mockUrlLauncher.launch(any())).thenAnswer((_) async => false);
        final cubit = buildCubit();
        unawaited(cubit.loginWithProvider(AuthProvider.google));
        await settle();

        when(() => mockUrlLauncher.launch(any())).thenAnswer((_) async => true);
        await cubit.reopenBrowser();

        final state = cubit.state as LoginPolling;
        expect(state.handoff.browser, LoginBrowserLaunch.opened);
        expect(state.handoff.oauth, same(testHandoff));
        verify(() => mockUrlLauncher.launch(testHandoff.authUrl)).called(2);

        await cubit.cancel();
        verifyFailedCause(LoginAttemptFailureCause.cancelled);
        await cubit.close();
      });

      test("a reopen that finishes after cancel does not bring the waiting state back", () async {
        when(() => mockUrlLauncher.launch(any())).thenAnswer((_) async => false);
        final cubit = buildCubit();
        unawaited(cubit.loginWithProvider(AuthProvider.google));
        await settle();

        final reopenLaunch = Completer<bool>();
        when(() => mockUrlLauncher.launch(any())).thenAnswer((_) => reopenLaunch.future);
        final reopen = cubit.reopenBrowser();
        await cubit.cancel();
        reopenLaunch.complete(true);
        await reopen;

        expect(cubit.state, isA<LoginIdle>());
        verifyFailedCause(LoginAttemptFailureCause.launch);
        await cubit.close();
      });

      test("a failed reopen after an opened browser still reports cancelled", () async {
        final cubit = buildCubit();
        unawaited(cubit.loginWithProvider(AuthProvider.google));
        await settle();

        when(() => mockUrlLauncher.launch(any())).thenAnswer((_) async => false);
        await cubit.reopenBrowser();
        expect((cubit.state as LoginPolling).handoff.browser, LoginBrowserLaunch.failed);

        await cubit.cancel();
        verifyFailedCause(LoginAttemptFailureCause.cancelled);
        await cubit.close();
      });

      test("a server-expired session ends in timeout", () async {
        final cubit = buildCubit();
        final login = cubit.loginWithProvider(AuthProvider.google);
        await settle();

        poll.completeError(const OAuthFlowExpired());
        await login;

        expect(cubit.state, isA<LoginTimeout>());
        verifyFailedCause(LoginAttemptFailureCause.timeout);
        await cubit.close();
      });

      test("a declined sign-in fails with the declined reason", () async {
        final cubit = buildCubit();
        final login = cubit.loginWithProvider(AuthProvider.google);
        await settle();

        poll.completeError(const OAuthFlowDenied());
        await login;

        expect(cubit.state, const LoginState.failed(reason: LoginFailedReason.declined));
        verifyFailedCause(LoginAttemptFailureCause.cancelled);
        await cubit.close();
      });
    });

    group("Why a sign-in request failed", () {
      final cases = <({String name, Exception error, LoginFailedReason reason})>[
        (
          name: "a lost connection",
          error: ClientException("Connection refused"),
          reason: LoginFailedReason.serverUnreachable,
        ),
        (
          name: "a connection lost in the TLS handshake",
          error: const HandshakeException("Connection terminated during handshake"),
          reason: LoginFailedReason.serverUnreachable,
        ),
        (
          name: "a request timeout",
          error: TimeoutException("request timeout"),
          reason: LoginFailedReason.serverUnreachable,
        ),
        (name: "a server error", error: Exception("HTTP 500"), reason: LoginFailedReason.unknown),
      ];

      for (final (:name, :error, :reason) in cases) {
        void expectFailed({
          required LoginCubit cubit,
          required AuthProvider provider,
          required LoginAttemptFailureCause cause,
        }) {
          expect(cubit.state, isA<LoginFailed>().having((state) => state.reason, "reason", reason));
          verify(
            () => mockInstallationAnalyticsService.loginAttemptFailed(provider: provider, cause: cause),
          ).called(1);
        }

        test("browser: $name is ${reason.name}", () async {
          when(
            () => mockOAuthFlowProvider.startOAuthFlow(provider: any(named: "provider")),
          ).thenAnswer((_) => Future.error(error));
          final cubit = buildCubit();

          await cubit.loginWithProvider(AuthProvider.google);

          expectFailed(cubit: cubit, provider: AuthProvider.google, cause: LoginAttemptFailureCause.unknown);
          await cubit.close();
        });

        test("native Apple: $name is ${reason.name}", () async {
          when(
            () => mockAuthSession.loginWithApple(
              idToken: any(named: "idToken"),
              nonce: any(named: "nonce"),
            ),
          ).thenAnswer((_) => Future.error(error));
          final cubit = buildCubit();

          await cubit.loginWithApple(attempt: cubit.beginAppleLoginAttempt(), idToken: "token", nonce: "nonce");

          expectFailed(cubit: cubit, provider: AuthProvider.apple, cause: LoginAttemptFailureCause.authentication);
          await cubit.close();
        });

        test("email: $name is ${reason.name}", () async {
          when(
            () => mockAuthSession.loginWithEmail(
              email: any(named: "email"),
              password: any(named: "password"),
            ),
          ).thenAnswer((_) => Future.error(error));
          final cubit = buildCubit();

          await cubit.loginWithEmail(email: "test@example.com", password: "password123");

          expectFailed(cubit: cubit, provider: AuthProvider.email, cause: LoginAttemptFailureCause.authentication);
          await cubit.close();
        });
      }
    });

    group("Email Login", () {
      blocTest<LoginCubit, LoginState>(
        "loginWithEmail calls AuthSession.loginWithEmail with correct email/password",
        build: buildCubit,
        act: (cubit) async {
          when(() => mockAuthSession.loginWithEmail(email: "test@example.com", password: "password123")).thenAnswer(
            (_) async => testAuthLoginResult,
          );
          await cubit.loginWithEmail(
            email: "test@example.com",
            password: "password123",
          );
        },
        expect: () => [
          isA<LoginAuthenticating>(),
          isA<LoginSuccess>(),
        ],
        verify: (_) {
          verify(() => mockAuthSession.loginWithEmail(email: "test@example.com", password: "password123")).called(1);
          verify(
            () => mockInstallationAnalyticsService.loginAttemptCompleted(
              provider: AuthProvider.email,
              accountStatus: AccountStatus.existing,
            ),
          ).called(1);
        },
      );

      for (final (error, reason) in const [
        (EmailLoginMismatch(), LoginFailedReason.emailPasswordMismatch),
        (EmailLoginTooManyTries(), LoginFailedReason.tooManyTries),
      ]) {
        blocTest<LoginCubit, LoginState>(
          "loginWithEmail ends as ${reason.name} on $error",
          build: buildCubit,
          act: (cubit) async {
            when(
              () => mockAuthSession.loginWithEmail(
                email: any(named: "email"),
                password: any(named: "password"),
              ),
            ).thenThrow(error);
            await cubit.loginWithEmail(
              email: "test@example.com",
              password: "wrongpassword",
            );
          },
          expect: () => [
            isA<LoginAuthenticating>(),
            isA<LoginFailed>().having((state) => state.reason, "reason", reason),
          ],
          verify: (_) => verify(
            () => mockInstallationAnalyticsService.loginAttemptFailed(
              provider: AuthProvider.email,
              cause: LoginAttemptFailureCause.authentication,
            ),
          ).called(1),
        );
      }

      blocTest<LoginCubit, LoginState>(
        "loginWithEmail shows validation error for empty email",
        build: buildCubit,
        act: (cubit) async {
          await cubit.loginWithEmail(
            email: "",
            password: "password123",
          );
        },
        expect: () => [
          isA<LoginFailed>(),
        ],
        verify: (_) {
          verifyNever(
            () => mockAuthSession.loginWithEmail(
              email: any(named: "email"),
              password: any(named: "password"),
            ),
          );
          verifyNever(
            () => mockInstallationAnalyticsService.loginAttemptStarted(provider: any(named: "provider")),
          );
        },
      );

      blocTest<LoginCubit, LoginState>(
        "loginWithEmail shows validation error for empty password",
        build: buildCubit,
        act: (cubit) async {
          await cubit.loginWithEmail(
            email: "test@example.com",
            password: "",
          );
        },
        expect: () => [
          isA<LoginFailed>(),
        ],
        verify: (_) {
          verifyNever(
            () => mockAuthSession.loginWithEmail(
              email: any(named: "email"),
              password: any(named: "password"),
            ),
          );
        },
      );
    });
  });
}
