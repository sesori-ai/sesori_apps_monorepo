@TestOn("mac-os || linux")
library;

import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/persistent_secret_dao.dart";
import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/repositories/models/secret_permission.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/persistent_secret_repository.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_shared/sesori_shared.dart" show PageSecretRetention;
import "package:test/test.dart";

import "../helpers/test_database.dart";

const _value = "sk-fixture-value";

Uint8List _bytes(String value) => Uint8List.fromList(utf8.encode(value));

int _mode(String path) => FileStat.statSync(path).mode & 0x1ff;

/// A file system that accepts a chmod without keeping it, such as a Windows
/// drive under WSL.
class _OpenToAllStat() implements FileStat {
  @override
  int get mode => 0x1ff;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory root;
  late String folder;

  OsSecretStorageApi store() =>
      OsSecretStorageApi.forPlatform(platform: PlatformOs.linux, scope: "test", filesDirectory: folder);

  Matcher throwsFileException() => throwsA(
    isA<SecretFileException>().having((error) => error.toString(), "text", isNot(contains(_value))),
  );

  setUp(() {
    root = Directory.systemTemp.createTempSync("linux-secret-files-test-");
    folder = p.join(root.path, "secrets", "agents");
    addTearDown(() {
      if (Directory(folder).existsSync()) Process.runSync("chmod", ["-R", "u+rwX", folder]);
      root.deleteSync(recursive: true);
    });
  });

  test("a value is kept for the next start in a file only the account can read", () async {
    expect(await store().check(), isA<OsSecretStorageAvailable>());
    await store().write(id: "a", value: _bytes(_value));

    expect(_mode(folder), 0x1c0);
    expect(_mode(p.join(folder, "a")), 0x180);
    expect(await store().ids(), {"a"});
    expect(await store().read(id: "a"), _bytes(_value));

    await store().write(id: "a", value: _bytes("new"));
    expect(await store().read(id: "a"), _bytes("new"));

    await store().delete(id: "a");
    await store().delete(id: "a");
    expect(await store().read(id: "a"), isNull);
    expect(await store().ids(), isEmpty);
  });

  test("writes at the same time all stay", () async {
    final storage = store();
    final ids = {for (var index = 0; index < 20; index++) "secret-$index"};
    await Future.wait([for (final id in ids) storage.write(id: id, value: _bytes(id))]);

    expect(await storage.ids(), ids);
    for (final id in ids) {
      expect(await storage.read(id: id), _bytes(id));
    }
  });

  test("a folder that other accounts could open is refused, and leaves nothing there", () async {
    final check = await IOOverrides.runZoned(() => store().check(), stat: (_) async => _OpenToAllStat());

    expect(check, isA<OsSecretStorageUnavailable>().having((check) => check.isLocked, "isLocked", isFalse));
    expect(await store().ids(), isEmpty);
  });

  test("a folder that can't be made is refused", () async {
    File(p.join(root.path, "secrets")).writeAsStringSync("");
    expect(await store().check(), isA<OsSecretStorageUnavailable>());
  });

  test("a damaged or unreadable file is an error that doesn't quote it, and stays", () async {
    final storage = store();
    await storage.write(id: "a", value: _bytes(_value));
    final file = File(p.join(folder, "a"));
    final whole = file.readAsStringSync();

    for (final contents in ["", whole.substring(0, 8), "$_value!\n"]) {
      file.writeAsStringSync(contents);
      await expectLater(storage.read(id: "a"), throwsFileException());
      expect(file.readAsStringSync(), contents);
    }

    file.deleteSync();
    Directory(file.path).createSync();
    await expectLater(storage.read(id: "a"), throwsFileException());
    await expectLater(storage.write(id: "a", value: _bytes(_value)), throwsFileException());
  });

  test("a saved secret comes back on the next start, and a damaged one stays listed as locked", () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    Future<PersistentSecretRepository> start() => PersistentSecretRepository.load(
      storage: store(),
      dao: PersistentSecretDao(database: database),
    );
    final first = await start();
    for (final id in ["a", "b"]) {
      await first.save(
        secret: StoredSecret(
          id: id,
          value: const SecretKeyValue(key: _value),
          title: id,
          note: null,
          retention: PageSecretRetention.persistent,
          receiverSessionIds: {"ses-a"},
          receivedAt: DateTime.utc(2027),
          permission: const SecretAsks(times: {}),
          formerNames: const {},
          lastUsedAt: null,
        ),
      );
    }
    final damaged = File(p.join(folder, "b"))..writeAsStringSync("");
    // What a crash in the middle of a write leaves.
    final interrupted = File(p.join(folder, "c.1.2.tmp"))..writeAsStringSync("half");

    final second = await start();
    expect(second.all().map((secret) => secret.id), ["a"]);
    expect(second.locked().map((secret) => secret.id), ["b"]);
    expect(damaged.existsSync(), isTrue);
    expect(interrupted.existsSync(), isFalse);
  });
}
