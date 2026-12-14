import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _key = "11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo=";

void main() {
  group("DeviceKeysResponse", () {
    test("parses the directory reply", () {
      final response = DeviceKeysResponse.fromJson({
        "deviceKeys": [
          {"publicKey": _key, "createdAt": "2026-12-14T10:00:00.000Z"},
        ],
        "legacyClientsRefused": false,
      });

      expect(response.deviceKeys.single.publicKey, equals(_key));
      expect(response.deviceKeys.single.createdAt, equals(DateTime.utc(2026, 12, 14, 10)));
      expect(response.legacyClientsRefused, isFalse);
    });

    test("round-trips through JSON", () {
      final original = DeviceKeysResponse(
        deviceKeys: [DeviceKeySummary(publicKey: _key, createdAt: DateTime.utc(2026, 12, 14))],
        legacyClientsRefused: true,
      );

      expect(DeviceKeysResponse.fromJson(original.toJson()), equals(original));
    });
  });

  group("DeviceKeyRequest", () {
    test("serializes the refresh token and the public key", () {
      const request = DeviceKeyRequest(refreshToken: "refresh-jwt", publicKey: _key);

      expect(request.toJson(), equals({"refreshToken": "refresh-jwt", "publicKey": _key}));
      expect(DeviceKeyRequest.fromJson(request.toJson()), equals(request));
    });
  });

  group("BridgeIdentityKeyRequest", () {
    test("serializes the refresh token and the identity key", () {
      const request = BridgeIdentityKeyRequest(refreshToken: "refresh-jwt", identityKey: _key);

      expect(request.toJson(), equals({"refreshToken": "refresh-jwt", "identityKey": _key}));
      expect(BridgeIdentityKeyRequest.fromJson(request.toJson()), equals(request));
    });
  });
}
