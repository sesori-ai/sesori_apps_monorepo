@TestOn("windows")
library;

import "dart:convert";
import "dart:math";
import "dart:typed_data";

import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:test/test.dart";

// Runs on the CI runner's own Credential Manager, under random scopes whose
// credentials are all deleted afterwards.
void main() {
  final random = Random.secure();

  OsSecretStorageApi store() {
    final storage = OsSecretStorageApi.forPlatform(
      platform: PlatformOs.windows,
      scope: "test-${random.nextInt(1 << 32).toRadixString(16)}",
    );
    addTearDown(() async {
      for (final id in await storage.ids()) {
        await storage.delete(id: id);
      }
      await storage.delete(id: "sentinel");
    });
    return storage;
  }

  Uint8List bytes(String text) => Uint8List.fromList(utf8.encode(text));

  test("writes, updates, lists, reads and deletes values", () async {
    final storage = store();
    expect(await storage.check(), isA<OsSecretStorageAvailable>());

    await storage.write(id: "sec-1", value: bytes("first"));
    await storage.write(id: "sec-1", value: bytes("second"));
    await storage.write(id: "sec-2", value: bytes("ana\u0000hunter2"));

    expect(await storage.ids(), {"sec-1", "sec-2"});
    expect(utf8.decode(await storage.read(id: "sec-1") ?? []), "second");
    expect(utf8.decode(await storage.read(id: "sec-2") ?? []), "ana\u0000hunter2");
    expect(await storage.read(id: "sec-missing"), isNull);

    await storage.delete(id: "sec-1");
    await storage.delete(id: "sec-missing");
    expect(await storage.ids(), {"sec-2"});
  });

  test("keeps a value of the largest size it reports", () async {
    final storage = store();
    expect(await storage.check(), isA<OsSecretStorageAvailable>());
    final maxBytes = storage.maxValueBytes;
    if (maxBytes == null) fail("Credential Manager reports no limit");
    final largest = Uint8List.fromList(List.filled(maxBytes, 7));

    await storage.write(id: "sec-large", value: largest);

    expect(await storage.read(id: "sec-large"), largest);
  });

  test("one scope never lists another scope's values", () async {
    final first = store();
    final second = store();
    await first.write(id: "sec-a", value: bytes("a"));
    await second.write(id: "sec-b", value: bytes("b"));

    expect(await first.ids(), {"sec-a"});
    expect(await second.ids(), {"sec-b"});
  });
}
