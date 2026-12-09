import "dart:async";

import "package:sesori_bridge/src/api/models/record_first_session_request.dart";
import "package:sesori_bridge/src/api/sesori_server_api.dart";
import "package:sesori_bridge/src/services/first_session_milestone_service.dart";
import "package:test/test.dart";

import "../helpers/first_session_milestone_test_support.dart";

void main() {
  late FakeFirstSessionServerApi api;
  late SwitchableTokenRefresher tokens;
  late FirstSessionMilestoneService service;

  setUp(() {
    api = FakeFirstSessionServerApi();
    tokens = SwitchableTokenRefresher(token: unsignedJwt(userId: "user-1"));
    service = FirstSessionMilestoneService(
      api: api,
      tokenRefresher: tokens,
      bridgeIdProvider: const FixedBridgeIdProvider("bridge-1"),
    );
  });

  SesoriServerApiException failure({required int statusCode}) => SesoriServerApiException(
    method: "POST",
    statusCode: statusCode,
    uri: Uri.parse("https://auth.example.test/sessions/first-session"),
  );

  test("records once per account, with the token it read and the bridge id", () async {
    await service.recordIfNeeded();
    await service.recordIfNeeded();
    expect(api.requests, [const RecordFirstSessionRequest(bridgeId: "bridge-1")]);
    expect(api.accessTokens, [unsignedJwt(userId: "user-1")]);

    tokens.token = unsignedJwt(userId: "user-2");
    await service.recordIfNeeded();
    await service.recordIfNeeded();
    expect(api.accessTokens, [unsignedJwt(userId: "user-1"), unsignedJwt(userId: "user-2")]);
  });

  test("retries after a server error, a 401 or a 429", () async {
    for (final statusCode in [503, 401, 429]) {
      api.failure = failure(statusCode: statusCode);
      await service.recordIfNeeded();
    }
    api.failure = null;
    await service.recordIfNeeded();
    await service.recordIfNeeded();

    expect(api.requests, hasLength(4));
  });

  test("does not retry another client error this run", () async {
    api.failure = failure(statusCode: 404);
    await service.recordIfNeeded();
    await service.recordIfNeeded();

    expect(api.requests, hasLength(1));
  });

  test("an offer made during a failing call is retried after it, and later ones are skipped", () async {
    final pending = Completer<void>();
    api.pending = pending;
    api.failure = failure(statusCode: 503);

    final first = service.recordIfNeeded();
    final second = service.recordIfNeeded();
    pending.complete();
    await Future.wait([first, second]);
    await service.recordIfNeeded();

    expect(api.requests, hasLength(2));
  });

  test("records an account offered while another account's call is in flight", () async {
    final pending = Completer<void>();
    api.pending = pending;

    final first = service.recordIfNeeded();
    await pumpEventQueue();
    tokens.token = unsignedJwt(userId: "user-2");
    final second = service.recordIfNeeded();
    pending.complete();
    await Future.wait([first, second]);

    expect(api.accessTokens, [unsignedJwt(userId: "user-1"), unsignedJwt(userId: "user-2")]);
  });
}
