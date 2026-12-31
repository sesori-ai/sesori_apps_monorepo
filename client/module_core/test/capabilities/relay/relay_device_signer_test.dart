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
  Future<void> delete({required SecretStorageKey key}) async => values.remove(key);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _RecordingEnrollment() implements DeviceKeyEnrollment {
  final List<({String publicKey, bool force})> enrolled = [];
  Object? failure;

  @override
  Future<void> enrollDeviceKey({required String publicKey, required bool force}) async {
    if (failure case final error?) throw error;
    enrolled.add((publicKey: publicKey, force: force));
  }
}

void main() {
  final crypto = RelayCryptoService();

  test("a forgotten device key is gone, and the next exchange creates another", () async {
    final storage = _MapSecureStorage();
    final signer = DeviceKeyRelaySigner(storage: storage, enrollment: _RecordingEnrollment(), cryptoService: crypto);
    final phoneEphemeralKey = await (await crypto.generateKeyPair()).extractPublicKey();
    final first = await signer.signKeyExchange(phoneEphemeralKey: phoneEphemeralKey, forceEnrollment: false);

    await signer.forgetDeviceKey();
    expect(storage.values, isEmpty);

    final second = await signer.signKeyExchange(phoneEphemeralKey: phoneEphemeralKey, forceEnrollment: false);
    expect(second.deviceKey, isNot(first.deviceKey));
  });

  test("creates the device key seed once, reuses it, and enrolls the key before signing", () async {
    final storage = _MapSecureStorage();
    final enrollment = _RecordingEnrollment();
    final phoneEphemeralKey = await (await crypto.generateKeyPair()).extractPublicKey();

    final first = await DeviceKeyRelaySigner(
      storage: storage,
      enrollment: enrollment,
      cryptoService: crypto,
    ).signKeyExchange(phoneEphemeralKey: phoneEphemeralKey, forceEnrollment: false);
    // A relaunch reads the stored seed instead of creating a new key.
    final relaunched = DeviceKeyRelaySigner(storage: storage, enrollment: enrollment, cryptoService: crypto);
    final second = await relaunched.signKeyExchange(phoneEphemeralKey: phoneEphemeralKey, forceEnrollment: false);
    await relaunched.signKeyExchange(phoneEphemeralKey: phoneEphemeralKey, forceEnrollment: true);

    expect(storage.values[CoreSecretKey.deviceKeySeed], isNotNull);
    expect(storage.writes, 1);
    expect(second.deviceKey, first.deviceKey);
    final encoded = crypto.encodeIdentityPublicKey(key: first.deviceKey);
    expect(enrollment.enrolled, [
      (publicKey: encoded, force: false),
      (publicKey: encoded, force: false),
      (publicKey: encoded, force: true),
    ]);
    expect(
      await crypto.verifyPhoneKeyExchange(
        deviceKey: first.deviceKey,
        phoneEphemeralKey: phoneEphemeralKey,
        signature: first.signature,
      ),
      isTrue,
    );
  });

  test("a failed enrollment fails the signing, so the connect fails retryably", () async {
    final enrollment = _RecordingEnrollment()..failure = StateError("auth server unreachable");
    final signer = DeviceKeyRelaySigner(storage: _MapSecureStorage(), enrollment: enrollment, cryptoService: crypto);

    await expectLater(
      signer.signKeyExchange(
        phoneEphemeralKey: await (await crypto.generateKeyPair()).extractPublicKey(),
        forceEnrollment: false,
      ),
      throwsA(isA<StateError>()),
    );
  });
}
