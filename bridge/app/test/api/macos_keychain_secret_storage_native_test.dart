@TestOn("mac-os")
library;

import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:test/test.dart";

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
    storage = OsSecretStorageApi.macosKeychainFile(keychainPath: keychainPath, scope: "a");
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
    final other = OsSecretStorageApi.macosKeychainFile(keychainPath: keychainPath, scope: "b");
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

  test("a locked keychain fails instead of asking", () async {
    expect(await storage.check(), isA<OsSecretStorageAvailable>());
    await storage.write(id: "sec-1", value: bytes("value"));
    await security(["lock-keychain", keychainPath]);

    await expectLater(storage.read(id: "sec-1"), throwsA(isA<OsSecretStorageException>()));
    expect(await storage.check(), isA<OsSecretStorageUnavailable>());
  });

  test("a build that isn't a signed Sesori release never opens the keychain", () async {
    final release = OsSecretStorageApi.forPlatform(platform: PlatformOs.macos, scope: "a");

    expect(
      await release.check(),
      isA<OsSecretStorageUnavailable>().having((check) => check.reason, "reason", contains("not a signed")),
    );
  });
}
