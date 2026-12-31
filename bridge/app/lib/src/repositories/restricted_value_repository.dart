import "dart:convert";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show KeyedParallelLock;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show HostSecretStoreLockedException, Log;

import "../api/computer_boot_api.dart";
import "../api/os_secret_storage_api.dart";
import "../server/api/runtime_file_api.dart";

/// Plugins' restricted values: a file each, which moves to the computer's
/// secret store.
///
/// A value is always written to its file first and copied to the store with the
/// computer start it was copied in. The file goes only once a bridge reads the
/// same value back in a later computer start, so a store that can't be used,
/// asks or forgets leaves the file in place. While there is a file, it wins.
class RestrictedValueRepository({
  required final OsSecretStorageApi Function() _openStorage,
  required final ComputerBootApi _bootApi,
}) {
  late final OsSecretStorageApi _storage = _openStorage();
  final KeyedParallelLock<String> _locks = KeyedParallelLock();

  /// Kept for this start, unless the store was locked.
  OsSecretStorageCheck? _check;

  String? _bootId;

  /// The names of deleted values the store may still hold, one per line.
  static const String _toDeleteFile = "restricted-values-to-delete";

  /// The value of [name], or null when neither place has one. Throws
  /// [HostSecretStoreLockedException] without a file while the store is locked.
  Future<String?> read({required String name, required RuntimeFileApi files}) => _locks.use(
    key: name,
    operation: () async {
      final value = await files.readFile(name: name);
      if (value != null) {
        await _tryMove(name: name, value: value, files: files);
        return value;
      }
      try {
        return await _isUsable() ? await _stored(id: name) : null;
      } on OsSecretStorageException catch (error, stackTrace) {
        if (error.isLocked) throw const HostSecretStoreLockedException();
        Log.w("The computer's secret store refused a plugin's value", error, stackTrace);
        return null;
      }
    },
  );

  Future<void> write({required String name, required String contents, required RuntimeFileApi files}) => _locks.use(
    key: name,
    operation: () async {
      await files.writeRestrictedFile(name: name, contents: contents);
      if (await files.readFile(name: _toDeleteFile) != null) {
        await _changeToDelete(files: files, change: (names) => names.remove(name));
      }
      await _tryMove(name: name, value: contents, files: files);
    },
  );

  /// Deletes both places. What a locked or failing store keeps is deleted by
  /// [finishDeletes] at a later start.
  Future<void> delete({required String name, required RuntimeFileApi files}) => _locks.use(
    key: name,
    operation: () async {
      await files.deleteFile(name: name);
      if (!await _tryDeleteStored(name: name)) {
        await _changeToDelete(files: files, change: (names) => names.add(name));
      }
    },
  );

  /// Tries the deletes again that the store did not do. Never throws.
  Future<void> finishDeletes({required RuntimeFileApi files}) async {
    try {
      for (final name in _names(contents: await files.readFile(name: _toDeleteFile))) {
        await _locks.use(
          key: name,
          operation: () async {
            // Written again meanwhile: it is no longer to be deleted.
            if (!_names(contents: await files.readFile(name: _toDeleteFile)).contains(name)) return;
            if (!await _tryDeleteStored(name: name)) return;
            await _changeToDelete(files: files, change: (names) => names.remove(name));
          },
        );
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not finish deleting plugins' values from the computer's secret store", error, stackTrace);
    }
  }

  /// One step of [name]'s move, if the store works now. Never throws: the file
  /// stays and works.
  Future<void> _tryMove({required String name, required String value, required RuntimeFileApi files}) async {
    try {
      if (!await _isUsable()) return;
      final bootId = _bootId ??= await _bootApi.currentBootId();
      if (bootId == null) return;
      final copiedIn = await _stored(id: _bootIdOf(name: name));
      if (copiedIn != null && await _stored(id: name) == value) {
        if (copiedIn == bootId) return;
        await files.deleteFile(name: name);
        Log.i("Moved a plugin's value to the computer's secret store");
        return;
      }
      // The start goes first: a crash in between must not leave the new value
      // beside an older start, which would delete the file too early.
      await _storage.write(
        id: _bootIdOf(name: name),
        value: utf8.encode(bootId),
      );
      await _storage.write(id: name, value: utf8.encode(value));
    } on HostSecretStoreLockedException {
      // Tried again at the next read.
    } on Object catch (error, stackTrace) {
      Log.w("A plugin's value stays in its file", error, stackTrace);
    }
  }

  /// Whether the store surely has nothing of [name] any more.
  Future<bool> _tryDeleteStored({required String name}) async {
    try {
      if (!await _isUsable()) return false;
      await _storage.delete(id: name);
      await _storage.delete(id: _bootIdOf(name: name));
      return true;
    } on HostSecretStoreLockedException {
      return false;
    } on OsSecretStorageException catch (error, stackTrace) {
      Log.w("The computer's secret store did not delete a plugin's value", error, stackTrace);
      return false;
    }
  }

  /// Whether the store can be used on this start. Throws
  /// [HostSecretStoreLockedException] while it is locked.
  Future<bool> _isUsable() async {
    switch (_check ??= await _storage.check()) {
      case OsSecretStorageAvailable():
        return true;
      case OsSecretStorageUnavailable(isLocked: true):
        _check = null;
        throw const HostSecretStoreLockedException();
      case OsSecretStorageUnavailable(isLocked: false):
        return false;
    }
  }

  Future<String?> _stored({required String id}) async {
    final value = await _storage.read(id: id);
    return value == null ? null : utf8.decode(value);
  }

  static String _bootIdOf({required String name}) => "$name.copied-in";

  static Set<String> _names({required String? contents}) => {
    for (final name in (contents ?? "").split("\n"))
      if (name.isNotEmpty) name,
  };

  static Future<void> _changeToDelete({
    required RuntimeFileApi files,
    required void Function(Set<String> names) change,
  }) => files.updateFile(
    name: _toDeleteFile,
    transform: (current) {
      final names = _names(contents: current);
      change(names);
      return names.isEmpty ? null : names.join("\n");
    },
  );
}
