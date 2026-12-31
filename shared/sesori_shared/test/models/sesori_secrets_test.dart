import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  const older = {
    "id": "sec-1",
    "title": "Shop key",
    "note": null,
    "form": "key",
    "retention": "persistent",
    "askedBy": "Orders",
    "receivedAt": 1,
    "expiresAt": null,
    "lastUsedAt": null,
    "alwaysAllowed": true,
  };

  test("a secret from an older bridge has no permission and no users", () {
    final secret = SesoriSecretSummary.fromJson(older);
    expect((secret.permission, secret.usableBy, secret.alwaysAllowed), (null, null, true));
  });

  test("a permission this build does not know is unknown, never allowed", () {
    final secret = SesoriSecretSummary.fromJson({
      ...older,
      "alwaysAllowed": false,
      "permission": {"type": "whileCharging"},
    });
    expect(secret.permission, const SesoriSecretPermission.unknown());
    expect(secret.alwaysAllowed, isFalse);
  });
}
