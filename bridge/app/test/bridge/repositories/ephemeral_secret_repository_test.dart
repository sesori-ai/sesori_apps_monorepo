import "package:sesori_bridge/src/repositories/ephemeral_secret_repository.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("summaries list the secrets newest first, with metadata only", () {
    final repository = EphemeralSecretRepository();
    addTearDown(repository.dispose);
    repository.save(
      secret: StoredSecret(
        id: "old",
        value: const SecretKeyValue(key: "sk-live-1"),
        title: "API key",
        receiverSessionIds: {"ses-a"},
        receivedAt: DateTime.utc(2026),
        alwaysAllowed: true,
        lastUsedAt: DateTime.utc(2026, 1, 1, 2),
      ),
    );
    repository.save(
      secret: StoredSecret(
        id: "new",
        value: const SecretLoginValue(username: "ana", password: "hunter2"),
        title: "Staging login",
        receiverSessionIds: {"ses-b"},
        receivedAt: DateTime.utc(2026, 1, 1, 1),
        alwaysAllowed: false,
        lastUsedAt: null,
      ),
    );

    final summaries = repository.summaries(askedBy: {"old": "Builder"});

    expect(summaries, [
      SesoriSecretSummary(
        id: "new",
        title: "Staging login",
        form: PageSecretForm.usernamePassword,
        retention: PageSecretRetention.ephemeral,
        askedBy: null,
        receivedAt: DateTime.utc(2026, 1, 1, 1).millisecondsSinceEpoch,
        expiresAt: DateTime.utc(2026, 1, 2, 1).millisecondsSinceEpoch,
        lastUsedAt: null,
        alwaysAllowed: false,
      ),
      SesoriSecretSummary(
        id: "old",
        title: "API key",
        form: PageSecretForm.key,
        retention: PageSecretRetention.ephemeral,
        askedBy: "Builder",
        receivedAt: DateTime.utc(2026).millisecondsSinceEpoch,
        expiresAt: DateTime.utc(2026, 1, 2).millisecondsSinceEpoch,
        lastUsedAt: DateTime.utc(2026, 1, 1, 2).millisecondsSinceEpoch,
        alwaysAllowed: true,
      ),
    ]);
    expect(summaries.map((summary) => summary.toJson().toString()).join(), isNot(contains("hunter2")));
  });
}
