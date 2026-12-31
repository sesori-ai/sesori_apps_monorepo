import "dart:convert";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show HostSecretStoreLockedException, Log;

import "../api/os_secret_storage_api.dart";

/// Plugins' restricted values in the computer's secret store. This version
/// only reads them, for a bridge that went back from a version that moves them
/// there.
class RestrictedValueRepository({required final OsSecretStorageApi Function() _openStorage}) {
  late final OsSecretStorageApi _storage = _openStorage();

  /// Kept for this start, unless the store was locked.
  OsSecretStorageCheck? _check;

  /// The value of [name], or null when the store has none or can't be used.
  /// Throws [HostSecretStoreLockedException] while it is locked.
  Future<String?> read({required String name}) async {
    try {
      switch (_check ??= await _storage.check()) {
        case OsSecretStorageAvailable():
          break;
        case OsSecretStorageUnavailable(isLocked: true):
          _check = null;
          throw const HostSecretStoreLockedException();
        case OsSecretStorageUnavailable(isLocked: false):
          return null;
      }
      final value = await _storage.read(id: name);
      return value == null ? null : utf8.decode(value);
    } on OsSecretStorageException catch (error, stackTrace) {
      if (error.isLocked) throw const HostSecretStoreLockedException();
      Log.w("The computer's secret store refused a plugin's value", error, stackTrace);
      return null;
    }
  }
}
