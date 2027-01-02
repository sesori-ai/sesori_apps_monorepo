import "dart:convert";
import "dart:ffi";
import "dart:io";
import "dart:typed_data";

import "package:ffi/ffi.dart";
import "package:meta/meta.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:win32/win32.dart"
    show
        CREDENTIAL,
        CRED_PERSIST_LOCAL_MACHINE,
        CRED_TYPE_GENERIC,
        CredDelete,
        CredFree,
        CredRead,
        CredWrite,
        ERROR_NOT_FOUND,
        GetLastError,
        PWSTR,
        StringExtension;

import "../foundation/data_directory_hardening.dart";

/// Whether this computer's secret store can keep the bridge's persistent
/// secrets on this start without ever asking the user for anything.
sealed class const OsSecretStorageCheck();

final class const OsSecretStorageAvailable() extends OsSecretStorageCheck;

final class const OsSecretStorageUnavailable({
  /// Why, for the log; never shown to agents or the user.
  required final String reason,

  /// It works again once the user unlocks the computer.
  required final bool isLocked,
}) extends OsSecretStorageCheck;

/// A secret store call failed with the store's own [status] code.
final class const OsSecretStorageException({required final int status}) implements Exception {
  /// The macOS keychain refused code its item doesn't trust, without a
  /// prompt: errSecInteractionNotAllowed, or errSecAuthFailed.
  bool get isUntrustedCodeRefusal => status == _interactionNotAllowed || status == _authFailed;

  /// The keychain is locked, when a [OsSecretStorageApi.check] found this build
  /// to be one its items trust.
  bool get isLocked => status == _interactionNotAllowed;

  /// errSecInteractionNotAllowed: the keychain would have shown a dialog.
  static const int _interactionNotAllowed = -25308;

  /// errSecAuthFailed.
  static const int _authFailed = -25293;

  @override
  String toString() => "OsSecretStorageException(status: $status)";
}

/// The file of a secret could not be read, written or deleted. [status] is the
/// system's error number.
final class const SecretFileException({
  /// A [FileSystemException] or [ProcessException]; neither quotes the file.
  required final IOException cause,
  required super.status,
}) extends OsSecretStorageException {
  @override
  String toString() => "SecretFileException: $cause";
}

/// The file at [path] was read, but is not one the store wrote whole. Its value
/// is lost. The decoding error is left out, as it quotes the contents.
final class const SecretFileDamagedException({required final String path}) extends OsSecretStorageException {
  this : super(status: _badMessage);

  /// EBADMSG.
  static const int _badMessage = 74;

  @override
  String toString() => "SecretFileDamagedException: $path";
}

/// The operating system's secret store, holding the values of persistent
/// secrets by id. It never asks the user for anything: a call that would
/// need a dialog fails instead.
abstract interface class OsSecretStorageApi() {
  /// The store for the bridge's data directory [scope]: each data directory
  /// keeps, lists and sweeps only its own values, so two bridges with
  /// different data directories never touch each other's secrets.
  ///
  /// Linux keeps the values as files in [filesDirectory], which only this store
  /// uses. It needs no [scope], so the values stay when the data directory moves.
  factory forPlatform({
    required PlatformOs platform,
    required String scope,
    required String filesDirectory,
  }) => switch (platform) {
    PlatformOs.macos => _MacosKeychainApi(
      keychainPath: null,
      service: "${_MacosKeychainApi.servicePrefix}:$scope",
      requirement: _MacosKeychainApi.releaseRequirement,
    ),
    PlatformOs.windows => _WindowsCredentialApi(targetPrefix: "${_WindowsCredentialApi.targetPrefix}:$scope:"),
    PlatformOs.linux => _SecretFilesApi(directory: filesDirectory),
  };

  /// The keychain file at [keychainPath] alone: every call targets it and
  /// never the user's search list. Only for tests against a throwaway
  /// keychain. With [releaseCheck], [check] also requires a signed Sesori
  /// release with the hardened runtime, as in production. Throws
  /// [FormatException] for a relative path or a login keychain.
  @visibleForTesting
  factory macosKeychainFile({required String keychainPath, required String scope, required bool releaseCheck}) =>
      _MacosKeychainApi(
        keychainPath: _MacosKeychainApi.throwawayKeychainPath(keychainPath: keychainPath),
        service: "${_MacosKeychainApi.servicePrefix}:$scope",
        requirement: releaseCheck ? _MacosKeychainApi.releaseRequirement : null,
      );

  /// The longest value the store keeps, in bytes; null when it sets no limit
  /// a secret could reach.
  int? get maxValueBytes;

  /// Whether the store works on this start. Call it before any other call.
  Future<OsSecretStorageCheck> check();

  /// Throws [OsSecretStorageException].
  Future<void> write({required String id, required Uint8List value});

  /// Null when no value of [id] is stored. Throws [OsSecretStorageException].
  Future<Uint8List?> read({required String id});

  /// Does nothing when no value of [id] is stored. Throws
  /// [OsSecretStorageException].
  Future<void> delete({required String id});

  /// The id of every value this scope stores. Throws
  /// [OsSecretStorageException].
  Future<Set<String>> ids();
}

/// The release build's keychain continuity probe: one fixed probe item in
/// the fixed `release-probe` scope of the throwaway keychain at
/// [keychainPath], never the user's keychains. Throws [FormatException] for
/// a relative path or a login keychain.
class ReleaseProbeKeychainApi({required String keychainPath}) {
  static const String _scope = "release-probe";
  static const String _probeId = "probe";

  /// Runs this build's release check first, as in production.
  final _MacosKeychainApi _release = _MacosKeychainApi(
    keychainPath: _MacosKeychainApi.throwawayKeychainPath(keychainPath: keychainPath),
    service: "${_MacosKeychainApi.servicePrefix}:$_scope",
    requirement: _MacosKeychainApi.releaseRequirement,
  );

  /// Skips the release check, so only the keychain itself can refuse.
  final _MacosKeychainApi _unchecked = _MacosKeychainApi(
    keychainPath: _MacosKeychainApi.throwawayKeychainPath(keychainPath: keychainPath),
    service: "${_MacosKeychainApi.servicePrefix}:$_scope",
    requirement: null,
  );

  /// This build's release check, then the store's own check.
  Future<OsSecretStorageCheck> check() => _release.check();

  /// Throws [OsSecretStorageException].
  Future<void> write({required Uint8List value}) => _release.write(id: _probeId, value: value);

  /// Throws [OsSecretStorageException].
  Future<Uint8List?> read() => _release.read(id: _probeId);

  /// Throws [OsSecretStorageException].
  Future<void> delete() => _release.delete(id: _probeId);

  /// Reads without the release check or any write, with keychain prompts
  /// off. Throws [OsSecretStorageException].
  Future<Uint8List?> readUnchecked() => _unchecked.read(id: _probeId);
}

/// One file per value in [_directory], readable only by the user's account and
/// not encrypted. Each value is written on its own, so writes at the same time
/// can't undo each other.
final class const _SecretFilesApi({required final String _directory}) implements OsSecretStorageApi {
  /// EPERM, for a failed chmod, which has no error number of its own.
  static const int _notPermitted = 1;

  /// Ends every file, so a cut off one is noticed.
  static const String _end = "\n";

  @override
  int? get maxValueBytes => null;

  /// Refuses a folder that doesn't keep the permissions it is given, such as a
  /// Windows drive under WSL. It writes no file, so a full disk doesn't keep
  /// the stored values from being read.
  @override
  Future<OsSecretStorageCheck> check() async {
    try {
      final mode = await _failing(() async {
        createHardenedDirectory(directoryPath: _directory);
        return (await FileStat.stat(_directory)).mode;
      });
      if (mode & 0x1ff == int.parse(ownerOnlyDirectoryMode, radix: 8)) return const OsSecretStorageAvailable();
      return OsSecretStorageUnavailable(
        reason: "$_directory can't be limited to the user's account",
        isLocked: false,
      );
    } on SecretFileException catch (error) {
      return OsSecretStorageUnavailable(reason: error.toString(), isLocked: false);
    }
  }

  @override
  Future<void> write({required String id, required Uint8List value}) => _failing(
    () => writeRestrictedFile(
      filePath: _path(id: id),
      contents: "${base64.encode(value)}$_end",
    ),
  );

  @override
  Future<Uint8List?> read({required String id}) => _failing(() async {
    final Uint8List bytes;
    try {
      bytes = await File(_path(id: id)).readAsBytes();
    } on PathNotFoundException {
      return null;
    }
    try {
      final contents = utf8.decode(bytes);
      if (!contents.endsWith(_end)) throw const FormatException("The end is missing");
      return base64.decode(contents.substring(0, contents.length - _end.length));
    } on FormatException {
      throw SecretFileDamagedException(path: _path(id: id));
    }
  });

  @override
  Future<void> delete({required String id}) => _failing(() async {
    try {
      await File(_path(id: id)).delete();
    } on PathNotFoundException {
      // Already gone.
    }
  });

  /// Also what an interrupted [write] left, so the cleanup at start deletes it.
  @override
  Future<Set<String>> ids() => _failing(
    () async => {await for (final file in Directory(_directory).list()) p.basename(file.path)},
  );

  String _path({required String id}) => p.join(_directory, id);

  static Future<T> _failing<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on FileSystemException catch (error) {
      throw SecretFileException(cause: error, status: error.osError?.errorCode ?? _notPermitted);
    } on ProcessException catch (error) {
      throw SecretFileException(cause: error, status: error.errorCode);
    }
  }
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

  /// [keychainPath] when it can only be a throwaway keychain: absolute (a
  /// relative path resolves against ~/Library/Keychains) and not a login
  /// keychain. Throws [FormatException] otherwise.
  static String throwawayKeychainPath({required String keychainPath}) {
    if (!p.isAbsolute(keychainPath)) throw FormatException("The keychain path must be absolute", keychainPath);
    if (p.basename(keychainPath).startsWith("login.keychain")) {
      throw FormatException("The keychain must not be a login keychain", keychainPath);
    }
    return keychainPath;
  }

  static const String _label = "Sesori secret";

  /// Read back on every start, so a store an update or a lock made
  /// unreadable counts as unavailable.
  static const String _sentinelId = "sentinel";
  static const int _success = 0;
  static const int _itemNotFound = -25300;

  @override
  int? get maxValueBytes => null;

  @override
  Future<OsSecretStorageCheck> check() async {
    // Process-wide and first: nothing below may ever show a dialog.
    if (_disableInteraction() case final status when status != _success) {
      return OsSecretStorageUnavailable(
        reason: "keychain interaction could not be turned off ($status)",
        isLocked: false,
      );
    }
    if (_requirement case final requirement?) {
      final status = using((arena) => _checkCode(requirement.toNativeUtf8(allocator: arena)));
      if (status != _success) {
        return OsSecretStorageUnavailable(
          reason: "this build is not a signed Sesori release ($status)",
          isLocked: false,
        );
      }
    }
    final sentinel = Uint8List.fromList(utf8.encode(_sentinelId));
    try {
      if (await read(id: _sentinelId) == null) await write(id: _sentinelId, value: sentinel);
      final stored = await read(id: _sentinelId);
      if (stored == null || !_sameBytes(a: stored, b: sentinel)) {
        return const OsSecretStorageUnavailable(reason: "the keychain did not keep its check item", isLocked: false);
      }
    } on OsSecretStorageException catch (error) {
      return OsSecretStorageUnavailable(
        reason: "the keychain refused its check item (${error.status})",
        isLocked: error.isLocked,
      );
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

  /// Lists the accounts only; no value is decrypted.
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

/// Generic credentials in the user's Windows Credential Manager, named
/// `sesori-secret:<scope>:<id>`. Credential Manager never prompts. Any
/// process of the same user can read them, like the bridge's token file.
final class const _WindowsCredentialApi({
  /// `sesori-secret:<scope>:`, the name of every credential of this data
  /// directory up to its id.
  required final String _targetPrefix,
}) implements OsSecretStorageApi {
  static const String targetPrefix = "sesori-secret";

  /// Read back on every start, so a store that stopped keeping values
  /// counts as unavailable.
  static const String _sentinelId = "sentinel";
  static const String _comment = "Sesori secret";

  /// `CRED_MAX_CREDENTIAL_BLOB_SIZE`.
  @override
  int? get maxValueBytes => 2560;

  @override
  Future<OsSecretStorageCheck> check() async {
    final sentinel = Uint8List.fromList(utf8.encode(_sentinelId));
    try {
      await write(id: _sentinelId, value: sentinel);
      final stored = await read(id: _sentinelId);
      if (stored == null || utf8.decode(stored, allowMalformed: true) != _sentinelId) {
        return const OsSecretStorageUnavailable(
          reason: "Credential Manager did not keep its check item",
          isLocked: false,
        );
      }
    } on OsSecretStorageException catch (error) {
      return OsSecretStorageUnavailable(
        reason: "Credential Manager refused its check item (${error.status})",
        isLocked: false,
      );
    }
    return const OsSecretStorageAvailable();
  }

  @override
  Future<void> write({required String id, required Uint8List value}) async {
    using((arena) {
      final blob = arena<Uint8>(value.isEmpty ? 1 : value.length);
      blob.asTypedList(value.length).setAll(0, value);
      final credential = arena<CREDENTIAL>();
      credential.ref
        ..Type = CRED_TYPE_GENERIC
        ..TargetName = PWSTR(_target(id: id).toNativeUtf16(allocator: arena))
        ..Comment = PWSTR(_comment.toNativeUtf16(allocator: arena))
        ..CredentialBlobSize = value.length
        ..CredentialBlob = blob
        ..Persist = CRED_PERSIST_LOCAL_MACHINE;
      final result = CredWrite(credential, 0);
      if (!result.value) throw OsSecretStorageException(status: result.error);
    });
  }

  @override
  Future<Uint8List?> read({required String id}) async {
    return await using((arena) {
      final credential = arena<Pointer<CREDENTIAL>>();
      final result = CredRead(_target(id: id).toPcwstr(allocator: arena), CRED_TYPE_GENERIC, credential);
      if (!result.value) {
        if (result.error == ERROR_NOT_FOUND) return null;
        throw OsSecretStorageException(status: result.error);
      }
      try {
        final found = credential.value.ref;
        return Uint8List.fromList(found.CredentialBlob.asTypedList(found.CredentialBlobSize));
      } finally {
        CredFree(credential.value);
      }
    });
  }

  @override
  Future<void> delete({required String id}) async {
    final result = using((arena) => CredDelete(_target(id: id).toPcwstr(allocator: arena), CRED_TYPE_GENERIC));
    if (!result.value && result.error != ERROR_NOT_FOUND) throw OsSecretStorageException(status: result.error);
  }

  @override
  Future<Set<String>> ids() async {
    return await using((arena) {
      final count = arena<Uint32>();
      final credentials = arena<Pointer<Pointer<CREDENTIAL>>>();
      // Called once first so its lazy lookup can't overwrite the call's error.
      GetLastError();
      if (_credEnumerate("$_targetPrefix*".toNativeUtf16(allocator: arena), 0, count, credentials) == 0) {
        final error = GetLastError();
        if (error == ERROR_NOT_FOUND) return <String>{};
        throw OsSecretStorageException(status: error);
      }
      try {
        return {
          for (var index = 0; index < count.value; index++)
            if (credentials.value[index].ref.TargetName.toDartString() case final target
                when target.startsWith(_targetPrefix) && target != _target(id: _sentinelId))
              target.substring(_targetPrefix.length),
        };
      } finally {
        CredFree(credentials.value);
      }
    });
  }

  String _target({required String id}) => "$_targetPrefix$id";
}

// The win32 package has no CredEnumerateW binding.
final DynamicLibrary _advapi32 = DynamicLibrary.open("advapi32.dll");

final int Function(Pointer<Utf16>, int, Pointer<Uint32>, Pointer<Pointer<Pointer<CREDENTIAL>>>) _credEnumerate =
    _advapi32.lookupFunction<
      Int32 Function(Pointer<Utf16>, Uint32, Pointer<Uint32>, Pointer<Pointer<Pointer<CREDENTIAL>>>),
      int Function(Pointer<Utf16>, int, Pointer<Uint32>, Pointer<Pointer<Pointer<CREDENTIAL>>>)
    >("CredEnumerateW");
