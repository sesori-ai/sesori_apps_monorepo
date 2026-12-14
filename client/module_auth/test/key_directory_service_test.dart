import "package:http/http.dart" as http;
import "package:mocktail/mocktail.dart";
import "package:sesori_auth/src/auth_config.dart";
import "package:sesori_auth/src/key_directory_service.dart";
import "package:sesori_auth/src/storage/token_storage_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockHttpClient() extends Mock implements http.Client;

class _MockTokenStorageService() extends Mock implements TokenStorageService;

void main() {
  setUpAll(() => registerFallbackValue(Uri.parse("https://example.com")));

  late _MockHttpClient client;
  late _MockTokenStorageService tokenStorage;
  late KeyDirectoryService service;

  setUp(() {
    client = _MockHttpClient();
    tokenStorage = _MockTokenStorageService();
    service = KeyDirectoryService(client: client, tokenStorage: tokenStorage);
    when(() => tokenStorage.getRefreshToken()).thenAnswer((_) async => "refresh-1");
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
