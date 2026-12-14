import "dart:convert";
import "dart:io";

import "package:sesori_bridge/src/auth/bridge_identity_key_storage.dart";
import "package:sesori_bridge/src/foundation/data_directory_hardening.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  late Directory tempDir;
  late String filePath;
  late BridgeIdentityKeyStorage storage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp("bridge_identity_key_storage_test");
    filePath = identityKeyPath(dataDirectory: "${tempDir.path}/nested");
    storage = BridgeIdentityKeyStorage(
      filePath: filePath,
      writeRestrictedFile: writeRestrictedFile,
      cryptoService: RelayCryptoService(),
    );
  });

  tearDown(() async {
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  test("creates a key and persists its 32-byte seed as base64", () async {
    final key = await storage.loadOrCreate();

    expect(base64.decode(File(filePath).readAsStringSync()), hasLength(32));
    expect(key.publicKey, RelayCryptoService().encodeIdentityPublicKey(key: await key.keyPair.extractPublicKey()));
  });

  test("reloads the same key", () async {
    final first = await storage.loadOrCreate();
    final second = await storage.loadOrCreate();

    expect(second.publicKey, first.publicKey);
  });

  test("a corrupt key file is replaced by a new key", () async {
    final first = await storage.loadOrCreate();
    File(filePath).writeAsStringSync("not a seed");

    final replaced = await storage.loadOrCreate();

    expect(replaced.publicKey, isNot(first.publicKey));
    expect((await storage.loadOrCreate()).publicKey, replaced.publicKey);
  });

  test("the key file is owner-only", () async {
    await storage.loadOrCreate();

    expect(File(filePath).statSync().mode & 0x1FF, 0x180); // 0600
  }, testOn: "!windows");
}
