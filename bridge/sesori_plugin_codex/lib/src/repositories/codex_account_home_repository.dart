import "dart:convert";

import "package:path/path.dart" as p;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../api/codex_account_home_api.dart";
import "../api/models/codex_auth_file_dto.dart";

/// Builds the `CODEX_HOME` of each added Codex account.
///
/// An account home is a real folder at `<stateDirectory>/accounts/<id>/home`
/// that keeps its own login and links every other entry of the computer's
/// shared Codex home, so settings, MCP servers, skills and threads stay shared.
/// The rules come from `.plan/active/harness-accounts/PLAN.md` (Codex path):
///
/// - The databases are never linked: account servers get `CODEX_SQLITE_HOME`
///   pointing at the shared home.
/// - Entries Codex creates on first use are created in the shared home before
///   linking; otherwise Codex would create them inside the account home.
/// - An account home is never deleted. Codex's shared database stores thread
///   paths through the home that created the thread, so forgetting an account
///   deletes only its login.
///
/// `sharedHome` is the computer's Codex home (`$CODEX_HOME`, else `~/.codex`).
class CodexAccountHomeRepository({
  required final CodexAccountHomeApi _api,
  required final String _stateDirectory,
}) {
  /// Entries each account keeps for itself: its login, the keychain-keyed
  /// secrets folder, the MCP sign-in fallback file (Codex refuses to write it
  /// through a link) and caches tied to one login.
  static const Set<String> _perAccountEntries = {
    "auth.json",
    "auth.json.lock",
    "auth.lock",
    "secrets",
    ".credentials.json",
    "models_cache.json",
    "cloud-config-bundle-cache.json",
  };

  /// Install, daemon and terminal-UI state that belongs to the computer only.
  static const Set<String> _unlinkedEntries = {"packages", "app-server-daemon", "version.json"};

  static final RegExp _sqliteFile = RegExp(r"\.sqlite(-wal|-shm|-journal)?$");

  static const List<String> _sharedDirectories = ["sessions", "archived_sessions", "thread-writer-locks"];

  static const List<String> _sharedFiles = ["session_index.jsonl", "session_index.jsonl.lock", "config.toml"];

  /// [accountId] is a bridge-made id, safe as a folder name.
  String homeOf({required String accountId}) => p.join(_stateDirectory, "accounts", accountId, "home");

  /// The environment an account's Codex process runs with.
  Map<String, String> environmentFor({
    required String accountId,
    required String sharedHome,
    required Map<String, String> environment,
  }) => {
    ...environment,
    "CODEX_HOME": homeOf(accountId: accountId),
    "CODEX_SQLITE_HOME": environment["CODEX_SQLITE_HOME"] ?? sharedHome,
  };

  /// Creates the account home or brings its links up to date. Run before
  /// every sign-in and every server start of the account.
  Future<void> prepare({required String accountId, required String sharedHome}) async {
    for (final name in _sharedDirectories) {
      await _api.ensureDirectory(path: p.join(sharedHome, name));
    }
    for (final name in _sharedFiles) {
      await _api.ensureFile(path: p.join(sharedHome, name));
    }
    final home = homeOf(accountId: accountId);
    await _api.ensureDirectory(path: home);
    for (final name in await _api.listEntryNames(directory: sharedHome)) {
      if (_perAccountEntries.contains(name) || _unlinkedEntries.contains(name) || _sqliteFile.hasMatch(name)) {
        continue;
      }
      final linkPath = p.join(home, name);
      if (_api.entryExists(path: linkPath)) continue;
      await _api.createLink(path: linkPath, target: p.absolute(sharedHome, name));
    }
  }

  /// Deletes the account's login and keeps its home (see the class comment).
  /// A login kept in the keychain (`cli_auth_credentials_store = "keyring"`)
  /// stays there, unused.
  Future<void> forget({required String accountId}) =>
      _api.deleteFileIfExists(path: p.join(homeOf(accountId: accountId), "auth.json"));

  /// The email claim of the login kept in the Codex home [home], the
  /// computer's or an account's. Null when the home keeps no login file (a
  /// keychain login, or none) or its ID token carries no email. Reads only the
  /// ID token's payload; no token leaves this method.
  Future<String?> loginEmail({required String home}) async {
    final text = await _api.readFileIfExists(path: p.join(home, "auth.json"));
    if (text == null) return null;
    final idToken = CodexAuthFileDto.fromJson(jsonDecodeMap(text)).tokens?.idToken;
    final payload = idToken?.split(".").elementAtOrNull(1);
    if (payload == null) return null;
    final claims = utf8.decode(base64Url.decode(base64Url.normalize(payload)));
    return CodexIdTokenClaimsDto.fromJson(jsonDecodeMap(claims)).email;
  }
}
