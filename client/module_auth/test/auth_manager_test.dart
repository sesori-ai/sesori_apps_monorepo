import "dart:async";
import "dart:convert";
import "dart:io";

import "package:fake_async/fake_async.dart";
import "package:http/http.dart" as http;
import "package:mocktail/mocktail.dart";
import "package:sesori_auth/src/account_ended.dart";
import "package:sesori_auth/src/auth_config.dart";
import "package:sesori_auth/src/auth_manager.dart";
import "package:sesori_auth/src/key_directory_service.dart";
import "package:sesori_auth/src/models/auth_login_result.dart";
import "package:sesori_auth/src/models/auth_secret_key.dart";
import "package:sesori_auth/src/models/auth_state.dart";
import "package:sesori_auth/src/models/email_login_errors.dart";
import "package:sesori_auth/src/models/oauth_flow_errors.dart";
import "package:sesori_auth/src/models/oauth_handoff.dart";
import "package:sesori_auth/src/models/saved_oauth_flow.dart";
import "package:sesori_auth/src/platform/oauth_device_descriptor_provider.dart";
import "package:sesori_auth/src/storage/last_sign_in_storage.dart";
import "package:sesori_auth/src/storage/oauth_storage_service.dart";
import "package:sesori_auth/src/storage/token_storage_service.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class MockHttpClient() extends Mock implements http.Client;

class MockTokenStorageService() extends Mock implements TokenStorageService {
  this {
    when(getUser).thenAnswer((_) async => null);
    when(getKnownAccountIds).thenAnswer((_) async => {});
    when(clearEndedSession).thenAnswer((_) async {});
  }
}

class MockOAuthStorageService() extends Mock implements OAuthStorageService;

class MockKeyDirectoryService() extends Mock implements KeyDirectoryService;

/// Returns a fixed descriptor so the init body is deterministic in tests.
class FakeOAuthDeviceDescriptorProvider() implements OAuthDeviceDescriptorProvider {
  @override
  Future<OAuthDeviceDescriptor> describe() async => const OAuthDeviceDescriptor(
    clientType: AuthClientType.appIos,
    device: DeviceInfo(name: "Test iPhone", osVersion: "iOS 17.5", appVersion: "1.2.0"),
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(Uri.parse("https://example.com"));
    registerFallbackValue(AuthProvider.github);
    registerFallbackValue(
      SavedOAuthFlow(
        provider: AuthProvider.github,
        handoff: OAuthHandoff(authUrl: Uri(), expiresAt: DateTime(2026), deviceName: ""),
      ),
    );
    registerFallbackValue(
      const AuthUser(id: "", provider: AuthProvider.github, providerUserId: "", providerUsername: null, email: null),
    );
  });

  late MockHttpClient mockHttpClient;
  late MockTokenStorageService mockTokenStorage;
  late MockOAuthStorageService mockOAuthStorage;
  late LastSignInStorage lastSignInStorage;
  late MockKeyDirectoryService mockKeyDirectory;
  late AuthManager authManager;

  const user = AuthUser(
    id: "user-1",
    provider: AuthProvider.github,
    providerUserId: "12345678",
    providerUsername: "testuser",
    email: null,
  );

  setUp(() {
    mockHttpClient = MockHttpClient();
    mockTokenStorage = MockTokenStorageService();
    mockOAuthStorage = MockOAuthStorageService();
    lastSignInStorage = LastSignInStorage(storage: _MemorySecrets());
    mockKeyDirectory = MockKeyDirectoryService();
    when(() => mockKeyDirectory.deleteDeviceKeyEnrollment()).thenAnswer((_) async {});
    authManager = AuthManager(
      mockHttpClient,
      mockTokenStorage,
      mockOAuthStorage,
      FakeOAuthDeviceDescriptorProvider(),
      lastSignInStorage: lastSignInStorage,
      keyDirectory: mockKeyDirectory,
    );
    when(
      () => mockOAuthStorage.saveOAuthSession(
        sessionToken: any(named: "sessionToken"),
        flow: any(named: "flow"),
      ),
    ).thenAnswer((_) async {});
    when(() => mockOAuthStorage.getOAuthSession()).thenAnswer(
      (_) async => (sessionToken: null, expiresAt: null),
    );
    when(() => mockOAuthStorage.clearPkceVerifier()).thenAnswer((_) async {});
    when(() => mockOAuthStorage.clearAuthProvider()).thenAnswer((_) async {});
    when(() => mockOAuthStorage.clearOAuthSession()).thenAnswer((_) async {});
    when(() => mockTokenStorage.saveUser(any())).thenAnswer((_) async {});
    when(
      () => mockHttpClient.post(
        Uri.parse("$authBaseUrl/auth/session/status/ack"),
        headers: any(named: "headers"),
        body: null,
      ),
    ).thenAnswer((_) async => http.Response(jsonEncode({"success": true}), 200));
  });

  group("getFreshAccessToken", () {
    test("returns cached token when validity is safely above 90 seconds", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "cached-access-token", validityLeft: const Duration(minutes: 5)),
      );

      final token = await authManager.getFreshAccessToken();

      expect(token, "cached-access-token");
      verify(() => mockTokenStorage.getAccessToken()).called(1);
      verifyNever(() => mockTokenStorage.getRefreshToken());
      verifyNever(
        () => mockHttpClient.post(
          any(),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      );
    });

    test("refreshes synchronously when access token is missing/expired", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer((_) async => null);
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "refresh-123");

      final responseBody = jsonEncode({
        "accessToken": "new-access-token",
        "refreshToken": "new-refresh-token",
        "user": {
          "id": user.id,
          "provider": user.provider.key,
          "providerUserId": user.providerUserId,
          "providerUsername": user.providerUsername,
        },
      });
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response(responseBody, 200));
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "new-access-token",
          refreshToken: "new-refresh-token",
        ),
      ).thenAnswer((_) async {});

      final token = await authManager.getFreshAccessToken();

      expect(token, "new-access-token");
      verify(() => mockTokenStorage.getRefreshToken()).called(1);
      verify(
        () => mockTokenStorage.saveTokens(
          accessToken: "new-access-token",
          refreshToken: "new-refresh-token",
        ),
      ).called(1);
    });

    test("triggers background refresh when token validity is under 90 seconds", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "current-token", validityLeft: const Duration(seconds: 60)),
      );
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "refresh-bg");

      final refreshBody = jsonEncode({
        "accessToken": "bg-access-token",
        "refreshToken": "bg-refresh-token",
        "user": {
          "id": user.id,
          "provider": user.provider.key,
          "providerUserId": user.providerUserId,
          "providerUsername": user.providerUsername,
        },
      });
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response(refreshBody, 200));
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "bg-access-token",
          refreshToken: "bg-refresh-token",
        ),
      ).thenAnswer((_) async {});

      final token = await authManager.getFreshAccessToken();

      expect(token, "current-token");
      await Future<void>.delayed(Duration.zero);
      verify(() => mockTokenStorage.getRefreshToken()).called(1);
      verify(
        () => mockTokenStorage.saveTokens(
          accessToken: "bg-access-token",
          refreshToken: "bg-refresh-token",
        ),
      ).called(1);
    });

    test("forceRefresh: bypasses cache and triggers refresh even when token is valid", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "valid-token", validityLeft: const Duration(minutes: 10)),
      );
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "refresh-force");

      final refreshBody = jsonEncode({
        "accessToken": "force-refreshed-token",
        "refreshToken": "new-refresh-token",
        "user": {
          "id": user.id,
          "provider": user.provider.key,
          "providerUserId": user.providerUserId,
          "providerUsername": user.providerUsername,
        },
      });
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response(refreshBody, 200));
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "force-refreshed-token",
          refreshToken: "new-refresh-token",
        ),
      ).thenAnswer((_) async {});

      final token = await authManager.getFreshAccessToken(forceRefresh: true);

      expect(token, "force-refreshed-token");
      verifyNever(() => mockTokenStorage.getAccessToken());
      verify(() => mockTokenStorage.getRefreshToken()).called(1);
      verify(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).called(1);
    });

    test("uses singleflight refresh for concurrent refresh requests", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer((_) async => null);
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "refresh-singleflight");

      final refreshResponseCompleter = Completer<http.Response>();
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) => refreshResponseCompleter.future);
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "singleflight-access",
          refreshToken: "singleflight-refresh",
        ),
      ).thenAnswer((_) async {});

      final first = authManager.getFreshAccessToken();
      final second = authManager.getFreshAccessToken();

      refreshResponseCompleter.complete(
        http.Response(
          jsonEncode({
            "accessToken": "singleflight-access",
            "refreshToken": "singleflight-refresh",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );

      final tokens = await Future.wait([first, second]);

      expect(tokens, ["singleflight-access", "singleflight-access"]);
      verify(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).called(1);
      verify(() => mockTokenStorage.getRefreshToken()).called(1);
      verify(
        () => mockTokenStorage.saveTokens(
          accessToken: "singleflight-access",
          refreshToken: "singleflight-refresh",
        ),
      ).called(1);
    });
  });

  group("refresh fencing", () {
    test("starts a new refresh when a prior generation refresh is still pending", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer((_) async => null);
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "pending-refresh-token");
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});

      final Completer<http.Response> staleResponse = Completer<http.Response>();
      final Completer<http.Response> currentResponse = Completer<http.Response>();
      var refreshCalls = 0;
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) {
        refreshCalls += 1;
        return refreshCalls == 1 ? staleResponse.future : currentResponse.future;
      });
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/email"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "accessToken": "new-login-access-token",
            "refreshToken": "new-login-refresh-token",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
            "accountStatus": "existing",
          }),
          200,
        ),
      );
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "new-login-access-token",
          refreshToken: "new-login-refresh-token",
        ),
      ).thenAnswer((_) async {});

      final Future<String?> staleRefresh = authManager.getFreshAccessToken();
      await pumpEventQueue();
      expect(refreshCalls, 1);

      await authManager.logoutCurrentDevice();
      expect(
        (await authManager.loginWithEmail(email: "test@example.com", password: "correct-password")).user,
        user,
      );

      final Future<String?> currentRefresh = authManager.getFreshAccessToken(forceRefresh: true);
      await pumpEventQueue();
      expect(refreshCalls, 2);

      currentResponse.complete(http.Response("{}", 401));
      expect(await currentRefresh, isNull);

      // The old request can finish much later, but its result belongs to the
      // superseded generation and must not affect the new account.
      staleResponse.complete(http.Response("{}", 200));
      expect(await staleRefresh, isNull);

      verify(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).called(2);
      verify(mockTokenStorage.clearTokens).called(1);
      verify(mockTokenStorage.clearEndedSession).called(1);
    });

    test("clears local credentials before emitting unauthenticated on refresh rejection", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer((_) async => null);
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "revoked-refresh-token");
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response("{}", 401));

      final Completer<void> clearTokens = Completer<void>();
      when(mockTokenStorage.clearEndedSession).thenAnswer((_) => clearTokens.future);
      final List<AuthState> states = <AuthState>[];
      final StreamSubscription<AuthState> subscription = authManager.authStateStream.listen(states.add);

      final Future<String?> refreshed = authManager.getFreshAccessToken();
      await pumpEventQueue();

      expect(states.whereType<AuthUnauthenticated>(), isEmpty);
      verify(mockTokenStorage.clearEndedSession).called(1);
      clearTokens.complete();

      expect(await refreshed, isNull);
      await pumpEventQueue();
      await subscription.cancel();
      expect(authManager.currentState, const AuthState.unauthenticated(sessionEnded: true));
      expect(states.last, const AuthState.unauthenticated(sessionEnded: true));
    });

    test("keeps credentials for a non-definitive refresh 4xx response", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer((_) async => null);
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "still-valid-refresh-token");
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response("{}", 429));

      expect(await authManager.getFreshAccessToken(), isNull);
      verifyNever(mockTokenStorage.clearTokens);
      expect(authManager.currentState, isA<AuthInitial>());
    });

    group("clearDeletedAccount", () {
      late _MemorySecrets storage;
      late AuthManager manager;

      setUp(() async {
        storage = _MemorySecrets();
        final tokenStorage = TokenStorageService(storage: storage);
        await tokenStorage.saveTokens(accessToken: "access-token", refreshToken: "refresh-token");
        await tokenStorage.saveUser(user);
        final lastSignIn = LastSignInStorage(storage: storage);
        await lastSignIn.save(provider: AuthProvider.github);
        when(mockKeyDirectory.forgetEnrolledKey).thenAnswer((_) async {});
        manager = AuthManager(
          mockHttpClient,
          tokenStorage,
          OAuthStorageService(storage: storage),
          FakeOAuthDeviceDescriptorProvider(),
          lastSignInStorage: lastSignIn,
          keyDirectory: mockKeyDirectory,
        );
      });

      test("leaves nothing of the account, and asks the server for nothing", () async {
        await manager.clearDeletedAccount(userId: user.id);

        expect(storage._values, isEmpty);
        expect(manager.currentState, const AuthState.unauthenticated());
        verify(mockKeyDirectory.forgetEnrolledKey).called(1);
        verifyZeroInteractions(mockHttpClient);
      });

      test("removes the id kept when the deletion ended the session first, and what was left unsent", () async {
        when(
          () => mockHttpClient.post(
            Uri.parse("$authBaseUrl/auth/refresh"),
            headers: any(named: "headers"),
            body: any(named: "body"),
          ),
        ).thenAnswer((_) async => http.Response("{}", 401));
        var accountEnds = 0;
        final subscription = manager.accountEnded.listen((_) => accountEnds++);
        await manager.getFreshAccessToken(forceRefresh: true);
        expect(storage._values.keys, contains(AuthSecretKey.endedSessionAccountId));
        await pumpEventQueue();
        expect(accountEnds, 0);

        await manager.clearDeletedAccount(userId: user.id);
        await pumpEventQueue();
        await subscription.cancel();

        expect(storage._values, isEmpty);
        expect(accountEnds, 1);
      });

      test("keeps another account that signed in meanwhile", () async {
        expect(await manager.restoreLocalSession(), isFalse);
        await TokenStorageService(storage: storage).saveTokens(
          accessToken: _jwtExpiringIn(const Duration(hours: 1)),
          refreshToken: _jwtExpiringIn(const Duration(days: 1)),
        );
        expect(await manager.restoreLocalSession(), isTrue);

        await manager.clearDeletedAccount(userId: "deleted-user");

        expect(manager.currentState, const AuthState.authenticated(user: user));
        expect(storage._values.keys, contains(AuthSecretKey.refreshToken));
      });

      test("keeps another account that signs in while it runs", () async {
        final keyForgotten = Completer<void>();
        when(mockKeyDirectory.forgetEnrolledKey).thenAnswer((_) => keyForgotten.future);
        final other = user.copyWith(id: "another-user");
        when(
          () => mockHttpClient.post(
            Uri.parse("$authBaseUrl/auth/email"),
            headers: any(named: "headers"),
            body: any(named: "body"),
          ),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode({
              "accessToken": "other-access-token",
              "refreshToken": "other-refresh-token",
              "user": other.toJson(),
              "accountStatus": "existing",
            }),
            200,
          ),
        );

        final cleared = manager.clearDeletedAccount(userId: user.id);
        final login = manager.loginWithEmail(email: "mara@example.com", password: "password");
        await pumpEventQueue();
        keyForgotten.complete();
        await cleared;
        await login;

        expect(manager.currentState, isA<AuthAuthenticated>().having((it) => it.user, "user", other));
        expect(await storage.read(key: AuthSecretKey.refreshToken), "other-refresh-token");
        expect(await manager.lastSignedInProvider(), AuthProvider.email);
      });
    });

    test("a rejected refresh cannot be restored by a new manager", () async {
      final storage = _MemorySecrets();
      final tokenStorage = TokenStorageService(storage: storage);
      final oauthStorage = OAuthStorageService(storage: storage);
      await tokenStorage.saveTokens(
        accessToken: "old-access-token",
        refreshToken: "revoked-refresh-token",
      );
      await tokenStorage.saveUser(user);

      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response("{}", 401));

      final AuthManager firstManager = AuthManager(
        mockHttpClient,
        tokenStorage,
        oauthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
      );
      expect(await firstManager.getFreshAccessToken(forceRefresh: true), isNull);
      expect(await storage.read(key: AuthSecretKey.accessToken), isNull);
      expect(await storage.read(key: AuthSecretKey.refreshToken), isNull);

      final relaunchedClient = MockHttpClient();
      final AuthManager relaunchedManager = AuthManager(
        relaunchedClient,
        TokenStorageService(storage: storage),
        OAuthStorageService(storage: storage),
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
      );
      expect(await relaunchedManager.hasLocallyValidSession(), isFalse);
      expect(await relaunchedManager.restoreLocalSession(), isFalse);

      // Only the account's id is left, so the next sign-in can still tell
      // whether it is the same account.
      expect(await tokenStorage.getUser(), isNull);
      expect(await tokenStorage.getKnownAccountIds(), {user.id});
      for (final (id, replacesAccount) in [(user.id, false), ("another-user", true)]) {
        when(
          () => relaunchedClient.post(
            Uri.parse("$authBaseUrl/auth/email"),
            headers: any(named: "headers"),
            body: any(named: "body"),
          ),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode({
              "accessToken": "access-token",
              "refreshToken": "refresh-token",
              "user": user.copyWith(id: id).toJson(),
              "accountStatus": "existing",
            }),
            200,
          ),
        );
        await relaunchedManager.loginWithEmail(email: "mara@example.com", password: "password");
        expect(
          relaunchedManager.currentState,
          AuthState.authenticated(
            user: user.copyWith(id: id),
            replacesAccount: replacesAccount,
          ),
        );
      }
    });

    group("unsent input of the last account, when the app closes before it is cleared", () {
      late TokenStorageService tokenStorage;
      final other = user.copyWith(id: "another-user");

      AuthManager launch() => AuthManager(
        mockHttpClient,
        tokenStorage,
        mockOAuthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
      );

      // What a sign-in stores before it says that the user is signed in.
      Future<void> saveSignIn({required AuthUser account}) async {
        await tokenStorage.saveTokens(
          accessToken: _jwtExpiringIn(const Duration(hours: 1)),
          refreshToken: "refresh-token",
        );
        await tokenStorage.saveUser(account);
      }

      Future<AuthState> restore() async {
        final manager = launch();
        expect(await manager.restoreLocalSession(), isTrue);
        return manager.currentState;
      }

      setUp(() => tokenStorage = TokenStorageService(storage: _MemorySecrets()));

      for (final sessionEnded in [true, false]) {
        test(
          "${sessionEnded ? "after its session ended" : "replaced directly"}, each start asks until it is",
          () async {
            await saveSignIn(account: user);
            if (sessionEnded) await tokenStorage.clearEndedSession();
            await saveSignIn(account: other);

            final replaced = AuthState.authenticated(user: other, replacesAccount: true);
            expect(await restore(), replaced);
            expect(await restore(), replaced);

            final manager = launch();
            await manager.restoreLocalSession();
            await manager.confirmReplacedAccountCleared();
            expect(await restore(), AuthState.authenticated(user: other));
          },
        );
      }

      test("the same account keeps it", () async {
        await saveSignIn(account: user);
        await tokenStorage.clearEndedSession();
        await saveSignIn(account: user);
        expect(await restore(), const AuthState.authenticated(user: user));
      });

      test("nobody gets it once the next session ended too", () async {
        await saveSignIn(account: user);
        await tokenStorage.clearEndedSession();
        await saveSignIn(account: other);
        await tokenStorage.clearEndedSession();
        for (final account in [user, other]) {
          await saveSignIn(account: account);
          expect(await restore(), AuthState.authenticated(user: account, replacesAccount: true));
        }
      });
    });

    test("keeps local credentials on a refresh transport failure", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer((_) async => null);
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "offline-refresh-token");
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) => Future<http.Response>.error(http.ClientException("offline")));

      expect(await authManager.getFreshAccessToken(), isNull);
      verifyNever(mockTokenStorage.clearTokens);
      expect(authManager.currentState, isA<AuthInitial>());
    });

    test("a stale refresh rejection cannot clear a newer completed login", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer((_) async => null);
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "old-refresh-token");
      final Completer<http.Response> refreshResponse = Completer<http.Response>();
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) => refreshResponse.future);
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/email"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "accessToken": "new-login-access-token",
            "refreshToken": "new-login-refresh-token",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
            "accountStatus": "existing",
          }),
          200,
        ),
      );
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "new-login-access-token",
          refreshToken: "new-login-refresh-token",
        ),
      ).thenAnswer((_) async {});
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});

      final Future<String?> refresh = authManager.getFreshAccessToken();
      await pumpEventQueue();
      final AuthLoginResult login = await authManager.loginWithEmail(
        email: "test@example.com",
        password: "correct-password",
      );
      expect(login.user, user);

      refreshResponse.complete(http.Response("{}", 401));
      expect(await refresh, isNull);
      await pumpEventQueue();

      verifyNever(mockTokenStorage.clearTokens);
      expect(authManager.currentState, const AuthState.authenticated(user: user, replacesAccount: true));
    });

    test("a refresh rejection cannot invalidate a login that is still completing", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer((_) async => null);
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "old-refresh-token");
      final Completer<http.Response> refreshResponse = Completer<http.Response>();
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) => refreshResponse.future);
      final Completer<http.Response> loginResponse = Completer<http.Response>();
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/email"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) => loginResponse.future);
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "new-login-access-token",
          refreshToken: "new-login-refresh-token",
        ),
      ).thenAnswer((_) async {});
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});

      final Future<String?> refresh = authManager.getFreshAccessToken();
      await pumpEventQueue();
      final Future<AuthLoginResult> login = authManager.loginWithEmail(
        email: "test@example.com",
        password: "correct-password",
      );

      refreshResponse.complete(http.Response("{}", 401));
      expect(await refresh, isNull);
      verifyNever(mockTokenStorage.clearTokens);

      loginResponse.complete(
        http.Response(
          jsonEncode({
            "accessToken": "new-login-access-token",
            "refreshToken": "new-login-refresh-token",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
            "accountStatus": "existing",
          }),
          200,
        ),
      );

      expect((await login).user, user);
      expect(authManager.currentState, const AuthState.authenticated(user: user, replacesAccount: true));
    });

    test("does not retain a refreshed token when logout races its awaited write", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer((_) async => null);
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "race-refresh-token");
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "accessToken": "race-access-token",
            "refreshToken": "race-new-refresh-token",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );
      final Completer<void> saveTokens = Completer<void>();
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "race-access-token",
          refreshToken: "race-new-refresh-token",
        ),
      ).thenAnswer((_) => saveTokens.future);
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});

      final Future<String?> refreshed = authManager.getFreshAccessToken();
      await pumpEventQueue();
      verify(
        () => mockTokenStorage.saveTokens(
          accessToken: "race-access-token",
          refreshToken: "race-new-refresh-token",
        ),
      ).called(1);

      final Future<void> logout = authManager.logoutCurrentDevice();
      saveTokens.complete();

      expect(await refreshed, isNull);
      await logout;
      expect(authManager.currentState, const AuthState.unauthenticated());
      verify(mockTokenStorage.clearTokens).called(2);
    });

    test("does not write a refresh result that arrives after logout", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer((_) async => null);
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "late-refresh-token");
      final Completer<http.Response> response = Completer<http.Response>();
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/refresh"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) => response.future);
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});

      final Future<String?> refreshed = authManager.getFreshAccessToken();
      await pumpEventQueue();
      final Future<void> logout = authManager.logoutCurrentDevice();
      await logout;
      response.complete(
        http.Response(
          jsonEncode({
            "accessToken": "late-access-token",
            "refreshToken": "late-new-refresh-token",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );

      expect(await refreshed, isNull);
      verifyNever(
        () => mockTokenStorage.saveTokens(
          accessToken: "late-access-token",
          refreshToken: "late-new-refresh-token",
        ),
      );
    });
  });

  group("OAuth flow", () {
    test("does not emit OAuth completion when logout races token persistence", () async {
      authManager = AuthManager(
        mockHttpClient,
        mockTokenStorage,
        mockOAuthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
        pollInterval: Duration.zero,
        delay: (_) async {},
      );
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/google/init"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "authUrl": "https://accounts.google.com/o/oauth2/v2/auth",
            "state": "state-race",
            "userCode": "RACE",
            "expiresIn": 300,
          }),
          200,
        ),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "status": "complete",
            "accessToken": "oauth-race-access-token",
            "refreshToken": "oauth-race-refresh-token",
            "accountStatus": "created",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );
      final Completer<void> saveTokens = Completer<void>();
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "oauth-race-access-token",
          refreshToken: "oauth-race-refresh-token",
        ),
      ).thenAnswer((_) => saveTokens.future);
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});

      await authManager.startOAuthFlow(provider: AuthProvider.google);
      final Future<AuthLoginResult> poll = authManager.pollForResult();
      await pumpEventQueue();
      verify(
        () => mockTokenStorage.saveTokens(
          accessToken: "oauth-race-access-token",
          refreshToken: "oauth-race-refresh-token",
        ),
      ).called(1);

      final Future<void> logout = authManager.logoutCurrentDevice();
      saveTokens.complete();

      await expectLater(poll, throwsA(isA<Exception>()));
      await logout;
      expect(authManager.currentState, const AuthState.unauthenticated());
      verifyNever(() => mockTokenStorage.saveUser(any()));
    });

    for (final (status, matcher) in [
      (401, isA<EmailLoginMismatch>()),
      (429, isA<EmailLoginTooManyTries>()),
      (500, isA<StateError>()),
    ]) {
      test("an email sign-in answered with $status fails as its own kind", () async {
        when(
          () => mockHttpClient.post(
            Uri.parse("$authBaseUrl/auth/email"),
            headers: any(named: "headers"),
            body: any(named: "body"),
          ),
        ).thenAnswer((_) async => http.Response("{}", status));

        await expectLater(
          authManager.loginWithEmail(email: "test@example.com", password: "password"),
          throwsA(matcher),
        );
      });
    }

    for (final (name, signIn) in <(String, Future<void> Function())>[
      ("browser", () => authManager.startOAuthFlow(provider: AuthProvider.google)),
      ("email", () => authManager.loginWithEmail(email: "test@example.com", password: "password")),
      ("native Apple", () => authManager.loginWithApple(idToken: "token", nonce: "nonce")),
    ]) {
      test("a first $name sign-in request nobody answers ends after 35 seconds", () {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: "headers"),
            body: any(named: "body"),
          ),
        ).thenAnswer((_) => Completer<http.Response>().future);

        fakeAsync((async) {
          authManager = AuthManager(
            mockHttpClient,
            mockTokenStorage,
            mockOAuthStorage,
            FakeOAuthDeviceDescriptorProvider(),
            lastSignInStorage: lastSignInStorage,
            keyDirectory: mockKeyDirectory,
          );
          final failures = <Object>[];
          unawaited(signIn().then<void>((_) {}, onError: failures.add));

          async.elapse(const Duration(seconds: 34));
          expect(failures, isEmpty);
          async.elapse(const Duration(seconds: 1));
          expect(failures, [isA<TimeoutException>()]);
        });
      });
    }

    test("startOAuthFlow creates header-only session token and sends the device descriptor", () async {
      const authUrl = "https://github.com/login/oauth/authorize?client_id=abc";
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/github/init"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({"authUrl": authUrl, "state": "state-1", "expiresIn": 300}),
          200,
        ),
      );

      final result = await authManager.startOAuthFlow(provider: AuthProvider.github);

      expect(result.authUrl, Uri.parse(authUrl));
      expect(result.deviceName, "Test iPhone");
      expect(
        result.expiresAt.difference(DateTime.now()).inSeconds,
        inInclusiveRange(298, 300),
      );

      final capturedPostCall = verify(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/github/init"),
          headers: captureAny(named: "headers"),
          body: captureAny(named: "body"),
        ),
      );
      final headers = capturedPostCall.captured[0] as Map<String, String>;
      final body = jsonDecode(capturedPostCall.captured[1] as String) as Map<String, dynamic>;
      final sessionToken = headers["X-Sesori-Session-Token"];
      expect(sessionToken, matches(RegExp(r"^[0-9a-f]{64}$")));
      expect(headers["Content-Type"], "application/json");
      expect(body, {
        "clientType": "app_ios",
        "device": {"name": "Test iPhone", "osVersion": "iOS 17.5", "appVersion": "1.2.0"},
      });
      expect(body.values, isNot(contains(sessionToken)));
    });

    test("pollForResult retries pending then stores complete tokens and emits authenticated", () async {
      authManager = AuthManager(
        mockHttpClient,
        mockTokenStorage,
        mockOAuthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
        pollInterval: Duration.zero,
        delay: (_) async {},
      );

      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/google/init"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "authUrl": "https://accounts.google.com/o/oauth2/v2/auth",
            "state": "state-2",
            "userCode": "Z9Y8",
            "expiresIn": 300,
          }),
          200,
        ),
      );
      var statusCalls = 0;
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer((_) async {
        statusCalls += 1;
        if (statusCalls == 1) {
          return http.Response(jsonEncode({"status": "pending"}), 200);
        }
        return http.Response(
          jsonEncode({
            "status": "complete",
            "accessToken": "oauth-access-token",
            "accountStatus": "created",
            "refreshToken": "oauth-refresh-token",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        );
      });
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "oauth-access-token",
          refreshToken: "oauth-refresh-token",
        ),
      ).thenAnswer((_) async {});
      when(mockOAuthStorage.clearPkceVerifier).thenAnswer((_) async {});
      when(mockOAuthStorage.clearAuthProvider).thenAnswer((_) async {});
      when(mockOAuthStorage.clearOAuthSession).thenAnswer((_) async {});

      final states = <AuthState>[];
      final sub = authManager.authStateStream.listen(states.add);

      await authManager.startOAuthFlow(provider: AuthProvider.google);
      final exchangedUser = await authManager.pollForResult();

      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(exchangedUser.user, user);
      expect(exchangedUser.accountStatus, AccountStatus.created);
      expect(authManager.currentState, const AuthState.authenticated(user: user, replacesAccount: true));
      expect(states.last, const AuthState.authenticated(user: user, replacesAccount: true));
      verify(
        () => mockTokenStorage.saveTokens(
          accessToken: "oauth-access-token",
          refreshToken: "oauth-refresh-token",
        ),
      ).called(1);
      verify(() => mockTokenStorage.saveUser(user)).called(1);
      verify(mockOAuthStorage.clearPkceVerifier).called(1);
      verify(mockOAuthStorage.clearAuthProvider).called(1);
      verify(mockOAuthStorage.clearOAuthSession).called(1);
      final ackCall = verify(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/session/status/ack"),
          headers: captureAny(named: "headers"),
          body: null,
        ),
      );
      final ackHeaders = ackCall.captured.single as Map<String, String>;
      expect(ackHeaders["X-Sesori-Session-Token"], matches(RegExp(r"^[0-9a-f]{64}$")));
      verify(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).called(2);
      await expectLater(authManager.pollForResult(), throwsA(isA<StateError>()));
      expect(await authManager.lastSignedInProvider(), AuthProvider.google);
    });

    test("a sign-in saved before a restart is finished by the next run, through failed requests", () async {
      final secrets = _MemorySecrets();
      AuthManager newRun() => AuthManager(
        mockHttpClient,
        mockTokenStorage,
        OAuthStorageService(storage: secrets),
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
        pollInterval: Duration.zero,
        delay: (_) async {},
      );
      authManager = newRun();
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/github/init"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({"authUrl": "https://auth.example.com/github", "state": "s", "expiresIn": 300}),
          200,
        ),
      );
      var statusCalls = 0;
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer((_) async {
        statusCalls += 1;
        if (statusCalls == 1) {
          throw http.ClientException("Connection aborted in the background");
        }
        if (statusCalls == 2) return http.Response("bad gateway", 502);
        if (statusCalls == 3) throw const HandshakeException("Connection terminated during handshake");
        return http.Response(
          jsonEncode({
            "status": "complete",
            "accessToken": "resumed-access-token",
            "refreshToken": "resumed-refresh-token",
            "accountStatus": "existing",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        );
      });
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "resumed-access-token",
          refreshToken: "resumed-refresh-token",
        ),
      ).thenAnswer((_) async {});

      final started = await authManager.startOAuthFlow(provider: AuthProvider.github);
      expect(await authManager.savedOAuthFlow(), isNull, reason: "this run already waits for it");

      authManager = newRun();
      final saved = await authManager.savedOAuthFlow();
      expect(saved?.provider, AuthProvider.github);
      expect(saved?.handoff.authUrl, started.authUrl);
      expect(saved?.handoff.expiresAt, started.expiresAt);
      expect(saved?.handoff.deviceName, "Test iPhone");
      final result = await authManager.pollForResult();

      expect(result.user, user);
      expect(statusCalls, 4);
      expect(await authManager.lastSignedInProvider(), AuthProvider.github);
      expect(await newRun().savedOAuthFlow(), isNull);
    });

    group("a saved sign-in", () {
      late _MemorySecrets secrets;
      late OAuthStorageService storage;
      late List<Duration> waits;

      AuthManager newRun() => AuthManager(
        mockHttpClient,
        mockTokenStorage,
        storage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
        pollInterval: Duration.zero,
        delay: (wait) async {
          waits.add(wait);
          await Future<void>.delayed(wait);
        },
      );

      Future<void> save({required String sessionToken, required Duration validFor}) => storage.saveOAuthSession(
        sessionToken: sessionToken,
        flow: SavedOAuthFlow(
          provider: AuthProvider.github,
          handoff: OAuthHandoff(
            authUrl: Uri.parse("https://auth.example.com/github"),
            expiresAt: DateTime.now().add(validFor),
            deviceName: "Test iPhone",
          ),
        ),
      );

      void answerStatus(Future<http.Response> Function() answer) => when(
        () => mockHttpClient.get(Uri.parse("$authBaseUrl/auth/session/status"), headers: any(named: "headers")),
      ).thenAnswer((_) => answer());

      setUp(() {
        secrets = _MemorySecrets();
        storage = OAuthStorageService(storage: secrets);
        waits = [];
      });

      test("cancelled before its first answer never signs in", () async {
        await save(sessionToken: "saved", validFor: const Duration(minutes: 5));
        final answer = Completer<http.Response>();
        answerStatus(() => answer.future);
        authManager = newRun();

        expect(await authManager.savedOAuthFlow(), isNotNull);
        final result = authManager.pollForResult();
        final ended = expectLater(result, throwsA(anything));
        await authManager.cancelOAuthFlow();
        answer.complete(
          http.Response(
            jsonEncode({
              "status": "complete",
              "accessToken": "a",
              "refreshToken": "r",
              "accountStatus": "existing",
              "user": {"id": user.id, "provider": "github", "providerUserId": "1", "providerUsername": null},
            }),
            200,
          ),
        );
        await ended;

        verifyNever(
          () => mockTokenStorage.saveTokens(
            accessToken: any(named: "accessToken"),
            refreshToken: any(named: "refreshToken"),
          ),
        );
        expect(secrets._values, isEmpty);
      });

      test("the server refuses is not shown again by the next run", () async {
        await save(sessionToken: "saved", validFor: const Duration(minutes: 5));
        answerStatus(() async => http.Response("bad request", 400));
        authManager = newRun();

        await authManager.savedOAuthFlow();
        await expectLater(authManager.pollForResult(), throwsA(anything));

        expect(secrets._values, isEmpty);
      });

      test("keeps its own end time, whatever storage does, and never waits past it", () async {
        await save(sessionToken: "saved", validFor: const Duration(milliseconds: 300));
        answerStatus(() async => http.Response("bad gateway", 502));
        authManager = newRun();

        await authManager.savedOAuthFlow();
        secrets._values.remove(AuthSecretKey.oauthSessionExpiry);
        await expectLater(authManager.pollForResult(), throwsA(isA<TimeoutException>()));

        expect(waits, hasLength(1));
        expect(waits.single, lessThanOrEqualTo(const Duration(milliseconds: 300)));
      });

      test("stays its own when the start of an earlier one answers late", () async {
        http.Response started({required String provider}) => http.Response(
          jsonEncode({"authUrl": "https://auth.example.com/$provider", "state": "s", "expiresIn": 300}),
          200,
        );
        final lateAnswer = Completer<http.Response>();
        for (final (provider, answer) in [
          ("google", () => lateAnswer.future),
          ("github", () async => started(provider: "github")),
        ]) {
          when(
            () => mockHttpClient.post(
              Uri.parse("$authBaseUrl/auth/$provider/init"),
              headers: any(named: "headers"),
              body: any(named: "body"),
            ),
          ).thenAnswer((_) => answer());
        }
        answerStatus(() async => http.Response(jsonEncode({"status": "denied"}), 200));
        authManager = newRun();

        final superseded = expectLater(authManager.startOAuthFlow(provider: AuthProvider.google), throwsA(anything));
        await authManager.startOAuthFlow(provider: AuthProvider.github);
        lateAnswer.complete(started(provider: "google"));
        await superseded;

        expect((await newRun().savedOAuthFlow())?.provider, AuthProvider.github);
        await expectLater(authManager.pollForResult(), throwsA(isA<OAuthFlowDenied>()));
        expect(secrets._values, isEmpty);
      });

      test("already over at start is cleared, but not one started meanwhile", () async {
        await save(sessionToken: "over", validFor: const Duration(seconds: -1));
        expect(await newRun().savedOAuthFlow(), isNull);
        expect(secrets._values, isEmpty);

        when(
          () => mockHttpClient.post(
            Uri.parse("$authBaseUrl/auth/google/init"),
            headers: any(named: "headers"),
            body: any(named: "body"),
          ),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode({"authUrl": "https://auth.example.com/google", "state": "s", "expiresIn": 300}),
            200,
          ),
        );
        await save(sessionToken: "over", validFor: const Duration(seconds: -1));
        authManager = newRun();
        final read = authManager.savedOAuthFlow();
        await authManager.startOAuthFlow(provider: AuthProvider.google);

        expect(await read, isNull);
        expect((await newRun().savedOAuthFlow())?.provider, AuthProvider.google);
      });
    });

    test("pollForResult completes login (clears state, emits authenticated) when saving the user fails", () async {
      authManager = AuthManager(
        mockHttpClient,
        mockTokenStorage,
        mockOAuthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
        pollInterval: Duration.zero,
        delay: (_) async {},
      );

      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/google/init"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "authUrl": "https://accounts.google.com/o/oauth2/v2/auth",
            "state": "state-savefail",
            "userCode": "AA11",
            "expiresIn": 300,
          }),
          200,
        ),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "status": "complete",
            "accessToken": "oauth-access-token",
            "accountStatus": "created",
            "refreshToken": "oauth-refresh-token",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "oauth-access-token",
          refreshToken: "oauth-refresh-token",
        ),
      ).thenAnswer((_) async {});
      // Tokens are already persisted above, so a user-cache write failure must
      // not abort the login: the OAuth temp state is still cleared and the
      // session still goes authenticated.
      when(() => mockTokenStorage.saveUser(any())).thenThrow(Exception("disk full"));
      when(mockOAuthStorage.clearPkceVerifier).thenAnswer((_) async {});
      when(mockOAuthStorage.clearAuthProvider).thenAnswer((_) async {});
      when(mockOAuthStorage.clearOAuthSession).thenAnswer((_) async {});

      await authManager.startOAuthFlow(provider: AuthProvider.google);
      final exchangedUser = await authManager.pollForResult();

      expect(exchangedUser.user, user);
      expect(exchangedUser.accountStatus, AccountStatus.created);
      expect(authManager.currentState, const AuthState.authenticated(user: user, replacesAccount: true));
      verify(mockOAuthStorage.clearOAuthSession).called(1);
    });

    test("pollForResult does not ACK completion when token persistence fails", () async {
      authManager = AuthManager(
        mockHttpClient,
        mockTokenStorage,
        mockOAuthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
        pollInterval: Duration.zero,
        delay: (_) async {},
      );

      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/google/init"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "authUrl": "https://accounts.google.com/o/oauth2/v2/auth",
            "state": "state-save-token-fail",
            "userCode": "STF1",
            "expiresIn": 300,
          }),
          200,
        ),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "status": "complete",
            "accessToken": "oauth-access-token",
            "accountStatus": "created",
            "refreshToken": "oauth-refresh-token",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "oauth-access-token",
          refreshToken: "oauth-refresh-token",
        ),
      ).thenThrow(Exception("secure storage failed"));

      await authManager.startOAuthFlow(provider: AuthProvider.google);

      await expectLater(authManager.pollForResult(), throwsA(isA<Exception>()));
      verifyNever(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/session/status/ack"),
          headers: any(named: "headers"),
          body: null,
        ),
      );
    });

    test("pollForResult ignores ACK failure after local completion", () async {
      authManager = AuthManager(
        mockHttpClient,
        mockTokenStorage,
        mockOAuthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
        pollInterval: Duration.zero,
        delay: (_) async {},
      );

      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/google/init"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "authUrl": "https://accounts.google.com/o/oauth2/v2/auth",
            "state": "state-ack-fail",
            "userCode": "ACK1",
            "expiresIn": 300,
          }),
          200,
        ),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "status": "complete",
            "accessToken": "oauth-access-token",
            "accountStatus": "created",
            "refreshToken": "oauth-refresh-token",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "oauth-access-token",
          refreshToken: "oauth-refresh-token",
        ),
      ).thenAnswer((_) async {});
      when(mockOAuthStorage.clearPkceVerifier).thenAnswer((_) async {});
      when(mockOAuthStorage.clearAuthProvider).thenAnswer((_) async {});
      when(mockOAuthStorage.clearOAuthSession).thenAnswer((_) async {});
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/session/status/ack"),
          headers: any(named: "headers"),
          body: null,
        ),
      ).thenAnswer((_) async => http.Response(jsonEncode({"error": "not_found"}), 404));

      await authManager.startOAuthFlow(provider: AuthProvider.google);
      final exchangedUser = await authManager.pollForResult();

      expect(exchangedUser.user, user);
      expect(exchangedUser.accountStatus, AccountStatus.created);
      expect(authManager.currentState, const AuthState.authenticated(user: user, replacesAccount: true));
      verify(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/session/status/ack"),
          headers: any(named: "headers"),
          body: null,
        ),
      ).called(1);
    });

    test("clears the persisted OAuth session when temporary cleanup fails", () async {
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/google/init"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "authUrl": "https://accounts.google.com/o/oauth2/v2/auth",
            "state": "state-cleanup-failure",
            "userCode": "CLEAN",
            "expiresIn": 300,
          }),
          200,
        ),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer((_) async => http.Response(jsonEncode({"status": "denied"}), 200));
      when(mockOAuthStorage.clearPkceVerifier).thenThrow(StateError("PKCE cleanup failed"));
      when(mockOAuthStorage.clearAuthProvider).thenThrow(StateError("provider cleanup failed"));

      await authManager.startOAuthFlow(provider: AuthProvider.google);
      await expectLater(authManager.pollForResult(), throwsA(isA<OAuthFlowDenied>()));

      verify(mockOAuthStorage.clearPkceVerifier).called(1);
      verify(mockOAuthStorage.clearAuthProvider).called(1);
      verify(mockOAuthStorage.clearOAuthSession).called(1);
    });

    test("pollForResult sends the same session token only in status headers", () async {
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/github/init"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "authUrl": "https://github.com/login/oauth/authorize",
            "state": "state-3",
            "userCode": "C3D4",
            "expiresIn": 300,
          }),
          200,
        ),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer((_) async => http.Response(jsonEncode({"status": "denied"}), 200));

      await authManager.startOAuthFlow(provider: AuthProvider.github);
      await expectLater(authManager.pollForResult(), throwsA(isA<OAuthFlowDenied>()));

      final initCall = verify(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/github/init"),
          headers: captureAny(named: "headers"),
          body: any(named: "body"),
        ),
      );
      final pollCall = verify(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: captureAny(named: "headers"),
        ),
      );
      final initHeaders = initCall.captured.first as Map<String, String>;
      final pollHeaders = pollCall.captured.first as Map<String, String>;
      expect(pollHeaders["X-Sesori-Session-Token"], initHeaders["X-Sesori-Session-Token"]);
      expect(pollHeaders["X-Sesori-Session-Token"], matches(RegExp(r"^[0-9a-f]{64}$")));
    });

    test("pollForResult tries again after a status request timeout", () async {
      var statusCalls = 0;
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/google/init"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "authUrl": "https://accounts.google.com/o/oauth2/v2/auth",
            "state": "state-request-timeout",
            "userCode": "RT42",
            "expiresIn": 300,
          }),
          200,
        ),
      );
      when(() => mockOAuthStorage.getOAuthSession()).thenAnswer(
        (_) async => (
          sessionToken: "stored-session-token",
          expiresAt: DateTime.now().add(const Duration(minutes: 5)),
        ),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer((_) async {
        statusCalls += 1;
        if (statusCalls == 1) throw TimeoutException("status request timed out");
        return http.Response(jsonEncode({"status": "denied"}), 200);
      });
      authManager = AuthManager(
        mockHttpClient,
        mockTokenStorage,
        mockOAuthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
        delay: (_) async {},
      );

      await authManager.startOAuthFlow(provider: AuthProvider.google);

      await expectLater(authManager.pollForResult(), throwsA(isA<OAuthFlowDenied>()));
      expect(statusCalls, 2);
    });

    test("pollForResult treats final status request timeout as OAuth timeout", () async {
      authManager = AuthManager(
        mockHttpClient,
        mockTokenStorage,
        mockOAuthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
        pollInterval: Duration.zero,
        delay: (_) async {},
      );
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/github/init"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({"authUrl": "https://auth.example.com/github", "state": "s", "expiresIn": 1}),
          200,
        ),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer((_) => Completer<http.Response>().future);

      await authManager.startOAuthFlow(provider: AuthProvider.github);
      await expectLater(
        authManager.pollForResult(),
        throwsA(
          isA<TimeoutException>().having(
            (error) => error.message,
            "message",
            "OAuth authorization timed out",
          ),
        ),
      );

      verify(mockOAuthStorage.clearOAuthSession).called(1);
    });

    test("pollForResult clears active session on denied, expired, error, and timeout", () async {
      Future<void> arrangeStartedFlow({required http.Response statusResponse, int expiresIn = 300}) async {
        when(
          () => mockHttpClient.post(
            Uri.parse("$authBaseUrl/auth/github/init"),
            headers: any(named: "headers"),
            body: any(named: "body"),
          ),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode({
              "authUrl": "https://github.com/login/oauth/authorize",
              "state": "state-4",
              "userCode": "E5F6",
              "expiresIn": expiresIn,
            }),
            200,
          ),
        );
        when(
          () => mockHttpClient.get(
            Uri.parse("$authBaseUrl/auth/session/status"),
            headers: any(named: "headers"),
          ),
        ).thenAnswer((_) async => statusResponse);
        when(
          () => mockOAuthStorage.saveOAuthSession(
            sessionToken: any(named: "sessionToken"),
            flow: any(named: "flow"),
          ),
        ).thenAnswer((_) async {});
        when(mockOAuthStorage.clearPkceVerifier).thenAnswer((_) async {});
        when(mockOAuthStorage.clearAuthProvider).thenAnswer((_) async {});
        when(mockOAuthStorage.clearOAuthSession).thenAnswer((_) async {});
        when(mockOAuthStorage.getOAuthSession).thenAnswer(
          (_) async => (sessionToken: null, expiresAt: null),
        );
        await authManager.startOAuthFlow(provider: AuthProvider.github);
      }

      for (final (statusResponse, expectedError) in [
        (http.Response(jsonEncode({"status": "denied"}), 200), isA<OAuthFlowDenied>()),
        (http.Response(jsonEncode({"status": "expired"}), 410), isA<OAuthFlowExpired>()),
        (http.Response(jsonEncode({"status": "error", "message": "provider failed"}), 200), isA<StateError>()),
      ]) {
        mockHttpClient = MockHttpClient();
        mockTokenStorage = MockTokenStorageService();
        mockOAuthStorage = MockOAuthStorageService();
        authManager = AuthManager(
          mockHttpClient,
          mockTokenStorage,
          mockOAuthStorage,
          FakeOAuthDeviceDescriptorProvider(),
          lastSignInStorage: lastSignInStorage,
          keyDirectory: mockKeyDirectory,
        );
        await arrangeStartedFlow(statusResponse: statusResponse);

        await expectLater(authManager.pollForResult(), throwsA(expectedError));
        await expectLater(authManager.pollForResult(), throwsA(isA<StateError>()));
      }

      mockHttpClient = MockHttpClient();
      mockTokenStorage = MockTokenStorageService();
      mockOAuthStorage = MockOAuthStorageService();
      authManager = AuthManager(
        mockHttpClient,
        mockTokenStorage,
        mockOAuthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
        pollInterval: Duration.zero,
        delay: (_) async {},
      );
      await arrangeStartedFlow(statusResponse: http.Response(jsonEncode({"status": "pending"}), 200), expiresIn: 0);

      await expectLater(authManager.pollForResult(), throwsA(isA<TimeoutException>()));
      await expectLater(authManager.pollForResult(), throwsA(isA<StateError>()));
    });
  });

  group("cancelOAuthFlow", () {
    final completeBody = jsonEncode({
      "status": "complete",
      "accessToken": "cancel-access-token",
      "refreshToken": "cancel-refresh-token",
      "accountStatus": "existing",
      "user": {
        "id": user.id,
        "provider": user.provider.key,
        "providerUserId": user.providerUserId,
        "providerUsername": user.providerUsername,
      },
    });
    late List<Completer<http.Response>> statusResponses;
    String? storedSessionToken;

    setUp(() {
      storedSessionToken = null;
      when(
        () => mockOAuthStorage.saveOAuthSession(
          sessionToken: any(named: "sessionToken"),
          flow: any(named: "flow"),
        ),
      ).thenAnswer((invocation) async {
        storedSessionToken = invocation.namedArguments[#sessionToken] as String;
      });
      when(() => mockOAuthStorage.getOAuthSession()).thenAnswer(
        (_) async => (
          sessionToken: storedSessionToken,
          expiresAt: storedSessionToken == null ? null : DateTime.now().add(const Duration(minutes: 5)),
        ),
      );
      when(mockOAuthStorage.clearOAuthSession).thenAnswer((_) async {
        storedSessionToken = null;
      });
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});
      authManager = AuthManager(
        mockHttpClient,
        mockTokenStorage,
        mockOAuthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: mockKeyDirectory,
        pollInterval: Duration.zero,
        delay: (_) async {},
      );
      for (final provider in [AuthProvider.github, AuthProvider.google]) {
        when(
          () => mockHttpClient.post(
            Uri.parse("$authBaseUrl/auth/${provider.key}/init"),
            headers: any(named: "headers"),
            body: any(named: "body"),
          ),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode({"authUrl": "https://auth.example.com/${provider.key}", "state": "s", "expiresIn": 300}),
            200,
          ),
        );
      }
      statusResponses = [];
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/session/status"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer((_) {
        final response = Completer<http.Response>();
        statusResponses.add(response);
        return response.future;
      });
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: any(named: "accessToken"),
          refreshToken: any(named: "refreshToken"),
        ),
      ).thenAnswer((_) async {});
    });

    test("ends a pending poll and clears the pending session", () async {
      await authManager.startOAuthFlow(provider: AuthProvider.github);
      final Future<AuthLoginResult> poll = authManager.pollForResult();
      await pumpEventQueue();

      await authManager.cancelOAuthFlow();
      statusResponses.single.complete(http.Response(jsonEncode({"status": "pending"}), 200));

      await expectLater(poll, throwsA(isA<Exception>()));
      verify(mockOAuthStorage.clearOAuthSession).called(1);
      verify(mockOAuthStorage.clearAuthProvider).called(1);
      expect(statusResponses, hasLength(1));
    });

    test("a complete response arriving after cancel saves nothing", () async {
      await authManager.startOAuthFlow(provider: AuthProvider.github);
      final Future<AuthLoginResult> poll = authManager.pollForResult();
      await pumpEventQueue();

      await authManager.cancelOAuthFlow();
      statusResponses.single.complete(http.Response(completeBody, 200));

      await expectLater(poll, throwsA(isA<Exception>()));
      verifyNever(
        () => mockTokenStorage.saveTokens(
          accessToken: any(named: "accessToken"),
          refreshToken: any(named: "refreshToken"),
        ),
      );
      expect(authManager.currentState, const AuthState.initial());
    });

    test("a flow started right after cancel is kept", () async {
      await authManager.startOAuthFlow(provider: AuthProvider.github);

      final Future<void> cancel = authManager.cancelOAuthFlow();
      final Future<void> restart = authManager.startOAuthFlow(provider: AuthProvider.google);
      await cancel;
      await restart;

      verifyNever(mockOAuthStorage.clearOAuthSession);
      final Future<AuthLoginResult> poll = authManager.pollForResult();
      await pumpEventQueue();
      statusResponses.single.complete(http.Response(completeBody, 200));

      expect((await poll).user, user);
      expect(authManager.currentState, const AuthState.authenticated(user: user, replacesAccount: true));
    });

    test("a completion already persisting when Cancel runs saves nothing", () async {
      final Completer<void> saveTokens = Completer<void>();
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: any(named: "accessToken"),
          refreshToken: any(named: "refreshToken"),
        ),
      ).thenAnswer((_) => saveTokens.future);
      await authManager.startOAuthFlow(provider: AuthProvider.github);
      final Future<AuthLoginResult> poll = authManager.pollForResult();
      await pumpEventQueue();
      statusResponses.single.complete(http.Response(completeBody, 200));
      await pumpEventQueue();
      verify(
        () => mockTokenStorage.saveTokens(
          accessToken: "cancel-access-token",
          refreshToken: "cancel-refresh-token",
        ),
      ).called(1);

      final Future<void> cancel = authManager.cancelOAuthFlow();
      saveTokens.complete();

      await expectLater(poll, throwsA(isA<Exception>()));
      await cancel;
      verify(mockTokenStorage.clearTokens).called(1);
      verifyNever(() => mockTokenStorage.saveUser(any()));
      expect(authManager.currentState, const AuthState.initial());
      expect(storedSessionToken, isNull);
    });
  });

  group("AuthSession", () {
    test("hasLocallyValidSession delegates to token storage without HTTP", () async {
      when(mockTokenStorage.hasLocallyValidSession).thenAnswer((_) async => true);

      final result = await authManager.hasLocallyValidSession();

      expect(result, isTrue);
      verify(mockTokenStorage.hasLocallyValidSession).called(1);
      verifyNever(
        () => mockHttpClient.get(
          any(),
          headers: any(named: "headers"),
        ),
      );
      verifyNever(
        () => mockHttpClient.post(
          any(),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      );
    });

    test("getCurrentUser returns user when authenticated", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "valid-access-token", validityLeft: const Duration(minutes: 3)),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/me"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );

      final result = await authManager.getCurrentUser();

      expect(result, user);
      final captured = verify(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/me"),
          headers: captureAny(named: "headers"),
        ),
      );
      final headers = captured.captured.first as Map<String, String>;
      expect(headers["Authorization"], "Bearer valid-access-token");
    });

    test("getCurrentUser returns null on request error", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "valid-access-token", validityLeft: const Duration(minutes: 3)),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/me"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer((_) async => http.Response("{}", 500));

      final result = await authManager.getCurrentUser();

      expect(result, isNull);
    });

    test("invalidateAllSessions clears auth data on server success", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "valid-access-token", validityLeft: const Duration(minutes: 3)),
      );
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/logout"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response("{}", 200));
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});
      when(mockOAuthStorage.clearPkceVerifier).thenAnswer((_) async {});
      when(mockOAuthStorage.clearAuthProvider).thenAnswer((_) async {});
      when(mockOAuthStorage.clearOAuthSession).thenAnswer((_) async {});

      final states = <AuthState>[];
      final sub = authManager.authStateStream.listen(states.add);

      await authManager.invalidateAllSessions();

      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      verifyInOrder([
        () => mockKeyDirectory.deleteDeviceKeyEnrollment(),
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/logout"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
        mockTokenStorage.clearTokens,
      ]);
      verify(mockOAuthStorage.clearPkceVerifier).called(1);
      verify(mockOAuthStorage.clearAuthProvider).called(1);
      verify(mockOAuthStorage.clearOAuthSession).called(1);
      verifyNoMoreInteractions(mockOAuthStorage);
      expect(authManager.currentState, const AuthState.unauthenticated());
      expect(states.last, const AuthState.unauthenticated());
    });

    test("invalidateAllSessions does not clear local tokens when API logout fails", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "valid-access-token", validityLeft: const Duration(minutes: 3)),
      );
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/logout"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response("{}", 500));

      await expectLater(authManager.invalidateAllSessions(), throwsA(isA<StateError>()));

      verifyNever(mockTokenStorage.clearTokens);
      verifyNever(mockOAuthStorage.clearPkceVerifier);
      verifyNever(mockOAuthStorage.clearAuthProvider);
    });

    test("a failed invalidateAllSessions keeps the session able to enroll its device key again", () async {
      final keyDirectory = KeyDirectoryService(
        client: mockHttpClient,
        tokenStorage: mockTokenStorage,
        storage: _MemorySecrets(),
      );
      authManager = AuthManager(
        mockHttpClient,
        mockTokenStorage,
        mockOAuthStorage,
        FakeOAuthDeviceDescriptorProvider(),
        lastSignInStorage: lastSignInStorage,
        keyDirectory: keyDirectory,
      );
      final enrollUri = Uri.parse("$authBaseUrl/auth/device-keys");
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => "refresh-1");
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "valid-access-token", validityLeft: const Duration(minutes: 3)),
      );
      when(
        () => mockHttpClient.post(
          any(),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response("{}", 200));
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/logout"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response("{}", 500));
      await keyDirectory.enrollDeviceKey(publicKey: "device-key", force: false);

      await expectLater(authManager.invalidateAllSessions(), throwsA(isA<StateError>()));
      await keyDirectory.enrollDeviceKey(publicKey: "device-key", force: false);

      verify(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/device-keys/delete"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).called(1);
      verify(
        () => mockHttpClient.post(
          enrollUri,
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).called(2);
    });

    test("logoutCurrentDevice clears local auth data without calling API", () async {
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});
      when(mockOAuthStorage.clearPkceVerifier).thenAnswer((_) async {});
      when(mockOAuthStorage.clearAuthProvider).thenAnswer((_) async {});
      when(mockOAuthStorage.clearOAuthSession).thenAnswer((_) async {});
      await lastSignInStorage.save(provider: AuthProvider.github);

      final states = <AuthState>[];
      final sub = authManager.authStateStream.listen(states.add);

      await authManager.logoutCurrentDevice();

      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      verifyInOrder([() => mockKeyDirectory.deleteDeviceKeyEnrollment(), mockTokenStorage.clearTokens]);
      verify(mockOAuthStorage.clearPkceVerifier).called(1);
      verify(mockOAuthStorage.clearAuthProvider).called(1);
      verify(mockOAuthStorage.clearOAuthSession).called(1);
      verifyNever(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/logout"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      );
      expect(authManager.currentState, const AuthState.unauthenticated());
      expect(states.last, const AuthState.unauthenticated());
      // The login screen still marks the method signed in with last.
      expect(await authManager.lastSignedInProvider(), AuthProvider.github);
    });
  });

  group("loginWithApple", () {
    test("posts to /auth/apple/native and stores tokens on success", () async {
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/apple/native"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "accessToken": "apple-access-token",
            "refreshToken": "apple-refresh-token",
            "user": {
              "id": user.id,
              "provider": "apple",
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
            "accountStatus": "created",
          }),
          200,
        ),
      );
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "apple-access-token",
          refreshToken: "apple-refresh-token",
        ),
      ).thenAnswer((_) async {});
      when(mockOAuthStorage.clearPkceVerifier).thenAnswer((_) async {});
      when(mockOAuthStorage.clearAuthProvider).thenAnswer((_) async {});
      when(mockOAuthStorage.clearOAuthSession).thenAnswer((_) async {});

      final states = <AuthState>[];
      final sub = authManager.authStateStream.listen(states.add);

      final result = await authManager.loginWithApple(
        idToken: "apple-id-token",
        nonce: "raw-nonce",
      );

      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(result, isA<AuthLoginResult>());
      expect(result.accountStatus, AccountStatus.created);
      expect(authManager.currentState, isA<AuthAuthenticated>());
      expect(states.last, isA<AuthAuthenticated>());

      final captured = verify(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/apple/native"),
          headers: any(named: "headers"),
          body: captureAny(named: "body"),
        ),
      );
      final body = jsonDecode(captured.captured.first as String) as Map<String, dynamic>;
      expect(body["idToken"], "apple-id-token");
      expect(body["nonce"], "raw-nonce");

      verify(
        () => mockTokenStorage.saveTokens(
          accessToken: "apple-access-token",
          refreshToken: "apple-refresh-token",
        ),
      ).called(1);
      final savedAppleUser = verify(() => mockTokenStorage.saveUser(captureAny())).captured.single as AuthUser;
      expect(savedAppleUser.providerUsername, "testuser");
      verify(mockOAuthStorage.clearOAuthSession).called(1);
      expect(await authManager.lastSignedInProvider(), AuthProvider.apple);
    });

    test("throws when server returns non-2xx", () async {
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/apple/native"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response("{}", 401));

      await expectLater(
        () => authManager.loginWithApple(idToken: "token", nonce: "nonce"),
        throwsA(isA<StateError>()),
      );
    });
  });

  group("loginWithEmail", () {
    test("does not authenticate an email result when logout races token persistence", () async {
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/email"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "accessToken": "email-race-access-token",
            "refreshToken": "email-race-refresh-token",
            "user": {
              "id": user.id,
              "provider": "email",
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
            "accountStatus": "existing",
          }),
          200,
        ),
      );
      final Completer<void> saveTokens = Completer<void>();
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "email-race-access-token",
          refreshToken: "email-race-refresh-token",
        ),
      ).thenAnswer((_) => saveTokens.future);
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});

      final Future<AuthLoginResult> login = authManager.loginWithEmail(
        email: "test@example.com",
        password: "correct-password",
      );
      await pumpEventQueue();
      verify(
        () => mockTokenStorage.saveTokens(
          accessToken: "email-race-access-token",
          refreshToken: "email-race-refresh-token",
        ),
      ).called(1);

      final Future<void> logout = authManager.logoutCurrentDevice();
      saveTokens.complete();

      await expectLater(login, throwsA(isA<Exception>()));
      await logout;
      verifyNever(() => mockTokenStorage.saveUser(any()));
      expect(authManager.currentState, const AuthState.unauthenticated());
      expect(await authManager.lastSignedInProvider(), isNull);
    });

    test("posts to /auth/email and stores tokens and username on success", () async {
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/email"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "accessToken": "email-access-token",
            "refreshToken": "email-refresh-token",
            "user": {
              "id": user.id,
              "provider": "email",
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
            "accountStatus": "existing",
          }),
          200,
        ),
      );
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "email-access-token",
          refreshToken: "email-refresh-token",
        ),
      ).thenAnswer((_) async {});
      when(mockOAuthStorage.clearPkceVerifier).thenAnswer((_) async {});
      when(mockOAuthStorage.clearAuthProvider).thenAnswer((_) async {});
      when(mockOAuthStorage.clearOAuthSession).thenAnswer((_) async {});

      final result = await authManager.loginWithEmail(
        email: "test@example.com",
        password: "correct-password",
      );

      expect(result, isA<AuthLoginResult>());
      expect(result.accountStatus, AccountStatus.existing);
      expect(authManager.currentState, isA<AuthAuthenticated>());
      verify(
        () => mockTokenStorage.saveTokens(
          accessToken: "email-access-token",
          refreshToken: "email-refresh-token",
        ),
      ).called(1);
      final savedEmailUser = verify(() => mockTokenStorage.saveUser(captureAny())).captured.single as AuthUser;
      expect(savedEmailUser.providerUsername, "testuser");
      expect(await authManager.lastSignedInProvider(), AuthProvider.email);
    });

    test("rejects a malformed success body without persisting tokens", () async {
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/email"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response('{"accessToken": "only-a-token"', 200));

      await expectLater(
        () => authManager.loginWithEmail(email: "test@example.com", password: "correct-password"),
        throwsA(
          isA<Exception>().having((e) => e.toString(), "toString", startsWith("Failed to parse auth response")),
        ),
      );
      verifyNever(
        () => mockTokenStorage.saveTokens(
          accessToken: any(named: "accessToken"),
          refreshToken: any(named: "refreshToken"),
        ),
      );
      expect(authManager.currentState, const AuthState.initial());
    });

    test("throws on 401 invalid credentials", () async {
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/email"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer((_) async => http.Response("{}", 401));

      await expectLater(
        () => authManager.loginWithEmail(email: "bad@example.com", password: "wrong"),
        throwsA(isA<Exception>()),
      );
    });
  });

  group("restoreSession", () {
    test("does not overwrite a newer login when /auth/me completes later", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "restore-access-token", validityLeft: const Duration(minutes: 5)),
      );
      final Completer<http.Response> restoreResponse = Completer<http.Response>();
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/me"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer((_) => restoreResponse.future);
      when(
        () => mockHttpClient.post(
          Uri.parse("$authBaseUrl/auth/email"),
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "accessToken": "login-access-token",
            "refreshToken": "login-refresh-token",
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
            "accountStatus": "existing",
          }),
          200,
        ),
      );
      when(
        () => mockTokenStorage.saveTokens(
          accessToken: "login-access-token",
          refreshToken: "login-refresh-token",
        ),
      ).thenAnswer((_) async {});

      final Future<bool> restored = authManager.restoreSession();
      await pumpEventQueue();
      final AuthLoginResult login = await authManager.loginWithEmail(
        email: "test@example.com",
        password: "correct-password",
      );
      expect(login.user, user);

      restoreResponse.complete(
        http.Response(
          jsonEncode({
            "user": {
              "id": "restored-user",
              "provider": user.provider.key,
              "providerUserId": "restored-provider-id",
              "providerUsername": "restored-user",
            },
          }),
          200,
        ),
      );

      expect(await restored, isFalse);
      expect(authManager.currentState, const AuthState.authenticated(user: user, replacesAccount: true));
      verify(() => mockTokenStorage.saveUser(user)).called(1);
    });

    test("does not emit or save a user when logout supersedes /auth/me", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "valid-access-token", validityLeft: const Duration(minutes: 5)),
      );
      final Completer<http.Response> response = Completer<http.Response>();
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/me"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer((_) => response.future);
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});

      final Future<bool> restored = authManager.restoreSession();
      await pumpEventQueue();
      final Future<void> logout = authManager.logoutCurrentDevice();
      await logout;
      response.complete(
        http.Response(
          jsonEncode({
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );

      expect(await restored, isFalse);
      verifyNever(() => mockTokenStorage.saveUser(any()));
      expect(authManager.currentState, const AuthState.unauthenticated());
    });

    test("does not emit a restored user when logout races its user-cache write", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "valid-access-token", validityLeft: const Duration(minutes: 5)),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/me"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );
      final Completer<void> saveUser = Completer<void>();
      when(() => mockTokenStorage.saveUser(user)).thenAnswer((_) => saveUser.future);
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});

      final Future<bool> restored = authManager.restoreSession();
      await pumpEventQueue();
      verify(() => mockTokenStorage.saveUser(user)).called(1);

      final Future<void> logout = authManager.logoutCurrentDevice();
      saveUser.complete();

      expect(await restored, isFalse);
      await logout;
      expect(authManager.currentState, const AuthState.unauthenticated());
    });

    test("does not restore a local session when logout races the token read", () async {
      final Completer<bool> hasSession = Completer<bool>();
      when(() => mockTokenStorage.hasLocallyValidSession()).thenAnswer((_) => hasSession.future);
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});

      final Future<bool> restored = authManager.restoreLocalSession();
      await pumpEventQueue();
      final Future<void> logout = authManager.logoutCurrentDevice();
      hasSession.complete(true);

      expect(await restored, isFalse);
      await logout;
      verifyNever(() => mockTokenStorage.getUser());
      expect(authManager.currentState, const AuthState.unauthenticated());
    });

    test("does not emit a local user when logout races the final restore read", () async {
      when(() => mockTokenStorage.hasLocallyValidSession()).thenAnswer((_) async => true);
      final Completer<AuthUser?> userRead = Completer<AuthUser?>();
      when(() => mockTokenStorage.getUser()).thenAnswer((_) => userRead.future);
      when(mockTokenStorage.clearTokens).thenAnswer((_) async {});

      final Future<bool> restored = authManager.restoreLocalSession();
      await pumpEventQueue();
      verify(() => mockTokenStorage.getUser()).called(1);
      final Future<void> logout = authManager.logoutCurrentDevice();
      userRead.complete(user);

      expect(await restored, isFalse);
      await logout;
      expect(authManager.currentState, const AuthState.unauthenticated());
    });

    test("persists the username after restoring from /auth/me", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "valid-access-token", validityLeft: const Duration(minutes: 5)),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/me"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );

      final result = await authManager.restoreSession();

      expect(result, isTrue);
      expect(authManager.currentState, isA<AuthAuthenticated>());
      verify(() => mockTokenStorage.saveUser(user)).called(1);
    });

    // A user stored before the auth server sent the account email has none;
    // the next /auth/me from a server that sends it fills it in.
    test("fills in the account email from /auth/me and stores it with the user", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "valid-access-token", validityLeft: const Duration(minutes: 5)),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/me"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
              "email": "ada@example.com",
            },
          }),
          200,
        ),
      );

      final result = await authManager.restoreSession();

      expect(result, isTrue);
      final withEmail = user.copyWith(email: "ada@example.com");
      expect(authManager.currentState, AuthState.authenticated(user: withEmail));
      verify(() => mockTokenStorage.saveUser(withEmail)).called(1);
    });

    test("still authenticates when persisting the restored user fails", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer(
        (_) async => (token: "valid-access-token", validityLeft: const Duration(minutes: 5)),
      );
      when(
        () => mockHttpClient.get(
          Uri.parse("$authBaseUrl/auth/me"),
          headers: any(named: "headers"),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            "user": {
              "id": user.id,
              "provider": user.provider.key,
              "providerUserId": user.providerUserId,
              "providerUsername": user.providerUsername,
            },
          }),
          200,
        ),
      );
      // A transient secure-storage write failure must not block restoring a
      // session that /auth/me just confirmed.
      when(() => mockTokenStorage.saveUser(any())).thenThrow(Exception("disk full"));

      final result = await authManager.restoreSession();

      expect(result, isTrue);
      expect(authManager.currentState, isA<AuthAuthenticated>());
    });

    test("returns false and does not persist username when no valid session", () async {
      when(() => mockTokenStorage.getAccessToken()).thenAnswer((_) async => null);
      when(() => mockTokenStorage.getRefreshToken()).thenAnswer((_) async => null);

      final result = await authManager.restoreSession();

      expect(result, isFalse);
      verifyNever(() => mockTokenStorage.saveUser(any()));
    });
  });

  group("restoreLocalSession", () {
    test("emits authenticated from the stored user without any network call", () async {
      when(() => mockTokenStorage.hasLocallyValidSession()).thenAnswer((_) async => true);
      when(() => mockTokenStorage.getUser()).thenAnswer((_) async => user);

      final restored = await authManager.restoreLocalSession();

      expect(restored, isTrue);
      expect(authManager.currentState, const AuthState.authenticated(user: user));
      verifyNever(
        () => mockHttpClient.get(any(), headers: any(named: "headers")),
      );
    });

    test("returns false and leaves state untouched when no local session", () async {
      when(() => mockTokenStorage.hasLocallyValidSession()).thenAnswer((_) async => false);

      final restored = await authManager.restoreLocalSession();

      expect(restored, isFalse);
      expect(authManager.currentState, isA<AuthInitial>());
      verifyNever(() => mockTokenStorage.getUser());
    });

    test("returns false when a session is valid but no user is stored", () async {
      when(() => mockTokenStorage.hasLocallyValidSession()).thenAnswer((_) async => true);
      when(() => mockTokenStorage.getUser()).thenAnswer((_) async => null);

      final restored = await authManager.restoreLocalSession();

      expect(restored, isFalse);
      expect(authManager.currentState, isA<AuthInitial>());
    });
  });
}

String _jwtExpiringIn(Duration validity) {
  final expiry = DateTime.now().add(validity).millisecondsSinceEpoch ~/ 1000;
  return "e30.${base64Url.encode(utf8.encode(jsonEncode({"exp": expiry}))).replaceAll("=", "")}.signature";
}

class _MemorySecrets() implements SecureStorageRepository {
  @override
  void forgetPendingMasterKeyRead() {}

  final Map<SecretStorageKey, String> _values = {};

  @override
  Future<String?> read({required SecretStorageKey key}) async => _values[key];

  @override
  Future<void> write({required SecretStorageKey key, required String value}) async {
    _values[key] = value;
  }

  @override
  Future<void> delete({required SecretStorageKey key}) async {
    _values.remove(key);
  }

  @override
  Future<void> reset() async => _values.clear();

  @override
  void blockAccess({required Object error, required StackTrace stackTrace}) =>
      throw UnsupportedError("Auth-manager fixtures do not run startup recovery");
}
