import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("AuthInitRequest", () {
    test("serializes every auth-server client type", () {
      const expectedWireValues = <AuthClientType, String>{
        AuthClientType.bridge: "bridge",
        AuthClientType.app: "app",
        AuthClientType.bridgeMacos: "bridge_macos",
        AuthClientType.bridgeWindows: "bridge_windows",
        AuthClientType.bridgeLinux: "bridge_linux",
        AuthClientType.appIos: "app_ios",
        AuthClientType.appAndroid: "app_android",
        AuthClientType.appMacos: "app_macos",
        AuthClientType.appWindows: "app_windows",
        AuthClientType.appLinux: "app_linux",
      };

      for (final MapEntry(key: clientType, value: wireValue) in expectedWireValues.entries) {
        final json = AuthInitRequest(
          clientType: clientType,
          device: const DeviceInfo(name: "Device", osVersion: null, appVersion: null),
        ).toJson();

        expect(json["clientType"], wireValue);
      }
    });

    test("round-trips through JSON with a full device", () {
      const original = AuthInitRequest(
        clientType: AuthClientType.appIos,
        device: DeviceInfo(name: "Alex's iPhone", osVersion: "iOS 17.5", appVersion: "1.2.0"),
      );

      final json = original.toJson();
      final restored = AuthInitRequest.fromJson(json);

      expect(restored, equals(original));
      expect(
        json,
        equals({
          "clientType": "app_ios",
          "device": {"name": "Alex's iPhone", "osVersion": "iOS 17.5", "appVersion": "1.2.0"},
        }),
      );
    });

    test("omits null device version fields from the wire payload", () {
      const original = AuthInitRequest(
        clientType: AuthClientType.bridgeMacos,
        device: DeviceInfo(name: "Alex's MacBook Pro", osVersion: null, appVersion: null),
      );

      final json = original.toJson();

      expect(
        json,
        equals({
          "clientType": "bridge_macos",
          "device": {"name": "Alex's MacBook Pro"},
        }),
      );
      expect(AuthInitRequest.fromJson(json), equals(original));
    });
  });

  group("AuthInitResponse", () {
    test("round-trips through JSON", () {
      const original = AuthInitResponse(
        authUrl: "https://example.com/auth",
        state: "state-123",
        expiresIn: 600,
      );

      final json = original.toJson();
      final restored = AuthInitResponse.fromJson(json);

      expect(restored, equals(original));
      expect(
        json,
        equals({
          "authUrl": "https://example.com/auth",
          "state": "state-123",
          "expiresIn": 600,
        }),
      );
    });
  });

  group("AuthSessionStatusResponse", () {
    test("round-trips pending status", () {
      const original = AuthSessionStatusResponse.pending();

      final json = original.toJson();
      final restored = AuthSessionStatusResponse.fromJson(json);

      expect(restored, equals(original));
      expect(json, equals({"status": "pending"}));
    });

    test("round-trips denied status", () {
      const original = AuthSessionStatusResponse.denied();

      final json = original.toJson();
      final restored = AuthSessionStatusResponse.fromJson(json);

      expect(restored, equals(original));
      expect(json, equals({"status": "denied"}));
    });

    test("round-trips expired status", () {
      const original = AuthSessionStatusResponse.expired();

      final json = original.toJson();
      final restored = AuthSessionStatusResponse.fromJson(json);

      expect(restored, equals(original));
      expect(json, equals({"status": "expired"}));
    });

    test("round-trips error status", () {
      const original = AuthSessionStatusResponse.error(message: "timeout");

      final json = original.toJson();
      final restored = AuthSessionStatusResponse.fromJson(json);

      expect(restored, equals(original));
      expect(json, equals({"status": "error", "message": "timeout"}));
    });

    test("round-trips complete status with tokens and user", () {
      const original = AuthSessionStatusResponse.complete(
        accessToken: "access-token",
        refreshToken: "refresh-token",
        user: AuthUser(
          id: "user-1",
          provider: AuthProvider.github,
          providerUserId: "12345",
          providerUsername: "octocat",
          email: null,
        ),
        accountStatus: AccountStatus.created,
      );

      final json = original.toJson();
      final restored = AuthSessionStatusResponse.fromJson(json);

      expect(restored, equals(original));
      expect(
        json,
        equals({
          "status": "complete",
          "accessToken": "access-token",
          "refreshToken": "refresh-token",
          "user": {
            "id": "user-1",
            "provider": "github",
            "providerUserId": "12345",
            "providerUsername": "octocat",
          },
          "accountStatus": "created",
        }),
      );
    });

    test("maps a newer account status to unknown", () {
      final response = AuthSessionStatusResponse.fromJson({
        "status": "complete",
        "accessToken": "access-token",
        "refreshToken": "refresh-token",
        "user": {
          "id": "user-1",
          "provider": "github",
          "providerUserId": "12345",
          "providerUsername": "octocat",
        },
        "accountStatus": "future_status",
      });

      expect(
        response,
        isA<AuthSessionStatusResponseComplete>().having(
          (complete) => complete.accountStatus,
          "accountStatus",
          AccountStatus.unknown,
        ),
      );
    });
  });

  group("AuthLoginResponse", () {
    test("parses account creation status separately from refresh responses", () {
      final response = AuthLoginResponse.fromJson({
        "accessToken": "access-token",
        "refreshToken": "refresh-token",
        "user": {
          "id": "user-1",
          "provider": "apple",
          "providerUserId": "apple-1",
          "providerUsername": null,
        },
        "accountStatus": "existing",
      });

      expect(response.accountStatus, AccountStatus.existing);
      expect(response.user.provider, AuthProvider.apple);
    });
  });

  group("AuthUser email", () {
    // What the auth server sent before it added the account email, and what
    // apps stored for the signed-in user until then.
    const oldShape = <String, dynamic>{
      "id": "user-1",
      "provider": "google",
      "providerUserId": "google-1",
      "providerUsername": null,
    };

    test("an old server's user, or a user stored before email, decodes with no email", () {
      expect(AuthUser.fromJson(oldShape).email, isNull);
      expect(
        AuthLoginResponse.fromJson({
          "accessToken": "a",
          "refreshToken": "r",
          "user": oldShape,
          "accountStatus": "existing",
        }).user.email,
        isNull,
      );
    });

    test("a user with an email keeps it through a toJson and fromJson round trip", () {
      const user = AuthUser(
        id: "user-1",
        provider: AuthProvider.google,
        providerUserId: "google-1",
        providerUsername: null,
        email: "ada@example.com",
      );

      expect(AuthUser.fromJson(user.toJson()), user);
    });

    // Older apps and bridges decode with these same models: a key they don't
    // know, such as email for them, must not fail /auth/me or a stored user.
    test("/auth/me from a newer server decodes, ignoring keys this build does not know", () {
      final response = AuthMeResponse.fromJson({
        "user": {...oldShape, "email": "ada@example.com", "addedLater": true},
        "alsoAddedLater": 1,
      });

      expect(response.user.email, "ada@example.com");
      expect(AuthUser.fromJson({...oldShape, "addedLater": true}).email, isNull);
    });
  });
}
