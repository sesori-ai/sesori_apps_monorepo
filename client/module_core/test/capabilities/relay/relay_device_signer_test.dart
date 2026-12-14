import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_device_signer.dart";
import "package:sesori_dart_core/src/foundation/persistence/persistence_keys.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

final class _MapSecureStorage() implements SecureStorageRepository {
  final Map<SecretStorageKey, String> values = {};
  int writes = 0;

  @override
  Future<String?> read({required SecretStorageKey key}) async => values[key];

  @override
  Future<void> write({required SecretStorageKey key, required String value}) async {
    writes++;
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _RecordingEnrollment() implements DeviceKeyEnrollment {
  final List<String> enrolled = [];

  @override
  Future<void> enrollDeviceKey({required String publicKey}) async => enrolled.add(publicKey);
}

void main() {
  final crypto = RelayCryptoService();

  test("creates the device key seed once, reuses it, and enrolls the key before signing", () async {
    final storage = _MapSecureStorage();
    final enrollment = _RecordingEnrollment();
    final phoneEphemeralKey = await (await crypto.generateKeyPair()).extractPublicKey();

    final first = await DeviceKeyRelaySigner(
      storage: storage,
      enrollment: enrollment,
      cryptoService: crypto,
    ).signKeyExchange(phoneEphemeralKey: phoneEphemeralKey);
    // A relaunch reads the stored seed instead of creating a new key.
    final relaunched = DeviceKeyRelaySigner(storage: storage, enrollment: enrollment, cryptoService: crypto);
    final second = await relaunched.signKeyExchange(phoneEphemeralKey: phoneEphemeralKey);
    await relaunched.signKeyExchange(phoneEphemeralKey: phoneEphemeralKey);

    expect(storage.values[CoreSecretKey.deviceKeySeed], isNotNull);
    expect(storage.writes, 1);
    expect(second.deviceKey, first.deviceKey);
    final encoded = crypto.encodeIdentityPublicKey(key: first.deviceKey);
    expect(enrollment.enrolled, [encoded, encoded, encoded]);
    expect(
      await crypto.verifyPhoneKeyExchange(
        deviceKey: first.deviceKey,
        phoneEphemeralKey: phoneEphemeralKey,
        signature: first.signature,
      ),
      isTrue,
    );
  });
}
