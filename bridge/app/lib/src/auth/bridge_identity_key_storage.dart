import "dart:convert";
import "dart:io";

import "package:cryptography/cryptography.dart";
import "package:path/path.dart" as path;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "restricted_file_writer.dart";

String identityKeyPath({required String dataDirectory}) => path.join(dataDirectory, "identity_key");

/// The bridge's Ed25519 identity key I_b: the pair signs `ready`, and
/// [publicKey] (canonical padded base64) is what the auth server's directory
/// holds for this bridge.
class const BridgeIdentityKey({required final SimpleKeyPair keyPair, required final String publicKey});

/// File-backed store for the bridge identity key, next to `token.json` and
/// `bridge_id` in the data directory.
///
/// The file holds the 32-byte Ed25519 seed as base64. It is no more sensitive
/// than the refresh token beside it, so it gets the same owner-only file
/// (0600 in a 0700 directory) and no OS keychain.
class BridgeIdentityKeyStorage({
  required String filePath,
  required final RestrictedFileWriter _writeRestrictedFile,
  required final RelayCryptoService _cryptoService,
}) {
  final String _path = filePath;

  /// Returns the stored key, creating and persisting a new one when none
  /// exists. An unreadable or corrupt file counts as key loss: a new key
  /// replaces it, and registration delivers the new public key.
  Future<BridgeIdentityKey> loadOrCreate() async {
    if (File(_path).existsSync()) {
      try {
        final seed = base64.decode((await File(_path).readAsString()).trim());
        return await _identityKey(keyPair: await _cryptoService.importIdentityKeyPair(seed: seed));
      } on Object catch (error, stackTrace) {
        Log.w("[identity] bridge identity key at $_path is unreadable; creating a new one", error, stackTrace);
      }
    }

    final keyPair = await _cryptoService.generateIdentityKeyPair();
    await _write(contents: base64.encode(await _cryptoService.exportIdentitySeed(keyPair: keyPair)));
    Log.i("[identity] created a new bridge identity key");
    return await _identityKey(keyPair: keyPair);
  }

  Future<BridgeIdentityKey> _identityKey({required SimpleKeyPair keyPair}) async {
    return BridgeIdentityKey(
      keyPair: keyPair,
      publicKey: _cryptoService.encodeIdentityPublicKey(key: await keyPair.extractPublicKey()),
    );
  }

  /// [RestrictedFileWriter] writes in place on Windows, where a crash could
  /// leave a torn key, so Windows writes a temporary file and renames it.
  Future<void> _write({required String contents}) async {
    if (!Platform.isWindows) {
      await _writeRestrictedFile(filePath: _path, contents: contents);
      return;
    }
    await File(_path).parent.create(recursive: true);
    final temporary = File("$_path.$pid.tmp");
    try {
      await temporary.writeAsString(contents, flush: true);
      await temporary.rename(_path);
    } finally {
      if (temporary.existsSync()) temporary.deleteSync();
    }
  }
}
