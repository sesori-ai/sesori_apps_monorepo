import "dart:convert";

import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart" show AuthSecretKey, OAuthHandoff, SavedOAuthFlow;
import "package:sesori_auth/src/storage/last_sign_in_storage.dart";
import "package:sesori_auth/src/storage/oauth_storage_service.dart";
import "package:sesori_auth/src/storage/token_storage_service.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart" show AuthProvider, AuthUser, parseJwtExpiry;
import "package:test/test.dart";

class MockSecrets() extends Mock implements SecureStorageRepository;

void main() {
  late MockSecrets mockStorage;
  late TokenStorageService tokenStorageService;
  late OAuthStorageService oauthStorageService;

  setUpAll(() => registerFallbackValue(AuthSecretKey.oauthProvider));

  setUp(() {
    mockStorage = MockSecrets();
    tokenStorageService = TokenStorageService(storage: mockStorage);
    oauthStorageService = OAuthStorageService(storage: mockStorage);
  });

  group("TokenStorageService", () {
    test("saveTokens writes access and refresh tokens", () async {
      // given
      when(() => mockStorage.write(key: AuthSecretKey.accessToken, value: "test_access_token_12345"))
          .thenAnswer((_) async {
            return;
          });
      when(() => mockStorage.write(key: AuthSecretKey.refreshToken, value: "test_refresh_token_67890"))
          .thenAnswer((_) async {
            return;
          });

      // when
      await tokenStorageService.saveTokens(
        accessToken: "test_access_token_12345",
        refreshToken: "test_refresh_token_67890",
      );

      // then
      verify(() => mockStorage.write(key: AuthSecretKey.accessToken, value: "test_access_token_12345")).called(1);
      verify(() => mockStorage.write(key: AuthSecretKey.refreshToken, value: "test_refresh_token_67890")).called(1);
    });

    test("saveTokens rethrows on storage error", () async {
      // given
      final error = Exception("write failed");
      when(() => mockStorage.write(key: AuthSecretKey.accessToken, value: "token")).thenThrow(error);

      // when/then
      await expectLater(
        tokenStorageService.saveTokens(accessToken: "token", refreshToken: "refresh"),
        throwsA(same(error)),
      );
      verify(() => mockStorage.write(key: AuthSecretKey.accessToken, value: "token")).called(1);
    });

    test("getAccessToken returns null when storage returns null", () async {
      // given
      when(() => mockStorage.read(key: AuthSecretKey.accessToken)).thenAnswer((_) async => null);

      // when
      final result = await tokenStorageService.getAccessToken();

      // then
      verify(() => mockStorage.read(key: AuthSecretKey.accessToken)).called(1);
      expect(result, isNull);
    });

    test("getAccessToken returns null when storage returns empty string", () async {
      // given
      when(() => mockStorage.read(key: AuthSecretKey.accessToken)).thenAnswer((_) async => "");

      // when
      final result = await tokenStorageService.getAccessToken();

      // then
      verify(() => mockStorage.read(key: AuthSecretKey.accessToken)).called(1);
      expect(result, isNull);
    });

    test("getAccessToken returns null when token is not a parseable JWT", () async {
      // given
      when(() => mockStorage.read(key: AuthSecretKey.accessToken)).thenAnswer((_) async => "opaque-token");

      // when
      final result = await tokenStorageService.getAccessToken();

      // then
      verify(() => mockStorage.read(key: AuthSecretKey.accessToken)).called(1);
      expect(result, isNull);
    });

    test("getAccessToken returns null when JWT is expired", () async {
      // given
      final pastExp = DateTime.now().toUtc().subtract(const Duration(minutes: 2));
      when(
        () => mockStorage.read(key: AuthSecretKey.accessToken),
      ).thenAnswer((_) async => buildJwt(exp: pastExp.millisecondsSinceEpoch ~/ 1000));

      // when
      final result = await tokenStorageService.getAccessToken();

      // then
      verify(() => mockStorage.read(key: AuthSecretKey.accessToken)).called(1);
      expect(result, isNull);
    });

    test("getAccessToken returns token and validityLeft for valid non-expired JWT", () async {
      // given
      final futureExp = DateTime.now().toUtc().add(const Duration(minutes: 10));
      final accessToken = buildJwt(exp: futureExp.millisecondsSinceEpoch ~/ 1000);
      when(() => mockStorage.read(key: AuthSecretKey.accessToken)).thenAnswer((_) async => accessToken);

      // when
      final result = await tokenStorageService.getAccessToken();

      // then
      verify(() => mockStorage.read(key: AuthSecretKey.accessToken)).called(1);
      expect(result, isNotNull);
      expect(result?.token, accessToken);
      if (result == null) fail("no access token was returned");
      expect(result.validityLeft, greaterThan(Duration.zero));
      expect(result.validityLeft, lessThanOrEqualTo(const Duration(minutes: 10)));
    });

    test("getRefreshToken reads with correct key and returns value", () async {
      // given
      when(() => mockStorage.read(key: AuthSecretKey.refreshToken)).thenAnswer((_) async => "stored_refresh_token");

      // when
      final result = await tokenStorageService.getRefreshToken();

      // then
      verify(() => mockStorage.read(key: AuthSecretKey.refreshToken)).called(1);
      expect(result, "stored_refresh_token");
    });

    test("getRefreshToken returns null on storage error", () async {
      // given
      when(() => mockStorage.read(key: AuthSecretKey.refreshToken)).thenThrow(Exception("read failed"));

      // when
      final result = await tokenStorageService.getRefreshToken();

      // then
      verify(() => mockStorage.read(key: AuthSecretKey.refreshToken)).called(1);
      expect(result, isNull);
    });

    test("hasLocallyValidSession returns true when refresh token is not expired", () async {
      final futureExp = DateTime.now().toUtc().add(const Duration(minutes: 10));
      final refreshToken = buildJwt(exp: futureExp.millisecondsSinceEpoch ~/ 1000);
      when(() => mockStorage.read(key: AuthSecretKey.accessToken)).thenAnswer((_) async => null);
      when(() => mockStorage.read(key: AuthSecretKey.refreshToken)).thenAnswer((_) async => refreshToken);

      final result = await tokenStorageService.hasLocallyValidSession();

      verify(() => mockStorage.read(key: AuthSecretKey.refreshToken)).called(1);
      expect(result, isTrue);
    });

    test("hasLocallyValidSession returns true for valid access token with opaque refresh token", () async {
      final futureExp = DateTime.now().toUtc().add(const Duration(minutes: 10));
      final accessToken = buildJwt(exp: futureExp.millisecondsSinceEpoch ~/ 1000);
      when(() => mockStorage.read(key: AuthSecretKey.accessToken)).thenAnswer((_) async => accessToken);
      when(() => mockStorage.read(key: AuthSecretKey.refreshToken)).thenAnswer((_) async => "opaque-refresh-token");

      final result = await tokenStorageService.hasLocallyValidSession();

      verify(() => mockStorage.read(key: AuthSecretKey.refreshToken)).called(1);
      verify(() => mockStorage.read(key: AuthSecretKey.accessToken)).called(1);
      expect(result, isTrue);
    });

    test("hasLocallyValidSession returns false when refresh token is expired", () async {
      final pastExp = DateTime.now().toUtc().subtract(const Duration(minutes: 2));
      final refreshToken = buildJwt(exp: pastExp.millisecondsSinceEpoch ~/ 1000);
      when(() => mockStorage.read(key: AuthSecretKey.accessToken)).thenAnswer((_) async => null);
      when(() => mockStorage.read(key: AuthSecretKey.refreshToken)).thenAnswer((_) async => refreshToken);

      final result = await tokenStorageService.hasLocallyValidSession();

      verify(() => mockStorage.read(key: AuthSecretKey.refreshToken)).called(1);
      expect(result, isFalse);
    });

    test("hasLocallyValidSession returns false when refresh token cannot be parsed", () async {
      when(() => mockStorage.read(key: AuthSecretKey.accessToken)).thenAnswer((_) async => null);
      when(() => mockStorage.read(key: AuthSecretKey.refreshToken)).thenAnswer((_) async => "opaque-token");

      final result = await tokenStorageService.hasLocallyValidSession();

      verify(() => mockStorage.read(key: AuthSecretKey.refreshToken)).called(1);
      expect(result, isFalse);
    });

    test("saveUser writes the json-encoded user", () async {
      // given
      const testUser = AuthUser(
        id: "user-1",
        provider: AuthProvider.github,
        providerUserId: "gh-1",
        providerUsername: "octocat",
        email: null,
      );
      final encoded = jsonEncode(testUser.toJson());
      when(() => mockStorage.delete(key: AuthSecretKey.endedSessionAccountId)).thenAnswer((_) async {});
      when(() => mockStorage.write(key: AuthSecretKey.user, value: encoded)).thenAnswer((_) async {
        return;
      });

      // when
      await tokenStorageService.saveUser(testUser);

      // then
      verify(() => mockStorage.write(key: AuthSecretKey.user, value: encoded)).called(1);
    });

    test("saveUser deletes the key when user is null", () async {
      // given
      when(() => mockStorage.delete(key: AuthSecretKey.user)).thenAnswer((_) async {
        return;
      });

      // when
      await tokenStorageService.saveUser(null);

      // then
      verify(() => mockStorage.delete(key: AuthSecretKey.user)).called(1);
    });

    test("getUser parses the stored user", () async {
      // given
      const testUser = AuthUser(
        id: "user-1",
        provider: AuthProvider.github,
        providerUserId: "gh-1",
        providerUsername: "octocat",
        email: null,
      );
      when(() => mockStorage.read(key: AuthSecretKey.user)).thenAnswer((_) async => jsonEncode(testUser.toJson()));

      // when
      final result = await tokenStorageService.getUser();

      // then
      verify(() => mockStorage.read(key: AuthSecretKey.user)).called(1);
      expect(result, testUser);
    });

    test("getUser restores a user stored before the account email, with no email", () async {
      // The stored shape every released app wrote before the email was sent.
      when(() => mockStorage.read(key: AuthSecretKey.user)).thenAnswer(
        (_) async =>
            jsonEncode({"id": "user-1", "provider": "github", "providerUserId": "gh-1", "providerUsername": null}),
      );

      final result = await tokenStorageService.getUser();

      expect(result?.id, "user-1");
      expect(result?.email, isNull);
    });

    test("a stored user keeps its account email through saveUser and getUser", () async {
      const testUser = AuthUser(
        id: "user-1",
        provider: AuthProvider.google,
        providerUserId: "g-1",
        providerUsername: null,
        email: "ada@example.com",
      );
      final encoded = jsonEncode(testUser.toJson());
      when(() => mockStorage.delete(key: AuthSecretKey.endedSessionAccountId)).thenAnswer((_) async {});
      when(() => mockStorage.write(key: AuthSecretKey.user, value: encoded)).thenAnswer((_) async {});
      when(() => mockStorage.read(key: AuthSecretKey.user)).thenAnswer((_) async => encoded);

      await tokenStorageService.saveUser(testUser);

      verify(() => mockStorage.write(key: AuthSecretKey.user, value: encoded)).called(1);
      expect(encoded, contains("ada@example.com"));
      expect(await tokenStorageService.getUser(), testUser);
    });

    test("getUser returns null when nothing is stored", () async {
      // given
      when(() => mockStorage.read(key: AuthSecretKey.user)).thenAnswer((_) async => null);

      // when
      final result = await tokenStorageService.getUser();

      // then
      expect(result, isNull);
    });

    test("getUser returns null on invalid stored json", () async {
      // given
      when(() => mockStorage.read(key: AuthSecretKey.user)).thenAnswer((_) async => "not-json");

      // when
      final result = await tokenStorageService.getUser();

      // then
      expect(result, isNull);
    });

    test("getUser returns null on storage error", () async {
      // given
      when(() => mockStorage.read(key: AuthSecretKey.user)).thenThrow(Exception("read failed"));

      // when
      final result = await tokenStorageService.getUser();

      // then
      verify(() => mockStorage.read(key: AuthSecretKey.user)).called(1);
      expect(result, isNull);
    });

    test("clearTokens deletes the tokens, the user and the ended session's account", () async {
      // given
      when(() => mockStorage.delete(key: AuthSecretKey.accessToken)).thenAnswer((_) async {
        return;
      });
      when(() => mockStorage.delete(key: AuthSecretKey.refreshToken)).thenAnswer((_) async {
        return;
      });
      when(() => mockStorage.delete(key: AuthSecretKey.user)).thenAnswer((_) async {
        return;
      });

      when(() => mockStorage.delete(key: AuthSecretKey.endedSessionAccountId)).thenAnswer((_) async {});

      // when
      await tokenStorageService.clearTokens();

      // then
      verify(() => mockStorage.delete(key: AuthSecretKey.accessToken)).called(1);
      verify(() => mockStorage.delete(key: AuthSecretKey.refreshToken)).called(1);
      verify(() => mockStorage.delete(key: AuthSecretKey.user)).called(1);
      verify(() => mockStorage.delete(key: AuthSecretKey.endedSessionAccountId)).called(1);
    });

    group("parseJwtExpiry", () {
      test("valid JWT with exp returns correct DateTime", () {
        final exp = DateTime.utc(2040, 1, 1, 12, 30, 45);
        final token = buildJwt(exp: exp.millisecondsSinceEpoch ~/ 1000);

        final result = parseJwtExpiry(token);

        expect(result, exp);
      });

      test("JWT with no exp returns null", () {
        final payload = base64Url.encode(utf8.encode('{"sub":"user-1"}'));
        final token = "eyJhbGciOiJIUzI1NiJ9.$payload.fake_sig";

        final result = parseJwtExpiry(token);

        expect(result, isNull);
      });

      test("JWT with non-int exp returns null", () {
        final payload = base64Url.encode(utf8.encode('{"exp":"1700000000"}'));
        final token = "eyJhbGciOiJIUzI1NiJ9.$payload.fake_sig";

        final result = parseJwtExpiry(token);

        expect(result, isNull);
      });

      test("token with fewer than 3 parts returns null", () {
        final result = parseJwtExpiry("not.a.jwt");

        expect(result, isNull);
      });

      test("invalid base64 payload returns null", () {
        const token = "eyJhbGciOiJIUzI1NiJ9.invalid%%%payload.fake_sig";

        final result = parseJwtExpiry(token);

        expect(result, isNull);
      });

      test("invalid JSON payload returns null", () {
        final payload = base64Url.encode(utf8.encode("this is not json"));
        final token = "eyJhbGciOiJIUzI1NiJ9.$payload.fake_sig";

        final result = parseJwtExpiry(token);

        expect(result, isNull);
      });
    });
  });

  group("OAuthStorageService", () {
    test("a saved sign-in uses its typed secret identities and is cleared whole", () async {
      final values = <SecretStorageKey, String>{};
      when(
        () => mockStorage.write(
          key: any(named: "key"),
          value: any(named: "value"),
        ),
      ).thenAnswer((call) async {
        values[call.namedArguments[#key] as SecretStorageKey] = call.namedArguments[#value] as String;
      });
      when(() => mockStorage.read(key: any(named: "key")))
          .thenAnswer((call) async => values[call.namedArguments[#key]]);
      when(() => mockStorage.delete(key: any(named: "key"))).thenAnswer((call) async {
        values.remove(call.namedArguments[#key]);
      });
      final expiry = DateTime.utc(2030, 4, 5, 6, 7, 8);
      final authUrl = Uri.parse("https://example.com/sign-in?state=fixture");

      await oauthStorageService.saveOAuthSession(
        sessionToken: "fixture-session",
        flow: SavedOAuthFlow(
          provider: AuthProvider.github,
          handoff: OAuthHandoff(authUrl: authUrl, expiresAt: expiry, deviceName: "Test iPhone"),
        ),
      );

      expect(values, {
        AuthSecretKey.oauthSessionToken: "fixture-session",
        AuthSecretKey.oauthSessionExpiry: expiry.toIso8601String(),
        AuthSecretKey.oauthProvider: "github",
        AuthSecretKey.oauthAuthUrl: authUrl.toString(),
        AuthSecretKey.oauthDeviceName: "Test iPhone",
      });
      expect(await oauthStorageService.getOAuthSession(), (sessionToken: "fixture-session", expiresAt: expiry));
      final saved = await oauthStorageService.getSavedOAuthFlow();
      expect(saved?.flow.provider, AuthProvider.github);
      expect(saved?.flow.handoff.authUrl, authUrl);

      // Saved by an older app version: no page to show, so nothing to pick up.
      values.remove(AuthSecretKey.oauthAuthUrl);
      expect(await oauthStorageService.getSavedOAuthFlow(), isNull);

      await oauthStorageService.clearAuthProvider();
      await oauthStorageService.clearOAuthSession();
      expect(values, isEmpty);
    });

    test("clearPkceVerifier deletes with correct key", () async {
      // given
      when(() => mockStorage.delete(key: AuthSecretKey.pkceVerifier)).thenAnswer((_) async {
        return;
      });

      // when
      await oauthStorageService.clearPkceVerifier();

      // then
      verify(() => mockStorage.delete(key: AuthSecretKey.pkceVerifier)).called(1);
    });

    test("clearAuthProvider deletes with correct key", () async {
      // given
      when(() => mockStorage.delete(key: AuthSecretKey.oauthProvider)).thenAnswer((_) async {
        return;
      });

      // when
      await oauthStorageService.clearAuthProvider();

      // then
      verify(() => mockStorage.delete(key: AuthSecretKey.oauthProvider)).called(1);
    });
  });

  test("LastSignInStorage never fails a sign-in: storage errors are logged, not thrown", () async {
    when(() => mockStorage.write(key: AuthSecretKey.lastSignInProvider, value: "github"))
        .thenThrow(StateError("locked"));
    when(() => mockStorage.read(key: AuthSecretKey.lastSignInProvider)).thenThrow(StateError("locked"));
    final storage = LastSignInStorage(storage: mockStorage);

    await storage.save(provider: AuthProvider.github);

    expect(await storage.read(), isNull);
  });
}

String buildJwt({required int exp}) {
  final payload = base64Url.encode(utf8.encode('{"exp":$exp}'));
  return "eyJhbGciOiJIUzI1NiJ9.$payload.fake_sig";
}
