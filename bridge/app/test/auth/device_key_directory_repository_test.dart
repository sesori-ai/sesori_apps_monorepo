import "dart:convert";

import "package:clock/clock.dart";
import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:sesori_bridge/src/auth/auth_api.dart";
import "package:sesori_bridge/src/auth/device_key_directory_repository.dart";
import "package:sesori_bridge/src/foundation/abortable_request.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

const _phoneKey = "11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo=";
const _newPhoneKey = "2bk9+6Y2yfvFyNmXmmWhTcoBEXgJOR09cHjyF00fVKU=";

void main() {
  late _DirectoryServer server;
  late DateTime now;
  late FakeTokenRefresher tokenRefresher;
  late DeviceKeyDirectoryRepository repository;

  setUp(() {
    server = _DirectoryServer();
    now = DateTime.utc(2026, 12, 14, 12);
    tokenRefresher = FakeTokenRefresher(token: "stale", refreshedToken: "fresh");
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
    server.acceptedToken = "fresh";
    server.deviceKeys = [_phoneKey];

    expect(await repository.isEnrolled(deviceKey: _phoneKey), isTrue);
    expect(tokenRefresher.forceRefreshValues, [false, true]);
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
  String acceptedToken = "stale";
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
