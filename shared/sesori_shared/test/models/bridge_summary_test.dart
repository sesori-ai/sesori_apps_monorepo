import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

Map<String, Object?> _summaryJson({required String platform, required String status}) => {
  "id": "br_abc12345",
  "name": "Studio",
  "hostname": "alex-macbook",
  "platform": platform,
  "status": status,
  "addedAt": "2026-06-01T12:00:00.000Z",
  "lastSeenAt": null,
};

void main() {
  group("BridgeSummary", () {
    test("round-trips through JSON", () {
      final original = BridgeSummary(
        id: "br_abc12345",
        name: "Studio",
        hostname: "alex-macbook",
        platform: BridgePlatform.macos,
        status: BridgeRegistrationStatus.active,
        addedAt: DateTime.utc(2026, 6, 1, 12),
        lastSeenAt: DateTime.utc(2026, 6, 10, 9, 30),
        kind: BridgeKind.desktop,
        identityKey: "11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo=",
        legacyHandshakeAllowed: false,
      );

      final json = original.toJson();
      final restored = BridgeSummary.fromJson(json);

      expect(json["name"], equals("Studio"));
      expect(json["hostname"], equals("alex-macbook"));
      expect(json["platform"], equals("macos"));
      expect(json["status"], equals("active"));
      expect(json["kind"], equals("desktop"));
      expect(json["identityKey"], equals("11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo="));
      expect(json["legacyHandshakeAllowed"], isFalse);
      expect(restored, equals(original));
    });

    test("parses a summary from a server before the key directory", () {
      // Such a server has no identity keys, so every bridge it lists may
      // still answer with the legacy handshake.
      final restored = BridgeSummary.fromJson(_summaryJson(platform: "macos", status: "active"));

      expect(restored.identityKey, isNull);
      expect(restored.legacyHandshakeAllowed, isTrue);
    });

    test("parses the identity key and the legacy flag", () {
      final restored = BridgeSummary.fromJson({
        ..._summaryJson(platform: "macos", status: "active"),
        "identityKey": "11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo=",
        "legacyHandshakeAllowed": false,
      });

      expect(restored.identityKey, equals("11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo="));
      expect(restored.legacyHandshakeAllowed, isFalse);
    });

    test("parses the display name and the hostname", () {
      final restored = BridgeSummary.fromJson(_summaryJson(platform: "macos", status: "active"));

      expect(restored.name, equals("Studio"));
      expect(restored.hostname, equals("alex-macbook"));
    });

    test("throws when the hostname is absent", () {
      final json = _summaryJson(platform: "macos", status: "active")..remove("hostname");

      expect(() => BridgeSummary.fromJson(json), throwsA(isA<TypeError>()));
    });

    test("parses null lastSeenAt", () {
      final restored = BridgeSummary.fromJson(_summaryJson(platform: "linux", status: "inactive"));

      expect(restored.id, equals("br_abc12345"));
      expect(restored.lastSeenAt, isNull);
    });

    test("parses both registration statuses", () {
      expect(
        BridgeSummary.fromJson(_summaryJson(platform: "macos", status: "active")).status,
        BridgeRegistrationStatus.active,
      );
      expect(
        BridgeSummary.fromJson(_summaryJson(platform: "macos", status: "inactive")).status,
        BridgeRegistrationStatus.inactive,
      );
    });

    test("throws when the status is absent", () {
      final json = _summaryJson(platform: "macos", status: "active")..remove("status");

      expect(() => BridgeSummary.fromJson(json), throwsA(isA<ArgumentError>()));
    });

    test("parses every known platform", () {
      expect(BridgeSummary.fromJson(_summaryJson(platform: "macos", status: "active")).platform, BridgePlatform.macos);
      expect(
        BridgeSummary.fromJson(_summaryJson(platform: "windows", status: "active")).platform,
        BridgePlatform.windows,
      );
      expect(BridgeSummary.fromJson(_summaryJson(platform: "linux", status: "active")).platform, BridgePlatform.linux);
    });

    test("parses a missing kind as unknown", () {
      // Servers before kind was returned omit the field.
      final restored = BridgeSummary.fromJson(_summaryJson(platform: "macos", status: "active"));

      expect(restored.kind, isNull);
    });

    test("parses both known kinds", () {
      expect(
        BridgeSummary.fromJson({..._summaryJson(platform: "macos", status: "active"), "kind": "desktop"}).kind,
        BridgeKind.desktop,
      );
      expect(
        BridgeSummary.fromJson({..._summaryJson(platform: "linux", status: "active"), "kind": "cli"}).kind,
        BridgeKind.cli,
      );
    });

    test("parses a null or unrecognised kind as unknown", () {
      // Null is what the server returns for a bridge that registered before
      // kind existed; an unrecognised value is a kind a newer server knows.
      expect(BridgeSummary.fromJson({..._summaryJson(platform: "macos", status: "active"), "kind": null}).kind, isNull);
      expect(
        BridgeSummary.fromJson({..._summaryJson(platform: "macos", status: "active"), "kind": "container"}).kind,
        isNull,
      );
    });

    test("parses an unrecognised platform as unknown", () {
      final restored = BridgeSummary.fromJson(_summaryJson(platform: "freebsd", status: "active"));

      expect(restored.platform, BridgePlatform.unknown);
    });
  });

  group("BridgesListResponse", () {
    test("parses the bridges list", () {
      final response = BridgesListResponse.fromJson({
        "bridges": [
          {
            "id": "br_abc12345",
            "name": "alex-macbook",
            "hostname": "alex-macbook",
            "platform": "macos",
            "status": "active",
            "addedAt": "2026-06-01T12:00:00.000Z",
            "lastSeenAt": null,
          },
        ],
      });

      expect(response.bridges, hasLength(1));
      expect(response.bridges.single.id, equals("br_abc12345"));
    });

    test("parses an empty bridges list", () {
      final response = BridgesListResponse.fromJson({"bridges": <Object>[]});

      expect(response.bridges, isEmpty);
    });

    test("throws when the key is absent", () {
      // The endpoint always returns a bridges array, so a missing key means a
      // broken or incompatible server — fail fast instead of silently
      // treating it as "no bridges".
      expect(
        () => BridgesListResponse.fromJson(const {}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group("AuthMeResponse", () {
    test("parses without a bridges key", () {
      // Registered bridges moved to the dedicated `GET /auth/bridges`
      // endpoint, so `/auth/me` no longer carries them.
      final response = AuthMeResponse.fromJson({
        "user": {
          "id": "user-1",
          "provider": "github",
          "providerUserId": "12345",
          "providerUsername": "octocat",
        },
      });

      expect(response.user.id, equals("user-1"));
    });

    test("ignores a legacy bridges key", () {
      // Servers mid-rollout may still include the removed field; unknown
      // keys are ignored.
      final response = AuthMeResponse.fromJson({
        "user": {
          "id": "user-1",
          "provider": "github",
          "providerUserId": "12345",
          "providerUsername": "octocat",
        },
        "bridges": [
          {
            "id": "br_abc12345",
            "name": "alex-macbook",
            "hostname": "alex-macbook",
            "platform": "macos",
            "status": "active",
            "addedAt": "2026-06-01T12:00:00.000Z",
            "lastSeenAt": null,
          },
        ],
      });

      expect(response.user.providerUsername, equals("octocat"));
    });
  });
}
