import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:test/test.dart";

void main() {
  test("hides the value of a secret's name in any spelling", () {
    for (final name in [
      "api_key", "apiKey", "X-Api-Key", "accessKey", "secretKey", "private_key", "signingKey", "encryption-key", //
      "token", "accessToken", "authToken", "clientSecret", "secrets", "password", "db_passwd", "passcode", //
      "credentials", "jwt", "passphrase", "mnemonic", "seedPhrase", "seed_phrase", "recovery phrase", "sessionCookie",
      "mnemonicPhrase", "mnemonic_words", "mnemonics", "passphrases", "passcodes", "cookieJar", "credentialsJson", //
      "passwordConfirm", "apiKeyValue", "seed", "seed_words", "sshKey", "ssh_key", "ssh-key",
    ]) {
      for (final text in ["$name: made-up", "$name=made-up", '{"$name": "made-up"}', "$name: x"]) {
        final redacted = redactSecrets(text: text);
        expect(redacted, isNot(contains("made-up")), reason: text);
        expect(redacted, contains("[REDACTED]"), reason: text);
      }
    }
  });

  test("hides every word of a phrase and every pair of a cookie", () {
    expect(redactSecrets(text: "mnemonic: abandon ability able\nnext line"), "mnemonic=[REDACTED]\nnext line");
    expect(redactSecrets(text: "Cookie: sid=made-up; theme=dark"), "Cookie=[REDACTED]");
    expect(
      redactSecrets(text: '{"seedPhrase": "abandon ability able", "user": "me"}'),
      '{"seedPhrase=[REDACTED], "user": "me"}',
    );
  });

  test("keeps names that only look similar", () {
    for (final text in [
      "key: a", "max_tokens: 500", "max_tokens_to_sample: 5", "tokens: 3", "tokenCount: 3", //
      "tokenizer: a", "random_seed: 7", "seeded: true", "seedData: a", //
      "PWD=/home/me", "keyboard: us", "monkey: a", "publicKey: a", "sshPublicKey: a", "cache_key: a", //
      "path: /a", "command: ls", "sshHost: a", "sshPort: 22", "sshUser: a", "secretary: a", "phrase: hello there",
    ]) {
      expect(redactSecrets(text: text), text);
    }
  });
}
