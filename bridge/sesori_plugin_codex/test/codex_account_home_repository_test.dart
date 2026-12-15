@TestOn("!windows")
library;

import "dart:convert";
import "dart:io";

import "package:codex_plugin/src/api/codex_account_home_api.dart";
import "package:codex_plugin/src/repositories/codex_account_home_repository.dart";
import "package:path/path.dart" as p;
import "package:test/test.dart";

void main() {
  late Directory root;
  late String shared;
  late CodexAccountHomeRepository homes;

  setUp(() {
    root = Directory.systemTemp.createTempSync("codex-account-home-");
    shared = p.join(root.path, "shared");
    Directory(shared).createSync();
    homes = CodexAccountHomeRepository(api: const CodexAccountHomeApi(), stateDirectory: p.join(root.path, "state"));
  });

  tearDown(() => root.deleteSync(recursive: true));

  String homeEntry(String name) => p.join(homes.homeOf(accountId: "a1"), name);

  test("creates Codex's lazily made shared entries before linking them", () async {
    File(p.join(shared, "config.toml")).writeAsStringSync('model = "o3"\n');

    await homes.prepare(accountId: "a1", sharedHome: shared);

    for (final name in ["sessions", "archived_sessions", "thread-writer-locks"]) {
      expect(Directory(p.join(shared, name)).existsSync(), isTrue, reason: name);
    }
    for (final name in ["session_index.jsonl", "session_index.jsonl.lock"]) {
      expect(File(p.join(shared, name)).existsSync(), isTrue, reason: name);
    }
    expect(File(p.join(shared, "config.toml")).readAsStringSync(), 'model = "o3"\n', reason: "kept as it was");
    for (final name in ["sessions", "archived_sessions", "thread-writer-locks", "session_index.jsonl", "config.toml"]) {
      expect(Link(homeEntry(name)).targetSync(), p.join(shared, name), reason: name);
    }
  });

  test("keeps logins, caches and databases out of the links", () async {
    for (final name in [
      "auth.json",
      "auth.json.lock",
      "auth.lock",
      ".credentials.json",
      "models_cache.json",
      "cloud-config-bundle-cache.json",
      "state_5.sqlite",
      "state_5.sqlite-wal",
      "logs_2.sqlite-shm",
      "version.json",
      "history.jsonl",
    ]) {
      File(p.join(shared, name)).writeAsStringSync("x");
    }
    for (final name in ["secrets", "packages", "app-server-daemon", "skills"]) {
      Directory(p.join(shared, name)).createSync();
    }

    await homes.prepare(accountId: "a1", sharedHome: shared);

    final linked = Directory(homes.homeOf(accountId: "a1")).listSync().map((entry) => p.basename(entry.path)).toSet();
    expect(linked, {
      "sessions",
      "archived_sessions",
      "thread-writer-locks",
      "session_index.jsonl",
      "session_index.jsonl.lock",
      "config.toml",
      "history.jsonl",
      "skills",
    });
  });

  test("links entries added later and leaves the account's own files alone", () async {
    await homes.prepare(accountId: "a1", sharedHome: shared);
    File(homeEntry("auth.json")).writeAsStringSync("account login");
    Directory(p.join(shared, "plugins")).createSync();

    await homes.prepare(accountId: "a1", sharedHome: shared);

    expect(Link(homeEntry("plugins")).targetSync(), p.join(shared, "plugins"));
    expect(File(homeEntry("auth.json")).readAsStringSync(), "account login");
  });

  test("forget deletes only the login and keeps the home", () async {
    await homes.prepare(accountId: "a1", sharedHome: shared);
    File(homeEntry("auth.json")).writeAsStringSync("account login");

    await homes.forget(accountId: "a1");
    await homes.forget(accountId: "a1");

    expect(File(homeEntry("auth.json")).existsSync(), isFalse);
    expect(Link(homeEntry("sessions")).existsSync(), isTrue);
  });

  test("account processes use the account home and the shared databases", () {
    expect(homes.environmentFor(accountId: "a1", sharedHome: shared, environment: {"PATH": "/bin"}), {
      "PATH": "/bin",
      "CODEX_HOME": homes.homeOf(accountId: "a1"),
      "CODEX_SQLITE_HOME": shared,
    });
    expect(
      homes.environmentFor(accountId: "a1", sharedHome: shared, environment: {"CODEX_SQLITE_HOME": "/db"}),
      containsPair("CODEX_SQLITE_HOME", "/db"),
      reason: "an explicit database home stays",
    );
  });

  group("loginEmail", () {
    String jwt(Map<String, Object> claims) =>
        "header.${base64Url.encode(utf8.encode(jsonEncode(claims))).replaceAll("=", "")}.signature";

    test("reads the email claim of the ID token in the home's auth.json", () async {
      File(p.join(shared, "auth.json")).writeAsStringSync(
        jsonEncode({
          "auth_mode": "chatgpt",
          "tokens": {
            "id_token": jwt({"email": "work@example.com", "sub": "user-1"}),
            "access_token": "secret",
          },
        }),
      );

      expect(await homes.loginEmail(home: shared), "work@example.com");
    });

    test("is null without a login file, a token, or an email claim", () async {
      expect(await homes.loginEmail(home: shared), isNull, reason: "no auth.json, as with a keychain login");

      File(p.join(shared, "auth.json")).writeAsStringSync(jsonEncode({"OPENAI_API_KEY": "sk-test", "tokens": null}));
      expect(await homes.loginEmail(home: shared), isNull, reason: "an API key login");

      File(p.join(shared, "auth.json")).writeAsStringSync(
        jsonEncode({
          "tokens": {
            "id_token": jwt({"sub": "user-1"}),
          },
        }),
      );
      expect(await homes.loginEmail(home: shared), isNull, reason: "no email claim");
    });
  });
}
