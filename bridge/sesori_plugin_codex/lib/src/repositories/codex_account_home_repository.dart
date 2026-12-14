import "dart:io" as io;

import "package:path/path.dart" as p;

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
class CodexAccountHomeRepository({required final String _stateDirectory}) {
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

  String homeOf({required String accountId}) {
    if (accountId.isEmpty || accountId == "." || accountId == ".." || accountId.contains(RegExp(r"[/\\]"))) {
      throw ArgumentError.value(accountId, "accountId", "must be a plain directory name");
    }
    return p.join(_stateDirectory, "accounts", accountId, "home");
  }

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
      await io.Directory(p.join(sharedHome, name)).create(recursive: true);
    }
    for (final name in _sharedFiles) {
      // Leaves an existing file untouched.
      await io.File(p.join(sharedHome, name)).create(recursive: true);
    }
    final home = homeOf(accountId: accountId);
    await io.Directory(home).create(recursive: true);
    await for (final entry in io.Directory(sharedHome).list(followLinks: false)) {
      final name = p.basename(entry.path);
      if (_perAccountEntries.contains(name) || _unlinkedEntries.contains(name) || _sqliteFile.hasMatch(name)) {
        continue;
      }
      final linkPath = p.join(home, name);
      if (io.FileSystemEntity.typeSync(linkPath, followLinks: false) != io.FileSystemEntityType.notFound) continue;
      await io.Link(linkPath).create(p.absolute(entry.path));
    }
  }

  /// Deletes the account's login and keeps its home (see the class comment).
  /// A login kept in the keychain (`cli_auth_credentials_store = "keyring"`)
  /// stays there, unused.
  Future<void> forget({required String accountId}) async {
    final auth = io.File(p.join(homeOf(accountId: accountId), "auth.json"));
    if (auth.existsSync()) await auth.delete();
  }
}
