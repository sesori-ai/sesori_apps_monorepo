import "dart:convert";
import "dart:io";

import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/repositories/restricted_value_repository.dart";
import "package:sesori_bridge/src/server/api/runtime_file_api.dart";
import "package:sesori_bridge/src/server/host/bridge_host_json_store.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show HostSecretStoreLockedException;
import "package:test/test.dart";

import "../../helpers/secret_test_support.dart";

void main() {
  late Directory directory;
  late FakeOsSecretStorageApi storage;
  late BridgeHostJsonStore store;

  BridgeHostJsonStore storeWith({required RestrictedValueRepository? restrictedValues}) => BridgeHostJsonStore(
    fileApi: RuntimeFileApi(runtimeDirectory: directory.path),
    restrictedValues: restrictedValues,
  );

  setUp(() {
    directory = Directory.systemTemp.createTempSync("restricted-values-");
    addTearDown(() => directory.deleteSync(recursive: true));
    storage = FakeOsSecretStorageApi(available: true)..values["account-token-a"] = utf8.encode("made-up-stored");
    store = storeWith(restrictedValues: RestrictedValueRepository(openStorage: () => storage));
  });

  test("the file wins, and a locked store doesn't matter then", () async {
    await store.writeRestricted(name: "account-token-a", contents: "made-up-file");
    storage.isLocked = true;
    expect(await store.readRestricted(name: "account-token-a"), "made-up-file");
  });

  test("a missing file is read from the store, in a scope of the plugin's too", () async {
    expect(await store.readRestricted(name: "account-token-a"), "made-up-stored");
    expect(await store.scope(directoryName: "child").readRestricted(name: "account-token-a"), "made-up-stored");
    expect(await store.readRestricted(name: "account-token-b"), isNull);
    expect(await store.read(name: "account-token-a"), isNull);
  });

  for (final lockedAtFirst in [true, false]) {
    test("a locked store says so, and is read once unlocked; locked at the start: $lockedAtFirst", () async {
      if (!lockedAtFirst) await store.readRestricted(name: "account-token-a");
      storage.isLocked = true;
      await expectLater(
        store.readRestricted(name: "account-token-a"),
        throwsA(isA<HostSecretStoreLockedException>()),
      );
      storage.isLocked = false;
      expect(await store.readRestricted(name: "account-token-a"), "made-up-stored");
    });
  }

  test("a store that can't be used, refuses the value or isn't there has nothing", () async {
    storage.failing.add("account-token-a");
    expect(await store.readRestricted(name: "account-token-a"), isNull);

    final unusable = RestrictedValueRepository(openStorage: () => FakeOsSecretStorageApi(available: false));
    expect(await storeWith(restrictedValues: unusable).readRestricted(name: "account-token-a"), isNull);
    expect(await storeWith(restrictedValues: null).readRestricted(name: "account-token-a"), isNull);
  });

  test("only a refused interaction counts as locked", () {
    expect(const OsSecretStorageException(status: -25308).isLocked, isTrue);
    expect(const OsSecretStorageException(status: -25293).isLocked, isFalse);
  });
}
