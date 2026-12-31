@TestOn("mac-os")
library;

import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:sesori_bridge/src/api/database/daos/sesori_profile_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/repositories/models/added_mcp_server.dart";
import "package:test/test.dart";

import "../helpers/added_mcp_test_support.dart";
import "../helpers/secret_test_support.dart";
import "../helpers/test_database.dart";

// Every call here goes to a throwaway keychain file in a temp directory,
// never the login keychain, and the file is deleted afterwards.
void main() {
  late String keychainPath;
  late OsSecretStorageApi storage;

  Future<void> security(List<String> arguments) async {
    final result = await Process.run("security", arguments);
    expect(result.exitCode, 0, reason: "security ${arguments.first}: ${result.stderr}");
  }

  setUp(() async {
    final directory = await Directory.systemTemp.createTemp("sesori-keychain-test-");
    keychainPath = "${directory.path}/test.keychain-db";
    await security(["create-keychain", "-p", "throwaway", keychainPath]);
    addTearDown(() async {
      await Process.run("security", ["delete-keychain", keychainPath]);
      await directory.delete(recursive: true);
    });
    storage = OsSecretStorageApi.macosKeychainFile(keychainPath: keychainPath, scope: "a", releaseCheck: false);
  });

  Uint8List bytes(String text) => Uint8List.fromList(utf8.encode(text));

  test("writes, updates, lists, reads and deletes values in the keychain file", () async {
    expect(await storage.check(), isA<OsSecretStorageAvailable>());

    await storage.write(id: "sec-1", value: bytes("first"));
    await storage.write(id: "sec-1", value: bytes("second"));
    await storage.write(id: "sec-2", value: bytes("ana\u0000hunter2"));

    expect(await storage.ids(), {"sec-1", "sec-2"});
    expect(utf8.decode(await storage.read(id: "sec-1") ?? []), "second");
    expect(utf8.decode(await storage.read(id: "sec-2") ?? []), "ana\u0000hunter2");
    expect(await storage.read(id: "sec-missing"), isNull);
    // The items are in the throwaway file. Metadata only: no -w, no value.
    await security(["find-generic-password", "-s", "sesori-secrets:a", "-a", "sec-1", keychainPath]);

    await storage.delete(id: "sec-1");
    await storage.delete(id: "sec-missing");
    expect(await storage.ids(), {"sec-2"});
  });

  test("loading one data dir's secrets never touches another data dir's", () async {
    final other = OsSecretStorageApi.macosKeychainFile(keychainPath: keychainPath, scope: "b", releaseCheck: false);
    expect(await other.check(), isA<OsSecretStorageAvailable>());
    await other.write(id: "sec-b", value: bytes("kept by b"));
    await storage.write(id: "sec-a", value: bytes("unnamed in a"));
    final database = createTestDatabase();
    addTearDown(database.close);

    // A's database names no secret, so loading A sweeps A's unnamed values.
    final loaded = await loadTestPersistentSecrets(database: database, storage: storage);

    expect(loaded.available, isTrue);
    expect(await storage.ids(), isEmpty);
    expect(await other.ids(), {"sec-b"});
    expect(utf8.decode(await other.read(id: "sec-b") ?? []), "kept by b");
  });

  test("keeps, replaces and deletes the keys of added MCP servers, and cleans up only those not in use", () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await SesoriProfileDao(database: database).insertProfile(
      row: const SesoriProfileDto(
        id: "work",
        name: "Work",
        orchestratorPluginId: "codex",
        orchestratorAccountId: null,
        createdAt: 1,
        archivedAt: null,
      ),
    );
    final servers = await loadTestAddedMcpServers(database: database, storage: storage);
    final address = Uri.parse("https://mcp.example.com");
    AddedMcpNewSignIn signIn(String key) => AddedMcpNewKeySignIn(header: "Authorization", key: key);
    Future<AddedMcpServer> add(String name) => servers.add(
      profileId: "work",
      name: name,
      address: address,
      signIn: signIn("Bearer $name"),
      access: const AddedMcpAllAgents(),
      purpose: null,
      toolCount: 1,
      allowed: null,
    );

    final kept = await add("kept");
    final removed = await add("removed");
    expect(await servers.signInHeaders(server: kept), {"Authorization": "Bearer kept"});

    final (before: _, after: changed) = await servers.change(
      id: kept.id,
      name: "kept",
      address: address,
      signIn: signIn("Bearer replaced"),
      access: const AddedMcpAllAgents(),
      toolCount: 1,
      allowed: null,
      check: null,
    );
    expect(await servers.signInHeaders(server: changed), {"Authorization": "Bearer replaced"});
    expect(await storage.ids(), hasLength(2));
    await servers.remove(id: removed.id);
    expect(await storage.ids(), hasLength(1));

    // As an add that was interrupted before its row leaves it.
    await storage.write(id: "key-unnamed", value: bytes("Bearer unnamed"));
    final restarted = await loadTestAddedMcpServers(database: database, storage: storage);
    expect(await storage.ids(), {(changed.signIn as AddedMcpKeySignIn).keyId});
    expect(await restarted.signInHeaders(server: changed), {"Authorization": "Bearer replaced"});
  });

  test("a locked keychain fails instead of asking", () async {
    expect(await storage.check(), isA<OsSecretStorageAvailable>());
    await storage.write(id: "sec-1", value: bytes("value"));
    await security(["lock-keychain", keychainPath]);

    await expectLater(storage.read(id: "sec-1"), throwsA(isA<OsSecretStorageException>()));
    expect(await storage.check(), isA<OsSecretStorageUnavailable>());
  });

  test("a build that isn't a signed Sesori release never opens the keychain", () async {
    final release = OsSecretStorageApi.macosKeychainFile(keychainPath: keychainPath, scope: "a", releaseCheck: true);

    expect(
      await release.check(),
      isA<OsSecretStorageUnavailable>().having((check) => check.reason, "reason", contains("not a signed")),
    );
  });
}
