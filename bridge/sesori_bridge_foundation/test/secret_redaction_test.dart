import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:test/test.dart";

void main() {
  test("hides the value of a secret's name in any spelling", () {
    for (final name in [
      "api_key", "apiKey", "X-Api-Key", "accessKey", "secretKey", "private_key", "signingKey", "encryption-key", //
      "token", "accessToken", "authToken", "clientSecret", "secrets", "password", "db_passwd", "passcode", //
      "credentials", "jwt", "passphrase", "mnemonic", "seedPhrase", "seed_phrase", "recovery phrase", "sessionCookie",
      "mnemonicPhrase", "mnemonic_words", "mnemonics", "passphrases", "passcodes", "cookieJar", "credentialsJson", //
      "passwordConfirm",
      "apiKeyValue",
      "seed",
      "walletSeed",
      "seed  phrase",
      "api  key",
      "seed_words",
      "sshKey",
      "ssh_key",
      "ssh-key",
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

  test("hides a value to its real end", () {
    for (final (text, expected) in [
      (r'{"passphrase": "made \"up\" words", "user": "me"}', '{"passphrase=[REDACTED], "user": "me"}'),
      ('{"password": "made, up words", "user": "me"}', '{"password=[REDACTED], "user": "me"}'),
      ("password: made, up words\nnext line", "password=[REDACTED]\nnext line"),
      ("{credentials: {user: made, pin: up}, user: me}", "{credentials=[REDACTED], user: me}"),
      ("credentials: {user: {name: made}, pin: up}\nnext line", "credentials=[REDACTED]\nnext line"),
      (r'{\"password\": \"made up\", \"user\": \"me\"}', r'{\"password=[REDACTED], \"user\": \"me\"}'),
      (r'{\"api_key\":\"made\\\"up\",\"user\":\"me\"}', r'{\"api_key=[REDACTED],\"user\":\"me\"}'),
      ('passphrase: "made\nup" end', "passphrase=[REDACTED] end"),
      ("mnemonic: made\n  up words\n  user: me", "mnemonic=[REDACTED]\n  user: me"),
      ("passphrase: [made] up words\nnext line", "passphrase=[REDACTED]\nnext line"),
      ("api_key:\n\nmade-up\nnext line", "api_key=[REDACTED]\nnext line"),
      for (final name in ["private_key: ", "signing_key: ", "secret: "])
        (
          "$name-----BEGIN RSA PRIVATE KEY-----\nmade\n\nup\n-----END RSA PRIVATE KEY-----\nnext line",
          "${name.substring(0, name.length - 2)}=[REDACTED]\nnext line",
        ),
      ("-----BEGIN PRIVATE KEY-----\nmade\n-----END PRIVATE KEY-----\nnext line", "[REDACTED]\nnext line"),
      ("read -----BEGIN PRIVATE KEY-----\nmade", "read [REDACTED]"),
      ("-----BEGIN PUBLIC KEY-----\na", "-----BEGIN PUBLIC KEY-----\na"),
      ("mnemonic: |\n  made\n  up\nnext line", "mnemonic=[REDACTED]\nnext line"),
      ("https://host/a?api_key=made&user=me", "https://host/a?api_key=[REDACTED]&user=me"),
      ('{"Authorization": "Basic made"}', '{"Authorization: [REDACTED]'),
      ("Cookies: 3 stored", "Cookies: 3 stored"),
    ]) {
      expect(redactSecrets(text: text), expected, reason: text);
    }
  });

  test("hides the value after a command-line option", () {
    for (final (text, expected) in [
      ("login --password made-up --user me", "login --password [REDACTED] --user me"),
      ('login --db-password "made up" me', "login --db-password [REDACTED] me"),
      ("login --api-key 'made up' me", "login --api-key [REDACTED] me"),
      (r"login --token made\ up me", "login --token [REDACTED] me"),
      ("login -password made,up&x me", "login -password [REDACTED] me"),
      ('["login","--access-token","made-up","me"]', '["login","--access-token [REDACTED],"me"]'),
      ("[login, --client-secret, made-up]", "[login, --client-secret [REDACTED]"),
      ("login --password --user me", "login --password --user me"),
      ("run --max-tokens 500 --seed 7 --key a", "run --max-tokens 500 --seed 7 --key a"),
    ]) {
      expect(redactSecrets(text: text), expected, reason: text);
    }
  });

  test("stays fast on long text", () {
    for (final word in [
      "password",
      "secret",
      "token",
      "cookie",
      "apiKey",
      'password:"',
      "credentials:{",
      "privateKey:-----BEGIN PRIVATE KEY-----",
      "api_key:\n",
      "secret:[",
      r'secret:\"',
      "--password ",
      "--",
      "-a",
    ]) {
      final watch = Stopwatch()..start();
      redactSecrets(text: word * (200000 ~/ word.length));
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)), reason: word);
    }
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
