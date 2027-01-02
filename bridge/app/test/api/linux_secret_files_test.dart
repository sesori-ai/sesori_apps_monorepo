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

  Matcher throwsDamaged() => throwsA(
    isA<SecretFileDamagedException>().having((error) => error.toString(), "text", isNot(contains(_value))),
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

  test("the check writes no file, so stored values stay readable on a full disk", () async {
    await store().write(id: "a", value: _bytes(_value));
    final check = await IOOverrides.runZoned(
      () => store().check(),
      createFile: (path) => throw FileSystemException("No space left on device", path),
    );
    expect(check, isA<OsSecretStorageAvailable>());
    expect(await store().read(id: "a"), _bytes(_value));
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

    for (final contents in [
      <int>[],
      utf8.encode(whole.substring(0, 8)),
      utf8.encode("$_value!\n"),
      [0xff, 0xfe, 0x0a],
    ]) {
      file.writeAsBytesSync(contents);
      await expectLater(storage.read(id: "a"), throwsDamaged());
      expect(file.readAsBytesSync(), contents);
    }

    file.deleteSync();
    Directory(file.path).createSync();
    await expectLater(
      storage.read(id: "a"),
      throwsA(isA<SecretFileException>().having((error) => error.cause, "cause", isA<FileSystemException>())),
    );
    await expectLater(
      storage.write(id: "a", value: _bytes(_value)),
      throwsA(isA<SecretFileException>().having((error) => error.cause, "cause", isA<FileSystemException>())),
    );
  });

  test("a damaged secret is kept until a new one of its title replaces it, and the others work", () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final dao = PersistentSecretDao(database: database);
    Future<PersistentSecretRepository> start() => PersistentSecretRepository.load(storage: store(), dao: dao);
    StoredSecret secret({required String id, required String title, String receiver = "ses-a"}) => StoredSecret(
      id: id,
      value: const SecretKeyValue(key: _value),
      title: title,
      note: null,
      retention: PageSecretRetention.persistent,
      receiverSessionIds: {receiver},
      receivedAt: DateTime.utc(2027),
      permission: const SecretAsks(times: {}),
      formerNames: const {},
      lastUsedAt: null,
    );
    final first = await start();
    await first.save(
      secret: secret(id: "a", title: "A"),
    );
    await first.save(
      secret: secret(id: "b", title: "B"),
    );
    final damaged = File(p.join(folder, "b"))..writeAsStringSync("");
    // What a crash in the middle of a write leaves.
    final interrupted = File(p.join(folder, "c.1.2.tmp"))..writeAsStringSync("half");

    final second = await start();
    expect(second.all().map((secret) => secret.id), ["a"]);
    expect(second.locked(), isEmpty);
    expect(interrupted.existsSync(), isFalse);

    await second.save(
      secret: secret(id: "other-title", title: "C"),
    );
    await second.save(
      secret: secret(id: "other-receiver", title: "B", receiver: "ses-b"),
    );
    expect(damaged.existsSync(), isTrue);

    await second.save(
      secret: secret(id: "new", title: "B"),
    );
    expect(damaged.existsSync(), isFalse);
    expect((await dao.getSecrets()).map((row) => row.id), isNot(contains("b")));
    expect((await start()).all().map((secret) => secret.id), {"a", "other-title", "other-receiver", "new"});
  });
}
