// ignore_for_file: prefer_const_constructors

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:sesori_bridge/src/auth/auth_api.dart';
import 'package:sesori_bridge/src/auth/login_email_api.dart';
import 'package:sesori_bridge/src/auth/login_email_repository.dart';
import 'package:sesori_bridge/src/auth/login_oauth_service.dart';
import 'package:sesori_bridge/src/foundation/abortable_request.dart';
import 'package:sesori_plugin_interface/sesori_plugin_interface.dart'
    show PluginStartAbortedException, StartAbortController, StartAbortSignal;
import 'package:sesori_shared/sesori_shared.dart';
import 'package:test/test.dart';

void main() {
  group('AuthApi OAuth', () {
    group('GitHub OAuth', () {
      test('performOAuthLogin initializes, opens browser, polls, and returns tokens', () async {
        final authServer = await _OAuthLongPollTestServer.start(
          statusResponses: [
            const AuthSessionStatusResponse.pending(),
            AuthSessionStatusResponse.complete(
              accessToken: 'github-access-token',
              refreshToken: 'github-refresh-token',
              user: AuthUser(
                id: 'user-1',
                provider: AuthProvider.github,
                providerUserId: 'gh-1',
                providerUsername: 'octocat',
                email: null,
              ),
              accountStatus: AccountStatus.existing,
            ),
          ],
        );
        addTearDown(authServer.close);
        final launchedUrls = <String>[];

        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) async => launchedUrls.add(url),
        );

        final result = await service.performOAuthLogin(provider: AuthProvider.github);
        final tokens = result.tokens;

        expect(tokens.accessToken, equals('github-access-token'));
        expect(tokens.refreshToken, equals('github-refresh-token'));
        expect(tokens.lastProvider, equals(AuthProvider.github));
        expect(launchedUrls, equals(['https://example.com/github-login']));
        expect(authServer.initRequests, hasLength(1));
        expect(authServer.statusRequests, hasLength(2));
        expect(authServer.ackRequests, isEmpty);

        final initRequest = authServer.initRequests.single;
        expect(initRequest.method, equals('POST'));
        expect(initRequest.path, equals('/auth/github/init'));
        expect(initRequest.queryParameters, isEmpty);
        expect(
          initRequest.body,
          equals({
            'clientType': 'bridge_macos',
            'device': {'name': 'Test Mac', 'osVersion': 'macOS 14.5', 'appVersion': '1.2.0'},
          }),
        );
        expect(initRequest.contentType, startsWith('application/json'));
        expect(initRequest.sessionToken, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect((initRequest.body ?? fail('missing body')).values, isNot(contains(initRequest.sessionToken)));
        expect(authServer.authUrl, isNot(contains(initRequest.sessionToken)));

        for (final statusRequest in authServer.statusRequests) {
          expect(statusRequest.method, equals('GET'));
          expect(statusRequest.path, equals('/auth/session/status'));
          expect(statusRequest.queryParameters, isEmpty);
          expect(statusRequest.sessionToken, equals(initRequest.sessionToken));
        }
        expect(authServer.unexpectedPaths, isNot(contains('/callback')));
      });

      test('denied status throws', () async {
        final authServer = await _OAuthLongPollTestServer.start(
          statusResponses: [const AuthSessionStatusResponse.denied()],
        );
        addTearDown(authServer.close);
        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) async {},
        );

        expect(
          service.performOAuthLogin(provider: AuthProvider.github),
          throwsA(isA<Exception>().having((error) => error.toString(), 'message', contains('denied'))),
        );
      });

      test('prints the auth URL verbatim and still completes login when the browser launcher fails', () async {
        const authUrl =
            'https://github.com/login/oauth/authorize?client_id=abc&redirect_uri=https%3A%2F%2Fapi.sesori.com%2Fauth%2Fgithub%2Fcallback&scope=read%3Auser&state=xyz';
        final authServer = await _OAuthLongPollTestServer.start(
          authUrl: authUrl,
          statusResponses: [
            AuthSessionStatusResponse.complete(
              accessToken: 'github-access-token',
              refreshToken: 'github-refresh-token',
              user: AuthUser(
                id: 'user-1',
                provider: AuthProvider.github,
                providerUserId: 'gh-1',
                providerUsername: 'octocat',
                email: null,
              ),
              accountStatus: AccountStatus.existing,
            ),
          ],
        );
        addTearDown(authServer.close);

        final stdoutLines = <String>[];
        String? accessToken;
        await IOOverrides.runZoned(
          () async {
            final service = _createOAuthService(
              authServer: authServer,
              browserLauncher: ({required url}) async => throw Exception('no browser available'),
            );
            final result = await service.performOAuthLogin(provider: AuthProvider.github);
            accessToken = result.tokens.accessToken;
          },
          stdout: () => _CapturingStdout(stdoutLines),
          stderr: () => _CapturingStdout(<String>[]),
        );

        expect(accessToken, equals('github-access-token'));
        expect(
          stdoutLines,
          contains(authUrl),
          reason:
              'the full auth URL (with & query separators) must be printed so headless/SSH users can open it manually',
        );
      });

      test('skips the browser launch but still prints the URL when no browser is available', () async {
        const authUrl = 'https://github.com/login/oauth/authorize?client_id=abc&scope=read%3Auser&state=xyz';
        final authServer = await _OAuthLongPollTestServer.start(
          authUrl: authUrl,
          statusResponses: [
            AuthSessionStatusResponse.complete(
              accessToken: 'github-access-token',
              refreshToken: 'github-refresh-token',
              user: AuthUser(
                id: 'user-1',
                provider: AuthProvider.github,
                providerUserId: 'gh-1',
                providerUsername: 'octocat',
                email: null,
              ),
              accountStatus: AccountStatus.existing,
            ),
          ],
        );
        addTearDown(authServer.close);

        final launchedUrls = <String>[];
        final stdoutLines = <String>[];
        String? accessToken;
        await IOOverrides.runZoned(
          () async {
            final service = _createOAuthService(
              authServer: authServer,
              browserLauncher: ({required url}) async => launchedUrls.add(url),
              browserOpenability: () => BrowserOpenability.no,
            );
            final result = await service.performOAuthLogin(provider: AuthProvider.github);
            accessToken = result.tokens.accessToken;
          },
          stdout: () => _CapturingStdout(stdoutLines),
          stderr: () => _CapturingStdout(<String>[]),
        );

        expect(accessToken, equals('github-access-token'));
        expect(
          launchedUrls,
          isEmpty,
          reason: 'must not attempt to launch a browser when canLaunchBrowser() is false',
        );
        expect(
          stdoutLines,
          contains(authUrl),
          reason: 'the URL must still be printed so the user can complete login manually',
        );
      });

      test('uses tentative "Attempting to open" wording but still launches when openability is unknown', () async {
        const authUrl = 'https://github.com/login/oauth/authorize?client_id=abc&scope=read%3Auser&state=xyz';
        final authServer = await _OAuthLongPollTestServer.start(
          authUrl: authUrl,
          statusResponses: [
            AuthSessionStatusResponse.complete(
              accessToken: 'github-access-token',
              refreshToken: 'github-refresh-token',
              user: AuthUser(
                id: 'user-1',
                provider: AuthProvider.github,
                providerUserId: 'gh-1',
                providerUsername: 'octocat',
                email: null,
              ),
              accountStatus: AccountStatus.existing,
            ),
          ],
        );
        addTearDown(authServer.close);

        final launchedUrls = <String>[];
        final stdoutLines = <String>[];
        await IOOverrides.runZoned(
          () async {
            final service = _createOAuthService(
              authServer: authServer,
              browserLauncher: ({required url}) async => launchedUrls.add(url),
              browserOpenability: () => BrowserOpenability.unknown,
            );
            await service.performOAuthLogin(provider: AuthProvider.github);
          },
          stdout: () => _CapturingStdout(stdoutLines),
          stderr: () => _CapturingStdout(<String>[]),
        );

        expect(launchedUrls, equals([authUrl]), reason: 'unknown still attempts a best-effort launch');
        expect(stdoutLines, contains(authUrl));
        expect(
          stdoutLines.any((line) => line.contains('Attempting to open')),
          isTrue,
          reason: 'unknown openability must use tentative wording',
        );
        expect(
          stdoutLines.any((line) => line.startsWith('Opening your browser')),
          isFalse,
          reason: 'must not claim the browser is definitely opening when uncertain',
        );
      });
    });

    group('Google OAuth', () {
      test('performOAuthLogin requests Google init path', () async {
        final authServer = await _OAuthLongPollTestServer.start(
          authUrl: 'https://example.com/google-login',
          statusResponses: [
            AuthSessionStatusResponse.complete(
              accessToken: 'google-access-token',
              refreshToken: 'google-refresh-token',
              user: AuthUser(
                id: 'user-1',
                provider: AuthProvider.google,
                providerUserId: 'google-1',
                providerUsername: null,
                email: null,
              ),
              accountStatus: AccountStatus.existing,
            ),
          ],
        );
        addTearDown(authServer.close);
        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) async {},
        );

        final result = await service.performOAuthLogin(provider: AuthProvider.google);
        final tokens = result.tokens;

        expect(tokens.accessToken, equals('google-access-token'));
        expect(tokens.refreshToken, equals('google-refresh-token'));
        expect(tokens.lastProvider, equals(AuthProvider.google));
        expect(authServer.initRequests.single.path, equals('/auth/google/init'));
        expect(authServer.initRequests.single.queryParameters, isEmpty);
        expect(authServer.ackRequests, isEmpty);
        expect(authServer.unexpectedPaths, isNot(contains('/callback')));
      });

      test('ackOAuthSessionCompletion POSTs the session ACK with the session token header', () async {
        final authServer = await _OAuthLongPollTestServer.start(
          authUrl: 'https://example.com/google-login',
          statusResponses: const [AuthSessionStatusResponse.pending()],
        );
        addTearDown(authServer.close);
        final api = AuthApi(
          authBackendUrl: authServer.baseUrl,
          client: authServer.client,
          requestDeadline: AuthApi.defaultRequestDeadline,
          sendRequest: sendRequestWithDeadline,
        );

        await api.ackOAuthSessionCompletion(sessionToken: 'session-token-123');

        expect(authServer.ackRequests, hasLength(1));
        final ackRequest = authServer.ackRequests.single;
        expect(ackRequest.method, equals('POST'));
        expect(ackRequest.path, equals('/auth/session/status/ack'));
        expect(ackRequest.queryParameters, isEmpty);
        expect(ackRequest.sessionToken, equals('session-token-123'));
        expect(ackRequest.body, isNull);
      });

      test('expired status throws', () async {
        final authServer = await _OAuthLongPollTestServer.start(
          statusResponses: [const AuthSessionStatusResponse.expired()],
        );
        addTearDown(authServer.close);
        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) async {},
        );

        expect(
          service.performOAuthLogin(provider: AuthProvider.google),
          throwsA(isA<Exception>().having((error) => error.toString(), 'message', contains('expired'))),
        );
      });

      test('error status throws', () async {
        final authServer = await _OAuthLongPollTestServer.start(
          statusResponses: [const AuthSessionStatusResponse.error(message: 'provider failed')],
        );
        addTearDown(authServer.close);
        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) async {},
        );

        expect(
          service.performOAuthLogin(provider: AuthProvider.google),
          throwsA(isA<Exception>().having((error) => error.toString(), 'message', contains('provider failed'))),
        );
      });

      test('a dropped connection and a server error while waiting are tried again', () async {
        final authServer = await _OAuthLongPollTestServer.start(
          failsFirst: true,
          statusResponses: [const AuthSessionStatusResponse.denied()],
        );
        addTearDown(authServer.close);
        final waits = <Duration>[];
        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) async {},
          delay: (wait) async => waits.add(wait),
        );

        await expectLater(
          service.performOAuthLogin(provider: AuthProvider.google),
          throwsA(isA<OAuthLoginException>().having((e) => e.failure, 'failure', OAuthLoginFailure.denied)),
        );
        expect(authServer.statusRequests, hasLength(3));
        // Two seconds each, but never past the sign-in's own two seconds here.
        expect(waits, everyElement(lessThan(const Duration(seconds: 2))));
        expect(waits, hasLength(2));
      });

      test('Ctrl+C while waiting to try again ends the sign-in without another request', () async {
        final authServer = await _OAuthLongPollTestServer.start(failsFirst: true, statusResponses: []);
        addTearDown(authServer.close);
        final abort = StartAbortController();
        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) async {},
          startAborted: abort.signal,
          delay: (_) {
            abort.abort();
            return Completer<void>().future;
          },
        );

        await expectLater(
          service.performOAuthLogin(provider: AuthProvider.google),
          throwsA(isA<PluginStartAbortedException>()),
        );
        expect(authServer.statusRequests, hasLength(1));
      });

      test('Ctrl+C while the server holds a request ends the sign-in', () async {
        final hold = Completer<void>();
        final authServer = await _OAuthLongPollTestServer.start(statusResponses: [], statusHold: hold.future);
        addTearDown(authServer.close);
        addTearDown(hold.complete);
        final abort = StartAbortController();
        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) async => Timer(const Duration(milliseconds: 20), abort.abort),
          startAborted: abort.signal,
        );

        await expectLater(
          service.performOAuthLogin(provider: AuthProvider.google),
          throwsA(isA<PluginStartAbortedException>()),
        );
      });

      test('opening the browser counts against the time the server gives', () async {
        final authServer = await _OAuthLongPollTestServer.start(statusResponses: []);
        addTearDown(authServer.close);
        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) => Completer<void>().future,
          pollTimeout: const Duration(milliseconds: 50),
        );

        await expectLater(
          service.performOAuthLogin(provider: AuthProvider.google),
          throwsA(isA<OAuthLoginException>().having((e) => e.failure, 'failure', OAuthLoginFailure.expired)),
        );
        expect(authServer.statusRequests, isEmpty);
      });

      test('waits as long as the server says the sign-in is valid', () async {
        final authServer = await _OAuthLongPollTestServer.start(expiresIn: 0, statusResponses: []);
        addTearDown(authServer.close);
        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) async {},
          pollTimeout: null,
        );

        await expectLater(
          service.performOAuthLogin(provider: AuthProvider.google),
          throwsA(isA<OAuthLoginException>().having((e) => e.failure, 'failure', OAuthLoginFailure.expired)),
        );
        expect(authServer.statusRequests, isEmpty);
      });

      test('pending status times out', () async {
        final authServer = await _OAuthLongPollTestServer.start(
          statusResponses: [const AuthSessionStatusResponse.pending()],
        );
        addTearDown(authServer.close);
        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) async {},
          pollTimeout: const Duration(milliseconds: 5),
          pollInterval: const Duration(milliseconds: 1),
        );

        expect(
          service.performOAuthLogin(provider: AuthProvider.google),
          throwsA(isA<OAuthLoginException>().having((e) => e.failure, 'failure', OAuthLoginFailure.expired)),
        );
      });

      test('running out of time while the server holds a request is an unfinished sign-in', () async {
        final hold = Completer<void>();
        final authServer = await _OAuthLongPollTestServer.start(statusResponses: [], statusHold: hold.future);
        addTearDown(authServer.close);
        addTearDown(hold.complete);
        final service = _createOAuthService(
          authServer: authServer,
          browserLauncher: ({required url}) async {},
          pollTimeout: const Duration(milliseconds: 200),
        );

        await expectLater(
          service.performOAuthLogin(provider: AuthProvider.google),
          throwsA(isA<OAuthLoginException>().having((e) => e.failure, 'failure', OAuthLoginFailure.expired)),
        );
      });
    });
  });

  group('resolveBrowserOpenability', () {
    BrowserOpenability resolve({
      bool isLinux = false,
      bool isMacOS = false,
      bool isWindows = false,
      bool hasDisplay = false,
      bool isWsl = false,
      bool isSsh = false,
    }) {
      return resolveBrowserOpenability(
        isLinux: isLinux,
        isMacOS: isMacOS,
        isWindows: isWindows,
        hasDisplay: hasDisplay,
        isWsl: isWsl,
        isSsh: isSsh,
      );
    }

    test('Linux with a display server is yes (incl. SSH X11 forwarding)', () {
      expect(resolve(isLinux: true, hasDisplay: true), BrowserOpenability.yes);
      expect(resolve(isLinux: true, hasDisplay: true, isSsh: true), BrowserOpenability.yes);
    });

    test('headless Linux without a display is no', () {
      expect(resolve(isLinux: true), BrowserOpenability.no);
      expect(resolve(isLinux: true, isSsh: true), BrowserOpenability.no);
    });

    test('WSL without a display is unknown (may reach the Windows browser via wslview)', () {
      expect(resolve(isLinux: true, isWsl: true), BrowserOpenability.unknown);
    });

    test('macOS is yes locally and unknown over SSH', () {
      expect(resolve(isMacOS: true), BrowserOpenability.yes);
      expect(resolve(isMacOS: true, isSsh: true), BrowserOpenability.unknown);
    });

    test('Windows is unknown locally and no over SSH', () {
      expect(resolve(isWindows: true), BrowserOpenability.unknown);
      expect(resolve(isWindows: true, isSsh: true), BrowserOpenability.no);
    });

    test('an unrecognized platform is no', () {
      expect(resolve(), BrowserOpenability.no);
    });
  });

  group('LoginEmailApi', () {
    test('loginWithEmail POSTs to /auth/email and returns tokens', () async {
      final authServer = await _PasswordLoginTestServer.start();
      authServer.onLoginRequest = (email, password) async {
        if (email == 'test@example.com' && password == 'correct-password') {
          return _PasswordLoginResult.success(
            accessToken: 'test-access-token',
            refreshToken: 'test-refresh-token',
            username: 'testuser',
          );
        }
        return _PasswordLoginResult.failure(401);
      };
      addTearDown(authServer.close);

      final api = LoginEmailApi(authBackendUrl: authServer.baseUrl);
      final authResponse = await api.loginWithEmail(
        email: 'test@example.com',
        password: 'correct-password',
      );

      final loginRequest = authServer.lastLoginRequest ?? fail('expected a login request');
      expect(loginRequest['email'], equals('test@example.com'));
      expect(loginRequest['password'], equals('correct-password'));
      expect(authResponse.accessToken, equals('test-access-token'));
      expect(authResponse.refreshToken, equals('test-refresh-token'));
      expect(authResponse.user.providerUsername, equals('testuser'));
    });

    test('loginWithEmail throws EmailAuthApiException on 401', () async {
      final authServer = await _PasswordLoginTestServer.start();
      authServer.onLoginRequest = (email, password) async {
        return _PasswordLoginResult.failure(401);
      };
      addTearDown(authServer.close);

      final api = LoginEmailApi(authBackendUrl: authServer.baseUrl);
      expect(
        () => api.loginWithEmail(
          email: 'bad@example.com',
          password: 'wrong-password',
        ),
        throwsA(isA<EmailAuthApiException>()),
      );
    });

    test('loginWithEmail throws EmailAuthApiException on 429', () async {
      final authServer = await _PasswordLoginTestServer.start();
      authServer.onLoginRequest = (email, password) async {
        return _PasswordLoginResult.failure(429);
      };
      addTearDown(authServer.close);

      final api = LoginEmailApi(authBackendUrl: authServer.baseUrl);
      expect(
        () => api.loginWithEmail(
          email: 'test@example.com',
          password: 'password',
        ),
        throwsA(isA<EmailAuthApiException>()),
      );
    });
  });

  group('LoginEmailRepository', () {
    Future<({String email, String password})> mockPrompt() async {
      return (email: 'test@example.com', password: 'password123');
    }

    test('successful login returns TokenData with email provider', () async {
      final mockApi = _MockLoginEmailApi();
      final repository = LoginEmailRepository(
        emailAuthApi: mockApi,
        promptForCredentials: mockPrompt,
      );

      final tokens = await repository.performEmailLogin();

      expect(tokens.accessToken, equals('test-access-token'));
      expect(tokens.refreshToken, equals('test-refresh-token'));
      expect(tokens.lastProvider, equals(AuthProvider.email));
    });

    test('a wrong password asks again and the next try signs in', () async {
      final passwords = ['wrong', 'password123'];
      final repository = LoginEmailRepository(
        emailAuthApi: _MockLoginEmailApi(),
        promptForCredentials: () async => (email: 'test@example.com', password: passwords.removeAt(0)),
      );

      final tokens = await repository.performEmailLogin();

      expect(tokens.accessToken, equals('test-access-token'));
      expect(passwords, isEmpty);
    });

    test('an address the server calls malformed asks again', () async {
      final emails = ['name@gmail', 'test@example.com'];
      final repository = LoginEmailRepository(
        emailAuthApi: _MockLoginEmailApi(),
        promptForCredentials: () async => (email: emails.removeAt(0), password: 'password123'),
      );

      final tokens = await repository.performEmailLogin();

      expect(tokens.accessToken, equals('test-access-token'));
      expect(emails, isEmpty);
    });

    test('a third wrong password ends the sign-in', () async {
      var prompts = 0;
      final repository = LoginEmailRepository(
        emailAuthApi: _MockLoginEmailApi.unauthorized(),
        promptForCredentials: () {
          prompts++;
          return mockPrompt();
        },
      );

      await expectLater(repository.performEmailLogin, throwsA(isA<InvalidCredentialsException>()));
      expect(prompts, 3);
    });

    test('429 from API throws RateLimitException', () async {
      final mockApi = _MockLoginEmailApi.rateLimited();
      final repository = LoginEmailRepository(
        emailAuthApi: mockApi,
        promptForCredentials: mockPrompt,
      );

      expect(
        repository.performEmailLogin,
        throwsA(isA<RateLimitException>()),
      );
    });

    test('missing tokens throws EmailLoginExceptionImpl', () async {
      final mockApi = _MockLoginEmailApi.emptyTokens();
      final repository = LoginEmailRepository(
        emailAuthApi: mockApi,
        promptForCredentials: mockPrompt,
      );

      expect(
        repository.performEmailLogin,
        throwsA(isA<EmailLoginExceptionImpl>()),
      );
    });
  });
}

LoginOAuthService _createOAuthService({
  required _OAuthLongPollTestServer authServer,
  required Future<void> Function({required String url}) browserLauncher,
  BrowserOpenability Function() browserOpenability = _alwaysOpenableBrowser,
  Duration? pollTimeout = const Duration(seconds: 2),
  Duration pollInterval = Duration.zero,
  Future<void> Function(Duration duration)? delay,
  StartAbortSignal? startAborted,
}) {
  return LoginOAuthService(
    api: AuthApi(
      authBackendUrl: authServer.baseUrl,
      client: authServer.client,
      requestDeadline: AuthApi.defaultRequestDeadline,
      sendRequest: sendRequestWithDeadline,
    ),
    clientType: AuthClientType.bridgeMacos,
    device: DeviceInfo(name: 'Test Mac', osVersion: 'macOS 14.5', appVersion: '1.2.0'),
    browserLauncher: browserLauncher,
    browserOpenability: browserOpenability,
    startAborted: startAborted ?? StartAbortSignal.never,
    pollTimeout: pollTimeout,
    pollInterval: pollInterval,
    delay: delay,
  );
}

BrowserOpenability _alwaysOpenableBrowser() => BrowserOpenability.yes;

class _MockLoginEmailApi._(final AuthResponse _response, final int? _errorStatus) implements LoginEmailApi {
  @override
  final String authBackendUrl = 'http://test';
  factory() {
    return _MockLoginEmailApi._(
      AuthResponse(
        accessToken: 'test-access-token',
        refreshToken: 'test-refresh-token',
        user: AuthUser(
          id: 'user-1',
          provider: AuthProvider.email,
          providerUserId: 'user-1',
          providerUsername: 'testuser',
          email: null,
        ),
      ),
      null,
    );
  }

  factory unauthorized() => _MockLoginEmailApi._(
    AuthResponse(
      accessToken: '',
      refreshToken: '',
      user: AuthUser(id: '', provider: AuthProvider.email, providerUserId: '', providerUsername: null, email: null),
    ),
    401,
  );

  factory rateLimited() => _MockLoginEmailApi._(
    AuthResponse(
      accessToken: '',
      refreshToken: '',
      user: AuthUser(id: '', provider: AuthProvider.email, providerUserId: '', providerUsername: null, email: null),
    ),
    429,
  );

  factory emptyTokens() => _MockLoginEmailApi._(
    AuthResponse(
      accessToken: '',
      refreshToken: '',
      user: AuthUser(
        id: 'user-1',
        provider: AuthProvider.email,
        providerUserId: 'user-1',
        providerUsername: 'testuser',
        email: null,
      ),
    ),
    null,
  );

  @override
  Future<AuthResponse> loginWithEmail({required String email, required String password}) async {
    if (email == 'name@gmail') {
      throw EmailAuthApiException(statusCode: 400, body: '{"error":"Invalid request"}');
    }
    if (_errorStatus == 401 || password == 'wrong') {
      throw EmailAuthApiException(statusCode: 401, body: 'Unauthorized');
    }
    if (_errorStatus == 429) {
      throw EmailAuthApiException(statusCode: 429, body: 'Rate limited');
    }
    return _response;
  }
}

class _OAuthRequestRecord({
  required final String method,
  required final String path,
  required final Map<String, String> queryParameters,
  required final String? sessionToken,
  required final String? contentType,
  required final Map<String, dynamic>? body,
});

class _OAuthLongPollTestServer._({
  required final HttpServer _server,
  required final String authUrl,
  required List<AuthSessionStatusResponse> statusResponses,
  required final Future<void>? _statusHold,
  required final int _expiresIn,
  required final bool _failsFirst,
}) {
  final List<AuthSessionStatusResponse> _statusResponses = List.of(statusResponses);
  final http.Client client = http.Client();
  final List<_OAuthRequestRecord> initRequests = [];
  final List<_OAuthRequestRecord> statusRequests = [];
  final List<_OAuthRequestRecord> ackRequests = [];
  final List<String> unexpectedPaths = [];

  this {
    _listen();
  }

  static Future<_OAuthLongPollTestServer> start({
    String authUrl = 'https://example.com/github-login',
    required List<AuthSessionStatusResponse> statusResponses,
    Future<void>? statusHold,
    int expiresIn = 120,
    bool failsFirst = false,
  }) async {
    final server = await HttpServer.bind('127.0.0.1', 0);
    return _OAuthLongPollTestServer._(
      server: server,
      authUrl: authUrl,
      statusResponses: statusResponses,
      statusHold: statusHold,
      expiresIn: expiresIn,
      failsFirst: failsFirst,
    );
  }

  String get baseUrl => 'http://${_server.address.host}:${_server.port}';

  void _listen() {
    _server.listen((request) async {
      if ((request.uri.path == '/auth/github/init' || request.uri.path == '/auth/google/init') &&
          request.method == 'POST') {
        initRequests.add(await _recordRequest(request));
        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'authUrl': authUrl,
            'state': 'oauth-state',
            'userCode': 'ABCD',
            'expiresIn': _expiresIn,
          }),
        );
        await request.response.close();
      } else if (request.uri.path == '/auth/session/status' && request.method == 'GET') {
        statusRequests.add(await _recordRequest(request));
        await _statusHold;
        if (_failsFirst && statusRequests.length == 1) {
          (await request.response.detachSocket(writeHeaders: false)).destroy();
          return;
        }
        if (_failsFirst && statusRequests.length == 2) {
          request.response.statusCode = 502;
          await request.response.close();
          return;
        }
        final status = _statusResponses.isEmpty
            ? const AuthSessionStatusResponse.pending()
            : _statusResponses.removeAt(0);
        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(status.toJson()));
        await request.response.close();
      } else if (request.uri.path == '/auth/session/status/ack' && request.method == 'POST') {
        ackRequests.add(await _recordRequest(request));
        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode({'success': true}));
        await request.response.close();
      } else {
        unexpectedPaths.add(request.uri.path);
        request.response.statusCode = 404;
        await request.response.close();
      }
    });
  }

  Future<_OAuthRequestRecord> _recordRequest(HttpRequest request) async {
    Map<String, dynamic>? body;
    if (request.method == 'POST') {
      final content = await request.fold<List<int>>(
        [],
        (prev, element) => prev..addAll(element as List<int>),
      );
      final text = utf8.decode(Uint8List.fromList(content));
      body = text.isEmpty ? null : jsonDecodeMap(text);
    }

    return _OAuthRequestRecord(
      method: request.method,
      path: request.uri.path,
      queryParameters: Map.of(request.uri.queryParameters),
      sessionToken: request.headers.value(oauthSessionTokenHeader),
      contentType: request.headers.contentType?.mimeType,
      body: body,
    );
  }

  Future<void> close() async {
    client.close();
    await _server.close(force: true);
  }
}

enum _PasswordLoginResultType() {
  success,
  failure,
}

class _PasswordLoginResult._({
  required final _PasswordLoginResultType type,
  final String? accessToken,
  final String? refreshToken,
  final String? username,
  final int? statusCode,
}) {
  factory success({
    required String accessToken,
    required String refreshToken,
    required String username,
  }) {
    return _PasswordLoginResult._(
      type: _PasswordLoginResultType.success,
      accessToken: accessToken,
      refreshToken: refreshToken,
      username: username,
    );
  }

  factory failure(int statusCode) {
    return _PasswordLoginResult._(
      type: _PasswordLoginResultType.failure,
      statusCode: statusCode,
    );
  }
}

class _PasswordLoginTestServer._(final HttpServer _server) {
  Map<String, dynamic>? _lastLoginRequest;
  Future<_PasswordLoginResult> Function(String email, String password)? onLoginRequest;

  this {
    _listen();
  }

  static Future<_PasswordLoginTestServer> start() async {
    final server = await HttpServer.bind('127.0.0.1', 0);
    return _PasswordLoginTestServer._(server);
  }

  String get baseUrl => 'http://${_server.address.host}:${_server.port}';

  Map<String, dynamic>? get lastLoginRequest => _lastLoginRequest;

  void _listen() {
    _server.listen((request) async {
      if (request.uri.path == '/auth/email' && request.method == 'POST') {
        try {
          final content = await request.fold<List<int>>(
            [],
            (prev, element) => prev..addAll(element as List<int>),
          );
          final body = utf8.decode(Uint8List.fromList(content));
          final loginRequest = jsonDecodeMap(body);
          _lastLoginRequest = loginRequest;

          final result =
              await (onLoginRequest?.call(
                    loginRequest['email'] as String,
                    loginRequest['password'] as String,
                  ) ??
                  Future.value(_PasswordLoginResult.failure(500)));

          if (result.type == _PasswordLoginResultType.success) {
            request.response.statusCode = 200;
            request.response.headers.contentType = ContentType.json;
            request.response.write(
              jsonEncode({
                'accessToken': result.accessToken,
                'refreshToken': result.refreshToken,
                'user': {
                  'id': 'user-1',
                  'provider': 'email',
                  'providerUserId': 'user-1',
                  'providerUsername': result.username,
                },
              }),
            );
          } else {
            request.response.statusCode = result.statusCode ?? 500;
          }
        } catch (e) {
          request.response.statusCode = 500;
        }
        await request.response.close();
      } else {
        request.response.statusCode = 404;
        await request.response.close();
      }
    });
  }

  Future<void> close() async {
    await _server.close(force: true);
  }
}

/// Captures [writeln] calls; [IOOverrides] swaps it in for stdout/stderr.
class _CapturingStdout(final List<String> lines) implements Stdout {
  @override
  void writeln([Object? object = '']) {
    lines.add(object.toString());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
