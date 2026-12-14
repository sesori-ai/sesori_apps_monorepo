import "package:http/http.dart" as http;
import "package:mocktail/mocktail.dart";
import "package:sesori_auth/src/auth_config.dart";
import "package:sesori_auth/src/key_directory_service.dart";
import "package:sesori_auth/src/models/auth_secret_key.dart";
import "package:sesori_auth/src/storage/token_storage_service.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockHttpClient() extends Mock implements http.Client;

class _MockTokenStorageService() extends Mock implements TokenStorageService;

void main() {
  setUpAll(() => registerFallbackValue(Uri.parse("https://example.com")));

  late _MockHttpClient client;
  late _MockTokenStorageService tokenStorage;
  late _MemorySecrets secrets;
  late RelayCryptoService crypto;
  late KeyDirectoryService service;

  final enrollUri = Uri.parse("$authBaseUrl/auth/device-keys");
  final deleteUri = Uri.parse("$authBaseUrl/auth/device-keys/delete");

  setUp(() {
    client = _MockHttpClient();
    tokenStorage = _MockTokenStorageService();
    secrets = _MemorySecrets();
    crypto = RelayCryptoService();
    service = KeyDirectoryService(
      client: client,
      tokenStorage: tokenStorage,
      storage: secrets,
      cryptoService: crypto,
    );
    when(() => tokenStorage.getRefreshToken()).thenAnswer((_) async => "refresh-1");
    when(
      () => client.post(
        any(),
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenAnswer((_) async => http.Response('{"publicKey":"k","createdAt":"2026-12-14T00:00:00.000Z"}', 200));
  });

  Future<String> enrolledPublicKey() async {
    final pair = await service.enrolledDeviceKeyPair();
    return crypto.encodeIdentityPublicKey(key: await pair.extractPublicKey());
  }

  Map<String, dynamic> lastBody({required Uri uri}) {
    final captured = verify(
      () => client.post(
        uri,
        headers: any(named: "headers"),
        body: captureAny(named: "body"),
      ),
    ).captured;
    return jsonDecodeMap(captured.last as String);
  }

  test("creates the device key once, stores its seed and enrolls it with the refresh token", () async {
    final publicKey = await enrolledPublicKey();

    expect(secrets.values[AuthSecretKey.deviceKeySeed], isNotNull);
    expect(
      DeviceKeyRequest.fromJson(lastBody(uri: enrollUri)),
      DeviceKeyRequest(refreshToken: "refresh-1", publicKey: publicKey),
    );

    // Same login: the key is reused and not enrolled again.
    expect(await enrolledPublicKey(), publicKey);
    verifyNever(
      () => client.post(
        enrollUri,
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    );
  });

  test("a new login enrolls the same stored key again", () async {
    final publicKey = await enrolledPublicKey();
    when(() => tokenStorage.getRefreshToken()).thenAnswer((_) async => "refresh-2");

    final relaunched = KeyDirectoryService(
      client: client,
      tokenStorage: tokenStorage,
      storage: secrets,
      cryptoService: crypto,
    );
    final pair = await relaunched.enrolledDeviceKeyPair();

    expect(crypto.encodeIdentityPublicKey(key: await pair.extractPublicKey()), publicKey);
    expect(lastBody(uri: enrollUri)["refreshToken"], "refresh-2");
  });

  test("a failed enrollment still returns the key and retries on the next call", () async {
    when(
      () => client.post(
        enrollUri,
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenAnswer((_) async => http.Response("{}", 503));

    await service.enrolledDeviceKeyPair();
    await service.enrolledDeviceKeyPair();

    verify(
      () => client.post(
        enrollUri,
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).called(2);
  });

  test("logout deletes the enrollment with the refresh token, and the next login enrolls again", () async {
    final publicKey = await enrolledPublicKey();

    await service.deleteDeviceKeyEnrollment();

    expect(
      DeviceKeyRequest.fromJson(lastBody(uri: deleteUri)),
      DeviceKeyRequest(refreshToken: "refresh-1", publicKey: publicKey),
    );
    await service.enrolledDeviceKeyPair();
    verify(
      () => client.post(
        enrollUri,
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).called(2);
  });

  test("a failed deletion at logout is swallowed after logging", () async {
    await service.enrolledDeviceKeyPair();
    when(
      () => client.post(
        deleteUri,
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenThrow(http.ClientException("offline"));

    await expectLater(service.deleteDeviceKeyEnrollment(), completes);
  });

  test("logout without a device key sends nothing", () async {
    await service.deleteDeviceKeyEnrollment();

    verifyNever(
      () => client.post(
        any(),
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    );
  });

  test("registers a bridge identity key with the refresh token", () async {
    final uri = Uri.parse("$authBaseUrl/auth/bridges/bridge%2F1/identity-key");
    when(
      () => client.put(
        uri,
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenAnswer((_) async => http.Response("{}", 200));

    await service.registerBridgeIdentityKey(bridgeId: "bridge/1", identityKey: "key-1");

    final body = verify(
      () => client.put(
        uri,
        headers: any(named: "headers"),
        body: captureAny(named: "body"),
      ),
    ).captured.single;
    expect(
      BridgeIdentityKeyRequest.fromJson(jsonDecodeMap(body as String)),
      const BridgeIdentityKeyRequest(refreshToken: "refresh-1", identityKey: "key-1"),
    );
  });

  test("a rejected bridge identity key registration throws", () async {
    when(
      () => client.put(
        any(),
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenAnswer((_) async => http.Response("{}", 404));

    await expectLater(
      service.registerBridgeIdentityKey(bridgeId: "bridge-1", identityKey: "key-1"),
      throwsA(isA<StateError>()),
    );
  });
}

class _MemorySecrets() implements SecureStorageRepository {
  final Map<SecretStorageKey, String> values = {};

  @override
  Future<String?> read({required SecretStorageKey key}) async => values[key];

  @override
  Future<void> write({required SecretStorageKey key, required String value}) async {
    values[key] = value;
  }

  @override
  Future<void> delete({required SecretStorageKey key}) async {
    values.remove(key);
  }

  @override
  Future<void> reset() async => values.clear();

  @override
  void blockAccess({required Object error, required StackTrace stackTrace}) =>
      throw UnsupportedError("Key-directory fixtures do not run startup recovery");
}
