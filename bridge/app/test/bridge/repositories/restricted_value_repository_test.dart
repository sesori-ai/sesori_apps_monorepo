import "dart:convert";
import "dart:io";

import "package:sesori_bridge/src/api/computer_boot_api.dart";
import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/repositories/restricted_value_repository.dart";
import "package:sesori_bridge/src/server/api/runtime_file_api.dart";
import "package:sesori_bridge/src/server/host/bridge_host_json_store.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show HostSecretStoreLockedException;
import "package:test/test.dart";

import "../../helpers/secret_test_support.dart";

const _name = "account-token-a";

void main() {
  late Directory directory;
  late FakeOsSecretStorageApi storage;
  late _Boot boot;
  late BridgeHostJsonStore store;

  /// A bridge started now, on the same files and secret store.
  BridgeHostJsonStore startBridge() => BridgeHostJsonStore(
    fileApi: RuntimeFileApi(runtimeDirectory: directory.path),
    restrictedValues: RestrictedValueRepository(openStorage: () => storage, bootApi: boot),
  );

  bool hasFile() => File("${directory.path}/$_name").existsSync();

  String? stored() => switch (storage.values[_name]) {
    final value? => utf8.decode(value),
    null => null,
  };

  void restartComputer({required String id}) {
    boot.id = id;
    store = startBridge();
  }

  setUp(() {
    directory = Directory.systemTemp.createTempSync("restricted-values-");
    addTearDown(() => directory.deleteSync(recursive: true));
    storage = FakeOsSecretStorageApi(available: true);
    boot = _Boot();
    store = startBridge();
  });

  group("reading", () {
    setUp(() => storage.values[_name] = utf8.encode("made-up-stored"));

    test("the file wins, also over a locked store", () async {
      await File("${directory.path}/$_name").writeAsString("made-up-file");
      storage.isLocked = true;
      expect(await store.readRestricted(name: _name), "made-up-file");
      storage.isLocked = false;
      expect(await store.readRestricted(name: _name), "made-up-file");
    });

    test("a missing file is read from the store, in a scope of the plugin's too", () async {
      expect(await store.readRestricted(name: _name), "made-up-stored");
      expect(await store.scope(directoryName: "child").readRestricted(name: _name), "made-up-stored");
      expect(await store.readRestricted(name: "account-token-b"), isNull);
      expect(await store.read(name: _name), isNull);
    });

    for (final lockedAtFirst in [true, false]) {
      test("a locked store says so, and is read once unlocked; locked at the start: $lockedAtFirst", () async {
        if (!lockedAtFirst) await store.readRestricted(name: _name);
        storage.isLocked = true;
        await expectLater(store.readRestricted(name: _name), throwsA(isA<HostSecretStoreLockedException>()));
        storage.isLocked = false;
        expect(await store.readRestricted(name: _name), "made-up-stored");
      });
    }

    test("a store that refuses the value, can't be used or isn't there has nothing", () async {
      storage.failing.add(_name);
      expect(await store.readRestricted(name: _name), isNull);

      storage = FakeOsSecretStorageApi(available: false);
      expect(await startBridge().readRestricted(name: _name), isNull);
      final withoutStore = BridgeHostJsonStore(
        fileApi: RuntimeFileApi(runtimeDirectory: directory.path),
        restrictedValues: null,
      );
      expect(await withoutStore.readRestricted(name: _name), isNull);
    });

    test("only a refused interaction counts as locked", () {
      expect(const OsSecretStorageException(status: -25308).isLocked, isTrue);
      expect(const OsSecretStorageException(status: -25293).isLocked, isFalse);
    });
  });

  group("moving", () {
    test("the file goes only once a later computer start read the same value back", () async {
      await store.writeRestricted(name: _name, contents: "made-up-1");
      expect(stored(), "made-up-1");
      expect(await store.readRestricted(name: _name), "made-up-1");
      // The bridge alone started again.
      store = startBridge();
      expect(await store.readRestricted(name: _name), "made-up-1");
      expect(hasFile(), isTrue);

      restartComputer(id: "boot-2");
      expect(await store.readRestricted(name: _name), "made-up-1");
      expect(hasFile(), isFalse);
      expect(await store.readRestricted(name: _name), "made-up-1");
    });

    test("a value an older version saved is moved the same way", () async {
      await File("${directory.path}/$_name").writeAsString("made-up-1");
      await store.readRestricted(name: _name);
      expect(stored(), "made-up-1");
      expect(hasFile(), isTrue);
      restartComputer(id: "boot-2");
      await store.readRestricted(name: _name);
      expect(hasFile(), isFalse);
    });

    test("a store that lost or changed the value keeps the file and gets a new copy", () async {
      for (final (index, damage) in <void Function()>[
        storage.values.clear,
        () => storage.values[_name] = utf8.encode("other"),
      ].indexed) {
        await store.writeRestricted(name: _name, contents: "made-up-1");
        damage();
        restartComputer(id: "boot-later-$index");
        expect(await store.readRestricted(name: _name), "made-up-1");
        expect(hasFile(), isTrue);
        expect(stored(), "made-up-1");
      }
    });

    test("a store that is locked, fails or can't be used, or an unknown computer start, keeps the file", () async {
      await store.writeRestricted(name: _name, contents: "made-up-1");
      for (final (index, (:breakIt, :repair)) in [
        (breakIt: () => storage.isLocked = true, repair: () => storage.isLocked = false),
        (breakIt: () => storage.available = false, repair: () => storage.available = true),
        (breakIt: () => storage.failing.add(_name), repair: () => storage.failing.remove(_name)),
      ].indexed) {
        restartComputer(id: "boot-later-$index");
        breakIt();
        expect(await store.readRestricted(name: _name), "made-up-1");
        expect(hasFile(), isTrue);
        repair();
      }
      boot.id = null;
      store = startBridge();
      expect(await store.readRestricted(name: _name), "made-up-1");
      expect(hasFile(), isTrue);
    });

    test("a new sign-in after the move writes a file again, which wins until the next computer start", () async {
      await store.writeRestricted(name: _name, contents: "made-up-1");
      restartComputer(id: "boot-2");
      await store.readRestricted(name: _name);
      expect(hasFile(), isFalse);

      await store.writeRestricted(name: _name, contents: "made-up-2");
      expect(hasFile(), isTrue);
      expect(await store.readRestricted(name: _name), "made-up-2");
      expect(hasFile(), isTrue);
      restartComputer(id: "boot-3");
      expect(await store.readRestricted(name: _name), "made-up-2");
      expect(hasFile(), isFalse);
    });

    test("a crash between the two writes to the store can't end in an early delete", () async {
      await store.writeRestricted(name: _name, contents: "made-up-1");
      restartComputer(id: "boot-2");
      final copies = <String?>[];
      storage.onWrite = () => copies.add(
        switch (storage.values["$_name.copied-in"]) {
          final value? => utf8.decode(value),
          null => null,
        },
      );
      await store.writeRestricted(name: _name, contents: "made-up-2");
      expect(copies, ["boot-1", "boot-2"], reason: "the value is written after the start it is copied in");
    });
  });

  group("deleting", () {
    test("removes both places", () async {
      await store.writeRestricted(name: _name, contents: "made-up-1");
      await store.deleteRestricted(name: _name);
      expect(hasFile(), isFalse);
      expect(storage.values, isEmpty);
      expect(directory.listSync().whereType<File>().map((file) => file.readAsStringSync()).join(), isEmpty);
    });

    test("what a locked store keeps goes at a later start", () async {
      await store.writeRestricted(name: _name, contents: "made-up-1");
      storage.isLocked = true;
      await store.deleteRestricted(name: _name);
      expect(hasFile(), isFalse);
      await store.finishRestrictedDeletes();
      expect(storage.values, isNotEmpty);

      storage.isLocked = false;
      store = startBridge();
      await store.finishRestrictedDeletes();
      expect(storage.values, isEmpty);
    });

    test("a value written again meanwhile stays", () async {
      storage.isLocked = true;
      await store.deleteRestricted(name: _name);
      storage.isLocked = false;
      await store.writeRestricted(name: _name, contents: "made-up-2");
      await startBridge().finishRestrictedDeletes();
      expect(stored(), "made-up-2");
    });
  });

  test("without anything to delete, a start leaves the secret store alone", () async {
    var opened = false;
    final idle = BridgeHostJsonStore(
      fileApi: RuntimeFileApi(runtimeDirectory: directory.path),
      restrictedValues: RestrictedValueRepository(
        openStorage: () {
          opened = true;
          return storage;
        },
        bootApi: boot,
      ),
    );
    await idle.finishRestrictedDeletes();
    expect(opened, isFalse);
  });
}

final class _Boot() implements ComputerBootApi {
  String? id = "boot-1";

  @override
  Future<String?> currentBootId() async => id;
}
