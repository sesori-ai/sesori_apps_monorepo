import "dart:convert";

import "package:clock/clock.dart";
import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:sesori_bridge/src/auth/auth_api.dart";
import "package:sesori_bridge/src/auth/device_key_directory_repository.dart";
import "package:sesori_bridge/src/auth/token_refresher.dart";
import "package:sesori_bridge/src/foundation/abortable_request.dart";
import "package:test/test.dart";

import "../helpers/first_session_milestone_test_support.dart" show unsignedJwt;

const _phoneKey = "11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo=";
const _newPhoneKey = "2bk9+6Y2yfvFyNmXmmWhTcoBEXgJOR09cHjyF00fVKU=";
final _staleToken = unsignedJwt(userId: "user-a");
final _freshToken = "${unsignedJwt(userId: "user-a")}-fresh";

void main() {
  late _DirectoryServer server;
  late DateTime now;
  late _Tokens tokenRefresher;
  late DeviceKeyDirectoryRepository repository;

  setUp(() {
    server = _DirectoryServer();
    now = DateTime.utc(2026, 12, 14, 12);
    tokenRefresher = _Tokens(token: _staleToken, refreshedToken: _freshToken);
    repository = DeviceKeyDirectoryRepository(
      api: AuthApi(
        authBackendUrl: "http://auth.test",
        client: MockClient(server.handle),
        requestDeadline: AuthApi.defaultRequestDeadline,
        sendRequest: sendRequestWithDeadline,
      ),
      tokenRefresher: tokenRefresher,
      clock: Clock(() => now),
    );
  });

  test("an enrolled key is served from the cache", () async {
    server.deviceKeys = [_phoneKey];

    expect(await repository.isEnrolled(deviceKey: _phoneKey), isTrue);
    expect(await repository.isEnrolled(deviceKey: _phoneKey), isTrue);
    expect(server.fetches, 1);
  });

  test("a key the cache does not list triggers a refetch, at most once per gap", () async {
    server.deviceKeys = [_phoneKey];
    await repository.isEnrolled(deviceKey: _phoneKey);
    server.deviceKeys = [_phoneKey, _newPhoneKey];

    expect(await repository.isEnrolled(deviceKey: _newPhoneKey), isFalse);
    expect(server.fetches, 1, reason: "a miss right after a fetch does not refetch");

    now = now.add(DeviceKeyDirectoryRepository.missRefetchGap);
    expect(await repository.isEnrolled(deviceKey: _newPhoneKey), isTrue);
    expect(server.fetches, 2);

    expect(await repository.isEnrolled(deviceKey: "unknown"), isFalse);
    expect(server.fetches, 2);
  });

  test("the cache goes stale after 10 minutes", () async {
    server.deviceKeys = [_phoneKey];
    expect(await repository.legacyClientsRefused(), isFalse);

    now = now.add(const Duration(minutes: 9));
    server.legacyClientsRefused = true;
    expect(await repository.legacyClientsRefused(), isFalse);
    expect(server.fetches, 1);

    now = now.add(const Duration(minutes: 1));
    expect(await repository.legacyClientsRefused(), isTrue);
    expect(server.fetches, 2);
  });

  test("a revoked key stops matching once the cache is stale", () async {
    server.deviceKeys = [_phoneKey];
    await repository.isEnrolled(deviceKey: _phoneKey);

    server.deviceKeys = [];
    now = now.add(DeviceKeyDirectoryRepository.cacheTtl);
    expect(await repository.isEnrolled(deviceKey: _phoneKey), isFalse);
  });

  test("a 401 retries once with a refreshed token", () async {
    server.acceptedToken = _freshToken;
    server.deviceKeys = [_phoneKey];

    expect(await repository.isEnrolled(deviceKey: _phoneKey), isTrue);
    expect(tokenRefresher.forceRefreshValues, [false, true]);
  });

  test("another account never reads the previous account's cache", () async {
    server.deviceKeys = [_phoneKey];
    expect(await repository.isEnrolled(deviceKey: _phoneKey), isTrue);
    expect(await repository.legacyClientsRefused(), isFalse);

    final otherAccount = unsignedJwt(userId: "user-b");
    tokenRefresher.token = otherAccount;
    server
      ..acceptedToken = otherAccount
      ..deviceKeys = []
      ..legacyClientsRefused = true;

    expect(await repository.isEnrolled(deviceKey: _phoneKey), isFalse);
    expect(await repository.legacyClientsRefused(), isTrue);
    expect(server.fetches, 2);
  });

  test("a token without a readable account is never served from the cache", () async {
    tokenRefresher.token = "opaque";
    server
      ..acceptedToken = "opaque"
      ..deviceKeys = [_phoneKey];

    await repository.isEnrolled(deviceKey: _phoneKey);
    await repository.isEnrolled(deviceKey: _phoneKey);
    expect(server.fetches, 2);
  });

  test("a failed fetch throws (fail closed)", () async {
    server.statusCode = 503;

    await expectLater(repository.legacyClientsRefused(), throwsA(isA<AuthApiException>()));
    await expectLater(repository.isEnrolled(deviceKey: _phoneKey), throwsA(isA<AuthApiException>()));
  });
}

class _DirectoryServer() {
  List<String> deviceKeys = [];
  bool legacyClientsRefused = false;
  int statusCode = 200;
  String acceptedToken = _staleToken;
  int fetches = 0;

  Future<http.Response> handle(http.Request request) async {
    if (request.headers["Authorization"] != "Bearer $acceptedToken") return http.Response("", 401);
    if (statusCode != 200) return http.Response("", statusCode);
    fetches++;
    return http.Response(
      jsonEncode({
        "deviceKeys": [
          for (final key in deviceKeys) {"publicKey": key, "createdAt": "2026-12-01T00:00:00.000Z"},
        ],
        "legacyClientsRefused": legacyClientsRefused,
      }),
      200,
    );
  }
}

class _Tokens({required var String token, required final String refreshedToken}) implements TokenRefresher {
  final List<bool> forceRefreshValues = [];

  @override
  Future<String> getAccessToken({bool forceRefresh = false}) async {
    forceRefreshValues.add(forceRefresh);
    return forceRefresh ? refreshedToken : token;
  }
}
