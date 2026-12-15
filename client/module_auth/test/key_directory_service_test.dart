import "dart:async";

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
  late KeyDirectoryService service;

  final enrollUri = Uri.parse("$authBaseUrl/auth/device-keys");
  final deleteUri = Uri.parse("$authBaseUrl/auth/device-keys/delete");

  setUp(() {
    client = _MockHttpClient();
    tokenStorage = _MockTokenStorageService();
    secrets = _MemorySecrets();
    service = KeyDirectoryService(
      client: client,
      tokenStorage: tokenStorage,
      storage: secrets,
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

  const publicKey = "device-public-key";

  void verifyPosts({required Uri uri, required int times}) {
    if (times == 0) {
      verifyNever(
        () => client.post(
          uri,
          headers: any(named: "headers"),
          body: any(named: "body"),
        ),
      );
      return;
    }
    verify(
      () => client.post(
        uri,
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).called(times);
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

  test("enrolls the device key once per refresh token and stores it for logout", () async {
    await service.enrollDeviceKey(publicKey: publicKey, force: false);
    await service.enrollDeviceKey(publicKey: publicKey, force: false);

    final bodies = verify(
      () => client.post(
        enrollUri,
        headers: any(named: "headers"),
        body: captureAny(named: "body"),
      ),
    ).captured;
    expect(bodies.map((body) => DeviceKeyRequest.fromJson(jsonDecodeMap(body as String))), [
      const DeviceKeyRequest(refreshToken: "refresh-1", publicKey: publicKey),
    ]);
    expect(secrets.values[AuthSecretKey.enrolledDeviceKey], publicKey);
  });

  test("a new login enrolls the key again", () async {
    await service.enrollDeviceKey(publicKey: publicKey, force: false);
    when(() => tokenStorage.getRefreshToken()).thenAnswer((_) async => "refresh-2");

    await service.enrollDeviceKey(publicKey: publicKey, force: false);

    expect(lastBody(uri: enrollUri)["refreshToken"], "refresh-2");
  });

  test("without a login nothing is enrolled", () async {
    when(() => tokenStorage.getRefreshToken()).thenAnswer((_) async => null);

    await service.enrollDeviceKey(publicKey: publicKey, force: false);

    verifyPosts(uri: enrollUri, times: 0);
  });

  test("a forced enrollment enrolls again for the same login", () async {
    await service.enrollDeviceKey(publicKey: publicKey, force: false);
    await service.enrollDeviceKey(publicKey: publicKey, force: true);

    verifyPosts(uri: enrollUri, times: 2);
  });

  test("a failed enrollment throws and is retried on the next call", () async {
    when(
      () => client.post(
        enrollUri,
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenAnswer((_) async => http.Response("{}", 503));

    await expectLater(service.enrollDeviceKey(publicKey: publicKey, force: false), throwsA(isA<StateError>()));
    when(
      () => client.post(
        enrollUri,
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenAnswer((_) async => http.Response("{}", 200));
    await service.enrollDeviceKey(publicKey: publicKey, force: false);

    verifyPosts(uri: enrollUri, times: 2);
    expect(secrets.values[AuthSecretKey.enrolledDeviceKey], publicKey);
  });

  test("a failed local write is redone by the next ordinary call", () async {
    secrets.failingWrites = 1;

    await expectLater(service.enrollDeviceKey(publicKey: publicKey, force: false), throwsA(isA<StateError>()));
    await service.enrollDeviceKey(publicKey: publicKey, force: false);

    verifyPosts(uri: enrollUri, times: 2);
    expect(secrets.values[AuthSecretKey.enrolledDeviceKey], publicKey);
  });

  test("logout deletes the enrollment and forgets the key; only a new login enrolls again", () async {
    await service.enrollDeviceKey(publicKey: publicKey, force: false);

    await service.deleteDeviceKeyEnrollment();

    expect(
      DeviceKeyRequest.fromJson(lastBody(uri: deleteUri)),
      const DeviceKeyRequest(refreshToken: "refresh-1", publicKey: publicKey),
    );
    expect(secrets.values[AuthSecretKey.enrolledDeviceKey], isNull);
    await expectLater(service.enrollDeviceKey(publicKey: publicKey, force: false), throwsA(isA<StateError>()));
    when(() => tokenStorage.getRefreshToken()).thenAnswer((_) async => "refresh-2");
    await service.enrollDeviceKey(publicKey: publicKey, force: false);
    verifyPosts(uri: enrollUri, times: 2);
  });

  test("logout waits for an in-flight enrollment and deletes what it enrolled", () async {
    final response = Completer<http.Response>();
    when(
      () => client.post(
        enrollUri,
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenAnswer((_) => response.future);
    final enrollment = service.enrollDeviceKey(publicKey: publicKey, force: false);
    await pumpEventQueue();

    final logout = service.deleteDeviceKeyEnrollment();
    await pumpEventQueue();
    verifyPosts(uri: deleteUri, times: 0);
    response.complete(http.Response("{}", 200));
    await enrollment;
    await logout;

    expect(DeviceKeyRequest.fromJson(lastBody(uri: deleteUri)).publicKey, publicKey);
    expect(secrets.values[AuthSecretKey.enrolledDeviceKey], isNull);
  });

  test("a failed deletion at logout is swallowed after logging", () async {
    await service.enrollDeviceKey(publicKey: publicKey, force: false);
    when(
      () => client.post(
        deleteUri,
        headers: any(named: "headers"),
        body: any(named: "body"),
      ),
    ).thenThrow(http.ClientException("offline"));

    await expectLater(service.deleteDeviceKeyEnrollment(), completes);
    expect(secrets.values[AuthSecretKey.enrolledDeviceKey], isNull);
  });

  test("logout without an enrolled key sends nothing", () async {
    await service.deleteDeviceKeyEnrollment();

    verifyPosts(uri: deleteUri, times: 0);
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
  @override
  void forgetPendingMasterKeyRead() {}

  final Map<SecretStorageKey, String> values = {};
  int failingWrites = 0;

  @override
  Future<String?> read({required SecretStorageKey key}) async => values[key];

  @override
  Future<void> write({required SecretStorageKey key, required String value}) async {
    if (failingWrites > 0) {
      failingWrites--;
      throw StateError("write failed");
    }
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
