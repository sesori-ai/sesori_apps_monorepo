import "dart:convert";
import "dart:ffi";
import "dart:typed_data";

import "package:ffi/ffi.dart";
import "package:meta/meta.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;

/// Whether this computer's secret store can keep the bridge's persistent
/// secrets on this start without ever asking the user for anything.
sealed class const OsSecretStorageCheck();

final class const OsSecretStorageAvailable() extends OsSecretStorageCheck;

final class const OsSecretStorageUnavailable({
  /// Why, for the log; never shown to agents or the user.
  required final String reason,
}) extends OsSecretStorageCheck;

/// A secret store call failed with the store's own [status] code.
final class const OsSecretStorageException({required final int status}) implements Exception {
  @override
  String toString() => "OsSecretStorageException(status: $status)";
}

/// The operating system's secret store, holding the values of persistent
/// secrets by id. It never asks the user for anything: a call that would
/// need a dialog fails instead.
abstract interface class OsSecretStorageApi() {
  /// The store for the bridge's data directory [scope]: each data directory
  /// keeps, lists and sweeps only its own values, so two bridges with
  /// different data directories never touch each other's secrets.
  factory forPlatform({required PlatformOs platform, required String scope}) => switch (platform) {
    PlatformOs.macos => _MacosKeychainApi(
      keychainPath: null,
      service: "${_MacosKeychainApi.servicePrefix}:$scope",
      requirement: _MacosKeychainApi.releaseRequirement,
    ),
    PlatformOs.windows || PlatformOs.linux => const _NoSecretStorageApi(),
  };

  /// The keychain file at [keychainPath] alone, open to any build. Only for
  /// tests against a throwaway keychain.
  @visibleForTesting
  factory macosKeychainFile({required String keychainPath, required String scope}) => _MacosKeychainApi(
    keychainPath: keychainPath,
    service: "${_MacosKeychainApi.servicePrefix}:$scope",
    requirement: null,
  );

  /// Whether the store works on this start. Call it before any other call.
  Future<OsSecretStorageCheck> check();

  /// Throws [OsSecretStorageException].
  Future<void> write({required String id, required Uint8List value});

  /// Null when no value of [id] is stored. Throws [OsSecretStorageException].
  Future<Uint8List?> read({required String id});

  /// Does nothing when no value of [id] is stored. Throws
  /// [OsSecretStorageException].
  Future<void> delete({required String id});

  /// The id of every value this scope stores, read without decrypting any of
  /// them.
  /// Throws [OsSecretStorageException].
  Future<Set<String>> ids();
}

/// Where the bridge has no secret store it can use without prompts.
final class const _NoSecretStorageApi() implements OsSecretStorageApi {
  @override
  Future<OsSecretStorageCheck> check() async =>
      const OsSecretStorageUnavailable(reason: "this platform has no prompt-free secret store yet");

  @override
  Future<void> write({required String id, required Uint8List value}) => throw StateError("No secret store");

  @override
  Future<Uint8List?> read({required String id}) => throw StateError("No secret store");

  @override
  Future<void> delete({required String id}) => throw StateError("No secret store");

  @override
  Future<Set<String>> ids() => throw StateError("No secret store");
}

const _keychainAssetId = "package:sesori_bridge/macos_keychain.dylib";

@Native<Int32 Function()>(symbol: "sesori_keychain_disable_interaction", assetId: _keychainAssetId)
external int _disableInteraction();

@Native<Int32 Function(Pointer<Utf8>)>(symbol: "sesori_keychain_check_code", assetId: _keychainAssetId)
external int _checkCode(Pointer<Utf8> requirement);

@Native<Int32 Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Uint8>, Int32)>(
  symbol: "sesori_keychain_write",
  assetId: _keychainAssetId,
)
external int _write(
  Pointer<Utf8> keychain,
  Pointer<Utf8> service,
  Pointer<Utf8> account,
  Pointer<Utf8> label,
  Pointer<Uint8> bytes,
  int length,
);

@Native<Int32 Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Pointer<Uint8>>, Pointer<Int32>)>(
  symbol: "sesori_keychain_read",
  assetId: _keychainAssetId,
)
external int _read(
  Pointer<Utf8> keychain,
  Pointer<Utf8> service,
  Pointer<Utf8> account,
  Pointer<Pointer<Uint8>> bytes,
  Pointer<Int32> length,
);

@Native<Int32 Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>)>(
  symbol: "sesori_keychain_delete",
  assetId: _keychainAssetId,
)
external int _delete(Pointer<Utf8> keychain, Pointer<Utf8> service, Pointer<Utf8> account);

@Native<Int32 Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Pointer<Utf8>>)>(
  symbol: "sesori_keychain_accounts",
  assetId: _keychainAssetId,
)
external int _accounts(Pointer<Utf8> keychain, Pointer<Utf8> service, Pointer<Pointer<Utf8>> accounts);

@Native<Void Function(Pointer<Void>)>(symbol: "sesori_keychain_free", assetId: _keychainAssetId)
external void _free(Pointer<Void> pointer);

/// Generic-password items in the login keychain (or the throwaway keychain
/// at [_keychainPath]), which the bridge creates itself so that only code
/// with its designated requirement reads them silently. Any build that
/// passes [_requirement] has that designated requirement, so releases, the
/// self-updater, npm installs and the desktop helper read each other's
/// items. Other builds stay off the keychain.
final class const _MacosKeychainApi({
  required final String? _keychainPath,

  /// The generic-password service of this data directory's items.
  required final String _service,

  /// Null only for a throwaway keychain in tests.
  required final String? _requirement,
}) implements OsSecretStorageApi {
  /// Sesori's releases: Developer ID, team AQNCF7663C, signed as
  /// `sesori-bridge`. The bridge also requires the hardened runtime, so
  /// injected libraries can't read the items as the bridge.
  static const String releaseRequirement =
      'identifier "sesori-bridge" and anchor apple generic and certificate leaf[subject.OU] = "AQNCF7663C"';

  static const String servicePrefix = "sesori-secrets";
  static const String _label = "Sesori secret";

  /// Read back on every start, so a store an update or a lock made
  /// unreadable counts as unavailable.
  static const String _sentinelId = "sentinel";
  static const int _success = 0;
  static const int _itemNotFound = -25300;

  @override
  Future<OsSecretStorageCheck> check() async {
    // Process-wide and first: nothing below may ever show a dialog.
    if (_disableInteraction() case final status when status != _success) {
      return OsSecretStorageUnavailable(reason: "keychain interaction could not be turned off ($status)");
    }
    if (_requirement case final requirement?) {
      final status = using((arena) => _checkCode(requirement.toNativeUtf8(allocator: arena)));
      if (status != _success) {
        return OsSecretStorageUnavailable(reason: "this build is not a signed Sesori release ($status)");
      }
    }
    final sentinel = Uint8List.fromList(utf8.encode(_sentinelId));
    try {
      if (await read(id: _sentinelId) == null) await write(id: _sentinelId, value: sentinel);
      final stored = await read(id: _sentinelId);
      if (stored == null || !_sameBytes(a: stored, b: sentinel)) {
        return const OsSecretStorageUnavailable(reason: "the keychain did not keep its check item");
      }
    } on OsSecretStorageException catch (error) {
      return OsSecretStorageUnavailable(reason: "the keychain refused its check item (${error.status})");
    }
    return const OsSecretStorageAvailable();
  }

  @override
  Future<void> write({required String id, required Uint8List value}) async {
    _require(
      status: using((arena) {
        final bytes = arena<Uint8>(value.isEmpty ? 1 : value.length);
        bytes.asTypedList(value.length).setAll(0, value);
        return _write(
          _keychain(arena: arena),
          _service.toNativeUtf8(allocator: arena),
          id.toNativeUtf8(allocator: arena),
          _label.toNativeUtf8(allocator: arena),
          bytes,
          value.length,
        );
      }),
    );
  }

  @override
  Future<Uint8List?> read({required String id}) async {
    return await using((arena) {
      final bytes = arena<Pointer<Uint8>>();
      final length = arena<Int32>();
      final status = _read(
        _keychain(arena: arena),
        _service.toNativeUtf8(allocator: arena),
        id.toNativeUtf8(allocator: arena),
        bytes,
        length,
      );
      try {
        if (status == _itemNotFound) return null;
        _require(status: status);
        return Uint8List.fromList(bytes.value.asTypedList(length.value));
      } finally {
        if (bytes.value != nullptr) _free(bytes.value.cast());
      }
    });
  }

  @override
  Future<void> delete({required String id}) async {
    final status = using(
      (arena) =>
          _delete(_keychain(arena: arena), _service.toNativeUtf8(allocator: arena), id.toNativeUtf8(allocator: arena)),
    );
    if (status != _itemNotFound) _require(status: status);
  }

  @override
  Future<Set<String>> ids() async {
    return await using((arena) {
      final accounts = arena<Pointer<Utf8>>();
      final status = _accounts(_keychain(arena: arena), _service.toNativeUtf8(allocator: arena), accounts);
      try {
        _require(status: status);
        return {
          for (final account in accounts.value.toDartString().split("\n"))
            if (account.isNotEmpty && account != _sentinelId) account,
        };
      } finally {
        if (accounts.value != nullptr) _free(accounts.value.cast());
      }
    });
  }

  Pointer<Utf8> _keychain({required Arena arena}) => _keychainPath?.toNativeUtf8(allocator: arena) ?? nullptr;

  static void _require({required int status}) {
    if (status != _success) throw OsSecretStorageException(status: status);
  }

  static bool _sameBytes({required Uint8List a, required Uint8List b}) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }
}
